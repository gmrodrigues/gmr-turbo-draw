extends RefCounted

const Sequence = preload("res://scripts/io/sequence_export.gd")
var host: Node
var callback: JavaScriptObject
var busy := false
var intent := ""

func _init(workflow: Node) -> void:
	host = workflow

func choose(action: String) -> void:
	if action == "export_lit":
		host.export_lit_to("user://Desenho-iluminado.png")
		return
	if action == "export_surface":
		host.export_surface_to("user://Canais-de-iluminacao.zip")
		return
	if action in ["save", "export"]:
		var path := "user://" + ("Desenho.tdraw" if action == "save" else "Desenho.png")
		if action == "save":
			host.save_interactive(path)
		else:
			host.export_base_selected(path)
		return
	if busy:
		return
	busy = true
	intent = action
	callback = JavaScriptBridge.create_callback(_file_selected)
	JavaScriptBridge.get_interface("window").turboDrawFileSelected = callback
	JavaScriptBridge.eval("""
	(() => {
	 const input = document.createElement('input');
	 input.type = 'file'; input.accept = %s;
	 input.oncancel = () => window.turboDrawFileSelected('', null);
	 input.onchange = async () => {
	   const file = input.files[0];
	   if (!file || file.size > 268435456) { window.turboDrawFileSelected('', null); return; }
	   try { window.turboDrawFileSelected(file.name, await file.arrayBuffer()); }
	   catch (_) { window.turboDrawFileSelected('', null); }
	 };
	 input.click();
	})();
	""" % JSON.stringify(".tdraw" if action == "open" else ".png"), true)

func _file_selected(args: Array) -> void:
	busy = false
	if args.size() != 2 or args[0] == "" or not JavaScriptBridge.is_js_buffer(args[1]):
		return
	var name: String = str(args[0]).get_file()
	var extension := ".tdraw" if intent == "open" else ".png"
	if not name.to_lower().ends_with(extension):
		host.show_error("Escolha um arquivo " + extension)
		return
	var bytes := JavaScriptBridge.js_buffer_to_packed_byte_array(args[1])
	var path := "user://upload-" + name
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		host.show_error("Não foi possível carregar o arquivo no navegador.")
		return
	file.store_buffer(bytes)
	file.close()
	match intent:
		"open": host.open_interactive(path)
		"import_normal": host.import_normal_from(path)
		_: host.import_from(path)

func download(path: String, mime := "application/octet-stream") -> void:
	JavaScriptBridge.download_buffer(FileAccess.get_file_as_bytes(path), path.get_file().trim_prefix("upload-"), mime)

func sequence(lit := false) -> void:
	var directory := "user://sequence-%d" % Time.get_ticks_usec()
	var result: Dictionary
	if lit or host.needs_reference_export():
		result = await host.build_illuminated_sequence(directory, false, lit)
	else:
		result = Sequence.export_sequence(host.editor.canvas.document, directory)
	if result.is_empty():
		return
	if result.has("error"):
		host.show_error(result.error)
		return
	var archive_path := "user://Animacao.zip"
	var writer := ZIPPacker.new()
	var error := writer.open(archive_path)
	if error == OK:
		for name in DirAccess.get_files_at(directory):
			error = writer.start_file(name)
			if error == OK:
				error = writer.write_file(FileAccess.get_file_as_bytes(directory.path_join(name)))
			writer.close_file()
			if error != OK:
				break
		var closing := writer.close()
		if error == OK:
			error = closing
	if error == OK:
		download(archive_path, "application/zip")
	else:
		host.show_error("Não foi possível criar a sequência ZIP.")
	for name in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(name))
	DirAccess.remove_absolute(directory)
