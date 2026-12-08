---
id: m-9
title: "M10 - Formato de assets GMR e adaptador Godot"
---

## Description

Exportar assets 2D com camadas, animações e materiais em formato neutro, convertido para recursos nativos por adaptadores de engine. .tdraw continua projeto editável; .gmrtd v1 será ZIP com manifesto JSON versionado e PNGs, sem histórico, caches ou código executável. Godot é o primeiro adaptador implementado; especificação e leitor independente permitem outros adaptadores futuramente.

Preservar identidade lógica das camadas entre quadros, ordem, visibilidade, clipes nomeados, durações e loop, pivôs e pontos de encaixe. Mapas de cor, normais e reflexo devem compartilhar geometria e tempo. Primeira versão usa imagens individuais, sem exigir atlas; o contrato admite otimização posterior.

Perfil aparência pronta incorpora iluminação; perfil dinâmico exporta cor base, normais, reflexo e bloqueadores disponíveis. Luzes de estudo não são inseridas automaticamente no jogo. Sombras pintadas especiais exigem decisão explícita de incorporar à cor ou excluir do perfil dinâmico; nenhuma conversão silenciosa para mistura padrão.

Referências 3D da M8 saem como sprites renderizados; malhas e rigs 3D ficam fora desta milestone, conforme decisão do usuário. Pacote usa conceitos neutros, sem nomes de classes Godot. Adaptador Godot gera cena com Sprite2D por camada, CanvasTexture para materiais, Marker2D para encaixes, LightOccluder2D para bloqueadores e AnimationPlayer compartilhado. Não exigir parser GMR no runtime do jogo.

Reimportação atualiza asset gerado sem sobrescrever scripts/componentes das cenas consumidoras. Rejeitar pacotes inválidos; escrita interrompida preserva exportação anterior. Funcionar a partir do Turbo Draw em Linux e Web. O caminho inicial de sprites pode avançar sem terminar toda a M9/M8; perfis dinâmicos e integração 3D recebem dependências específicas.

Concluir com pacote de exemplo, leitor independente, documentação do contrato e projeto Godot exportado para desktop e Web, validando animação, iluminação e reimportação. Todas as tarefas em To Do; planejamento não constitui funcionalidade implementada.

## Tarefas e ordem de execução

- **DRAW-84:** Especificar pacote de assets gmrtd v1 e casos de conformidade.
- **DRAW-85:** Identificar camadas lógicas entre quadros de animação.
- **DRAW-86:** Definir clipes nomeados e tempos para exportação.
- **DRAW-87:** Editar pivôs e pontos de encaixe animados.
- **DRAW-88:** Implementar exportador neutro de camadas e animações.
- **DRAW-89:** Exportar aparência pronta e materiais para iluminação dinâmica.
- **DRAW-90:** Importar gmrtd como cena nativa no Godot.
- **DRAW-91:** Preservar personalização e IDs ao reimportar assets.
- **DRAW-92:** Criar opções e relatório de exportação de assets.
- **DRAW-93:** Documentar contrato e validar portabilidade com leitor independente.
- **DRAW-94:** Validar assets em jogo Godot desktop e Web.

As dependências de cada tarefa definem a ordem. Trabalho básico 2D pode avançar antes das integrações completas com M8 e M9.
