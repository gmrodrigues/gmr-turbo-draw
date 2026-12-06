extends Control

const DrawingDocument = preload("res://scripts/model/drawing_document.gd")
const PenDiagnostics = preload("res://scripts/drawing/pen_diagnostics.gd")
const LayerPanel = preload("res://scripts/ui/layer_panel.gd")
const FileWorkflow = preload("res://scripts/ui/file_workflow.gd")
const Timeline = preload("res://scripts/ui/timeline.gd")
const Playback = preload("res://scripts/animation/playback.gd")
const ColorHistory = preload("res://scripts/ui/color_history.gd")
const PickerLoupe = preload("res://scripts/ui/picker_loupe.gd")
const HelpGuide = preload("res://scripts/ui/help_guide.gd")
const CanvasView = preload("res://scripts/ui/canvas_view.gd")
var canvas: Control
var document_info: Label
var zoom_info: Label
var new_dialog: ConfirmationDialog
var width_input: LineEdit
var height_input: LineEdit
var error_label: Label
var diagnostics := PenDiagnostics.new()
var pen_info: Label
var history_info: Label
var undo_button: Button
var redo_button: Button
var brush_button: Button
var eraser_button: Button
var color_button: ColorPickerButton
var size_input: SpinBox
var opacity_input: SpinBox
var pressure_input: OptionButton
var layer_panel: VBoxContainer
var files: Node
var timeline: VBoxContainer
var playback: Node
var help_guide: Node
var color_history: VBoxContainer
var picker_loupe: VBoxContainer

