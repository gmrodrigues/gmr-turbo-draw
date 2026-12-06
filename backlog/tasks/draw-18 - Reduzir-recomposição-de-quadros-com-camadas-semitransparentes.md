---
id: DRAW-18
title: Reduzir recomposição de quadros com camadas semitransparentes
status: To Do
assignee: []
created_date: '2026-12-05T18:29:00Z'
updated_date: '2026-12-06T23:31:00Z'
labels:
  - desempenho
milestone: m-6
dependencies:
  - DRAW-16
  - DRAW-48
  - DRAW-50
documentation:
  - docs/validation/M5.md
priority: high
ordinal: 42500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Medição M5 Linux Ryzen 7 5700U: troca/recomposição p95 de 1608,25 ms em 1024²/8 camadas densas, e 73,71 ms em 4096²/16 camadas/24 quadros esparsos. Meta 41,7 ms. composite_tile percorre pixels em GDScript para opacidade e CanvasView invalida todas as texturas na troca. Evidência: docs/validation/m5/performance/dense.json e large_sparse.json. Investigar cache de composição por quadro, invalidação e aplicação de opacidade nativa.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Repetir cenários M5 no mesmo ambiente, comparar p95 e RSS antes/depois.
- [ ] #2 Preservar RGBA, visibilidade, onion skin e histórico com regressões verificadas.
- [ ] #3 Atingir meta de 24 FPS no cenário de referência e documentar limite dos cenários densos.
<!-- AC:END -->
