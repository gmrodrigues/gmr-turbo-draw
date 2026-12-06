---
id: DRAW-56
title: Validar ganhos de otimização em Linux Web e Wacom
status: To Do
assignee: []
created_date: '2026-12-06T23:31:00Z'
labels:
  - desempenho
milestone: m-6
dependencies:
  - DRAW-49
  - DRAW-50
  - DRAW-51
  - DRAW-52
  - DRAW-53
  - DRAW-54
  - DRAW-55
  - DRAW-18
  - DRAW-19
references:
  - docs/validation
  - bin/test.sh
priority: high
ordinal: 48500
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
Fechar M7 com relatório comparável de antes/depois, regressões e limites. Executar os cenários da linha de base e repetir os fluxos completos de desenho e animação nas plataformas alvo.
<!-- SECTION:DESCRIPTION:END -->

## Acceptance Criteria
<!-- AC:BEGIN -->
- [ ] #1 Publicar resultados por etapa e cenário com revisão, ambiente, p50 p95 p99, memória e avaliação das metas definidas na linha de base.
- [ ] #2 Verificar Linux e Web, imagens, pressão sintética, seleção, camadas, sombras, paleta somente de pintura, arquivos, animação e histórico, registrando falhas ou desvios.
- [ ] #3 Registrar sessão física com Wacom CTL-4100 distinguindo percepção de fluidez, medições efetivamente realizadas e resultados sintéticos; não declarar validação física por testes headless.
- [ ] #4 Concluir somente com critérios das tarefas verificados e limitações documentadas; não usar apenas FPS médio como evidência de latência.
<!-- AC:END -->
