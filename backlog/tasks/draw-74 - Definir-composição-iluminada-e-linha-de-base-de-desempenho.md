---
id: DRAW-74
title: Definir composição iluminada e linha de base de desempenho
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - iluminacao
  - materiais
milestone: m-8
dependencies: []
references:
  - scripts/model/drawing_document.gd
  - scripts/ui/canvas_view.gd
  - project.godot
priority: high
ordinal: 66500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Definir contrato entre pintura, traço protegido, sombra artística e render iluminado. Prototipar o caminho GPU sem invalidar toda a composição a cada amostra de caneta.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Comparar protótipo visual com pintura iluminada, traço protegido, alpha e camadas sem iluminação; documentar ordem e espaço de coordenadas.
- [ ] #2 Medir iluminação desligada e ligada com 1, 4 e 8 luzes, sombras e materiais em Linux e Web/Compatibility; registrar revisão, resolução, p50/p95/p99 e memória e fixar metas antes da implementação.
- [ ] #3 Documentar isolamento do desenho/interface e seleção de receptores para luz direcional; preservar projetos 2D antigos e evitar alocar recursos de iluminação quando desligada.
<!-- AC:END -->
