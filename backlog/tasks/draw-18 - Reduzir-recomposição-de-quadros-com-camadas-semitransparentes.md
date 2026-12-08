---
id: DRAW-18
title: Reduzir recomposição de quadros com camadas semitransparentes
status: Done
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
- [x] #1 Repetir cenários M5 no mesmo ambiente, comparar p95 e RSS antes/depois.
- [x] #2 Preservar RGBA, visibilidade, onion skin e histórico com regressões verificadas.
- [x] #3 Atingir meta de 24 FPS no cenário de referência e documentar limite dos cenários densos.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
No mesmo host, o p95 de recomposição densa caiu de 419,03 para 251,34 ms e o pico RSS passou de 191 para 196 MiB. A referência caiu de 15,79 para 11,61 ms, abaixo de 41,7 ms. As suítes visual e headless verificaram RGBA, onion skin, visibilidade e histórico. [Relatório M7](../../docs/validation/M7.md).
<!-- SECTION:NOTES:END -->
