extends Node

const WebFiles = preload("res://scripts/io/web_files.gd")
const Bake = preload("res://scripts/io/lighting_bake.gd")
const SurfaceExport = preload("res://scripts/io/surface_export.gd")
const Surface = preload("res://scripts/drawing/surface_maps.gd")
const Store = preload("res://scripts/io/project_store.gd")
const Sequence = preload("res://scripts/io/sequence_export.gd")
const Images = preload("res://scripts/io/image_io.gd")
var web_files: RefCounted
var editor: Control
var document_path := ""
var file_dialog: FileDialog
var unsaved_dialog: ConfirmationDialog
var error_dialog: AcceptDialog
var purpose := ""
var pending_action: Callable
var quit_callback: Callable
var last_error := ""
var sequence_dialog: ConfirmationDialog
var sequence_name: LineEdit
var overwrite_sequence_dialog: ConfirmationDialog
var sequence_parent := ""
var sequence_path := ""
var sequence_lit := false
var project_dialog: AcceptDialog
var project_job: Dictionary = {}

func setup(host: Control) -> void:
	editor = host
	if OS.has_feature("web"):
		web_files = WebFiles.new(self)
	quit_callback = func(): editor.get_tree().quit()
	file_dialog = FileDialog.new()
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.use_native_dialog = false
	file_dialog.file_selected.connect(_selected)
	file_dialog.canceled.connect(func(): pending_action = Callable())
	add_child(file_dialog)
	for dialog in file_dialog.find_children("*", "AcceptDialog", true, false):
		dialog.dialog_autowrap = true
		dialog.get_label().custom_minimum_size.x = 420
	unsaved_dialog = ConfirmationDialog.new()
	unsaved_dialog.dialog_autowrap = true
	unsaved_dialog.title = "Salvar alterações?"
	unsaved_dialog.dialog_text = "O documento foi alterado. Salve antes de continuar ou escolha descartar."
	unsaved_dialog.ok_button_text = "Salvar"
	unsaved_dialog.cancel_button_text = "Cancelar"
	unsaved_dialog.add_button("Descartar", true, "discard")
	unsaved_dialog.confirmed.connect(func():
		unsaved_dialog.hide()
		save())
	unsaved_dialog.custom_action.connect(func(action: StringName):
		if action == "discard":
			unsaved_dialog.hide()
			_continue())
	unsaved_dialog.canceled.connect(func(): pending_action = Callable())
	add_child(unsaved_dialog)
	error_dialog = AcceptDialog.new()
	error_dialog.dialog_autowrap = true
	error_dialog.title = "Não foi possível concluir"
	add_child(error_dialog)
	project_dialog = AcceptDialog.new()
	project_dialog.title = "Projeto Turbo Draw"
	project_dialog.ok_button_text = "Cancelar"
	project_dialog.dialog_hide_on_ok = false
	project_dialog.confirmed.connect(_cancel_project_job)
	project_dialog.canceled.connect(_cancel_project_job)
	add_child(project_dialog)
	file_dialog.dir_selected.connect(_sequence_parent_selected)
	sequence_dialog = ConfirmationDialog.new()
	sequence_dialog.title = "Exportar sequência PNG"
	sequence_dialog.ok_button_text = "Exportar"
	sequence_dialog.cancel_button_text = "Cancelar"
	sequence_dialog.dialog_hide_on_ok = false
	sequence_name = LineEdit.new()
	sequence_name.text = "Animacao"
	sequence_name.placeholder_text = "Nome da pasta da sequência"
	sequence_name.custom_minimum_size = Vector2(360, 36)
	sequence_dialog.add_child(sequence_name)
	sequence_dialog.confirmed.connect(_confirm_sequence_name)
	sequence_name.text_submitted.connect(func(_text: String): _confirm_sequence_name())
	add_child(sequence_dialog)
	overwrite_sequence_dialog = ConfirmationDialog.new()
	overwrite_sequence_dialog.dialog_autowrap = true
	overwrite_sequence_dialog.title = "Substituir sequência?"
	overwrite_sequence_dialog.ok_button_text = "Substituir"
	overwrite_sequence_dialog.cancel_button_text = "Cancelar"
	overwrite_sequence_dialog.confirmed.connect(func(): _selected_sequence(sequence_path, true))
	add_child(overwrite_sequence_dialog)

