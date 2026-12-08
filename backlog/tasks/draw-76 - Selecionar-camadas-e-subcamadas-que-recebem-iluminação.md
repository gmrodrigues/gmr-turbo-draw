---
id: DRAW-76
title: Selecionar camadas e subcamadas que recebem iluminação
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - iluminacao
  - materiais
milestone: m-8
dependencies:
  - DRAW-74
  - DRAW-75
priority: high
ordinal: 68500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Preservar a separação de pintura e traço durante a renderização; permitir política explícita por camada.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Pintura recebe luz por padrão; traço só recebe por opção; rascunho, grade e seleção não recebem nem alteram os mapas exportados.
- [ ] #2 Verificar duas camadas com políticas distintas sob luz pontual e direcional, incluindo visibilidade e opacidade.
- [ ] #3 Sombra artística existente mantém a semântica atual e não é substituída automaticamente por sombra projetada.
<!-- AC:END -->
