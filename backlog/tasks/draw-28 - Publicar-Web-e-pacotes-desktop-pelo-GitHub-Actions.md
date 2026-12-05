---
id: DRAW-28
title: Publicar Web e pacotes desktop pelo GitHub Actions
status: Done
assignee:
  - Codex
created_date: '2026-12-05'
labels:
  - distribuicao
  - ci
dependencies: []
priority: high
---

## Description

Publicar app Web no GitHub Pages e pacotes Linux AppImage/tar.xz, Windows ZIP e macOS universal ZIP. Builds, testes e publicação pelo GitHub Actions; cada main atualiza release contínua, tags v* geram releases versionadas. Adaptar arquivos ao navegador.

## Acceptance Criteria

- [x] #1 Workflow importa, testa e exporta todas as plataformas com Godot 4.7.2 oficial.
- [x] #2 Pages acessível com runtime WebGL/WebAssembly; teste de Chromium aprovado.
- [x] #3 Release disponibiliza AppImage Linux, Windows e macOS com SHA256SUMS.
- [x] #4 Documentação explica formatos, uso Web e limites de validação/assinatura.

## Implementation Plan

1. Presets Web sem threads, Windows x86_64 e macOS universal.
2. Toolchain oficial com SHA256, build Linux/AppImage, testes e artifacts; jobs Pages/release com permissões específicas.
3. Upload/download de projetos e PNG no navegador, sequência ZIP.
4. Publicar e conferir execução do workflow, página e assets da release.

## Final Summary

Publicação concluída e verificada na execução Actions 47582096984, commit 10a3dc9. Pages ativo; quatro pacotes e SHA256SUMS disponíveis em continuous. 504 verificações headless, 515 gráficas, Chromium, pacote Linux e AppImage aprovados. Registro em docs/validation/RELEASES.md; execução nativa Windows/macOS e entrada física Wacom continuam fora dessas evidências.
