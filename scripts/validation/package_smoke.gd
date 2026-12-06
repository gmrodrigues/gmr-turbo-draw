extends Node

const Document = preload("res://scripts/model/drawing_document.gd")
const Store = preload("res://scripts/io/project_store.gd")
var app: Control
var stage: Window
var checks := 0
var failures := 0
var events := {"frames": 0}

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		get_tree().root.unfocusable = true
		get_tree().root.mouse_passthrough = true
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures += 1
	print("%s %s" % ["PASS" if ok else "FAIL", message])

func pointer(button: bool, pressed: bool, point: Vector2, pressure := 0.0) -> void:
	var event: InputEvent
	if button:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
	else:
		event = InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.pressure = pressure
	event.position = point
	event.global_position = point
	Input.parse_input_event(event)

func shortcut(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.alt_pressed = code == KEY_ALT and pressed
	Input.parse_input_event(event)
	await get_tree().process_frame

func run() -> void:
	app = get_parent()
	get_tree().root.gui_embed_subwindows = true
	stage = Window.new()
	stage.gui_embed_subwindows = true
	stage.borderless = true
	stage.min_size = Vector2i(1280, 800)
	stage.max_size = Vector2i(1280, 800)
	stage.size = Vector2i(1280, 800)
	get_tree().root.add_child(stage)
	stage.show()
	app.reparent(stage)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().process_frame
	check(stage.size == Vector2i(1280, 800), "Viewport do teste tem 1280×800")
	var document := Document.new()
	document.dimensions = Vector2i(256, 128)
	app.install_document(document, "")
	for index in range(4): await get_tree().process_frame
	check(not OS.has_feature("editor"), "Runtime exportado sem editor")
	app.canvas.pressure_mode = 0
	var start: Vector2 = app.canvas.global_position + app.canvas.offset + Vector2(32, 64) * app.canvas.zoom
	var end: Vector2 = app.canvas.global_position + app.canvas.offset + Vector2(160, 64) * app.canvas.zoom
	pointer(true, true, start)
	await get_tree().process_frame
	pointer(false, true, start, 0.2)
	pointer(false, true, end, 0.8)
	await get_tree().process_frame
	pointer(true, false, end)
	await get_tree().process_frame
	check(document.get_pixel(Vector2i(90, 64)).a > 0.9, "Entrada de ponteiro desenha no pacote")
	check(document.undo_stack.size() == 1, "Traço gera histórico no pacote")
	await shortcut(KEY_ESCAPE, true)
	check(app.canvas.escape_held and app.eraser_button.button_pressed and not app.canvas.eraser, "Esc seleciona borracha temporária no pacote")
	var erase_point: Vector2 = app.canvas.global_position + app.canvas.offset + Vector2(90, 64) * app.canvas.zoom
	pointer(true, true, erase_point)
	pointer(false, true, erase_point, 1.0)
	pointer(true, false, erase_point)
	await get_tree().process_frame
	check(document.get_pixel(Vector2i(90, 64)).a == 0, "Esc apaga no pacote sem mudar ferramenta anterior")
	await shortcut(KEY_ESCAPE, false)
	check(not app.canvas.escape_held and app.brush_button.button_pressed, "Soltar Esc restaura pincel no pacote")
	app.undo()
	var picker_history: int = document.undo_stack.size()
	await shortcut(KEY_ALT, true)
	check(app.picker_loupe.visible and app.canvas.alt_held, "Alt abre conta-gotas e lupa 4x no pacote")
	pointer(true, true, erase_point)
	pointer(false, true, erase_point, 1.0)
	pointer(true, false, erase_point)
	await get_tree().process_frame
	check(app.canvas.brush_color.is_equal_approx(document.get_pixel(Vector2i(90, 64))) and document.undo_stack.size() == picker_history, "Conta-gotas escolhe cor sem alterar tinta ou histórico no pacote")
	await shortcut(KEY_ALT, false)
	check(not app.picker_loupe.visible, "Soltar Alt oculta lupa no pacote")
	var control := InputEventKey.new()
	control.keycode = KEY_CTRL
	control.physical_keycode = KEY_CTRL
	control.ctrl_pressed = true
	control.pressed = true
	Input.parse_input_event(control)
	var sketch_start: Vector2 = app.canvas.global_position + app.canvas.offset + Vector2(32, 100) * app.canvas.zoom
	var sketch_end: Vector2 = app.canvas.global_position + app.canvas.offset + Vector2(160, 100) * app.canvas.zoom
	pointer(true, true, sketch_start)
	pointer(false, true, sketch_end, 0.8)
	pointer(true, false, sketch_end)
	control = control.duplicate()
	control.ctrl_pressed = false
	control.pressed = false
	Input.parse_input_event(control)
	await get_tree().process_frame
	var sketch_key := Vector2i(1, 1)
	check(document.get_pixel(Vector2i(90, 100)).a == 0 and document.active_layer().sketch_tiles.has(sketch_key), "Ctrl desenha em esboço separado no pacote")
	check(not app.canvas.ctrl_held and document.show_all_sketches and document.active_layer().sketch_visible, "Soltar Ctrl mantém as duas opções de esboço ativas por padrão")
	app.layer_panel.sketch_input.button_pressed = true
	check(is_equal_approx(document.active_layer().sketch_opacity, 0.25), "Opacidade de esboço padrão é 25% no pacote")
	app.layer_panel.sketch_opacity_input.value = 95
	check(app.layer_panel.current_sketch_color_input.color.to_html(false) == "42cfff" and app.layer_panel.other_sketch_color_input.color.to_html(false) == "ffb35c", "Pacote mostra seletores azul e laranja por padrão")
	app.layer_panel.current_sketch_color_input.color_changed.emit(Color.CYAN)
	app.layer_panel.other_sketch_color_input.color_changed.emit(Color.ORANGE)
	app.timeline.duplicate_button.pressed.emit()
	await get_tree().process_frame
	check(document.frames.size() == 2, "Timeline duplica quadro no pacote")
	document.set_duration(2)
	document.set_fps(24)
	var path := "user://package-smoke.tdraw"
	check(app.files.save_to(path), "Pacote salva projeto editável")
	check(app.files.open_from(path), "Pacote reabre projeto editável")
	document = app.canvas.document
	check(document.frames.size() == 2 and document.active_frame().duration_ticks == 2 and document.get_pixel(Vector2i(90, 64)).a > 0.9, "Reabertura conserva pixels, quadros e duração")
	check(document.active_layer().sketch_visible and document.active_layer().sketch_tiles.has(Vector2i(1, 1)), "Pacote reabre esboços e preferência de visibilidade")
	check(is_equal_approx(document.active_layer().sketch_opacity, 0.95), "Pacote reabre opacidade de esboço em 95%")
	check(document.current_sketch_color.is_equal_approx(Color.CYAN) and document.other_sketch_color.is_equal_approx(Color.ORANGE), "Pacote reabre cores de visualização escolhidas")
	document.select_frame(document.frames[0].id)
	app.playback.frame_shown.connect(func(_identifier): events.frames += 1)
	await shortcut(KEY_SPACE, true)
	await shortcut(KEY_SPACE, false)
	var deadline := Time.get_ticks_usec() + 250000
	while Time.get_ticks_usec() < deadline: await get_tree().process_frame
	check(app.playback.playing and events.frames >= 3, "Espaço inicia animação pelo relógio real no pacote")
	await shortcut(KEY_SPACE, true)
	await shortcut(KEY_SPACE, false)
	check(not app.playback.playing and app.canvas.editing_enabled, "Espaço para animação e restaura edição no pacote")
	var sequence_path := ProjectSettings.globalize_path("user://package-sequence")
	var Sequence = load("res://scripts/io/sequence_export.gd")
	var exported: Dictionary = Sequence.export_sequence(document, sequence_path)
	check(not exported.has("error"), "Pacote exporta sequência PNG")
	var first := Image.load_from_file(sequence_path.path_join("frame_0001.png"))
	check(first != null and first.get_size() == document.dimensions and first.get_pixel(90, 64).a > 0.9, "PNG exportado conserva dimensões e desenho")
	check(first.get_pixel(90, 100).a == 0, "Sequência do pacote exclui esboço visível")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var capture := OS.get_environment("TURBO_DRAW_SMOKE_CAPTURE")
		if not capture.is_empty(): check(stage.get_texture().get_image().save_png(capture) == OK, "Captura do runtime exportado")
	print("RESULT PACKAGE: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
