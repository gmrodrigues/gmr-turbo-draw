---
id: DRAW-86
title: Definir clipes nomeados e tempos para exportação
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - exportacao
  - assets
milestone: m-9
dependencies:
  - DRAW-84
references:
  - scripts/ui/timeline.gd
  - scripts/animation/playback.gd
priority: high
ordinal: 78500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Editar intervalos da timeline com nomes de animação, FPS e loop, preservando exposições.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Criar, editar, excluir e pré-visualizar clipes como idle, andar e atacar; validar nomes únicos e intervalos válidos.
- [ ] #2 Documentos antigos recebem clipe padrão com sequência inteira, FPS e loop existentes, sem alterar duração dos quadros.
- [ ] #3 Salvar/reabrir, histórico e alterações da timeline mantêm limites válidos; exclusão de quadros ajusta intervalos de modo documentado e reversível.
<!-- AC:END -->
