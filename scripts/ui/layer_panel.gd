extends VBoxContainer

signal operation_requested(action: Callable)
signal reference_editor_requested
signal reference_raster_requested
var document: Resource
var listing: ItemList
var name_input: LineEdit
var visible_input: CheckBox
var sketch_input: CheckBox
var all_sketches_input: CheckBox
var opacity_input: SpinBox
var sketch_opacity_input: SpinBox
var current_sketch_color_input: ColorPickerButton
var other_sketch_color_input: ColorPickerButton
var sketch_override_readout: Label
var sketch_override := false
var add_button: Button
var delete_button: Button
var up_button: Button
var down_button: Button
var reference_add: Button
var reference_edit: Button
var reference_copy: Button
var reference_raster: Button
var hint: Label
var updating := false
var editing_enabled := true

func _ready() -> void:
	add_theme_constant_override("separation", 5)
	var title := Label.new()
	title.text = "CAMADAS · topo primeiro"
	title.add_theme_font_size_override("font_size", 13)
	add_child(title)
	listing = ItemList.new()
	listing.custom_minimum_size.y = 112
	listing.item_selected.connect(_selected)
	add_child(listing)
	var row := HBoxContainer.new()
	add_child(row)
	add_button = _button("+", func(): _operate(func(): document.add_layer()))
	add_button.tooltip_text = "Criar camada"
	delete_button = _button("−", func(): _operate(func(): document.delete_layer()))
	delete_button.tooltip_text = "Excluir camada ativa"
	up_button = _button("^", func(): _operate(func(): document.move_layer(1)))
	up_button.tooltip_text = "Mover para cima"
	down_button = _button("v", func(): _operate(func(): document.move_layer(-1)))
	down_button.tooltip_text = "Mover para baixo"
	for control in [add_button, delete_button, up_button, down_button]:
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(control)
	var reference_row := HBoxContainer.new()
	add_child(reference_row)
	reference_add = _button("+ 3D", func(): _operate(func(): document.add_reference_layer()))
	reference_edit = _button("Cena", func(): reference_editor_requested.emit())
	reference_edit.tooltip_text = "Editar câmera, luz própria e objetos da cena 3D"
	reference_copy = _button("Copiar", func(): _operate(func(): document.duplicate_reference_layer()))
	reference_copy.tooltip_text = "Duplicar a cena como referência 3D independente"
	reference_raster = _button("Raster", func(): reference_raster_requested.emit())
	reference_raster.tooltip_text = "Copiar a aparência 3D para uma nova camada 2D"
	for button in [reference_add, reference_edit, reference_copy, reference_raster]:
		reference_row.add_child(button)
	name_input = LineEdit.new()
	name_input.placeholder_text = "Nome da camada · Enter"
	name_input.max_length = 128
	name_input.text_submitted.connect(_rename)
	name_input.focus_exited.connect(func():
		if not updating and document != null:
			_rename(name_input.text))
	add_child(name_input)
	visible_input = CheckBox.new()
	visible_input.text = "Camada visível"
	visible_input.toggled.connect(func(value: bool):
		if not updating:
			_operate(func(): document.set_layer_visible(value)))
	add_child(visible_input)
	sketch_input = CheckBox.new()
	sketch_input.text = "Exibir esboço da camada"
	sketch_input.add_theme_font_size_override("font_size", 13)
	sketch_input.toggled.connect(func(value: bool):
		if not updating:
			_operate(func(): document.set_sketch_visible(value)))
	add_child(sketch_input)
	all_sketches_input = CheckBox.new()
	all_sketches_input.text = "Exibir todos os esboços"
	all_sketches_input.add_theme_font_size_override("font_size", 13)
	all_sketches_input.toggled.connect(func(value: bool):
		if not updating:
			_operate(func(): document.set_all_sketches_visible(value)))
	add_child(all_sketches_input)
	current_sketch_color_input = _sketch_color_picker("Esboço atual", true)
	other_sketch_color_input = _sketch_color_picker("Outros esboços", false)
	var sketch_opacity_row := HBoxContainer.new()
	add_child(sketch_opacity_row)
	var sketch_caption := Label.new()
	sketch_caption.text = "Opacidade esboço %"
	sketch_caption.add_theme_font_size_override("font_size", 13)
	sketch_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sketch_opacity_row.add_child(sketch_caption)
	sketch_opacity_input = SpinBox.new()
	sketch_opacity_input.min_value = 0
	sketch_opacity_input.max_value = 100
	sketch_opacity_input.step = 1
	sketch_opacity_input.value = 40
	sketch_opacity_input.tooltip_text = "Opacidade da camada atual; os outros rascunhos usam 50%. Ctrl apenas exibe todos."
	sketch_opacity_input.value_changed.connect(func(value: float):
		if not updating:
			_operate(func(): document.set_sketch_opacity(value / 100.0)))
	sketch_opacity_row.add_child(sketch_opacity_input)
	sketch_override_readout = Label.new()
	sketch_override_readout.add_theme_font_size_override("font_size", 12)
	add_child(sketch_override_readout)
	var opacity_row := HBoxContainer.new()
	add_child(opacity_row)
	var caption := Label.new()
	caption.text = "Opacidade %"
	caption.add_theme_font_size_override("font_size", 13)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opacity_row.add_child(caption)
	opacity_input = SpinBox.new()
	opacity_input.step = 0.1
	opacity_input.min_value = 0
	opacity_input.max_value = 100
	opacity_input.value_changed.connect(func(value: float):
		if not updating:
			_operate(func(): document.set_layer_opacity(value / 100.0)))
	opacity_row.add_child(opacity_input)
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 12)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(hint)
	refresh()

