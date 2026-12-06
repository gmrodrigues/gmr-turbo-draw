---
id: DRAW-34
title: Opções numéricas por ferramenta e barra de contexto
status: Done
assignee:
  - Codex
created_date: '2026-12-06T13:00:00Z'
labels:
  - usabilidade
dependencies: []
---

## Description

Remover o uso de Shift/Alt nas opções geométricas da PR #1 e apresentar atalhos numéricos e estados em uma barra de contexto da ferramenta ativa.

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Modificadores das formas usam números sem sobrepor Shift/Alt.
- [x] #2 Barra de contexto mostra opções e estados conforme a ferramenta.
- [x] #3 Campos e diálogos não acionam atalhos; prévia permite alternar opções antes de confirmar.
- [x] #4 Zoom de 100% permanece acessível por 0; layout mínimo preservado.
<!-- AC:END -->

## Final Summary

Implementado na branch de teste da PR. Passaram 411 verificações headless e 414 gráficas. Evidências em docs/validation/CONTEXT_OPTIONS.md. Créditos do autor mantidos em CONTRIBUTORS.md.
