---
id: DRAW-30
title: Unificar pressão de tamanho para pintura borracha e sombra
status: Done
assignee:
  - Codex
created_date: '2026-12-06T10:39:00Z'
updated_date: '2026-12-06T10:52:00Z'
labels:
  - desenho
  - pressao
dependencies: []
documentation:
  - docs/validation/PICKER_PRESSURE.md
priority: high
ordinal: 26000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Aplicar curva quadrática e diâmetro máximo 4x também à borracha e ao sombreamento, incluindo inversão da ponta.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Pressão leve mantém precisão; pressão alta amplia até 4x nas três ferramentas.
- [x] #2 Regressão de pixels e publicação aprovadas.
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Pintura, borracha e sombra compartilham curva quadrática 4x, incluindo detecção de ponta invertida. Regressões e publicação aprovadas na execução 47640260491; registro em docs/validation/PICKER_PRESSURE.md.
<!-- SECTION:FINAL_SUMMARY:END -->
