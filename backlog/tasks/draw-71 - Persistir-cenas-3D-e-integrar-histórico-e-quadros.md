---
id: DRAW-71
title: Persistir cenas 3D e integrar histórico e quadros
status: Done
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies:
  - DRAW-58
  - DRAW-60
  - DRAW-62
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 63500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Evoluir .tdraw com migração compatível, limites e validação de dados; preservar parâmetros, hierarquia, poses, câmera e materiais em operações do documento.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Salvar/reabrir projetos mistos preserva aparência e edição; versões antigas continuam abrindo e entradas malformadas/excessivas são rejeitadas sem execução de código.
- [x] #2 Desfazer/refazer criação/exclusão, ordem, transformações, parâmetros, pose, materiais e câmera sem inundar histórico a cada amostra de arrasto.
- [x] #3 Duplicar quadro/camada cria cópias independentes; alternar quadros e reproduzir respeita cenas e câmera de cada quadro, sem compartilhamento mutável acidental.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Projetos v8 preservam hierarquia, pose, material e câmera das referências. O histórico restaura alterações de cena e ordem. Duplicar camada ou quadro não compartilha cache nem estado, e a reprodução espera o render por quadro. [Relatório M8](../../docs/validation/M8.md).
<!-- SECTION:NOTES:END -->
