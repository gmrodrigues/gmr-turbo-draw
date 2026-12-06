extends "res://tests/context_test.gd"

func hold(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	event.shift_pressed = code == KEY_SHIFT and pressed
	event.ctrl_pressed = code == KEY_CTRL and pressed
	event.alt_pressed = code == KEY_ALT and pressed
	Input.parse_input_event(event)
	await process_frame

func run() -> void:
	Input.use_accumulated_input = false
	await resize_window(Vector2i(1280, 800))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	await process_frame
	var document := fresh(256, 256)
	app.install_document(document, "")
	var canvas = app.canvas
	canvas.actual_size()
	app.size_input.value = 4
	app.choose_color(Color.RED)
	app.shape_buttons[Shape.Kind.RECTANGLE].pressed.emit()
	await process_frame
	await key(KEY_3)
	await hold(KEY_SHIFT, true)
	drag(Vector2(20, 20), Vector2(100, 80))
	await hold(KEY_SHIFT, false)
	check(document.active_layer().tiles.is_empty() and not document.active_layer().paint_tiles.is_empty(), "Shift com forma desenha na pintura, sem impor proporção")
	check(document.get_pixel(Vector2i(90, 50)).r > 0.99 and document.get_pixel(Vector2i(50, 90)).a == 0, "Forma de pintura mantém geometria retangular numérica")
	app.choose_color(Color.BLUE)
	drag(Vector2(40, 40), Vector2(60, 60))
	check(document.get_pixel(Vector2i(50, 50)).b > 0.99, "Traço da forma fica acima da pintura")
	app.choose_color(Color.BLACK)
	await hold(KEY_TAB, true)
	drag(Vector2(25, 25), Vector2(95, 75))
	await hold(KEY_TAB, false)
	check(document.get_pixel(Vector2i(30, 30)).v < 0.01 and document.get_pixel(Vector2i(50, 50)).b > 0.99, "Sombra geométrica modifica pintura e preserva traço")
	check(not document.active_layer().shadow_tiles.is_empty(), "Tab armazena máscara da forma separadamente")
	var count: int = document.undo_stack.size()
	await hold(KEY_ALT, true)
	check(canvas.alt_held and app.picker_loupe.visible, "Alt continua conta-gotas na ferramenta de forma")
	drag(Vector2(50, 50), Vector2(55, 55))
	await hold(KEY_ALT, false)
	check(document.undo_stack.size() == count and not canvas.shaping and canvas.brush_color.b > 0.99, "Conta-gotas amostra forma sem desenhar nem alterar centro")
	check(not canvas.shape_centered and not canvas.shape_proportional, "Modificadores globais não alteram opções geométricas")
	await hold(KEY_CTRL, true)
	drag(Vector2(120, 20), Vector2(150, 50))
	await hold(KEY_CTRL, false)
	check(not document.active_layer().sketch_tiles.is_empty() and document.get_pixel(Vector2i(135, 35)).a == 0, "Ctrl cria forma no esboço sem contaminar arte final")
	count = document.undo_stack.size()
	await hold(KEY_ESCAPE, true)
	drag(Vector2(40, 40), Vector2(60, 60))
	await hold(KEY_ESCAPE, false)
	check(document.get_pixel(Vector2i(50, 50)).v < 0.01 and document.undo_stack.size() == count + 1, "Esc antes do arrasto apaga somente a forma de traço e revela pintura sombreada")
	pointer(Vector2(160, 100), true)
	pointer(Vector2(200, 140), null)
	count = document.undo_stack.size()
	await key(KEY_ESCAPE)
	pointer(Vector2(200, 140), false)
	check(not canvas.shaping and document.undo_stack.size() == count, "Esc durante a prévia cancela sem desenhar ou apagar")
	document.update_grid({"mode": "polar", "angle_step": 30, "magnet": true})
	temp_dir = "user://integration-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(temp_dir))
	var path := temp_dir.path_join("all-planes.tdraw")
	check(Store.save_project(document, path).is_empty(), "Projeto integrado salva grade e todas as subcamadas")
	var reopened := Store.read_project(path)
	check(reopened.has("document") and reopened.document.grid.to_dictionary() == document.grid.to_dictionary(), "Formato atual preserva a grade")
	if reopened.has("document"):
		var loaded: Resource = reopened.document
		var planes_equal := true
		for plane in ["line", "paint", "shadow", "sketch"]:
			var before: Dictionary = document.active_layer().plane_tiles(plane)
			var after: Dictionary = loaded.active_layer().plane_tiles(plane)
			planes_equal = planes_equal and before.size() == after.size()
			for tile in before:
				planes_equal = planes_equal and after.has(tile) and before[tile].get_data() == after[tile].get_data()
		check(planes_equal, "Reabertura preserva byte a byte traço, pintura, sombra e esboço")
	var legacy_path := temp_dir.path_join("pr-v3.tdraw")
	var legacy_grid := Grid.new()
	legacy_grid.origin = Vector2(35, 35)
	legacy_grid.mode = Grid.Mode.POLAR
	var legacy := v3_manifest(legacy_grid.to_dictionary())
	archive(legacy_path, legacy)
	var old_pr := Store.read_project(legacy_path)
	check(old_pr.has("document") and old_pr.document.grid.mode == Grid.Mode.POLAR, "Arquivo v3 da PR original continua abrindo com sua grade")
	# v5 without grid must remain supported independently from the PR's v3.
	legacy.version = 5
	legacy.erase("grid")
	legacy.show_all_sketches = true
	var layer: Dictionary = legacy.frames[0].layers[0]
	layer.sketch_visible = true
	layer.sketch_opacity = 0.25
	layer.sketch_tiles = []
	layer.paint_tiles = []
	layer.shadow_tiles = []
	archive(legacy_path, legacy)
	check(Store.read_project(legacy_path).has("document"), "Projeto v5 da main abre sem exigir grade")
	var irregular := Grid.new()
	irregular.mode = Grid.Mode.POLAR
	irregular.radius_step = 10
	irregular.angle_step = 70
	for degrees in [210.0, 350.0]:
		var expected := Vector2(cos(deg_to_rad(degrees)), -sin(deg_to_rad(degrees))) * 100
		check(irregular.snap(expected).distance_to(expected) < 0.01, "Ímã polar coincide com raio visível a %.0f graus em passo de 70" % degrees)
	var seam := Vector2(cos(deg_to_rad(359.0)), -sin(deg_to_rad(359.0))) * 100
	check(irregular.snap(seam).distance_to(Vector2(100, 0)) < 0.01, "Ímã polar considera o raio zero ao atravessar 360 graus")
	print("RESULT INTEGRATION: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
