extends "res://tests/m2_test.gd"

const Store = preload("res://scripts/io/project_store.gd")
const Images = preload("res://scripts/io/image_io.gd")
var temp_dir := "user://m3-tests"

func archive(path: String, manifest: Variant, blocks: Dictionary = {}) -> void:
	var writer := ZIPPacker.new()
	assert(writer.open(path) == OK)
	assert(Store._put(writer, "manifest.json", JSON.stringify(manifest).to_utf8_buffer()) == OK)
	for name in blocks:
		assert(Store._put(writer, name, blocks[name]) == OK)
	assert(writer.close() == OK)

func valid_manifest() -> Dictionary:
	return {"format": Store.FORMAT, "version": 1, "width": 70, "height": 71, "active_layer_id": 1,
		"layers": [{"id": 1, "name": "Camada 1", "visible": true, "opacity": 1.0, "tiles": []}]}

func documents_equal(left: Resource, right: Resource) -> bool:
	if left.dimensions != right.dimensions or left.layers.size() != right.layers.size() or left.active_layer_id != right.active_layer_id:
		return false
	for index in range(left.layers.size()):
		var a: Resource = left.layers[index]
		var b: Resource = right.layers[index]
		if a.id != b.id or a.name != b.name or a.visible != b.visible or not is_equal_approx(a.opacity, b.opacity) or a.tiles.size() != b.tiles.size():
			return false
		for key in a.tiles:
			if not b.tiles.has(key) or a.tiles[key].get_data() != b.tiles[key].get_data():
				return false
	return true

func cancel_unsaved() -> void:
	app.files.unsaved_dialog.canceled.emit()
	app.files.unsaved_dialog.hide()

func discard_unsaved() -> void:
	app.files.unsaved_dialog.custom_action.emit("discard")

func dismiss_error() -> void:
	app.files.error_dialog.hide()

