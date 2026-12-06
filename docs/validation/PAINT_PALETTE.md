# Cores dominantes da pintura

DRAW-43: o k-means recebe somente a composição das subcamadas de pintura visíveis do quadro ativo, respeitando opacidade e ordem das camadas. Traços, sombras e esboços não contribuem com blocos, cores ou cobertura. Sem pintura, a lista de dominantes fica vazia; o primeiro espaço continua reservado à última cor escolhida.

A extração mantém os limites de amostragem e o agrupamento determinístico existente. Não modifica o documento nem o comportamento do conta-gotas, que continua amostrando a arte final.

`tests/picker_test.gd`: 46 verificações aprovadas tanto headless quanto gráficas, incluindo exclusão de traço/sombra/esboço, ausência de pintura, camadas ocultas, predominância por cobertura, determinismo e uso da paleta. Logs em `paint-palette/`. Entrada física Wacom não foi testada.
