---
id: DRAW-39
title: Seleção pintada, laço e varinha mágica com S
status: Done
assignee:
  - Codex
created_date: '2026-12-06T18:31:00Z'
updated_date: '2026-12-06T18:39:00Z'
labels:
  - desenho
dependencies: []
ordinal: 31000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 S pinta seleção, marca início e fecha interior ao retornar ao início
- [x] #2 Dois toques selecionam região contígua como varinha mágica
- [x] #3 Seleção limita ferramentas e é independente por quadro, sem contaminar exportações
- [x] #4 Barra de contexto permite limpar ou selecionar tudo por números
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
S pinta seleção por quadro; laço fecha no marcador inicial, dois toques/duplo clique usam varinha mágica. Máscara limita rasterização e balde sem entrar no projeto ou exportação. 731 verificações headless e 742 gráficas passaram; suíte nova com 50 verificações.
<!-- SECTION:FINAL_SUMMARY:END -->
