---
id: m-6
title: "M7 - Otimização"
---

## Description

Melhorar a resposta da caneta e a fluidez do editor com medições antes/depois, preservando pixels, pressão, seleção, ordem das subcamadas e histórico.

Começar por uma linha de base do código atual, priorizar rasterização e invalidação de caches, depois reduzir preparação de blocos, finalização de gestos e trabalho auxiliar. As pendências DRAW-18 e DRAW-19 são incorporadas sem duplicar suas evidências históricas da M5.

A paleta continua calculada somente a partir das subcamadas de pintura visíveis do quadro atual. Traço, rascunho e sombra não entram no k-means; a última cor escolhida ocupa um espaço separado.

Critério de conclusão: comparar p50/p95/p99 e memória no mesmo ambiente, validar fidelidade das ferramentas e testar Linux, Web e Wacom CTL-4100. Testes sintéticos, desempenho de processamento e latência física percebida devem ser registrados separadamente. Metas quantitativas serão definidas com base na nova linha de base, sem tratar resultados antigos como medições atuais.

Esta milestone organiza trabalho futuro; nenhuma otimização é considerada implementada pela criação das tarefas.

## Ordem de execução

1. **DRAW-48:** medir o estado atual por etapa e definir metas.
2. **DRAW-49 e DRAW-50:** otimizar rasterização e invalidação dos caches.
3. **DRAW-18:** reduzir recomposição e troca de quadros densos, reaproveitando a pendência da M5.
4. **DRAW-51 e DRAW-52:** reduzir picos no primeiro contato e ao finalizar o gesto.
5. **DRAW-53, DRAW-54 e DRAW-55:** reduzir trabalho da paleta, conta-gotas e fechamento de contornos.
6. **DRAW-19:** melhorar abertura e salvamento de projetos grandes, reaproveitando a pendência da M5.
7. **DRAW-56:** consolidar ganhos e regressões em Linux, Web e teste físico Wacom.

As dependências das tarefas definem quais frentes podem avançar após a linha de base. Todas começam em **To Do**; criação do planejamento não representa execução ou validação das otimizações.
