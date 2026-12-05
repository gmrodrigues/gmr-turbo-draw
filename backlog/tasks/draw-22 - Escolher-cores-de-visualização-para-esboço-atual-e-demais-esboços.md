---
id: DRAW-22
title: Escolher cores de visualização para esboço atual e demais esboços
status: Done
assignee:
  - Codex
created_date: '2026-12-05T22:00:00Z'
updated_date: '2026-12-05T22:14:00Z'
labels:
  - desenho
dependencies: []
documentation:
  - docs/validation/EDITOR_CONTROLS.md
priority: medium
ordinal: 22000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Dois ColorPicker nas opções de esboço: camada atual azul-claro vivo e demais esboços laranja-claro vivo. Aplicação visual não destrutiva, mantendo opacidade 25% e reforço Ctrl.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Dois seletores no painel com padrões azul-claro vivo e laranja-claro vivo.
- [x] #2 Trocar camada/quadro muda corretamente qual esboço usa cada cor, preservando alfa/opacidade e pixels.
- [x] #3 Cores escolhidas têm histórico, persistência e compatibilidade com arquivos anteriores.
- [x] #4 PNG e sequência continuam sem esboços; testes de interface, composição e pacote aprovados.
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Implementado e validado no conjunto de controles do editor: cores de referência atual/demais, Alt temporário e Espaço para reprodução. 452 verificações headless, 463 gráficas e 47 no pacote Linux aprovadas. Auditoria e capturas em docs/validation/EDITOR_CONTROLS.md.
<!-- SECTION:FINAL_SUMMARY:END -->