func _sketch_color_picker(caption: String, current: bool) -> ColorPickerButton:
	var row := HBoxContainer.new()
	add_child(row)
	var title := Label.new()
	title.text = caption
	title.add_theme_font_size_override("font_size", 13)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var picker := ColorPickerButton.new()
	picker.custom_minimum_size = Vector2(72, 28)
	picker.edit_alpha = false
	picker.tooltip_text = "Cor de visualização, sem alterar a tinta do esboço."
	picker.color_changed.connect(func(value: Color):
		if not updating:
			_operate(func(): document.set_sketch_color(value, current)))
	row.add_child(picker)
	return picker

func set_sketch_override(value: bool) -> void:
	sketch_override = value
	_update_sketch_readout()

func _update_sketch_readout() -> void:
	if sketch_override_readout == null:
		return
	sketch_override_readout.visible = sketch_override and document != null
	if document != null:
		sketch_override_readout.text = "Atual: %d%% · outros: 50%%" % roundi(document.active_layer().sketch_opacity * 100)

func _button(text: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = text
	control.pressed.connect(action)
	return control

func bind(value: Resource) -> void:
	if document != null:
		document.layers_changed.disconnect(refresh)
	document = value
	if document != null:
		document.layers_changed.connect(refresh)
	refresh()

func _operate(action: Callable) -> void:
	if document != null and editing_enabled:
		operation_requested.emit(action)

func _selected(index: int) -> void:
	if not updating:
		var identifier: int = listing.get_item_metadata(index)
		_operate(func(): document.select_layer(identifier))

func _rename(text: String) -> void:
	if document != null and not updating:
		_operate(func():
			if not document.rename_layer(text):
				hint.text = "Use um nome de 1 a 128 caracteres.")

func refresh() -> void:
	if not is_node_ready():
		return
	updating = true
	listing.clear()
	for control in [name_input, visible_input, sketch_input, all_sketches_input, opacity_input, sketch_opacity_input, current_sketch_color_input, other_sketch_color_input]:
		if control is LineEdit:
			control.editable = document != null
		elif control is SpinBox:
			control.editable = document != null
		else:
			control.disabled = document == null
	add_button.disabled = document == null or document.layers.size() >= 128
	reference_add.disabled = add_button.disabled
	reference_edit.disabled = true
	reference_copy.disabled = true
	reference_raster.disabled = true
	delete_button.disabled = document == null or document.layers.size() == 1
	up_button.disabled = true
	down_button.disabled = true
	if document != null:
		for i in range(document.layers.size() - 1, -1, -1):
			var layer: Resource = document.layers[i]
			var index := listing.add_item(("● " if layer.visible else "○ ") + layer.name)
			listing.set_item_metadata(index, layer.id)
			if layer.id == document.active_layer_id:
				listing.select(index)
		var layer: Resource = document.active_layer()
		if not layer.reference_scene.is_empty():
			reference_edit.disabled = false
			reference_copy.disabled = add_button.disabled
			reference_raster.disabled = add_button.disabled
			sketch_input.disabled = true
			sketch_opacity_input.editable = false
		name_input.text = layer.name
		visible_input.button_pressed = layer.visible
		sketch_input.button_pressed = layer.sketch_visible
		all_sketches_input.button_pressed = document.show_all_sketches
		opacity_input.value = layer.opacity * 100
		sketch_opacity_input.value = layer.sketch_opacity * 100
		current_sketch_color_input.color = document.current_sketch_color
		other_sketch_color_input.color = document.other_sketch_color
		var position: int = document.layers.find(layer)
		up_button.disabled = position == document.layers.size() - 1
		down_button.disabled = position == 0
		if not layer.reference_scene.is_empty():
			hint.text = "Referência 3D. Selecione ou crie uma camada 2D para desenhar."
		else:
			hint.text = "Camada oculta: desenho final bloqueado. Ctrl esboça." if not layer.visible else ""
	else:
		name_input.text = ""
		hint.text = "Crie ou abra um documento."
	if not editing_enabled:
		for control in [add_button, delete_button, up_button, down_button, reference_add, reference_edit, reference_copy, reference_raster, visible_input, sketch_input, all_sketches_input, current_sketch_color_input, other_sketch_color_input]:
			control.disabled = true
		name_input.editable = false
		opacity_input.editable = false
		sketch_opacity_input.editable = false
		for index in range(listing.item_count):
			listing.set_item_disabled(index, true)
	_update_sketch_readout()
	updating = false
