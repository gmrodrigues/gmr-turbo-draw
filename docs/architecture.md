# Limites dos componentes

## Implementado na M1

- `scenes/main.tscn`: entrada visual do aplicativo. É aberta pelo editor e por `bin/draw.sh`.
- `scripts/ui/editor.gd`: composição dos controles, menus, diálogo de novo documento, foco e atalhos. Valida a solicitação antes de substituir o documento atual e atualiza sua identificação na interface.
- `scripts/model/drawing_document.gd`: Resource com dimensões em pixels e validação independente da interface. Na M1 representa uma superfície vazia e transparente; não aloca uma imagem de 8192 × 8192 só para mostrar a página.
- `scripts/ui/canvas_view.gd`: apresenta o documento e controla sua transformação na tela. O quadriculado é um indicador visual de transparência, não conteúdo do documento. O desenho do quadriculado é limitado à região visível.
- `tests/m1_test.gd`: executa a cena de produção e injeta eventos de teclado e mouse pelo sistema de entrada do Godot. Verifica comportamento e geometria; com renderização gráfica também salva capturas.

O documento possui estado que futuramente será persistido: dimensões e, nas próximas etapas, pixels, camadas e quadros. Zoom, deslocamento, ajuste à janela, foco, abertura de diálogos e pan são estado temporário da interface. Navegar não modifica o Resource do documento. Criar um documento válido cria outro Resource; uma entrada inválida conserva o anterior.

## Evolução prevista ao concluir a M1 (registro histórico)

Ferramentas de desenho (M2) receberão coordenadas do documento, convertidas pela visualização, e atuarão somente dentro de seus limites. Controles de menu e painéis não devem gerar traços. Pressão e outros dados da caneta serão tratados na entrada das ferramentas; o suporte físico exige verificação própria.

O histórico (M2) deverá registrar operações de edição concluídas, como um traço inteiro. Mudanças de visualização não devem ocupar o histórico. A M1 não implementa histórico nem uma API especulativa para ele.

Camadas (M3) pertencerão ao documento, com ordem, visibilidade, opacidade e conteúdo. O estado de composição deverá ser preservado ao salvar. A persistência terá formato versionado; ainda não existe formato de arquivo próprio.

Quadros e durações (M4) pertencerão ao documento. Seleção da timeline, reprodução e onion skin serão controles de visualização. Onion skin nunca será gravado nos pixels nem incluído na exportação. A separação atual permite acrescentar esses componentes sem armazenar a animação nos controles da interface.

## Limites ao concluir a M1 (registro histórico)

Somente um documento vazio por vez. A M1 não contém pincel, borracha, pressão, camadas editáveis, salvamento, reprodução ou exportação. Essas ações estão desabilitadas ou identificadas com a milestone correspondente. O limite de 8192 pixels por dimensão na criação é uma regra inicial de entrada, não uma promessa de desempenho para futuras imagens, camadas ou animações desse tamanho.

## Implementado na M2

`DrawingDocument` agora contém pixels em blocos esparsos de 64 × 64, alocados apenas quando tocados por um traço. Um documento vazio grande permanece leve. Pixels fora das dimensões permanecem transparentes, inclusive nas bordas de blocos parciais.

`scripts/drawing/stroke.gd` representa um gesto de edição. Interpola os pontos e a pressão, recorta os segmentos antes de rasterizar e calcula cobertura com antialiasing. A máscara de cobertura máxima impede que amostras sobrepostas de um único traço aumentem artificialmente a opacidade. A tinta usa composição alfa sobre os pixels anteriores ao gesto; a borracha multiplica o alfa anterior pelo complemento da cobertura. O motor é independente da visualização e da seleção de cor.

Durante o gesto, os blocos anteriores e as máscaras ficam na sessão do traço. Ao encerrar, somente os blocos realmente modificados entram no histórico com seus estados antes/depois. Blocos totalmente transparentes são liberados. O documento gerencia desfazer/refazer e o orçamento de 50 operações/64 MiB. Novas edições descartam o redo; gestos sem mudança não consomem histórico. Se um único traço ultrapassar o orçamento, a edição permanece mas o histórico desse gesto é descartado.

