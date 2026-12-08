---
id: DRAW-94
title: Validar assets em jogo Godot desktop e Web
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - exportacao
  - assets
milestone: m-9
dependencies:
  - DRAW-92
  - DRAW-93
  - DRAW-91
references:
  - bin/test.sh
  - docs/validation
priority: high
ordinal: 86500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Projeto de exemplo exercita importação, animações, iluminação móvel e encaixes em assets reais. Encerrar com evidências e instruções reproduzíveis.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Instanciar personagem com clipes, camadas independentes, pivô nos pés e acessório encaixado; validar durações desiguais, loop e troca de animação sem dessincronização.
- [ ] #2 Comparar perfil pronto com Turbo Draw e testar perfil dinâmico sob luzes móveis, materiais, alpha e bloqueadores sem iluminar traço protegido indevidamente.
- [ ] #3 Reexportar e reimportar preservando personalizações e testar pacote corrompido; testar asset proveniente de referência 3D rasterizada.
- [ ] #4 Executar jogo exportado desktop e Web, regressão dos exportadores PNG/sequência e registrar custos de importação/runtime e limitações; concluir só com documentação e critérios atendidos.
<!-- AC:END -->
