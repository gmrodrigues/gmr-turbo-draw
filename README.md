# GMR Turbo Draw

Aplicação desktop de desenho e animação 2D feita no Godot. O objetivo é desenhar à mão livre com mouse ou mesa digitalizadora, trabalhar com camadas e criar animações quadro a quadro.

A referência Wacom representa a experiência de entrada com caneta e pressão em uma mesa conectada ao computador. O aplicativo não substitui o hardware ou seus drivers. A compatibilidade deverá ser comprovada em dispositivos reais.

## Estado atual

M1 a M4 implementadas: interface Godot, desenho com pressão e histórico, camadas, projetos editáveis, intercâmbio PNG e animação quadro a quadro. M6 em andamento: formas geométricas e grade cartesiana/polar com ímã implementadas, faltando o teste físico das formas com a mesa. M5 (distribuição e desempenho) ainda não começou. O Backlog.md registra tarefas, critérios de aceite, dependências e evidências. Não há prazo ou plataforma final de distribuição definidos.

## Milestones

| Milestone | Resultado esperado | Tarefas |
| --- | --- | --- |
| M1 — Projeto básico da aplicação | Base executável, interface de editor, documento vazio e navegação | DRAW-1 a DRAW-6 |
| M2 — Desenho e mesa digitalizadora | Pincel, borracha, cores, pressão da caneta e desfazer/refazer | DRAW-7 a DRAW-9 |
| M3 — Camadas e arquivos | Composição em camadas, projetos editáveis e importação/exportação PNG | DRAW-10 a DRAW-12 |
| M4 — Animação 2D | Timeline, quadros, onion skin, reprodução e sequência PNG | DRAW-13 a DRAW-15 |
| M5 — Distribuição e desempenho | Medições de desempenho e pacote desktop validado | DRAW-16 a DRAW-17 |
| M6 — Usabilidade | Formas geométricas e grade cartesiana ou polar com ímã | DRAW-18 a DRAW-19 |

A M5 permanece planejada e pode ser refinada antes da execução. Animação significa inicialmente quadro a quadro; rigging, áudio e exportação de vídeo não estão incluídos neste planejamento.

## Primeira milestone: projeto básico da aplicação

1. **DRAW-1 — Inicializar a aplicação Godot:** definir a versão, criar o projeto e documentar execução; concluir com abertura no editor e inicialização sem erros.
2. **DRAW-2 — Criar a interface principal do editor:** menus, ferramentas, painéis e área central; conferir redimensionamento e identificar ações futuras.
3. **DRAW-3 — Criar um documento de desenho vazio:** definir dimensões, mostrar página e transparência e recusar dimensões inválidas.
4. **DRAW-4 — Navegar pela área de desenho:** zoom, pan, ajuste à janela e visualização a 100%, sem modificar o conteúdo.
5. **DRAW-5 — Definir os limites dos componentes da aplicação:** documentar responsabilidades de interface, documento, ferramentas, histórico e futura animação.
6. **DRAW-6 — Validar a primeira milestone de ponta a ponta:** reproduzir o fluxo em checkout limpo e registrar evidências e limitações.

A M1 termina com uma base navegável pronta para receber as ferramentas. O desenho utilizável é a entrega da M2. Começar por DRAW-1; DRAW-6 depende da navegação e da definição dos componentes.

## Consultar e manter as tarefas

Requer Node.js e npm para a ferramenta de planejamento. O aplicativo será Godot; Node.js serve ao Backlog.md.

```sh
npm install
./bin/backlog task list --plain
./bin/backlog task 1 --plain
./bin/backlog board
./bin/backlog milestone list
```

Para abrir a interface web local:

```sh
./bin/backlog.sh
```

O comando instala as dependências automaticamente se o executável local do Backlog.md estiver ausente. É necessário ter Node.js e npm disponíveis e acesso à internet na primeira instalação. Quando há `package-lock.json`, a instalação usa `npm ci`; caso contrário, usa `npm install`.

Os registros versionáveis ficam em [backlog/tasks](backlog/tasks) e as milestones em [backlog/milestones](backlog/milestones). Use a CLI ou a interface web para alterar tarefas e preservar metadados. O lançador `bin/backlog` sempre opera na raiz deste repositório.

