# Sombra preservando traços — DRAW-33

A sombra modifica apenas a pintura acumulada abaixo dela. Traços da própria camada e das inferiores, incluindo bordas semitransparentes, conservam sua contribuição original. Esboços também ficam preservados. A pintura superior continua cobrindo traços inferiores na ordem normal das camadas.

A composição mantém separadas as contribuições pré-multiplicadas de pintura e traços. Cada fonte superior oclui ambas; a máscara ajusta somente o valor HSV da contribuição da pintura. Conta-gotas, lupa, paleta e exportação usam essa mesma composição. O arquivo continua v5; máscaras já salvas passam a preservar os traços ao abrir.

Validação local: 554 verificações headless, sem falhas. Casos incluem sombra sobre pintura, traços próprios e inferiores, cobertura por pintura superior, bordas semitransparentes, undo/redo, transparência e valor exato amostrado pelo conta-gotas. Registro em `shadow-ink/headless.txt`. A execução gráfica também passou: 565 verificações sem falhas, registradas em `shadow-ink/visual.txt`.

A validação automatizada usa pressão sintética; não representa teste físico da Wacom.
