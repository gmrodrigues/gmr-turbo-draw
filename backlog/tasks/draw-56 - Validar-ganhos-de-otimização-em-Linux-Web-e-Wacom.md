---
id: DRAW-56
title: Validar ganhos de otimização em Linux Web e Wacom
status: Done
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
- [x] #1 Publicar resultados por etapa e cenário com revisão, ambiente, p50 p95 p99, memória e avaliação das metas definidas na linha de base.
- [x] #2 Verificar Linux e Web, imagens, pressão sintética, seleção, camadas, sombras, paleta somente de pintura, arquivos, animação e histórico, registrando falhas ou desvios.
- [x] #3 Registrar sessão física com Wacom CTL-4100 distinguindo percepção de fluidez, medições efetivamente realizadas e resultados sintéticos; não declarar validação física por testes headless.
- [x] #4 Concluir somente com critérios das tarefas verificados e limitações documentadas; não usar apenas FPS médio como evidência de latência.
<!-- AC:END -->

## Implementation Notes

<!-- SECTION:NOTES:BEGIN -->
As 17 suítes Linux com renderização e as 32 verificações do pacote Web passaram. As comparações dos cinco cenários foram registradas nas duas plataformas. A sessão física da CTL-4100 registrou 37 gestos com pressão variável. Na segunda sessão, a aplicação registrou 222 gestos e o usuário avaliou a fluidez como “ficou muito bom”. [Relatório M7](../../docs/validation/M7.md).
<!-- SECTION:NOTES:END -->
