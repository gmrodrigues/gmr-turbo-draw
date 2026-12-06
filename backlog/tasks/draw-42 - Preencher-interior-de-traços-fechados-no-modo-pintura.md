---
id: DRAW-42
title: Preencher interior de traços fechados no modo pintura
status: Done
assignee:
  - Codex
created_date: '2026-12-06T19:17:00Z'
updated_date: '2026-12-06T19:18:00Z'
labels:
  - desenho
dependencies: []
ordinal: 34000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Traço livre de pintura fechado preenche o interior com a mesma cor e opacidade
- [x] #2 Respeita seleção e desfaz em uma ação sem alterar outros modos ou formas
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Fechamento automático no fim de gestos livres de pintura, com cor/opacidade, seleção e undo compartilhados. Formas e outros modos preservados. 17 verificações específicas e suíte headless completa aprovadas; evidências em docs/validation/PAINT_CLOSURE.md.
<!-- SECTION:FINAL_SUMMARY:END -->
