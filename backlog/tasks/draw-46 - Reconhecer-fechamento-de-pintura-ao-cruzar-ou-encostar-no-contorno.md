---
id: DRAW-46
title: Reconhecer fechamento de pintura ao cruzar ou encostar no contorno
status: Done
assignee:
  - Codex
created_date: '2026-12-06T19:55:00Z'
updated_date: '2026-12-06T19:59:00Z'
labels:
  - desenho
dependencies: []
ordinal: 38000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Detecta retorno a qualquer segmento anterior mesmo com ultrapassagem e pressão variável
- [x] #2 Contornos abertos permanecem vazados e preenchimento respeita cor opacidade seleção e undo
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Detecção por encontros entre segmentos, preservando voltas antes de ultrapassagens ou caudas. Considera pressão local e margem de 2px, rejeita retornos colineares e aberturas visíveis. 827 verificações headless e 28 gráficas específicas aprovadas. Evidências em docs/validation/PAINT_CLOSURE_FIX.md.
<!-- SECTION:FINAL_SUMMARY:END -->
