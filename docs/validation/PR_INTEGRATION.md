# Integração da PR #1

Integração de `f47114d` (Marcelo Henrique Gonçalves / @billmask) e `6d6a57e` (opções numéricas) à main `b55fe73`, preservando autoria e histórico.

- Formas e grade com barra de contexto e teclas numéricas. Zoom de 100% em 0.
- Ctrl/Shift/Tab direcionam formas a esboço/pintura/sombra; Alt continua conta-gotas, sem modificar a geometria. Esc antes do arrasto apaga; durante a prévia cancela.
- Rasterização usa o destino e o histórico atuais, preservando a correção da pressão e a sombra que não altera os traços.
- Persistência v6 reúne a grade e todas as subcamadas, lê v1–v5 e reconhece o v3 experimental da PR. A validação compara os pixels de todas as subcamadas byte a byte.
- A grade polar exibe todos os raios válidos e o ímã usa os mesmos ângulos, inclusive em passos que não dividem 360° e perto da passagem entre 359° e 0°.
- As tarefas originais da PR receberam IDs DRAW-35 e DRAW-36 para não colidir com a main. O autor consta em CONTRIBUTORS.md.

Validação local: **681 verificações headless e 692 gráficas, sem falhas**. Logs em [headless](integration/headless.txt) e [visual](integration/visual.txt). As capturas atuais das opções estão em `context-options.png` e `context-minimum.png`; as evidências originais da PR permanecem no registro M6.

A execução automatizada usa entrada sintética e não substitui a sessão física de validação da Wacom CTL-4100. A tarefa de formas mantém esse critério pendente.
