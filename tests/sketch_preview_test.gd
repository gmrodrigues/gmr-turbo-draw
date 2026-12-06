extends "res://tests/integration_test.gd"

const CountingDocument = preload("res://tests/helpers/counting_document.gd")

func filled(color: Color) -> Image:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return image

func view_tile(canvas: Control, doc: Resource, key: Vector2i) -> Image:
	var image: Image = canvas.composite_images[key].duplicate() if canvas.composite_images.has(key) else filled(Color.TRANSPARENT)
	for layer in doc.layers:
		var cache_key := Vector3i(layer.id, key.x, key.y)
		if canvas.sketch_images.has(cache_key):
			image.blend_rect(canvas.sketch_images[cache_key], Rect2i(0, 0, 64, 64), Vector2i.ZERO)
	return image

func matches(a: Image, b: Image) -> bool:
	if b == null: return a.is_invisible()
	for y in range(64):
		for x in range(64):
			if a.get_pixel(x, y).a == 0 and b.get_pixel(x, y).a == 0:
				continue
			var delta := a.get_pixel(x, y) - b.get_pixel(x, y)
			if maxf(maxf(absf(delta.r), absf(delta.g)), maxf(absf(delta.b), absf(delta.a))) > 3.0 / 255:
				return false
	return true

func run() -> void:
	await resize_window(Vector2i(1280, 800))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	var doc := CountingDocument.new()
	doc.dimensions = Vector2i(256, 256)
	var bottom: Resource = doc.active_layer()
	for key in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i.ONE]:
		bottom.paint_tiles[key] = filled(Color(0.8, 0.2, 0.1))
		bottom.shadow_tiles[key] = filled(Color(0.3, 0.3, 0.3, 0.5))
	bottom.sketch_tiles[Vector2i.ZERO] = filled(Color(1, 0, 0, 0.2))
	var upper: Resource = doc.add_layer()
	upper.tiles[Vector2i.ZERO] = filled(Color.GREEN)
	upper.sketch_tiles[Vector2i.ZERO] = filled(Color(0, 0, 1, 0.1))
	doc.select_layer(bottom.id)
	app.install_document(doc, "")
	var canvas = app.canvas
	canvas.actual_size()
	canvas._set_ctrl(true)
	var visible := Rect2(Vector2.ZERO, canvas.size)
	canvas._update_composites(visible)
	var base: Image = canvas.composite_images[Vector2i.ZERO]
	var base_bytes := base.get_data()
	var base_texture: ImageTexture = canvas.textures[Vector2i.ZERO]
	var upper_key := Vector3i(upper.id, 0, 0)
	var upper_texture: ImageTexture = canvas.sketch_textures[upper_key]
	var upper_bytes: PackedByteArray = canvas.sketch_images[upper_key].get_data()
	check(matches(view_tile(canvas, doc, Vector2i.ZERO), doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Sobreposição inicial coincide com referência de todos os rascunhos no topo")
	canvas.brush_size = 8
	canvas._start_stroke(Vector2(30, 30))
	doc.composed_pixels = 0
	canvas.stroke.add_point(Vector2(30, 30), 0.2, true)
	canvas.stroke_has_samples = true
	var active_key := Vector3i(bottom.id, 0, 0)
	check(canvas.dirty_tiles.is_empty() and canvas.dirty_sketches.size() == 1, "Amostra invalida somente o rascunho editado")
	check(canvas.dirty_sketches[active_key] is Rect2i and canvas.dirty_sketches[active_key].get_area() < 100, "Rascunho agenda apenas a região da ponta")
	canvas._update_composites(visible)
	check(doc.composed_pixels == 0, "Nenhum pixel de pintura traço ou sombra recomposto durante a amostra")
	check(canvas.composite_images[Vector2i.ZERO] == base and base.get_data() == base_bytes and canvas.textures[Vector2i.ZERO] == base_texture, "Base conserva imagem textura e bytes")
	check(canvas.sketch_textures[upper_key] == upper_texture and canvas.sketch_images[upper_key].get_data() == upper_bytes, "Outro rascunho conserva textura e pixels")
	check(matches(view_tile(canvas, doc, Vector2i.ZERO), doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Prévia parcial coincide com referência")
	canvas.stroke.add_point(Vector2(64, 64), 0.4)
	canvas.stroke.add_point(Vector2(100, 90), 0.4)
	doc.composed_pixels = 0
	canvas._update_composites(visible)
	check(doc.composed_pixels == 0, "Amostras acumuladas e cruzamento de blocos preservam base em cache")
	for key in canvas.stroke.before:
		check(matches(view_tile(canvas, doc, key), doc.composite_tile(key, -1, true, true)), "Prévia atravessa blocos sem perder pixels: " + str(key))
	doc.composed_pixels = 0
	canvas.finish_stroke()
	canvas._update_composites(visible)
	check(doc.composed_pixels == 0 and base.get_data() == base_bytes, "Finalizar rascunho mantém cache de sombras intacto")
	doc.undo()
	canvas._update_composites(visible)
	check(matches(view_tile(canvas, doc, Vector2i.ZERO), doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Undo atualiza sobreposição corretamente")
	doc.redo()
	canvas._update_composites(visible)
	check(matches(view_tile(canvas, doc, Vector2i.ZERO), doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Redo restaura sobreposição")
	canvas._set_escape(true)
	canvas._start_stroke(Vector2(30, 30))
	canvas.stroke.add_point(Vector2(30, 30), 1.0, true)
	canvas.stroke_has_samples = true
	doc.composed_pixels = 0
	canvas._update_composites(visible)
	check(doc.composed_pixels == 0, "Borracha do rascunho não recompõe base")
	check(matches(view_tile(canvas, doc, Vector2i.ZERO), doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Borracha revela corretamente o cache abaixo")
	canvas.finish_stroke()
	canvas._set_escape(false)
	doc.composed_pixels = 0
	canvas._set_ctrl(false)
	canvas._update_composites(visible)
	check(doc.composed_pixels == 0, "Soltar Ctrl não descarta o cache da base")
	check(matches(view_tile(canvas, doc, Vector2i.ZERO), doc.composite_tile(Vector2i.ZERO, -1, true, false)), "Soltar Ctrl restaura opacidade de referência")
	doc.set_sketch_opacity(0.95)
	canvas._update_composites(visible)
	doc.composed_pixels = 0
	canvas._set_ctrl(true)
	canvas._update_composites(visible)
	check(doc.composed_pixels == 0, "Pressionar Ctrl reutiliza cache da base existente")
	check(matches(view_tile(canvas, doc, Vector2i.ZERO), doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Ctrl preserva opacidade acima de 90 por cento")
	canvas._start_stroke(Vector2(220, 220))
	canvas.stroke.add_point(Vector2(220, 220), 0.4, true)
	canvas.stroke_has_samples = true
	var tiny_visible := Rect2(canvas.offset, Vector2.ONE * 64)
	doc.composed_pixels = 0
	canvas._update_composites(tiny_visible)
	check(not canvas.dirty_sketches.is_empty() and doc.composed_pixels == 0, "Rascunho fora da vista fica pendente sem recompor base")
	canvas._update_composites(visible)
	check(matches(view_tile(canvas, doc, Vector2i(3, 3)), doc.composite_tile(Vector2i(3, 3), -1, true, true)), "Novo bloco só de rascunho aparece ao voltar à área")
	canvas.finish_stroke()
	canvas._set_ctrl(false)
	canvas._update_composites(visible)
	await capture("sketch-preview.png")
	doc.set_all_sketches_visible(false)
	doc.set_sketch_visible(false)
	canvas._update_composites(visible)
	check(not canvas.sketch_textures.has(active_key), "Ocultar rascunho remove sua textura")
	doc.add_frame()
	canvas._update_composites(visible)
	check(canvas.sketch_textures.is_empty() and canvas.composite_images.is_empty(), "Novo quadro não reutiliza cache do quadro anterior")
	print("RESULT SKETCH_PREVIEW: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
