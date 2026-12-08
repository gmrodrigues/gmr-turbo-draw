---
id: m-8
title: "M9 - Iluminação 2D e materiais para desenho"
---

## Description

Experimentar iluminação editável e não destrutiva sobre a pintura e preparar desenhos animados para iluminação dinâmica em jogos. Escopo completo em etapas: ambiente, luz pontual e direcional, seleção de receptores, bloqueadores e sombras projetadas, relevo/normais e materiais de reflexo.

Pintura recebe luz por padrão; traço opta explicitamente. Rascunho, grade, seleção e interface ficam fora da iluminação. Preservar pixels originais e semântica das sombras pintadas, que são operações artísticas distintas das sombras projetadas. Isolar o render do desenho da interface; luz direcional exige isolamento quando máscaras de receptores não forem suficientes. Luzes 2D e 3D permanecem em seus respectivos renderizadores.

Perfis de saída: aparência pronta com iluminação incorporada e dados de cor base/normais/reflexo para iluminação dinâmica. Projetos sem novos recursos mantêm a aparência anterior. Salvar/reabrir, histórico, duplicação e animação preservam os dados novos.

Desenvolvimento inicial 2D não espera a M8 inteira; integração mista depende de DRAW-59, DRAW-71 e DRAW-72. Medir linha de base antes da implementação e definir metas de p50/p95/p99 e memória no mesmo ambiente. Validar Linux, Web/Compatibility e uso físico Wacom separadamente de testes automatizados.

O [relatório M9](../../docs/validation/M9.md) registra a linha de base e a integração em andamento. A conclusão exige evidências visuais, funcionais e de desempenho, documentação e critérios de cada tarefa atendidos.

## Tarefas e ordem de execução

- **DRAW-74:** Definir composição iluminada e linha de base de desempenho.
- **DRAW-75:** Adicionar luz ambiente pontual e direcional ao desenho.
- **DRAW-76:** Selecionar camadas e subcamadas que recebem iluminação.
- **DRAW-77:** Editar bloqueadores e sombras projetadas 2D.
- **DRAW-78:** Pintar relevo e gerar mapas de normais por camada.
- **DRAW-79:** Editar materiais e mapas de reflexo da pintura.
- **DRAW-80:** Criar painel e presets de iluminação para estudo de volume.
- **DRAW-81:** Persistir e animar luzes relevo e materiais.
- **DRAW-82:** Exportar iluminação e integrar prévia em documentos mistos.
- **DRAW-83:** Validar iluminação materiais e desempenho Linux Web e Wacom.

As dependências de cada tarefa definem a ordem. Trabalho básico 2D pode avançar antes das integrações completas com M8 e M9.