Antes de implementar, mover a tarefa para **In Progress** e registrar o plano. Marcar **Done** somente após verificar seus critérios e registrar os resultados. Testes headless não comprovam aparência, latência percebida ou compatibilidade física da mesa: essas verificações devem ser registradas separadamente.

O Backlog.md está configurado para operar nos arquivos do projeto, sem commits automáticos ou operações remotas.

## Executar a aplicação Godot

Versão de referência: **Godot 4.7.2 stable**, GDScript e renderizador Compatibility. Instale o Godot e deixe `godot` no PATH, ou defina `GODOT_BIN=/caminho/para/godot`.

```sh
./bin/draw.sh --editor
./bin/draw.sh
./bin/draw.sh --headless --editor --import
./bin/draw.sh --headless --quit-after 3
```

Estrutura: `scenes/` contém a cena de entrada; `scripts/ui/` contém a interface; `scripts/model/` contém o estado do documento; `assets/` é reservado aos recursos gráficos; `tests/` contém verificações executáveis; `docs/validation/` guarda evidências. A pasta `.godot/` é gerada localmente e ignorada pelo Git.

### Usar a base do editor

Janela inicial de 1280 × 800, com mínimo de **960 × 640**. Abra **Novo documento** ou use **Ctrl+N**, informe largura e altura inteiras de **1 a 8192 pixels** e confirme com **Criar documento**. Tab move o foco entre campos e botões; Enter no campo de altura cria o documento; Esc cancela. Valores inválidos mantêm o diálogo aberto e mostram uma mensagem. Se o documento estiver alterado, criar outra página solicita Salvar, Descartar ou Cancelar antes da substituição.

O quadriculado representa a transparência e o fundo escuro representa o espaço externo à página. Os controles disponíveis são:

| Controle | Resultado |
| --- | --- |
| Roda do mouse sobre a tela | Zoom ancorado no cursor, entre 5% e 1600% |
| Botão do meio + arrastar | Mover visualização |
| Espaço + botão esquerdo + arrastar | Mover visualização |
| F ou botão Ajustar | Enquadrar a página; acompanha redimensionamento |
| 0 ou botão 100% | Um pixel do documento por pixel da visualização |
| Arquivo → Sair | Encerrar a aplicação |

Os atalhos de navegação não atuam durante o diálogo. Navegação não altera o documento. Pincel, borracha e cores estão descritos na seção M2; camadas e arquivos estão descritos na seção M3, animação na M4 e formas e grade na M6.

### Verificar a aplicação

```sh
./bin/test.sh
./bin/test.sh --visual
```

O primeiro comando executa testes headless, sem exigir servidor gráfico. O segundo exige uma sessão gráfica e percorre o fluxo com eventos de teclado e mouse, incluindo redimensionamento; salva capturas em `docs/validation/`. Os testes isolam dados e configurações em uma pasta temporária e a removem ao terminar. `GODOT_BIN` também pode selecionar o executável nesses comandos.

Consulte [arquitetura](docs/architecture.md) e [evidências de validação](docs/validation/M1.md). As capturas permitem conferir aparência; testes automatizados não comprovam compatibilidade com mesa digitalizadora nem latência percebida.

## Desenhar com mouse ou mesa digitalizadora (M2)

Crie um documento e use o botão esquerdo ou encoste a ponta da caneta sobre a página. Um clique sem movimento faz um ponto. Os traços são contínuos entre amostras e ficam recortados à página.

- **B / Pincel** e **E / Borracha** escolhem a ferramenta. A borracha remove transparência; não pinta de branco.
- **Cor** abre o seletor. O alfa da cor é multiplicado pela opacidade escolhida.
- **Tamanho** vai de 1 a 128 pixels do documento e independe do zoom.
- **Opacidade** vai de 0 a 100%. Dentro de um mesmo traço, a cobertura usa o maior valor aplicado em cada pixel; sobrepor outro traço acumula tinta.
- **Pressão** pode estar desligada, controlar tamanho ou controlar opacidade. O padrão é tamanho. Eventos sem pressão utilizam força completa para manter o mouse utilizável.
- **Ctrl+Z** desfaz, **Ctrl+Y** ou **Ctrl+Shift+Z** refaz. Os botões do painel têm o mesmo efeito. Um gesto completo ocupa uma operação; uma edição nova após desfazer descarta o futuro.
- O histórico conserva até **50 operações** e **64 MiB** de blocos de imagem, incluindo o futuro disponível para refazer. As operações mais antigas são descartadas primeiro. Um traço maior que o orçamento permanece desenhado, mas não pode ser desfeito.
- Botão direito mantido ao iniciar um traço funciona como borracha temporária. O botão lateral precisa estar mapeado para direito pelo sistema; se estiver mapeado para botão do meio, aciona navegação. Ponta invertida usa borracha quando o sistema informa esse recurso. Inclinação aparece no diagnóstico, mas o pincel redondo não muda de formato com ela.

