extends "res://tests/m4_test.gd"

func draft(document: Resource, point: Vector2, color := Color.RED, erase := false, pressure := 1.0, mode := 0) -> void:
	var stroke := Stroke.new(document, point, color, 20, 1, erase, mode, true)
	stroke.add_point(point, pressure, true)
	stroke.finish()

func sketch_pixel(layer: Resource, point: Vector2i) -> Color:
	var key := Vector2i(point.x / 64, point.y / 64)
	return layer.sketch_tiles[key].get_pixel(point.x % 64, point.y % 64) if layer.sketch_tiles.has(key) else Color.TRANSPARENT

func tint_color(document: Resource, alpha: float, current := true) -> Color:
	var color: Color = document.current_sketch_color if current else document.other_sketch_color
	color.a = alpha
	return color

func composed(document: Resource, point: Vector2i, force := false) -> Color:
	var tile: Image = document.composite_tile(Vector2i(point.x / 64, point.y / 64), -1, true, force)
	return tile.get_pixel(point.x % 64, point.y % 64) if tile != null else Color.TRANSPARENT

func control(pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_CTRL
	event.physical_keycode = KEY_CTRL
	event.ctrl_pressed = pressed
	event.pressed = pressed
	Input.parse_input_event(event)
	await process_frame

func sketches_equal(a: Resource, b: Resource) -> bool:
	if not animation_equal(a, b) or a.show_all_sketches != b.show_all_sketches or not a.current_sketch_color.is_equal_approx(b.current_sketch_color) or not a.other_sketch_color.is_equal_approx(b.other_sketch_color): return false
	for f in range(a.frames.size()):
		for l in range(a.frames[f].layers.size()):
			var x: Resource = a.frames[f].layers[l]
			var y: Resource = b.frames[f].layers[l]
			if x.sketch_visible != y.sketch_visible or not is_equal_approx(x.sketch_opacity, y.sketch_opacity) or x.sketch_tiles.size() != y.sketch_tiles.size(): return false
			for key in x.sketch_tiles:
				if not y.sketch_tiles.has(key) or x.sketch_tiles[key].get_data() != y.sketch_tiles[key].get_data(): return false
	return true

func run() -> void:
	Input.use_accumulated_input = false
	await resize_window(Vector2i(1280, 800))
	temp_dir = "user://sketch-tests-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(temp_dir))
	var document := fresh()
	var bottom: Resource = document.active_layer()
	check(bottom.sketch_tiles.is_empty() and bottom.sketch_visible and document.show_all_sketches, "Novo documento inicia com ambas as opções de esboço marcadas")
	document.show_all_sketches = false
	bottom.sketch_visible = false
	draft(document, Vector2(40, 40))
	check(document.get_pixel(Vector2i(40, 40)).a == 0 and sketch_pixel(bottom, Vector2i(40, 40)).r > 0.99, "Esboço mantém pixels finais intactos")
	check(document.is_modified() and document.history_bytes > 0, "Esboço participa de alterações e orçamento do histórico")
	check(composed(document, Vector2i(40, 40)).a == 0, "Esboço oculto não aparece normalmente")
	check(composed(document, Vector2i(40, 40), true).b > 0.99, "Override mostra esboço oculto")
	document.undo()
	check(bottom.sketch_tiles.is_empty() and document.tiles.is_empty(), "Undo remove somente esboço")
	document.redo()
	check(sketch_pixel(bottom, Vector2i(40, 40)).r > 0.99, "Redo restaura esboço")
	document.set_sketch_visible(true)
	check(composed(document, Vector2i(40, 40)).b > 0.99, "Visibilidade individual mostra o esboço")
	document.undo()
	check(not bottom.sketch_visible, "Visibilidade individual tem undo")
	document.redo()
	paint(document, Vector2(40, 40), Vector2(40, 40), Color.BLUE, 20)
	check(same_color(composed(document, Vector2i(40, 40)), Color.BLUE), "Traço da própria camada cobre o rascunho")
	var upper: Resource = document.add_layer()
	check(upper.sketch_visible, "Nova camada inicia com esboço visível")
	upper.sketch_visible = false
	paint(document, Vector2(40, 40), Vector2(40, 40), Color.GREEN, 20)
	check(same_color(composed(document, Vector2i(40, 40)), Color.GREEN), "Arte superior cobre o rascunho inferior")
	draft(document, Vector2(100, 40), Color.BLUE)
	check(not upper.sketch_visible and composed(document, Vector2i(100, 40)).a == 0, "Preferência individual é independente por camada")
	document.set_all_sketches_visible(true)
	check(composed(document, Vector2i(100, 40)).b > 0.99 and not upper.sketch_visible, "Exibir todos sobrepõe preferências sem alterá-las")
	document.undo()
	check(not document.show_all_sketches and bottom.sketch_visible, "Undo global preserva preferências individuais")
	document.set_layer_visible(false)
	draft(document, Vector2(160, 40), Color.BLUE)
	check(sketch_pixel(upper, Vector2i(160, 40)).b > 0.99 and composed(document, Vector2i(160, 40), true).b > 0.99, "Ctrl pode esboçar e mostrar esboço de camada final oculta")
	draft(document, Vector2(160, 40), Color.BLACK, true)
	check(sketch_pixel(upper, Vector2i(160, 40)).a == 0, "Borracha de esboço remove só o esboço")
	document.undo()
	check(sketch_pixel(upper, Vector2i(160, 40)).b > 0.99, "Undo da borracha restaura esboço")
	var frame_id: int = document.active_frame_id
	var copy: Resource = document.add_frame(true)
	check(sketch_pixel(document.active_layer(), Vector2i(160, 40)).b > 0.99, "Duplicação copia esboços")
	draft(document, Vector2(160, 40), Color.RED)
	check(sketch_pixel(upper, Vector2i(160, 40)).b > 0.99, "Pixels de esboço duplicados são independentes")
	document.select_frame(frame_id)
	document.undo()
	check(sketch_pixel(upper, Vector2i(160, 40)).b > 0.99 and sketch_pixel(copy.layers[1], Vector2i(160, 40)).b > 0.99, "Undo mantém quadro e canal alvo mesmo após seleção")
	document.redo()
	document.select_frame(copy.id)
	document.delete_layer()
	document.undo()
	check(sketch_pixel(document.active_layer(), Vector2i(160, 40)).r > 0.99, "Excluir/restaurar camada conserva esboço")
	document.delete_frame()
	document.undo()
	check(sketch_pixel(document.active_layer(), Vector2i(160, 40)).r > 0.99, "Excluir/restaurar quadro conserva esboço")
	document.add_frame()
	check(document.active_layer().sketch_tiles.is_empty(), "Quadro vazio não herda pixels de esboço")
	document.select_frame(copy.id)
	document.set_all_sketches_visible(true)
	var project := temp_dir.path_join("drafts.tdraw")
	check(Store.save_project(document, project).is_empty(), "Projeto salva esboços de vários quadros/camadas")
	var loaded := Store.read_project(project)
	check(not loaded.has("error") and sketches_equal(document, loaded.document), "Reabertura preserva esboços e preferências byte a byte")
	var reader := ZIPReader.new()
	reader.open(project)
	var metadata: Dictionary = JSON.parse_string(reader.read_file("manifest.json").get_string_from_utf8())
	var blocks := {}
	for name in reader.get_files():
		if name.ends_with(".png"): blocks[name] = reader.read_file(name)
	reader.close()
	check(metadata.version == 6, "Escrita declara versão 6 para evitar perda em leitores antigos")
	var invalid := metadata.duplicate(true)
	invalid.frames[0].layers[0].sketch_visible = "sim"
	var broken := temp_dir.path_join("broken.tdraw")
	archive(broken, invalid, blocks)
	check(Store.read_project(broken).has("error"), "Recusa visibilidade de esboço inválida")
	invalid = metadata.duplicate(true)
	invalid.frames[0].layers[0].sketch_tiles[0].file = "../outside.png"
	archive(broken, invalid, blocks)
	check(Store.read_project(broken).has("error"), "Recusa caminho de esboço fora do formato")
	invalid = metadata.duplicate(true)
	invalid.show_all_sketches = 1
	archive(broken, invalid, blocks)
	check(Store.read_project(broken).has("error"), "Recusa preferência global inválida")
	var old := {"format": Store.FORMAT, "version": 2, "width": 70, "height": 71, "fps": 12, "loop": true, "active_frame_id": 1,
		"frames": [{"id": 1, "duration_ticks": 1, "active_layer_id": 1, "layers": valid_manifest().layers}]}
	archive(broken, old)
	var legacy := Store.read_project(broken)
	check(not legacy.has("error") and legacy.document.active_layer().sketch_tiles.is_empty(), "Projeto v2 abre com canal de esboço vazio")
	archive(broken, valid_manifest())
	check(not Store.read_project(broken).has("error"), "Projeto v1 continua abrindo")
	var png := temp_dir.path_join("clean.png")
	check(Images.export_png(document, png).is_empty(), "PNG exporta mesmo com todos os esboços visíveis")
	check(Image.load_from_file(png).get_data() == document.composite_image().get_data() and Image.load_from_file(png).get_pixel(160, 40).a == 0, "PNG não inclui esboços")
	var exported := Sequence.export_sequence(document, temp_dir.path_join("sequence"))
	check(not exported.has("error"), "Sequência exporta projetos com esboços")
	var no_drafts := true
	for index in range(document.frames.size()):
		var image := Image.load_from_file(temp_dir.path_join("sequence/frame_%04d.png" % (index + 1)))
		no_drafts = no_drafts and image.get_data() == document.composite_image(document.frames[index].id).get_data()
	check(no_drafts, "Sequência inteira contém apenas desenhos finais")
	var pressure_doc := fresh()
	draft(pressure_doc, Vector2(40, 40), Color.BLACK, false, 0.2, 2)
	check(absf(sketch_pixel(pressure_doc.active_layer(), Vector2i(40, 40)).a - 0.2) < 0.01, "Esboço preserva pressão na opacidade")
	draft(pressure_doc, Vector2(100, 40), Color.BLACK, false, 0.2, 1)
	check(sketch_pixel(pressure_doc.active_layer(), Vector2i(100, 47)).a == 0, "Esboço preserva pressão no tamanho")
	var bounded := fresh(8192, 8192)
	var shared := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	shared.fill(Color.RED)
	for index in range(8193):
		var key := Vector2i(index % 128, index / 128)
		bounded.active_layer().sketch_tiles[key] = shared
		if index < 8192: bounded.tiles[key] = shared
	check(not Store.save_project(bounded, temp_dir.path_join("too-many.tdraw")).is_empty(), "Limite total de blocos inclui canal final e esboço")
	check(not FileAccess.file_exists(temp_dir.path_join("too-many.tdraw")), "Excesso de blocos não publica arquivo parcial")
	var borderline := fresh(70, 71)
	draft(borderline, Vector2(69, 70), Color.RED)
	var edge_project := temp_dir.path_join("edge.tdraw")
	check(Store.save_project(borderline, edge_project).is_empty() and not Store.read_project(edge_project).has("error"), "Esboço nas bordas preserva recorte e PNGs parciais")
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	var ui_doc := fresh()
	app.install_document(ui_doc, "")
	app.canvas.grab_focus()
	await process_frame
	await process_frame
	check(app.layer_panel.sketch_input.button_pressed and app.layer_panel.all_sketches_input.button_pressed, "Interface inicia com as duas caixas de esboço marcadas")
	ui_doc.set_all_sketches_visible(false)
	ui_doc.set_sketch_visible(false)
	await process_frame
	var panel = app.layer_panel
	check(panel.sketch_input.get_index() == panel.visible_input.get_index() + 1 and panel.all_sketches_input.get_index() == panel.visible_input.get_index() + 2, "Checkboxes estão imediatamente abaixo de Camada visível")
	await control(true)
	gesture(Vector2(20, 40), Vector2(80, 40))
	await process_frame
	check(ui_doc.tiles.is_empty() and sketch_pixel(ui_doc.active_layer(), Vector2i(50, 40)).a > 0.99, "Ctrl e ponteiro reais desenham no esboço")
	check(app.canvas.ctrl_held and not ui_doc.show_all_sketches and not ui_doc.active_layer().sketch_visible, "Ctrl é override temporário, não altera checkboxes")
	await control(false)
	check(not app.canvas.ctrl_held and app.canvas.textures.is_empty(), "Soltar Ctrl oculta esboços e limpa texturas temporárias")
	panel.sketch_input.button_pressed = true
	await process_frame
	check(ui_doc.active_layer().sketch_visible, "Checkbox individual altera camada ativa")
	panel.sketch_input.button_pressed = false
	panel.all_sketches_input.button_pressed = true
	await process_frame
	check(ui_doc.show_all_sketches, "Checkbox global ativa todos os esboços")
	panel.all_sketches_input.button_pressed = false
	gesture(Vector2(20, 90), Vector2(80, 90))
	check(ui_doc.get_pixel(Vector2i(50, 90)).a > 0.99 and sketch_pixel(ui_doc.active_layer(), Vector2i(50, 90)).a == 0, "Sem Ctrl desenha somente pixels finais")
	await control(true)
	app.select_tool(true)
	gesture(Vector2(20, 40), Vector2(80, 40))
	check(sketch_pixel(ui_doc.active_layer(), Vector2i(50, 40)).a == 0 and ui_doc.get_pixel(Vector2i(50, 90)).a > 0.99, "Ctrl com borracha preserva desenho final")
	await control(false)
	app.undo()
	app.select_tool(false)
	# Change destination without releasing the pen.
	mouse_event(point_on_canvas(Vector2(20, 115)), MOUSE_BUTTON_LEFT)
	motion(Vector2(60, 115))
	await process_frame
	await control(true)
	motion(Vector2(120, 115))
	await process_frame
	await control(false)
	motion(Vector2(200, 115))
	await process_frame
	mouse_event(point_on_canvas(Vector2(200, 115)), MOUSE_BUTTON_LEFT, false)
	check(ui_doc.get_pixel(Vector2i(90, 115)).a == 0 and sketch_pixel(ui_doc.active_layer(), Vector2i(90, 115)).a > 0.99, "Pressionar Ctrl durante traço muda destino sem pintar original")
	check(ui_doc.get_pixel(Vector2i(170, 115)).a > 0.99 and sketch_pixel(ui_doc.active_layer(), Vector2i(170, 115)).a == 0, "Soltar Ctrl durante traço volta ao desenho final")
	await control(true)
	app.canvas.notification(Control.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not app.canvas.ctrl_held and app.canvas.stroke == null, "Perda de foco remove override Ctrl e encerra gesto")
	await control(false)
	ui_doc.set_layer_visible(false)
	await control(true)
	gesture(Vector2(170, 30), Vector2(200, 30))
	check(sketch_pixel(ui_doc.active_layer(), Vector2i(180, 30)).a > 0.99, "Entrada Ctrl pode esboçar camada final oculta")
	await control(false)
	var first_layer: Resource = ui_doc.active_layer()
	ui_doc.add_layer()
	await control(true)
	gesture(Vector2(170, 60), Vector2(200, 60))
	await control(false)
	check(sketch_pixel(ui_doc.active_layer(), Vector2i(180, 60)).a > 0.99 and sketch_pixel(first_layer, Vector2i(180, 60)).a == 0, "Entrada Ctrl respeita camada ativa")
	ui_doc.add_frame()
	await control(true)
	gesture(Vector2(170, 90), Vector2(200, 90))
	await control(false)
	check(sketch_pixel(ui_doc.active_layer(), Vector2i(180, 90)).a > 0.99 and sketch_pixel(ui_doc.frames[0].layers[1], Vector2i(180, 90)).a == 0, "Entrada Ctrl respeita quadro ativo")
	# Colored references used to inspect actual renderer and visibility transitions.
	var hidden_reference: Image
	var visual := fresh()
	visual.show_all_sketches = false
	visual.active_layer().sketch_visible = false
	draft(visual, Vector2(40, 40), Color.RED)
	visual.add_layer()
	visual.active_layer().sketch_visible = false
	draft(visual, Vector2(100, 40), Color.BLUE)
	app.install_document(visual, "")
	await process_frame
	if DisplayServer.get_name() != "headless":
		hidden_reference = await rendered()
	await control(true)
	if DisplayServer.get_name() != "headless":
		var shown: Image = await rendered()
		check(same_color(viewport_pixel(shown, Vector2(40, 40)), viewport_pixel(hidden_reference, Vector2(40, 40)).blend(tint_color(visual, 0.5, false))) and same_color(viewport_pixel(shown, Vector2(100, 40)), viewport_pixel(hidden_reference, Vector2(100, 40)).blend(tint_color(visual, 0.4))), "Ctrl renderiza todas as camadas com opacidade por papel")
	await capture("sketch-colors/ctrl-all.png")
	await control(false)
	if DisplayServer.get_name() != "headless":
		var hidden: Image = await rendered()
		hidden_reference = hidden
		check(not same_color(viewport_pixel(hidden, Vector2(40, 40)), Color.RED) and not same_color(viewport_pixel(hidden, Vector2(100, 40)), Color.BLUE), "Soltar Ctrl restaura ocultação na imagem renderizada")
	panel.sketch_input.button_pressed = true
	await process_frame
	if DisplayServer.get_name() != "headless":
		var individual: Image = await rendered()
		check(not same_color(viewport_pixel(individual, Vector2(40, 40)), Color.RED) and same_color(viewport_pixel(individual, Vector2(100, 40)), viewport_pixel(hidden_reference, Vector2(100, 40)).blend(tint_color(visual, 0.4))), "Checkbox individual renderiza apenas esboço da camada escolhida")
	await capture("sketch-colors/individual.png")
	panel.all_sketches_input.button_pressed = true
	await capture("sketch-colors/all.png")
	await resize_window(Vector2i(960, 640))
	check(app.canvas.size.x >= 480 and app.canvas.size.y >= 400, "Controles preservam área útil na janela mínima")
	await capture("sketch-colors/minimum.png")
	var opacity_doc := fresh()
	var base_layer: Resource = opacity_doc.active_layer()
	draft(opacity_doc, Vector2(100, 60), Color.RED)
	var raw_before: PackedByteArray = base_layer.sketch_tiles[Vector2i(1, 0)].get_data()
	check(is_equal_approx(base_layer.sketch_opacity, 0.4), "Esboço inicia com transparência de 60%")
	opacity_doc.set_sketch_visible(true)
	for value in [0.0, 0.25, 0.9, 0.95, 1.0]:
		opacity_doc.set_sketch_opacity(value)
		check(absf(composed(opacity_doc, Vector2i(100, 60)).a - value) < 0.01, "Opacidade normal respeita %d%%" % roundi(value * 100))
		check(absf(composed(opacity_doc, Vector2i(100, 60), true).a - value) < 0.01, "Ctrl preserva opacidade de %d%%" % roundi(value * 100))
	check(base_layer.sketch_tiles[Vector2i(1, 0)].get_data() == raw_before, "Opacidade de exibição não altera pixels do esboço")
	opacity_doc.set_sketch_opacity(0.95)
	opacity_doc.undo()
	check(is_equal_approx(base_layer.sketch_opacity, 1.0), "Opacidade de esboço tem undo")
	opacity_doc.redo()
	check(is_equal_approx(base_layer.sketch_opacity, 0.95), "Opacidade de esboço tem redo")
	var opacity_copy: Resource = opacity_doc.add_frame(true)
	check(is_equal_approx(opacity_doc.active_layer().sketch_opacity, 0.95), "Duplicação preserva opacidade do esboço")
	opacity_doc.set_sketch_opacity(0.5)
	check(is_equal_approx(base_layer.sketch_opacity, 0.95), "Opacidade de cópia é independente")
	var opacity_path := temp_dir.path_join("opacity.tdraw")
	check(Store.save_project(opacity_doc, opacity_path).is_empty(), "Salva opacidades de esboço por quadro")
	var opacity_loaded := Store.read_project(opacity_path)
	check(not opacity_loaded.has("error") and sketches_equal(opacity_doc, opacity_loaded.document), "Reabre todas as opacidades do esboço")
	var opacity_reader := ZIPReader.new()
	opacity_reader.open(opacity_path)
	var opacity_manifest: Dictionary = JSON.parse_string(opacity_reader.read_file("manifest.json").get_string_from_utf8())
	var opacity_blocks := {}
	for name in opacity_reader.get_files():
		if name.ends_with(".png"): opacity_blocks[name] = opacity_reader.read_file(name)
	opacity_reader.close()
	for bad_value in [-0.1, 1.1, "95", true]:
		var malformed := opacity_manifest.duplicate(true)
		malformed.frames[0].layers[0].sketch_opacity = bad_value
		archive(broken, malformed, opacity_blocks)
		check(Store.read_project(broken).has("error"), "Recusa opacidade de esboço inválida: " + str(bad_value))
	for frame in opacity_manifest.frames:
		for layer in frame.layers: layer.erase("sketch_opacity")
	archive(broken, opacity_manifest, opacity_blocks)
	var missing_opacity := Store.read_project(broken)
	check(not missing_opacity.has("error") and is_equal_approx(missing_opacity.document.active_layer().sketch_opacity, 0.4), "Projetos anteriores sem opacidade usam transparência de 60%")
	opacity_doc.select_frame(opacity_copy.id)
	app.install_document(opacity_doc, "")
	await resize_window(Vector2i(1280, 800))
	panel.sketch_opacity_input.value = 25
	await process_frame
	check(is_equal_approx(opacity_doc.active_layer().sketch_opacity, 0.25), "Controle ajusta opacidade da camada ativa")
	opacity_doc.set_all_sketches_visible(false)
	opacity_doc.set_sketch_visible(false)
	var background: Image
	if DisplayServer.get_name() != "headless": background = await rendered()
	opacity_doc.set_sketch_visible(true)
	if DisplayServer.get_name() != "headless":
		var quarter: Image = await rendered()
		check(same_color(viewport_pixel(quarter, Vector2(100, 60)), viewport_pixel(background, Vector2(100, 60)).blend(tint_color(opacity_doc, 0.25))), "Renderização mostra esboço a 25%")
	await capture("sketch-colors/opacity-25.png")
	await control(true)
	check(is_equal_approx(panel.sketch_opacity_input.value, 25), "Ctrl não altera o valor configurado no controle")
	check(panel.sketch_override_readout.visible and "25%" in panel.sketch_override_readout.text and "50%" in panel.sketch_override_readout.text, "Medidor mostra opacidade atual e dos outros rascunhos")
	if DisplayServer.get_name() != "headless":
		var strong: Image = await rendered()
		check(same_color(viewport_pixel(strong, Vector2(100, 60)), viewport_pixel(background, Vector2(100, 60)).blend(tint_color(opacity_doc, 0.25))), "Ctrl preserva 25% configurado na renderização")
	await capture("sketch-colors/ctrl-90.png")
	await control(false)
	if DisplayServer.get_name() != "headless":
		var restored: Image = await rendered()
		check(same_color(viewport_pixel(restored, Vector2(100, 60)), viewport_pixel(background, Vector2(100, 60)).blend(tint_color(opacity_doc, 0.25))), "Soltar Ctrl restaura 25% na renderização")
	check(not panel.sketch_override_readout.visible, "Soltar Ctrl oculta indicador temporário")
	panel.sketch_opacity_input.value = 95
	await control(true)
	if DisplayServer.get_name() != "headless":
		var high: Image = await rendered()
		check(same_color(viewport_pixel(high, Vector2(100, 60)), viewport_pixel(background, Vector2(100, 60)).blend(tint_color(opacity_doc, 0.95))), "Renderização com Ctrl preserva 95% configurado")
	check(panel.sketch_override_readout.visible and "95%" in panel.sketch_override_readout.text, "Medidor reflete opacidade configurada")
	await capture("sketch-colors/ctrl-95.png")
	await control(false)
	check(is_equal_approx(opacity_doc.active_layer().sketch_opacity, 0.95), "Soltar Ctrl mantém preferência em 95%")
	await color_options_checks()
	print("RESULT SKETCH: %d checks, %d failures" % [checks, failures])
	app.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)

