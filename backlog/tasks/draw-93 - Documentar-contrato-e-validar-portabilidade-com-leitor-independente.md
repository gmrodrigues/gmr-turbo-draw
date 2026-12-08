---
id: DRAW-93
title: Documentar contrato e validar portabilidade com leitor independente
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - exportacao
  - assets
milestone: m-9
dependencies:
  - DRAW-84
  - DRAW-88
  - DRAW-89
  - DRAW-90
priority: high
ordinal: 85500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Publicar especificação, amostras e leitor de referência fora da API Godot; implementar somente adaptador Godot nesta milestone.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Leitor Python de referência valida pacote e lista/recompõe camadas e tempos sem Godot instalado.
- [ ] #2 Documentar interface de adaptador, conversão de coordenadas/normais/tempos, capacidades e erros; contrato não exige classes ou serialização Godot.
- [ ] #3 Executar os mesmos fixtures válidos/inválidos no leitor e importador e conferir resultados, incluindo alpha, ausências de camada e durações variáveis.
<!-- AC:END -->
