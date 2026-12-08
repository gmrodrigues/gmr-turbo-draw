extends Node

const Canvas = preload("res://scripts/ui/canvas_view.gd")
const Document = preload("res://scripts/model/drawing_document.gd")
const Lighting = preload("res://scripts/model/drawing_lighting.gd")
const STEPS := [
	["1 de 5 · Esboço", "Segure Ctrl e desenhe uma forma na folha de treino. Solte Ctrl ao terminar.\n\nO esboço é uma referência separada. Ele aparece em azul na camada atual e não entra na exportação.", "sketch", Color("293b69")],
	["2 de 5 · Traço", "Sem Ctrl, Shift ou Tab, desenhe o contorno por cima do esboço.\n\nO traço é o destino padrão. Esc funciona como borracha temporária: solte para voltar ao pincel.", "line", Color("293b69")],
	["3 de 5 · Pintura", "Segure Shift e pinte dentro do contorno. A pintura fica por baixo do traço, mesmo quando feita depois.\n\nToque leve faz ponta fina; mais pressão amplia a área. Com mouse, reduza o tamanho para ter precisão.", "paint", Color("f5ad55")],
	["4 de 5 · Sombra e brilho", "Segure Tab e passe sobre parte da pintura. O tom escuro selecionado reduz o valor da cor abaixo.\n\nA sombra afeta somente a pintura, preservando traços, matiz e transparência. Um tom mais claro acrescenta brilho. Esc+Tab apaga só a máscara de sombra.", "shadow", Color("222222")],
	["5 de 5 · Iluminação e relevo", "Duas luzes já iluminam sua pintura. Segure Q e passe sobre ela para criar relevo com borda difusa. Use Esc+Q para apagar.\n\nAtive Caps Lock para ver as normais da camada e arraste o controle amarelo para mudar a direção da luz. Pressione Caps Lock novamente para comparar a pintura iluminada.", "height", Color.WHITE]
]
var editor: Control
var guide: AcceptDialog
var tutorial: ConfirmationDialog
var practice: Control
var practice_document: Resource
var heading: Label
var instructions: RichTextLabel
var feedback: RichTextLabel
var step := 0
var completed := false
var baseline_state := 0
var next_button: Button
var size_input: SpinBox
var tone_input: ColorPickerButton

