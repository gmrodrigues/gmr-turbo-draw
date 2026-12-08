extends "res://tests/m2_test.gd"

func practice_stroke(guide: Node, plane: String) -> void:
	var view: Control = guide.practice
	view._set_ctrl(plane == "sketch")
	view._set_plane_modifier(plane == "paint", false)
	view._set_plane_modifier(plane == "shadow", true)
	view._set_relief_shortcut(plane == "height")
	view._start_stroke(Vector2(100, 100))
	view.stroke.add_point(Vector2(180, 100), 0.5, true)
	view.stroke_has_samples = true
	view.finish_stroke()
	view._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)

func run() -> void:
	await resize_window(Vector2i(960, 640))
	app = load("res://scenes/main.tscn").instantiate()
	stage.add_child(app)
	await process_frame
	var original := fresh()
	paint(original, Vector2(20, 20), Vector2(40, 20))
	app.install_document(original, "/tmp/original.tdraw")
	var state: int = original.state_id
	var guide: Node = app.help_guide
	guide.show_guide()
	await process_frame
	guide.guide.position = stage.position + (stage.size - guide.guide.size) / 2
	check(guide.guide.size.x <= 960 and guide.guide.size.y <= 600, "Guia cabe na janela mínima")
	check(guide.guide.visible, "Ajuda abre guia básico")
	var text: RichTextLabel = guide.guide.find_children("*", "RichTextLabel", true, false)[0]
	check("Glauber Machado Rodrigues, 2026" in text.text and "Eduardo e Guilherme" in text.text, "Guia inclui autor, ano e dedicação aos filhos")
	check("Ctrl" in text.text and "Alt" in text.text and "Shift" in text.text and "Tab" in text.text, "Guia ensina todos os modificadores")
	await capture("guide/basic.png", true)
	guide.guide.hide()
	key(KEY_F1)
	await process_frame
	check(guide.guide.visible, "F1 reabre ajuda")
	guide.start_tutorial()
	await process_frame
	guide.tutorial.position = stage.position + (stage.size - guide.tutorial.size) / 2
	check(guide.tutorial.size.x <= 960 and guide.tutorial.size.y <= 600, "Tutorial cabe na janela mínima")
	check(guide.tutorial.visible and guide.practice.document != original, "Tutorial abre folha independente do documento")
	check(guide.step == 0 and guide.next_button.disabled, "Tutorial começa no esboço e exige prática")
	guide.advance()
	check(guide.step == 0, "Não avança sem fazer exercício")
	practice_stroke(guide, "line")
	check(guide.next_button.disabled, "Modo errado não libera etapa de esboço")
	for plane in ["sketch", "line", "paint", "shadow", "height"]:
		if plane == "height":
			check(guide.practice_document.active_frame().lighting.has_visible_lights()
				and guide.practice._visible_light_handles().is_empty(), "Etapa final prepara as luzes da folha de treino")
			guide.practice.set_normals_shortcut(true)
			check(guide.practice._visible_light_handles().size() == 1, "Etapa permite ver e mover o controle de luz")
		practice_stroke(guide, plane)
		check(not guide.next_button.disabled, "Gesto correto libera etapa: " + plane)
		if plane == "paint":
			await capture("guide/tutorial.png", true)
		guide.advance()
		await process_frame
	check(not guide.tutorial.visible and guide.guide.visible, "Conclusão retorna ao guia")
	check(app.canvas.document == original and original.state_id == state and app.files.document_path == "/tmp/original.tdraw", "Tutorial preserva desenho, histórico e caminho do projeto")
	guide.start_tutorial()
	check(guide.step == 0 and guide.next_button.disabled and guide.practice.document.undo_stack.is_empty(), "Reiniciar tutorial cria treino vazio")
	guide._close_tutorial()
	check(not guide.tutorial.visible and app.canvas.document == original, "Sair do tutorial preserva documento original")
	print("RESULT GUIDE: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