O indicador de pressão mostra o valor recebido pelo Godot, antes do fallback do mouse. Soltar o botão ou perder o foco encerra o traço. Os atalhos de ferramenta e histórico não alteram o documento enquanto campos de texto estão sendo editados. Os controles de navegação da M1 continuam disponíveis.

**Salve em `.tdraw` para continuar editando depois.** PNG exporta a composição visível e não preserva a estrutura de camadas. Antes de substituir ou fechar um documento alterado, a aplicação pede uma decisão.

### Diagnosticar uma caneta real

```sh
TURBO_DRAW_PEN_DEVICE='Wacom CTL-4100 Intuos S' ./bin/pen-test.sh
```

O comando abre uma página para teste e grava somente eventos recebidos pela aplicação em `.local/pen-test.json`, ignorado pelo Git. Não grava outras aplicações. A execução normal com `bin/draw.sh` não registra esses eventos. Cada sessão de teste substitui o diagnóstico anterior.

Faça traços fracos e fortes nos três modos de pressão, teste mouse, borracha, botões laterais e histórico e feche a janela ao terminar. O JSON registra ambiente, contagens, pressão, inclinação, inversão e botões recebidos; amostras detalhadas ficam limitadas a 4096, e os totais continuam contando. Dados são salvos ao terminar cada traço e ao encerrar.

A CTL-4100 conectada nesta validação anuncia pressão e dois botões laterais no driver Linux, sem eixos de inclinação nem ferramenta de borracha invertida. A validação física e as limitações estão registradas em [M2](docs/validation/M2.md). Os testes sintéticos são registrados separadamente.

`./bin/test.sh` executa as suítes da M1, M2, M3, M4 e M6; `./bin/test.sh --visual` também renderiza as cenas e gera capturas. A suíte M2 verifica pixels, interpolação, alfa, recorte, histórico, pressão simulada e integração com os controles. Os testes de regressão geram imagens com prefixo `regression-`, preservando as evidências originais da M1.


## Camadas e arquivos (M3)

Abra o editor com `./bin/draw.sh`. O painel **Camadas** fica à direita e apresenta primeiro a camada superior. Em janelas pequenas, role esse painel para acessar o histórico e os demais controles.

- **+** cria uma camada transparente acima das existentes; **−** exclui a camada ativa. A última camada não pode ser excluída, inclusive quando contém desenho.
- Clique na lista para selecionar a camada que receberá pincel e borracha. A ferramenta modifica somente essa camada.
- Edite o nome e pressione Enter ou saia do campo para confirmar. Nomes têm de 1 a 128 caracteres.
- **↑ / ↓** alteram a ordem de composição. **Camada visível** mostra ou oculta sem apagar os pixels. Uma camada oculta não recebe traços; o painel avisa quando ela está selecionada.
- **Opacidade %** controla a participação da camada na composição. Isso não altera a opacidade dos pixels gravados pelo pincel. Opacidade zero torna a camada invisível na composição, mas ela permanece editável se estiver marcada como visível.
- Criação, nome, ordem, visibilidade, opacidade, exclusão e importação participam do histórico junto com os traços. Selecionar outra camada e navegar não marcam o documento como alterado.

### Projetos editáveis

| Comando | Ação |
| --- | --- |
| Ctrl+S / Arquivo → Salvar | Salvar no arquivo atual; pede caminho na primeira vez |
| Ctrl+Shift+S / Arquivo → Salvar como | Escolher outro arquivo `.tdraw` |
| Ctrl+O / Arquivo → Abrir projeto | Abrir um projeto `.tdraw` |
| Ctrl+N / Novo documento | Criar outra página |
| Arquivo → Sair / fechar janela | Encerrar após decidir sobre alterações |

