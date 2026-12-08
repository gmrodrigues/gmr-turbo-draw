---
id: DRAW-73
title: Validar biblioteca 3D fluxo de uso e desempenho Linux Web e Wacom
status: To Do
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies:
  - DRAW-63
  - DRAW-64
  - DRAW-65
  - DRAW-66
  - DRAW-67
  - DRAW-68
  - DRAW-69
  - DRAW-70
  - DRAW-71
  - DRAW-72
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 65500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Encerrar M8 somente com cada família entregue, evidência visual e interativa e comparação de desempenho contra linha de base. Não confundir testes de modelo com validação de renderização/uso.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Executar checklist de todos os presets: inserir, ajustar parâmetros nos limites, posar peças, redefinir, duplicar, salvar/reabrir e comparar vistas e exportações.
- [ ] #2 Validar fluxo criar camada/inserir/posar/transparência/desenhar por cima/exportar em Linux e Web com layout utilizável, foco de campos, atalhos e mensagens em português.
- [ ] #3 Comparar p50/p95/p99, memória e recursos GPU em cenas 0/1/10/50 objetos e múltiplas camadas; registrar limites práticos e regressões 2D.
- [ ] #4 Executar regressão existente e sessão física Wacom CTL-4100, separando resultados automatizados, inspeção visual e teste físico; documentar uso e limitações reais.
<!-- AC:END -->
