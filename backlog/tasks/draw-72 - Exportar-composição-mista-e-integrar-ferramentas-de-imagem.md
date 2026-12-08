---
id: DRAW-72
title: Exportar composição mista e integrar ferramentas de imagem
status: To Do
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies:
  - DRAW-59
  - DRAW-71
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 64500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Unificar saída visual de projetos mistos em PNG e sequência animada. Definir política de rasterização explícita e integração das ferramentas que amostram a composição.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 PNG e sequência reproduzem ordem, câmera, poses, materiais, opacidade e alpha sem incluir manipuladores ou seleção.
- [ ] #2 Exportação aguarda render pronto e funciona em Linux e Web, incluindo cancelamento e erros sem perder documento.
- [ ] #3 Conta-gotas e lupa refletem composição visível; onion skin inclui referência conforme política documentada; paleta automática continua usando somente pintura 2D visível.
- [ ] #4 Oferecer rasterização explícita para nova camada 2D com desfazer, preservando a cena original.
<!-- AC:END -->
