---
id: DRAW-35
title: Desenhar formas geométricas
status: In Progress
assignee:
  - billmask
  - Codex
created_date: '2026-12-05T19:10:00Z'
updated_date: '2026-12-05T19:21:00Z'
labels:
  - desenho
milestone: m-5
dependencies:
  - DRAW-9
  - DRAW-10
documentation:
  - README.md
  - docs/validation/M6.md
  - docs/architecture.md
priority: medium
type: feature
ordinal: 18000
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Formas regulares são difíceis de traçar à mão livre. O usuário escolhe a forma num item da interface e a desenha com clique e arrasto da caneta (Wacom) ou do mouse, usando o mesmo motor de traços, cor, tamanho, opacidade e camada ativa.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [x] #1 Paleta na tela oferece reta, retângulo, quadrado, losango, triângulo, círculo e elipse, com atalho e estado selecionado visíveis.
- [x] #2 Clique e arrasto com caneta ou mouse define a forma pela caixa ou pelo raio, com prévia que não altera pixels até soltar.
- [x] #3 1 alterna proporção (reta a 45°, quadrado, círculo, losango e triângulo regulares) e 2 alterna desenho a partir do centro.
- [x] #4 Formas respeitam cor, tamanho, opacidade, contorno ou preenchimento e afetam somente a camada ativa, recortadas à página.
- [x] #5 Cada forma é uma operação de desfazer; Esc ou perda de foco cancela a prévia sem alterar o documento.
- [ ] #6 Pixels de cada forma, modificadores, bordas e histórico são verificados; teste físico com a Wacom registrado e atalhos documentados.
<!-- AC:END -->

## Implementation Plan

<!-- SECTION:PLAN:BEGIN -->
Criar módulo Shape com geometria das sete formas (1 regular/45°, 2 centro) e rasterizar contorno pelo motor Stroke e preenchimento por varredura com antialiasing, numa única operação de histórico. CanvasView ganha modo forma: clique e arrasto inicia na página, prévia desenhada fora dos pixels, Esc/perda de foco/ações do editor cancelam. Paleta no painel de ferramentas com atalhos e opção Preencher. Testes M6 por pixels, modificadores, bordas, histórico e eventos; teste físico Wacom registrado pelo usuário.
<!-- SECTION:PLAN:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
Implementado: scripts/drawing/shape.gd (geometria e rasterização), Stroke.fill_polygon, modo forma no CanvasView e paleta FORMAS no editor. Suíte tests/m6_test.gd cobre pixels, modificadores, bordas, histórico e eventos; 386/389 verificações aprovadas. Pendente: AC #6 exige teste físico com a Wacom CTL-4100 (clique e arrasto com a caneta, opções numéricas, Esc, ponta/botão lateral como borracha), registrado pelo usuário em docs/validation/M6.md.
<!-- SECTION:NOTES:END -->
