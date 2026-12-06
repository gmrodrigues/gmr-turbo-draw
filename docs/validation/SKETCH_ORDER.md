# Rascunho abaixo do traço

DRAW-47 substitui a ordem no topo introduzida na DRAW-44. Em cada camada, a ordem visual de baixo para cima é pintura, sombra aplicada à pintura, rascunho e traço. A arte de camadas superiores também pode cobrir os rascunhos inferiores. Traços continuam protegidos da sombra; exportação e conta-gotas continuam sem rascunhos.

Transparência de 60% foi interpretada literalmente como 40% de opacidade para o rascunho atual. Os outros rascunhos usam 50% de transparência/opacidade. A camada atual mantém o controle de opacidade ajustável, com novo padrão de 40%. Projetos com opacidade já salva preservam o ajuste; projetos sem essa preferência recebem o novo padrão. Ctrl apenas força a visibilidade de todos, sem reforço de opacidade. Painel, ajuda e README refletem esses valores.

## Cache

Para preservar a ordem e o efeito correto de sombras, a composição guarda por bloco os estados premultiplicados de pintura e traço abaixo do rascunho editado. O primeiro contato prepara esse cache; amostras seguintes e finalização o reutilizam. Somente o retângulo alterado retoma a composição a partir do rascunho até o topo. Assim, sombras inferiores permanecem calculadas, enquanto traços, pintura e sombras acima podem ser aplicados corretamente sobre a região modificada. Blocos distantes permanecem intactos e blocos fora da visualização ficam pendentes.

Mudanças de arte, quadro, camada, cores ou preferências invalidam os estados afetados. Undo/redo recompõem os blocos atingidos. Ctrl mantém o cache quando todos os rascunhos já estão visíveis; referências ocultas exigem atualização da composição ao entrar e sair do override.

## Validação

- Suíte headless completa: 829 verificações aprovadas, nenhuma falha.
- Testes gráficos diretos: 28 de cache/ordem, 37 de subcamadas e 27 de sombra, totalizando 92 verificações aprovadas.
- A nova suíte compara o resultado do cache com a composição de referência, inclusive com pintura e sombra acima e abaixo do rascunho, permitindo até 1/255 por canal devido à precisão do estado em ponto flutuante. Confere cobertura pelo traço da própria camada, percentuais, invalidação, ROI, blocos, borracha, undo/redo e troca de quadro.
- A suíte gráfica geral encontrou falha no foco inicial do diálogo. A suíte gráfica de rascunho, executada separadamente, passou nas verificações de renderização e apresentou duas falhas em eventos de Ctrl durante gesto. Execuções anteriores da mesma sessão falharam em outros pontos de foco/entrada. Esses resultados estão preservados em `visual-window-suite.txt` e `visual-interaction.txt`; a validação gráfica completa não é declarada aprovada.

Logs em `sketch-order/`. A entrada física Wacom não foi validada pelos testes sintéticos.