func run() -> void:
	Input.use_accumulated_input = false
	await resize_window(Vector2i(1280, 800))
	temp_dir = "user://m3-tests-%d" % Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(temp_dir))
	var document := fresh(70, 71)
	var bottom: Resource = document.active_layer()
	check(document.layers.size() == 1 and not document.delete_layer(), "Documento sempre conserva a última camada")
	check(not document.is_modified(), "Documento novo começa sem alteração")
	paint(document, Vector2(10, 20), Vector2(66, 20), Color.RED, 12)
	check(document.is_modified(), "Traço marca documento alterado")
	document.mark_saved()
	check(not document.is_modified(), "Salvar marca estado como limpo")
	var top: Resource = document.add_layer("Tinta azul")
	paint(document, Vector2(10, 20), Vector2(66, 20), Color.BLUE, 12, 0.5)
	check(same_color(document.get_pixel(Vector2i(30, 20)), Color(0.5, 0, 0.5, 1)), "Composição respeita ordem e alfa das camadas")
	check(same_color(document.layer_pixel(bottom, Vector2i(30, 20)), Color.RED), "Pincel afeta somente camada ativa")
	var blue_data: PackedByteArray = top.tiles[Vector2i.ZERO].get_data()
	paint(document, Vector2(30, 20), Vector2(30, 20), Color.WHITE, 10, 1, true)
	check(same_color(document.get_pixel(Vector2i(30, 20)), Color.RED), "Borracha na camada superior revela a inferior")
	check(document.layer_pixel(bottom, Vector2i(30, 20)).a == 1, "Borracha não destrói camada inferior")
	document.undo()
	check(top.tiles[Vector2i.ZERO].get_data() == blue_data, "Desfazer restaura apenas os pixels da camada alvo")
	document.set_layer_visible(false)
	check(same_color(document.get_pixel(Vector2i(30, 20)), Color.RED), "Ocultar retira camada da composição")
	check(top.tiles[Vector2i.ZERO].get_data() == blue_data, "Ocultar preserva pixels")
	var history_count: int = document.undo_stack.size()
	paint(document, Vector2(30, 20), Vector2(30, 20), Color.GREEN)
	check(document.undo_stack.size() == history_count and top.tiles[Vector2i.ZERO].get_data() == blue_data, "Desenho em camada oculta é bloqueado sem histórico")
	document.undo()
	check(top.visible, "Desfazer visibilidade restaura camada")
	document.set_layer_opacity(0.5)
	check(same_color(document.get_pixel(Vector2i(30, 20)), Color(0.75, 0, 0.25, 1)), "Opacidade da camada modula composição")
	check(top.tiles[Vector2i.ZERO].get_data() == blue_data, "Opacidade não modifica pixels originais")
	document.undo()
	check(is_equal_approx(top.opacity, 1.0), "Opacidade participa do histórico")
	document.move_layer(-1)
	check(document.layers[0] == top and same_color(document.get_pixel(Vector2i(30, 20)), Color.RED), "Reordenar muda resultado da composição")
	document.undo()
	check(document.layers[1] == top, "Desfazer restaura ordem")
	check(document.rename_layer("  Linha / ação  ") and top.name == "Linha / ação", "Renomear aceita Unicode e remove espaços externos")
	check(not document.rename_layer("   "), "Nome vazio é recusado")
	document.undo()
	check(top.name == "Tinta azul", "Nome anterior restaurado pelo histórico")
	document.redo()
	check(top.name == "Linha / ação", "Refazer restaura novo nome")
	check(document.delete_layer() and document.active_layer() == bottom, "Excluir seleciona uma camada remanescente")
	document.undo()
	check(document.active_layer() == top and top.tiles[Vector2i.ZERO].get_data() == blue_data, "Desfazer exclusão restaura camada e pixels")
	var transient: Resource = document.add_layer("Terceira")
	paint(document, Vector2(20, 40), Vector2(30, 40), Color.GREEN)
	document.select_layer(bottom.id)
	document.undo()
	check(transient.tiles.is_empty() and not bottom.tiles.is_empty(), "Undo de traço usa ID original mesmo com outra camada selecionada")
	document.undo()
	check(document.find_layer(transient.id) == null, "Desfazer criação remove a camada")
	document.redo()
	document.redo()
	check(not document.find_layer(transient.id).tiles.is_empty(), "Refazer criação e traço preserva identidade e pixels")
	document.mark_saved()
	document.rename_layer("Mudança")
	document.undo()
	check(not document.is_modified(), "Undo até estado salvo remove marca de alteração")
	document.redo()
	check(document.is_modified(), "Redo após estado salvo recoloca marca de alteração")
	# Save hidden content, partial edge tiles, nontrivial order and active selection.
	document.select_layer(top.id)
	document.set_layer_visible(false)
	document.set_layer_opacity(0.37)
	document.select_layer(bottom.id)
	paint(document, Vector2(66, 68), Vector2(69, 70), Color(0.2, 0.7, 0.4, 0.8), 8)
	var project_path := ProjectSettings.globalize_path(temp_dir.path_join("Round trip.tdraw"))
	var saved := Store.save_project(document, project_path)
	check(saved.is_empty(), "Projeto .tdraw é gravado com sucesso: " + saved)
	var loaded := Store.read_project(project_path)
	check(not loaded.has("error"), "Projeto salvo é reaberto: " + str(loaded.get("error", "")))
	if loaded.has("error"):
		quit(1)
		return
	check(documents_equal(document, loaded.document), "Ida e volta preserva dimensões, ordem, nomes, IDs, visibilidade, opacidade, camada ativa e pixels")
	check(loaded.document.undo_stack.is_empty() and not loaded.document.is_modified(), "Projeto aberto começa limpo sem histórico de sessão")
	check(loaded.document.next_layer_id > transient.id, "Novos IDs não colidem após reabrir")
	var previous_bytes := FileAccess.get_file_as_bytes(project_path)
	var old_name: String = document.layers[0].name
	document.layers[0].name = ""
	check(not Store.save_project(document, project_path).is_empty(), "Falha de verificação não publica gravação inválida")
	check(FileAccess.get_file_as_bytes(project_path) == previous_bytes, "Falha de verificação preserva arquivo anterior no mesmo caminho")
	document.layers[0].name = old_name
	check(not Store.save_project(document, temp_dir.path_join("missing/sub/project.tdraw")).is_empty(), "Pasta inexistente retorna falha de gravação")
	check(FileAccess.get_file_as_bytes(project_path) == previous_bytes, "Falha em outro destino preserva arquivo existente")
	var directory_path := ProjectSettings.globalize_path(temp_dir.path_join("existing-folder"))
	DirAccess.make_dir_recursive_absolute(directory_path)
	check(not Store.save_project(document, directory_path).is_empty() and DirAccess.dir_exists_absolute(directory_path), "Falha no rename preserva diretório e remove temporário")
	var png_path := ProjectSettings.globalize_path(temp_dir.path_join("Composite.png"))
	check(Images.export_png(document, png_path).is_empty(), "Composição exportada como PNG")
	var png := Image.new()
	check(png.load(png_path) == OK and png.get_size() == document.dimensions, "PNG reaberto tem dimensões exatas")
	png.convert(Image.FORMAT_RGBA8)
	check(png.get_data() == document.composite_image().get_data(), "PNG exportado coincide pixel a pixel com composição")
	check(png.get_pixel(69, 0).a == 0 and same_color(png.get_pixel(30, 20), Color.RED), "Exportação conserva transparência e ignora camada oculta")
	var input_png := Image.create(80, 90, false, Image.FORMAT_RGBA8)
	input_png.set_pixel(69, 70, Color(0.3, 0.4, 0.5, 0.6))
	input_png.set_pixel(79, 89, Color.WHITE)
	var input_path := ProjectSettings.globalize_path(temp_dir.path_join("Referência.png"))
	input_png.save_png(input_path)
	var imported := Images.read_png_layer(input_path, document.dimensions)
	check(not imported.has("error"), "PNG maior que documento pode ser importado")
	var imported_layer: Resource = document.add_layer(imported.name, imported.tiles)
	check(imported_layer.name == "Referência" and same_color(document.layer_pixel(imported_layer, Vector2i(69, 70)), Color(0.3, 0.4, 0.5, 0.6)), "Importação conserva nome, cor e alfa no canto superior esquerdo")
	check(document.dimensions == Vector2i(70, 71) and document.layer_pixel(imported_layer, Vector2i(79, 89)).a == 0, "Importação recorta excesso sem alterar dimensões")
	document.undo()
	check(document.find_layer(imported_layer.id) == null, "Importação é uma operação de desfazer")
	document.redo()
	check(document.find_layer(imported_layer.id) != null, "Refazer restaura camada importada")
	check(Images.read_png_layer(temp_dir.path_join("missing.png"), document.dimensions).has("error"), "PNG ausente retorna erro")
	check(not Images.export_png(document, temp_dir.path_join("missing/export.png")).is_empty(), "Exportação em pasta ausente retorna erro")
	var one_layer := fresh()
	paint(one_layer, Vector2(10, 10), Vector2(20, 10))
	one_layer.add_layer()
	one_layer.delete_layer()
	check(not one_layer.delete_layer() and one_layer.get_pixel(Vector2i(10, 10)).a > 0, "Última camada com desenho não pode ser excluída")
	var maximum_layers := fresh()
	for i in range(Document.MAX_LAYERS - 1):
		maximum_layers.add_layer()
	check(maximum_layers.add_layer() == null and maximum_layers.layers.size() == 128, "Limite de 128 camadas é aplicado sem perder conteúdo")
	var broken_path := temp_dir.path_join("invalid.tdraw")
	var invalid := valid_manifest()
	invalid.version = 99
	archive(broken_path, invalid)
	check(Store.read_project(broken_path).has("error"), "Versão desconhecida é recusada")
	for field in ["width", "height"]:
		for value in [0, -1, 8193, 1.5, "70", null]:
			invalid = valid_manifest()
			invalid[field] = value
			archive(broken_path, invalid)
			check(Store.read_project(broken_path).has("error"), "Recusa dimensão inválida %s=%s" % [field, str(value)])
	for field in ["id", "name", "visible", "opacity", "tiles"]:
		invalid = valid_manifest()
		invalid.layers[0][field] = null
		archive(broken_path, invalid)
		check(Store.read_project(broken_path).has("error"), "Recusa metadado de camada inválido: " + field)
	invalid = valid_manifest()
	invalid.layers = []
	archive(broken_path, invalid)
	check(Store.read_project(broken_path).has("error"), "Recusa projeto sem camadas")
	invalid = valid_manifest()
	invalid.active_layer_id = 99
	archive(broken_path, invalid)
	check(Store.read_project(broken_path).has("error"), "Recusa camada ativa inexistente")
	invalid = valid_manifest()
	invalid.layers.append(invalid.layers[0].duplicate(true))
	archive(broken_path, invalid)
	check(Store.read_project(broken_path).has("error"), "Recusa IDs de camada duplicados")
	invalid = valid_manifest()
	invalid.layers[0].tiles = [{"x": 0, "y": 0, "file": "../outside.png"}]
	archive(broken_path, invalid)
	check(Store.read_project(broken_path).has("error"), "Recusa caminho de bloco fora do formato")
	invalid.layers[0].tiles[0].file = "layers/1/0_0.png"
	archive(broken_path, invalid)
	check(Store.read_project(broken_path).has("error"), "Recusa bloco referenciado ausente")
	archive(broken_path, valid_manifest(), {"extra.txt": "content".to_utf8_buffer()})
	check(Store.read_project(broken_path).has("error"), "Recusa conteúdo extra não declarado")
	var corrupt := FileAccess.open(broken_path, FileAccess.WRITE)
	corrupt.store_string("not a ZIP")
	corrupt.close()
	check(Store.read_project(broken_path).has("error"), "Recusa arquivo truncado antes da leitura ZIP")
	check(Images.read_png_layer(broken_path, document.dimensions).has("error"), "Recusa PNG inválido antes de decodificar")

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
	app.pressure_input.select(0)
	app.pressure_input.item_selected.emit(0)
	gesture(Vector2(30, 30), Vector2(300, 30))
	var current: Resource = canvas.document
	var panel = app.layer_panel
	panel.add_button.pressed.emit()
	check(current.layers.size() == 2 and panel.listing.item_count == 2, "Botão + cria camada e atualiza lista")
	panel.name_input.text = "Contorno"
	panel.name_input.text_submitted.emit("Contorno")
	check(current.active_layer().name == "Contorno", "Nome da camada é editável no painel")
	app.color_button.color = Color("e39a27")
	app.color_button.color_changed.emit(app.color_button.color)
	gesture(Vector2(30, 60), Vector2(300, 60))
	panel.visible_input.button_pressed = false
	check(not current.active_layer().visible and "bloqueado" in panel.hint.text, "Painel avisa que camada oculta não recebe desenho")
	var current_history: int = current.undo_stack.size()
	gesture(Vector2(30, 90), Vector2(300, 90))
	check(current.undo_stack.size() == current_history, "Eventos de desenho em camada oculta não alteram histórico")
	panel.visible_input.button_pressed = true
	panel.opacity_input.value = 50
	check(is_equal_approx(current.active_layer().opacity, 0.5), "Controle da camada ajusta opacidade")
	panel.down_button.pressed.emit()
	check(current.layers[0].name == "Contorno", "Botão para baixo reordena camada")
	panel.up_button.pressed.emit()
	check(current.layers[1].name == "Contorno", "Botão para cima reordena camada")
	check("*" in app.document_info.text, "Documento alterado aparece com asterisco")
	app.show_new_document()
	check(app.files.unsaved_dialog.visible and not app.new_dialog.visible, "Novo documento solicita decisão antes de substituir desenho")
	await capture("m3-unsaved.png", true)
	cancel_unsaved()
	check(canvas.document == current and current.is_modified(), "Cancelar preserva documento e alteração")
	await key(KEY_S, true)
	check(app.files.file_dialog.visible and app.files.purpose == "save", "Ctrl+S abre seletor para projeto sem caminho")
	app.files.file_dialog.canceled.emit()
	app.files.file_dialog.hide()
	check(canvas.document == current and current.is_modified(), "Cancelar seletor não salva nem perde desenho")
	var ui_path := ProjectSettings.globalize_path(temp_dir.path_join("UI project.tdraw"))
	app.files.choose("save")
	app.files.file_dialog.current_path = ui_path
	await process_frame
	app.files.file_dialog.get_ok_button().pressed.emit()
	await process_frame
	while not app.files.project_job.is_empty():
		await process_frame
	check(FileAccess.file_exists(ui_path) and not current.is_modified(), "Confirmação no seletor salva projeto e limpa a marca de alteração")
	check(app.files.document_path == ui_path and not "*" in app.document_info.text, "Caminho e título atualizados após salvar")
	gesture(Vector2(30, 120), Vector2(300, 120))
	var before_failure: Resource = canvas.document
	check(not app.files.save_to(temp_dir.path_join("absent/project.tdraw")) and app.files.error_dialog.visible, "Falha de gravação apresenta erro")
	check(canvas.document == before_failure and current.is_modified() and app.files.document_path == ui_path, "Falha de gravação preserva documento, caminho e estado alterado")
	dismiss_error()
	check(not app.files.open_from(broken_path) and app.files.error_dialog.visible and canvas.document == current, "Arquivo inválido exibe erro sem substituir documento")
	dismiss_error()
	check(not app.files.import_from(broken_path) and app.files.error_dialog.visible and canvas.document == current, "Importação inválida exibe erro sem alterar desenho")
	dismiss_error()
	check(not app.files.export_to(temp_dir.path_join("absent/output.png")) and app.files.error_dialog.visible and canvas.document == current, "Erro de exportação mantém documento atual")
	dismiss_error()
	var ui_png := ProjectSettings.globalize_path(temp_dir.path_join("UI export.png"))
	app.files.choose("export")
	app.files.file_dialog.current_path = ui_png
	await process_frame
	app.files.file_dialog.get_ok_button().pressed.emit()
	await process_frame
	check(FileAccess.file_exists(ui_png), "Seletor de exportação grava PNG no caminho escolhido")
	var png_before := FileAccess.get_file_as_bytes(ui_png)
	app.files.choose("export")
	app.files.file_dialog.current_path = ui_png
	await process_frame
	app.files.file_dialog.get_ok_button().pressed.emit()
	await process_frame
	var overwrite: ConfirmationDialog
	for window in app.files.file_dialog.find_children("*", "ConfirmationDialog", true, false):
		if window.visible:
			overwrite = window
	check(overwrite != null and FileAccess.get_file_as_bytes(ui_png) == png_before, "Arquivo PNG existente exige confirmação antes da escrita")
	await capture("m3-overwrite.png", true)
	if overwrite != null:
		overwrite.canceled.emit()
		overwrite.hide()
	app.files.file_dialog.canceled.emit()
	app.files.file_dialog.hide()
	check(FileAccess.get_file_as_bytes(ui_png) == png_before, "Cancelar sobrescrita preserva PNG anterior")
	app.files.open_from(project_path)
	check(app.files.unsaved_dialog.visible and canvas.document == current, "Abrir projeto válido pede decisão antes de trocar documento alterado")
	cancel_unsaved()
	check(canvas.document == current, "Cancelar abertura mantém documento")
	app.files.open_from(project_path)
	app.files.unsaved_dialog.confirmed.emit()
	while not app.files.project_job.is_empty():
		await process_frame
	check(canvas.document != current and not canvas.document.is_modified(), "Salvar antes de abrir executa troca somente após sucesso")
	var original_saved := Store.read_project(ui_path)
	check(documents_equal(current, original_saved.document), "Salvar antes de abrir persiste todas as alterações anteriores")
	app.files.open_from(ui_path)
	check(canvas.document.dimensions == Vector2i(512, 384) and canvas.document.layers.size() == 2, "Abrir sem alterações restaura projeto editável")
	var reopened: Resource = canvas.document
	gesture(Vector2(30, 150), Vector2(300, 150))
	app.show_new_document()
	discard_unsaved()
	check(app.new_dialog.visible and canvas.document == reopened, "Descartar libera diálogo de novo documento")
	app.new_dialog.hide()
	var quit_calls := [0]
	app.files.quit_callback = func(): quit_calls[0] += 1
	app.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(app.files.unsaved_dialog.visible and quit_calls[0] == 0, "Fechar janela solicita decisão para documento alterado")
	cancel_unsaved()
	check(quit_calls[0] == 0 and canvas.document == reopened, "Cancelar fechamento mantém janela e documento")
	app.files.request_quit()
	discard_unsaved()
	check(quit_calls[0] == 1, "Descartar permite continuar fechamento")
	# Save-as cancellation and failure must not execute a pending destructive action.
	var unsaved: Resource = fresh(128, 128)
	app.install_document(unsaved, "")
	paint(unsaved, Vector2(20, 20), Vector2(90, 20), Color.RED)
	app.show_new_document()
	app.files.unsaved_dialog.confirmed.emit()
	check(app.files.file_dialog.visible and app.files.purpose == "save", "Salvar antes de novo documento pede caminho quando necessário")
	app.files.file_dialog.canceled.emit()
	app.files.file_dialog.hide()
	check(canvas.document == unsaved and unsaved.is_modified() and not app.new_dialog.visible, "Cancelar Salvar como impede substituição pendente")
	app.show_new_document()
	app.files.unsaved_dialog.confirmed.emit()
	app.files.file_dialog.hide()
	app.files.save_to(temp_dir.path_join("absent/cannot-save.tdraw"))
	check(canvas.document == unsaved and not app.new_dialog.visible, "Falhar ao salvar impede substituição pendente")
	dismiss_error()
	var large := fresh(2048, 2048)
	var block := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	block.fill(Color.DARK_GREEN)
	for y in range(32):
		for x in range(32):
			large.tiles[Vector2i(x, y)] = block
	app.install_document(large, "")
	var protected_bytes := FileAccess.get_file_as_bytes(project_path)
	app.files.save_interactive(project_path)
	check(app.files.project_dialog.visible and not app.files.project_job.is_empty(),
		"Gravação grande cede um quadro e apresenta progresso")
	app.files.project_dialog.confirmed.emit()
	while not app.files.project_job.is_empty():
		await process_frame
	check(canvas.document == large and FileAccess.get_file_as_bytes(project_path) == protected_bytes,
		"Cancelar gravação em andamento preserva documento e arquivo anterior")
	# Return to a representative layered document for visual QA.

	app.install_document(reopened, ui_path)
	var original_layers: int = reopened.layers.size()
	app.files.choose("import")
	app.files.file_dialog.current_path = input_path
	await process_frame
	app.files.file_dialog.get_ok_button().pressed.emit()
	await process_frame
	check(reopened.layers.size() == original_layers + 1 and reopened.active_layer().name == "Referência", "Seletor de importação adiciona PNG como camada ativa")
	check(same_color(reopened.layer_pixel(reopened.active_layer(), Vector2i(69, 70)), Color(0.3, 0.4, 0.5, 0.6)), "Importação pela interface preserva pixels")
	app.undo()
	check(reopened.layers.size() == original_layers, "Undo pela interface remove importação inteira")
	app.redo()
	check(reopened.layers.size() == original_layers + 1, "Redo pela interface restaura importação inteira")
	app.undo()
	panel.listing.item_selected.emit(panel.listing.item_count - 1)
	check(reopened.active_layer_id == reopened.layers[0].id, "Seleção na lista usa ordem inversa do modelo")
	panel.listing.item_selected.emit(0)
	check(reopened.active_layer_id == reopened.layers[-1].id, "Selecionar topo ativa camada superior")
	canvas.fit_document()
	await capture("m3-editor.png")
	await resize_window(Vector2i(960, 640))
	await process_frame
	await process_frame
	canvas.fit_document()
	check(canvas.size.x >= 480 and canvas.size.y >= 400, "Interface com camadas mantém área útil em 960×640")
	await capture("m3-minimum.png")
	print("RESULT M3: %d checks, %d failures" % [checks, failures])
	app.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
