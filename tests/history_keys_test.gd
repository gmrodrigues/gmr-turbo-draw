extends "res://tests/integration_test.gd"

func shortcut(code: Key, alt := false, meta := false, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.alt_pressed = alt
	event.meta_pressed = meta
	event.echo = echo
	app._unhandled_key_input(event)

func run() -> void:
	await resize_window(Vector2i(1280, 800))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	var doc := fresh()
	app.install_document(doc, "")
	app.canvas.grab_focus()
	paint(doc, Vector2(40, 40), Vector2(80, 40))
	await key(KEY_Z)
	check(doc.undo_stack.is_empty() and doc.get_pixel(Vector2i(60, 40)).a == 0, "Z desfaz sem Ctrl por evento de teclado")
	await key(KEY_X)
	check(doc.undo_stack.size() == 1 and doc.get_pixel(Vector2i(60, 40)).a > 0.99, "X refaz sem Ctrl por evento de teclado")
	check(app.undo_button.text.ends_with("Z") and app.redo_button.text.ends_with("X"), "Botões mostram os novos atalhos")
	for code in [KEY_Z, KEY_X]:
		shortcut(code, true)
		shortcut(code, false, true)
		shortcut(code, false, false, true)
	check(doc.undo_stack.size() == 1 and doc.redo_stack.is_empty(), "Alt Meta e repetição automática não acionam histórico")
	var field: LineEdit = app.size_input.get_line_edit()
	field.grab_focus()
	shortcut(KEY_Z)
	check(doc.undo_stack.size() == 1, "Z em campo de texto não desfaz desenho")
	app.canvas.grab_focus()
	app._show_new_dialog()
	await process_frame
	shortcut(KEY_Z)
	check(doc.undo_stack.size() == 1, "Z com diálogo aberto não desfaz desenho")
	app.new_dialog.hide()
	app.canvas.grab_focus()
	await key(KEY_Z, true)
	check(doc.undo_stack.is_empty(), "Ctrl+Z continua disponível")
	await key(KEY_Y, true)
	check(doc.undo_stack.size() == 1, "Ctrl+Y continua disponível")
	await key(KEY_Z, false, true)
	check(doc.undo_stack.is_empty(), "Z funciona com Shift no modo pintura")
	await key(KEY_X, false, true)
	check(doc.undo_stack.size() == 1, "X funciona com Shift no modo pintura")
	await hold(KEY_SHIFT, false)
	app.canvas._start_stroke(Vector2(120, 40))
	app.canvas.stroke.add_point(Vector2(140, 40), 0.5, true)
	app.canvas.stroke_has_samples = true
	await key(KEY_Z)
	check(app.canvas.stroke == null and doc.undo_stack.size() == 1, "Z encerra e desfaz o gesto em andamento")
	await key(KEY_X)
	check(doc.undo_stack.size() == 2, "X restaura o gesto desfeito")
	print("RESULT HISTORY_KEYS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
