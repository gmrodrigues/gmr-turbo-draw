---
id: DRAW-41
title: Recompor sombra somente no quadrado editado durante o gesto
status: Done
assignee:
  - Codex
created_date: '2026-12-06T19:04:00Z'
updated_date: '2026-12-06T19:10:00Z'
labels:
  - desempenho
dependencies: []
ordinal: 33000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Sombreamento recompõe apenas quadrado afetado e mantém pixels externos estáticos
- [x] #2 Ao soltar a caneta, blocos tocados são sincronizados com a composição final
- [x] #3 Undo, redo, borracha de sombra e mudanças de visualização preservam o resultado
- [x] #4 Medição demonstra redução do trabalho em relação à recomposição de blocos inteiros
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Prévia de sombra e borracha de sombra recompõe apenas o quadrado alterado em imagens em cache; restante estático e blocos fora da visualização adiados. Sincronização final, undo/redo e contextos preservados. 758 verificações headless e 769 gráficas passaram; microbenchmark 4×4: 4.096 → 16 pixels por atualização. Evidências em docs/validation/SHADOW_PREVIEW.md.
<!-- SECTION:FINAL_SUMMARY:END -->
