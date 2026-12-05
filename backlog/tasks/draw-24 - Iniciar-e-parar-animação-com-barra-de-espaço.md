---
id: DRAW-24
title: Iniciar e parar animação com barra de espaço
status: Done
assignee:
  - Codex
created_date: '2026-12-05T22:10:00Z'
updated_date: '2026-12-05T22:14:00Z'
labels:
  - animacao
dependencies: []
documentation:
  - docs/validation/EDITOR_CONTROLS.md
priority: high
ordinal: 24000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Espaço alterna reprodução/parada. Ignorar repetição da tecla, campos de texto e diálogos; pan permanece no botão do meio.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Espaço inicia e para prévia sem editar pixels; repetição da tecla não alterna continuamente.
- [x] #2 Atalho funciona com foco nos botões do editor e não intercepta texto ou diálogos.
- [x] #3 Remover conflito com Espaço+arrastar e atualizar instruções; botão do meio mantém pan.
- [x] #4 Testes de entrada e pacote Linux aprovados.
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Implementado e validado no conjunto de controles do editor: cores de referência atual/demais, Alt temporário e Espaço para reprodução. 452 verificações headless, 463 gráficas e 47 no pacote Linux aprovadas. Auditoria e capturas em docs/validation/EDITOR_CONTROLS.md.
<!-- SECTION:FINAL_SUMMARY:END -->
