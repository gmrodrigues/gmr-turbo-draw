---
id: DRAW-38
title: Balde temporário por subcamada com A
status: Done
assignee:
  - Codex
created_date: '2026-12-06T18:30:00Z'
updated_date: '2026-12-06T18:39:00Z'
labels:
  - desenho
dependencies: []
ordinal: 30000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 A preenche ou apaga região contígua apenas na subcamada ativa
- [x] #2 Balde respeita seleção, opacidade e undo/redo
- [x] #3 Operações grandes cedem execução e cancelamento não deixa tinta parcial
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Balde com A e borracha por região na subcamada ativa, com seleção, opacidade, undo/redo e lotes canceláveis sem tinta parcial. Evidências em docs/validation/AREA_SELECTION.md.
<!-- SECTION:FINAL_SUMMARY:END -->
