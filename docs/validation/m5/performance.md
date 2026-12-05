# Resultados de desempenho M5

Protocolo prévio: [plano](../../performance-plan.md). Data 2026-12-05. Godot 4.7.2 official, Arch Linux/kernel 7.3.4, AMD Ryzen 7 5700U, Radeon integrada, Mesa 26.2.7 OpenGL 4.6, Compatibility. Máquina com 11 GiB de RAM e swap ativo, outros aplicativos em execução. Resultados de uma rodada local, sem garantia para outras máquinas. Cada cenário usa processo novo e dados sintéticos. O cenário grande contém 3072 blocos, o denso 2048; não há alocação densa de páginas 8192².

| Cenário | Dimensão / camadas por quadro / quadros | Traço p95 ms | Após atualização até frame p95 ms | Troca p95 ms | Salvar / abrir ms | Pico RSS MiB |
| --- | --- | --- | --- | --- | --- | --- |
| small | 512² / 1 / 1 | 1.81 | 15.88 | 16.69 | 25.0 / 19.6 | 243.7 |
| reference | 1024² / 8 / 12 | 1.74 | 13.45 | 32.24 | 2544.5 / 1473.3 | 235.0 |
| large_sparse | 4096² / 16 / 24 | 1.61 | 20.72 | 73.71 | 13559.7 / 12226.7 | 311.9 |
| max_sparse | 8192² / 1 / 1 | 1.81 | 16.15 | 17.26 | 24.9 / 34.3 | 196.8 |
| dense | 1024² / 8 / 1 | 1.78 | 15.75 | 1608.25 | 6706.3 / 6602.9 | 270.6 |

[JSONs e amostras](performance/) incluem mediana, p95, máximo, 60 amostras de traço/apresentação após 5 aquecimentos, 12 trocas com recomposição e uma gravação/abertura. RSS e VmHWM são lidos de `/proc/<pid>/status` por `cat`, pois o comprimento virtual de arquivos procfs é zero; o monitor estático do Godot é adicional. O pico final inclui o documento reaberto e buffers temporários, além do documento original. Não mede VRAM, latência USB nem o instante físico de apresentação no monitor.

## Avaliação das metas

- Traço p95 ≤ 8 ms: aprovado nos cinco cenários.
- Apresentação após atualização p95 ≤ 33,3 ms: aprovado nos cinco cenários. Esta espera começa após atualizar os pixels, inclui o agendamento do próximo frame e não é latência física ponta–tela.
- Troca p95 ≤ 41,7 ms: aprovado em small, reference e max_sparse; excedido em large_sparse e dense. O quadro é recomposto mesmo quando o cenário tem só um quadro, para medir reconstrução fria das texturas.
- Referência save/load ≤ 2 s: abertura aprovada; salvamento reprovado (2,54 s).
- Referência pico RSS ≤ 512 MiB: aprovado (235,0 MiB).

## Gargalos e limites de uso

[DRAW-18](../../../backlog/tasks/draw-18%20-%20Reduzir-recomposição-de-quadros-com-camadas-semitransparentes.md), prioridade alta: a opacidade de camada percorre pixels em GDScript durante a composição e a troca invalida as texturas do quadro inteiro. O cenário denso chegou a 1,61 s p95 por reconstrução. Essa medição mostra que muitas camadas semitransparentes densas não sustentam prévia fluida nesta versão.

[DRAW-19](../../../backlog/tasks/draw-19%20-%20Evitar-bloqueio-prolongado-ao-salvar-e-abrir-projetos-grandes.md), prioridade alta: gravação e abertura síncronas codificam/decodificam muitos PNGs e validam o temporário integralmente. No cenário grande foram 13,56 s para salvar e 12,23 s para abrir. A interface pode ficar bloqueada nesse intervalo; não encerre o processo durante a gravação.

Para este primeiro pacote, prefira páginas de até 1024² com poucos blocos desenhados e camadas, verificando a prévia antes de aumentar a complexidade. Isso é orientação derivada dos cenários medidos, não um limite rígido ou garantia. O formato continua aceitando seus limites documentados. Dimensões grandes esparsas são baratas; quantidade de blocos e camadas sobrepostas importa mais. O orçamento do histórico não limita a memória total do documento.

Reproduzir: `./bin/benchmark.sh .local/benchmark` (requer sessão gráfica e Godot de desenvolvimento). Não executar simultaneamente com builds ou outras cargas controláveis. O script aplica timeout de 180 segundos por cenário e recusa logs de erro ou ausência de resultado.
