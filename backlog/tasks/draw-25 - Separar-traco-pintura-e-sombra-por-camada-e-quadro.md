---
id: DRAW-25
title: Separar traço pintura e sombra por camada e quadro
status: Done
assignee:
  - Codex
created_date: '2026-12-05'
labels:
  - desenho
  - camadas
dependencies: []
documentation:
  - docs/validation/PLANES.md
priority: high
---

## Description

Cada camada possui pintura abaixo do traço e máscara de sombra acima. Shift pinta com resposta à pressão mais ampla; Tab aplica sombra/brilho pela média do valor HSV abaixo com o valor escolhido. Ctrl mantém o esboço independente.

## Acceptance Criteria

- [x] #1 Traço é o destino padrão; Shift pinta sempre abaixo, com diâmetro máximo 4x e curva quadrática da pressão.
- [x] #2 Tab cria máscara não destrutiva, altera somente valor pela média e mantém transparência.
- [x] #3 Histórico, apagar, duplicar quadros, formato v4 e exportação preservam os canais.
- [x] #4 Testes automatizados headless, gráficos e pacote passam; controles documentados.

## Final Summary

Implementado em todas as camadas/quadros. 483 verificações headless, 494 gráficas e 47 de pacote sem falhas. Registro e limites da validação em docs/validation/PLANES.md.

Ajuste de sensibilidade: curva quadrática substitui raiz da pressão, permitindo ponta fina com toque leve e ampliação progressiva até 4x o tamanho. Cinco verificações adicionais cobrem pressões leve/média/alta e variação contínua no gesto.
