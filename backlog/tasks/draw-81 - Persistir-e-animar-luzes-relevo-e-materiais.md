---
id: DRAW-81
title: Persistir e animar luzes relevo e materiais
status: To Do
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
- [ ] #1 Salvar/reabrir preserva luzes, receptores, bloqueadores, mapas e materiais; versões antigas mantêm aparência e dados inválidos/excessivos são rejeitados.
- [ ] #2 Desfazer/refazer criação/exclusão e ajustes incluindo pincel de relevo e arrastos; um gesto gera uma operação e cópias não compartilham dados mutáveis.
- [ ] #3 Duplicar e alternar quadros e reproduzir preservam estado por quadro sem vazamento de luzes ou materiais; estado sem iluminação também é restaurável.
<!-- AC:END -->
