extends Control

const ReferenceRender = preload("res://scripts/drawing/reference_render.gd")
const ProjectStore = preload("res://scripts/io/project_store.gd")
const DrawingDocument = preload("res://scripts/model/drawing_document.gd")
const PenDiagnostics = preload("res://scripts/drawing/pen_diagnostics.gd")
const LightingPanel = preload("res://scripts/ui/lighting_panel.gd")
const LayerPanel = preload("res://scripts/ui/layer_panel.gd")
const FileWorkflow = preload("res://scripts/ui/file_workflow.gd")
const Timeline = preload("res://scripts/ui/timeline.gd")
const Playback = preload("res://scripts/animation/playback.gd")
const ColorHistory = preload("res://scripts/ui/color_history.gd")
const PickerLoupe = preload("res://scripts/ui/picker_loupe.gd")
const HelpGuide = preload("res://scripts/ui/help_guide.gd")
const CanvasView = preload("res://scripts/ui/canvas_view.gd")
const Shape = preload("res://scripts/drawing/shape.gd")
const Grid = preload("res://scripts/model/drawing_grid.gd")
const SHAPE_LABELS := ["Reta", "Retâng.", "Quadr.", "Losango", "Triâng.", "Círculo", "Elipse"]
var context_info: Label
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
var smudge_button: Button
var smoothing_button: Button
var smudge_controls: VBoxContainer
var smudge_size_input: SpinBox
var smudge_strength_input: SpinBox
var smudge_drag_input: SpinBox
var color_button: ColorPickerButton
var size_input: SpinBox
var opacity_input: SpinBox
var softness_input: SpinBox
var pressure_input: OptionButton
var layer_panel: VBoxContainer
var reference_dialog: AcceptDialog
var reference_text: TextEdit
var reference_error: Label
var lighting_panel: VBoxContainer
var files: Node
var timeline: VBoxContainer
var playback: Node
var help_guide: Node
var color_history: VBoxContainer
var picker_loupe: VBoxContainer

