---
id: DRAW-55
title: Indexar segmentos para detectar fechamento de pintura
status: To Do
assignee: []
created_date: '2026-12-06T23:29:00Z'
labels:
  - desempenho
milestone: m-6
dependencies:
  - DRAW-48
references:
  - scripts/drawing/paint_loops.gd
  - tests/paint_closure_test.gd
priority: medium
ordinal: 47000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Reduzir comparações entre segmentos de contornos longos após a simplificação existente. Avaliar índice espacial ou outra estrutura que restrinja os candidatos sem perder encontros por largura e pressão.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Preservar cruzamentos, contatos, pressão variável, pequena folga, ultrapassagem, caudas e múltiplas voltas; contornos abertos não são preenchidos.
- [ ] #2 Comparar quantidade de candidatos, memória e p95 de detecção e finalização para contornos densos, longos e auto-intersectantes.
- [ ] #3 Manter preenchimento, seleção, opacidade e undo redo equivalentes; testar coordenadas fora do documento e segmentos degenerados.
<!-- AC:END -->
