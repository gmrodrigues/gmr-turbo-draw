extends VBoxContainer

const Blocker = preload("res://scripts/model/shadow_blocker.gd")
const Lighting = preload("res://scripts/model/drawing_lighting.gd")
const TYPES := ["Ambiente", "Pontual", "Direcional"]
const CHANNELS := ["", "height", "normal", "reflectance"]
const PRESETS := ["Dia", "Noite", "Interior", "Estudo de volume"]

var document: Resource
var canvas: Control
var files: Node
var preset_picker: OptionButton
var surface_picker: OptionButton
var surface_show: CheckBox
var relief_input: SpinBox
var level_input: SpinBox
var strength_input: SpinBox
var gloss_input: SpinBox
var specular_color: ColorPickerButton
var expanded: Button
var controls: VBoxContainer
var light_list: OptionButton
var kind_picker: OptionButton
var enabled_input: CheckBox
var paint_input: CheckBox
var line_input: CheckBox
var details: VBoxContainer
var visibility_input: CheckBox
var color_input: ColorPickerButton
var fields: Dictionary = {}
var blocker_list: OptionButton
var blocker_details: VBoxContainer
var blocker_enabled: CheckBox
var blocker_tint: ColorPickerButton
var blocker_opacity: SpinBox
var blocker_softness: SpinBox
var blocker_status: Label
var alpha_threshold: SpinBox
var alpha_epsilon: SpinBox
var _frame: Resource
var _id := -1
var _syncing := false

func _ready() -> void:
	expanded = Button.new()
	expanded.text = "Iluminação"
	expanded.toggle_mode = true
	expanded.toggled.connect(func(open: bool):
		controls.visible = open
		refresh())
	add_child(expanded)
	controls = VBoxContainer.new()
	controls.hide()
	add_child(controls)
	preset_picker = OptionButton.new()
	for title in PRESETS:
		preset_picker.add_item(title)
	controls.add_child(preset_picker)
	_action(controls, "Aplicar preset de luz", _apply_preset)
	_action(controls, "Redefinir luzes", _reset_lights)
	enabled_input = _check(controls, "Prévia iluminada", _enable)
	paint_input = _check(controls, "Pintura recebe luz", _receive.bind(true))
	line_input = _check(controls, "Traço recebe luz", _receive.bind(false))
	kind_picker = OptionButton.new()
	for title in TYPES:
		kind_picker.add_item(title)
	kind_picker.select(Lighting.Kind.POINT)
	controls.add_child(kind_picker)
	_action(controls, "Adicionar luz", _add)
	light_list = OptionButton.new()
	light_list.item_selected.connect(func(index: int):
		_id = light_list.get_item_id(index)
		refresh())
	controls.add_child(light_list)
	details = VBoxContainer.new()
	controls.add_child(details)
	visibility_input = _check(details, "Visível", _change.bind("visible"))
	color_input = ColorPickerButton.new()
	color_input.edit_alpha = false
	color_input.color_changed.connect(_change.bind("color"))
	details.add_child(color_input)
	_field("intensity", "Intensidade", 0, 4, 0.05)
	_field("x", "X · px", -32768, 32768, 1)
	_field("y", "Y · px", -32768, 32768, 1)
	_field("range", "Alcance · px", 1, 32768, 1)
	_field("height", "Altura virtual", 1, 32768, 1)
	_field("angle", "Direção · °", -180, 180, 1)
	_action(details, "Duplicar luz", _duplicate_light)
	_action(details, "Excluir luz", _remove)
	controls.add_child(HSeparator.new())
	var shadow_help := Label.new()
	shadow_help.text = "Sombra pintada (Tab) pertence à arte. Os bloqueadores projetam sombra das luzes."
	shadow_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(shadow_help)
	_action(controls, "Desenhar bloqueador", _start_blocker)
	_action(controls, "Aplicar contorno", _accept_blocker)
	alpha_threshold = _number(controls, "Alfa mínimo", 1.0, 0.05)
	alpha_threshold.value = 0.5
	alpha_epsilon = _number(controls, "Simplificação · px", 24.0, 0.5)
	alpha_epsilon.value = 4.0
	_action(controls, "Prévia pelo alfa da camada", _preview_alpha)
	blocker_status = Label.new()
	blocker_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(blocker_status)
	blocker_list = OptionButton.new()
	blocker_list.item_selected.connect(func(index: int):
		canvas.blocker_edit_index = index - 1
		refresh())
	controls.add_child(blocker_list)
	blocker_details = VBoxContainer.new()
	controls.add_child(blocker_details)
	blocker_enabled = _check(blocker_details, "Projeta sombra", _set_blocker.bind("visible"))
	blocker_tint = ColorPickerButton.new()
	blocker_tint.edit_alpha = false
	blocker_tint.color_changed.connect(_set_blocker.bind("tint"))
	blocker_details.add_child(blocker_tint)
	blocker_opacity = _blocker_field("Opacidade", "opacity", 1.0, 0.05)
	blocker_softness = _blocker_field("Suavização · px", "softness", 24.0, 1.0)
	_action(blocker_details, "Excluir bloqueador", _delete_blocker)
	controls.add_child(HSeparator.new())
	surface_picker = OptionButton.new()
	for title in ["Desenho", "Pintar relevo · Q", "Ver normais", "Pintar reflexo"]:
		surface_picker.add_item(title)
	surface_picker.item_selected.connect(func(_index: int): _surface_mode())
	controls.add_child(surface_picker)
	var normal_hint := Label.new()
	normal_hint.text = "Normais RGB: R → direita, G → baixo, B → observador."
	normal_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(normal_hint)
	surface_show = _check(controls, "Mostrar canal", func(_value: bool): _surface_mode())
	level_input = _number(controls, "Valor do pincel", 1.0, 0.05)
	level_input.value = 1.0
	level_input.value_changed.connect(func(value: float): canvas.surface_level = value)
	relief_input = _number(controls, "Intensidade do relevo", 32.0, 0.25)
	relief_input.value_changed.connect(_surface_property.bind("relief_strength"))
	strength_input = _number(controls, "Reflexo de base", 1.0, 0.05)
	strength_input.value_changed.connect(_surface_property.bind("specular_strength"))
	gloss_input = _number(controls, "Brilho", 1.0, 0.05)
	gloss_input.value_changed.connect(_surface_property.bind("specular_gloss"))
	specular_color = ColorPickerButton.new()
	specular_color.edit_alpha = false
	specular_color.color_changed.connect(_surface_property.bind("specular_tint"))
	controls.add_child(specular_color)
	_action(controls, "Importar PNG de normais", func(): files.choose("import_normal"))
	_action(controls, "Restaurar material", _reset_surface)
	refresh()

