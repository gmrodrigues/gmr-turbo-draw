---
id: DRAW-36
title: Grade cartesiana ou polar com ímã
status: Done
assignee:
  - billmask
  - Codex
created_date: '2026-12-05T19:11:00Z'
updated_date: '2026-12-05T19:21:00Z'
labels:
  - desenho
milestone: m-5
dependencies:
  - DRAW-18
documentation:
  - README.md
  - docs/validation/M6.md
  - docs/project-format.md
priority: medium
type: feature
ordinal: 19000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Desenho técnico precisa de referência e alinhamento. O usuário escolhe entre coordenadas cartesianas e polares e decide se os pontos das formas são atraídos pela grade (ímã).
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Usuário alterna entre grade cartesiana (espaçamento X/Y) e polar (origem, passo de raio e de ângulo); a grade pode ser exibida ou ocultada.
- [x] #2 Posição do cursor é mostrada no sistema escolhido: (x, y) em pixels ou (r, θ) relativo à origem polar.
- [x] #3 Ímã da grade pode ser ligado ou desligado na interface e por atalho; ligado, pontos de início e fim das formas encaixam na interseção mais próxima.
- [x] #4 Grade e indicador de encaixe são apenas visualização: não alteram pixels nem aparecem em exportações.
- [x] #5 Configuração da grade e do ímã é salva no projeto com versão de formato compatível com arquivos anteriores.
- [x] #6 Encaixe cartesiano e polar, zoom, limites da página e ida e volta do projeto são verificados e documentados.
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
Grade como estado do documento (modo, visível, ímã, espaçamentos, origem, passos polares) com encaixe cartesiano/polar e leitura (x,y)/(r,θ), y para cima a partir da origem. CanvasView desenha grade, eixos e indicador de encaixe apenas na visualização. Painel GRADE e atalhos 4/5 nas formas, 1/2 no pincel e na borracha. Formato .tdraw v6 com objeto grid validado e leitura v1–v5 com padrão. Alterar grade marca documento como modificado sem entrar no histórico.
<!-- SECTION:PLAN:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Grade cartesiana ou polar como estado do documento, com encaixe (ímã) no início e no fim das formas, leitura x·y ou r·θ relativa à origem com Y para cima, painel GRADE e atalhos 4/5 nas formas, 1/2 no pincel e na borracha. O .tdraw passa a v6 com o objeto grid validado; v1–v5 abrem com a grade padrão. A grade só existe na visualização, não entra em exportações e, quando alterada, marca o projeto como modificado sem entrar no histórico. Evidências em docs/validation/M6.md.
<!-- SECTION:FINAL_SUMMARY:END -->