func setup(host: Control) -> void:
	editor = host
	guide = AcceptDialog.new()
	guide.title = "Ajuda · Guia básico do Turbo Draw"
	guide.ok_button_text = "Fechar guia"
	guide.add_button("Fazer tutorial", false, "tutorial")
	guide.custom_action.connect(func(_action: StringName):
		guide.hide()
		start_tutorial())
	add_child(guide)
	var text := RichTextLabel.new()
	text.custom_minimum_size = Vector2(680, 390)
	text.bbcode_enabled = true
	text.text = """[font_size=24]Desenho e animação 2D[/font_size]
Glauber Machado Rodrigues, 2026
[i]Dedicado aos meus filhos Eduardo e Guilherme.[/i]

Comece em Novo documento, escolha largura e altura e desenhe com a caneta ou o mouse. Ajuste cor, tamanho, opacidade, borda difusa e pressão no painel esquerdo. A difusão começa em 0% no desenho e em 100% no relevo.

[b]Cada camada de cada quadro tem quatro subcamadas:[/b]
• [b]Ctrl · Esboço:[/b] referência entre a pintura e o traço da camada; azul na atual, laranja nas demais. Transparência padrão: 60% na atual e 50% nas outras. Ctrl exibe todos sem aumentar a opacidade. As duas opções de exibição começam marcadas. Não aparece no PNG final.
• [b]Sem modificador · Traço:[/b] desenho principal e contornos.
• [b]Shift · Pintura:[/b] sempre abaixo dos traços. Pressão leve permite traços finos; pressão alta cobre áreas maiores.
• [b]Tab · Sombra:[/b] máscara que modifica o valor da pintura abaixo diretamente para o valor do tom escolhido. Tom escuro sombreia; claro ilumina, preservando matiz e transparência.

[b]Q · Relevo:[/b] segure para pintar com borda difusa. Segure Esc+Q para apagar o relevo com a mesma borda.
[b]Caps Lock · Normais e luzes:[/b] sobrepõe as normais da camada a 50% e mostra os controles de luz no desenho. No painel Iluminação, adicione luzes e escolha as subcamadas que as recebem.
[b]Esc · Borracha temporária:[/b] apaga a subcamada em uso. Combine Ctrl+Esc, Shift+Esc ou Tab+Esc. Soltar os modificadores retorna ao traço; Ctrl tem prioridade sobre Tab e Shift.

[b]Espalhar:[/b] espalha a cor na direção do gesto, como um dedo. Tem controles próprios de tamanho, força e distância de arraste. No relevo ou nas normais, espalha a altura.
[b]Suavizar:[/b] dá um desfoque local na subcamada ativa ou no relevo. Ajuste tamanho, opacidade e borda no painel esquerdo.

[b]Alt · Conta-gotas:[/b] segure Alt e clique ou arraste sobre a arte para escolher sua cor. A lupa 4× aparece no painel superior direito. A paleta guarda a última cor e cores dominantes das subcamadas de pintura visíveis por k-means.

[b]A · Balde:[/b] segure e clique para preencher ou apagar uma região da subcamada em uso, respeitando a seleção. Soltar A restaura a ferramenta.

[b]S · Seleção:[/b] pinte para selecionar; volte ao círculo inicial e solte para fechar o interior. Dois toques usam a varinha mágica na subcamada ativa. Com S: 1 limpa, 2 seleciona tudo. A seleção limita a tinta, mas não sai no PNG nem é salva no projeto.

[b]Formas:[/b] escolha uma forma pelos botões e arraste. A barra inferior mostra suas opções: 1 proporção/ângulo, 2 centro, 3 preencher, 4 grade, 5 ímã. Pressione o número para alternar; Shift e Alt mantêm suas funções acima.

[b]Navegar:[/b] roda aproxima/afasta; botão do meio arrasta; F ajusta à janela; 0 mostra 100%.
[b]Animar:[/b] crie ou duplique quadros na timeline, ajuste duração/FPS, use onion skin e Espaço para reproduzir/parar.
[b]Salvar:[/b] Ctrl+S guarda o projeto editável .tdraw. Arquivo permite abrir, importar PNG e exportar PNG ou sequência. Z desfaz; X refaz, sem Ctrl.

O tutorial abre uma folha de treino separada, sem alterar o documento aberto. Reabra este guia por Ajuda ou F1."""
	guide.add_child(text)

func show_guide() -> void:
	guide.title = "Ajuda · Guia básico do Turbo Draw"
	editor.canvas.finish_stroke()
	if editor.playback.playing:
		editor.stop_preview()
	guide.popup_centered(Vector2i(720, 470))

func start_tutorial() -> void:
	guide.hide()
	if tutorial == null:
		_build_tutorial()
	step = 0
	practice_document = Document.new()
	practice_document.dimensions = Vector2i(480, 360)
	practice.set_document(practice_document)
	practice.set_normals_shortcut(false)
	practice.eraser = false
	practice.brush_opacity = 1.0
	practice.pressure_mode = 1
	size_input.value = 8
	practice.brush_size = 8
	_set_step()
	tutorial.popup_centered(Vector2i(870, 550))
	practice.call_deferred("fit_document")