func request_action(action: Callable) -> void:
	if not project_job.is_empty():
		return
	editor.stop_preview()
	editor.canvas.finish_stroke()
	if editor.canvas.document != null and editor.canvas.document.is_modified():
		pending_action = action
		unsaved_dialog.popup_centered(Vector2i(500, 180))
	else:
		action.call()

func _continue() -> void:
	var action := pending_action
	pending_action = Callable()
	if action.is_valid():
		action.call()

func request_quit() -> void:
	request_action(quit_callback)

func choose(intent: String) -> void:
	if not project_job.is_empty():
		return
	editor.stop_preview()
	editor.canvas.finish_stroke()
	if intent in ["save", "export", "export_lit", "export_surface", "import", "import_normal"] and editor.canvas.document == null:
		show_error("Crie ou abra um documento primeiro.")
		return
	purpose = intent
	if web_files != null:
		web_files.choose(intent)
		return
	file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if intent in ["save", "export", "export_lit", "export_surface"] else FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.filters = PackedStringArray(["*.tdraw;Projeto Turbo Draw"]) if intent in ["open", "save"] else PackedStringArray(["*.png;Imagem PNG"])
	if intent == "export_surface":
		file_dialog.filters = PackedStringArray(["*.zip;Canais de iluminação"])
	file_dialog.current_file = ""
	if intent == "save":
		if not document_path.is_empty():
			file_dialog.current_dir = document_path.get_base_dir()
		file_dialog.current_file = document_path.get_file() if not document_path.is_empty() else "Sem titulo.tdraw"
	elif intent in ["export", "export_lit"]:
		file_dialog.current_file = "Desenho-iluminado.png" if intent == "export_lit" else "Desenho.png"
	elif intent == "export_surface":
		file_dialog.current_file = "Canais-de-iluminacao.zip"
	file_dialog.popup_centered_clamped(Vector2i(760, 520), 0.9)

func _selected(path: String) -> void:
	file_dialog.hide()
	match purpose:
		"open": open_interactive(path)
		"save": save_interactive(path)
		"import": import_from(path)
		"import_normal": import_normal_from(path)
		"export": export_base_selected(path)
		"export_lit": export_lit_to(path)
		"export_surface": export_surface_to(path)

func save() -> void:
	if not project_job.is_empty():
		return
	if document_path.is_empty():
		choose("save")
	else:
		save_interactive(document_path)

func _begin_project_job(phase: String) -> bool:
	if not project_job.is_empty():
		return false
	editor.stop_preview()
	editor.canvas.finish_stroke()
	editor.canvas.editing_enabled = false
	project_job = {"phase": phase, "tiles": 0, "total": 0, "cancelled": false,
		"tree": get_tree(), "deadline": Time.get_ticks_usec() + 6000, "update": _update_project_job}
	return true

func _update_project_job() -> void:
	if project_job.cancelled:
		return
	var progress := "%d blocos" % project_job.tiles
	if project_job.total > 0:
		progress = "%d / %d blocos" % [project_job.tiles, project_job.total]
	project_dialog.dialog_text = "%s…\n%s" % [project_job.phase, progress]
	if not project_dialog.visible:
		project_dialog.popup_centered(Vector2i(380, 145))

func _cancel_project_job() -> void:
	if not project_job.is_empty():
		project_job.cancelled = true
		project_dialog.hide()

func _finish_project_job() -> bool:
	var cancelled: bool = project_job.cancelled
	project_dialog.hide()
	project_job.clear()
	editor.canvas.editing_enabled = true
	return cancelled

