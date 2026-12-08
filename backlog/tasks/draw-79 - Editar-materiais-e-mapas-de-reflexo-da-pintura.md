---
id: DRAW-79
title: Editar materiais e mapas de reflexo da pintura
status: Done
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - iluminacao
  - materiais
milestone: m-8
dependencies:
  - DRAW-78
  - DRAW-75
priority: high
ordinal: 71500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Oferecer controle de brilho/reflexo por camada e mapa pintável compatível com iluminação 2D.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Ajustar intensidade de reflexo, cor e brilho do material com mapa pintável e restauração de padrões.
- [x] #2 Validar materiais fosco e brilhante sob a mesma luz com e sem normais, sem deslocamento entre mapas e cor.
- [x] #3 Manter pintura de cor e dados de material separados, com prévia de canais e alpha correto.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Reflexo pintável, cor, brilho, restauração e prévia por canal. O teste visual compara fosco e brilhante sob a mesma luz, com e sem normais importadas, e confirma alfa preservado. [Relatório M9](../../docs/validation/M9.md).
<!-- SECTION:NOTES:END -->
