---
id: DRAW-29
title: Conta-gotas Alt com lupa 4x e paleta k-means
status: Done
assignee:
  - Codex
created_date: '2026-12-06T10:39:00Z'
updated_date: '2026-12-06T10:52:00Z'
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
- [x] #1 Alt escolhe cor sem pintar; Esc apaga e continua cancelando diálogos.
- [x] #2 Lupa de 4x fora do canvas, paleta limitada e determinística e última cor salva no projeto.
- [x] #3 Testes e publicação web/desktop aprovados.
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Implementado e publicado no commit 2a84ac2, Actions 47640260491. 549 verificações headless, 560 gráficas, Chromium e 26 checks em cada pacote Linux/AppImage aprovados. Registro em docs/validation/PICKER_PRESSURE.md.
<!-- SECTION:FINAL_SUMMARY:END -->