var shape_buttons: Array[Button] = []
var fill_input: CheckBox
var coord_info: Label
var grid_visible_input: CheckBox
var grid_magnet_input: CheckBox
var grid_mode_input: OptionButton
var cartesian_box: VBoxContainer
var polar_box: VBoxContainer
var grid_inputs: Dictionary = {}
var syncing_grid := false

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
	column.add_theme_constant_override("separation", 8)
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
	popup.add_item("Exportar PNG da cor base", 6)
	popup.add_item("Exportar sequência PNG da cor base", 7)
	popup.add_item("Exportar PNG iluminado", 8)
	popup.add_item("Exportar sequência iluminada", 9)
	popup.add_item("Exportar canais de iluminação ZIP", 10)
	popup.add_separator()
	popup.add_item("Sair", 2)
	popup.id_pressed.connect(_file_menu)
	menus.add_child(button("Novo documento", show_new_document))
	menus.add_child(button("Ajustar · F", fit_canvas))
	menus.add_child(button("100% · 0", reset_canvas))
	menus.add_child(button("Ajuda · F1", func(): help_guide.show_guide()))
	zoom_info = label("—", 14)
	menus.add_child(zoom_info)
	coord_info = label("", 13)
	menus.add_child(coord_info)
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
	smudge_button = button("Espalhar", func(): select_tool(false, true))
	smudge_button.toggle_mode = true
	smudge_button.tooltip_text = "Arrasta a cor da subcamada ativa. Em Relevo ou Normais, arrasta a altura."
	tools.add_child(smudge_button)
	smoothing_button = button("Suavizar", func(): select_tool(false, false, true))
	smoothing_button.toggle_mode = true
	smoothing_button.tooltip_text = "Reduz transições bruscas na subcamada ativa. Em Relevo ou Normais, suaviza a altura."
	tools.add_child(smoothing_button)
	smudge_controls = VBoxContainer.new()
	smudge_controls.hide()
	tools.add_child(smudge_controls)
	smudge_size_input = _smudge_control("Tamanho do borrão · px", 128, 24, "Largura da área que arrasta o pigmento.")
	smudge_size_input.value_changed.connect(func(value: float): canvas.smudge_size = value)
	smudge_strength_input = _smudge_control("Força · %", 100, 65, "Quanto do pigmento arrastado se mistura com a cor de destino.", 0)
	smudge_strength_input.value_changed.connect(func(value: float): canvas.smudge_strength = value / 100.0)
	smudge_drag_input = _smudge_control("Arraste · %", 100, 60, "Distância de onde a ferramenta puxa o pigmento.")
	smudge_drag_input.value_changed.connect(func(value: float): canvas.smudge_drag = value / 100.0)
	tools.add_child(label("FORMAS", 13))
	var shapes := GridContainer.new()
	shapes.columns = 2
	tools.add_child(shapes)
	for kind in range(Shape.NAMES.size()):
		var shape_button := button(SHAPE_LABELS[kind], select_shape.bind(kind))
		shape_button.toggle_mode = true
		shape_button.tooltip_text = "%s · arraste na página\n1: proporção · 2: a partir do centro · 3: preencher · Esc: cancelar" % Shape.NAMES[kind]
		shape_button.add_theme_font_size_override("font_size", 12)
		shape_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		shape_button.clip_text = true
		shapes.add_child(shape_button)
		shape_buttons.append(shape_button)
	fill_input = CheckBox.new()
	fill_input.text = "Preencher · 3"
	fill_input.toggled.connect(func(value: bool):
		canvas.shape_filled = value
		canvas.queue_redraw()
		_update_context())
	tools.add_child(fill_input)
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
	var softness_label := label("Borda difusa · %", 13)
	softness_label.tooltip_text = "0% mantém a borda firme. Aumente para suavizar a transição nas bordas do pincel."
	tools.add_child(softness_label)
	softness_input = SpinBox.new()
	softness_input.max_value = 100
	softness_input.tooltip_text = "Desenho e relevo têm ajustes de borda independentes."
	softness_input.value_changed.connect(func(value: float): canvas.set_brush_softness(value / 100.0))
	tools.add_child(softness_input)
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
	navigation.add_child(label("Ctrl: esboço\nAlt: conta-gotas\nEsc: borracha\nShift: pintura · Tab: sombra\nA: balde · S: seleção\nRoda: zoom · Meio: pan\nEspaço: iniciar/parar\nF: ajustar · 0: 100%", 13))
	canvas = CanvasView.new()
	canvas.name = "CanvasView"
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(canvas)
	canvas.cursor_moved.connect(_cursor_moved)
	canvas.tool_mode_changed.connect(_update_context)
	canvas.tool_mode_changed.connect(func(): softness_input.set_value_no_signal(canvas.get_brush_softness() * 100.0))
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
	layer_panel.reference_editor_requested.connect(_open_reference_editor)
	layer_panel.reference_raster_requested.connect(_raster_reference)
	panel.add_child(layer_panel)
	lighting_panel = LightingPanel.new()
	lighting_panel.canvas = canvas
	panel.add_child(lighting_panel)
	canvas.sketch_override_changed.connect(layer_panel.set_sketch_override)
	panel.add_child(HSeparator.new())
	_build_grid_panel(panel)
	panel.add_child(HSeparator.new())
	panel.add_child(label("HISTÓRICO", 13))
	undo_button = button("Desfazer · Z", undo)
	redo_button = button("Refazer · X", redo)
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
	context_info = label("", 13)
	context_info.name = "ToolContext"
	context_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(context_info)
	_update_context()
	files = FileWorkflow.new()
	add_child(files)
	files.setup(self)
	lighting_panel.files = files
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
	if not files.project_job.is_empty() or (new_dialog != null and new_dialog.visible) or files.file_dialog.visible or files.unsaved_dialog.visible or files.error_dialog.visible or files.sequence_dialog.visible or files.overwrite_sequence_dialog.visible:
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
	elif event.keycode in [KEY_Z, KEY_X] and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
		if event.keycode == KEY_Z:
			undo()
		else:
			redo()
	elif event.ctrl_pressed and event.keycode == KEY_Z:
		if event.shift_pressed:
			redo()
		else:
			undo()
	elif event.ctrl_pressed and event.keycode == KEY_Y:
		redo()
	elif event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5] and not event.ctrl_pressed and not event.alt_pressed and not event.shift_pressed and not event.meta_pressed:
		if not _context_option(int(event.keycode - KEY_1 + 1)):
			return
	elif event.keycode == KEY_B and not event.ctrl_pressed and not event.alt_pressed:
		select_tool(false)
	elif event.keycode == KEY_E and not event.ctrl_pressed and not event.alt_pressed:
		select_tool(true)
	elif event.ctrl_pressed and event.keycode == KEY_N:
		show_new_document()
	elif event.keycode == KEY_F and not event.ctrl_pressed and not event.alt_pressed:
		fit_canvas()
	elif event.keycode == KEY_0 and not event.ctrl_pressed and not event.alt_pressed:
		reset_canvas()
	else:
		return
	get_viewport().set_input_as_handled()

