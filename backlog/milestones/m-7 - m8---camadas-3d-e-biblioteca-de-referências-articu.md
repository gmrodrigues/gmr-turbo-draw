---
id: m-7
title: "M8 - Camadas 3D e biblioteca de referências articuladas"
---

## Description

Adicionar camadas 3D editáveis entre camadas 2D, com fundo transparente, opacidade, câmera e biblioteca de referências compostas, já articuladas e parametrizáveis. A inserção deve funcionar com um clique, sem baixar assets ou montar rigs manualmente.

Todas as famílias solicitadas fazem parte da entrega: árvores com tronco/galhos/copas separados; bonecos masculinos, femininos e crianças; animais; motos; carros; naves; casas modulares; prédios; pedras; montanhas; móveis e cadeiras. Estética inicial: referências volumétricas procedurais, reconhecíveis e úteis para desenho, com peças nomeadas. Modelagem por composição e parâmetros integra esta milestone; edição livre de vértices, escultura e rig automático de malhas arbitrárias ficam fora deste escopo.

Rig significa uma hierarquia editável com pivôs, eixos e limites apropriados: articulações para corpos e animais; direção/rodas/suspensão/portas para veículos; módulos móveis ou transformáveis para arquitetura, natureza e mobiliário. Usar esqueleto e deformação onde necessário, e pivôs rígidos onde adequados. Objetos estáticos também devem permitir editar suas partes; um único mesh sem controles não atende.

## Entrega e critérios de conclusão

Criar camada 3D, escolher referência com miniatura e busca, inserir, ajustar proporções, selecionar partes, posar e desenhar em camadas 2D acima ou abaixo. Transparência da camada e dos materiais são controles distintos. Salvar/reabrir, duplicar quadros, desfazer/refazer e exportar devem preservar o resultado. Câmera ortográfica e perspectiva, vistas rápidas, enquadrar e bloqueio de câmera integram o fluxo.

A biblioteca terá pelo menos um preset funcional de cada família e variações explicitadas nas tarefas, parâmetros específicos, poses e redefinição. Não depender de modelos pagos ou de rede em tempo de uso. Registrar licenças de qualquer recurso externo incorporado.

Medir custo com zero, uma e múltiplas camadas 3D, incluindo cenas de 1, 10 e 50 referências, em Linux e Web/Compatibility. Definir metas a partir da linha de base antes da implementação; registrar p50/p95/p99, memória e resolução. Projeto 2D sem camada 3D não deve criar viewport 3D nem sofrer regressão além da tolerância acordada. Validar interação gráfica e Wacom separadamente dos testes headless.

O [contrato de integração](../../docs/validation/M8.md) registra a camada 3D inicial, a prévia mista e os ensaios de render. O catálogo, os modelos por família e a edição visual detalhada seguem no backlog. Não exige concluir toda a M7 antes de começar; a medição e a integração devem preservar seu trabalho e revelar regressões.

## Sequência

1. Contratos, protótipo e orçamento de desempenho.
2. Modelo de camada/cena, composição e rig paramétrico.
3. Biblioteca, editor de referências e famílias de objetos.
4. Persistência, histórico, quadros e exportação.
5. Acessibilidade de uso, regressão, desempenho e validação final.

## Tarefas

- **DRAW-57:** Definir contratos e validar protótipo de composição 2D e 3D.
- **DRAW-58:** Adicionar modelo de camada 3D e cena de referências.
- **DRAW-59:** Compor render 3D transparente entre camadas 2D.
- **DRAW-60:** Construir sistema de peças rigs e parâmetros de referência.
- **DRAW-61:** Criar catálogo visual e inserção rápida de referências 3D.
- **DRAW-62:** Editar objetos poses materiais e câmera da camada 3D.
- **DRAW-63:** Criar árvores compostas com troncos galhos e copas.
- **DRAW-64:** Criar bonecos masculinos femininos e crianças articulados.
- **DRAW-65:** Criar animais de referência compostos e articulados.
- **DRAW-66:** Criar motos e carros com peças móveis e parâmetros.
- **DRAW-67:** Criar naves modulares articuladas e parametrizáveis.
- **DRAW-68:** Criar casas modulares e prédios parametrizáveis.
- **DRAW-69:** Criar pedras e montanhas procedurais por partes.
- **DRAW-70:** Criar móveis e cadeiras compostos e articulados.
- **DRAW-71:** Persistir cenas 3D e integrar histórico e quadros.
- **DRAW-72:** Exportar composição mista e integrar ferramentas de imagem.
- **DRAW-73:** Validar biblioteca 3D fluxo de uso e desempenho Linux Web e Wacom.
