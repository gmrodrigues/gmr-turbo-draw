---
id: DRAW-32
title: Aplicar valor exato do tom de sombra para conta-gotas previsível
status: In Progress
assignee:
  - Codex
created_date: '2026-12-06T10:42:00Z'
labels:
  - desenho
  - cores
dependencies: []
documentation:
  - docs/validation/PICKER_PRESSURE.md
priority: high
ordinal: 28000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Substituir a média pelo valor HSV alvo do tom escolhido. Tom amostrado em uma sombra deve produzir o mesmo valor quando reaplicado, mantendo matiz/saturação e respeitando opacidade. Identificar a semântica no formato v5.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Cobertura total aplica valor exato; reutilizar cor amostrada não escurece outra vez.
- [ ] #2 Opacidade parcial e transparência continuam corretas; v1-v4 permanecem legíveis.
- [ ] #3 Testes e publicação aprovados.
<!-- AC:END -->
