---
id: DRAW-82
title: Exportar iluminação e integrar prévia em documentos mistos
status: Done
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - iluminacao
  - materiais
milestone: m-8
dependencies:
  - DRAW-80
  - DRAW-81
  - DRAW-59
  - DRAW-71
  - DRAW-72
references:
  - scripts/io/image_io.gd
  - scripts/io/sequence_export.gd
priority: high
ordinal: 74500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Unificar PNG, sequência e canais de materiais com a composição visual; integração 3D reutiliza M8.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 PNG e sequência reproduzem luzes, ordem de camadas, sombras e transparência; render é aguardado antes de capturar cada quadro.
- [x] #2 Disponibilizar cor base e mapas alinhados separadamente da aparência iluminada; excluir auxiliares, rascunhos e interface.
- [x] #3 Conta-gotas e lupa amostram resultado visível; paleta automática continua baseada somente na pintura visível, sem iluminação.
- [x] #4 Em projetos mistos, luzes 2D e 3D permanecem isoladas e exportação não aplica iluminação duas vezes; não presumir sombras automáticas entre mundos 2D e 3D.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
A prévia, o PNG e a sequência intercalam a referência 3D com a iluminação 2D isolada. As verificações mistas preservam RGB, alfa, sombra, ordenação e render ao cancelar. O ZIP de canais preserva cor base e mapas 2D. [Relatório M9](../../docs/validation/M9.md).
<!-- SECTION:NOTES:END -->
