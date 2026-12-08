---
id: DRAW-88
title: Implementar exportador neutro de camadas e animações
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - exportacao
  - assets
milestone: m-9
dependencies:
  - DRAW-85
  - DRAW-86
  - DRAW-87
references:
  - scripts/io/sequence_export.gd
  - scripts/io/web_files.gd
priority: high
ordinal: 80500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Separar extração do documento, representação intermediária e escrita atômica do pacote. Começar por sprites 2D sem esperar integração de materiais.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Exportar camadas lógicas, clipes, durações, loop, pivôs e encaixes com ordem e alpha corretos; excluir histórico, caches, rascunhos e auxiliares.
- [ ] #2 Comparar quadros recompostos com origem e validar pacote produzido pelo contrato; manter saída determinística para mesmo conteúdo e opções.
- [ ] #3 Cancelamento/falha preserva arquivo anterior e limpa staging próprio; destino preexistente exige substituição explícita; suportar arquivo Linux e download Web.
<!-- AC:END -->
