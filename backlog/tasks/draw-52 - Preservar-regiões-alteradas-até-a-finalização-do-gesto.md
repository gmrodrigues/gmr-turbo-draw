---
id: DRAW-52
title: Preservar regiões alteradas até a finalização do gesto
status: To Do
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
- [ ] #1 Registrar redução do tempo ao soltar a caneta e dos pixels recompostos e bytes enviados nos mesmos cenários.
- [ ] #2 Verificar término normal, perda de foco, mudança de modo, borracha total, preenchimento de contorno e seleção, sem restos de pixels.
- [ ] #3 Preservar undo redo, alterações fora da visualização e equivalência da imagem final.
<!-- AC:END -->
