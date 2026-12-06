---
id: DRAW-53
title: Atualizar paleta somente quando a pintura relevante mudar
status: To Do
assignee: []
created_date: '2026-12-06T23:29:00Z'
labels:
  - desempenho
milestone: m-6
dependencies:
  - DRAW-48
references:
  - scripts/drawing/color_clusters.gd
  - scripts/ui/color_history.gd
priority: medium
ordinal: 45000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Substituir a atualização indiscriminada por alterações relevantes da pintura e do quadro visível. Avaliar cache de amostras ou histogramas por bloco, atualizando só os blocos alterados e mantendo o algoritmo determinístico.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 K-means continua usando exclusivamente as subcamadas de pintura visíveis do quadro atual; sombra traço e rascunho nunca entram na extração e a última cor permanece separada.
- [ ] #2 Editar apenas traço rascunho sombra ou seleção não dispara nova extração; pintura, undo redo, visibilidade, opacidade, ordem, importação e troca de quadro atualizam corretamente quando afetam a pintura.
- [ ] #3 Comparar custo da extração e frequência de atualizações com a linha de base, mantendo limites de amostragem e ordenação determinística.
<!-- AC:END -->
