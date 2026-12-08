---
id: DRAW-100
title: Corrigir atualização da prévia iluminada ao desenhar
status: Done
assignee: []
created_date: '2026-12-08T20:25:00Z'
updated_date: '2026-12-08T20:26:00Z'
labels: []
dependencies: []
type: bug
ordinal: 92500
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Um traço contínuo na prévia iluminada aceita o retângulo de dano e atualiza a imagem sem erros.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
A prévia agora distingue invalidação total e retângulos de dano por tipo, combina retângulos pendentes e preserva invalidações totais. Teste gráfico confirmou o traço contínuo no render iluminado. 20 suítes headless e 73 verificações gráficas passaram sem erros.
<!-- SECTION:NOTES:END -->
