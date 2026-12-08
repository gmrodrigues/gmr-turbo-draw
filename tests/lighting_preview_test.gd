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
	await _test_lit_stroke_damage()
	await _test_relief_shortcuts()
	await _test_smudge()
	await _test_smoothing()
	print("RESULT LIGHTING PREVIEW: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _test_lit_stroke_damage() -> void:
	var sample := Document.new()
	sample.dimensions = Vector2i(64, 64)
	var layer := sample.active_layer()
	var paint := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	paint.fill(Color(0.0, 0.0, 0.5))
	layer.paint_tiles[Vector2i.ZERO] = paint
	var ink := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	ink.set_pixel(1, 1, Color.BLACK)
	layer.tiles[Vector2i.ZERO] = ink
	var lighting: Resource = sample.active_frame().ensure_lighting()
	lighting.add_light(0)
	app.install_document(sample, "")
	app.select_tool(false)
	var view: Control = app.canvas
	view.actual_size()
	view.brush_color = Color.RED
	view.brush_size = 4
	view.brush_opacity = 1.0
	view.pressure_mode = 0
	await process_frame
	await process_frame
	var preview: SubViewport = view.lighting_view
	check(preview._tiles.has(Vector2i.ZERO), "Dano de traço testado sobre bloco já renderizado")
	var first := Rect2i(6, 6, 4, 4)
	var second := Rect2i(24, 6, 4, 4)
	preview.invalidate([Vector2i.ZERO], first)
	preview.invalidate([Vector2i.ZERO], second)
	var damage: Variant = preview._dirty.get(Vector2i.ZERO)
	check(damage is Rect2i and damage == first.merge(second), "Danos parciais do mesmo quadro são combinados")
	preview.invalidate([Vector2i.ZERO])
	preview.invalidate([Vector2i.ZERO], second)
	check(preview._dirty.get(Vector2i.ZERO) is bool, "Dano parcial preserva invalidação total já pendente")
	view.queue_redraw()
	await process_frame
	await process_frame

	var start: Vector2 = view.global_position + view.to_screen(Vector2(8.5, 14.5))
	mouse_event(start, MOUSE_BUTTON_LEFT, true)
	for x in [18.5, 28.5, 38.5]:
		var move := InputEventMouseMotion.new()
		move.position = view.global_position + view.to_screen(Vector2(x, 14.5))
		move.global_position = move.position
		move.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(move)
	mouse_event(view.global_position + view.to_screen(Vector2(38.5, 14.5)), MOUSE_BUTTON_LEFT, false)
	await process_frame
	await process_frame
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var rendered: Image = preview.get_texture().get_image()
		var start_pixel := rendered.get_pixelv(Vector2i(view.to_screen(Vector2(9.5, 14.5))))
		var end_pixel := rendered.get_pixelv(Vector2i(view.to_screen(Vector2(38.5, 14.5))))
		check(start_pixel.r > 0.9 and end_pixel.r > 0.9, "A prévia iluminada exibe o início e o fim do traço contínuo")

func _hold(code: Key, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	event.echo = echo
	Input.parse_input_event(event)

func _test_relief_shortcuts() -> void:
	var sample := Document.new()
	sample.dimensions = Vector2i(128, 128)
	var layer := sample.active_layer()
	var lighting: Resource = sample.active_frame().ensure_lighting()
	var light_start := Vector2(24, 24)
	lighting.add_light(1, light_start)
	lighting.add_light(2, Vector2(100, 80))
	lighting.add_light(0)
	app.install_document(sample, "")
	var view: Control = app.canvas
	app.lighting_panel.expanded.button_pressed = false
	view.actual_size()
	view.grab_focus()
	view.brush_size = 30
	view.pressure_mode = 0
	var paper_point: Vector2 = Vector2(32.5, 32.5)
	var pointer: Vector2 = view.global_position + view.to_screen(paper_point)
	var base_before := sample.get_pixel(Vector2i(paper_point))
	var underlay := Color()
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		underlay = stage.get_texture().get_image().get_pixelv(Vector2i(pointer))

	_hold(KEY_CAPSLOCK, true)
	_hold(KEY_CAPSLOCK, true, true)
	_hold(KEY_CAPSLOCK, false)
	await process_frame
	check(view.normals_shortcut and view._display_surface_channel() == "normal"
		and view._visible_light_handles().size() == 2, "Caps Lock mostra normais e controles mesmo com o painel fechado")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var viewport_pixel := stage.get_texture().get_image().get_pixelv(Vector2i(pointer))
		var expected := underlay.lerp(Color(0.5, 0.5, 1.0), 0.5)
		check(absf(viewport_pixel.r - expected.r) < 0.03 and absf(viewport_pixel.b - expected.b) < 0.03,
			"Caps Lock sobrepõe as normais a 50% sobre o canvas")

	var handle: Vector2 = view.global_position + view.to_screen(light_start)
	mouse_event(handle, MOUSE_BUTTON_LEFT, true)
	var move := InputEventMouseMotion.new()
	var shift := Vector2(47, 15)
	move.position = handle + shift
	move.global_position = move.position
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(move)
	mouse_event(move.position, MOUSE_BUTTON_LEFT, false)
	await process_frame
	check(lighting.lights()[0].position.is_equal_approx(light_start + shift), "Controle de luz pode ser arrastado com o painel fechado")

	_hold(KEY_Q, true)
	await process_frame
	check(view.relief_held and view._active_surface_channel() == "height"
		and view._display_surface_channel() == "normal", "Q pinta relevo enquanto Caps Lock mostra normais")
	mouse_event(pointer, MOUSE_BUTTON_LEFT, true)
	mouse_event(pointer, MOUSE_BUTTON_LEFT, false)
	await process_frame
	var tile: Image = layer.height_tiles.get(Vector2i.ZERO)
	var center := Vector2i(paper_point)
	var slope := center + Vector2i(9, 0)
	check(tile != null and tile.get_pixelv(center).a > 0.99 and tile.get_pixelv(slope).a > 0.2
		and tile.get_pixelv(slope).a < 0.8 and tile.get_pixelv(center + Vector2i(17, 0)).a == 0.0,
		"Relevo tem centro cheio, transição difusa e borda transparente")

	_hold(KEY_ESCAPE, true)
	await process_frame
	mouse_event(pointer, MOUSE_BUTTON_LEFT, true)
	mouse_event(pointer, MOUSE_BUTTON_LEFT, false)
	await process_frame
	_hold(KEY_Q, false)
	_hold(KEY_ESCAPE, false)
	await process_frame
	tile = layer.height_tiles.get(Vector2i.ZERO)
	check(tile != null and tile.get_pixelv(center).a == 0.0 and tile.get_pixelv(slope).a > 0.0,
		"Esc+Q apaga totalmente no centro e parcialmente na borda")
	app.undo()
	tile = layer.height_tiles.get(Vector2i.ZERO)
	check(tile != null and tile.get_pixelv(center).a > 0.99, "Desfazer restaura relevo apagado")
	app.undo()
	check(layer.height_tiles.is_empty() and sample.get_pixel(center) == base_before, "Desfazer pintura de relevo mantém cor base")
	check(not view.relief_held and view.surface_channel.is_empty(), "Soltar Q restaura o canal de pintura")
	_hold(KEY_CAPSLOCK, true)
	_hold(KEY_CAPSLOCK, false)
	await process_frame
	check(not view.normals_shortcut and view._display_surface_channel().is_empty()
		and view._visible_light_handles().is_empty(), "Desligar Caps Lock restaura aparência e controles anteriores")
	check(app.softness_input.value == 0.0, "Pincel comum começa com borda firme")
	app.softness_input.value = 100
	app.opacity_input.value = 50
	mouse_event(pointer, MOUSE_BUTTON_LEFT, true)
	mouse_event(pointer, MOUSE_BUTTON_LEFT, false)
	await process_frame
	var ink: Image = layer.tiles.get(Vector2i.ZERO)
	check(ink != null and absf(ink.get_pixelv(center).a - 0.5) < 0.01
		and ink.get_pixelv(slope).a > 0.1 and ink.get_pixelv(slope).a < 0.4,
		"Pincel normal usa a difusão e a opacidade do painel esquerdo")
	app.softness_input.value = 60

	view.set_surface_channel("height", false)
	check(app.softness_input.value == 100.0 and app.opacity_input.value == 50.0,
		"Relevo começa difuso e compartilha a opacidade do pincel")
	app.softness_input.value = 0
	mouse_event(pointer, MOUSE_BUTTON_LEFT, true)
	mouse_event(pointer, MOUSE_BUTTON_LEFT, false)
	await process_frame
	tile = layer.height_tiles.get(Vector2i.ZERO)
	check(tile != null and absf(tile.get_pixelv(center).a - 0.5) < 0.01
		and tile.get_pixelv(center).a == tile.get_pixelv(slope).a,
		"Relevo aceita borda firme e respeita a opacidade")
	view.set_surface_channel("", false)
	check(app.softness_input.value == 60.0, "Sair do relevo restaura a difusão do pincel normal")
	_hold(KEY_Q, true)
	await process_frame
	check(app.softness_input.value == 0.0, "Q recupera a difusão ajustada no relevo")
	_hold(KEY_Q, false)
	await process_frame

func _drag_smudge(from: Vector2, to: Vector2) -> void:
	mouse_event(from, MOUSE_BUTTON_LEFT, true)
	var move := InputEventMouseMotion.new()
	move.position = to
	move.global_position = to
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(move)
	mouse_event(to, MOUSE_BUTTON_LEFT, false)
	await process_frame

func _test_smudge() -> void:
	var sample := Document.new()
	sample.dimensions = Vector2i(128, 64)
	var layer := sample.active_layer()
	var start := Vector2i(63, 32)
	var ink := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	ink.fill_rect(Rect2i(60, 29, 4, 7), Color.RED)
	var height := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	height.fill_rect(Rect2i(60, 29, 4, 7), Color.WHITE)
	layer.tiles[Vector2i.ZERO] = ink
	layer.height_tiles[Vector2i.ZERO] = height
	app.install_document(sample, "")
	var view: Control = app.canvas
	view.actual_size()
	view.grab_focus()
	view.pressure_mode = 0
	app.opacity_input.value = 20
	app.smudge_button.pressed.emit()
	app.smudge_size_input.value = 16
	app.smudge_strength_input.value = 100
	app.smudge_drag_input.value = 100
	await process_frame
	check(view.smudge_enabled and app.smudge_button.button_pressed and app.smudge_controls.visible
		and view.smudge_size == 16.0 and view.smudge_strength == 1.0 and view.smudge_drag == 1.0
		and view.brush_opacity == 0.2, "Espalhar tem controles próprios sem modificar o pincel")
	var pointer: Vector2 = view.global_position + view.to_screen(Vector2(start) + Vector2(0.5, 0.5))
	mouse_event(pointer, MOUSE_BUTTON_LEFT, true)
	mouse_event(pointer, MOUSE_BUTTON_LEFT, false)
	await process_frame
	check(sample.undo_stack.is_empty() and not layer.tiles.has(Vector2i.RIGHT), "Toque parado não espalha pigmento")

	var selection: RefCounted = sample.active_frame().selection
	selection.active = true
	for x in range(64, 75):
		selection.put(Vector2i(x, start.y), 1.0)
	selection.notify()
	await _drag_smudge(pointer, pointer + Vector2(10, 0))
	var spill: Image = layer.tiles.get(Vector2i.RIGHT)
	check(spill != null and spill.get_pixel(4, start.y).r > 0.99
		and spill.get_pixel(4, start.y).a > 0.2, "Gesto carrega o pigmento para a direita através da divisão de blocos")
	check(spill != null and spill.get_pixel(4, start.y + 1).a == 0.0
		and layer.tiles[Vector2i.ZERO].get_pixelv(start) == Color.RED, "Espalhar restringe a escrita à seleção")
	app.undo()
	check(layer.tiles[Vector2i.ZERO].get_pixelv(start) == Color.RED and not layer.tiles.has(Vector2i.RIGHT),
		"Desfazer restaura a tinta e remove o bloco criado")

	selection.clear()
	await _drag_smudge(pointer, pointer - Vector2(12, 0))
	var longer_drag: float = layer.tiles[Vector2i.ZERO].get_pixel(56, start.y).a
	check(longer_drag > 0.2 and not layer.tiles.has(Vector2i.RIGHT), "Inverter o gesto carrega pigmento para a esquerda")
	app.undo()
	app.smudge_drag_input.value = 25
	await _drag_smudge(pointer, pointer - Vector2(12, 0))
	check(layer.tiles[Vector2i.ZERO].get_pixel(56, start.y).a < longer_drag * 0.5,
		"Reduzir Arraste encurta o borrão")
	app.undo()
	app.smudge_drag_input.value = 100
	app.smudge_strength_input.value = 0
	await _drag_smudge(pointer, pointer + Vector2(10, 0))
	check(not layer.tiles.has(Vector2i.RIGHT), "Força zero mantém a imagem intacta")
	app.smudge_strength_input.value = 100

	_hold(KEY_CAPSLOCK, true)
	_hold(KEY_CAPSLOCK, false)
	await process_frame
	await _drag_smudge(pointer, pointer + Vector2(10, 0))
	var softened_height: Image = layer.height_tiles.get(Vector2i.RIGHT)
	check(softened_height != null and softened_height.get_pixel(4, start.y).a > 0.2
		and not layer.tiles.has(Vector2i.RIGHT), "Espalhar nas normais arrasta a altura e preserva a tinta")
	app.undo()
	check(not layer.height_tiles.has(Vector2i.RIGHT), "Desfazer restaura o relevo antes do borrão")
	_hold(KEY_CAPSLOCK, true)
	_hold(KEY_CAPSLOCK, false)
	_hold(KEY_Q, true)
	await process_frame
	await _drag_smudge(pointer, pointer + Vector2(10, 0))
	check(layer.height_tiles.has(Vector2i.RIGHT), "Espalhar com Q também arrasta o relevo")
	_hold(KEY_Q, false)
	await process_frame
	app.select_tool(false)
	check(not app.smudge_controls.visible and view.brush_opacity == 0.2, "Pincel recupera seus ajustes ao sair de Espalhar")

func _test_smoothing() -> void:
	var sample := Document.new()
	sample.dimensions = Vector2i(128, 64)
	var layer := sample.active_layer()
	var center := Vector2i(63, 32)
	var ink := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	ink.set_pixelv(center, Color.RED)
	var height := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	height.set_pixelv(center, Color.WHITE)
	layer.tiles[Vector2i.ZERO] = ink
	layer.height_tiles[Vector2i.ZERO] = height
	app.install_document(sample, "")
	var view: Control = app.canvas
	view.actual_size()
	view.grab_focus()
	view.brush_size = 16
	view.pressure_mode = 0
	app.opacity_input.value = 50
	app.smoothing_button.pressed.emit()
	await process_frame
	check(app.smudge_button.text == "Espalhar" and app.smoothing_button.button_pressed
		and not app.smudge_button.button_pressed and not app.smudge_controls.visible,
		"Espalhar e Suavizar são ferramentas separadas")
	var pointer: Vector2 = view.global_position + view.to_screen(Vector2(center) + Vector2(0.5, 0.5))
	var selection: RefCounted = sample.active_frame().selection
	selection.active = true
	selection.put(center, 1.0)
	selection.put(center + Vector2i.RIGHT, 1.0)
	selection.notify()
	mouse_event(pointer, MOUSE_BUTTON_LEFT, true)
	mouse_event(pointer, MOUSE_BUTTON_LEFT, false)
	await process_frame
	var blurred: Color = layer.tiles[Vector2i.ZERO].get_pixelv(center)
	var spill: Image = layer.tiles.get(Vector2i.RIGHT)
	check(absf(blurred.a - 0.625) < 0.01 and spill != null
		and absf(spill.get_pixel(0, center.y).a - 0.0625) < 0.01
		and spill.get_pixel(0, center.y).r == 1.0, "Suavizar mistura pixels vizinhos num toque parado e atravessa a divisão de blocos")
	check(layer.tiles[Vector2i.ZERO].get_pixelv(center + Vector2i.LEFT).a == 0.0
		and height.get_pixelv(center) == Color.WHITE, "Suavizar respeita a seleção e preserva a altura no desenho")
	app.undo()
	check(layer.tiles[Vector2i.ZERO].get_pixelv(center) == Color.RED and not layer.tiles.has(Vector2i.RIGHT),
		"Desfazer restaura a tinta antes de Suavizar")
	selection.clear()
	_hold(KEY_Q, true)
	await process_frame
	mouse_event(pointer, MOUSE_BUTTON_LEFT, true)
	mouse_event(pointer, MOUSE_BUTTON_LEFT, false)
	await process_frame
	_hold(KEY_Q, false)
	await process_frame
	check(layer.height_tiles.has(Vector2i.RIGHT) and layer.tiles[Vector2i.ZERO].get_pixelv(center) == Color.RED,
		"Suavizar com Q reduz a transição de altura e preserva a cor")
	app.undo()
	check(not layer.height_tiles.has(Vector2i.RIGHT), "Desfazer restaura o relevo antes de Suavizar")
