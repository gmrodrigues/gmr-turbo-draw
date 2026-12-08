---
id: DRAW-62
title: Editar objetos poses materiais e câmera da camada 3D
status: To Do
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies:
  - DRAW-59
  - DRAW-60
  - DRAW-61
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 54500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Criar ferramentas de seleção de objeto/peça, transformação e inspector de parâmetros, com controles numéricos e manipuladores visuais.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Selecionar por clique e árvore de peças; mover, girar, escalar, duplicar e excluir com feedback e nomes legíveis.
- [ ] #2 Ajustar câmera ortográfica/perspectiva, vistas frontal/lateral/superior, órbita, pan, enquadrar e bloquear câmera sem conflitar com caneta/atalhos 2D.
- [ ] #3 Inspector permite editar proporções, joints e poses; distinguir opacidade da camada de transparência dos materiais e oferecer visual neutro e aramado.
<!-- AC:END -->