func _ready() -> void:
	Input.use_accumulated_input = false
	get_tree().auto_accept_quit = false
	var app_theme := Theme.new()
	app_theme.default_font_size = 15
	theme = app_theme
	var background := ColorRect.new()
	background.color = Color("222938")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var brand := label("TURBO DRAW", 22)
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(brand)
	header.add_child(label("ESTÚDIO 2D  /  M5", 13))
	var menus := HBoxContainer.new()
	column.add_child(menus)
	var file_menu := MenuButton.new()
	file_menu.text = "Arquivo"
	menus.add_child(file_menu)
	var popup := file_menu.get_popup()
	popup.add_item("Novo documento · Ctrl+N", 0)
	popup.add_item("Salvar · Ctrl+S", 1)
	popup.add_item("Abrir projeto · Ctrl+O", 3)
	popup.add_item("Salvar como · Ctrl+Shift+S", 4)
	popup.add_separator()
	popup.add_item("Importar PNG como camada", 5)
	popup.add_item("Exportar PNG do quadro", 6)
	popup.add_item("Exportar sequência PNG", 7)
	popup.add_separator()
	popup.add_item("Sair", 2)
	popup.id_pressed.connect(_file_menu)
	menus.add_child(button("Novo documento", show_new_document))
	menus.add_child(button("Ajustar · F", fit_canvas))
	menus.add_child(button("100% · 1", reset_canvas))
	menus.add_child(button("Ajuda · F1", func(): help_guide.show_guide()))
	zoom_info = label("—", 14)
	menus.add_child(zoom_info)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	column.add_child(body)
	var left_column := VBoxContainer.new()
	left_column.custom_minimum_size.x = 170
	body.add_child(left_column)
	var tool_scroll := ScrollContainer.new()
	tool_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tool_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_column.add_child(tool_scroll)
	var tools := VBoxContainer.new()
	tools.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_scroll.add_child(tools)
	tools.add_child(label("FERRAMENTAS", 13))
	brush_button = button("Pincel · B", func(): select_tool(false))
	brush_button.toggle_mode = true
	brush_button.button_pressed = true
	tools.add_child(brush_button)
	eraser_button = button("Borracha · E", func(): select_tool(true))
	eraser_button.toggle_mode = true
	tools.add_child(eraser_button)
	tools.add_child(label("Cor", 13))
	color_button = ColorPickerButton.new()
	color_button.color = Color("293b69")
	color_button.custom_minimum_size.y = 32
	color_button.color_changed.connect(choose_color)
	tools.add_child(color_button)
	color_history = ColorHistory.new()
	tools.add_child(color_history)
	color_history.color_selected.connect(choose_color)
	tools.add_child(label("Tamanho · px", 13))
	size_input = SpinBox.new()
	size_input.min_value = 1
	size_input.max_value = 128
	size_input.value = 20
	size_input.value_changed.connect(func(value: float): canvas.brush_size = value)
	tools.add_child(size_input)
	tools.add_child(label("Opacidade · %", 13))
	opacity_input = SpinBox.new()
	opacity_input.min_value = 0
	opacity_input.max_value = 100
	opacity_input.value = 100
	opacity_input.value_changed.connect(func(value: float): canvas.brush_opacity = value / 100.0)
	tools.add_child(opacity_input)
	tools.add_child(label("Pressão da caneta", 13))
	pressure_input = OptionButton.new()
	for mode in ["Desligada", "Tamanho", "Opacidade"]:
		pressure_input.add_item(mode)
	pressure_input.select(1)
	pressure_input.item_selected.connect(func(index: int): canvas.pressure_mode = index)
	tools.add_child(pressure_input)
	var navigation := VBoxContainer.new()
	left_column.add_child(navigation)
	navigation.add_child(label("NAVEGAÇÃO", 13))
	navigation.add_child(label("Ctrl: esboço\nAlt: conta-gotas\nEsc: borracha\nShift: pintura · Tab: sombra\nRoda: zoom · Meio: pan\nEspaço: iniciar/parar\nF: ajustar · 1: 100%", 13))
	canvas = CanvasView.new()
	canvas.name = "CanvasView"
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(canvas)
	canvas.input_sample.connect(_pen_sample)
	canvas.stroke_finished.connect(diagnostics.stroke_finished)
	canvas.temporary_eraser_changed.connect(_update_tool_buttons)
	canvas.view_changed.connect(func(): zoom_info.text = "%d%%" % roundi(canvas.zoom * 100) if canvas.document != null else "—")
	var right_column := VBoxContainer.new()
	right_column.custom_minimum_size.x = 230
	body.add_child(right_column)
	picker_loupe = PickerLoupe.new()
	right_column.add_child(picker_loupe)
	var sidebar := ScrollContainer.new()
	sidebar.custom_minimum_size.x = 230
	sidebar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_column.add_child(sidebar)
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar.add_child(panel)
	canvas.picker_changed.connect(func(active: bool): picker_loupe.visible = active)
	canvas.picker_sample.connect(picker_loupe.update_sample)
	canvas.color_picked.connect(choose_color)
	panel.add_child(label("DOCUMENTO", 13))
	document_info = label("Nenhum documento", 14)
	panel.add_child(document_info)
	panel.add_child(HSeparator.new())
	layer_panel = LayerPanel.new()
	layer_panel.operation_requested.connect(_edit_action)
	panel.add_child(layer_panel)
	canvas.sketch_override_changed.connect(layer_panel.set_sketch_override)
	panel.add_child(HSeparator.new())
	panel.add_child(label("HISTÓRICO", 13))
	undo_button = button("Desfazer · Ctrl+Z", undo)
	redo_button = button("Refazer · Ctrl+Y", redo)
	panel.add_child(undo_button)
	panel.add_child(redo_button)
	history_info = label("0 operações", 13)
	panel.add_child(history_info)
	panel.add_child(HSeparator.new())
	panel.add_child(label("ENTRADA DA CANETA", 13))
	pen_info = label("Mova a caneta na tela\npara ver os valores.", 12)
	panel.add_child(pen_info)
	panel.add_child(HSeparator.new())
	panel.add_spacer(false)
	timeline = Timeline.new()
	column.add_child(timeline)
	playback = Playback.new()
	add_child(playback)
	timeline.operation_requested.connect(_edit_action)
	timeline.play_requested.connect(toggle_preview)
	timeline.onion_changed.connect(func(enabled: bool, opacity: float):
		canvas.onion_enabled = enabled
		canvas.onion_opacity = opacity
		canvas.queue_redraw())
	playback.frame_shown.connect(func(identifier: int):
		canvas.show_frame(identifier)
		timeline.show_preview(identifier))
	playback.changed.connect(_preview_changed)
	column.add_child(label("Ctrl+S: salvar projeto  •  Arquivo: abrir / importar / exportar  •  Ctrl+N: novo", 13))
	files = FileWorkflow.new()
	add_child(files)
	files.setup(self)
	help_guide = HelpGuide.new()
	add_child(help_guide)
	help_guide.setup(self)
	call_deferred("_show_startup_guide")
	_update_history()
	if "--self-test" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/validation/package_smoke.gd").new())
	if "--pen-test" in OS.get_cmdline_user_args():
		call_deferred("_start_pen_test")