`CanvasView` converte coordenadas entre janela, tela e documento, inicia traços apenas na página e captura o gesto até soltar, inclusive fora da área central. Preserva pan, zoom e navegação sem desenhar. Blocos modificados atualizam suas texturas no próximo redesenho, evitando upload da imagem inteira. A interface mantém seleção de ferramenta, cor, tamanho, opacidade e modo de pressão como estado temporário.

`scripts/drawing/pen_diagnostics.gd` coleta eventos apenas quando iniciado explicitamente com `--pen-test`. O modelo informado vem de `TURBO_DRAW_PEN_DEVICE`, sem assumir que qualquer mouse é uma Wacom. O diagnóstico reúne pressão, inclinação e botões sem afirmar validação física com base em eventos simulados. A execução normal não grava telemetria.

Ao concluir a M2, camadas, persistência e animação ainda eram trabalho futuro; os pixels representavam uma única superfície. O documento é a futura fronteira de persistência; as texturas da visualização e as máscaras temporárias do gesto não serão parte do formato editável.


## Implementado na M3

`DrawingLayer` é um Resource com ID estável, nome, visibilidade, opacidade e seus blocos de pixels. `DrawingDocument.layers` ordena de baixo para cima; a lista visual inverte essa ordem. A seleção ativa é separada do conteúdo e não gera edição. A primeira camada existe desde a criação e a última não pode ser removida. O limite é de 128 camadas.

Cada sessão `Stroke` conserva a referência da camada alvo desde o início. Blocos anteriores/depois e o ID da camada são associados à entrada de histórico; selecionar outra camada não redireciona undo/redo. Traços não começam em camada oculta. Edições de camada usam snapshots de metadados e referências estáveis, sem duplicar todo o desenho a cada mudança de nome. Imagens de uma camada criada/importada ou excluída entram no orçamento de memória necessário para desfazer essa operação.

O documento compõe blocos visíveis de baixo para cima com multiplicação de alfa pela opacidade de cada camada. `CanvasView` usa essa composição para suas texturas; `ImageIO` usa a mesma regra para produzir a imagem exportada. Mudanças estruturais invalidam as texturas compostas, e mudanças de pixels invalidam apenas os blocos tocados.

`state_id` identifica um estado de edição, com IDs monotônicos para novas ramificações do histórico. `saved_state_id` identifica o último estado salvo. Isso permite distinguir uma nova edição de um retorno por undo ao estado já gravado, inclusive quando operações antigas são descartadas pelo limite. A seleção ativa e a visualização não alteram esse marcador.

`ProjectStore` lê e grava o contêiner `.tdraw` v1. A leitura valida metadados e os blocos em um documento separado; só o fluxo de interface decide quando instalar esse documento. A gravação verifica o temporário antes do rename, sem apagar o destino primeiro. `ImageIO` valida PNGs antes de convertê-los em blocos e exporta a composição com escrita temporária. Veja [o formato](project-format.md) para regras e limites.

`FileWorkflow` reúne diálogos, erros, caminho atual e a continuação pendente de Novo/Abrir/Sair. Se for necessário salvar antes de continuar, somente o sucesso da gravação executa essa continuação. Cancelar o diálogo ou falhar ao salvar cancela a continuação. `LayerPanel` emite ações; o editor encerra qualquer traço ativo antes de executá-las. A barra lateral possui rolagem para manter as ferramentas utilizáveis na janela mínima.

A suíte de testes usa uma Window embutida em tamanho fixo, com a cena de produção, eventos de entrada e os diálogos reais. Isso isola a geometria do aplicativo do tiling imposto pelo gerenciador de janelas. Capturas do editor vêm do viewport dessa Window; capturas com popups usam a composição do viewport nativo recortada à área de teste. Nenhum arquivo do usuário é aberto nos testes; todos os projetos e PNGs são gerados em uma pasta temporária isolada.