Um **asterisco** no título e no painel indica alterações. Novo, Abrir e Sair oferecem **Salvar / Descartar / Cancelar** quando necessário. Cancelar o seletor ou falhar ao salvar mantém o desenho atual e impede a substituição pendente. Um arquivo de projeto inválido exibe erro antes de trocar o documento.

O projeto preserva dimensões, camadas na ordem correta, nomes, visibilidade, opacidade, seleção ativa e pixels. O histórico de desfazer e os controles de navegação pertencem à sessão e não são gravados. Desfazer até o estado que foi salvo remove o asterisco; refazer uma edição posterior volta a marcá-lo.

A gravação usa um arquivo temporário na mesma pasta, confere o resultado e só então substitui o destino. Erros mantêm o arquivo anterior. O formato tem versão explícita e está descrito em [formato `.tdraw`](docs/project-format.md).

### Imagens PNG

**Arquivo → Importar PNG como camada** adiciona uma nova camada ativa, com o nome do arquivo. A imagem é posicionada no canto superior esquerdo, sem redimensionar a página: excessos à direita e embaixo são recortados, e áreas menores deixam o restante transparente. A importação inteira pode ser desfeita/refeita.

**Arquivo → Exportar PNG** grava somente a composição das camadas visíveis, nas dimensões exatas do documento e com transparência. A opacidade das camadas é aplicada. O seletor pede confirmação se o destino já existe; cancelar preserva o arquivo. Exportar não substitui o projeto editável nem limpa a indicação de alterações.

Projetos aceitam até 128 camadas e 16384 blocos de 64 × 64 pixels no total, com dimensões de 1 a 8192 pixels e arquivos de até 256 MiB. Esses limites de leitura/gravação não são garantia de desempenho para imagens grandes. Importação PNG aceita até 8192 pixels por dimensão e 256 MiB por arquivo. Consulte os [resultados da M3](docs/validation/M3.md).


## Animação quadro a quadro (M4)

A timeline inferior mostra os quadros na ordem de reprodução. Clique no quadro ou use o seletor para editar suas camadas. **+** insere um quadro vazio após o atual; **Duplicar** copia pixels e camadas independentemente. **← / →** reordenam, e **−** exclui, preservando sempre um quadro. Criação, duplicação, ordem, exclusão e duração participam do histórico. A seleção isolada não marca alterações.

**FPS** define exposições por segundo (1–120). **Duração** define quantas exposições o quadro ocupa (1–600): em 12 FPS, duração 3 corresponde a 0,25 s. **Loop** repete a animação. **▶ / ■**, ou Enter fora dos campos e diálogos, iniciam/param a prévia a partir do quadro selecionado. Sem loop, a reprodução termina no final. Parar retorna à seleção de edição anterior. Selecionar outro quadro também encerra a prévia; ferramentas, camadas e histórico ficam bloqueados durante a reprodução.

**Onion** mostra o quadro anterior em vermelho e o próximo em azul, com opacidade ajustável. Nas extremidades há somente o vizinho existente; não há retorno circular. A prévia esconde essas referências. Elas não alteram pixels e não aparecem em PNGs ou sequências exportadas.

Salvar grava todos os quadros, suas camadas, ordem, durações, FPS e loop em `.tdraw` (v3 desde a M6, que acrescenta a grade). Projetos v1 abrem como um único quadro; v1 e v2 passam a v3 ao salvar. São permitidos até 240 quadros, com 128 camadas por quadro e os limites totais de pixels/arquivo descritos no [formato](docs/project-format.md).

### Exportar sequência

Em **Arquivo → Exportar sequência PNG**, escolha uma pasta pai e um nome para a subpasta da animação. Ela recebe `frame_0001.png`, `frame_0002.png` etc., nas dimensões do documento, mais `sequence.json` com FPS, loop, ordem e durações. Cada arquivo representa um quadro lógico; durações maiores não duplicam PNGs. Ao reconstruir, mostre cada PNG por `duration_ticks / fps` segundos.

A substituição exige confirmação e aceita somente uma pasta de sequência reconhecida, sem arquivos estranhos. A exportação prepara uma pasta temporária antes de substituir o destino e informa falhas, preservando a sequência anterior. Exportar não limpa alterações nem substitui o projeto editável. Consulte [a validação M4](docs/validation/M4.md).


