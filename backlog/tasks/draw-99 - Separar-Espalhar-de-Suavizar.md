---
id: DRAW-99
title: Separar Espalhar de Suavizar
status: Done
assignee: []
created_date: '2026-12-08T20:12:00Z'
updated_date: '2026-12-08T20:13:00Z'
labels: []
dependencies: []
type: enhancement
ordinal: 91500
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Espalhar mantém o gesto direcional e seus ajustes próprios.
- [x] #2 Suavizar aplica desfoque local no desenho e no relevo, inclusive em um toque parado.
- [x] #3 Suavizar respeita a seleção e funciona com desfazer.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Espalhar conserva tamanho, força e arraste próprios. Suavizar usa tamanho, opacidade e borda do painel esquerdo para aplicar desfoque gaussiano à subcamada ativa ou ao relevo. Validado em 20 suítes headless e 69 verificações gráficas, incluindo toque parado, fronteira de blocos, seleção e desfazer.
<!-- SECTION:NOTES:END -->
