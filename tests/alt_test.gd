extends "res://tests/m2_test.gd"

func eraser_key(pressed: bool, ctrl := false) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = pressed
	event.alt_pressed = false
	event.ctrl_pressed = ctrl
	Input.parse_input_event(event)
	await process_frame

func ctrl(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_CTRL
	event.physical_keycode = KEY_CTRL
	event.pressed = pressed
	event.ctrl_pressed = pressed
	Input.parse_input_event(event)
	await process_frame

func sketch_alpha(document: Resource, point: Vector2i) -> float:
	var key := Vector2i(point.x / 64, point.y / 64)
	return document.active_layer().sketch_tiles[key].get_pixel(point.x % 64, point.y % 64).a if document.active_layer().sketch_tiles.has(key) else 0.0

func run() -> void:
	Input.use_accumulated_input = false
	await resize_window(Vector2i(1280, 800))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	var document := fresh(256, 256)
	app.install_document(document, "")
	await process_frame
	app.canvas.pressure_mode = 0
	paint(document, Vector2(20, 60), Vector2(230, 60), Color.BLUE, 20)
	await eraser_key(true)
	check(app.canvas.escape_held and not app.canvas.eraser, "Esc ativa borracha temporária e preserva pincel selecionado")
	check(app.eraser_button.button_pressed and not app.brush_button.button_pressed, "Esc destaca botão Borracha")
	gesture(Vector2(60, 60), Vector2(120, 60))
	await process_frame
	check(document.get_pixel(Vector2i(90, 60)).a == 0, "Esc apaga pixels finais com eventos de ponteiro")
	await capture("alt-eraser/held.png")
	await eraser_key(false)
	check(not app.canvas.escape_held and not app.canvas.eraser and app.brush_button.button_pressed, "Soltar Esc retorna ao pincel anterior")
	app.undo()
	check(document.get_pixel(Vector2i(90, 60)).b > 0.99, "Undo restaura trecho apagado por Esc")
	app.redo()
	check(document.get_pixel(Vector2i(90, 60)).a == 0, "Redo reaplica borracha temporária")
	gesture(Vector2(60, 100), Vector2(120, 100))
	check(document.get_pixel(Vector2i(90, 100)).a > 0.99, "Após soltar Esc volta a desenhar")
	app.select_tool(true)
	await eraser_key(true)
	await eraser_key(false)
	check(app.canvas.eraser and app.eraser_button.button_pressed, "Se borracha já estava selecionada, soltar Esc a preserva")
	app.select_tool(false)
	await ctrl(true)
	gesture(Vector2(20, 140), Vector2(230, 140))
	check(sketch_alpha(document, Vector2i(90, 140)) > 0.99, "Ctrl prepara esboço para testar borracha")
	await eraser_key(true, true)
	gesture(Vector2(60, 140), Vector2(120, 140))
	check(sketch_alpha(document, Vector2i(90, 140)) == 0 and document.get_pixel(Vector2i(90, 100)).a > 0.99, "Ctrl+Esc apaga só esboço e preserva desenho final")
	await eraser_key(false, true)
	check(app.canvas.ctrl_held and not app.canvas.escape_held and app.brush_button.button_pressed, "Soltar Esc mantendo Ctrl retorna ao pincel de esboço")
	gesture(Vector2(60, 140), Vector2(120, 140))
	check(sketch_alpha(document, Vector2i(90, 140)) > 0.99, "Ctrl continua desenhando esboço após soltar Esc")
	await ctrl(false)
	# Physical order is represented by delivering each movement before the modifier.
	paint(document, Vector2(20, 200), Vector2(230, 200), Color.BLUE, 20)
	mouse_event(point_on_canvas(Vector2(20, 200)), MOUSE_BUTTON_LEFT)
	motion(Vector2(60, 200))
	await process_frame
	await eraser_key(true)
	motion(Vector2(120, 200))
	await process_frame
	await eraser_key(false)
	motion(Vector2(200, 200))
	await process_frame
	mouse_event(point_on_canvas(Vector2(200, 200)), MOUSE_BUTTON_LEFT, false)
	check(document.get_pixel(Vector2i(90, 200)).a == 0 and document.get_pixel(Vector2i(170, 200)).a > 0.99, "Esc alterna borracha e pincel durante o mesmo gesto")
	await eraser_key(true)
	app.canvas.notification(Control.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not app.canvas.escape_held and app.canvas.stroke == null and app.brush_button.button_pressed, "Perda de foco remove Esc e restaura destaque da ferramenta")
	await eraser_key(false)
	var was_modified: bool = document.is_modified()
	var history: int = document.undo_stack.size()
	await eraser_key(true)
	await eraser_key(false)
	check(document.is_modified() == was_modified and document.undo_stack.size() == history, "Esc sem desenho não modifica documento ou histórico")
	await capture("alt-eraser/released.png")
	await space_checks()
	print("RESULT SHORTCUTS: %d checks, %d failures" % [checks, failures])
	app.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)

func space_checks() -> void:
	var doc := fresh()
	doc.add_frame()
	doc.set_loop(true)
	app.install_document(doc, "")
	await process_frame
	var history: int = doc.undo_stack.size()
	app.canvas.grab_focus()
	await key(KEY_SPACE)
	check(app.playback.playing and not app.canvas.editing_enabled, "Espaço inicia animação e bloqueia edição")
	var repeated := InputEventKey.new()
	repeated.keycode = KEY_SPACE
	repeated.physical_keycode = KEY_SPACE
	repeated.pressed = true
	repeated.echo = true
	Input.parse_input_event(repeated)
	await process_frame
	check(app.playback.playing, "Repetição de Espaço não alterna a prévia")
	await key(KEY_SPACE)
	check(not app.playback.playing and app.canvas.editing_enabled, "Espaço para animação e restaura edição")
	check(doc.undo_stack.size() == history and doc.tiles.is_empty(), "Atalho de reprodução não pinta nem cria histórico")
	app.brush_button.grab_focus()
	await key(KEY_SPACE)
	check(app.playback.playing, "Espaço inicia mesmo com botão Pincel focado")
	await key(KEY_SPACE)
	check(not app.playback.playing, "Espaço para mesmo com botão focado")
	app.layer_panel.name_input.grab_focus()
	await key(KEY_SPACE)
	check(not app.playback.playing, "Espaço não reproduz enquanto digita nome de camada")
	app.canvas.grab_focus()
	doc.mark_saved()
	app.show_new_document()
	await process_frame
	await key(KEY_SPACE)
	check(not app.playback.playing and app.new_dialog.visible, "Espaço não dispara reprodução no diálogo Novo")
	app.new_dialog.hide()
	app.canvas.grab_focus()
	var popup: PopupPanel = app.layer_panel.current_sketch_color_input.get_popup()
	popup.popup_centered()
	await process_frame
	await key(KEY_SPACE)
	check(not app.playback.playing, "Espaço não dispara reprodução no seletor de cor")
	popup.hide()
	app.canvas.grab_focus()
	await key(KEY_SPACE)
	check(app.playback.playing, "Espaço volta a funcionar após fechar diálogo")
	await key(KEY_SPACE)
