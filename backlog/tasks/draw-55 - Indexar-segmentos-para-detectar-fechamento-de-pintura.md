---
id: DRAW-55
title: Indexar segmentos para detectar fechamento de pintura
status: Done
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
- [x] #1 Preservar cruzamentos, contatos, pressão variável, pequena folga, ultrapassagem, caudas e múltiplas voltas; contornos abertos não são preenchidos.
- [x] #2 Comparar quantidade de candidatos, memória e p95 de detecção e finalização para contornos densos, longos e auto-intersectantes.
- [x] #3 Manter preenchimento, seleção, opacidade e undo redo equivalentes; testar coordenadas fora do documento e segmentos degenerados.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
O ensaio de contorno verificou hashes idênticos dos polígonos para casos densos, longos e auto-intersectantes, além dos testes de recorte e segmentos degenerados. No longo, os candidatos caíram de 71253 para 1905 e o p95 de detecção de 9,44 para 6,06 ms. O relatório inclui finalização e memória. [Relatório M7](../../docs/validation/M7.md).
<!-- SECTION:NOTES:END -->