func bind(value: Resource) -> void:
	if document != null:
		document.layers_changed.disconnect(refresh)
		document.frames_changed.disconnect(refresh)
		document.lighting_changed.disconnect(refresh)
	document = value
	if document != null:
		document.layers_changed.connect(refresh)
		document.frames_changed.connect(refresh)
		document.lighting_changed.connect(refresh)
	refresh()

func refresh() -> void:
	if expanded == null:
		return
	var editable: bool = document != null and canvas.editing_enabled
	expanded.disabled = not editable
	controls.visible = editable and expanded.button_pressed
	if not controls.visible:
		canvas.editable_light_id = -1
		canvas.blocker_edit_index = -1
		canvas.cancel_blocker_outline()
		if not canvas.surface_channel.is_empty():
			canvas.set_surface_channel("", false)
		canvas.queue_redraw()
		return
	_syncing = true
	var frame: Resource = document.active_frame()
	if _frame != frame:
		_frame = frame
		_id = -1
		canvas.blocker_edit_index = -1
		canvas.cancel_blocker_outline()
	var lighting: Resource = frame.lighting
	enabled_input.set_pressed_no_signal(lighting != null and lighting.enabled)
	enabled_input.disabled = lighting == null
	var layer: Resource = document.active_layer()
	var reference: bool = not layer.reference_scene.is_empty()
	paint_input.disabled = reference
	line_input.disabled = reference
	surface_picker.disabled = reference
	specular_color.disabled = reference
	for input in [relief_input, strength_input, gloss_input]:
		input.editable = not reference
	if reference and not canvas.surface_channel.is_empty():
		canvas.set_surface_channel("", false)
	paint_input.set_pressed_no_signal(layer.paint_receives_light)
	line_input.set_pressed_no_signal(layer.line_receives_light)
	relief_input.set_value_no_signal(layer.relief_strength)
	strength_input.set_value_no_signal(layer.specular_strength)
	gloss_input.set_value_no_signal(layer.specular_gloss)
	specular_color.color = layer.specular_tint
	if canvas.surface_channel.is_empty() and surface_picker.selected != 0:
		surface_picker.select(0)
	var lights: Array = lighting.lights() if lighting != null else []
	light_list.clear()
	var selected := -1
	for index in range(lights.size()):
		var light: Dictionary = lights[index]
		light_list.add_item("%s %d" % [TYPES[light.kind], light.id], light.id)
		if light.id == _id:
			selected = index
	if selected < 0 and not lights.is_empty():
		selected = 0
	var current: Dictionary = lights[selected] if selected >= 0 else {}
	_id = current.get("id", -1)
	canvas.editable_light_id = _id
	canvas.queue_redraw()
	details.visible = not current.is_empty()
	if details.visible:
		light_list.select(selected)
		visibility_input.set_pressed_no_signal(current.visible)
		color_input.color = current.color
		fields.intensity.value = current.intensity
		fields.x.value = current.position.x
		fields.y.value = current.position.y
		fields.range.value = current.range
		fields.height.value = current.height
		fields.angle.value = rad_to_deg(current.direction.angle())
		for key in ["x", "y", "range", "height"]:
			fields[key].get_parent().visible = current.kind == Lighting.Kind.POINT
		fields.angle.get_parent().visible = current.kind == Lighting.Kind.DIRECTIONAL
	_refresh_blockers(frame)
	_syncing = false

