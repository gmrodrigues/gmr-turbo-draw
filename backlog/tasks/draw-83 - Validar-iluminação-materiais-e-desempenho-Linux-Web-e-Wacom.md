---
id: DRAW-83
title: Validar iluminação materiais e desempenho Linux Web e Wacom
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - iluminacao
  - materiais
milestone: m-8
dependencies:
  - DRAW-82
references:
  - bin/test.sh
  - docs/validation
priority: high
ordinal: 75500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Encerrar M9 com documentação de uso, resultados comparáveis e limitações verificadas.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Executar regressão de pintura, traço, sombra, alpha, histórico, arquivos e animação, com capturas em zoom/pan e bordas de blocos.
- [ ] #2 Comparar p50/p95/p99 e memória contra linha de base nos mesmos cenários e plataformas; registrar metas e eventuais desvios.
- [ ] #3 Validar interface e exportações em Linux e Web e registrar sessão física Wacom separada de testes sintéticos e inspeção visual.
- [ ] #4 Publicar exemplos de materiais/iluminação e evidências de todos os critérios; não marcar Done apenas por sucesso headless.
<!-- AC:END -->
