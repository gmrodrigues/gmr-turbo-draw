# Fechamento automático na pintura

DRAW-42: ao soltar um gesto livre de pintura cujo final toca o início, o interior recebe a cor e opacidade do pincel. A proximidade usa os raios efetivos da ponta no começo e fim, incluindo a curva de pressão. O preenchimento usa o mesmo rasterizador de polígonos das formas e a mesma cobertura do gesto, evitando acúmulo de opacidade nas bordas.

O fechamento é habilitado pelo canvas apenas para gestos livres; formas geométricas preservam sua opção de preenchimento. Traço, esboço, sombra e borracha não recebem preenchimento automático. A seleção limita os pixels escritos e contorno/interior compartilham uma operação de desfazer/refazer. O preenchimento acontece ao finalizar o gesto.

`tests/paint_closure_test.gd` verifica cor, opacidade, exterior, undo/redo, extremos próximos, contorno aberto, outros modos, borracha, seleção e ativação no canvas. A suíte completa roda com `./bin/test.sh`; validação gráfica com `./bin/test.sh --visual --audio-driver Dummy`. Logs em `paint-closure/`. Entrada física Wacom não foi validada por estes testes sintéticos.

Resultado: 775 verificações headless passaram. As 17 verificações específicas também passaram com renderização gráfica. A suíte gráfica completa foi interrompida duas vezes em M2 pelo teste de inclinação sintética da caneta (diagnóstico); esse resultado fica registrado em `paint-closure/visual-suite.txt`. Não foi feita alteração no diagnóstico de inclinação.

Atualização DRAW-46: a comparação exclusiva entre começo e fim foi substituída por encontros entre segmentos do próprio gesto. Ultrapassagem, caudas e pressão variável são cobertas na [validação da correção](PAINT_CLOSURE_FIX.md).
