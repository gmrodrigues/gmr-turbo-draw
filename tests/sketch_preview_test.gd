extends "res://tests/integration_test.gd"

const CountingDocument = preload("res://tests/helpers/counting_document.gd")

func filled(color: Color) -> Image:
	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return image

func matches(a: Image, b: Image) -> bool:
	if b == null: return a == null or a.is_invisible()
	if a == null: return b.is_invisible()
	for y in range(64):
		for x in range(64):
			if a.get_pixel(x, y).a == 0 and b.get_pixel(x, y).a == 0: continue
			var delta := a.get_pixel(x, y) - b.get_pixel(x, y)
			if maxf(maxf(absf(delta.r), absf(delta.g)), maxf(absf(delta.b), absf(delta.a))) > 1.01 / 255:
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
	bottom.tiles[Vector2i.ZERO] = filled(Color(0.1, 0.1, 0.1, 0.3))
	var upper: Resource = doc.add_layer()
	upper.paint_tiles[Vector2i.ZERO] = filled(Color(0.1, 0.3, 0.8, 0.2))
	upper.shadow_tiles[Vector2i.ZERO] = filled(Color(0.8, 0.8, 0.8, 0.3))
	upper.tiles[Vector2i.ZERO] = filled(Color(0, 1, 0, 0.5))
	upper.sketch_tiles[Vector2i.ZERO] = filled(Color(0, 0, 1, 0.1))
	doc.select_layer(bottom.id)
	check(is_equal_approx(doc.sketch_opacity_for_layer(bottom), 0.4), "Rascunho atual usa 60% de transparência por padrão")
	check(is_equal_approx(doc.sketch_opacity_for_layer(upper), 0.5), "Outros rascunhos usam 50% de transparência")
	app.install_document(doc, "")
	var canvas = app.canvas
	canvas.actual_size()
	canvas._set_ctrl(true)
	var visible := Rect2(Vector2.ZERO, canvas.size)
	canvas._update_composites(visible)
	var remote: Image = canvas.composite_images[Vector2i.ONE]
	var remote_bytes := remote.get_data()
	var remote_texture: ImageTexture = canvas.textures[Vector2i.ONE]
	canvas.brush_size = 8
	canvas._start_stroke(Vector2(30, 30))
	canvas.stroke.add_point(Vector2(30, 30), 0.2, true)
	canvas.stroke_has_samples = true
	var active_key := Vector3i(bottom.id, 0, 0)
	check(canvas.dirty_tiles.is_empty() and canvas.dirty_sketches.size() == 1, "Amostra invalida apenas região do rascunho editado")
	var region: Rect2i = canvas.dirty_sketches[active_key]
	check(region.get_area() < 100, "Região parcial acompanha a ponta")
	canvas._update_composites(visible)
	check(doc.prefix_builds == 1, "Primeiro contato prepara uma única vez o cache inferior do bloco")
	check(doc.suffix_pixels == region.get_area(), "Somente os pixels alterados retomam a composição do rascunho ao topo")
	var prefix: Dictionary = canvas.sketch_prefix_cache[Vector2i.ZERO]
	var prefix_bytes: PackedByteArray = prefix.paint.get_data()
	var prefix_ink: PackedByteArray = prefix.ink.get_data()
	check(matches(canvas.composite_images[Vector2i.ZERO], doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Cache corresponde à referência com sombras acima e abaixo do rascunho")
	doc.suffix_pixels = 0
	doc.composed_pixels = 0
	canvas.stroke.add_point(Vector2(35, 34), 0.2)
	region = canvas.dirty_sketches[active_key]
	canvas._update_composites(visible)
	check(doc.prefix_builds == 1 and doc.composed_pixels == 0, "Amostras seguintes não recompõem camadas inferiores ou suas sombras")
	check(doc.suffix_pixels == region.get_area(), "Amostra seguinte continua limitada à região alterada")
	check(prefix.paint.get_data() == prefix_bytes and prefix.ink.get_data() == prefix_ink, "Estados de pintura e traço inferiores permanecem intactos")
	check(remote == canvas.composite_images[Vector2i.ONE] and remote.get_data() == remote_bytes and remote_texture == canvas.textures[Vector2i.ONE], "Bloco distante conserva imagem textura e pixels")
	canvas.stroke.add_point(Vector2(64, 64), 0.4)
	canvas.stroke.add_point(Vector2(100, 90), 0.4)
	canvas._update_composites(visible)
	for key in canvas.stroke.before:
		check(matches(canvas.composite_images[key], doc.composite_tile(key, -1, true, true)), "Borda e amostras acumuladas preservam referência: " + str(key))
	var builds: int = doc.prefix_builds
	canvas.finish_stroke()
	canvas._update_composites(visible)
	check(doc.prefix_builds == builds, "Finalizar mantém o cache inferior reutilizável")
	doc.undo()
	canvas._update_composites(visible)
	check(matches(canvas.composite_images[Vector2i.ZERO], doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Undo mantém ordem correta das subcamadas")
	doc.redo()
	canvas._update_composites(visible)
	check(matches(canvas.composite_images[Vector2i.ZERO], doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Redo restaura rascunho abaixo do traço")
	canvas._set_escape(true)
	canvas._start_stroke(Vector2(30, 30))
	canvas.stroke.add_point(Vector2(30, 30), 0.4, true)
	canvas.stroke_has_samples = true
	canvas._update_composites(visible)
	check(matches(canvas.composite_images[Vector2i.ZERO], doc.composite_tile(Vector2i.ZERO, -1, true, true)), "Borracha revela pintura sem remover o traço superior")
	canvas.finish_stroke()
	canvas._set_escape(false)
	canvas._update_composites(visible)
	builds = doc.prefix_builds
	doc.composed_pixels = 0
	canvas._set_ctrl(false)
	canvas._update_composites(visible)
	check(doc.composed_pixels == 0 and builds == doc.prefix_builds, "Ctrl não muda opacidade nem descarta cache de rascunhos já visíveis")
	doc.set_sketch_opacity(0.65)
	canvas._update_composites(visible)
	check(canvas.sketch_prefix_cache.is_empty(), "Alterar opacidade invalida estados inferiores antigos")
	canvas._set_ctrl(true)
	canvas._start_stroke(Vector2(220, 220))
	canvas.stroke.add_point(Vector2(220, 220), 0.4, true)
	canvas.stroke_has_samples = true
	builds = doc.prefix_builds
	canvas._update_composites(Rect2(canvas.offset, Vector2.ONE * 64))
	check(not canvas.dirty_sketches.is_empty() and builds == doc.prefix_builds, "Bloco fora da vista fica pendente sem compor")
	canvas._update_composites(visible)
	check(matches(canvas.composite_images[Vector2i(3, 3)], doc.composite_tile(Vector2i(3, 3), -1, true, true)), "Novo bloco de rascunho aparece corretamente")
	canvas.finish_stroke()
	canvas._set_ctrl(false)
	await capture("sketch-preview.png")
	doc.set_all_sketches_visible(false)
	doc.set_sketch_visible(false)
	canvas._update_composites(visible)
	check(matches(canvas.composite_images[Vector2i.ZERO], doc.composite_tile(Vector2i.ZERO, -1, true)), "Ocultar rascunho restaura composição sem ele")
	doc.add_frame()
	canvas._update_composites(visible)
	check(canvas.sketch_prefix_cache.is_empty() and canvas.composite_images.is_empty(), "Novo quadro não reutiliza cache anterior")
	var order := fresh()
	var layer: Resource = order.active_layer()
	layer.paint_tiles[Vector2i.ZERO] = filled(Color.BLUE)
	layer.sketch_tiles[Vector2i.ZERO] = filled(Color.RED)
	check(same_color(order.composite_tile(Vector2i.ZERO, -1, true).get_pixel(20, 20), Color.BLUE.blend(Color(order.current_sketch_color, 0.4))), "Rascunho aparece acima da pintura da própria camada")
	layer.tiles[Vector2i.ZERO] = filled(Color.GREEN)
	check(same_color(order.composite_tile(Vector2i.ZERO, -1, true).get_pixel(20, 20), Color.GREEN), "Traço opaco da própria camada cobre completamente o rascunho")
	print("RESULT SKETCH_PREVIEW: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
