---
id: DRAW-80
title: Criar painel e presets de iluminação para estudo de volume
status: Done
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - iluminacao
  - materiais
milestone: m-8
dependencies:
  - DRAW-77
  - DRAW-79
priority: high
ordinal: 72500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Fluxo acessível com presets de dia, noite, interior e estudo de volume.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Aplicar presets e editar parâmetros em português com manipuladores, seleção clara e comparação antes/depois sem destruir arte.
- [x] #2 Presets operam em documento 2D e oferecem redefinição; interações não conflitam com atalhos, foco numérico ou desenho com caneta.
- [x] #3 Interface distingue luz ambiente, iluminação de superfície, sombra pintada, sombra projetada e dados de material.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Presets Dia, Noite, Interior e Estudo de volume. O painel distingue sombra pintada de projetada e oferece edição dos canais. A prévia permite comparar com a arte base. Redefinição e histórico foram exercitados. [Relatório M9](../../docs/validation/M9.md).
<!-- SECTION:NOTES:END -->
