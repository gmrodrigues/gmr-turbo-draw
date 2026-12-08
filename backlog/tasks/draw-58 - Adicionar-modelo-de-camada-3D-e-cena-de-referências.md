---
id: DRAW-58
title: Adicionar modelo de camada 3D e cena de referências
status: Done
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies:
  - DRAW-57
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 50500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Introduzir tipo de camada preservando projetos e ferramentas 2D. Cena contém IDs estáveis, instâncias, parâmetros, transformações, peças, poses, materiais e câmera.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Criar, nomear, ocultar, ordenar e excluir camada 3D pela mesma pilha das 2D, com opacidade de 0 a 100%.
- [x] #2 Impedir pintura raster acidental na camada 3D e orientar a criar/selecionar uma camada 2D para desenhar sobre ela.
- [x] #3 Definir cópia profunda e validação de IDs, valores finitos, escalas, contagens e referências a peças.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Camada 3D independente na pilha de desenho, com rótulo, visibilidade, ordem, opacidade, remoção, validação de peças e cópia profunda. A entrada raster é bloqueada quando a referência está ativa. [Relatório M8](../../docs/validation/M8.md).
<!-- SECTION:NOTES:END -->
