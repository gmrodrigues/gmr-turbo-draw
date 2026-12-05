# Esboços por camada e quadro — DRAW-20

Data: 2026-12-05. Godot 4.7.2 official, Linux, Compatibility/OpenGL, AMD Radeon/Mesa. Entrada e percursos de interface automatizados; capturas inspecionadas pelo agente. Não foi realizado novo teste físico da mesa nesta alteração.

## Resultado

| Execução | Evidência |
| --- | --- |
| 361 verificações headless, zero falhas | [log](sketches/tests-headless.txt) |
| 367 verificações gráficas, zero falhas | [log](sketches/tests-visual.txt) |
| Cópia limpa sem `.godot`, `.git`, Node ou dados locais: importação e 361 verificações aprovadas | [importação](sketches/clean-import.txt), [testes](sketches/clean-tests.txt) |
| Pacote Linux fora do repositório: 16 verificações headless + 17 gráficas | [headless](sketches/package/headless.txt), [gráfico](sketches/package/visual.txt) |
| Arquivos gerados pelo pacote lidos independentemente | [Python zipfile/Pillow](sketches/package/portable-format.txt) |
| Duas exportações com SHA256 idêntico | [reprodução](sketches/package/reproducibility.txt) |
| Integridade do pacote atualizado | [arquivos](sketches/package/integrity.txt), [SHA256 do arquivo](sketches/package/archive.sha256) |

A suíte nova contém 57 verificações headless e 60 gráficas; as demais são regressões M1–M4. As três adicionais conferem cores no viewport com Ctrl, sem Ctrl e com apenas a preferência individual. O lançador também usa timeout por suíte para que um erro de script que deixe a aplicação aberta não bloqueie indefinidamente os testes.

## Auditoria do pedido

| Requisito | Comportamento e verificação |
| --- | --- |
| Esboço em cada camada de cada quadro | Canal esparso próprio, sem alocação quando vazio; eventos Ctrl respeitam camada/quadro ativos; pixels finais comparados antes/depois |
| Desenhar segurando Ctrl | Pincel e borracha usam esboço, com pressão de tamanho/opacidade; pressionar ou soltar no meio do gesto alterna o canal por trecho |
| Esboço sobre a camada | Composição põe o esboço imediatamente acima de sua camada e abaixo da próxima; pixels conhecidos conferem a ordem |
| Dois checkboxes abaixo de Camada visível | Ordem dos controles conferida e capturas 1280 × 800 e 960 × 640 inspecionadas |
| Exibir esboço da camada | Preferência individual da camada, persistida e com undo/redo; teste gráfico exibe só o esboço da camada escolhida |
| Exibir todos os esboços | Preferência global mostra todos no quadro exibido, sem alterar as preferências individuais |
| Ctrl mostra todos temporariamente | Override separado dos dados; checkboxes permanecem iguais, soltar Ctrl restaura ocultação e perder foco encerra o gesto/remove override |
| Histórico, exclusão e duplicação | Canal/quadro/camada fixados na entrada de histórico; undo após selecionar outro quadro atinge o alvo original; duplicatas editáveis independentemente; exclusão/restauração preserva pixels |
| Persistência | `.tdraw` v3 comparado byte a byte em todos os quadros/camadas; v1/v2 continuam abrindo sem esboços; preferências e blocos inválidos recusados |
| Referências fora da imagem final | PNG e cada quadro da sequência são reabertos e comparados com a composição final; Pillow confirma ausência dos pixels de esboço exportados pelo runtime |
| Limites | Desenho final e esboço compartilham o limite de 16384 blocos; excesso não publica arquivo; bordas parciais recortadas e reabertas |

## Capturas inspecionadas

- [Ctrl pressionado, duas camadas](sketches/ctrl-all.png): ambos os esboços aparecem com checkboxes desmarcados.
- [Preferência individual](sketches/individual.png): apenas o esboço da camada escolhida aparece.
- [Todos os esboços](sketches/all.png) e [janela mínima](sketches/minimum.png): checkboxes visíveis e área de desenho preservada.
- [Runtime Linux atualizado](sketches/package.png): desenho final e referência visível após salvar/reabrir o projeto.

As capturas históricas das milestones anteriores foram preservadas. As novas evidências usam uma pasta própria. O pacote local `dist/turbo-draw-linux-x86_64.tar.xz` foi reconstruído com o recurso; os resultados M5 anteriores descrevem o artefato anterior, e este registro descreve o pacote atualizado.

## Regras de uso

Esboços começam ocultos. Ctrl também permite esboçar uma camada final oculta; visibilidade e opacidade dos pixels finais não alteram o canal de referência. Cor, tamanho, opacidade do pincel e pressão aplicam-se normalmente. Ctrl usa o quadro atualmente exibido, inclusive na prévia, mas a prévia continua bloqueando edição.

Preferências individual/global são salvas e participam do histórico; Ctrl temporário não marca alteração. Um gesto atravessando mudanças de Ctrl gera um item por trecho contínuo no mesmo canal. Onion skin e exportação continuam usando somente os pixels finais. Esboços sobrepostos podem ser cobertos por camadas superiores, conforme a ordem normal da pilha.

Não há nova medição de desempenho de documentos com muitos esboços visíveis; os limites de memória total e os gargalos M5 continuam aplicáveis. A validação física pendente da M5 não foi marcada como concluída por testes sintéticos.
