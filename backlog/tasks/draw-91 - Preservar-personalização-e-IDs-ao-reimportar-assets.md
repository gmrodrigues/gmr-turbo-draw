---
id: DRAW-91
title: Preservar personalização e IDs ao reimportar assets
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - exportacao
  - assets
milestone: m-9
dependencies:
  - DRAW-90
priority: high
ordinal: 83500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Estabelecer fronteira entre cena gerada e cena consumidora, usando IDs lógicos estáveis para nomes de nós.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Reexportar atualiza texturas/clipes sem alterar caminhos de partes que mantêm identidade, mesmo ao renomear rótulo de exibição.
- [ ] #2 Cenas que instanciam o asset mantêm scripts, colisões, componentes e acessórios próprios; documentar alterações que pertencem ao recurso gerado.
- [ ] #3 Validar adicionar/remover/reordenar partes, mudança de pivô e pacote inválido; não apagar cena consumidora nem substituir importação válida por saída parcial.
<!-- AC:END -->
