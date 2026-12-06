extends "res://tests/integration_test.gd"

const Region = preload("res://scripts/drawing/region.gd")
const Selection = preload("res://scripts/drawing/selection.gd")

func wait_area() -> void:
	for i in range(600):
		if not app.canvas.area_busy:
			return
		await process_frame
	check(false, "Operação de área termina no prazo")

func bucket(doc: Resource, point: Vector2, plane := "line", erase := false) -> void:
	app.install_document(doc, "")
	app.choose_color(Color.RED)
	app.canvas.actual_size()
	app.canvas.eraser = erase
	app.canvas.ctrl_held = plane == "sketch"
	app.canvas.shift_held = plane == "paint"
	app.canvas.tab_held = plane == "shadow"
	await app.canvas._run_area(point, false)
	app.canvas.ctrl_held = false
	app.canvas.shift_held = false
	app.canvas.tab_held = false

func filled(color: Color) -> Image:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return image

func set_plane_tile(doc: Resource, plane: String, color: Color) -> void:
	doc.active_layer().plane_tiles(plane)[Vector2i.ZERO] = filled(color)

func run() -> void:
	Input.use_accumulated_input = false
	await resize_window(Vector2i(1280, 800))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	await process_frame
	app.choose_color(Color.RED)
	var doc := fresh(128, 96)
	await bucket(doc, Vector2(90, 70))
	check(same_color(doc.get_pixel(Vector2i(0, 0)), Color.RED) and same_color(doc.get_pixel(Vector2i(127, 95)), Color.RED), "Balde preenche região transparente atravessando blocos")
	check(doc.undo_stack.size() == 1, "Balde inteiro gera uma operação de histórico")
	doc.undo()
	check(doc.active_layer().tiles.is_empty(), "Undo do balde restaura transparência e remove blocos")
	doc.redo()
	check(same_color(doc.get_pixel(Vector2i(90, 70)), Color.RED), "Redo restaura preenchimento completo")
	await bucket(doc, Vector2(90, 70), "line", true)
	check(doc.active_layer().tiles.is_empty(), "Borracha com balde apaga a região conectada")

	for plane in ["paint", "shadow", "sketch"]:
		var isolated := fresh(96, 96)
		set_plane_tile(isolated, "line", Color.BLUE)
		await bucket(isolated, Vector2(80, 80), plane)
		check(not isolated.active_layer().plane_tiles(plane).is_empty() and same_color(isolated.layer_pixel(isolated.active_layer(), Vector2i(20, 20)), Color.BLUE), "Balde modifica somente subcamada " + plane)
		isolated.undo()
		check(isolated.active_layer().plane_tiles(plane).is_empty(), "Undo mantém destino correto: " + plane)
	var hidden := fresh(64, 64)
	hidden.active_layer().visible = false
	await bucket(hidden, Vector2(20, 20))
	check(hidden.active_layer().tiles.is_empty(), "Balde não pinta traço de camada oculta")
	await bucket(hidden, Vector2(20, 20), "sketch")
	check(not hidden.active_layer().sketch_tiles.is_empty(), "Balde permite esboço independente da visibilidade")

	var divided := fresh(64, 64)
	var image := filled(Color.TRANSPARENT)
	for y in range(64): image.set_pixel(32, y, Color.BLACK)
	divided.tiles[Vector2i.ZERO] = image
	await bucket(divided, Vector2(10, 10))
	check(divided.get_pixel(Vector2i(20, 20)).r > 0.99 and divided.get_pixel(Vector2i(45, 20)).a == 0, "Balde respeita barreira na própria subcamada")
	var history: int = divided.undo_stack.size()
	await bucket(divided, Vector2(10, 10))
	check(divided.undo_stack.size() == history, "Preencher com mesma cor não cria histórico vazio")

	var selected := fresh(128, 128)
	var mask: RefCounted = selected.active_frame().selection
	mask.fill_polygon(PackedVector2Array([Vector2(10, 10), Vector2(50, 10), Vector2(50, 50), Vector2(10, 50)]), selected.dimensions)
	await bucket(selected, Vector2(20, 20))
	check(selected.get_pixel(Vector2i(25, 25)).r > 0.99 and selected.get_pixel(Vector2i(70, 25)).a == 0, "Balde respeita seleção ativa")
	var stroke := Stroke.new(selected, Vector2(30, 80), Color.BLUE, 40, 1, false, 0)
	stroke.add_point(Vector2(30, 20), 1, true)
	stroke.finish()
	check(selected.get_pixel(Vector2i(30, 60)).a == 0, "Pincel também é recortado pela seleção")
	var polygon := Shape.points(Shape.Kind.RECTANGLE, Vector2(0, 0), Vector2(100, 100))
	Shape.draw(selected, Shape.Kind.RECTANGLE, polygon, Color.GREEN, 4, 1, false, true)
	check(selected.get_pixel(Vector2i(20, 20)).g > 0.99 and selected.get_pixel(Vector2i(80, 80)).a == 0, "Formas preenchidas obedecem à seleção")

	var ui_doc := fresh(256, 192)
	app.install_document(ui_doc, "")
	app.canvas.actual_size()
	app.size_input.value = 6
	app.canvas.eraser = false
	await hold(KEY_S, true)
	check(app.canvas.selection_held and app.context_info.text.contains("varinha"), "S ativa seleção temporária e contexto")
	pointer(Vector2(20, 20), true)
	pointer(Vector2(100, 20), null)
	pointer(Vector2(100, 100), null)
	pointer(Vector2(20, 100), null)
	pointer(Vector2(20, 20), null)
	pointer(Vector2(20, 20), false)
	var selected_mask: RefCounted = ui_doc.active_frame().selection
	check(selected_mask.active and selected_mask.contains(Vector2i(60, 60)) and not selected_mask.contains(Vector2i(150, 120)), "Voltar ao ponto inicial fecha seleção e inclui interior")
	check(app.canvas.selection_path[0] == Vector2(20, 20), "Ponto inicial da seleção permanece marcado")
	check(ui_doc.tiles.is_empty() and ui_doc.undo_stack.is_empty() and not ui_doc.is_modified(), "Selecionar não altera tinta, histórico nem estado salvo")
	await hold(KEY_S, false)
	check(not app.canvas.selection_held and selected_mask.active, "Soltar S restaura ferramenta e mantém seleção")
	ui_doc.add_layer()
	check(ui_doc.active_frame().selection == selected_mask, "Seleção acompanha o quadro ao trocar de camada")
	ui_doc.add_frame()
	check(not ui_doc.active_frame().selection.active, "Outro quadro começa com seleção independente")
	ui_doc.select_frame(ui_doc.frames[0].id)
	check(ui_doc.active_frame().selection == selected_mask, "Voltar ao quadro recupera sua seleção")
	await hold(KEY_S, true)
	await key(KEY_1)
	check(not selected_mask.active, "1 limpa seleção enquanto S está pressionado")
	await key(KEY_2)
	check(selected_mask.coverage(Vector2i(255, 191)) > 0.99, "2 seleciona toda a página")
	await key(KEY_1)
	await hold(KEY_S, false)

	var magic_doc := fresh(128, 96)
	set_plane_tile(magic_doc, "line", Color.BLUE)
	app.install_document(magic_doc, "")
	app.canvas.actual_size()
	await hold(KEY_S, true)
	pointer(Vector2(20, 20), true)
	pointer(Vector2(20, 20), false)
	pointer(Vector2(20, 20), true)
	pointer(Vector2(20, 20), false)
	await wait_area()
	check(magic_doc.active_frame().selection.coverage(Vector2i(50, 50)) > 0.99 and magic_doc.active_frame().selection.coverage(Vector2i(90, 50)) == 0, "Dois toques selecionam somente região contígua da cor tocada")
	check(magic_doc.undo_stack.is_empty() and same_color(magic_doc.get_pixel(Vector2i(20, 20)), Color.BLUE), "Varinha não modifica o desenho")
	await hold(KEY_S, false)
	app.canvas.clear_selection()
	await hold(KEY_A, true)
	check(app.canvas.area_held and app.context_info.text.contains("Balde"), "A ativa balde temporário e contexto")
	app.choose_color(Color.GREEN)
	pointer(Vector2(20, 20), true)
	pointer(Vector2(20, 20), false)
	await wait_area()
	await hold(KEY_A, false)
	check(not app.canvas.area_held and magic_doc.get_pixel(Vector2i(40, 40)).g > 0.99, "Balde por evento funciona e soltar A restaura ferramenta")
	app.canvas.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not app.canvas.area_held and not app.canvas.selection_held, "Perder foco limpa A e S temporários")

	app.shape_buttons[Shape.Kind.RECTANGLE].pressed.emit()
	await process_frame
	for code in [KEY_L, KEY_R, KEY_Q, KEY_D, KEY_T, KEY_C, KEY_O]:
		await key(code)
	check(app.canvas.shape_kind == Shape.Kind.RECTANGLE, "Letras antigas não trocam mais a forma selecionada")
	check(app.shape_buttons[Shape.Kind.RECTANGLE].text == "Retâng.", "Botões das formas não anunciam atalhos por letras")
	var field: LineEdit = app.size_input.get_line_edit()
	field.grab_focus()
	await hold(KEY_S, true)
	await hold(KEY_A, true)
	check(not app.canvas.selection_held and not app.canvas.area_held, "Digitar A ou S em campo não ativa ferramentas")
	await hold(KEY_S, false)
	await hold(KEY_A, false)
	app.canvas.grab_focus()
	await key(KEY_S, true)
	check(not app.canvas.selection_held, "Ctrl+S continua salvar, sem ativar seleção")
	if app.files.file_dialog.visible: app.files.file_dialog.hide()
	app.canvas._set_ctrl(false)

	var large := fresh(512, 512)
	app.install_document(large, "")
	app.canvas._run_area(Vector2(20, 20), false)
	check(app.canvas.area_busy, "Região grande cede execução entre lotes")
	await key(KEY_ESCAPE)
	await process_frame
	check(not app.canvas.area_busy and large.tiles.is_empty() and large.undo_stack.is_empty(), "Cancelar operação em lotes não deixa tinta nem histórico parcial")

	var soft := fresh(64, 64)
	soft.active_frame().selection.active = true
	soft.active_frame().selection.put(Vector2i(20, 20), 0.5)
	await bucket(soft, Vector2(20, 20))
	check(absf(soft.get_pixel(Vector2i(20, 20)).a - 0.5) < 0.01 and soft.get_pixel(Vector2i(21, 20)).a == 0, "Balde respeita cobertura parcial e limites da seleção")
	var half := fresh(64, 64)
	app.install_document(half, "")
	app.choose_color(Color.RED)
	app.canvas.brush_opacity = 0.5
	await app.canvas._run_area(Vector2(20, 20), false)
	check(absf(half.get_pixel(Vector2i(20, 20)).a - 0.5) < 0.01, "Balde mantém opacidade escolhida")
	app.canvas.brush_opacity = 1.0
	var diagonal := fresh(2, 2)
	var tiny := filled(Color.TRANSPARENT)
	tiny.fill_rect(Rect2i(0, 0, 2, 2), Color.BLACK)
	tiny.set_pixel(0, 0, Color.RED)
	tiny.set_pixel(1, 1, Color.RED)
	diagonal.tiles[Vector2i.ZERO] = tiny
	var region := Region.new(diagonal.tiles, diagonal.dimensions, Vector2i.ZERO)
	while not region.step(): pass
	check(region.visited[Vector2i.ZERO].get_pixel(1, 1).r == 0, "Regiões apenas diagonais não são conectadas")

	var released := fresh(192, 128)
	app.install_document(released, "")
	app.canvas.actual_size()
	await hold(KEY_A, true)
	pointer(Vector2(20, 20), true)
	pointer(Vector2(20, 20), false)
	await hold(KEY_A, false)
	await wait_area()
	check(released.get_pixel(Vector2i(180, 120)).a > 0.99, "Soltar A após clicar permite concluir o preenchimento em lotes")

	var native_magic := fresh(96, 96)
	set_plane_tile(native_magic, "line", Color.BLUE)
	var paint := filled(Color.TRANSPARENT)
	paint.fill_rect(Rect2i(10, 10, 20, 20), Color.RED)
	native_magic.active_layer().paint_tiles[Vector2i.ZERO] = paint
	app.install_document(native_magic, "")
	app.canvas.actual_size()
	await hold(KEY_S, true)
	await hold(KEY_SHIFT, true)
	var double_tap := InputEventMouseButton.new()
	double_tap.button_index = MOUSE_BUTTON_LEFT
	double_tap.pressed = true
	double_tap.double_click = true
	double_tap.shift_pressed = true
	double_tap.position = point_on_canvas(Vector2(20, 20))
	double_tap.global_position = double_tap.position
	Input.parse_input_event(double_tap)
	pointer(Vector2(20, 20), false, true)
	await wait_area()
	check(native_magic.active_frame().selection.coverage(Vector2i(25, 25)) > 0.99 and native_magic.active_frame().selection.coverage(Vector2i(40, 40)) == 0, "Duplo clique nativo com Shift seleciona região da pintura sem usar o traço")
	await hold(KEY_SHIFT, false)
	await hold(KEY_S, false)
	temp_dir = "user://area-tests-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(temp_dir))
	var saved := temp_dir.path_join("selection.tdraw")
	check(Store.save_project(native_magic, saved).is_empty(), "Projeto com seleção ativa é salvo")
	var loaded := Store.read_project(saved)
	check(loaded.has("document") and not loaded.document.active_frame().selection.active, "Seleção é auxiliar da sessão e não altera formato do projeto")
	check(same_color(native_magic.composite_image().get_pixel(20, 20), Color.BLUE), "Exportação não contém a sobreposição da seleção")
	await hold(KEY_S, true)
	await capture("selection-magic.png")
	await hold(KEY_S, false)
	var lasso_doc := fresh(256, 192)
	app.install_document(lasso_doc, "")
	app.canvas.actual_size()
	await hold(KEY_S, true)
	pointer(Vector2(40, 40), true)
	pointer(Vector2(140, 40), null)
	pointer(Vector2(140, 140), null)
	pointer(Vector2(40, 140), null)
	pointer(Vector2(40, 40), null)
	pointer(Vector2(40, 40), false)
	await capture("selection-lasso.png")
	await resize_window(Vector2i(960, 640))
	await process_frame
	await process_frame
	check(app.canvas.size.x >= 500 and app.canvas.size.y >= 400, "Novos modos preservam área de desenho mínima")
	await capture("selection-minimum.png")
	await hold(KEY_S, false)
	print("RESULT AREA: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
