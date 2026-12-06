---
id: DRAW-31
title: Evitar bolinha ao levantar caneta no fim do traço
status: Done
assignee:
  - Codex
created_date: '2026-12-06T10:39:00Z'
updated_date: '2026-12-06T10:52:00Z'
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
- [x] #1 Retornar pressão a zero no final não amplia o pincel.
- [x] #2 Hover não prolonga tinta; mouse sem pressão continua funcionando.
- [x] #3 Testes de regressão e publicação aprovados.
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Implementado e publicado no commit 2a84ac2, Actions 47640260491. 549 verificações headless, 560 gráficas, Chromium e 26 checks em cada pacote Linux/AppImage aprovados. Registro em docs/validation/PICKER_PRESSURE.md.
<!-- SECTION:FINAL_SUMMARY:END -->
