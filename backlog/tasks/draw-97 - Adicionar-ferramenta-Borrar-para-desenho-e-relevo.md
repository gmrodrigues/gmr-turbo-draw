---
id: DRAW-97
title: Adicionar ferramenta Borrar para desenho e relevo
status: Done
assignee: []
created_date: '2026-12-08T19:57:00Z'
updated_date: '2026-12-08T20:00:00Z'
labels: []
dependencies: []
type: enhancement
ordinal: 89500
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Borrar aparece junto de Pincel e Borracha e suaviza a subcamada ativa.
- [x] #2 No modo relevo, Borrar suaviza a altura sem modificar a cor base.
- [x] #3 Borrar respeita a seleção, usa as opções do pincel e pode ser desfeito.
- [x] #4 Caps Lock sobrepõe as normais a 50%, com a arte e os controles das luzes visíveis.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Borrar aplica um filtro gaussiano à subcamada ativa ou ao relevo com Q, no canal Relevo ou na visualização de normais. Usa tamanho, borda, pressão, opacidade e seleção. Caps Lock sobrepõe as normais a 50%. 20 suítes headless e 57 verificações gráficas passaram.
<!-- SECTION:NOTES:END -->
