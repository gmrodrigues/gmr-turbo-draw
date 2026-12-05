---
id: DRAW-26
title: Exibir esboços por padrão
status: Done
assignee:
  - Codex
created_date: '2026-12-05'
labels:
  - desenho
dependencies: []
priority: medium
---

## Description

Iniciar novos documentos com Exibir esboço da camada e Exibir todos os esboços marcados. Novas camadas iniciam com visibilidade individual ativa. Arquivos salvos continuam respeitando suas preferências explícitas; não alterar a opacidade de referência.

## Acceptance Criteria

- [x] #1 Ambos os checkboxes marcados em novos documentos e visibilidade individual ativa em novas camadas.
- [x] #2 Desmarcar, salvar/reabrir e override Ctrl continuam funcionando.
- [x] #3 Testes headless, gráficos de esboço e pacote aprovados.

## Final Summary

Padrões alterados no modelo, refletidos automaticamente no painel. Fixtures de ocultação agora configuram a preferência explicitamente. 485 verificações headless, 130 da suíte gráfica de esboços e 23 do pacote passaram. Evidências em docs/validation/sketch-defaults/.
