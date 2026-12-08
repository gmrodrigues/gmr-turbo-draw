---
id: DRAW-60
title: Construir sistema de peças rigs e parâmetros de referência
status: To Do
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies:
  - DRAW-57
  - DRAW-58
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 52500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Criar infraestrutura procedural com peças nomeadas, pivôs, eixos, limites, poses e parâmetros declarativos. Diferenciar escala global, proporções anatômicas/estruturais e pose.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Hierarquia permite selecionar e editar peças sem descolar juntas ao mudar proporções ou posição de seus ancestrais.
- [ ] #2 Parâmetros têm unidade, intervalo, valor padrão e redefinição; poses usam limites de articulação e restauração neutra.
- [ ] #3 Oferecer joints rígidos e suporte esquelético quando necessário; validar IDs estáveis e geração determinística por semente.
<!-- AC:END -->
