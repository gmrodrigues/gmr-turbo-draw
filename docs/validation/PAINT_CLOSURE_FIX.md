# Fechamento de pintura em segmentos do próprio gesto

DRAW-46 corrige a limitação da DRAW-42: comparar somente o primeiro e o último ponto não reconhecia uma volta quando a caneta ultrapassava o começo, fechava no meio de um segmento anterior ou seguia numa cauda depois do encontro.

`paint_loops.gd` compara os segmentos do gesto e encontra cruzamentos ou contatos entre suas pontas de pincel. A largura usa a pressão interpolada em cada segmento; uma margem adicional de 2px tolera pequenas folgas à mão livre. Encontros locais em curvas comuns e retornos colineares não bastam: a volta precisa ter percurso e área. Cada volta encontrada é preservada mesmo que o gesto continue, e duas voltas independentes podem ser preenchidas no mesmo gesto.

Antes da comparação, Douglas-Peucker reduz amostras redundantes, preservando geometria e variações do raio com erro máximo de 0,5px. Mudanças de pressão com a ponta parada permanecem registradas, para não estender a largura de um toque forte a um segmento fino posterior.

O preenchimento continua acontecendo ao terminar o gesto, com o mesmo rasterizador, cobertura, cor e opacidade do contorno. A seleção e a operação única de undo/redo são preservadas. O reconhecimento se limita ao gesto livre de pintura atual; formas e demais subcamadas mantêm seu comportamento.

## Verificação

`tests/paint_closure_test.gd` cobre ultrapassagem, fechamento no meio de um segmento, cauda externa, pressão variável, pressão parada, folgas pequenas, abertura visível, retorno colinear, círculo com 721 amostras, duas voltas, opacidade, seleção, modos e undo/redo. Logs em `paint-closure-fix/`.

Entrada física Wacom não foi validada pelos eventos sintéticos.

Resultado: 827 verificações headless na suíte completa e 28 verificações gráficas específicas passaram, sem falhas.
