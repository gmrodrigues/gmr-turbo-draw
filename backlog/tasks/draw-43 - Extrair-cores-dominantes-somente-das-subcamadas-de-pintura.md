---
id: DRAW-43
title: Extrair cores dominantes somente das subcamadas de pintura
status: Done
assignee:
  - Codex
created_date: '2026-12-06T19:23:00Z'
updated_date: '2026-12-06T19:24:00Z'
labels:
  - desenho
dependencies: []
ordinal: 35000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Paleta ignora traços sombras e esboços e mantém última cor escolhida
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
K-means usa somente a composição das subcamadas de pintura visíveis do quadro ativo, mantendo opacidade e última cor escolhida. Traço, sombra e esboço excluídos. README e ajuda atualizados; 46 verificações específicas headless e gráficas aprovadas.
<!-- SECTION:FINAL_SUMMARY:END -->