func save_interactive(path: String) -> void:
	var document: Resource = editor.canvas.document
	if document == null:
		show_error("Não há documento para salvar.")
		return
	if not _begin_project_job("Salvando projeto"):
		return
	var error := await Store.save_project_interactive(document, path, project_job)
	if _finish_project_job():
		pending_action = Callable()
		return
	_saved(path, error)

func save_to(path: String) -> bool:
	editor.stop_preview()
	editor.canvas.finish_stroke()
	if editor.canvas.document == null:
		show_error("Não há documento para salvar.")
		return false
	return _saved(path, Store.save_project(editor.canvas.document, path))

func _saved(path: String, error: String) -> bool:
	if not error.is_empty():
		pending_action = Callable()
		show_error(error)
		return false
	document_path = path
	if web_files != null:
		web_files.download(path)
	editor.canvas.document.mark_saved()
	editor.update_document_info()
	_continue()
	return true

func open_interactive(path: String) -> void:
	if not _begin_project_job("Abrindo projeto"):
		return
	var result := await Store.read_project_interactive(path, project_job)
	if not _finish_project_job():
		_opened(path, result)

func open_from(path: String) -> bool:
	editor.stop_preview()
	editor.canvas.finish_stroke()
	return _opened(path, Store.read_project(path))

func _opened(path: String, result: Dictionary) -> bool:
	if result.has("error"):
		show_error(result.error)
		return false
	request_action(func():
		editor.install_document(result.document, path))
	return true

func import_from(path: String) -> bool:
	editor.stop_preview()
	editor.canvas.finish_stroke()
	if editor.canvas.document == null:
		show_error("Crie ou abra um documento antes de importar.")
		return false
	var document: Resource = editor.canvas.document
	if document.layers.size() >= document.MAX_LAYERS:
		show_error("O documento já tem 128 camadas.")
		return false
	var result := Images.read_png_layer(path, document.dimensions)
	if result.has("error"):
		show_error(result.error)
		return false
	document.add_layer(result.name, result.tiles)
	return true

func import_normal_from(path: String) -> bool:
	var document: Resource = editor.canvas.document
	if document == null:
		show_error("Crie ou abra um documento antes de importar normais.")
		return false
	if not document.active_layer().reference_scene.is_empty():
		show_error("Selecione uma camada 2D para importar normais.")
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > Store.MAX_ARCHIVE_BYTES or Store.png_dimensions(file.get_buffer(24)) != document.dimensions:
		show_error("O PNG de normais precisa ter as dimensões exatas da página.")
		return false
	file.seek(0)
	var image := Image.new()
	if image.load_png_from_buffer(file.get_buffer(file.get_length())) != OK:
		show_error("Não foi possível ler o PNG de normais.")
		return false
	var tiles := Surface.imported_tiles(image, document.dimensions)
	document.replace_surface(document.active_layer(), "normal", tiles)
	return true

func export_to(path: String) -> bool:
	editor.stop_preview()
	editor.canvas.finish_stroke()
	if editor.canvas.document == null:
		show_error("Não há documento para exportar.")
		return false
	var error := Images.export_png(editor.canvas.document, path)
	if not error.is_empty():
		show_error(error)
		return false
	if web_files != null:
		web_files.download(path, "image/png")
	return true

func export_base_selected(path: String) -> void:
	var document: Resource = editor.canvas.document
	if document == null:
		return
	if document.frame_has_references(document.active_frame()):
		await export_lit_to(path, false)
	else:
		export_to(path)

func export_lit_to(path: String, illuminated := true) -> void:
	if editor.canvas.document == null or not _begin_project_job("Renderizando PNG iluminado"):
		return
	var document: Resource = editor.canvas.document
	_update_project_job()
	var image := await Bake.image_for_frame(document, document.active_frame(), get_tree(), illuminated)
	if _finish_project_job():
		return
	if image == null:
		show_error("Não foi possível renderizar a aparência iluminada.")
		return
	var message := Images.write_png(image, path)
	if not message.is_empty():
		show_error(message)
	elif web_files != null:
		web_files.download(path, "image/png")

