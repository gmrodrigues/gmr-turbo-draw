---
id: DRAW-69
title: Criar pedras e montanhas procedurais por partes
status: To Do
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies:
  - DRAW-60
  - DRAW-61
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 61500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Presets de pedra isolada, formação rochosa e montanha com massas e picos editáveis, usando geração determinística.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Ajustar largura, profundidade, altura, irregularidade, quantidade de massas/picos e semente.
- [ ] #2 Selecionar, mover, girar e escalar massas componentes e restaurar geração sem perder identidade das peças.
- [ ] #3 Validar silhuetas em múltiplas vistas, limites de complexidade e repetibilidade ao salvar e reabrir.
<!-- AC:END -->
