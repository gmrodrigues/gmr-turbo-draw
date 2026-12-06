---
id: DRAW-37
title: Integrar formas e grade à aplicação atual
status: Done
assignee:
  - Codex
created_date: '2026-12-06T18:13:06Z'
labels:
  - integracao
dependencies:
  - DRAW-34
---

## Description

Integrar a PR #1 e as opções numéricas preservando subcamadas, conta-gotas, pressão, autoria e compatibilidade dos projetos.

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Formas funcionam em traço, pintura, sombra e esboço sem sobrepor os atalhos geométricos.
- [x] #2 Conta-gotas, cancelamento e borracha continuam disponíveis.
- [x] #3 Grade e subcamadas sobrevivem ao salvamento; arquivos da main e da PR continuam legíveis.
- [x] #4 IDs do Backlog não colidem e o autor consta em CONTRIBUTORS.md.
- [x] #5 Suítes headless e gráficas passam na versão integrada.
<!-- AC:END -->

## Final Summary

681 verificações headless e 692 gráficas passaram. Integração com formato v6 e correção do encaixe polar. Evidências em docs/validation/PR_INTEGRATION.md. Validação física das formas permanece pendente em DRAW-35.
