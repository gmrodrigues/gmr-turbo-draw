---
id: DRAW-32
title: Aplicar valor exato do tom de sombra para conta-gotas previsível
status: Done
assignee:
  - Codex
created_date: '2026-12-06T10:42:00Z'
updated_date: '2026-12-06T10:52:00Z'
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
- [x] #1 Cobertura total aplica valor exato; reutilizar cor amostrada não escurece outra vez.
- [x] #2 Opacidade parcial e transparência continuam corretas; v1-v4 permanecem legíveis.
- [x] #3 Testes e publicação aprovados.
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Implementado e publicado no commit 2a84ac2, Actions 47640260491. 549 verificações headless, 560 gráficas, Chromium e 26 checks em cada pacote Linux/AppImage aprovados. Registro em docs/validation/PICKER_PRESSURE.md.
<!-- SECTION:FINAL_SUMMARY:END -->
