---
id: DRAW-23
title: Usar Alt como borracha temporária com retorno à ferramenta anterior
status: Done
assignee:
  - Codex
created_date: '2026-12-05T22:07:00Z'
updated_date: '2026-12-05T22:14:00Z'
labels:
  - desenho
dependencies: []
documentation:
  - docs/validation/EDITOR_CONTROLS.md
priority: high
ordinal: 23000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Segurar Alt ativa e destaca a borracha, soltá-lo retorna à ferramenta selecionada. Deve funcionar em desenho final, esboço Ctrl+Alt e mudanças durante um gesto; perda de foco remove o estado temporário.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Alt ativa a borracha sem substituir a ferramenta persistente e soltar restaura pincel ou borracha anterior.
- [x] #2 Entrada de ponteiro apaga o canal correto, inclusive Ctrl+Alt no esboço, com histórico.
- [x] #3 Mudanças durante gesto e perda de foco encerram/restauram corretamente os trechos e o destaque visual.
- [x] #4 Testes de entrada/renderização e pacote Linux verificam o comportamento.
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Implementado e validado no conjunto de controles do editor: cores de referência atual/demais, Alt temporário e Espaço para reprodução. 452 verificações headless, 463 gráficas e 47 no pacote Linux aprovadas. Auditoria e capturas em docs/validation/EDITOR_CONTROLS.md.
<!-- SECTION:FINAL_SUMMARY:END -->
