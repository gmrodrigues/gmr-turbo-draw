---
id: DRAW-59
title: Compor render 3D transparente entre camadas 2D
status: Done
assignee: []
created_date: '2026-12-08T12:40:00Z'
labels:
  - 3d
  - referencias
milestone: m-7
dependencies:
  - DRAW-57
  - DRAW-58
references:
  - scripts/model/drawing_layer.gd
  - scripts/model/drawing_document.gd
priority: high
ordinal: 51500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Renderizar cenas 3D com fundo transparente e integrá-las à composição, sem ler de volta toda a GPU a cada movimento da caneta. Camadas são compostas por ordem; profundidade entre objetos pertence à cena de cada camada.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Verificar ocultação, opacidade 0/40/100%, bordas com alpha e múltiplas camadas intercaladas sem fundo preto ou halos.
- [x] #2 Manter enquadramento alinhado ao documento ao fazer zoom, pan, redimensionar janela e alternar quadros.
- [x] #3 Atualizar render/cache apenas quando necessário, liberar recursos ao excluir/fechar e evitar viewport 3D em documentos exclusivamente 2D.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Exemplo com duas referências entre camadas 2D e verificação de pan, zoom, tamanho de janela, alfa, opacidade a 0/40/100%, ocultação e liberação de cache. A cena usa um viewport isolado. [Relatório M8](../../docs/validation/M8.md).
<!-- SECTION:NOTES:END -->