func _enable(value: bool) -> void:
	if not _syncing and document != null and canvas.editing_enabled:
		var frame: Resource = document.active_frame()
		if frame.lighting != null:
			var before: Resource = frame.lighting.copy()
			frame.lighting.enabled = value
			document.record_lighting_change(frame, before)

func _receive(value: bool, paint: bool) -> void:
	if not _syncing and document != null and canvas.editing_enabled:
		document.set_light_reception(paint, value)

func _add() -> void:
	if document == null or not canvas.editing_enabled:
		return
	canvas.finish_stroke()
	var frame: Resource = document.active_frame()
	var before: Resource = frame.lighting.copy() if frame.lighting != null else null
	var lighting: Resource = frame.ensure_lighting()
	var identifier: int = lighting.add_light(kind_picker.selected, Vector2(document.dimensions) * 0.5)
	if identifier >= 0:
		_id = identifier
		lighting.enabled = true
		document.record_lighting_change(frame, before)

func _duplicate_light() -> void:
	var frame: Resource = document.active_frame()
	var before: Resource = frame.lighting.copy()
	var identifier: int = frame.lighting.duplicate_light(_id)
	if identifier >= 0:
		_id = identifier
		document.record_lighting_change(frame, before)

func _remove() -> void:
	var frame: Resource = document.active_frame()
	var before: Resource = frame.lighting.copy()
	if frame.lighting.remove_light(_id):
		document.record_lighting_change(frame, before)

func _change(value: Variant, field: String) -> void:
	if _syncing or _id < 0 or not canvas.editing_enabled:
		return
	var parameters := {field: value}
	if field in ["x", "y"]:
		parameters = {"position": Vector2(fields.x.value, fields.y.value)}
	elif field == "angle":
		parameters = {"direction": Vector2.from_angle(deg_to_rad(value))}
	var frame: Resource = document.active_frame()
	var before: Resource = frame.lighting.copy()
	if frame.lighting.update_light(_id, parameters):
		document.record_lighting_change(frame, before)

func _start_blocker() -> void:
	canvas.finish_stroke()
	canvas.cancel_blocker_outline()
	canvas.blocker_drawing = true
	blocker_status.text = "Clique nos vértices. Feche no início ou com o botão direito. Esc cancela."
	canvas.queue_redraw()

func _accept_blocker() -> void:
	if canvas.accept_blocker_outline():
		blocker_status.text = ""
	elif canvas.blocker_drawing or not canvas.blocker_alpha_preview.is_empty():
		blocker_status.text = "Use contornos simples dentro do orçamento de 32 vértices por quadro."

func _preview_alpha() -> void:
	canvas.finish_stroke()
	canvas.cancel_blocker_outline()
	canvas.blocker_alpha_layer = document.active_layer_id
	canvas.blocker_alpha_preview = Blocker.alpha_outlines(document.active_layer(), document.dimensions,
		alpha_threshold.value, alpha_epsilon.value)
	canvas.queue_redraw()
	if canvas.blocker_alpha_preview.is_empty():
		blocker_status.text = "A camada visível não produziu contornos com este alfa."
	else:
		blocker_status.text = "Prévia em verde. Aplique para criar bloqueadores ou use Esc para cancelar."

func _refresh_blockers(frame: Resource) -> void:
	blocker_list.clear()
	blocker_list.add_item("Editar bloqueador…", -1)
	var picked := 0
	for index in range(frame.shadow_blockers.size()):
		blocker_list.add_item("Bloqueador %d" % (index + 1), index)
		if index == canvas.blocker_edit_index:
			picked = index + 1
	blocker_list.select(picked)
	blocker_details.visible = picked > 0
	if blocker_details.visible:
		var blocker: Resource = frame.shadow_blockers[picked - 1]
		blocker_enabled.set_pressed_no_signal(blocker.visible)
		blocker_tint.color = blocker.tint
		blocker_opacity.set_value_no_signal(blocker.opacity)
		blocker_softness.set_value_no_signal(blocker.softness)
		if not canvas.blocker_drawing:
			blocker_status.text = "Arraste um vértice. Clique duplo na aresta insere. Botão direito remove. Shift move o contorno."

