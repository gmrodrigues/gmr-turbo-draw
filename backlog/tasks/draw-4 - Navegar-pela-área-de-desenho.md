---
id: DRAW-4
title: Navegar pela área de desenho
status: Done
assignee:
  - Codex
created_date: '2026-12-05T12:17:00Z'
updated_date: '2026-12-05T22:14:00Z'
labels:
  - fundacao
milestone: m-0
dependencies:
  - DRAW-3
documentation:
  - README.md
priority: high
ordinal: 4000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Inspecionar detalhes e a página inteira deve ser possível sem modificar o documento.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Zoom mantém o ponto sob o cursor estável e respeita limites documentados.
- [x] #2 Pan permite mover a visualização sem alterar o conteúdo.
- [x] #3 Ajustar à janela e retornar a 100% funcionam após redimensionamento.
- [x] #4 Atalhos e verificação manual de navegação documentados.
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
Adicionar transformação temporária ao CanvasView: zoom ancorado no cursor de 5% a 1600%, pan com meio ou Espaço+esquerdo, ajuste e 100%. Integrar botões e atalhos sem interferir em campos e diálogos. Testar geometria, limites, resize e eventos.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Atualização por solicitação do usuário em DRAW-24: Espaço passa a iniciar/parar animação, substituindo o antigo Espaço+esquerdo. Pan permanece pelo botão do meio. O registro original da M1 é histórico.
<!-- SECTION:NOTES:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Zoom 5%-1600% ancorado no cursor, pan pelo meio ou Espaço+esquerdo, ajuste F e 100% pela tecla 1 implementados. Eventos sintéticos verificam navegação sem alterar documento e comportamento após resize; capturas renderizadas inspecionadas.
<!-- SECTION:FINAL_SUMMARY:END -->
