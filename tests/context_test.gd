extends "res://tests/m6_test.gd"

func run() -> void:
	Input.use_accumulated_input = false
	await resize_window(Vector2i(1280, 800))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	await process_frame
	check(app.context_info.text.contains("Crie ou abra"), "Barra orienta quando não há documento")
	var document := fresh(512, 384)
	app.install_document(document, "")
	var canvas = app.canvas
	canvas.actual_size()
	app.shape_buttons[Shape.Kind.RECTANGLE].pressed.emit()
	await process_frame
	check(app.context_info.text.begins_with("Retângulo") and app.context_info.text.contains("1 · Proporção") and app.context_info.text.contains("2 · Do centro") and app.context_info.text.contains("3 · Preencher"), "Barra mostra opções numéricas da forma ativa")
	var original_zoom: float = canvas.zoom
	await key(KEY_1)
	check(canvas.shape_proportional and app.context_info.text.contains("Proporção [ligado]"), "1 alterna proporção e atualiza estado na barra")
	check(canvas.zoom == original_zoom and not document.is_modified(), "Opção da ferramenta não muda zoom nem documento")
	await key(KEY_2)
	check(canvas.shape_centered and app.context_info.text.contains("Do centro [ligado]"), "2 alterna desenho a partir do centro")
	await key(KEY_3)
	check(canvas.shape_filled and app.fill_input.button_pressed, "3 sincroniza preenchimento e checkbox")
	await key(KEY_3)
	await key(KEY_1)
	await key(KEY_2)
	var legacy_event := InputEventMouseMotion.new()
	legacy_event.shift_pressed = true
	legacy_event.alt_pressed = true
	canvas._update_shape(Vector2(110, 65), legacy_event)
	drag(Vector2(40, 40), Vector2(110, 65))
	check(not canvas.shape_proportional and not canvas.shape_centered, "Shift e Alt não modificam mais opções da forma")
	check(document.get_pixel(Vector2i(75, 40)).a > 0.99 and document.get_pixel(Vector2i(40, 90)).a == 0, "Geometria ignora os modificadores antigos")
	var count: int = document.undo_stack.size()
	pointer(Vector2(180, 100), true)
	pointer(Vector2(240, 120), null)
	await key(KEY_1)
	check(canvas.shaping and canvas.shape_proportional and document.undo_stack.size() == count, "1 atualiza prévia durante arrasto sem criar histórico")
	pointer(Vector2(240, 120), false)
	check(document.get_pixel(Vector2i(210, 160)).a > 0.99 and document.undo_stack.size() == count + 1, "Soltar confirma a opção numérica em uma única operação")
	await key(KEY_1)
	app.shape_buttons[Shape.Kind.LINE].pressed.emit()
	await process_frame
	check(app.context_info.text.contains("Ângulo de 45°") and not app.context_info.text.contains("3 · Preencher"), "Reta mostra opção de ângulo e omite preenchimento")
	await key(KEY_3)
	check(not canvas.shape_filled, "3 não ativa preenchimento na reta")
	await key(KEY_B)
	check(app.context_info.text.begins_with("Pincel") and not app.context_info.text.contains("Proporção"), "Troca de ferramenta atualiza o contexto")
	await key(KEY_1)
	check(document.grid.visible and not canvas.shape_proportional, "1 no pincel alterna grade sem alterar opções da forma")
	await key(KEY_2)
	check(document.grid.magnet, "2 no pincel alterna ímã")
	await key(KEY_E)
	check(app.context_info.text.begins_with("Borracha"), "Borracha tem seu próprio contexto")
	app.shape_buttons[Shape.Kind.RECTANGLE].pressed.emit()
	await process_frame
	var number_input: LineEdit = app.size_input.get_line_edit()
	number_input.grab_focus()
	await key(KEY_1)
	check(not canvas.shape_proportional, "Digitar em campo numérico não aciona ferramenta")
	canvas.grab_focus()
	document.mark_saved()
	app.show_new_document()
	await key(KEY_1)
	check(app.new_dialog != null and app.new_dialog.visible and not canvas.shape_proportional, "Diálogo aberto não recebe atalhos da ferramenta")
	app.new_dialog.hide()
	canvas.grab_focus()
	await key(KEY_1, true)
	await key(KEY_1, false, true)
	check(not canvas.shape_proportional, "Atalhos com Ctrl ou Shift não acionam opção numérica")
	var repeat_key := InputEventKey.new()
	repeat_key.keycode = KEY_1
	repeat_key.pressed = true
	repeat_key.echo = true
	Input.parse_input_event(repeat_key)
	await process_frame
	check(not canvas.shape_proportional, "Repetição automática não alterna estado repetidamente")
	await key(KEY_0)
	check(is_equal_approx(canvas.zoom, 1.0), "0 continua disponível para zoom de 100%")
	await capture("context-options.png")
	await resize_window(Vector2i(960, 640))
	await process_frame
	await process_frame
	check(canvas.size.x >= 500 and canvas.size.y >= 400, "Barra de contexto preserva área útil em 960×640")
	check(app.context_info.get_rect().end.y <= app.size.y and app.context_info.size.x <= app.size.x, "Barra permanece dentro da janela mínima")
	await capture("context-minimum.png")
	print("RESULT CONTEXT: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
