---
id: DRAW-47
title: Posicionar rascunho sob o traço e ajustar transparência por camada
status: Done
assignee:
  - Codex
created_date: '2026-12-06T22:58:00Z'
updated_date: '2026-12-06T23:07:00Z'
labels:
  - desenho
dependencies: []
ordinal: 39000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Rascunho fica entre pintura e traço da própria camada com 60 por cento de transparência na atual e 50 nas outras
- [x] #2 Mantém cache dos trechos inferiores e atualização parcial durante edição com undo redo cores e visibilidade corretos
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Rascunho entre pintura/sombra e traço da própria camada. Padrão atual de 60% de transparência (40% opacidade), outros 50%; Ctrl sem reforço. Cache de estados inferiores reutilizado com ROI até o topo. 829 verificações headless e 92 gráficas diretas aprovadas; falhas intermitentes de foco/entrada da suíte gráfica geral registradas em docs/validation/SKETCH_ORDER.md.
<!-- SECTION:FINAL_SUMMARY:END -->
