---
id: DRAW-85
title: Identificar camadas lógicas entre quadros de animação
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - exportacao
  - assets
milestone: m-9
dependencies:
  - DRAW-84
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 77500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Adicionar identidade lógica independente dos IDs locais por quadro, com associação explícita na migração.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Associar a mesma parte entre quadros, incluindo ausência, nome repetido e mudança de ordem/visibilidade; não inferir identidade apenas por nome.
- [ ] #2 Projetos antigos recebem identidade própria por camada e ferramenta para vincular partes entre quadros; duplicação preserva vínculo lógico com dados independentes.
- [ ] #3 Salvar/reabrir e desfazer/refazer associações preserva vínculos e rejeita mapeamentos ambíguos/inválidos.
<!-- AC:END -->
