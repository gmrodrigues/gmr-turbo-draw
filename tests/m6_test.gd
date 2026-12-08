extends "res://tests/m4_test.gd"

const Shape = preload("res://scripts/drawing/shape.gd")
const Grid = preload("res://scripts/model/drawing_grid.gd")

func near(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) < 0.01

func has_vertex(shape: PackedVector2Array, point: Vector2) -> bool:
	for vertex in shape:
		if near(vertex, point):
			return true
	return false

func draw_shape(document: Resource, kind: int, from: Vector2, to: Vector2, color := Color.RED, size := 4.0, opacity := 1.0, filled := false, erase := false, proportional := false, centered := false) -> bool:
	return Shape.draw(document, kind, Shape.points(kind, from, to, proportional, centered), color, size, opacity, erase, filled)

func clean_outside(document: Resource) -> bool:
	for layer in document.layers:
		for tile_key in layer.tiles:
			var image: Image = layer.tiles[tile_key]
			for y in range(Document.TILE_SIZE):
				for x in range(Document.TILE_SIZE):
					if not document.contains_pixel(tile_key * Document.TILE_SIZE + Vector2i(x, y)) and image.get_pixel(x, y).a != 0:
						return false
	return true

func pointer(point: Vector2, pressed: Variant, shift := false, alt := false) -> void:
	var event: InputEventMouse
	if pressed == null:
		event = InputEventMouseMotion.new()
		event.relative = Vector2(1, 0)
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
	event.position = point_on_canvas(point)
	event.global_position = event.position
	event.shift_pressed = shift
	event.alt_pressed = alt
	Input.parse_input_event(event)

func drag(from: Vector2, to: Vector2, shift := false, alt := false) -> void:
	pointer(from, true, shift, alt)
	pointer(from.lerp(to, 0.5), null, shift, alt)
	pointer(to, null, shift, alt)
	pointer(to, false, shift, alt)

func shift_g() -> void:
	await key(KEY_1 if app.canvas.shape_kind < 0 else KEY_4)

func v3_manifest(grid: Variant) -> Dictionary:
	return {"format": Store.FORMAT, "version": 3, "width": 70, "height": 71, "active_frame_id": 1, "fps": 12, "loop": true, "grid": grid,
		"frames": [{"id": 1, "duration_ticks": 1, "active_layer_id": 1, "layers": [{"id": 1, "name": "Camada 1", "visible": true, "opacity": 1.0, "tiles": []}]}]}

