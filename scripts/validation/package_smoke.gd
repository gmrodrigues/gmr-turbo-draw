extends Node

const Bake = preload("res://scripts/io/lighting_bake.gd")
const Document = preload("res://scripts/model/drawing_document.gd")
const Store = preload("res://scripts/io/project_store.gd")
var app: Control
var stage: Window
var checks := 0
var failures := 0
var events := {"frames": 0}
var checks_log: Array[Dictionary] = []

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		get_tree().root.unfocusable = true
		get_tree().root.mouse_passthrough = true
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	checks_log.append({"passed": ok, "message": message})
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

func canvas_point(point: Vector2) -> Vector2:
	return app.canvas.global_position + app.canvas.offset + point * app.canvas.zoom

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
	var paint := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	paint.fill(Color.RED)
	document.apply_patch({Vector2i.ZERO: paint}, document.active_layer_id, -1, false, "paint")
	var shadow := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	shadow.fill(Color(0, 0, 0, 0.5))
	document.apply_patch({Vector2i.ZERO: shadow}, document.active_layer_id, -1, false, "shadow")
	check(document.get_pixel(Vector2i(20, 20)).r < 0.6, "Sombra escurece a pintura na composição do pacote")
	app.color_history.refresh()
	check(app.color_history.dominant.size() == 1 and app.color_history.dominant[0].is_equal_approx(Color.RED),
		"Paleta do pacote usa somente subcamadas de pintura")
	var selection: RefCounted = document.active_frame().selection
	selection.brush(Vector2(192, 25), Vector2(200, 25), 6, document.dimensions)
	app.choose_color(Color.BLUE)
	var selected_start: Vector2 = app.canvas.global_position + app.canvas.offset + Vector2(180, 25) * app.canvas.zoom
	var selected_end: Vector2 = app.canvas.global_position + app.canvas.offset + Vector2(225, 25) * app.canvas.zoom
	pointer(true, true, selected_start)
	pointer(false, true, selected_end, 0.7)
	pointer(true, false, selected_end)
	await get_tree().process_frame
	check(document.get_pixel(Vector2i(195, 25)).b > 0.9 and document.get_pixel(Vector2i(215, 25)).a == 0,
		"Seleção limita entrada sintética do pacote")
	app.undo()
	check(document.get_pixel(Vector2i(195, 25)).a == 0, "Undo do pacote restaura pixels antes do traço selecionado")
	app.redo()
	check(document.get_pixel(Vector2i(195, 25)).b > 0.9, "Redo recupera traço recortado pelo pacote")
	selection.clear()
	app.canvas.pressure_mode = 2
	for sample in [[Vector2(185, 45), 0.2], [Vector2(220, 45), 0.8]]:
		var base: Vector2 = canvas_point(sample[0])
		pointer(true, true, base)
		pointer(false, true, base, sample[1])
		pointer(true, false, base)
		await get_tree().process_frame
	var low: float = document.get_pixel(Vector2i(185, 45)).a
	var high: float = document.get_pixel(Vector2i(220, 45)).a
	check(low > 0 and high > low + 0.4, "Pressão sintética baixa e alta alteram opacidade no pacote")
	app.layer_panel.sketch_input.button_pressed = true
	check(is_equal_approx(document.active_layer().sketch_opacity, 0.4), "Opacidade de esboço padrão é 40% no pacote")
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
	if OS.has_feature("web"):
		# Exercise the same transaction as the file picker while retaining the
		# fixture in the virtual filesystem for the read-back assertion.
		app.files.web_files = null
		await app.files.save_interactive(path)
		check(FileAccess.file_exists(path) and not document.is_modified(), "Pacote Web salva projeto editável")
		await app.files.open_interactive(path)
		check(app.canvas.document != document, "Pacote Web reabre projeto editável")
	else:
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
	var lighting_panel: VBoxContainer = app.lighting_panel
	lighting_panel.expanded.button_pressed = true
	lighting_panel.kind_picker.select(0)
	lighting_panel._add()
	lighting_panel.fields.intensity.value = 0.3
	await get_tree().process_frame
	await get_tree().process_frame
	check(app.canvas.lighting_view != null, "Pacote ativa viewport de iluminação")
	if app.canvas.lighting_view != null and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var lit_image: Image = app.canvas.lighting_view.get_texture().get_image()
		var point := Vector2i(20, 20)
		var paint_pixel := lit_image.get_pixelv(Vector2i(app.canvas.to_screen(Vector2(point))))
		check(paint_pixel.r < document.get_pixel(point).r and paint_pixel.r > 0.02 and paint_pixel.a > 0.99,
			"Pacote renderiza tinta iluminada preservando alfa")
		var lit_path := "user://package-lit.png"
		await app.files.export_lit_to(lit_path)
		var baked := Image.load_from_file(lit_path)
		check(baked != null and absf(baked.get_pixelv(point).r - paint_pixel.r) < 0.04,
			"Pacote grava PNG com a aparência iluminada da prévia")
		var lit_sequence: Dictionary = await app.files.build_illuminated_sequence("user://package-illuminated")
		check(lit_sequence.get("frames", 0) == 2, "Pacote aguarda quadro iluminado antes de gravar a sequência")
	var normal_path := "user://package-normal.png"
	var normals := Image.create(document.dimensions.x, document.dimensions.y, false, Image.FORMAT_RGBA8)
	normals.fill(Color(0.5, 0.5, 1.0))
	check(normals.save_png(normal_path) == OK and app.files.import_normal_from(normal_path),
		"Pacote importa normais alinhadas à página")
	var archive_path := "user://package-surface.zip"
	await app.files.export_surface_to(archive_path)
	var archive := ZIPReader.new()
	var opened := archive.open(archive_path) == OK
	check(opened and archive.file_exists("channels.json"), "Pacote publica ZIP com mapas de superfície e manifesto")
	if opened:
		archive.close()
	lighting_panel.enabled_input.button_pressed = false
	await get_tree().process_frame
	await get_tree().process_frame
	check(app.canvas.lighting_view == null, "Pacote libera viewport ao desligar iluminação")
	var reference := document.add_reference_layer()
	check(reference != null and not reference.reference_scene.is_empty(), "Pacote cria referência 3D")
	if DisplayServer.get_name() != "headless":
		var active_frame: Resource = document.active_frame()
		var three_dimensional := await Bake.image_for_frame(document, active_frame, get_tree(), false)
		active_frame.lighting.enabled = true
		var mixed := await Bake.image_for_frame(document, active_frame, get_tree(), true)
		var center: Vector2i = document.dimensions / 2
		var unlit := three_dimensional.get_pixelv(center)
		var lit := mixed.get_pixelv(center)
		check(unlit.a > 0.98 and unlit.r > 0.2 and unlit.is_equal_approx(lit),
			"Pacote preserva luz própria da referência 3D no PNG iluminado")
		await app.files.export_lit_to("user://package-mixed.png")
		var result := Image.load_from_file("user://package-mixed.png")
		check(result != null and result.get_pixelv(center).is_equal_approx(lit),
			"Pacote publica PNG misto com o mesmo resultado")
		var mixed_sequence: Dictionary = await app.files.build_illuminated_sequence("user://package-mixed-sequence")
		check(mixed_sequence.get("frames", 0) == document.frames.size(), "Pacote exporta sequência mista completa")
		var frame_index: int = document.frames.find(active_frame)
		var saved_frame := Image.load_from_file("user://package-mixed-sequence/frame_%04d.png" % (frame_index + 1))
		check(saved_frame != null and saved_frame.get_pixelv(center).is_equal_approx(lit),
			"Sequência mista preserva cor e alfa do mesmo quadro")
		var filename := "user://package-mixed-sequence/frame_%04d.png" % (frame_index + 1)
		var previous := FileAccess.get_file_as_bytes(filename)
		RenderingServer.frame_pre_draw.connect(app.files._cancel_project_job, CONNECT_ONE_SHOT)
		var cancelled: Dictionary = await app.files.build_illuminated_sequence("user://package-mixed-sequence", true)
		check(cancelled.is_empty() and FileAccess.get_file_as_bytes(filename) == previous,
			"Pacote cancela renderização mista sem substituir sequência anterior")

	print("RESULT PACKAGE: %d checks, %d failures" % [checks, failures])
	if OS.has_feature("web"):
		JavaScriptBridge.get_interface("window").turboDrawSmokeReport = JSON.stringify(
			{"checks": checks, "failures": failures, "results": checks_log, "godot": Engine.get_version_info().string})
	else:
		get_tree().quit(0 if failures == 0 else 1)
