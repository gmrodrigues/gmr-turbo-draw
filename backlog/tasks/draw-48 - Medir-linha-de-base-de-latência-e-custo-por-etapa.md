---
id: DRAW-48
title: Medir linha de base de latência e custo por etapa
status: Done
assignee: []
created_date: '2026-12-06T23:29:00Z'
labels:
  - desempenho
milestone: m-6
dependencies: []
references:
  - scripts/validation/benchmark.gd
  - docs/validation/m5/performance.md
priority: high
ordinal: 40000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Instrumentar entrada, rasterização, composição, preparação de cache, envio de texturas e finalização sem telemetria na execução normal. Reutilizar cenários M5 como referência histórica e acrescentar pincéis amplos, sombra, rascunho sob traço, seleções e contornos longos.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Registrar ambiente, revisão, cenários reproduzíveis, aquecimento e repetições, separando Linux e Web.
- [x] #2 Medir p50 p95 p99 por etapa, primeiro contato e estado aquecido, memória e alocações relevantes; separar processamento de latência física da caneta.
- [x] #3 Definir metas justificadas e critérios de não regressão antes das otimizações, com logs versionáveis e diagnóstico opcional.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Ambiente, revisão, aquecimento, amostras e metas estão no relatório. O Linux tem percentis internos, RSS, memória do Godot e bytes das imagens de trabalho do traço. O Web tem comparação a 1280 × 800 e memória linear WebAssembly. A rodada complementar do Firefox registrou percentis externos por ferramenta, incluindo lupa, paleta, primeiro contato e finalização. [Relatório M7](../../docs/validation/M7.md).
<!-- SECTION:NOTES:END -->
