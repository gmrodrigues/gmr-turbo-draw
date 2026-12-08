---
id: DRAW-19
title: Evitar bloqueio prolongado ao salvar e abrir projetos grandes
status: Done
assignee: []
created_date: '2026-12-05T18:29:00Z'
updated_date: '2026-12-06T23:31:00Z'
labels:
  - desempenho
milestone: m-6
dependencies:
  - DRAW-16
  - DRAW-48
documentation:
  - docs/validation/M5.md
priority: high
ordinal: 47500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Medição M5: referência 1024²/8 camadas/12 quadros salva em 2544,5 ms (meta ≤ 2000 ms); 4096²/16/24 salva em 13559,7 ms e abre em 12226,7 ms. Validação integral do temporário e codificação/decodificação de muitos PNGs são síncronas. Evidências: docs/validation/m5/performance/reference.json e large_sparse.json. Investigar fila assíncrona com progresso/cancelamento e otimização sem retirar validações de integridade.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Medir save/load de referência e estresse no protocolo M5 antes/depois.
- [x] #2 Manter arquivo anterior e documento diante de erro ou cancelamento.
- [x] #3 Interface permanece responsiva durante operações longas e informa progresso.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Na referência Linux, salvar e abrir passaram de 1075 e 985 ms para 640 e 525 ms. No grande esparso passaram de 9811 e 9366 ms para 8855 e 7996 ms. A suíte M3 verificou progresso, cancelamento e preservação do arquivo anterior. O teste Web executou o fluxo cooperativo de gravação e abertura. [Relatório M7](../../docs/validation/M7.md).
<!-- SECTION:NOTES:END -->
