---
id: DRAW-75
title: Adicionar luz ambiente pontual e direcional ao desenho
status: Done
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - iluminacao
  - materiais
milestone: m-8
dependencies:
  - DRAW-74
priority: high
ordinal: 67500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Adicionar entidades editáveis de iluminação sem alterar a tinta original.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Criar, duplicar, ocultar e excluir luzes ambiente, pontuais e direcionais; ajustar cor/intensidade e posição, direção e alcance onde aplicáveis.
- [x] #2 Manipuladores e parâmetros usam coordenadas do documento e permanecem alinhados ao fazer zoom, pan e redimensionar janela.
- [x] #3 Comparar alpha, sobreposição de luzes e restauração do estado sem iluminação; luz não afeta interface nem quadriculado de transparência.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Painel e prévia isolada operam com os três tipos de luz. As 17 verificações visuais cobrem pan, zoom, redimensionamento, arrasto pontual, histórico, sobreposição, alfa e restauração do estado desligado. [Relatório M9](../../docs/validation/M9.md).
<!-- SECTION:NOTES:END -->
