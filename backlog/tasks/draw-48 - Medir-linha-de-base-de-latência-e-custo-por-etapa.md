---
id: DRAW-48
title: Medir linha de base de latência e custo por etapa
status: To Do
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
- [ ] #1 Registrar ambiente, revisão, cenários reproduzíveis, aquecimento e repetições, separando Linux e Web.
- [ ] #2 Medir p50 p95 p99 por etapa, primeiro contato e estado aquecido, memória e alocações relevantes; separar processamento de latência física da caneta.
- [ ] #3 Definir metas justificadas e critérios de não regressão antes das otimizações, com logs versionáveis e diagnóstico opcional.
<!-- AC:END -->
