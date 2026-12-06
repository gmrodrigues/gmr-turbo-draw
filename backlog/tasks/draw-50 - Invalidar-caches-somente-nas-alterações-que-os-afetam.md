---
id: DRAW-50
title: Invalidar caches somente nas alterações que os afetam
status: To Do
assignee: []
created_date: '2026-12-06T23:29:00Z'
labels:
  - desempenho
milestone: m-6
dependencies:
  - DRAW-48
references:
  - scripts/ui/canvas_view.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 42000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Separar invalidação de arte, referências, composição inferior, onion skin e interface. Evitar descartar toda a composição quando apenas cores ou opacidade de rascunho mudam. DRAW-18 continua responsável pela composição e navegação entre quadros densos.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Alterações de cor ou opacidade do rascunho atualizam só os estados e blocos dependentes, mantendo a ordem sob o traço.
- [ ] #2 Testar camada atual, visibilidade, reordenação, troca de quadro, undo redo e documentos para impedir caches desatualizados.
- [ ] #3 Comparar reconstruções de cache, p95 de interação e memória com a linha de base.
<!-- AC:END -->
