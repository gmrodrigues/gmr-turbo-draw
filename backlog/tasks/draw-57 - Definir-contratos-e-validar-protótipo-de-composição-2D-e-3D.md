---
id: DRAW-57
title: Definir contratos e validar protótipo de composição 2D e 3D
status: To Do
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies: []
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 49500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Investigar SubViewport com alpha e composição na pilha raster atual. Fixar contrato de coordenadas, câmera, profundidade, picking, tamanho do render e formatos antes de implementar. Propor esquema de cena serializável sem executar scripts de projetos abertos.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Registrar decisão de arquitetura e protótipo visual com 2D abaixo e acima de duas camadas 3D independentes, zoom e pan.
- [ ] #2 Definir limites de objetos, peças, parâmetros e arquivos e metas p50/p95/p99 e memória a partir de cenas 0/1/10/50 objetos em Linux e Web.
- [ ] #3 Especificar matriz de presets e parâmetros por família, rig rígido versus esquelético, limites de pose e critérios de fidelidade visual.
<!-- AC:END -->
