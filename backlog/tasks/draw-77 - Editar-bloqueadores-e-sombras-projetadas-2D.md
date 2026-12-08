---
id: DRAW-77
title: Editar bloqueadores e sombras projetadas 2D
status: Done
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - iluminacao
  - materiais
milestone: m-8
dependencies:
  - DRAW-75
  - DRAW-76
priority: high
ordinal: 69500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Criar e editar polígonos de oclusão; geração por alpha ocorre por comando explícito, com prévia.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Desenhar, mover, editar e remover vértices e polígonos; gerar contorno a partir do alpha com parâmetros de simplificação e prévia antes de aplicar.
- [x] #2 Ajustar participação nas sombras, cor e suavização; validar contornos côncavos, transparência parcial e camadas ocultas.
- [x] #3 Documentar limite das sombras direcionais infinitas e distinguir altura virtual de luz de profundidade real; definir limites de complexidade com base nas medições.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
A checagem visual cobre sombra, opacidade, cor, suavização e exclusão do bloqueador derivado de camada oculta. A versão integrada foi medida com até oito luzes, 32 arestas e suavização em Linux e Web. O relatório delimita altura virtual, raios direcionais e o orçamento de geometria. [Relatório M9](../../docs/validation/M9.md).
<!-- SECTION:NOTES:END -->
