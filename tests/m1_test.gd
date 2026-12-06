extends SceneTree

const Document = preload("res://scripts/model/drawing_document.gd")
var failures := 0
var checks := 0
var app: Control
var stage: Window
var requested_size := Vector2i(1280, 800)

func _initialize() -> void:
	# Test windows must not take keyboard focus from a physical drawing session.
	if DisplayServer.get_name() != "headless":
		root.unfocusable = true
		root.unresizable = true
		root.position = Vector2i(-4096, -4096)
	# An embedded Window gives a real fixed-size viewport independent of WM tiling.
	root.gui_embed_subwindows = true
	stage = Window.new()
	stage.name = "TestStage"
	stage.borderless = true
	stage.gui_embed_subwindows = true
	root.add_child(stage)
	stage.position = Vector2i.ZERO
	stage.show()
	call_deferred("run")

func resize_window(dimensions: Vector2i) -> void:
	requested_size = dimensions
	stage.min_size = Vector2i.ONE
	stage.max_size = dimensions
	stage.min_size = dimensions
	stage.size = dimensions
	for i in range(5):
		await process_frame
	check(stage.size == dimensions, "Janela respeita dimensão solicitada: %dx%d" % [dimensions.x, dimensions.y])

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)
	print("%s %s" % ["PASS" if condition else "FAIL", message])

