extends "res://tests/m3_test.gd"

const Playback = preload("res://scripts/animation/playback.gd")
const Sequence = preload("res://scripts/io/sequence_export.gd")

func animation_equal(a: Resource, b: Resource) -> bool:
	if a.dimensions != b.dimensions or a.frames.size() != b.frames.size() or a.active_frame_id != b.active_frame_id or a.fps != b.fps or a.loop != b.loop:
		return false
	for index in range(a.frames.size()):
		var x: Resource = a.frames[index]
		var y: Resource = b.frames[index]
		if x.id != y.id or x.duration_ticks != y.duration_ticks or x.active_layer_id != y.active_layer_id or x.layers.size() != y.layers.size():
			return false
		for i in range(x.layers.size()):
			var left: Resource = x.layers[i]
			var right: Resource = y.layers[i]
			if left.id != right.id or left.name != right.name or left.visible != right.visible or not is_equal_approx(left.opacity, right.opacity) or left.tiles.size() != right.tiles.size():
				return false
			for key in left.tiles:
				if not right.tiles.has(key) or left.tiles[key].get_data() != right.tiles[key].get_data():
					return false
	return true

func three_frames() -> Resource:
	var document := fresh(256, 128)
	paint(document, Vector2(40, 60), Vector2(40, 60), Color.BLACK, 20)
	document.add_frame()
	document.set_duration(2)
	paint(document, Vector2(100, 60), Vector2(100, 60), Color.BLACK, 20)
	document.add_frame()
	document.set_duration(3)
	paint(document, Vector2(160, 60), Vector2(160, 60), Color.BLACK, 20)
	document.set_fps(10)
	document.select_frame(document.frames[0].id)
	return document

func viewport_pixel(image: Image, point: Vector2) -> Color:
	var position := point_on_canvas(point)
	return image.get_pixelv(Vector2i(position))

func rendered() -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	return stage.get_texture().get_image()