## Formas e grade (M6)

### Formas geométricas

Escolha uma forma na paleta **FORMAS**, no painel de ferramentas, ou pelo atalho. Encoste a caneta (ou pressione o botão esquerdo) na página, arraste e solte. Durante o arrasto aparece uma prévia; os pixels só mudam ao soltar.

| Forma | Atalho | Arrasto define | Com opção 1 |
| --- | --- | --- | --- |
| Reta | L | início e fim | ângulo em múltiplos de 45° |
| Retângulo | R | caixa entre os cantos | quadrado |
| Quadrado | Q | lado pelo maior eixo | — (sempre regular) |
| Losango | D | caixa; vértices nos pontos médios | diagonais iguais |
| Triângulo | T | caixa; vértice superior central | equilátero |
| Círculo | C | diâmetro pelo maior eixo | — (sempre regular) |
| Elipse | O | caixa | círculo |

- **2** alterna o uso do ponto inicial como centro da forma (na reta, como ponto médio). As formas não usam mais Shift ou Alt como modificadores.
- **Preencher · 3** alterna entre contorno e forma preenchida. A reta é sempre contorno.
- A forma usa a cor, o tamanho e a opacidade atuais, afeta somente a camada ativa e é recortada à página. A pressão não altera formas.
- Ponta invertida ou botão lateral mapeado para direito transformam a forma em borracha.
- **Esc** ou perda de foco cancela a prévia. Clique sem arrasto não cria forma. Cada forma é uma operação de Desfazer.
- **B** ou **E** voltam ao pincel ou à borracha.

### Grade cartesiana ou polar

O painel **GRADE**, na barra lateral, controla:

- **4** alterna a grade e **5** alterna o ímã nas formas. No pincel e na borracha, **1** alterna a grade e **2** alterna o ímã das formas.
- **Cartesiana (x, y)**: espaçamento X e Y em pixels do documento.
- **Polar (r, θ)**: passo do raio em pixels e passo do ângulo em graus. A grade mostra círculos concêntricos e raios a partir da origem.
- **Origem X/Y**: posição da origem, em pixels a partir do canto superior esquerdo da página. Novos documentos começam com a origem no centro.

As coordenadas do cursor aparecem ao lado do zoom: `x · y` na cartesiana ou `r · θ` na polar. Elas são relativas à origem, com **Y para cima** e ângulo anti-horário a partir do eixo X, como num gráfico de matemática. Com o ímã ligado, o início e o fim de cada forma encaixam no ponto mais próximo da grade: interseção cartesiana, ou raio e ângulo arredondados na polar. Um marcador laranja mostra o ponto de encaixe. O pincel livre não é afetado.

A grade e o marcador são apenas visualização: não entram nos pixels, no PNG nem na sequência exportada. As configurações são salvas no projeto `.tdraw` e marcam o documento como alterado, mas não ocupam o histórico de Desfazer. Espaçamentos e passo do raio vão de 2 a 1024 px, e o passo do ângulo de 1° a 90°. Quando o zoom deixa as linhas muito próximas, a tela mostra uma a cada duas, quatro etc. Consulte [a validação M6](docs/validation/M6.md).

### Opções numéricas e barra de contexto

A barra inferior mostra as opções da ferramenta selecionada e seu estado ligado/desligado. Pressione e solte o número para alternar; não é necessário manter a tecla pressionada. As opções continuam ativas até serem alternadas novamente. É possível mudar proporção, centro e preenchimento durante a prévia do arrasto, antes de soltar a caneta.

| Ferramenta | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| Formas fechadas | Proporção | Desenhar pelo centro | Preencher | Mostrar grade | Ímã |
| Reta | Ângulo de 45° | Desenhar pelo centro | — | Mostrar grade | Ímã |
| Pincel e borracha | Mostrar grade | Ímã das formas | — | — | — |

O zoom de 100% passa para **0**. Shift, Alt, G e P deixam de acionar as opções das formas e da grade. Esc continua cancelando uma forma em andamento. Os números digitados em campos e diálogos não alteram a ferramenta. Os atalhos de arquivos e histórico, como Ctrl+S e Ctrl+Z, permanecem disponíveis.
