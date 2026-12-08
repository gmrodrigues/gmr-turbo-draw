---
id: DRAW-98
title: Arrastar pigmento com a ferramenta Borrar
status: Done
assignee: []
created_date: '2026-12-08T20:02:00Z'
updated_date: '2026-12-08T20:05:00Z'
labels: []
dependencies: []
type: enhancement
ordinal: 90500
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Borrar carrega cor na direção do gesto e um toque parado não cria borrão.
- [x] #2 A ferramenta oferece tamanho, força e arraste próprios no painel esquerdo.
- [x] #3 No relevo, o gesto redistribui altura, preservando a cor base, a seleção e o histórico.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Borrar mistura pigmento ou altura na direção do gesto com controles próprios de tamanho, força e distância de arraste. A seleção limita a escrita e o histórico preserva a operação. Verificado em 20 suítes headless e 63 verificações gráficas, incluindo direção oposta, toque parado, força zero, alcance, seleção e relevo.
<!-- SECTION:NOTES:END -->
