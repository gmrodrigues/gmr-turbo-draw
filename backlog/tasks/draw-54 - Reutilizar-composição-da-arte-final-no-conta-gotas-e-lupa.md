---
id: DRAW-54
title: Reutilizar composição da arte final no conta-gotas e lupa
status: To Do
assignee: []
created_date: '2026-12-06T23:29:00Z'
labels:
  - desempenho
milestone: m-6
dependencies:
  - DRAW-48
  - DRAW-50
references:
  - scripts/ui/canvas_view.gd
priority: medium
ordinal: 46000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Manter cache próprio da arte final para amostragem e lupa 4x, distinto da visualização com rascunhos e onion skin. Evitar recompor novamente os mesmos blocos em movimentos sucessivos sobre uma área estática.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Movimentos na mesma região estática reutilizam blocos; mudanças da arte e de quadro ou visibilidade invalidam os blocos corretos.
- [ ] #2 Cor escolhida e lupa correspondem à arte final com sombra, alfa e camadas, sem rascunho nem onion skin.
- [ ] #3 Medir p95 da amostragem e da lupa, quantidade de composições e memória antes e depois.
<!-- AC:END -->
