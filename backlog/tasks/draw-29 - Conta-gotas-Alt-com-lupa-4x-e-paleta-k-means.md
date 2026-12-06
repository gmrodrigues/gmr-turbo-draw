---
id: DRAW-29
title: Conta-gotas Alt com lupa 4x e paleta k-means
status: In Progress
assignee:
  - Codex
created_date: '2026-12-06T10:39:00Z'
labels:
  - desenho
  - cores
dependencies: []
documentation:
  - docs/validation/PICKER_PRESSURE.md
priority: high
ordinal: 25000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Mover borracha temporária para Esc; Alt amostra a arte final com lupa fixa no painel superior direito. Paleta mantém última cor escolhida e clusters dominantes do quadro, com persistência compatível.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Alt escolhe cor sem pintar; Esc apaga e continua cancelando diálogos.
- [ ] #2 Lupa de 4x fora do canvas, paleta limitada e determinística e última cor salva no projeto.
- [ ] #3 Testes e publicação web/desktop aprovados.
<!-- AC:END -->
