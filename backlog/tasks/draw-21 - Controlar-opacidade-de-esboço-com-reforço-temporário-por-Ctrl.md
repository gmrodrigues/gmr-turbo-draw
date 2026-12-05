---
id: DRAW-21
title: Controlar opacidade de esboço com reforço temporário por Ctrl
status: Done
assignee:
  - Codex
created_date: '2026-12-05T19:34:00Z'
updated_date: '2026-12-05T19:40:00Z'
labels:
  - desenho
dependencies: []
documentation:
  - docs/validation/SKETCH_OPACITY.md
priority: medium
ordinal: 21000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Controle por camada com padrão 25%; enquanto Ctrl estiver pressionado, mostrar esboços com max(90%, opacidade configurada). Soltar restaura a preferência sem modificar pixels.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Controle de opacidade do esboço no painel inicia em 25% e aceita 0–100%.
- [x] #2 Ctrl aplica max(90%, valor configurado), inclusive 95% e 100%, sem alterar a preferência ou pixels.
- [x] #3 Preferência acompanha camada, duplicação, histórico e salvamento; projetos antigos usam 25%.
- [x] #4 Composição, entrada, renderização e pacote Linux verificados.
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
Opacidade de visualização por camada com padrão 25%, composição max(90%, valor) no override Ctrl, controle percentual no painel, persistência opcional v3 e compatibilidade; testes de pixels, UI, arquivos e renderização.
<!-- SECTION:PLAN:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Controle por camada com padrão 25%, reforço visual max(90%, valor) com Ctrl e indicador da opacidade efetiva. Persistência compatível v3, cópia independente e undo/redo. 391 checks headless, 401 gráficos e 37 no pacote Linux aprovados. Capturas e auditoria em docs/validation/SKETCH_OPACITY.md.
<!-- SECTION:FINAL_SUMMARY:END -->
