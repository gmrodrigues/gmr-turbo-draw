extends RefCounted

const Store = preload("res://scripts/io/project_store.gd")
const FORMAT := "gmr-turbo-draw-sequence"

static func _owned(path: String) -> bool:
	var directory := DirAccess.open(path)
	if directory == null:
		return false
	directory.include_hidden = true
	if not directory.get_directories().is_empty():
		return false
	var manifest_path := path.path_join("sequence.json")
	var file := FileAccess.open(manifest_path, FileAccess.READ)
	if file == null or file.get_length() > 1024 * 1024:
		return false
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		return false
	var data: Dictionary = parser.data
	if data.get("format") != FORMAT or data.get("version") != 1 or not data.get("frames") is Array or data.frames.is_empty() or data.frames.size() > 240:
		return false
	var names: Dictionary = {"sequence.json": true}
	for index in range(data.frames.size()):
		var name := "frame_%04d.png" % (index + 1)
		if not data.frames[index] is Dictionary or data.frames[index].get("file") != name:
			return false
		names[name] = true
	var files := directory.get_files()
	if files.size() != names.size():
		return false
	for name in files:
		if not names.has(name):
			return false
	return true

static func _cleanup(path: String) -> bool:
	var directory := DirAccess.open(path)
	if directory == null:
		return true
	directory.include_hidden = true
	# Export staging and owned sequences are flat; never traverse other directories.
	if not directory.get_directories().is_empty():
		return false
	for name in directory.get_files():
		if name != "sequence.json" and not (name.begins_with("frame_") and name.ends_with(".png")):
			return false
	for name in directory.get_files():
		if directory.remove(name) != OK:
			return false
	return DirAccess.remove_absolute(path) == OK

static func _failed(stage: String, message: String) -> Dictionary:
	if not _cleanup(stage):
		message += " Há arquivos parciais em: " + stage
	return {"error": message}

static func export_sequence(document: Resource, path: String, overwrite := false, write_frame: Callable = Callable()) -> Dictionary:
	var operation: Callable = export_rendered_sequence
	return operation.call(document, path, overwrite, write_frame)

static func export_rendered_sequence(document: Resource, path: String, overwrite := false,
		write_frame: Callable = Callable(), render_frame: Callable = Callable()) -> Dictionary:
	if path.is_empty() or not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path.get_base_dir())):
		return {"error": "Escolha uma pasta pai existente para a sequência."}
	if FileAccess.file_exists(path):
		return {"error": "O destino é um arquivo. Escolha uma pasta para a sequência."}
	var exists := DirAccess.dir_exists_absolute(path)
	if exists:
		if not _owned(path):
			return {"error": "A pasta contém arquivos que não pertencem a uma sequência Turbo Draw. Escolha outro nome."}
		if not overwrite:
			return {"needs_overwrite": true}
	var stage := Store.temporary_path(path)
	if DirAccess.make_dir_absolute(stage) != OK:
		return {"error": "Não foi possível criar a pasta temporária da sequência."}
	var metadata := {"format": FORMAT, "version": 1, "width": document.dimensions.x, "height": document.dimensions.y,
		"fps": document.fps, "loop": document.loop, "frames": []}
	for index in range(document.frames.size()):
		var frame: Resource = document.frames[index]
		var name := "frame_%04d.png" % (index + 1)
		var image: Image
		if render_frame.is_valid():
			image = await render_frame.call(document, frame)
		else:
			image = document.composite_image(frame.id)
		if image == null:
			return _failed(stage, "Falha ao renderizar o quadro %d." % (index + 1))
		var destination := stage.path_join(name)
		var error: int = write_frame.call(image, destination) if write_frame.is_valid() else image.save_png(destination)
		if error != OK:
			return _failed(stage, "Falha ao gravar o quadro %d. A sequência anterior foi preservada." % (index + 1))
		var file := FileAccess.open(destination, FileAccess.READ)
		if file == null or Store.png_dimensions(file.get_buffer(24)) != document.dimensions:
			return _failed(stage, "Falha ao conferir o PNG do quadro %d." % (index + 1))
		metadata.frames.append({"file": name, "frame_id": frame.id, "duration_ticks": frame.duration_ticks,
			"duration_seconds": float(frame.duration_ticks) / document.fps})
	var manifest := FileAccess.open(stage.path_join("sequence.json"), FileAccess.WRITE)
	if manifest == null:
		return _failed(stage, "Falha ao gravar os tempos da sequência.")
	manifest.store_string(JSON.stringify(metadata, "\t"))
	manifest.flush()
	var error := manifest.get_error()
	manifest.close()
	if error != OK:
		return _failed(stage, "Falha ao concluir os tempos da sequência.")
	var backup := Store.temporary_path(path) + ".previous"
	if exists and DirAccess.rename_absolute(path, backup) != OK:
		return _failed(stage, "Não foi possível substituir a sequência anterior.")
	if DirAccess.rename_absolute(stage, path) != OK:
		var message := "Falha ao publicar a sequência."
		if exists and DirAccess.rename_absolute(backup, path) != OK:
			message += " A versão anterior permanece em: " + backup
		return _failed(stage, message)
	if exists and (not _owned(backup) or not _cleanup(backup)):
		return {"warning": "Sequência exportada; a cópia anterior permanece em: " + backup}
	return {"path": path, "frames": document.frames.size()}