func key(code: Key, ctrl := false, shift := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.ctrl_pressed = ctrl
	event.shift_pressed = shift
	event.pressed = true
	Input.parse_input_event(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func mouse_event(point: Vector2, mouse_button: MouseButton, pressed := true) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = mouse_button
	event.pressed = pressed
	Input.parse_input_event(event)

func click(point: Vector2, mouse_button: MouseButton, pressed := true) -> void:
	mouse_event(point, mouse_button, pressed)
	await process_frame

func capture(filename: String, include_dialogs := false) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image := stage.get_texture().get_image()
	if include_dialogs:
		# Embedded popups are composited on the native root viewport.
		var overlay := root.get_texture().get_image()
		var region := Rect2i(stage.position, requested_size).intersection(Rect2i(Vector2i.ZERO, overlay.get_size()))
		image.blit_rect(overlay, region, region.position - stage.position)
	if image.get_size() != requested_size:
		check(false, "Captura tem dimensões inesperadas: " + str(image.get_size()))
	image.save_png("res://docs/validation/" + filename)

func run() -> void:
	Input.use_accumulated_input = false
	await resize_window(Vector2i(1280, 800))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	await process_frame
	check(app.canvas.document == null, "Inicialização sem documento")
	var file_menu: MenuButton = app.find_children("*", "MenuButton", true, false)[0]
	check(not file_menu.get_popup().is_item_disabled(1), "Salvar disponível após M3")
	check(not app.brush_button.disabled and not app.eraser_button.disabled, "Ferramentas disponíveis após M2")
	check(app.canvas.size.x > 300 and app.canvas.size.y > 300, "Área central utilizável")
	await capture("regression-editor-empty.png")
	await key(KEY_N, true)
	check(app.new_dialog.visible, "Ctrl+N abre diálogo")
	check(app.width_input.has_focus(), "Foco inicial na largura")
	for invalid in ["", "abc", "0", "-1", "8193", "1.5", "999999999999999999999999999"]:
		app.width_input.text = invalid
		app.height_input.text = "1080"
		app.create_document()
		check(app.canvas.document == null and not app.error_label.text.is_empty() and app.new_dialog.visible, "Rejeita largura: " + invalid)
	for invalid in ["0", "-1", "8193", "abc", ""]:
		check(not Document.validation_error("1920", invalid).is_empty(), "Rejeita altura: " + invalid)
	check(Document.validation_error("1", "8192").is_empty(), "Aceita extremos 1 e 8192")
	await capture("regression-invalid-dimensions.png")
	await key(KEY_ESCAPE)
	check(not app.new_dialog.visible and app.canvas.document == null, "Esc cancela sem criar documento")
	await key(KEY_N, true)
	app.width_input.text = "1920"
	app.height_input.text = "1080"
	await key(KEY_TAB)
	check(app.height_input.has_focus(), "Tab navega para altura")
	await key(KEY_ENTER)
	check(not app.new_dialog.visible, "Enter cria documento e fecha diálogo")
	check(app.canvas.document.dimensions == Vector2i(1920, 1080), "Documento tem dimensões solicitadas")
	await process_frame
	var canvas = app.canvas
	var original = canvas.document
	var anchor: Vector2 = canvas.size * 0.4
	var previous_zoom: float = canvas.zoom
	var before: Vector2 = (anchor - canvas.offset) / canvas.zoom
	await click(canvas.global_position + anchor, MOUSE_BUTTON_WHEEL_UP)
	var after: Vector2 = (anchor - canvas.offset) / canvas.zoom
	check(canvas.zoom > previous_zoom, "Roda aumenta zoom pela entrada da interface")
	check(before.distance_to(after) < 0.01, "Roda mantém coordenada do documento sob cursor")
	canvas.zoom_at(anchor, 100000)
	check(is_equal_approx(canvas.zoom, 16.0), "Limite superior 1600%")
	canvas.zoom_at(anchor, 0.0000001)
	check(is_equal_approx(canvas.zoom, 0.05), "Limite inferior 5%")
	await key(KEY_F)
	check(canvas.fitting, "F ativa ajustar à janela")
	var previous_offset: Vector2 = canvas.offset
	mouse_event(canvas.global_position + anchor, MOUSE_BUTTON_MIDDLE)
	var motion := InputEventMouseMotion.new()
	motion.position = canvas.global_position + anchor + Vector2(30, 20)
	motion.relative = Vector2(30, 20)
	motion.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	Input.parse_input_event(motion)
	mouse_event(motion.position, MOUSE_BUTTON_MIDDLE, false)
	check(canvas.offset.distance_to(previous_offset + Vector2(30, 20)) < 0.01, "Arrastar com meio desloca visualização")
	check(not canvas.panning, "Soltar botão encerra pan")
	previous_offset = canvas.offset
	await key(KEY_SPACE)
	# Keep Space held while initiating a second drag.
	var space := InputEventKey.new()
	space.keycode = KEY_SPACE
	space.physical_keycode = KEY_SPACE
	space.pressed = true
	Input.parse_input_event(space)
	await process_frame
	mouse_event(canvas.global_position + anchor, MOUSE_BUTTON_LEFT)
	Input.parse_input_event(motion)
	mouse_event(motion.position, MOUSE_BUTTON_LEFT, false)
	space = space.duplicate()
	space.pressed = false
	Input.parse_input_event(space)
	await process_frame
	check(canvas.offset.distance_to(previous_offset + Vector2(30, 20)) < 0.01, "Espaço + arrastar desloca visualização")
	check(canvas.document == original and original.dimensions == Vector2i(1920, 1080), "Navegação preserva documento")
	await key(KEY_0)
	check(is_equal_approx(canvas.zoom, 1.0), "0 retorna a 100%")
	await key(KEY_F)
	await capture("regression-editor-document.png")
	await resize_window(Vector2i(960, 640))
	await process_frame
	await process_frame
	check(canvas.size.x >= 500 and canvas.size.y >= 400, "Layout mínimo 960×640 mantém tela útil")
	check(canvas.fitting and (Vector2(original.dimensions) * canvas.zoom).x <= canvas.size.x, "Ajuste acompanha resize")
	await key(KEY_0)
	check(is_equal_approx(canvas.zoom, 1.0), "100% funciona após resize")
	await key(KEY_F)
	await capture("regression-editor-minimum.png")
	app.show_new_document()
	app.width_input.text = "0"
	app.create_document()
	check(canvas.document == original, "Erro de novo documento preserva documento atual")
	app.width_input.text = "512"
	app.height_input.text = "512"
	app.create_document()
	check(canvas.document != original and canvas.document.dimensions == Vector2i(512, 512), "Novo documento substitui página vazia")
	app.show_new_document()
	app.width_input.text = "8192"
	app.height_input.text = "1"
	app.create_document()
	check(canvas.document.dimensions == Vector2i(8192, 1) and not app.new_dialog.visible, "Cria página nos limites de dimensão")
	check(is_finite(canvas.zoom) and canvas.zoom >= 0.05, "Enquadramento de página extrema é finito")
	print("RESULT: %d checks, %d failures" % [checks, failures])
	if "--exit-menu" in OS.get_cmdline_user_args():
		if failures != 0:
			quit(1)
		else:
			file_menu.get_popup().id_pressed.emit(2)
		return
	app.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
