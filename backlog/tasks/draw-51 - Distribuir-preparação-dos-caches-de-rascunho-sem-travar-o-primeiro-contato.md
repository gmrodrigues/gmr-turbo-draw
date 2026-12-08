---
id: DRAW-51
title: Distribuir preparação dos caches de rascunho sem travar o primeiro contato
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
  - scripts/model/drawing_document.gd
  - scripts/ui/canvas_view.gd
priority: high
ordinal: 43000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Avaliar preparação incremental de estados inferiores dos blocos visíveis e reutilização entre gestos. Respeitar orçamento por quadro e memória; evitar antecipar composição de todo o documento ou gerar trabalho inútil em blocos fora da visualização.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Medir e reduzir o pico do primeiro contato e da entrada em blocos novos comparado ao estado aquecido.
- [x] #2 Manter resultado equivalente ao compositor de referência com sombra e pintura acima e abaixo do rascunho, sem mostrar pixels incompletos.
- [x] #3 Cancelar ou invalidar preparação obsoleta ao trocar documento quadro camada ou preferências e registrar custo de memória.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
O ensaio CPU confirmou os dois blocos dentro da vista. O p95 de primeiro contato frio caiu de 31,22 para 2,42 ms. A entrada no bloco frio adjacente caiu de 34,64 para 10,71 ms. A medição com espera de frame teve cauda diferente e permanece registrada. [Relatório M7](../../docs/validation/M7.md).
<!-- SECTION:NOTES:END -->
