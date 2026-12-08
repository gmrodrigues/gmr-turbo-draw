extends "res://tests/m1_test.gd"

const ChannelExport = preload("res://scripts/io/surface_export.gd")
const Bake = preload("res://scripts/io/lighting_bake.gd")


func run() -> void:
	await resize_window(Vector2i(1280, 800))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	var document := Document.new()
	document.dimensions = Vector2i(128, 128)
	var paint := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	paint.fill(Color(0.8, 0.4, 0.2, 0.75))
	var ink := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	ink.fill_rect(Rect2i(16, 16, 12, 12), Color(0.1, 0.3, 0.7))
	document.active_layer().paint_tiles[Vector2i.ZERO] = paint
	document.active_layer().tiles[Vector2i.ZERO] = ink
	app.install_document(document, "")
	app.canvas.actual_size()
	await process_frame
	check(app.canvas.lighting_view == null, "Editor sem luz não aloca viewport iluminado")
	var panel: VBoxContainer = app.lighting_panel
	panel.expanded.button_pressed = true
	panel.kind_picker.select(0)
	panel._add()
	panel.fields.intensity.value = 0.3
	await process_frame
	check(app.canvas.lighting_view != null, "Criar luz ambiente ativa a prévia isolada")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var target: Image = app.canvas.lighting_view.get_texture().get_image()
		var origin := Vector2i(app.canvas.offset)
		var shaded := target.get_pixelv(origin + Vector2i(5, 5))
		var protected := target.get_pixelv(origin + Vector2i(20, 20))
		check(absf(shaded.a - 0.75) < 0.02 and shaded.r > 0.1 and shaded.r < 0.35, "Luz reduz RGB da pintura sem mudar alfa")
		check(absf(protected.b - 0.7) < 0.02 and protected.a > 0.99, "Traço mantém cor e alfa na prévia")
		app.canvas.pan(Vector2(42, 24))
		await process_frame
		await RenderingServer.frame_post_draw
		target = app.canvas.lighting_view.get_texture().get_image()
		origin = Vector2i(app.canvas.offset)
		check(absf(target.get_pixelv(origin + Vector2i(20, 20)).b - protected.b) < 0.02, "Prévia acompanha deslocamento da página")
	panel.kind_picker.select(1)
	panel._add()
	await process_frame
	var lighting: Resource = document.active_frame().lighting
	var point: Dictionary = lighting.lights()[-1]
	var history_size: int = document.undo_stack.size()
	var start: Vector2 = app.canvas.global_position + app.canvas.to_screen(point.position)
	mouse_event(start, MOUSE_BUTTON_LEFT, true)
	var motion := InputEventMouseMotion.new()
	motion.position = start + Vector2(34, 20)
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(motion)
	mouse_event(motion.position, MOUSE_BUTTON_LEFT, false)
	await process_frame
	var moved: Dictionary = lighting.lights()[-1]
	check(moved.position == point.position + Vector2(34, 20), "Manipulador usa coordenadas do documento após pan")
	check(document.undo_stack.size() == history_size + 1, "Arrasto gera uma operação de histórico")
	app.undo()
	check(document.active_frame().lighting.lights()[-1].position == point.position, "Desfazer restaura posição da luz")
	app.redo()
	check(document.active_frame().lighting.lights()[-1].position == moved.position, "Refazer restaura arrasto da luz")
	panel.kind_picker.select(2)
	panel._add()
	panel.fields.intensity.value = 0.2
	var sun: Dictionary = document.active_frame().lighting.lights()[-1]
	check(sun.kind == 2, "Editor cria fonte direcional junto às fontes ambiente e pontual")
	var point_in_document := Vector2(5, 5)
	app.canvas.zoom_at(app.canvas.to_screen(Vector2(64, 64)), 1.25)
	await resize_window(Vector2i(1200, 760))
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var target: Image = app.canvas.lighting_view.get_texture().get_image()
		var spot := target.get_pixelv(Vector2i(app.canvas.to_screen(point_in_document)))
		check(absf(spot.a - 0.75) < 0.02 and spot.r > 0.3,
			"Luzes acumulam RGB sem alterar alfa ao redimensionar e aplicar zoom")
	var upper := document.add_layer()
	var protected_paint := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	protected_paint.fill_rect(Rect2i(36, 36, 12, 12), Color(0.0, 1.0, 0.0))
	upper.paint_tiles[Vector2i.ZERO] = protected_paint
	document.set_light_reception(true, false)
	document.set_layer_opacity(0.5)
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		var screen := Vector2i(app.canvas.to_screen(Vector2(40, 40)))
		var target: Image = app.canvas.lighting_view.get_texture().get_image()
		var visible := target.get_pixelv(screen)
		check(visible.a > 0.8 and visible.a < 0.95 and visible.g > visible.r,
			"Camada protegida semitransparente se sobrepõe sob luz pontual e direcional")
		document.set_layer_visible(false)
		await process_frame
		await RenderingServer.frame_post_draw
		target = app.canvas.lighting_view.get_texture().get_image()
		var hidden := target.get_pixelv(screen)
		check(absf(hidden.a - 0.75) < 0.02 and hidden.r > hidden.g, "Ocultar camada protegida restaura pintura inferior")
	if DisplayServer.get_name() != "headless":
		var frame := document.active_frame()
		for light in frame.lighting.lights():
			if light.kind == 1:
				frame.lighting.update_light(light.id, {"visible": false})
			elif light.kind == 2:
				frame.lighting.update_light(light.id, {"intensity": 0.9, "direction": Vector2.RIGHT})
		panel._start_blocker()
		for vertex in [Vector2(29, 1), Vector2(33, 1), Vector2(33, 18), Vector2(29, 18)]:
			var screen: Vector2 = app.canvas.global_position + app.canvas.to_screen(vertex)
			mouse_event(screen, MOUSE_BUTTON_LEFT, true)
			mouse_event(screen, MOUSE_BUTTON_LEFT, false)
		panel._accept_blocker()
		check(frame.shadow_blockers.size() == 1, "Desenha e aplica bloqueador no espaço da página")
		app.canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var target: Image = app.canvas.lighting_view.get_texture().get_image()
		var before := target.get_pixelv(Vector2i(app.canvas.to_screen(Vector2(5, 9))))
		var after := target.get_pixelv(Vector2i(app.canvas.to_screen(Vector2(55, 9))))
		check(before.r > after.r + 0.15 and absf(before.a - after.a) < 0.02,
			"Bloqueador corta luz direcional e preserva alfa")
		var blocker: Resource = frame.shadow_blockers[0]
		blocker.opacity = 0.55
		blocker.tint = Color(0.8, 0.0, 0.0)
		blocker.softness = 0.5
		app.canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		target = app.canvas.lighting_view.get_texture().get_image()
		var tinted := target.get_pixelv(Vector2i(app.canvas.to_screen(Vector2(55, 9))))
		check(tinted.r > after.r and absf(tinted.a - after.a) < 0.02,
			"Opacidade, cor e suavização atualizam a sombra isolada")
		blocker.source_layer_id = upper.id
		app.canvas.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		target = app.canvas.lighting_view.get_texture().get_image()
		var without_hidden := target.get_pixelv(Vector2i(app.canvas.to_screen(Vector2(55, 9))))
		check(without_hidden.g > tinted.g, "Bloqueador da camada oculta deixa de projetar sombra")
	if DisplayServer.get_name() != "headless":
		document.select_layer(document.layers[0].id)
		var frame := document.active_frame()
		var matte := await Bake.image_for_frame(document, frame, self)
		document.set_surface_properties({"specular_strength": 0.8, "specular_gloss": 0.1})
		await process_frame
		await RenderingServer.frame_post_draw
		var baked := await Bake.image_for_frame(document, frame, self)
		var spot := baked.get_pixel(5, 9)
		check(baked.get_size() == document.dimensions and absf(spot.a - 0.75) < 0.02 and spot.r > 0.2,
			"PNG bake aguarda as texturas de superfície e preserva alfa")
		check(spot.r > matte.get_pixel(5, 9).r + 0.04, "Material brilhante reage à mesma fonte acima do fosco")
		check(absf(baked.get_pixel(20, 20).b - 0.7) < 0.02, "Bake protege traço fora da iluminação")
		app.canvas._update_picker(Vector2(5, 9), true)
		check(absf(app.canvas.brush_color.r - spot.r) < 0.04, "Conta-gotas amostra aparência iluminada")
		var layer := document.active_layer()
		var normal := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		normal.fill(Color(0.25, 0.5, 0.93))
		document.replace_surface(layer, "normal", {Vector2i.ZERO: normal})
		document.set_surface_properties({"specular_strength": 0.0})
		var textured_matte := await Bake.image_for_frame(document, frame, self)
		document.set_surface_properties({"specular_strength": 0.3, "specular_gloss": 0.3})
		var textured_gloss := await Bake.image_for_frame(document, frame, self)
		check(textured_gloss.get_pixel(5, 9).r > textured_matte.get_pixel(5, 9).r + 0.01,
			"Normal importada conserva diferença entre fosco e brilhante sob a mesma fonte")
		var archive_path := "user://lighting-channels.zip"
		var archive_error := await ChannelExport.write_archive(document, archive_path, {"cancelled": false, "tree": self})
		check(archive_error.is_empty(), "Exporta cor base, mapas e manifesto")
		var reader := ZIPReader.new()
		check(reader.open(archive_path) == OK, "Reabre ZIP dos canais")
		var prefix := "frames/%d/layer-%d/" % [frame.id, layer.id]
		var expected := PackedStringArray([prefix + "normal.png", prefix + "reflectance.png", prefix + "gloss.png",
			"frames/%d/base.png" % frame.id, "channels.json"])
		var archive_files := reader.get_files()
		var complete := true
		for file in expected:
			complete = complete and file in archive_files
		check(complete, "Canais exportados preservam quadro e identificação por camada")
		reader.close()

	panel.enabled_input.button_pressed = false
	await process_frame
	await process_frame
	check(app.canvas.lighting_view == null, "Desligar libera a prévia e restaura composição padrão")
	check(is_equal_approx(document.get_pixel(Vector2i(5, 5)).r, paint.get_pixel(5, 5).r), "Prévia não modifica pintura")
	panel.preset_picker.select(3)
	panel._apply_preset()
	var original := document.active_frame()
	check(original.lighting.has_visible_lights() and original.lighting.lights().size() == 2,
		"Preset de volume cria ambiente e luz direcional editáveis")
	var duplicate := document.add_frame(true)
	duplicate.lighting.enabled = false
	app.canvas.show_frame(original.id)
	await process_frame
	await process_frame
	check(app.canvas.lighting_view != null, "Prévia usa a iluminação do quadro exibido")
	app.canvas.show_frame(duplicate.id)
	await process_frame
	await process_frame
	check(app.canvas.lighting_view == null, "Alternar quadros não vaza iluminação para cópia desligada")
	app.canvas.show_frame(-1)
	panel._reset_lights()
	check(duplicate.lighting == null and original.lighting.has_visible_lights(), "Redefinir só remove luzes do quadro atual")
	app.undo()
	check(duplicate.lighting != null and not duplicate.lighting.enabled, "Undo recupera estado de luz desligada")
	if DisplayServer.get_name() != "headless":
		var wide := Document.new()
		wide.dimensions = Vector2i(1025, 65)
		var right_edge := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		right_edge.fill_rect(Rect2i(0, 0, 1, 64), Color(0.9, 0.25, 0.15, 0.5))
		wide.active_layer().paint_tiles[Vector2i(16, 0)] = right_edge
		var wide_frame := wide.active_frame()
		wide_frame.ensure_lighting().add_light(0)
		var striped := await Bake.image_for_frame(wide, wide_frame, self)
		check(striped != null and striped.get_size() == wide.dimensions and striped.get_pixel(1024, 40).r > 0.8
			and absf(striped.get_pixel(1024, 40).a - 0.5) < 0.02 and striped.get_pixel(1023, 40).a == 0.0,
			"Exportação em faixas preserva alfa na última coluna de um pixel")
	print("RESULT LIGHTING PREVIEW: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
