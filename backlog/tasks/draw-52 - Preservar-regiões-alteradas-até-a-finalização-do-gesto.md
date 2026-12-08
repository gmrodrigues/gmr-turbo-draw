---
id: DRAW-52
title: Preservar regiões alteradas até a finalização do gesto
status: Done
assignee: []
created_date: '2026-12-06T23:29:00Z'
labels:
  - desempenho
milestone: m-6
dependencies:
  - DRAW-48
references:
  - scripts/drawing/stroke.gd
  - scripts/ui/canvas_view.gd
priority: high
ordinal: 44000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Evitar que Stroke.finish invalide blocos completos quando apenas um retângulo mudou. Manter união das regiões editadas, remoção de blocos transparentes e atualizações adicionais do preenchimento automático.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Registrar redução do tempo ao soltar a caneta e dos pixels recompostos e bytes enviados nos mesmos cenários.
- [x] #2 Verificar término normal, perda de foco, mudança de modo, borracha total, preenchimento de contorno e seleção, sem restos de pixels.
- [x] #3 Preservar undo redo, alterações fora da visualização e equivalência da imagem final.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Os testes cobrem término, foco, mudança de ferramenta, borracha total, contorno e seleção. O rascunho reduziu o p95 de finalização, pixels recompostos e bytes de textura. O contorno reduziu o p95 em 18%, com o mesmo volume de bytes de textura. [Relatório M7](../../docs/validation/M7.md).
<!-- SECTION:NOTES:END -->
