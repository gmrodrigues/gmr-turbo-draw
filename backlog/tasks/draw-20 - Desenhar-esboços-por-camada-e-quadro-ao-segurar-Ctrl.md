---
id: DRAW-20
title: Desenhar esboços por camada e quadro ao segurar Ctrl
status: Done
assignee:
  - Codex
created_date: '2026-12-05T19:16:00Z'
updated_date: '2026-12-05T19:27:00Z'
labels:
  - desenho
dependencies: []
documentation:
  - README.md
  - docs/validation/SKETCHES.md
priority: high
ordinal: 20000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Cada camada de cada quadro possui um canal independente de esboço sobre a camada. Ctrl direciona desenho/borracha ao esboço e mostra temporariamente todos os esboços do quadro. Dois checkboxes abaixo de Camada visível: Exibir esboço da camada e Exibir todos os esboços. Integrar histórico, duplicação, persistência e compatibilidade; excluir referências da exportação final.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Ctrl desenha/apaga no esboço independente da camada e do quadro, sem alterar pixels finais.
- [x] #2 Checkboxes na posição solicitada controlam esboço da camada e todos; Ctrl mostra todos temporariamente e soltar restaura preferências.
- [x] #3 Undo/redo, exclusão e duplicação preservam esboços independentes.
- [x] #4 Salvar/reabrir mantém esboços e visibilidade, projetos antigos abrem; PNG e sequência não incluem esboços.
- [x] #5 Testes de entrada, pixels, arquivos e renderização validam o comportamento e a janela mínima.
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
Adicionar canal esparso por camada, alvo do traço fixado por trecho Ctrl, visibilidade individual/global com override transitório do teclado; formato v3 compatível v1/v2; testes de entrada e visualização, reconstruir pacote.
<!-- SECTION:PLAN:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Implementados esboços independentes por camada/quadro, Ctrl temporário e troca de canal durante gesto, checkboxes na posição solicitada, histórico e cópia independente. Formato v3 lê v1/v2 e preserva preferências; exportações excluem esboços. Aprovados 361 checks headless, 367 gráficos, cópia limpa e 33 checks no pacote Linux atualizado. Auditoria e capturas em docs/validation/SKETCHES.md.
<!-- SECTION:FINAL_SUMMARY:END -->
