---
id: DRAW-90
title: Importar gmrtd como cena nativa no Godot
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - exportacao
  - assets
milestone: m-9
dependencies:
  - DRAW-88
  - DRAW-89
priority: high
ordinal: 82500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Plugin EditorImportPlugin produz PackedScene importada com um nó Sprite2D por camada e AnimationPlayer compartilhado; recursos gerados ficam sob controle do importador.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Instalar plugin e importar .gmrtd gera cena instanciável com clipes, tempos, loop, ordem, alpha, pivôs e Marker2D alinhados.
- [ ] #2 CanvasTexture reúne cor/normais/reflexo por quadro e LightOccluder2D representa bloqueadores; trocar canais e visibilidade em trilhas discretas sincronizadas.
- [ ] #3 Recursos sem iluminação usam materiais apropriados; tratar limitação de máscaras da luz direcional explicitamente com isolamento ou diagnóstico, sem ignorar a política do asset.
- [ ] #4 Gerar recursos nativos sem parser GMR no runtime; validar falhas de importação e suportar Godot 4.7/Compatibility como referência.
<!-- AC:END -->
