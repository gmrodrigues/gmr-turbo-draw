---
id: DRAW-78
title: Pintar relevo e gerar mapas de normais por camada
status: Done
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - iluminacao
  - materiais
milestone: m-8
dependencies:
  - DRAW-74
  - DRAW-76
priority: high
ordinal: 70500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Adicionar subcamada de altura com edição não destrutiva e importação de normais; relevo não é inferência automática de anatomia.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Pintar e apagar altura, ajustar intensidade e visualizar relevo e resposta a luz móvel sem alterar cor base.
- [x] #2 Gerar normais sem costuras entre blocos, com padding adequado e atualização de vizinhança em bordas editadas.
- [x] #3 Importar normais com verificação de dimensões, alinhamento e convenção de eixos; preservar mapas independentes por camada/quadro.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Relevo recebe pincel e borracha com histórico. As normais consultam blocos vizinhos e a importação exige as dimensões da página. Testes verificam continuidade, persistência e independência dos mapas por quadro. [Relatório M9](../../docs/validation/M9.md).
<!-- SECTION:NOTES:END -->