func _show_startup_guide() -> void:
	# Embedded test editors are not the launched application scene.
	if get_tree().current_scene == self and "--self-test" not in OS.get_cmdline_user_args() and "--pen-test" not in OS.get_cmdline_user_args():
		help_guide.show_guide()

func label(text: String, font_size: int) -> Label:
	var item := Label.new()
	item.text = text
	item.add_theme_font_size_override("font_size", font_size)
	return item

func button(text: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = text
	item.pressed.connect(action)
	return item

func show_new_document() -> void:
	files.request_action(_show_new_dialog)

func _show_new_dialog() -> void:
	if new_dialog == null:
		_build_dialog()
	error_label.text = ""
	new_dialog.popup_centered(Vector2i(420, 280))
	width_input.grab_focus()
	width_input.select_all()

func _build_dialog() -> void:
	new_dialog = ConfirmationDialog.new()
	new_dialog.title = "Novo documento"
	new_dialog.ok_button_text = "Criar documento"
	new_dialog.cancel_button_text = "Cancelar"
	new_dialog.dialog_hide_on_ok = false
	add_child(new_dialog)
	var fields := VBoxContainer.new()
	fields.add_theme_constant_override("separation", 10)
	new_dialog.add_child(fields)
	fields.add_child(label("Dimensões em pixels · 1 a 8192", 15))
	fields.add_child(label("Largura", 14))
	width_input = LineEdit.new()
	width_input.text = "1920"
	fields.add_child(width_input)
	fields.add_child(label("Altura", 14))
	height_input = LineEdit.new()
	height_input.text = "1080"
	fields.add_child(height_input)
	error_label = label("", 14)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.custom_minimum_size = Vector2(360, 44)
	error_label.add_theme_color_override("font_color", Color("ff9a9a"))
	fields.add_child(error_label)
	new_dialog.confirmed.connect(create_document)
	width_input.text_submitted.connect(func(_text: String): height_input.grab_focus())
	height_input.text_submitted.connect(func(_text: String): create_document())

func create_document() -> void:
	var message := DrawingDocument.validation_error(width_input.text, height_input.text)
	error_label.text = message
	if not message.is_empty():
		return
	var document := DrawingDocument.new()
	document.dimensions = Vector2i(width_input.text.to_int(), height_input.text.to_int())
	install_document(document, "")
	new_dialog.hide()
	canvas.grab_focus()

func _input(event: InputEvent) -> void:
	# Handle Space before focused buttons consume it as ui_accept.
	if event is InputEventKey and event.keycode == KEY_SPACE:
		_unhandled_key_input(event)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if (new_dialog != null and new_dialog.visible) or files.file_dialog.visible or files.unsaved_dialog.visible or files.error_dialog.visible or files.sequence_dialog.visible or files.overwrite_sequence_dialog.visible:
		return
	for popup in get_window().get_embedded_subwindows():
		if popup.visible:
			return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	if event.keycode == KEY_F1:
		help_guide.show_guide()
	elif (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE) and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
		toggle_preview()
	elif event.ctrl_pressed and event.keycode == KEY_S:
		if event.shift_pressed:
			files.choose("save")
		else:
			files.save()
	elif event.ctrl_pressed and event.keycode == KEY_O:
		files.choose("open")
	elif event.ctrl_pressed and event.keycode == KEY_Z:
		if event.shift_pressed:
			redo()
		else:
			undo()
	elif event.ctrl_pressed and event.keycode == KEY_Y:
		redo()
	elif event.keycode == KEY_B and not event.ctrl_pressed and not event.alt_pressed:
		select_tool(false)
	elif event.keycode == KEY_E and not event.ctrl_pressed and not event.alt_pressed:
		select_tool(true)
	elif event.ctrl_pressed and event.keycode == KEY_N:
		show_new_document()
	elif event.keycode == KEY_F and not event.ctrl_pressed and not event.alt_pressed:
		fit_canvas()
	elif event.keycode == KEY_1 and not event.ctrl_pressed and not event.alt_pressed:
		reset_canvas()
	else:
		return
	get_viewport().set_input_as_handled()

func fit_canvas() -> void:
	canvas.fit_document()

func reset_canvas() -> void:
	canvas.actual_size()

func choose_color(value: Color) -> void:
	canvas.brush_color = value
	color_button.color = value
	color_history.choose(value)

func select_tool(erasing: bool) -> void:
	canvas.finish_stroke()
	canvas.eraser = erasing
	_update_tool_buttons()

func _update_tool_buttons(_temporary := false) -> void:
	var erasing: bool = canvas.eraser or canvas.escape_held
	brush_button.button_pressed = not erasing
	eraser_button.button_pressed = erasing

func undo() -> void:
	if playback.playing:
		return
	canvas.finish_stroke()
	if canvas.document != null:
		canvas.document.undo()

func redo() -> void:
	if playback.playing:
		return
	canvas.finish_stroke()
	if canvas.document != null:
		canvas.document.redo()

func _update_history() -> void:
	var document = canvas.document
	undo_button.disabled = document == null or document.undo_stack.is_empty()
	redo_button.disabled = document == null or document.redo_stack.is_empty()
	history_info.text = "%d operações" % document.undo_stack.size() if document != null else "0 operações"
	update_document_info()

func _pen_sample(info: Dictionary) -> void:
	diagnostics.record(info)
	if info.kind == "motion":
		pen_info.text = "Pressão: %.2f\nInclinação: %.2f, %.2f\nPonta invertida: %s" % [info.pressure, info.tilt_x, info.tilt_y, "sim" if info.inverted else "não"]

func _start_pen_test() -> void:
	diagnostics.start()
	show_new_document()
	width_input.text = "1024"
	height_input.text = "768"
	create_document()
	size_input.value = 40
	print("PEN_TEST_REPORT: ", ProjectSettings.globalize_path(diagnostics.path))

func _exit_tree() -> void:
	if is_instance_valid(canvas):
		canvas.finish_stroke()
	diagnostics.save()

func install_document(document: Resource, path: String) -> void:
	stop_preview()
	if canvas.document != null:
		canvas.document.history_changed.disconnect(_update_history)
	canvas.set_document(document)
	files.document_path = path
	color_history.set_document(document)
	choose_color(document.last_chosen_color)
	document.history_changed.connect(_update_history)
	layer_panel.bind(document)
	timeline.bind(document)
	playback.bind(document)
	_update_history()
	canvas.grab_focus()

func update_document_info() -> void:
	if canvas.document == null or files == null:
		return
	var document: Resource = canvas.document
	var title: String = files.document_path.get_file() if not files.document_path.is_empty() else "Sem título"
	var marker: String = " *" if document.is_modified() else ""
	document_info.text = "%s%s\n%d × %d px" % [title.left(28), marker, document.dimensions.x, document.dimensions.y]
	get_window().title = "%s%s — GMR Turbo Draw" % [title, marker]

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and files != null:
		files.request_quit()

func _file_menu(id: int) -> void:
	match id:
		0:
			show_new_document()
		1:
			files.save()
		2:
			files.request_quit()
		3:
			files.choose("open")
		4:
			files.choose("save")
		5:
			files.choose("import")
		6:
			files.choose("export")
		7:
			files.choose_sequence()

func _edit_action(action: Callable) -> void:
	stop_preview()
	canvas.finish_stroke()
	action.call()

func toggle_preview() -> void:
	canvas.finish_stroke()
	if playback.playing:
		playback.stop()
	else:
		playback.start()

func stop_preview() -> void:
	if playback != null:
		playback.stop()

func _preview_changed() -> void:
	canvas.editing_enabled = not playback.playing
	timeline.playing = playback.playing
	timeline.refresh()
	layer_panel.editing_enabled = not playback.playing
	layer_panel.refresh()
	undo_button.disabled = playback.playing or canvas.document == null or canvas.document.undo_stack.is_empty()
	redo_button.disabled = playback.playing or canvas.document == null or canvas.document.redo_stack.is_empty()
	if playback.playing:
		canvas.show_frame(playback.displayed_frame_id)
		timeline.show_preview(playback.displayed_frame_id)
	else:
		canvas.show_frame(-1)
