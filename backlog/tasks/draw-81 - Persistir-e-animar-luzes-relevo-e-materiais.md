---
id: DRAW-81
title: Persistir e animar luzes relevo e materiais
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
references:
  - scripts/io/project_store.gd
  - scripts/animation/playback.gd
priority: high
ordinal: 73500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Evoluir formato do projeto com leitura compatível e histórico dos novos dados.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Salvar/reabrir preserva luzes, receptores, bloqueadores, mapas e materiais; versões antigas mantêm aparência e dados inválidos/excessivos são rejeitados.
- [x] #2 Desfazer/refazer criação/exclusão e ajustes incluindo pincel de relevo e arrastos; um gesto gera uma operação e cópias não compartilham dados mutáveis.
- [x] #3 Duplicar e alternar quadros e reproduzir preservam estado por quadro sem vazamento de luzes ou materiais; estado sem iluminação também é restaurável.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
O formato v7 grava luzes, receptores, bloqueadores, relevo, normais e material. O traço de mapa é desfeito como gesto e a duplicação mantém mapas independentes. O teste da prévia confirmou que a alteração de iluminação de uma cópia não vaza para os outros quadros. [Relatório M9](../../docs/validation/M9.md).
<!-- SECTION:NOTES:END -->