func _smudge_control(title: String, maximum: int, initial: int, hint: String, minimum := 1) -> SpinBox:
	smudge_controls.add_child(label(title, 13))
	var field := SpinBox.new()
	field.min_value = minimum
	field.max_value = maximum
	field.value = initial
	field.tooltip_text = hint
	smudge_controls.add_child(field)
	return field

func fit_canvas() -> void:
	canvas.fit_document()

func reset_canvas() -> void:
	canvas.actual_size()

func choose_color(value: Color) -> void:
	canvas.brush_color = value
	color_button.color = value
	color_history.choose(value)

func select_tool(erasing: bool, smudging := false, smoothing := false) -> void:
	canvas.finish_stroke()
	canvas.eraser = erasing
	canvas.smudge_enabled = smudging
	canvas.smoothing_enabled = smoothing
	canvas.shape_kind = -1
	_update_tool_buttons()

func select_shape(kind: int) -> void:
	canvas.finish_stroke()
	canvas.eraser = false
	canvas.smudge_enabled = false
	canvas.smoothing_enabled = false
	canvas.shape_kind = kind
	_update_tool_buttons()

func _update_tool_buttons(_temporary := false) -> void:
	brush_button.button_pressed = canvas.shape_kind < 0 and not (canvas.eraser or canvas.escape_held or canvas.smudge_enabled or canvas.smoothing_enabled)
	smudge_button.button_pressed = canvas.smudge_enabled and not canvas.escape_held
	smudge_controls.visible = canvas.smudge_enabled
	smoothing_button.button_pressed = canvas.smoothing_enabled and not canvas.escape_held
	eraser_button.button_pressed = canvas.eraser or canvas.escape_held
	for kind in range(shape_buttons.size()):
		shape_buttons[kind].button_pressed = canvas.shape_kind == kind
	canvas.queue_redraw()
	canvas.tool_mode_changed.emit()

func _build_grid_panel(panel: VBoxContainer) -> void:
	panel.add_child(label("GRADE", 13))
	grid_visible_input = CheckBox.new()
	grid_visible_input.text = "Mostrar grade"
	grid_visible_input.toggled.connect(func(value: bool): set_grid({"visible": value}))
	panel.add_child(grid_visible_input)
	grid_magnet_input = CheckBox.new()
	grid_magnet_input.text = "Ímã da grade"
	grid_magnet_input.toggled.connect(func(value: bool): set_grid({"magnet": value}))
	panel.add_child(grid_magnet_input)
	grid_mode_input = OptionButton.new()
	grid_mode_input.add_item("Cartesiana (x, y)")
	grid_mode_input.add_item("Polar (r, θ)")
	grid_mode_input.item_selected.connect(func(index: int): set_grid({"mode": Grid.MODE_NAMES[index]}))
	panel.add_child(grid_mode_input)
	cartesian_box = VBoxContainer.new()
	panel.add_child(cartesian_box)
	_grid_number(cartesian_box, "spacing_x", "Espaço X · px", Grid.MIN_STEP, Grid.MAX_STEP)
	_grid_number(cartesian_box, "spacing_y", "Espaço Y · px", Grid.MIN_STEP, Grid.MAX_STEP)
	polar_box = VBoxContainer.new()
	panel.add_child(polar_box)
	_grid_number(polar_box, "radius_step", "Passo do raio · px", Grid.MIN_STEP, Grid.MAX_STEP)
	_grid_number(polar_box, "angle_step", "Passo do ângulo · °", Grid.MIN_ANGLE, Grid.MAX_ANGLE)
	_grid_number(panel, "origin_x", "Origem X · px", 0, DrawingDocument.MAX_DIMENSION)
	_grid_number(panel, "origin_y", "Origem Y · px", 0, DrawingDocument.MAX_DIMENSION)
	_sync_grid()

func _grid_number(parent: Container, field: String, title: String, low: float, high: float) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var caption := label(title, 13)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	var input := SpinBox.new()
	input.min_value = low
	input.max_value = high
	input.step = 1
	input.custom_minimum_size.x = 86
	input.value_changed.connect(func(value: float): set_grid({field: value}))
	row.add_child(input)
	grid_inputs[field] = input

func set_grid(values: Dictionary) -> void:
	if syncing_grid:
		return
	if canvas.document == null:
		_sync_grid()
		return
	canvas.cancel_shape()
	var error: String = canvas.document.update_grid(values)
	if not error.is_empty():
		push_warning(error)
	_sync_grid()
	canvas.queue_redraw()
	_update_context()

