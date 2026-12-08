---
id: DRAW-84
title: Especificar pacote de assets gmrtd v1 e casos de conformidade
status: To Do
assignee: []
created_date: '2026-12-08T12:57:00Z'
labels:
  - exportacao
  - assets
milestone: m-9
dependencies: []
references:
  - scripts/io/project_store.gd
  - scripts/io/sequence_export.gd
priority: high
ordinal: 76500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Definir fronteira projeto editável/asset, capacidades neutras e regras de validação antes de escrever exportadores.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Documentar ZIP/JSON/PNG, versão, IDs, ordem, coordenadas, pivôs, alpha não premultiplicado, cor sRGB versus dados lineares, normais e tempos em ticks/FPS.
- [ ] #2 Fixar limites de arquivo, imagens, contagens e descompressão e rejeitar caminhos absolutos, travessia, duplicatas, referências quebradas, valores não finitos e versões incompatíveis.
- [ ] #3 Fornecer exemplos válidos e inválidos e matriz de capacidades/fallback explícito; diferenciar recursos obrigatórios e opcionais sem referências a classes de engine.
<!-- AC:END -->