func export_surface_to(path: String) -> void:
	if editor.canvas.document == null or not _begin_project_job("Exportando canais de iluminação"):
		return
	_update_project_job()
	var message := await SurfaceExport.write_archive(editor.canvas.document, path, project_job)
	if _finish_project_job():
		return
	if not message.is_empty():
		show_error(message)
	elif web_files != null:
		web_files.download(path, "application/zip")

func show_error(message: String) -> void:
	last_error = message
	error_dialog.dialog_text = message
	error_dialog.popup_centered_clamped(Vector2i(520, 180), 0.9)

func needs_reference_export() -> bool:
	var document: Resource = editor.canvas.document
	if document != null:
		for frame in document.frames:
			if document.frame_has_references(frame):
				return true
	return false

func choose_sequence(lit := false) -> void:
	editor.stop_preview()
	editor.canvas.finish_stroke()
	if editor.canvas.document == null:
		show_error("Crie ou abra um documento primeiro.")
		return
	sequence_lit = lit
	if web_files != null:
		web_files.sequence(lit)
		return
	sequence_dialog.title = "Exportar sequência iluminada" if lit else "Exportar sequência PNG"
	purpose = "sequence"
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	file_dialog.filters = PackedStringArray()
	file_dialog.current_file = ""
	file_dialog.popup_centered_clamped(Vector2i(760, 520), 0.9)

func _sequence_parent_selected(path: String) -> void:
	if purpose != "sequence":
		return
	file_dialog.hide()
	sequence_parent = path
	sequence_dialog.popup_centered(Vector2i(420, 120))
	sequence_name.grab_focus()
	sequence_name.select_all()

func _confirm_sequence_name() -> void:
	var name := sequence_name.text.strip_edges()
	if name.is_empty() or name in [".", ".."] or "/" in name or "\\" in name:
		show_error("Use um nome de pasta sem barras, diferente de ponto ou dois pontos.")
		return
	sequence_dialog.hide()
	_selected_sequence(sequence_parent.path_join(name))

func _selected_sequence(path: String, overwrite := false) -> void:
	if sequence_lit or needs_reference_export():
		var result := await build_illuminated_sequence(path, overwrite, sequence_lit)
		_show_sequence_result(result, path)
	else:
		sequence_to(path, overwrite)

func build_illuminated_sequence(path: String, overwrite := false, illuminated := true) -> Dictionary:
	if editor.canvas.document == null or not _begin_project_job("Renderizando sequência iluminada"):
		return {}
	var document: Resource = editor.canvas.document
	_update_project_job()
	var result := await Sequence.export_rendered_sequence(document, path, overwrite, Callable(), _render_sequence_frame.bind(illuminated))
	return {} if _finish_project_job() else result

func _render_sequence_frame(document: Resource, frame: Resource, illuminated: bool) -> Image:
	if project_job.cancelled:
		return null
	var image := await Bake.image_for_frame(document, frame, get_tree(), illuminated)
	return null if project_job.cancelled else image

func sequence_to(path: String, overwrite := false) -> bool:
	editor.stop_preview()
	editor.canvas.finish_stroke()
	if editor.canvas.document == null:
		show_error("Não há documento para exportar.")
		return false
	var result := Sequence.export_sequence(editor.canvas.document, path, overwrite)
	return _show_sequence_result(result, path)

func _show_sequence_result(result: Dictionary, path: String) -> bool:
	if result.is_empty():
		return false
	if result.has("needs_overwrite"):
		sequence_path = path
		overwrite_sequence_dialog.dialog_text = "Substituir a sequência existente em %s?" % path
		overwrite_sequence_dialog.popup_centered_clamped(Vector2i(520, 180), 0.9)
		return false
	if result.has("error"):
		show_error(result.error)
		return false
	if result.has("warning"):
		show_error(result.warning)
	return true