func _sync_grid() -> void:
	var document: Resource = canvas.document
	var enabled := document != null
	var grid = document.grid if enabled else Grid.new()
	grid_visible_input.set_pressed_no_signal(grid.visible)
	grid_magnet_input.set_pressed_no_signal(grid.magnet)
	grid_mode_input.select(grid.mode)
	var values: Dictionary = grid.to_dictionary()
	# Changing a SpinBox range can clamp and emit value_changed.
	syncing_grid = true
	for field in grid_inputs:
		var input: SpinBox = grid_inputs[field]
		if field == "origin_x" or field == "origin_y":
			input.max_value = document.dimensions[0 if field == "origin_x" else 1] if enabled else DrawingDocument.MAX_DIMENSION
		input.set_value_no_signal(values[field])
		input.editable = enabled
	syncing_grid = false
	for control in [grid_visible_input, grid_magnet_input, grid_mode_input]:
		control.disabled = not enabled
	cartesian_box.visible = grid.mode == Grid.Mode.CARTESIAN
	polar_box.visible = grid.mode == Grid.Mode.POLAR
	_update_context()
	if enabled and canvas.hovering:
		_cursor_moved(canvas.hover_point, true)

func _cursor_moved(point: Vector2, inside: bool) -> void:
	if canvas.document == null or not inside:
		coord_info.text = ""
		return
	coord_info.text = canvas.document.grid.describe(canvas.snap_point(point) if canvas.shape_kind >= 0 else point)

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
	var example_path := OS.get_environment("TURBO_DRAW_PEN_PROJECT")
	if not example_path.is_empty():
		var example := ProjectStore.read_project(example_path)
		if example.has("error"):
			push_error(example.error)
		else:
			install_document(example.document, "")
			lighting_panel.expanded.button_pressed = true
	if canvas.document == null:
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
	lighting_panel.bind(document)
	files.document_path = path
	color_history.set_document(document)
	choose_color(document.last_chosen_color)
	document.history_changed.connect(_update_history)
	layer_panel.bind(document)
	timeline.bind(document)
	playback.bind(document)
	_sync_grid()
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
		8:
			files.choose("export_lit")
		9:
			files.choose_sequence(true)
		10:
			files.choose("export_surface")

func _open_reference_editor() -> void:
	if canvas.document == null or canvas.document.active_layer().reference_scene.is_empty():
		return
	canvas.finish_stroke()
	if reference_dialog == null:
		reference_dialog = AcceptDialog.new()
		reference_dialog.title = "Cena de referência 3D"
		reference_dialog.ok_button_text = "Aplicar"
		reference_dialog.dialog_hide_on_ok = false
		var fields := VBoxContainer.new()
		reference_dialog.add_child(fields)
		reference_text = TextEdit.new()
		reference_text.custom_minimum_size = Vector2(570, 340)
		fields.add_child(reference_text)
		reference_error = Label.new()
		fields.add_child(reference_error)
		reference_dialog.confirmed.connect(_apply_reference_editor)
		add_child(reference_dialog)
	reference_error.text = ""
	reference_text.text = JSON.stringify(canvas.document.active_layer().reference_scene, "	")
	reference_dialog.popup_centered()

func _apply_reference_editor() -> void:
	var value: Variant = JSON.parse_string(reference_text.text)
	if not value is Dictionary or not canvas.document.change_reference(value):
		reference_error.text = "Cena inválida. Confira câmera, luz, IDs e transformações."
		return
	reference_dialog.hide()

func _raster_reference() -> void:
	var document: Resource = canvas.document
	if document == null:
		return
	var layer: Resource = document.active_layer()
	if layer.reference_scene.is_empty():
		return
	var scene: Dictionary = layer.reference_scene.duplicate(true)
	var image := await ReferenceRender.render(scene, document.dimensions, get_tree())
	if image == null:
		files.show_error("Não foi possível renderizar a referência.")
		return
	if canvas.document != document or document.active_layer() != layer or layer.reference_scene != scene:
		return
	document.add_layer((layer.name + " (2D)").left(128), ReferenceRender.split_tiles(image), {}, layer.visible, layer.opacity)

func _edit_action(action: Callable) -> void:
	stop_preview()
	canvas.finish_stroke()
	action.call()

func toggle_preview() -> void:
	canvas.finish_stroke()
	if playback.playing:
		playback.stop()
		return
	if files.needs_reference_export() and not await _prepare_reference_playback():
		return
	playback.start()

