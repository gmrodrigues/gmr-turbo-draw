extends VBoxContainer

signal operation_requested(action: Callable)
signal play_requested
signal onion_changed(enabled: bool, opacity: float)
var document: Resource
var listing: OptionButton
var strip: HBoxContainer
var frame_buttons: Dictionary = {}
var add_button: Button
var duplicate_button: Button
var delete_button: Button
var back_button: Button
var forward_button: Button
var play_button: Button
var duration_input: SpinBox
var fps_input: SpinBox
var loop_input: CheckBox
var onion_input: CheckBox
var onion_opacity: SpinBox
var status: Label
var updating := false
var playing := false

func _ready() -> void:
	var row := HBoxContainer.new()
	add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(160, 42)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	strip = HBoxContainer.new()
	scroll.add_child(strip)
	listing = OptionButton.new()
	listing.custom_minimum_size.x = 140
	listing.tooltip_text = "Selecionar quadro por número"
	listing.item_selected.connect(func(index: int):
		if not updating:
			var identifier: int = listing.get_item_metadata(index)
			operation_requested.emit(func(): document.select_frame(identifier)))
	row.add_child(listing)
	add_button = _button("+", "Novo quadro vazio", func(): _operate(func(): document.add_frame(false)))
	duplicate_button = _button("Duplicar", "Duplicar quadro e pixels", func(): _operate(func(): document.add_frame(true)))
	back_button = _button("<", "Mover quadro para antes", func(): _operate(func(): document.move_frame(-1)))
	forward_button = _button(">", "Mover quadro para depois", func(): _operate(func(): document.move_frame(1)))
	delete_button = _button("−", "Excluir quadro", func(): _operate(func(): document.delete_frame()))
	play_button = _button("Animar", "Reproduzir / parar · Espaço", func(): play_requested.emit())
	for control in [add_button, duplicate_button, back_button, forward_button, delete_button, play_button]:
		row.add_child(control)
	var controls := HBoxContainer.new()
	add_child(controls)
	controls.add_child(_label("FPS"))
	fps_input = _spin(1, 120, 12)
	fps_input.value_changed.connect(func(value: float):
		if not updating:
			_operate(func(): document.set_fps(int(value))))
	controls.add_child(fps_input)
	controls.add_child(_label("Duração"))
	duration_input = _spin(1, 600, 1)
	duration_input.tooltip_text = "Exposições do quadro: duração em segundos = exposições / FPS"
	duration_input.value_changed.connect(func(value: float):
		if not updating:
			_operate(func(): document.set_duration(int(value))))
	controls.add_child(duration_input)
	loop_input = CheckBox.new()
	loop_input.text = "Loop"
	loop_input.toggled.connect(func(value: bool):
		if not updating:
			_operate(func(): document.set_loop(value)))
	controls.add_child(loop_input)
	onion_input = CheckBox.new()
	onion_input.text = "Onion"
	onion_input.tooltip_text = "Anterior vermelho · seguinte azul · somente edição"
	onion_input.toggled.connect(func(_value: bool): _onion_changed())
	controls.add_child(onion_input)
	onion_opacity = _spin(0, 100, 25)
	onion_opacity.suffix = "%"
	onion_opacity.tooltip_text = "Opacidade da referência de quadros vizinhos"
	onion_opacity.value_changed.connect(func(_value: float): _onion_changed())
	controls.add_child(onion_opacity)
	status = _label("TIMELINE")
	controls.add_child(status)
	refresh()

func _button(text: String, hint: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = text
	control.tooltip_text = hint
	control.pressed.connect(action)
	return control

func _label(text: String) -> Label:
	var control := Label.new()
	control.text = text
	control.add_theme_font_size_override("font_size", 12)
	return control

func _spin(minimum: float, maximum: float, initial: float) -> SpinBox:
	var control := SpinBox.new()
	control.min_value = minimum
	control.max_value = maximum
	control.value = initial
	control.custom_minimum_size.x = 64
	return control

func _operate(action: Callable) -> void:
	if document != null and not playing:
		operation_requested.emit(action)

func _onion_changed() -> void:
	onion_changed.emit(onion_input.button_pressed, onion_opacity.value / 100.0)

func bind(value: Resource) -> void:
	if document != null:
		document.frames_changed.disconnect(refresh)
	document = value
	if document != null:
		document.frames_changed.connect(refresh)
	refresh()

func refresh() -> void:
	if not is_node_ready():
		return
	updating = true
	listing.clear()
	for child in strip.get_children():
		strip.remove_child(child)
		child.queue_free()
	frame_buttons.clear()
	var available := document != null
	for control in [add_button, duplicate_button, delete_button, back_button, forward_button, play_button]:
		control.disabled = not available
	listing.disabled = not available
	fps_input.editable = available and not playing
	duration_input.editable = available and not playing
	loop_input.disabled = not available or playing
	if available:
		for index in range(document.frames.size()):
			var frame: Resource = document.frames[index]
			listing.add_item("Quadro %d · %dx" % [index + 1, frame.duration_ticks])
			listing.set_item_metadata(index, frame.id)
			var identifier: int = frame.id
			var control := _button("%02d · %dx" % [index + 1, frame.duration_ticks], "Selecionar quadro %d" % (index + 1),
				func(): operation_requested.emit(func(): document.select_frame(identifier)))
			control.toggle_mode = true
			control.button_pressed = identifier == document.active_frame_id
			frame_buttons[identifier] = control
			strip.add_child(control)
			if frame.id == document.active_frame_id:
				listing.select(index)
		var index: int = document.frames.find(document.active_frame())
		add_button.disabled = playing or document.frames.size() >= document.MAX_FRAMES
		duplicate_button.disabled = add_button.disabled
		delete_button.disabled = playing or document.frames.size() == 1
		back_button.disabled = playing or index == 0
		forward_button.disabled = playing or index == document.frames.size() - 1
		fps_input.value = document.fps
		duration_input.value = document.active_frame().duration_ticks
		loop_input.button_pressed = document.loop
	status.text = "PRÉVIA" if playing else "EDIÇÃO"
	play_button.text = "Parar" if playing else "Animar"
	updating = false

func show_preview(identifier: int) -> void:
	for index in range(listing.item_count):
		if listing.get_item_metadata(index) == identifier:
			listing.select(index)
			if playing:
				duration_input.set_value_no_signal(document.find_frame(identifier).duration_ticks)
			for frame_id in frame_buttons:
				frame_buttons[frame_id].button_pressed = frame_id == identifier
