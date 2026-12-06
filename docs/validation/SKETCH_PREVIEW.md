# Rascunho com base em cache

DRAW-44: a visualização separa a arte final (pintura, traço e sombra) dos rascunhos. Os rascunhos ficam no topo de toda a arte, na ordem de suas camadas. A composição de referência do documento usa a mesma ordem; exportação e conta-gotas continuam usando somente a arte final.

O canvas mantém imagens e texturas independentes para a base e cada rascunho. Durante um gesto livre de rascunho ou sua borracha, só a região alterada da textura daquele rascunho é atualizada. Outras texturas permanecem intactas. Amostras acumuladas unem os retângulos de dano; blocos fora da visualização ficam pendentes. Ao finalizar o gesto, os blocos de rascunho tocados são sincronizados sem recompor a base. Pressionar e soltar Ctrl muda apenas a opacidade da sobreposição, reaproveitando a base existente.

Alterações de documento, quadro, camadas, cores e preferências invalidam os caches. Undo/redo, formas e balde passam pela invalidação geral para manter a visualização correta. Não há alteração no formato do projeto ou nos pixels salvos.

## Validação

- `./bin/test.sh`: 803 verificações, nenhuma falha.
- `./bin/test.sh --visual --audio-driver Dummy`: 814 verificações, nenhuma falha.
- Nova suíte `tests/sketch_preview_test.gd`: 26 verificações em cada modo. Usa documento com pintura, sombras e dois rascunhos sobrepostos. Confirma **zero pixels recompostos da base por amostra**, inclusive na borracha e finalização, com preservação das instâncias de imagens/texturas e seus bytes. Confere cruzamento de quatro blocos, união de amostras, Ctrl, opacidade acima de 90%, undo/redo, visibilidade e troca de quadro.
- Comparação com o compositor de referência permite até 3/255 por canal devido à quantização das sobreposições RGBA8 separadas; RGB sem alfa é desconsiderado.
- Captura `sketch-preview.png` inspecionada visualmente. Logs em `sketch-preview/`.

Os testes usam eventos sintéticos; a latência física da Wacom não foi medida.

Atualização DRAW-47: rascunhos passam a ficar sob o traço da própria camada, com novos percentuais e cache de composição inferior. Consulte [a validação atual](SKETCH_ORDER.md).
