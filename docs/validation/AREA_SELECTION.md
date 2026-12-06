# Balde, seleção e letras das formas — DRAW-38 a DRAW-40

- A é balde temporário: pinta ou apaga a região conectada, lendo e alterando somente a subcamada em uso. Respeita seleção e opacidade. Preenchimentos grandes calculam a região e preparam os blocos em lotes, sem alterar a tinta antes de concluir; Esc, mudança de documento/ferramenta ou abertura de diálogo cancelam sem histórico parcial. Soltar A não cancela o clique já iniciado.
- S é seleção temporária por pintura. O início recebe marcador amarelo; voltar ao início e soltar fecha o laço e inclui seu interior. Dois toques próximos, ou o duplo clique nativo, usam varinha mágica para acrescentar a região contígua da cor tocada na subcamada ativa. Esc+S subtrai da seleção. A região usa quatro vizinhos e tolerância de 2% por canal.
- A máscara de seleção é independente por quadro, compartilhada por suas camadas, e limita pincel, borracha, formas e balde. Sua sobreposição ciano é apenas visual. Não cria tinta, não marca o documento como alterado e não é serializada/exportada. Enquanto S está pressionado, 1 limpa e 2 seleciona tudo.
- Formas são escolhidas pelos botões. Letras L, R, Q, D, T, C e O foram liberadas; nomes e dicas dos botões não anunciam essas letras. Opções numéricas das formas e atalhos de arquivos/histórico permanecem.

Validação local: **731 verificações headless e 742 gráficas, sem falhas**. A nova suíte `tests/area_test.gd` tem 50 verificações e também foi reexecutada isoladamente após a revisão final do cancelamento e da renderização. Logs: [headless](area-selection/headless.txt), [gráfico](area-selection/visual.txt), [suíte final](area-selection/focused-final.txt).

Casos cobertos incluem travessia de blocos, barreiras e diagonais, undo/redo, camada oculta/esboço, isolamento entre subcamadas, seleção com cobertura parcial, recorte de traços/formas/balde, laço fechado, seleção por quadro, varinha via dois toques e evento nativo, campos de texto, Ctrl+S, liberação das letras e cancelamento atômico em lotes.

Capturas inspecionadas: [laço](selection-lasso.png), [varinha](selection-magic.png), [janela mínima](selection-minimum.png). O teste automatizado usa entrada sintética e não substitui a validação física da Wacom.
