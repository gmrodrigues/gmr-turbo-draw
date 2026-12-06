---
id: DRAW-49
title: Reduzir custo de rasterização do pincel por bloco
status: To Do
assignee: []
created_date: '2026-12-06T23:29:00Z'
labels:
  - desempenho
milestone: m-6
dependencies:
  - DRAW-48
references:
  - scripts/drawing/stroke.gd
priority: high
ordinal: 41000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Reduzir buscas em dicionários, cálculos de coordenadas e chamadas por pixel em Stroke._stamp e _paint_pixel. Investigar processamento por bloco e reutilização de máscaras sem mudar a curva de pressão, cobertura ou antialiasing.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Comparar tempo e alocações de rasterização para pincel fino e amplo, pintura, borracha e sombra com a linha de base.
- [ ] #2 Preservar RGBA, opacidade sem acúmulo, pressão, bordas, seleção e uma operação de histórico por gesto.
- [ ] #3 Demonstrar ganho nos cenários priorizados e registrar eventuais regressões e limites, sem descartar amostras da caneta.
<!-- AC:END -->
