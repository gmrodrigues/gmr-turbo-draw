---
id: DRAW-78
title: Pintar relevo e gerar mapas de normais por camada
status: To Do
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
- [ ] #1 Pintar e apagar altura, ajustar intensidade e visualizar relevo e resposta a luz móvel sem alterar cor base.
- [ ] #2 Gerar normais sem costuras entre blocos, com padding adequado e atualização de vizinhança em bordas editadas.
- [ ] #3 Importar normais com verificação de dimensões, alinhamento e convenção de eixos; preservar mapas independentes por camada/quadro.
<!-- AC:END -->
