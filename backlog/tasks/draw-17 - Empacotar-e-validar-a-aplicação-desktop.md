---
id: DRAW-17
title: Empacotar e validar a aplicação desktop
status: In Progress
assignee:
  - Codex
created_date: '2026-12-05T12:17:00Z'
updated_date: '2026-12-05T18:34:00Z'
labels:
  - distribuicao
milestone: m-4
dependencies:
  - DRAW-16
documentation:
  - README.md
  - docs/distribution.md
  - docs/validation/M5.md
priority: medium
ordinal: 17000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
O usuário precisa executar o editor sem instalar o ambiente de desenvolvimento.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Sistema desktop inicial e versão mínima são definidos e documentados.
- [x] #2 Pacote inicia fora do editor e completa desenho, salvamento e animação.
- [ ] #3 Teste com mesa física e limitações de drivers e plataformas são registrados.
- [x] #4 Instruções de instalação e artefato reproduzível de exportação disponíveis.
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
Exportação release Linux x86_64 Godot 4.7.2 com template oficial fixado; pacote portátil com licença, launcher, instruções e checksums. Validar fora do repo desenho/salvamento/animação e registrar Wacom e limites de plataforma.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Pacote Linux pronto e autotestes aprovados. Nova validação física DRAW-17.3 pendente: CTL-4100 detectada e runtime aberto com diagnóstico local, ainda sem contato/traços. Não confundir evidência física histórica M2 com teste do pacote M5. Não concluir esta tarefa antes de registrar o teste físico.
<!-- SECTION:NOTES:END -->
