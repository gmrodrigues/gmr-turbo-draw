---
id: DRAW-95
title: Pintar e apagar relevo com pincel difuso
status: Done
assignee: []
created_date: '2026-12-08T19:44:00Z'
updated_date: '2026-12-08T19:47:00Z'
labels: []
dependencies: []
type: enhancement
ordinal: 87500
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Q mantido ativa temporariamente a pintura difusa de relevo.
- [x] #2 Esc+Q mantidos ativam o apagamento difuso do relevo.
- [x] #3 Pintura e apagamento preservam a cor base e funcionam com desfazer.
- [x] #4 Caps Lock alterna as normais e exibe os controles das luzes no canvas.
- [x] #5 O tutorial inclui uma etapa prática de iluminação e relevo.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
O painel e o atalho Q compartilham o pincel difuso de relevo. Caps Lock alterna a visualização do canvas sem trocar o canal de pintura.

20 suítes headless sem falhas. No Linux com interface gráfica, 45 verificações da prévia e 22 do tutorial passaram, incluindo o arrasto de luz, o mapa de normais, a transição difusa e o histórico.
<!-- SECTION:NOTES:END -->
