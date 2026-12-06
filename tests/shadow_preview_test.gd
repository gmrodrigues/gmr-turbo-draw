extends "res://tests/integration_test.gd"

const CountingDocument = preload("res://tests/helpers/counting_document.gd")

func painted_document() -> Resource:
	var doc := CountingDocument.new()
	doc.dimensions = Vector2i(256, 256)
	for y in range(4):
		for x in range(4):
			var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
			image.fill(Color.BLUE)
			doc.active_layer().paint_tiles[Vector2i(x, y)] = image
	return doc

func run() -> void:
	await resize_window(Vector2i(1280, 800))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	await process_frame
	var doc := painted_document()
	app.install_document(doc, "")
	app.choose_color(Color.BLACK)
	var canvas = app.canvas
	canvas.actual_size()
	var visible := Rect2(Vector2.ZERO, canvas.size)
	canvas._update_composites(visible)
	var original: Image = canvas.composite_images[Vector2i(1, 1)].duplicate()
	var remote: Image = canvas.composite_images[Vector2i(3, 3)]
	var remote_bytes := remote.get_data()
	canvas.brush_size = 8
	canvas._set_plane_modifier(true, true)
	canvas._start_stroke(Vector2(80, 80))
	canvas.stroke.add_point(Vector2(80, 80), 0.2, true)
	canvas.stroke_has_samples = true
	check(canvas.dirty_tiles.size() == 1 and canvas.dirty_tiles[Vector2i(1, 1)] is Rect2i, "Gesto de sombra agenda região parcial em vez de bloco inteiro")
	var region: Rect2i = canvas.dirty_tiles[Vector2i(1, 1)]
	check(region.size.x == region.size.y and region.size.x < 64, "Dano da ponta é limitado a um quadrado pequeno")
	doc.composed_pixels = 0
	canvas._update_composites(visible)
	var partial_count: int = doc.composed_pixels
	check(partial_count == region.get_area() and partial_count < 100, "Prévia recompõe somente os pixels do quadrado")
	var updated: Image = canvas.composite_images[Vector2i(1, 1)]
	var outside_unchanged := true
	for y in range(64):
		for x in range(64):
			if not region.has_point(Vector2i(x, y)):
				outside_unchanged = outside_unchanged and updated.get_pixel(x, y) == original.get_pixel(x, y)
	check(outside_unchanged, "Pixels fora do quadrado permanecem idênticos no bloco")
	check(remote == canvas.composite_images[Vector2i(3, 3)] and remote_bytes == remote.get_data(), "Restante da imagem mantém a mesma instância e os mesmos pixels")
	var complete: Image = doc.composite_tile(Vector2i(1, 1))
	check(updated.get_data() == complete.get_data(), "Prévia parcial corresponde à composição completa da sombra")

	canvas.stroke.add_point(Vector2(110, 82), 0.2)
	canvas.stroke.add_point(Vector2(125, 100), 0.2)
	check(canvas.dirty_tiles[Vector2i(1, 1)] is Rect2i, "Amostras acumuladas antes do render preservam dano parcial")
	canvas._update_composites(visible)
	for key in canvas.stroke.before:
		check(canvas.composite_images[key].get_data() == doc.composite_tile(key).get_data(), "Amostras rápidas não perdem pixels: " + str(key))
	canvas.stroke.add_point(Vector2(128, 128), 0.4)
	canvas._update_composites(visible)
	check(canvas.stroke.before.size() >= 4, "Gesto atravessa os quatro blocos de uma junção")
	for key in canvas.stroke.before:
		check(canvas.composite_images[key].get_data() == doc.composite_tile(key).get_data(), "Quadrado recortado em borda de bloco mantém pixels: " + str(key))
	canvas.finish_stroke()
	var all_full := true
	for value in canvas.dirty_tiles.values(): all_full = all_full and value is bool
	check(all_full and not canvas.dirty_tiles.is_empty(), "Soltar a caneta agenda sincronização final dos blocos tocados")
	canvas._update_composites(visible)
	for key in doc.active_layer().shadow_tiles:
		check(canvas.composite_images[key].get_data() == doc.composite_tile(key).get_data(), "Fim do gesto preserva composição final: " + str(key))
	doc.undo()
	canvas._update_composites(visible)
	check(canvas.composite_images[Vector2i(1, 1)].get_pixel(16, 16) == Color.BLUE, "Undo restaura pintura sem deixar quadrado antigo")
	doc.redo()
	canvas._update_composites(visible)
	check(canvas.composite_images[Vector2i(1, 1)].get_data() == doc.composite_tile(Vector2i(1, 1)).get_data(), "Redo atualiza imagem inteira do bloco corretamente")

	canvas._set_escape(true)
	canvas._start_stroke(Vector2(80, 80))
	canvas.stroke.add_point(Vector2(80, 80), 0.2, true)
	canvas.stroke_has_samples = true
	canvas._update_composites(visible)
	check(canvas.composite_images[Vector2i(1, 1)].get_data() == doc.composite_tile(Vector2i(1, 1)).get_data(), "Borracha na sombra também usa prévia parcial correta")
	canvas.finish_stroke()
	canvas._set_escape(false)
	canvas._update_composites(visible)

	canvas._pixels_changed([Vector2i(3, 3)])
	doc.composed_pixels = 0
	var tiny_visible := Rect2(canvas.offset, Vector2.ONE * 64)
	canvas._update_composites(tiny_visible)
	check(canvas.dirty_tiles.has(Vector2i(3, 3)) and doc.composed_pixels == 0, "Bloco fora da visualização fica estático até aparecer")
	canvas._update_composites(visible)
	check(not canvas.dirty_tiles.has(Vector2i(3, 3)), "Voltar à região pendente atualiza o bloco")

	# Actual composition work and wall time on the same shadow-containing tile.
	var patch := Rect2i(16, 16, 4, 4)
	var cached: Image = doc.composite_tile(Vector2i(1, 1))
	doc.composed_pixels = 0
	var started := Time.get_ticks_usec()
	for i in range(20): doc.composite_tile(Vector2i(1, 1))
	var full_us := Time.get_ticks_usec() - started
	var full_count: int = doc.composed_pixels
	doc.composed_pixels = 0
	started = Time.get_ticks_usec()
	for i in range(20): doc.update_composite_tile(cached, Vector2i(1, 1), patch)
	var patch_us := Time.get_ticks_usec() - started
	check(full_count == 81920 and doc.composed_pixels == 320, "Quadrado 4×4 reduz trabalho de 4.096 para 16 pixels por atualização")
	print("SHADOW_BENCH full_us=%d patch_us=%d full_pixels=%d patch_pixels=%d" % [full_us, patch_us, full_count, doc.composed_pixels])
	var clipped := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	clipped.fill(Color.GREEN)
	doc.update_composite_tile(clipped, Vector2i.ZERO, Rect2i(-8, -8, 16, 16))
	check(clipped.get_pixel(0, 0) == Color.BLUE and clipped.get_pixel(8, 8) == Color.GREEN, "Composição parcial recorta limites e preserva pixels externos")
	canvas._set_plane_modifier(false, true)
	canvas._layers_changed()
	check(canvas.composite_images.is_empty(), "Troca de contexto limpa também as imagens compostas em cache")
	await capture("shadow-preview.png")
	print("RESULT SHADOW_PREVIEW: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
