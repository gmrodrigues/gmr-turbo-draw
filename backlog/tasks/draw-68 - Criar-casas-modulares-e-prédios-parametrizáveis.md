---
id: DRAW-68
title: Criar casas modulares e prédios parametrizáveis
status: To Do
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies:
  - DRAW-60
  - DRAW-61
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 60500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Biblioteca arquitetônica com módulos de parede, piso, teto/telhado, portas, janelas, escadas e pavimentos.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Montar casa térrea, sobrado e prédio com módulos encaixáveis em grade 3D, mantendo unidades e alinhamento.
- [ ] #2 Ajustar largura, profundidade, pé-direito, andares, aberturas e inclinação do telhado; mover/duplicar módulos e abrir portas/janelas por pivôs.
- [ ] #3 Ocultar telhado/fachada para desenhar interiores e validar contagens extremas sem interseções inválidas ou explosão de memória.
<!-- AC:END -->
