---
id: DRAW-16
title: Medir resposta do desenho e limites de uso
status: Done
assignee:
  - Codex
created_date: '2026-12-05T12:17:00Z'
updated_date: '2026-12-05T18:30:00Z'
labels:
  - distribuicao
milestone: m-4
dependencies:
  - DRAW-8
  - DRAW-15
documentation:
  - README.md
  - docs/performance-plan.md
  - docs/validation/m5/performance.md
priority: medium
ordinal: 16000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Desenhar exige resposta previsível; limites precisam vir de medições.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Cenários de dimensão, camadas e quadros têm consumo de memória e tempo de resposta registrados.
- [x] #2 Metas e ambiente de medição estão documentados antes de avaliar resultados.
- [x] #3 Gargalos encontrados geram tarefas com evidência e prioridade.
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
Executar plano prévio docs/performance-plan.md, medir cenários isolados com relógio monotônico/RSS e gerar resultados; registrar gargalos em tarefas priorizadas.
<!-- SECTION:PLAN:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Plano com metas anterior à execução, cinco cenários isolados, amostras de traço/apresentação/troca, save/load e RSS/pico registrados. Gargalos geraram DRAW-18 e DRAW-19 (prioridade alta). Não mede latência física da caneta. Resultados e limites em docs/validation/m5/performance.md.
<!-- SECTION:FINAL_SUMMARY:END -->
