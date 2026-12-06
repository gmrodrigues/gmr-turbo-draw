# Prévia localizada da sombra — DRAW-41

Durante um traço de sombra, Stroke informa os limites do trecho alterado em coordenadas do documento. CanvasView transforma esses limites em um quadrado e recorta o dano por bloco. A imagem composta já existente é reutilizada e apenas os pixels desse recorte são recompostos; fora dele, os bytes e as instâncias dos demais blocos permanecem estáticos. Blocos fora da visualização aguardam até aparecer.

Na primeira composição de um bloco ainda sem cache é necessário compô-lo por inteiro. Ao encerrar o gesto, os blocos efetivamente tocados recebem sincronização completa; undo/redo e troca de contexto também preservam a invalidação completa. Isso inclui a borracha da subcamada de sombra e amostras acumuladas antes do próximo render. A composição parcial usa a mesma função de cor que a composição completa, preservando pintura, traços protegidos, esboços e transparência.

Validação local: **758 verificações headless e 769 gráficas, sem falhas**. A nova suíte `tests/shadow_preview_test.gd` tem 27 verificações e usa um documento instrumentado para contar os pixels realmente compostos. Logs: [headless](shadow-preview/headless.txt), [gráfico](shadow-preview/visual.txt). [Captura do resultado](shadow-preview.png).

No microbenchmark de 20 atualizações do mesmo bloco com sombra, a versão completa compôs 81.920 pixels e o recorte 4×4 compôs 320: **4.096 → 16 pixels por atualização**, 256 vezes menos trabalho nessa etapa. Tempos registrados: 142.009 µs contra 734 µs em headless; 147.185 µs contra 693 µs com renderização. Esses tempos medem a composição do bloco, não a latência completa da mesa, rasterização ou envio da textura à GPU.

Casos verificados: pixels externos ao quadrado idênticos, cache remoto estático, equivalência com a composição completa, travessia de quatro blocos, finalização, undo/redo, apagamento da sombra, retorno a blocos fora da visualização e limpeza do cache ao trocar de contexto. A medição usa entrada sintética; a avaliação de responsividade com a Wacom permanece manual.
