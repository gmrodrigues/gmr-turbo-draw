---
id: DRAW-89
title: Exportar aparência pronta e materiais para iluminação dinâmica
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - exportacao
  - assets
milestone: m-9
dependencies:
  - DRAW-88
  - DRAW-82
  - DRAW-72
priority: high
ordinal: 81500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Adicionar perfis de saída com diagnóstico de capacidade, incluindo referências 3D renderizadas como 2D.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Perfil pronto incorpora iluminação; dinâmico exporta cor base/normais/reflexo e bloqueadores alinhados por camada/quadro, sem inserir luzes de estudo.
- [ ] #2 Sombra pintada especial exige escolher incorporar à cor ou excluir; falta de mapa e recursos não suportados são informados sem prometer iluminação volumétrica inexistente.
- [ ] #3 Referências 3D saem como sprites com a câmera/pose da M8; não exportar malhas ou rigs e não inventar mapas de normais ausentes.
- [ ] #4 Validar geometria, padding, convenções e tempo idênticos entre canais e exportação sem iluminação duplicada.
<!-- AC:END -->