func run() -> void:
	Input.use_accumulated_input = false
	await resize_window(Vector2i(1280, 800))
	temp_dir = "user://m6-tests-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(temp_dir))

	# Geometry.
	var rectangle := Shape.points(Shape.Kind.RECTANGLE, Vector2(50, 40), Vector2(10, 20))
	check(rectangle.size() == 4 and has_vertex(rectangle, Vector2(10, 20)) and has_vertex(rectangle, Vector2(50, 40)), "Retângulo usa a caixa do arrasto em qualquer direção")
	var square := Shape.points(Shape.Kind.SQUARE, Vector2(10, 10), Vector2(40, 20))
	check(has_vertex(square, Vector2(40, 40)), "Quadrado é sempre regular pelo maior lado")
	var rhombus := Shape.points(Shape.Kind.RHOMBUS, Vector2(0, 0), Vector2(40, 20))
	check(has_vertex(rhombus, Vector2(20, 0)) and has_vertex(rhombus, Vector2(40, 10)) and has_vertex(rhombus, Vector2(20, 20)) and has_vertex(rhombus, Vector2(0, 10)), "Losango liga os pontos médios da caixa")
	var regular_rhombus := Shape.points(Shape.Kind.RHOMBUS, Vector2(0, 0), Vector2(40, 20), true)
	check(has_vertex(regular_rhombus, Vector2(20, 40)), "Shift deixa o losango com diagonais iguais")
	var triangle := Shape.points(Shape.Kind.TRIANGLE, Vector2(0, 0), Vector2(40, 30))
	check(triangle.size() == 3 and has_vertex(triangle, Vector2(20, 0)) and has_vertex(triangle, Vector2(40, 30)) and has_vertex(triangle, Vector2(0, 30)), "Triângulo isósceles com vértice superior central")
	var equilateral := Shape.points(Shape.Kind.TRIANGLE, Vector2(0, 0), Vector2(40, 10), true)
	check(absf(equilateral[0].distance_to(equilateral[1]) - equilateral[1].distance_to(equilateral[2])) < 0.01 and absf(equilateral[1].distance_to(equilateral[2]) - 40) < 0.01, "Shift produz triângulo equilátero")
	var circle := Shape.points(Shape.Kind.CIRCLE, Vector2(100, 100), Vector2(130, 110), false, true)
	var round_shape := true
	for point in circle:
		round_shape = round_shape and absf(point.distance_to(Vector2(100, 100)) - 30) < 0.01
	check(round_shape and circle.size() >= 24, "Círculo com Alt usa o início como centro e raio pelo maior eixo")
	var ellipse := Shape.points(Shape.Kind.ELLIPSE, Vector2(0, 0), Vector2(60, 20))
	check(has_vertex(ellipse, Vector2(60, 10)) and Rect2(0, 0, 60, 20).grow(0.01).has_point(ellipse[ellipse.size() / 4]), "Elipse inscrita na caixa")
	var line := Shape.points(Shape.Kind.LINE, Vector2(0, 0), Vector2(50, 8), true)
	check(absf(line[1].y) < 0.01 and absf(line[1].x - Vector2(50, 8).length()) < 0.01, "Shift prende a reta em múltiplos de 45° mantendo o comprimento")
	var diagonal := Shape.points(Shape.Kind.LINE, Vector2(0, 0), Vector2(30, 26), true)
	check(absf(diagonal[1].x - diagonal[1].y) < 0.01, "Reta próxima da diagonal encaixa em 45°")
	var centered_line := Shape.points(Shape.Kind.LINE, Vector2(50, 50), Vector2(60, 50), false, true)
	check(near(centered_line[0], Vector2(40, 50)) and near(centered_line[1], Vector2(60, 50)), "Alt desenha a reta a partir do centro")

	# Rasterization.
	var document := fresh(256, 160)
	check(draw_shape(document, Shape.Kind.RECTANGLE, Vector2(20, 20), Vector2(100, 80), Color.RED, 4, 0.5), "Retângulo é desenhado")
	check(document.undo_stack.size() == 1, "Forma inteira é uma operação de histórico")
	check(same_color(document.get_pixel(Vector2i(60, 20)), Color(1, 0, 0, 0.5)), "Contorno respeita cor e opacidade")
	check(absf(document.get_pixel(Vector2i(20, 20)).a - 0.5) < 0.01, "Vértice não acumula opacidade")
	check(document.get_pixel(Vector2i(60, 50)).a == 0, "Contorno mantém interior transparente")
	document.undo()
	check(document.tiles.is_empty(), "Desfazer forma remove seus pixels")
	document.redo()
	check(document.get_pixel(Vector2i(60, 20)).a > 0.49, "Refazer forma restaura pixels")
	var filled := fresh(256, 160)
	draw_shape(filled, Shape.Kind.RECTANGLE, Vector2(20, 20), Vector2(100, 80), Color.BLUE, 4, 1, true)
	check(same_color(filled.get_pixel(Vector2i(60, 50)), Color.BLUE) and filled.get_pixel(Vector2i(19, 50)).a == 0 and filled.get_pixel(Vector2i(101, 50)).a == 0, "Preenchimento cobre exatamente a caixa")
	draw_shape(filled, Shape.Kind.CIRCLE, Vector2(180, 80), Vector2(210, 80), Color.GREEN, 4, 1, true, false, false, true)
	var edge_alpha: float = filled.get_pixel(Vector2i(209, 92)).a
	check(filled.get_pixel(Vector2i(180, 80)).a > 0.99 and filled.get_pixel(Vector2i(180, 112)).a == 0, "Círculo preenchido cobre o centro e para no raio")
	var soft := false
	for y in range(50, 111):
		var alpha: float = filled.get_pixel(Vector2i(180 + roundi(sqrt(maxf(0, 900 - (y - 80) * (y - 80)))), y)).a
		soft = soft or (alpha > 0.05 and alpha < 0.95)
	check(soft or (edge_alpha > 0 and edge_alpha < 1), "Borda do preenchimento tem antialiasing")
	draw_shape(filled, Shape.Kind.RECTANGLE, Vector2(30, 30), Vector2(50, 50), Color.WHITE, 4, 1, true, true)
	check(filled.get_pixel(Vector2i(40, 40)).a == 0 and filled.get_pixel(Vector2i(60, 60)).a > 0.99, "Forma com borracha apaga somente sua área")
	for kind in range(Shape.NAMES.size()):
		var each := fresh(128, 128)
		var drawn := draw_shape(each, kind, Vector2(20, 20), Vector2(100, 90))
		check(drawn and not each.tiles.is_empty() and each.undo_stack.size() == 1, "%s produz pixels e uma operação" % Shape.NAMES[kind])
	var layered := fresh(128, 128)
	var bottom: Resource = layered.active_layer()
	layered.add_layer("Formas")
	draw_shape(layered, Shape.Kind.ELLIPSE, Vector2(10, 10), Vector2(100, 60))
	check(bottom.tiles.is_empty() and not layered.active_layer().tiles.is_empty(), "Forma afeta somente a camada ativa")
	layered.set_layer_visible(false)
	var count: int = layered.undo_stack.size()
	check(not draw_shape(layered, Shape.Kind.RECTANGLE, Vector2(10, 10), Vector2(50, 50)) and layered.undo_stack.size() == count, "Camada oculta não recebe forma")
	var tiny := fresh(64, 64)
	check(not draw_shape(tiny, Shape.Kind.RECTANGLE, Vector2(10, 10), Vector2(10.3, 10.2)) and tiny.undo_stack.is_empty(), "Clique sem arrasto não cria forma")
	var clipped := fresh(70, 70)
	draw_shape(clipped, Shape.Kind.ELLIPSE, Vector2(-200, -100), Vector2(260, 150), Color.BLACK, 12, 1)
	draw_shape(clipped, Shape.Kind.TRIANGLE, Vector2(-40, -40), Vector2(140, 90), Color.BLACK, 4, 1, true)
	check(clipped.get_pixel(Vector2i(35, 35)).a > 0.99 and clean_outside(clipped), "Formas além da página são recortadas, inclusive no último bloco")
	var outside := fresh(64, 64)
	check(draw_shape(outside, Shape.Kind.RECTANGLE, Vector2(-100, -100), Vector2(-50, -50)) and outside.tiles.is_empty() and outside.undo_stack.is_empty(), "Forma inteiramente externa não altera documento")

	# Grid model.
	var grid := Grid.new()
	grid.origin = Vector2(100, 100)
	grid.spacing = Vector2(32, 16)
	check(near(grid.snap(Vector2(117, 109)), Vector2(132, 116)) and near(grid.snap(Vector2(88, 95)), Vector2(100, 100)), "Ímã cartesiano encaixa na interseção mais próxima")
	check(near(grid.coordinates(Vector2(110, 90)), Vector2(10, 10)) and grid.describe(Vector2(110, 90)) == "x 10 · y 10", "Coordenadas cartesianas partem da origem com Y para cima")
	grid.mode = Grid.Mode.POLAR
	grid.radius_step = 50
	grid.angle_step = 45
	check(near(grid.snap(Vector2(140, 62)), Vector2(100, 100) + Vector2(1, -1).normalized() * 50), "Ímã polar encaixa raio e ângulo")
	check(near(grid.snap(Vector2(110, 95)), Vector2(100, 100)), "Ímã polar perto da origem encaixa na origem")
	var polar_value := grid.coordinates(Vector2(100, 50))
	check(absf(polar_value.x - 50) < 0.01 and absf(polar_value.y - 90) < 0.01 and grid.describe(Vector2(50, 100)) == "r 50.0 · θ 180.0°", "Coordenadas polares em raio e graus anti-horários")
	var settings := grid.to_dictionary()
	check(not grid.apply({"mode": "hex"}, Vector2i(200, 200)).is_empty() and grid.mode == Grid.Mode.POLAR, "Modo inválido é recusado sem alterar a grade")
	var bad := settings.duplicate()
	bad.spacing_x = 0
	check(not grid.apply(bad, Vector2i(200, 200)).is_empty() and grid.spacing.x == 32, "Espaçamento inválido é recusado")
	bad = settings.duplicate()
	bad.origin_x = 500
	check(not grid.apply(bad, Vector2i(200, 200)).is_empty() and grid.origin == Vector2(100, 100), "Origem fora da página é recusada")
	var settings_doc := fresh(200, 100)
	check(settings_doc.grid.origin == Vector2(100, 50), "Origem padrão fica no centro da página")
	settings_doc.update_grid({"visible": true, "magnet": true})
	check(settings_doc.is_modified() and settings_doc.undo_stack.is_empty(), "Alterar grade marca projeto alterado sem entrar no histórico")
	settings_doc.mark_saved()
	settings_doc.update_grid({"visible": true})
	check(not settings_doc.is_modified(), "Repetir o mesmo valor não marca alteração")
	check(not settings_doc.update_grid({"angle_step": 0}).is_empty() and not settings_doc.is_modified(), "Valor inválido na grade não altera documento")

	# Persistence.
	settings_doc.update_grid({"mode": "polar", "radius_step": 25, "angle_step": 30, "origin_x": 40, "origin_y": 60})
	draw_shape(settings_doc, Shape.Kind.CIRCLE, Vector2(40, 60), Vector2(70, 60), Color.RED, 4, 1, false, false, false, true)
	var path := ProjectSettings.globalize_path(temp_dir.path_join("grid.tdraw"))
	check(Store.save_project(settings_doc, path).is_empty(), "Projeto com grade é salvo")
	var reopened := Store.read_project(path)
	check(reopened.has("document") and reopened.document.grid.to_dictionary() == settings_doc.grid.to_dictionary(), "Reabrir preserva sistema, ímã, origem e passos da grade")
	check(reopened.has("document") and animation_equal(settings_doc, reopened.document) and not reopened.document.is_modified(), "Reabrir preserva pixels das formas e começa sem alterações")
	var reader := ZIPReader.new()
	reader.open(path)
	var manifest: Dictionary = JSON.parse_string(reader.read_file("manifest.json").get_string_from_utf8())
	reader.close()
	check(manifest.version == Store.BASE_VERSION and manifest.grid.mode == "polar", "Manifesto grava versão 2D compatível com objeto grid")
	var legacy_path := ProjectSettings.globalize_path(temp_dir.path_join("legacy.tdraw"))
	archive(legacy_path, valid_manifest())
	var legacy := Store.read_project(legacy_path)
	check(legacy.has("document") and not legacy.document.grid.visible and legacy.document.grid.origin == Vector2(35, 35), "Projeto antigo abre com grade padrão")
	var v2 := v3_manifest(null)
	v2.version = 2
	v2.erase("grid")
	var v2_path := ProjectSettings.globalize_path(temp_dir.path_join("v2.tdraw"))
	archive(v2_path, v2)
	check(Store.read_project(v2_path).has("document"), "Projeto v2 continua compatível")
	var invalid_path := ProjectSettings.globalize_path(temp_dir.path_join("invalid-grid.tdraw"))
	var invalid_grid: Dictionary = settings_doc.grid.to_dictionary()
	invalid_grid.origin_x = 900
	archive(invalid_path, v3_manifest(invalid_grid))
	check(Store.read_project(invalid_path).has("error"), "Grade inválida no arquivo é recusada")
	archive(invalid_path, v3_manifest(null))
	check(Store.read_project(invalid_path).has("error"), "Formato v3 da PR exige grade válida")

	# Interface and events.
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	await process_frame
	await key(KEY_N, true)
	app.width_input.text = "512"
	app.height_input.text = "384"
	await key(KEY_TAB)
	await key(KEY_ENTER)
	var canvas = app.canvas
	canvas.actual_size()
	var active: Resource = canvas.document
	app.pressure_input.select(0)
	app.pressure_input.item_selected.emit(0)
	app.size_input.value = 4
	app.color_button.color = Color.RED
	app.color_button.color_changed.emit(Color.RED)
	app.shape_buttons[Shape.Kind.RECTANGLE].pressed.emit()
	await process_frame
	check(canvas.shape_kind == Shape.Kind.RECTANGLE and app.shape_buttons[Shape.Kind.RECTANGLE].button_pressed and not app.brush_button.button_pressed, "Botão seleciona retângulo e mostra estado na paleta")
	app.shape_buttons[Shape.Kind.ELLIPSE].pressed.emit()
	check(canvas.shape_kind == Shape.Kind.ELLIPSE and not app.shape_buttons[Shape.Kind.RECTANGLE].button_pressed, "Botão da paleta seleciona forma")
	app.shape_buttons[Shape.Kind.RECTANGLE].pressed.emit()
	await process_frame
	pointer(Vector2(50, 50), true)
	pointer(Vector2(150, 120), null)
	check(canvas.shaping and active.tiles.is_empty() and active.undo_stack.is_empty(), "Prévia acompanha o arrasto sem alterar pixels")
	pointer(Vector2(150, 120), false)
	check(not canvas.shaping and active.undo_stack.size() == 1, "Soltar grava a forma em uma operação")
	check(active.get_pixel(Vector2i(100, 50)).a > 0.99 and active.get_pixel(Vector2i(100, 85)).a == 0, "Contorno do retângulo desenhado por eventos")
	pointer(Vector2(200, 50), true)
	pointer(Vector2(260, 90), null)
	await key(KEY_ESCAPE)
	pointer(Vector2(260, 90), false)
	check(not canvas.shaping and active.undo_stack.size() == 1 and active.get_pixel(Vector2i(230, 50)).a == 0, "Esc cancela a prévia sem alterar documento")
	pointer(Vector2(200, 50), true)
	pointer(Vector2(260, 90), null)
	canvas.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	pointer(Vector2(260, 90), false)
	check(not canvas.shaping and active.undo_stack.size() == 1, "Perda de foco cancela a forma")
	app.shape_buttons[Shape.Kind.SQUARE].pressed.emit()
	await process_frame
	drag(Vector2(200, 50), Vector2(260, 70))
	check(active.get_pixel(Vector2i(230, 110)).a > 0.99, "Quadrado usa o maior lado do arrasto")
	app.shape_buttons[Shape.Kind.ELLIPSE].pressed.emit()
	await process_frame
	await key(KEY_1)
	drag(Vector2(300, 60), Vector2(360, 80))
	await key(KEY_1)
	check(active.get_pixel(Vector2i(330, 120)).a > 0.99, "1 torna a elipse um círculo")
	app.shape_buttons[Shape.Kind.CIRCLE].pressed.emit()
	await process_frame
	await key(KEY_2)
	drag(Vector2(420, 80), Vector2(450, 80))
	await key(KEY_2)
	check(active.get_pixel(Vector2i(420, 50)).a > 0.99 and active.get_pixel(Vector2i(420, 80)).a == 0, "2 desenha o círculo a partir do centro")
	await key(KEY_3)
	check(app.fill_input.button_pressed and canvas.shape_filled, "3 liga o preenchimento")
	app.shape_buttons[Shape.Kind.TRIANGLE].pressed.emit()
	await process_frame
	drag(Vector2(40, 150), Vector2(120, 220))
	check(active.get_pixel(Vector2i(80, 200)).a > 0.99, "Triângulo preenchido pela interface")
	app.shape_buttons[Shape.Kind.RHOMBUS].pressed.emit()
	await process_frame
	drag(Vector2(150, 150), Vector2(230, 220))
	check(active.get_pixel(Vector2i(190, 185)).a > 0.99 and active.get_pixel(Vector2i(155, 155)).a == 0, "Losango preenchido pela interface")
	await key(KEY_3)
	count = active.undo_stack.size()
	await key(KEY_Z, true)
	check(active.get_pixel(Vector2i(190, 185)).a == 0 and active.undo_stack.size() == count - 1, "Ctrl+Z desfaz a última forma")
	await key(KEY_Y, true)
	check(active.get_pixel(Vector2i(190, 185)).a > 0.99, "Ctrl+Y refaz a forma")
	count = active.undo_stack.size()
	var button_center: Vector2 = app.shape_buttons[0].global_position + app.shape_buttons[0].size / 2
	mouse_event(button_center, MOUSE_BUTTON_LEFT)
	mouse_event(button_center, MOUSE_BUTTON_LEFT, false)
	check(active.undo_stack.size() == count, "Clicar na paleta não desenha")

	# Grid through the interface.
	await shift_g()
	check(active.grid.visible and app.grid_visible_input.button_pressed and active.is_modified(), "4 mostra a grade e marca o projeto")
	await key(KEY_2 if app.canvas.shape_kind < 0 else KEY_5)
	check(active.grid.magnet and app.grid_magnet_input.button_pressed, "5 liga o ímã")
	app.shape_buttons[Shape.Kind.LINE].pressed.emit()
	await process_frame
	app.size_input.value = 20
	drag(Vector2(52, 302), Vector2(148, 298))
	check(active.get_pixel(Vector2i(100, 288)).a > 0.99 and active.get_pixel(Vector2i(100, 299)).a == 0, "Ímã encaixa início e fim da reta na grade cartesiana")
	app.grid_inputs.spacing_x.value = 50
	check(active.grid.spacing.x == 50, "Espaçamento pela interface altera a grade")
	app.grid_mode_input.select(1)
	app.grid_mode_input.item_selected.emit(1)
	check(active.grid.mode == Grid.Mode.POLAR and app.polar_box.visible and not app.cartesian_box.visible, "Interface alterna para coordenadas polares")
	await key(KEY_2 if app.canvas.shape_kind < 0 else KEY_5)
	check(not active.grid.magnet, "5 desliga o ímã")
	var hover := InputEventMouseMotion.new()
	hover.position = point_on_canvas(Vector2(256 + 30, 192 - 30))
	hover.global_position = hover.position
	Input.parse_input_event(hover)
	await process_frame
	check(app.coord_info.text.begins_with("r 42.") and "θ 45.0°" in app.coord_info.text, "Cursor mostra raio e ângulo")
	var composite_before: PackedByteArray = active.composite_image().get_data()
	await process_frame
	check(active.composite_image().get_data() == composite_before and active.grid.visible, "Grade visível não entra na composição exportada")
	app.select_tool(false)
	check(canvas.shape_kind == -1 and app.brush_button.button_pressed and not app.shape_buttons[Shape.Kind.LINE].button_pressed, "Pincel volta ao desenho livre")
	app.canvas.fit_document()
	await capture("m6-polar.png")
	app.grid_mode_input.select(0)
	app.grid_mode_input.item_selected.emit(0)
	app.shape_buttons[Shape.Kind.RECTANGLE].pressed.emit()
	await process_frame
	await capture("m6-editor.png")
	await resize_window(Vector2i(960, 640))
	app.canvas.fit_document()
	await process_frame
	check(app.canvas.size.x >= 480 and app.canvas.size.y >= 400, "Paleta e grade mantêm área útil em 960×640")
	await capture("m6-minimum.png")
	print("RESULT M6: %d checks, %d failures" % [checks, failures])
	app.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
