# Plano de medição M5 — definido antes da execução

Data: 2026-12-05. Alvo inicial: Linux x86_64, renderizador Compatibility. A execução registra versão Godot, CPU, kernel, GPU, memória disponível e resolução. Comparações valem para a máquina medida; não equivalem à latência física da caneta até a tela.

## Método e metas

Relógio monotônico em microssegundos. Aquecimento antes de 60 amostras de atualização de traço; registrar mediana, p95 e máximo. Troca de quadro: 12 amostras com recomposição completa. Medir separadamente atualização de pixels, composição/upload e espera até frame renderizado (quando há GPU). RSS e pico RSS vêm de `/proc/self/status`, memória estática vem do monitor Godot. Registrar também bytes dos blocos e orçamento do histórico; RSS inclui engine/driver e não mede VRAM.

| Operação | Meta inicial nesta máquina |
| --- | --- |
| Atualização de traço (segmento de 6 px, pincel 20 px) | p95 ≤ 8 ms |
| Composição/upload/primeiro frame após alteração | p95 ≤ 33,3 ms (30 Hz) |
| Troca de quadro com composição | p95 ≤ 41,7 ms (24 FPS) |
| Salvar/reabrir cenário de referência 1024 × 1024 / 8 camadas / 12 quadros esparsos | cada operação ≤ 2 s |
| Memória total de processo no cenário de referência | pico RSS ≤ 512 MiB |

Cenários: 512²/1 camada/1 quadro; referência 1024²/8/12; página grande esparsa 4096²/16/24; máximo dimensional esparso 8192²/1/1; composição densa 1024²/8/1. Dados sintéticos determinísticos (blocos preenchidos com cores e alfa), sem desenhos pessoais. Cada cenário roda em processo separado para não confundir retenção de memória entre cenários. Cenários de estresse não são promessas de desempenho nem de suporte simultâneo a todos os máximos.

## Decisão

Guardar JSON bruto e tabela dos resultados. Para cada meta excedida, registrar gargalo e criar tarefa priorizada com cenário, valor e evidência. Otimizações só entram nesta etapa se necessárias para o fluxo distribuído ou simples de verificar; limites conhecidos ficam documentados. Validar separadamente o pacote exportado e registrar a evidência física disponível, sem classificar entrada sintética como mesa física.
