extends "res://tests/m1_test.gd"

const Sequence = preload("res://scripts/io/sequence_export.gd")
const Stroke = preload("res://scripts/drawing/stroke.gd")
const Bake = preload("res://scripts/io/lighting_bake.gd")
const Store = preload("res://scripts/io/project_store.gd")

func run() -> void:
	var document := Document.new()
	document.dimensions = Vector2i(192, 128)
	var background := document.active_layer()
	var paint := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	paint.fill(Color(0.2, 0.5, 0.4, 1))
	background.paint_tiles[Vector2i.ZERO] = paint
	var reference := document.add_reference_layer()
	var stroke := Stroke.new(document, Vector2(20, 20), Color.WHITE, 8, 1.0, false, 1, false, "paint")
	stroke.add_point(Vector2(22, 20), 1.0, true)
	stroke.finish()
	check(reference.paint_tiles.is_empty(), "Camada 3D bloqueia pintura raster acidental")
	var previous: Dictionary = reference.reference_scene.duplicate(true)
	var invalid := previous.duplicate(true)
	invalid.parts[0].parent = invalid.parts[0].id
	check(not document.change_reference(invalid), "Rejeita hierarquia 3D cíclica")
	var revised := previous.duplicate(true)
	revised.parts[0].color = "c1514b"
	check(document.change_reference(revised), "Cena editável aceita material validado")
	var child: Dictionary = revised.parts[0].duplicate(true)
	child.id = 2
	child.parent = 1
	child.name = "Peça articulada"
	child.scale = [0.2, 0.2, 0.2]
	child.position = [0.0, 1.1, 0.0]
	child.rotation = [0.0, 0.0, 18.0]
	revised.parts.append(child)
	check(document.change_reference(revised) and reference.reference_scene.parts[1].parent == 1,
		"Valida pose da peça em coordenadas locais do pai")
	document.undo()

	document.undo()
	check(reference.reference_scene == previous, "Undo restaura cena sem alterar camadas 2D")
	document.redo()
	document.redo()
	var second := document.add_reference_layer()
	var second_scene: Dictionary = second.reference_scene.duplicate(true)
	second_scene.parts[0].position = [1.65, 0.0, 0.0]
	second_scene.parts[0].scale = [0.55, 0.55, 0.55]
	check(document.change_reference(second_scene), "Segunda camada usa mundo e transformação próprios")
	var ink := document.add_layer("Traço protegido")
	var stripe := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	stripe.fill_rect(Rect2i(15, 0, 4, 64), Color.BLUE)
	ink.tiles[Vector2i(1, 1)] = stripe
	var frame := document.active_frame()
	var lighting: Resource = frame.ensure_lighting()
	var ambient: int = lighting.add_light(0)
	lighting.update_light(ambient, {"intensity": 0.35})
	var path := "user://mixed-lighting.tdraw"
	check(Store.save_project(document, path).is_empty(), "Salva cena mista")
	var reloaded := Store.read_project(path)
	check(not reloaded.has("error") and reloaded.document.layers[1].reference_scene == reference.reference_scene
		and reloaded.document.layers[1].reference_tiles.is_empty(), "Reabertura preserva parâmetros sem gravar cache 3D")
	var reader := ZIPReader.new()
	reader.open(path)
	var broken := "user://mixed-invalid.tdraw"
	var writer := ZIPPacker.new()
	writer.open(broken)
	for name in reader.get_files():
		var bytes := reader.read_file(name)
		if name == "manifest.json":
			var manifest: Dictionary = JSON.parse_string(bytes.get_string_from_utf8())
			manifest.frames[0].layers[1].reference_scene.parts[0].shape = "Script"
			bytes = JSON.stringify(manifest).to_utf8_buffer()
		Store._put(writer, name, bytes)
	writer.close()
	reader.close()
	check(Store.read_project(broken).has("error"), "Arquivo misto rejeita tipos de peça fora do esquema")
	document.select_layer(second.id)
	var order: int = document.layers.find(second)
	document.move_layer(-1)
	check(document.layers.find(second) == order - 1, "Reordena referência na pilha compartilhada")
	document.undo()
	check(document.layers.find(second) == order, "Desfazer restaura ordem mista")

	if DisplayServer.get_name() != "headless":
		var base := await Bake.image_for_frame(document, frame, self, false)
		var lit := await Bake.image_for_frame(document, frame, self, true)
		var center := Vector2i(96, 62)
		var in_base := base.get_pixelv(center)
		var in_lit := lit.get_pixelv(center)
		check(in_base.a > 0.98 and in_base.r > 0.2, "Referência 3D renderiza em fundo transparente")
		check(in_base.is_equal_approx(in_lit), "Luz 2D preserva o RGB do objeto iluminado em 3D")
		check(lit.get_pixel(20, 20).g < base.get_pixel(20, 20).g, "Receptor 2D ainda responde à luz 2D")
		check(lit.get_pixel(80, 90).b > 0.99 and lit.get_pixel(191, 127).a < 0.01, "Camada superior e transparência seguem a pilha")
		var capture_path := OS.get_environment("TURBO_DRAW_MIXED_CAPTURE")
		if not capture_path.is_empty():
			check(lit.save_png(capture_path) == OK, "Grava exemplo misto iluminado")
			check(Store.save_project(document, capture_path.get_basename() + ".tdraw") == "", "Grava exemplo misto editável")
		var semi: Dictionary = reference.reference_scene.duplicate(true)
		semi.parts[0].opacity = 0.4
		document.select_layer(reference.id)
		document.change_reference(semi)
		var alpha_map := await Bake.image_for_frame(document, frame, self, true)
		var sample := alpha_map.get_pixelv(center)
		check(absf(sample.a - 0.4) < 0.03 and absf(sample.r - in_lit.r) < 0.025,
			"Material transparente não escurece duas vezes na composição 2D")
		document.undo()

		document.select_layer(reference.id)
		document.set_layer_opacity(0.4)
		var translucent := await Bake.image_for_frame(document, frame, self, true)
		check(absf(translucent.get_pixelv(center).a - 0.4) < 0.03, "Opacidade mistura referência com alfa")
		document.set_layer_visible(false)
		var hidden := await Bake.image_for_frame(document, frame, self, true)
		check(hidden.get_pixelv(center).a < 0.01, "Ocultar referência remove sua contribuição")
		document.set_layer_visible(true)
		document.set_layer_opacity(0.0)
		var transparent := await Bake.image_for_frame(document, frame, self, true)
		check(transparent.get_pixelv(center).a < 0.01, "Opacidade zero não contribui com cor ou alfa")
		document.set_layer_opacity(1.0)
		var reloaded_frame: Resource = reloaded.document.active_frame()
		var reloaded_image := await Bake.image_for_frame(reloaded.document, reloaded_frame, self)
		check(reloaded_image.get_data() == lit.get_data(), "Reabrir recompõe o mesmo PNG misto")
		var first_tile: Image = reference.reference_tiles.values()[0]
		await resize_window(Vector2i(1280, 800))
		app = load("res://scenes/main.tscn").instantiate()
		stage.add_child(app)
		await process_frame
		app.install_document(document, "")
		app.canvas.actual_size()
		app.canvas.pan(Vector2(20, 15))
		app.canvas.zoom_at(app.canvas.to_screen(Vector2(center)), 1.25)
		await resize_window(Vector2i(1160, 760))
		await RenderingServer.frame_post_draw
		var look := Vector2i(app.canvas.to_screen(Vector2(center) + Vector2(0.5, 0.5)).floor())
		var preview: Image = app.canvas.lighting_view.get_texture().get_image()
		check(preview.get_pixelv(look).is_equal_approx(in_lit), "Pan, zoom e janela preservam alinhamento misto")
		check(reference.reference_tiles.values()[0] == first_tile, "Transformações do editor não recompõem cena 3D")
		app.canvas._update_picker(Vector2(center), true)
		check(app.canvas.brush_color.is_equal_approx(in_lit), "Lupa escolhe cor da composição mista")
		var copy := document.duplicate_reference_layer()
		check(copy != null and copy.reference_scene == reference.reference_scene and copy.reference_tiles.is_empty(),
			"Duplica camada sem compartilhar resultado renderizado")
		var copy_pose: Dictionary = copy.reference_scene.duplicate(true)
		copy_pose.parts[1].rotation = [0.0, 30.0, 0.0]
		check(document.change_reference(copy_pose) and reference.reference_scene.parts[1].rotation != copy_pose.parts[1].rotation,
			"Editar pose da camada duplicada não altera a original")
		document.undo()
		document.undo()
		var copied_frame := document.add_frame(true)
		check(copied_frame.layers[1].reference_scene == reference.reference_scene
			and copied_frame.layers[1].reference_tiles.is_empty(), "Duplicar quadro copia parâmetros 3D sem cache")
		document.select_layer(copied_frame.layers[1].id)
		var moved: Dictionary = copied_frame.layers[1].reference_scene.duplicate(true)
		moved.camera.target = [1.2, 0.0, 0.0]
		check(document.change_reference(moved) and reference.reference_scene.camera.target != moved.camera.target,
			"Alterar câmera da cópia não muta quadro anterior")
		await app.toggle_preview()
		check(app.playback.playing and not copied_frame.layers[1].reference_tiles.is_empty(),
			"Reprodução espera preparações 3D dos quadros")
		app.stop_preview()
		var sequence_path := "user://mixed-validation-%d" % Time.get_ticks_usec()
		var saved: Dictionary = await app.files.build_illuminated_sequence(sequence_path)
		check(saved.get("frames", 0) == 2, "Sequência mista aguarda as referências dos dois quadros")
		var original_png := FileAccess.get_file_as_bytes(sequence_path.path_join("frame_0001.png"))
		var interrupted := await Sequence.export_rendered_sequence(document, sequence_path, true, Callable(),
			func(_doc: Resource, _frame: Resource): return null)
		check(interrupted.has("error") and FileAccess.get_file_as_bytes(sequence_path.path_join("frame_0001.png")) == original_png,
			"Interrupção da renderização preserva sequência mista anterior")
		document.select_frame(frame.id)
		document.select_layer(reference.id)
		await app._raster_reference()
		var rasterized := document.active_layer()
		check(rasterized.reference_scene.is_empty() and not rasterized.tiles.is_empty()
			and not reference.reference_scene.is_empty(), "Rasterização mantém cena editável e cria camada 2D")
		document.undo()
		check(document.find_layer(rasterized.id) == null and document.find_layer(reference.id) == reference,
			"Undo remove apenas a cópia rasterizada")
		document.select_layer(reference.id)
		check(document.delete_layer() and reference.reference_tiles.is_empty(), "Excluir referência libera cache")
		document.undo()

	print("RESULT MIXED LIGHTING: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
