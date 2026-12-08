---
id: DRAW-54
title: Reutilizar composição da arte final no conta-gotas e lupa
status: Done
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
- [x] #1 Movimentos na mesma região estática reutilizam blocos; mudanças da arte e de quadro ou visibilidade invalidam os blocos corretos.
- [x] #2 Cor escolhida e lupa correspondem à arte final com sombra, alfa e camadas, sem rascunho nem onion skin.
- [x] #3 Medir p95 da amostragem e da lupa, quantidade de composições e memória antes e depois.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
A suíte Picker verificou reutilização, invalidação, troca de quadro, visibilidade e pixels da arte final. A lupa passou de 8,756 para 0,872 ms p95 e de 200 para zero composições após aquecimento. A amostragem pontual ficou em 0,015 ms p95. O cache usa até 1 MiB de dados RGBA8. [Relatório M7](../../docs/validation/M7.md).
<!-- SECTION:NOTES:END -->
