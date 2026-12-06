---
id: DRAW-44
title: Cachear base e desenhar rascunhos como sobreposição no topo
status: Done
assignee:
  - Codex
created_date: '2026-12-06T19:33:00Z'
updated_date: '2026-12-06T19:38:00Z'
labels:
  - desempenho
dependencies: []
ordinal: 36000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Editar e apagar rascunho não recompõe pintura traços e sombras a cada amostra
- [x] #2 Rascunhos no topo respeitam cores opacidade visibilidade e troca de quadro undo redo
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Base de pintura, traço e sombra permanece em cache durante rascunho e borracha; só região da sobreposição alterada é atualizada. Ctrl reaproveita base. Rascunhos no topo. 803 verificações headless e 814 gráficas aprovadas; 26 verificações específicas demonstram zero recomposição da base por amostra. Evidências em docs/validation/SKETCH_PREVIEW.md.
<!-- SECTION:FINAL_SUMMARY:END -->