func _prepare_reference_playback() -> bool:
	if not files._begin_project_job("Preparando referências 3D"):
		return false
	var document: Resource = canvas.document
	files._update_project_job()
	var ready := true
	for frame in document.frames:
		if files.project_job.cancelled:
			break
		if document.frame_has_references(frame) and not await ReferenceRender.prepare_frame(document, frame, get_tree()):
			ready = false
			break
	if files._finish_project_job():
		return false
	if not ready:
		files.show_error("Não foi possível preparar o render 3D da animação.")
	return ready

func stop_preview() -> void:
	if playback != null:
		playback.stop()

func _preview_changed() -> void:
	call_deferred("_update_context")
	canvas.editing_enabled = not playback.playing
	lighting_panel.refresh()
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

func _context_option(number: int) -> bool:
	if not canvas._tools_available():
		return false
	if canvas.selection_held:
		if number == 1:
			canvas.clear_selection()
		elif number == 2:
			canvas.finish_stroke()
			canvas.bound_selection.select_all(canvas.document.dimensions)
		else:
			return false
	elif canvas.shape_kind < 0:
		if number == 1:
			set_grid({"visible": not canvas.document.grid.visible})
		elif number == 2:
			set_grid({"magnet": not canvas.document.grid.magnet})
		else:
			return false
	else:
		match number:
			1: canvas.shape_proportional = not canvas.shape_proportional
			2: canvas.shape_centered = not canvas.shape_centered
			3:
				if not Shape.closed(canvas.shape_kind):
					return false
				fill_input.button_pressed = not fill_input.button_pressed
			4: set_grid({"visible": not canvas.document.grid.visible})
			5: set_grid({"magnet": not canvas.document.grid.magnet})
			_: return false
	canvas.queue_redraw()
	_update_context()
	return true

func _option_text(number: int, title: String, enabled: bool) -> String:
	return "%d · %s [%s]" % [number, title, "ligado" if enabled else "desligado"]

func _update_context() -> void:
	if context_info == null:
		return
	if canvas.document == null:
		context_info.text = "Crie ou abra um documento para ver as opções da ferramenta."
		return
	if not canvas.editing_enabled:
		context_info.text = "Animação em reprodução · Espaço para parar"
		return
	if canvas.alt_held:
		context_info.text = "Conta-gotas · Clique/arraste para escolher cor · Lupa 4× no painel direito"
		return
	if canvas.area_busy:
		context_info.text = "Calculando região… · Esc cancela sem alterar a tinta"
		return
	if canvas.relief_held:
		if canvas._erasing():
			context_info.text = "Relevo · Borracha"
		else:
			context_info.text = "Relevo · " + _brush_tool_name()
		return
	if canvas.selection_held:
		context_info.text = "Seleção · Pinte para selecionar · Feche no marcador · Dois toques: varinha mágica · 1: limpar · 2: tudo"
		return
	if canvas.area_held:
		context_info.text = "Balde · Clique para " + ("apagar" if canvas._erasing() else "preencher") + " região contígua · Subcamada: " + {"line": "traço", "paint": "pintura", "shadow": "sombra", "sketch": "esboço"}[canvas.current_plane()]
		return
	if canvas.normals_shortcut:
		context_info.text = "Normais da camada · Arraste os controles de luz · Caps Lock para voltar"
		return
	var grid = canvas.document.grid
	var options := PackedStringArray()
	var title := _brush_tool_name()
	if canvas.shape_kind >= 0:
		title = Shape.NAMES[canvas.shape_kind]
		options.append(_option_text(1, "Ângulo de 45°" if canvas.shape_kind == Shape.Kind.LINE else "Proporção", canvas.shape_proportional))
		options.append(_option_text(2, "Do centro", canvas.shape_centered))
		if Shape.closed(canvas.shape_kind):
			options.append(_option_text(3, "Preencher", canvas.shape_filled))
		options.append(_option_text(4, "Grade", grid.visible))
		options.append(_option_text(5, "Ímã", grid.magnet))
	else:
		options.append(_option_text(1, "Grade", grid.visible))
		options.append(_option_text(2, "Ímã das formas", grid.magnet))
	context_info.text = title + "  |  " + "  ·  ".join(options) + ("  |  Números: alternar · Esc: cancelar arrasto" if canvas.shape_kind >= 0 else "  |  A: balde · S: seleção")

func _brush_tool_name() -> String:
	if canvas.eraser:
		return "Borracha"
	if canvas.smudge_enabled:
		return "Espalhar"
	if canvas.smoothing_enabled:
		return "Suavizar"
	return "Pincel"