func _set_blocker(value: Variant, field: String) -> void:
	if _syncing or canvas.blocker_edit_index < 0:
		return
	var frame: Resource = document.active_frame()
	if canvas.blocker_edit_index >= frame.shadow_blockers.size():
		return
	var blocker: Resource = frame.shadow_blockers[canvas.blocker_edit_index]
	if blocker.get(field) == value:
		return
	var before: Array[Resource] = document.blocker_snapshot(frame)
	blocker.set(field, value)
	document.record_blocker_change(frame, before)

func _delete_blocker() -> void:
	var frame: Resource = document.active_frame()
	if canvas.blocker_edit_index < 0 or canvas.blocker_edit_index >= frame.shadow_blockers.size():
		return
	var before: Array[Resource] = document.blocker_snapshot(frame)
	frame.shadow_blockers.remove_at(canvas.blocker_edit_index)
	canvas.blocker_edit_index = -1
	blocker_status.text = ""
	document.record_blocker_change(frame, before)

func _blocker_field(title: String, field: String, maximum: float, step: float) -> SpinBox:
	var input := _number(blocker_details, title, maximum, step)
	input.value_changed.connect(_set_blocker.bind(field))
	return input

func _number(parent: Control, title: String, maximum: float, step: float) -> SpinBox:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var input := SpinBox.new()
	input.max_value = maximum
	input.step = step
	row.add_child(input)
	parent.add_child(row)
	return input

func _apply_preset() -> void:
	if document == null or not canvas.editing_enabled:
		return
	canvas.finish_stroke()
	var frame: Resource = document.active_frame()
	var before: Resource = frame.lighting.copy() if frame.lighting != null else null
	var setup := Lighting.new()
	var page := Vector2(document.dimensions)
	var anchor := page * Vector2(0.36, 0.30)
	var stage: Array
	match preset_picker.selected:
		0: stage = [Color("e0edff"), 0.42, Lighting.Kind.DIRECTIONAL, Color("fff0cf"), 0.8, Vector2(0.7, 0.6)]
		1: stage = [Color("425a9a"), 0.28, Lighting.Kind.POINT, Color("aebeff"), 0.68, Vector2(0.4, 0.7)]
		2: stage = [Color("d9b49a"), 0.38, Lighting.Kind.POINT, Color("ffd49a"), 1.05, Vector2(0.4, 0.7)]
		_: stage = [Color.WHITE, 0.26, Lighting.Kind.DIRECTIONAL, Color.WHITE, 1.0, Vector2(-0.8, 0.45)]
	var ambient := setup.add_light(Lighting.Kind.AMBIENT, anchor)
	setup.update_light(ambient, {"color": stage[0], "intensity": stage[1]})
	_id = setup.add_light(stage[2], anchor)
	setup.update_light(_id, {"color": stage[3], "intensity": stage[4], "direction": stage[5],
		"range": maxf(1.0, page.length() * 0.75), "height": maxf(1.0, page.length() * 0.2)})
	frame.lighting = setup
	document.record_lighting_change(frame, before)

func _reset_lights() -> void:
	if document == null or not canvas.editing_enabled:
		return
	canvas.finish_stroke()
	var frame: Resource = document.active_frame()
	if frame.lighting != null:
		var before: Resource = frame.lighting.copy()
		frame.lighting = null
		document.record_lighting_change(frame, before)

func _surface_mode() -> void:
	var channel: String = CHANNELS[surface_picker.selected]
	canvas.set_surface_channel(channel, surface_show.button_pressed or channel == "normal")

func _surface_property(value: Variant, property: String) -> void:
	if not _syncing and document != null and canvas.editing_enabled:
		canvas.finish_stroke()
		document.set_surface_properties({property: value})

func _reset_surface() -> void:
	if document != null and canvas.editing_enabled:
		canvas.finish_stroke()
		document.set_surface_properties({"relief_strength": 4.0, "specular_strength": 0.0,
			"specular_gloss": 0.5, "specular_tint": Color.WHITE})
		document.replace_surface(document.active_layer(), "reflectance", {})

func _field(key: String, title: String, low: float, high: float, step: float) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var input := SpinBox.new()
	input.min_value = low
	input.max_value = high
	input.step = step
	input.value_changed.connect(_change.bind(key))
	row.add_child(input)
	details.add_child(row)
	fields[key] = input

func _check(parent: Control, title: String, action: Callable) -> CheckBox:
	var input := CheckBox.new()
	input.text = title
	input.toggled.connect(action)
	parent.add_child(input)
	return input

func _action(parent: Control, title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)