func run() -> void:
	Input.use_accumulated_input = false
	await resize_window(Vector2i(1280, 800))
	temp_dir = "user://m4-tests-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(temp_dir))
	var document := fresh(70, 71)
	var first: Resource = document.active_frame()
	check(document.frames.size() == 1 and not document.delete_frame(), "Documento conserva o último quadro")
	paint(document, Vector2(10, 20), Vector2(60, 20), Color.RED, 12)
	document.add_layer("Linha")
	document.set_layer_opacity(0.5)
	paint(document, Vector2(10, 40), Vector2(60, 40), Color.BLUE, 10)
	document.set_duration(2)
	var original_bytes: PackedByteArray = document.composite_image().get_data()
	var copy: Resource = document.add_frame(true)
	check(copy != first and copy.id != first.id and copy.layers.size() == first.layers.size(), "Duplicação cria quadro com camadas próprias")
	check(copy.layers[0].id != first.layers[0].id and copy.layers[1].name == "Linha" and is_equal_approx(copy.layers[1].opacity, 0.5), "Duplicação preserva metadados e atribui IDs independentes")
	check(copy.duration_ticks == 2 and document.composite_image().get_data() == original_bytes, "Duplicação preserva duração e pixels")
	paint(document, Vector2(30, 40), Vector2(30, 40), Color.WHITE, 12, 1, true)
	check(document.composite_image().get_data() != original_bytes, "Editar duplicado altera somente a cópia")
	check(document.composite_image(first.id).get_data() == original_bytes, "Pixels do quadro original permanecem intactos")
	document.select_frame(first.id)
	document.undo()
	check(document.composite_image(copy.id).get_data() == original_bytes and document.composite_image(first.id).get_data() == original_bytes, "Undo do traço usa quadro alvo mesmo com outro selecionado")
	document.redo()
	check(document.composite_image(copy.id).get_data() != original_bytes, "Redo restaura edição no quadro duplicado")
	document.select_frame(copy.id)
	var blank: Resource = document.add_frame()
	check(blank.layers.size() == 2 and blank.layers[1].name == "Linha", "Quadro novo preserva estrutura de camadas")
	check(blank.layers[0].tiles.is_empty() and blank.layers[1].tiles.is_empty(), "Quadro novo começa sem pixels")
	var history_count: int = document.undo_stack.size()
	document.move_frame(1)
	check(document.undo_stack.size() == history_count, "Mover último quadro para depois é operação sem alteração")
	document.move_frame(-1)
	check(document.frames[1] == blank, "Reordenar quadro muda timeline")
	document.undo()
	check(document.frames[2] == blank, "Undo restaura ordem dos quadros")
	check(document.delete_frame() and document.frames.size() == 2, "Excluir quadro seleciona vizinho remanescente")
	document.undo()
	check(document.frames.size() == 3 and document.active_frame_id == blank.id, "Undo restaura quadro excluído e seleção")
	document.redo()
	check(document.frames.size() == 2, "Redo repete exclusão de quadro")
	document.select_frame(first.id)
	history_count = document.undo_stack.size()
	document.move_frame(-1)
	check(document.undo_stack.size() == history_count, "Mover primeiro quadro para antes não altera histórico")
	document.set_duration(4)
	check(first.duration_ticks == 4, "Duração do quadro é editável")
	document.undo()
	check(first.duration_ticks == 2, "Duração participa do histórico")
	document.set_fps(24)
	document.set_loop(false)
	document.mark_saved()
	document.select_frame(copy.id)
	check(not document.is_modified(), "Selecionar quadro não marca conteúdo alterado")
	var project := ProjectSettings.globalize_path(temp_dir.path_join("Animation.tdraw"))
	check(Store.save_project(document, project).is_empty(), "Projeto animado v2 é salvo")
	var loaded := Store.read_project(project)
	check(not loaded.has("error"), "Projeto animado v2 é reaberto")
	if loaded.has("error"):
		quit(1)
		return
	check(animation_equal(document, loaded.document), "Ida e volta preserva quadros, ordem, duração, FPS, loop, camadas e pixels")
	check(loaded.document.next_frame_id > copy.id, "IDs de novos quadros não colidem após abertura")
	var reader := ZIPReader.new()
	reader.open(project)
	var metadata: Dictionary = JSON.parse_string(reader.read_file("manifest.json").get_string_from_utf8())
	var project_blocks: Dictionary = {}
	for name in reader.get_files():
		if name.ends_with(".png"):
			project_blocks[name] = reader.read_file(name)
	reader.close()
	check(metadata.version == Store.BASE_VERSION and metadata.frames.size() == 2, "Manifesto 2D declara versão compatível e todos os quadros")
	var legacy := valid_manifest()
	legacy.layers[0].tiles = [{"x": 0, "y": 0, "file": "layers/1/0_0.png"}]
	var legacy_image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	legacy_image.set_pixel(10, 10, Color.RED)
	var legacy_path := temp_dir.path_join("Legacy.tdraw")
	archive(legacy_path, legacy, {"layers/1/0_0.png": legacy_image.save_png_to_buffer()})
	var old := Store.read_project(legacy_path)
	check(not old.has("error") and old.document.frames.size() == 1 and old.document.fps == 12, "Arquivo v1 da M3 abre como um quadro a 12 FPS")
	check(same_color(old.document.get_pixel(Vector2i(10, 10)), Color.RED), "Migração v1 preserva pixels originais")
	var broken := metadata.duplicate(true)
	var broken_path := temp_dir.path_join("Invalid.tdraw")
	for field in ["fps", "active_frame_id", "frames"]:
		broken = metadata.duplicate(true)
		broken[field] = null
		archive(broken_path, broken, project_blocks)
		check(Store.read_project(broken_path).has("error"), "Recusa metadado de animação inválido: " + field)
	for duration in [0, -1, 601, 1.5, "2", null]:
		broken = metadata.duplicate(true)
		broken.frames[0].duration_ticks = duration
		archive(broken_path, broken, project_blocks)
		check("Duração" in Store.read_project(broken_path).get("error", ""), "Recusa duração inválida: " + str(duration))
	broken = metadata.duplicate(true)
	broken.frames[1].id = broken.frames[0].id
	archive(broken_path, broken, project_blocks)
	check("Identificador de quadro" in Store.read_project(broken_path).get("error", ""), "Recusa IDs de quadro duplicados")
	var maximum := fresh()
	for i in range(Document.MAX_FRAMES - 1):
		maximum.add_frame()
	check(maximum.add_frame() == null and maximum.frames.size() == 240, "Limite de 240 quadros é aplicado")
	var animation := three_frames()
	animation.set_loop(false)
	animation.mark_saved()
	var player := Playback.new()
	stage.add_child(player)
	player.set_process(false)
	player.bind(animation)
	player.start()
	check(player.playing and player.displayed_frame_id == animation.frames[0].id, "Preview começa no quadro selecionado")
	player.advance(0.099)
	check(player.displayed_frame_id == animation.frames[0].id, "Primeiro quadro permanece até completar 1/FPS")
	player.advance(0.001)
	check(player.displayed_frame_id == animation.frames[1].id, "Relógio avança exatamente na primeira fronteira")
	player.advance(0.199)
	check(player.displayed_frame_id == animation.frames[1].id, "Quadro de duração dupla permanece duas exposições")
	player.advance(0.001)
	check(player.displayed_frame_id == animation.frames[2].id, "Relógio avança para terceiro após duração dupla")
	player.advance(0.299)
	check(player.playing, "Último quadro mantém sua duração completa")
	player.advance(0.001)
	check(not player.playing and animation.active_frame_id == animation.frames[0].id, "Sem loop termina e preserva seleção de edição")
	animation.set_loop(true)
	animation.mark_saved()
	player.start()
	player.advance(0.6)
	check(player.playing and player.displayed_frame_id == animation.frames[0].id, "Loop retorna ao primeiro quadro após ciclo completo")
	player.advance(600.2)
	check(player.displayed_frame_id == animation.frames[1].id, "Atraso grande usa tempo acumulado sem perder duração")
	animation.select_frame(animation.frames[1].id)
	player.stop()
	player.start()
	check(player.displayed_frame_id == animation.frames[1].id, "Preview pode começar no meio da timeline")
	player.advance(0.2)
	check(player.displayed_frame_id == animation.frames[2].id, "Início no meio respeita tempo restante")
	player.stop()
	check(not animation.is_modified(), "Reprodução e parada não editam o documento")
	player.queue_free()

	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	await process_frame
	animation.select_frame(animation.frames[1].id)
	animation.mark_saved()
	app.install_document(animation, "")
	app.canvas.actual_size()
	app.playback.set_process(false)
	var timeline = app.timeline
	check(timeline.listing.item_count == 3 and timeline.listing.selected == 1, "Timeline apresenta ordem e seleção de quadros")
	var original: PackedByteArray = animation.composite_image().get_data()
	timeline.onion_input.button_pressed = true
	timeline.onion_opacity.value = 50
	check(app.canvas.onion_enabled and is_equal_approx(app.canvas.onion_opacity, 0.5), "Controles ligam onion skin com opacidade ajustável")
	check(animation.composite_image().get_data() == original and not animation.is_modified(), "Onion skin não muda pixels nem estado salvo")
	if DisplayServer.get_name() != "headless":
		var onion_image: Image = await rendered()
		var previous := viewport_pixel(onion_image, Vector2(40, 60))
		var following := viewport_pixel(onion_image, Vector2(160, 60))
		check(previous.r > previous.b + 0.1, "Quadro anterior preto é colorizado vermelho na tela")
		check(following.b > following.r + 0.1, "Quadro seguinte preto é colorizado azul na tela")
		timeline.onion_opacity.value = 0
		var no_onion: Image = await rendered()
		check(absf(viewport_pixel(no_onion, Vector2(40, 60)).r - viewport_pixel(no_onion, Vector2(40, 60)).b) < 0.1, "Opacidade zero remove a referência visual")
		timeline.onion_opacity.value = 50
	await capture("m4-onion.png")
	app.toggle_preview()
	check(app.playback.playing and not app.canvas.editing_enabled and not app.layer_panel.editing_enabled, "Preview bloqueia edição e controles de camada")
	check(timeline.add_button.disabled and not timeline.play_button.disabled, "Controles de edição ficam indisponíveis e Parar permanece acessível")
	var state: int = animation.state_id
	gesture(Vector2(20, 20), Vector2(100, 20))
	app.undo()
	app.layer_panel.add_button.pressed.emit()
	check(animation.state_id == state and animation.composite_image().get_data() == original, "Traço, undo e camada não editam durante preview")
	app.playback.advance(0.2)
	check(app.canvas.preview_frame_id == animation.frames[2].id, "Preview atualiza quadro exibido na tela")
	check(animation.active_frame_id == animation.frames[1].id, "Preview não troca seleção de edição")
	await capture("m4-preview.png")
	timeline.listing.item_selected.emit(0)
	check(not app.playback.playing and app.canvas.editing_enabled and animation.active_frame_id == animation.frames[0].id, "Selecionar quadro encerra preview e volta à edição")
	timeline.duplicate_button.pressed.emit()
	check(animation.frames.size() == 4 and animation.active_frame_id == animation.frames[1].id, "Botão Duplicar insere quadro na timeline")
	app.undo()
	check(animation.frames.size() == 3, "Undo da interface desfaz duplicação inteira")
	timeline.listing.item_selected.emit(1)
	timeline.duration_input.value = 4
	timeline.fps_input.value = 20
	check(animation.active_frame().duration_ticks == 4 and animation.fps == 20, "Controles ajustam duração e FPS persistentes")
	app.undo()
	app.undo()
	check(animation.fps == 10 and animation.frames[1].duration_ticks == 2, "Undo restaura duração e FPS")
	animation.mark_saved()
	app.toggle_preview()
	app.files.choose("export")
	check(not app.playback.playing and app.files.file_dialog.visible, "Abrir ação de arquivo para preview antes do seletor")
	app.files.file_dialog.hide()
	app.files.file_dialog.canceled.emit()
	var png := ProjectSettings.globalize_path(temp_dir.path_join("Current.png"))
	check(app.files.export_to(png), "PNG do quadro pode ser exportado com onion habilitado")
	var output := Image.new()
	output.load(png)
	output.convert(Image.FORMAT_RGBA8)
	check(output.get_data() == animation.composite_image().get_data(), "PNG do quadro exclui onion skin")
	var path := ProjectSettings.globalize_path(temp_dir.path_join("Sequence"))
	var result := Sequence.export_sequence(animation, path)
	check(not result.has("error") and result.get("frames") == 3, "Sequência PNG completa é exportada")
	var sequence: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path.path_join("sequence.json")))
	check(sequence.fps == 10 and sequence.frames.size() == 3 and sequence.width == 256 and sequence.height == 128, "Manifesto inclui FPS, dimensões e todos os quadros")
	var restored_ticks := 0
	var sequence_matches := true
	for index in range(sequence.frames.size()):
		var spec: Dictionary = sequence.frames[index]
		var frame: Resource = animation.frames[index]
		sequence_matches = sequence_matches and spec.file == "frame_%04d.png" % (index + 1) and spec.frame_id == frame.id
		output = Image.new()
		output.load(path.path_join(spec.file))
		output.convert(Image.FORMAT_RGBA8)
		sequence_matches = sequence_matches and output.get_size() == animation.dimensions and output.get_data() == animation.composite_image(frame.id).get_data()
		sequence_matches = sequence_matches and spec.duration_ticks == frame.duration_ticks and is_equal_approx(spec.duration_seconds, float(frame.duration_ticks) / animation.fps)
		for tick in range(int(spec.duration_ticks)):
			sequence_matches = sequence_matches and animation.frame_at_tick(restored_ticks).id == frame.id
			restored_ticks += 1
	check(sequence_matches and restored_ticks == animation.total_ticks(), "Sequência reconstruída coincide com pixels, ordem e exposições da reprodução")
	check(output.get_pixel(40, 60).a == 0 and output.get_pixel(160, 60).a > 0, "Sequência também exclui ghosts de quadros vizinhos")
	check(Sequence.export_sequence(animation, path).has("needs_overwrite"), "Destino existente exige confirmação")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(path.path_join("frame_0001.png"))
	var calls := [0]
	var failing_writer := func(image: Image, destination: String) -> Error:
		calls[0] += 1
		if calls[0] == 2:
			return ERR_FILE_CANT_WRITE
		return image.save_png(destination)
	result = Sequence.export_sequence(animation, path, true, failing_writer)
	check(result.has("error") and "quadro 2" in result.error, "Falha intermediária identifica quadro que não foi gravado")
	check(FileAccess.get_file_as_bytes(path.path_join("frame_0001.png")) == before, "Falha parcial preserva sequência anterior")
	var partials := false
	for directory in DirAccess.get_directories_at(temp_dir):
		partials = partials or ".tmp-" in directory
	check(not partials, "Falha parcial remove staging incompleto")
	result = Sequence.export_sequence(animation, path, true)
	check(not result.has("error") and not result.has("warning"), "Substituição confirmada publica sequência completa")
	var foreign := ProjectSettings.globalize_path(temp_dir.path_join("Foreign"))
	DirAccess.make_dir_absolute(foreign)
	var unrelated := FileAccess.open(foreign.path_join("keep.txt"), FileAccess.WRITE)
	unrelated.store_string("keep")
	unrelated.close()
	check(Sequence.export_sequence(animation, foreign, true).has("error") and FileAccess.get_file_as_string(foreign.path_join("keep.txt")) == "keep", "Pasta com arquivos externos não é apagada")
	check(Sequence.export_sequence(animation, temp_dir.path_join("missing/seq")).has("error"), "Pasta pai ausente retorna erro sem exportação parcial")
	check(not app.files.sequence_to(path) and app.files.overwrite_sequence_dialog.visible, "Interface informa confirmação de substituição da sequência")
	await capture("m4-overwrite-sequence.png", true)
	app.files.overwrite_sequence_dialog.canceled.emit()
	app.files.overwrite_sequence_dialog.hide()
	check(FileAccess.get_file_as_bytes(path.path_join("frame_0001.png")) == before, "Cancelar substituição mantém sequência")
	app.files.choose_sequence()
	app.files.file_dialog.dir_selected.emit(ProjectSettings.globalize_path(temp_dir))
	check(app.files.sequence_dialog.visible, "Seletor de pasta abre nome da sequência")
	app.files.sequence_name.text = "UI Sequence"
	app.files.sequence_dialog.confirmed.emit()
	check(FileAccess.file_exists(temp_dir.path_join("UI Sequence/sequence.json")), "Confirmação da interface exporta sequência numerada")
	app.files.sequence_to(temp_dir.path_join("absent/sequence"))
	check(app.files.error_dialog.visible and app.canvas.document == animation, "Falha de exportação é mostrada sem perder documento")
	app.files.error_dialog.hide()
	# Exercise the real monotonic clock independently of deterministic advance tests.
	app.playback.set_process(true)
	animation.select_frame(animation.frames[0].id)
	animation.set_fps(30)
	animation.set_loop(false)
	app.toggle_preview()
	var until_usec := Time.get_ticks_usec() + 80000
	while Time.get_ticks_usec() < until_usec:
		await process_frame
	check(not app.playback.playing or app.playback.displayed_frame_id != animation.frames[0].id, "Relógio real avança preview durante processamento do Godot")
	app.stop_preview()
	animation.set_fps(10)
	animation.set_loop(true)
	animation.select_frame(animation.frames[1].id)
	app.canvas.fit_document()
	await capture("m4-editor.png")
	await resize_window(Vector2i(960, 640))
	app.canvas.fit_document()
	check(app.canvas.size.x >= 480 and app.canvas.size.y >= 400, "Timeline mantém área de desenho útil em 960×640")
	await capture("m4-minimum.png")
	print("RESULT M4: %d checks, %d failures" % [checks, failures])
	app.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