## Implementado na M4

`DrawingFrame` possui ID estável, duração e camadas próprias. O documento resolve camadas pelo quadro ativo e conserva IDs do quadro e da camada nas operações de histórico. Duplicação copia imagens; mudanças de metadados usam referências estáveis. `ProjectStore` grava v2 e migra v1 na leitura sem executar conteúdo do arquivo.

`Timeline` emite operações de edição; `Playback` calcula a exposição pelo relógio monotônico, FPS e durações, com avanço modular em loop. A seleção de edição permanece separada do quadro exibido. O editor interrompe a prévia antes de editar ou abrir fluxos de arquivo. `CanvasView` apresenta a composição do quadro exibido e mantém texturas separadas de onion skin coloridas pelo alfa dos vizinhos.

`SequenceExport` produz PNGs e manifesto numa pasta temporária irmã. Confere os PNGs antes da publicação e só substitui pastas reconhecidas, mediante confirmação. Move o destino anterior para backup e tenta restaurá-lo se a publicação falhar; resíduos que não possam ser removidos são informados. A exportação é síncrona e não promete atomicidade perante queda de energia.


## Esboços por camada/quadro

Cada `DrawingLayer` mantém `sketch_tiles` e `sketch_visible`, além dos blocos finais; o documento mantém `show_all_sketches`. `Stroke` seleciona o dicionário do canal no início do trecho e registra canal, quadro e camada no histórico. A cópia de um quadro duplica as imagens dos dois canais e seu custo entra no orçamento do histórico.

`CanvasView` acompanha Ctrl na entrada, encerra/reinicia o trecho ao trocar de canal e invalida a composição quando o override muda. Perder o foco encerra o gesto e remove o override. A composição visual inclui os esboços que passam pela regra individual/global/Ctrl; `composite_image`, exportação e onion skin continuam usando a composição final. O leitor v3 compartilha a validação dos blocos entre canais e mantém compatibilidade v1/v2. Checkboxes no `LayerPanel` usam operações do documento, sem transformar o override Ctrl em alteração persistente.

## Formas, grade e opções numéricas

`drawing/shape.gd` gera a geometria; o contorno reutiliza `Stroke` e o preenchimento usa varredura com antialiasing. Ambos usam a subcamada de destino e o histórico existentes. `drawing_grid.gd` mantém configuração e encaixe; grade e prévia são desenhadas só no CanvasView, sem entrar na exportação.

A barra de contexto do editor apresenta opções numéricas da ferramenta e seus estados. Shift/Alt continuam destinados aos modos globais, sem alterar a geometria. A persistência v6 combina grade, esboços e subcamadas, preservando leitura dos projetos anteriores.

## Regiões e seleção da sessão

`drawing/region.gd` calcula regiões de quatro vizinhos por varredura, em lotes, e prepara novos blocos antes do commit ao histórico. O CanvasView valida documento, quadro, camada, estado e revisão da seleção entre lotes, evitando aplicação parcial após cancelamento ou troca de contexto.

Cada DrawingFrame mantém uma máscara temporária Selection, em blocos L8. Stroke consulta essa máscara no ponto único de escrita, incluindo formas; o balde também a usa para limitar a região e sua cobertura. A composição/exportação não consulta a seleção. O CanvasView desenha a sobreposição separadamente e prepara texturas apenas dos blocos visíveis.

## Prévia localizada da sombra

Stroke mantém os limites de cada lote de amostras. Durante um gesto na subcamada shadow, CanvasView acumula retângulos de dano locais aos blocos, calculados a partir do quadrado do trecho alterado. Imagens compostas em cache permitem recompor somente esse recorte com DrawingDocument.update_composite_tile. Blocos fora da visualização ficam pendentes. Finalização e invalidações de contexto prevalecem sobre danos parciais e recompõem os blocos por inteiro. Evidências em docs/validation/SHADOW_PREVIEW.md.