func color_options_checks() -> void:
	var doc := fresh()
	check(doc.current_sketch_color.to_html(false) == "42cfff", "Cor padrão do esboço atual é azul-claro vivo")
	check(doc.other_sketch_color.to_html(false) == "ffb35c", "Cor padrão dos demais é laranja-claro vivo")
	var bottom: Resource = doc.active_layer()
	draft(doc, Vector2(40, 60), Color.BLACK)
	var bottom_id: int = bottom.id
	var upper: Resource = doc.add_layer()
	draft(doc, Vector2(110, 60), Color.RED)
	var upper_id: int = upper.id
	doc.set_all_sketches_visible(true)
	check(same_color(composed(doc, Vector2i(40, 60)), tint_color(doc, 0.5, false)), "Esboço não ativo usa cor dos outros")
	check(same_color(composed(doc, Vector2i(110, 60)), tint_color(doc, 0.4)), "Esboço ativo usa azul com alfa preservado")
	var raw: PackedByteArray = bottom.sketch_tiles[Vector2i(0, 0)].get_data()
	doc.select_layer(bottom_id)
	check(same_color(composed(doc, Vector2i(40, 60)), tint_color(doc, 0.4)) and same_color(composed(doc, Vector2i(110, 60)), tint_color(doc, 0.5, false)), "Selecionar outra camada troca os papéis das cores")
	doc.set_sketch_color(Color.MAGENTA, true)
	doc.set_sketch_color(Color.GREEN, false)
	check(same_color(composed(doc, Vector2i(40, 60), true), Color(1, 0, 1, 0.4)), "Ctrl usa cor atual escolhida e opacidade configurada")
	check(same_color(composed(doc, Vector2i(110, 60), true), Color(0, 1, 0, 0.5)), "Ctrl usa cor dos demais a 50%")
	check(bottom.sketch_tiles[Vector2i(0, 0)].get_data() == raw, "Seletores não alteram os pixels do esboço")
	doc.undo()
	check(doc.other_sketch_color.to_html(false) == "ffb35c", "Undo restaura cor anterior dos outros esboços")
	doc.redo()
	check(doc.other_sketch_color.is_equal_approx(Color.GREEN), "Redo restaura cor escolhida")
	var copy: Resource = doc.add_frame(true)
	check(same_color(composed(doc, Vector2i(40, 60)), Color(1, 0, 1, 0.4)), "Cores acompanham navegação e duplicação de quadros")
	var path := temp_dir.path_join("colors.tdraw")
	check(Store.save_project(doc, path).is_empty(), "Salva cores de visualização")
	var loaded := Store.read_project(path)
	check(not loaded.has("error") and sketches_equal(doc, loaded.document), "Reabre cores, preferências e pixels")
	var reader := ZIPReader.new()
	reader.open(path)
	var manifest: Dictionary = JSON.parse_string(reader.read_file("manifest.json").get_string_from_utf8())
	var blocks := {}
	for name in reader.get_files():
		if name.ends_with(".png"): blocks[name] = reader.read_file(name)
	reader.close()
	var malformed_path := temp_dir.path_join("bad-color.tdraw")
	for bad_value in ["xyzxyz", "#123456", "12345", "12345678", "-12345", "+12345", "12 345", 12, true]:
		var malformed := manifest.duplicate(true)
		malformed.current_sketch_color = bad_value
		archive(malformed_path, malformed, blocks)
		check(Store.read_project(malformed_path).has("error"), "Recusa cor de esboço inválida: " + str(bad_value))
	manifest.erase("current_sketch_color")
	manifest.erase("other_sketch_color")
	archive(malformed_path, manifest, blocks)
	var old := Store.read_project(malformed_path)
	check(not old.has("error") and old.document.current_sketch_color.to_html(false) == "42cfff" and old.document.other_sketch_color.to_html(false) == "ffb35c", "Projeto v3 anterior recebe cores padrão")
	var translucent := fresh()
	draft(translucent, Vector2(40, 40), Color.BLACK, false, 0.4, 2)
	translucent.set_all_sketches_visible(true)
	check(absf(composed(translucent, Vector2i(40, 40)).a - 0.16) < 0.01 and absf(composed(translucent, Vector2i(40, 40), true).a - 0.16) < 0.01, "Tingimento preserva alfa parcial e opacidade normal/Ctrl")
	var final_png := temp_dir.path_join("colors-final.png")
	check(Images.export_png(doc, final_png).is_empty() and Image.load_from_file(final_png).is_invisible(), "Cores de referência não aparecem no PNG final")
	var sequence_dir := temp_dir.path_join("colors-sequence")
	var sequence_result := Sequence.export_sequence(doc, sequence_dir)
	var empty_sequence := not sequence_result.has("error")
	for index in range(doc.frames.size()):
		var exported_image := Image.load_from_file(sequence_dir.path_join("frame_%04d.png" % (index + 1)))
		empty_sequence = empty_sequence and exported_image != null and exported_image.is_invisible()
	check(empty_sequence, "Sequência exclui os esboços de cores escolhidas")
	app.install_document(doc, "")
	await process_frame
	var panel = app.layer_panel
	check(panel.current_sketch_color_input is ColorPickerButton and panel.other_sketch_color_input is ColorPickerButton, "Dois seletores de cor estão no painel de esboço")
	check(not panel.current_sketch_color_input.edit_alpha and not panel.other_sketch_color_input.edit_alpha, "Seletores preservam controle separado da opacidade")
	panel.current_sketch_color_input.color_changed.emit(Color.YELLOW)
	panel.other_sketch_color_input.color_changed.emit(Color.CYAN)
	await process_frame
	check(doc.current_sketch_color.is_equal_approx(Color.YELLOW) and doc.other_sketch_color.is_equal_approx(Color.CYAN), "Seletores atualizam as duas cores pela interface")
	check(panel.current_sketch_color_input.color.is_equal_approx(Color.YELLOW), "Painel reflete a cor selecionada")
	app.toggle_preview()
	check(panel.current_sketch_color_input.disabled and panel.other_sketch_color_input.disabled, "Seletores seguem bloqueio de edição durante prévia")
	app.stop_preview()
	# Inspect default blue/orange on the actual viewport, independent of original ink.
	doc.set_sketch_color(Document.DEFAULT_CURRENT_SKETCH_COLOR, true)
	doc.set_sketch_color(Document.DEFAULT_OTHER_SKETCH_COLOR, false)
	await control(true)
	if DisplayServer.get_name() != "headless":
		var colored: Image = await rendered()
		var current_pixel := viewport_pixel(colored, Vector2(40, 60))
		var other_pixel := viewport_pixel(colored, Vector2(110, 60))
		check(current_pixel.b > current_pixel.r + 0.2 and other_pixel.r > other_pixel.b + 0.2, "Renderização distingue azul atual de laranja dos outros com Ctrl")
	await capture("sketch-colors/pickers-ctrl.png")
	await control(false)
	await capture("sketch-colors/pickers-25.png")
	await resize_window(Vector2i(960, 640))
	check(app.canvas.size.x >= 480 and app.canvas.size.y >= 400, "Seletores mantêm área de desenho na janela mínima")
	await capture("sketch-colors/minimum.png")
