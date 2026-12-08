---
id: DRAW-96
title: Configurar borda difusa nas ferramentas do painel esquerdo
status: Done
assignee: []
created_date: '2026-12-08T19:48:00Z'
updated_date: '2026-12-08T19:49:00Z'
labels: []
dependencies: []
type: enhancement
ordinal: 88500
---

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Painel esquerdo oferece ajustes de borda e opacidade para o pincel.
- [x] #2 Desenho e relevo compartilham a ferramenta, com borda firme no desenho e difusa no relevo por padrão, ajustáveis por modo.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
O painel esquerdo oferece Borda difusa (0–100%) junto à Opacidade. Desenho e relevo usam a mesma pressão e opacidade, com ajustes de borda independentes. A seleção do canal e Q atualizam o controle. Verificado em 20 suítes headless e 51 verificações gráficas da prévia, todas sem falhas.
<!-- SECTION:NOTES:END -->
