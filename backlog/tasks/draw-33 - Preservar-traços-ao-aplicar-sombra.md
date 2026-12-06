---
id: DRAW-33
title: Preservar traços ao aplicar sombra
status: Done
assignee:
  - Codex
created_date: '2026-12-06T12:18:00Z'
updated_date: '2026-12-06T12:20:00Z'
labels: []
dependencies: []
ordinal: 29000
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Sombra afeta somente pintura, preservando traços próprios e inferiores
- [x] #2 Bordas semitransparentes e ordem das camadas permanecem corretas
- [x] #3 Conta-gotas e exportação usam a mesma composição
<!-- AC:END -->

## Final Summary

<!-- SECTION:FINAL_SUMMARY:BEGIN -->
Composição separa pintura de traços e esboços preservados; mantém oclusão entre camadas, bordas semitransparentes e valor HSV previsível. 554 verificações headless e 565 gráficas passaram. Evidências em docs/validation/SHADOW_INK.md.
<!-- SECTION:FINAL_SUMMARY:END -->