func _build_tutorial() -> void:
	tutorial = ConfirmationDialog.new()
	tutorial.title = "Tutorial · Desenho e iluminação"
	tutorial.dialog_hide_on_ok = false
	tutorial.cancel_button_text = "Sair do tutorial"
	tutorial.confirmed.connect(advance)
	tutorial.canceled.connect(_close_tutorial)
	tutorial.close_requested.connect(_close_tutorial)
	add_child(tutorial)
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(820, 420)
	row.add_theme_constant_override("separation", 16)
	tutorial.add_child(row)
	var sidebar := VBoxContainer.new()
	sidebar.custom_minimum_size.x = 250
	row.add_child(sidebar)
	heading = Label.new()
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.custom_minimum_size = Vector2(250, 48)
	heading.add_theme_font_size_override("font_size", 20)
	sidebar.add_child(heading)
	instructions = RichTextLabel.new()
	instructions.custom_minimum_size = Vector2(250, 240)
	instructions.fit_content = false
	instructions.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(instructions)
	var size_label := Label.new()
	size_label.text = "Tamanho do pincel · px"
	sidebar.add_child(size_label)
	size_input = SpinBox.new()
	size_input.min_value = 1
	size_input.max_value = 128
	size_input.value_changed.connect(func(value: float): practice.brush_size = value)
	sidebar.add_child(size_input)
	tone_input = ColorPickerButton.new()
	tone_input.custom_minimum_size.y = 30
	tone_input.edit_alpha = false
	tone_input.tooltip_text = "Cor do exercício; na sombra, experimente um tom claro para iluminar."
	tone_input.color_changed.connect(func(value: Color): practice.brush_color = value)
	sidebar.add_child(tone_input)
	feedback = RichTextLabel.new()
	feedback.custom_minimum_size = Vector2(250, 64)
	feedback.fit_content = false
	sidebar.add_child(feedback)
	practice = Canvas.new()
	practice.custom_minimum_size = Vector2(540, 420)
	practice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	practice.stroke_finished.connect(_check_exercise)
	practice.color_picked.connect(func(value: Color): tone_input.color = value)
	row.add_child(practice)
	next_button = tutorial.get_ok_button()

func _set_step() -> void:
	completed = false
	var lighting_step: bool = STEPS[step][2] == "height"
	if lighting_step:
		var lights: Resource = practice_document.active_frame().ensure_lighting()
		var ambient: int = lights.add_light(Lighting.Kind.AMBIENT)
		lights.update_light(ambient, {"intensity": 0.4})
		var directional: int = lights.add_light(Lighting.Kind.DIRECTIONAL, Vector2(240, 90))
		lights.update_light(directional, {"intensity": 0.7, "direction": Vector2(0.7, 0.7)})
		size_input.value = 40
		practice.brush_size = 40
	tone_input.visible = not lighting_step
	baseline_state = practice_document.state_id
	heading.text = STEPS[step][0]
	instructions.text = STEPS[step][1]
	practice.brush_color = STEPS[step][3]
	tone_input.color = practice.brush_color
	feedback.text = "Faça o exercício na folha ao lado."
	next_button.text = "Concluir tutorial" if step == STEPS.size() - 1 else "Próxima etapa"
	next_button.disabled = true

func _check_exercise() -> void:
	if practice_document == null or practice_document.undo_stack.is_empty():
		return
	var entry: Dictionary = practice_document.undo_stack[-1]
	if entry.kind != "stroke" or entry.after_state <= baseline_state:
		return
	var plane: String = "sketch" if entry.sketch else entry.get("plane", "line")
	if plane == STEPS[step][2] and not practice_document.active_layer().plane_tiles(plane).is_empty():
		completed = true
		feedback.text = "Exercício feito! Você pode praticar mais ou continuar."
		next_button.disabled = false
	else:
		feedback.text = "Use o modo indicado nesta etapa e desenhe na folha."

func advance() -> void:
	if not completed:
		return
	practice.finish_stroke()
	if step + 1 < STEPS.size():
		step += 1
		_set_step()
	else:
		_close_tutorial()
		show_guide()
		guide.title = "Tutorial concluído · Continue criando!"

func _close_tutorial() -> void:
	practice.finish_stroke()
	practice._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	tutorial.hide()
