---
id: DRAW-27
title: Guia básico tutorial e créditos
status: Done
assignee:
  - Codex
created_date: '2026-12-05'
labels:
  - usabilidade
dependencies: []
priority: high
---

## Description

Exibir guia ao abrir o aplicativo, com Fechar guia ou Fazer tutorial. Ensinar as subcamadas por exercícios em folha independente. Completar atalhos laterais e README. Incluir créditos Glauber Machado Rodrigues, 2026, dedicado aos filhos Eduardo e Guilherme.

## Acceptance Criteria

- [x] #1 Guia inicial reabre por Ajuda/F1 e mostra os créditos.
- [x] #2 Tutorial acompanha esboço, traço, pintura por baixo e sombra; libera avanço após gesto correto.
- [x] #3 Folha temporária preserva documento, histórico e caminho existentes; pode sair e reiniciar.
- [x] #4 Ctrl/Alt constam ao lado de Shift/Tab; README explica o uso básico.
- [x] #5 Diálogos cabem em 960x640 e testes headless/gráficos passam.

## Final Summary

19 verificações específicas aprovadas em ambos os modos. Capturas em docs/validation/guide/. Tutorial usa o mesmo canvas e modelo do editor, com folha própria e controles de tamanho e cor.
