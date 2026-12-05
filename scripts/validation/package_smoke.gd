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
	document.select_frame(document.frames[0].id)
	app.playback.frame_shown.connect(func(_identifier): events.frames += 1)
	app.toggle_preview()
	var deadline := Time.get_ticks_usec() + 250000
	while Time.get_ticks_usec() < deadline: await get_tree().process_frame
	check(app.playback.playing and events.frames >= 3, "Relógio real reproduz animação no pacote")
	app.stop_preview()
	check(app.canvas.editing_enabled, "Parar prévia restaura edição")
	var sequence_path := ProjectSettings.globalize_path("user://package-sequence")
	var Sequence = load("res://scripts/io/sequence_export.gd")
	var exported: Dictionary = Sequence.export_sequence(document, sequence_path)
	check(not exported.has("error"), "Pacote exporta sequência PNG")
	var first := Image.load_from_file(sequence_path.path_join("frame_0001.png"))
	check(first != null and first.get_size() == document.dimensions and first.get_pixel(90, 64).a > 0.9, "PNG exportado conserva dimensões e desenho")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var capture := OS.get_environment("TURBO_DRAW_SMOKE_CAPTURE")
		if not capture.is_empty(): check(stage.get_texture().get_image().save_png(capture) == OK, "Captura do runtime exportado")
	print("RESULT PACKAGE: %d checks, %d failures" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
