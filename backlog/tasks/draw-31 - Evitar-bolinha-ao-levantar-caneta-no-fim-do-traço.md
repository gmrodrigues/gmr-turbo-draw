---
id: DRAW-31
title: Evitar bolinha ao levantar caneta no fim do traço
status: In Progress
assignee:
  - Codex
created_date: '2026-12-06T10:39:00Z'
labels:
  - bug
  - pressao
dependencies: []
documentation:
  - docs/validation/PICKER_PRESSURE.md
priority: high
ordinal: 27000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Distinguir pressão zero de pen lift do fallback do mouse; hover e soltura não acrescentam carimbo ao gesto.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Retornar pressão a zero no final não amplia o pincel.
- [ ] #2 Hover não prolonga tinta; mouse sem pressão continua funcionando.
- [ ] #3 Testes de regressão e publicação aprovados.
<!-- AC:END -->
