# GMR Turbo Draw

Aplicação desktop de desenho e animação 2D feita no Godot. O objetivo é desenhar à mão livre com mouse ou mesa digitalizadora, trabalhar com camadas e criar animações quadro a quadro.

A referência Wacom representa a experiência de entrada com caneta e pressão em uma mesa conectada ao computador. O aplicativo não substitui o hardware ou seus drivers. A compatibilidade deverá ser comprovada em dispositivos reais.

## Usar no navegador ou baixar

- **Web:** [abrir Turbo Draw](https://gmrodrigues.github.io/gmr-turbo-draw/).
- **Linux, Windows e macOS:** [baixar a versão contínua](https://github.com/gmrodrigues/gmr-turbo-draw/releases/tag/continuous).
- [Execuções de build e publicação](https://github.com/gmrodrigues/gmr-turbo-draw/actions/workflows/publish.yml).

Cada push em `main` executa os testes e publica a versão web no GitHub Pages e os pacotes em `continuous`. Tags `v*` geram releases versionadas. Linux recebe AppImage x86_64 e tar.xz; Windows, ZIP x86_64 com `.exe`; macOS, ZIP universal com `.app`. AppImage é um formato exclusivo de Linux. Os pacotes não possuem assinatura comercial; no macOS, pode ser necessário liberar o aplicativo em Privacidade e Segurança. A execução automatizada desktop cobre Linux; Windows e macOS precisam de validação nativa.

No Linux, dê permissão de execução ao AppImage (`chmod +x TurboDraw-Linux-x86_64.AppImage`) e execute-o. No Windows, extraia o ZIP e abra `TurboDraw.exe`. No macOS, extraia o ZIP e abra o `.app`.

[Registro da primeira publicação e seus testes](docs/validation/RELEASES.md).

A versão web requer WebAssembly e WebGL 2.0. Abrir/importar usa o seletor do navegador; salvar/exportar baixa o arquivo para seu computador. Sequências PNG são baixadas em ZIP. Salve uma cópia `.tdraw` para guardar seu trabalho. Não há envio dos desenhos para um servidor. Atalhos reservados pelo navegador e pressão da caneta podem variar entre sistemas; para desenho prolongado, use o pacote desktop.

## Comece aqui

Execute `./bin/draw.sh` (Godot 4.7.2 no PATH) ou `launch.sh` no pacote Linux. Ao abrir, o **guia básico** apresenta os controles: escolha **Fechar guia** para trabalhar ou **Fazer tutorial** para praticar. Reabra por **Ajuda · F1**. O guia inclui os créditos: **Glauber Machado Rodrigues, 2026 — Dedicado aos meus filhos Eduardo e Guilherme.**

1. Crie um **Novo documento**, informe as dimensões em pixels e escolha **Criar documento**.
2. Escolha cor, tamanho e opacidade. Desenhe com caneta ou mouse; a pressão pode controlar tamanho ou opacidade do traço.
3. Use os modos abaixo na camada e no quadro selecionados. Segure a tecla enquanto desenha e solte para voltar ao traço.

| Modo | Como usar | Resultado |
| --- | --- | --- |
| Esboço | Segure **Ctrl** | Referência separada, azul na camada atual e laranja nas demais; não sai no PNG |
| Traço | Desenhe sem modificadores | Contornos e desenho principal |
| Pintura | Segure **Shift** | Cor sempre por baixo dos traços; toque leve fino, pressão alta ampla |
| Sombra / brilho | Segure **Tab** | Máscara sobre a pintura: tom mais escuro sombreia, mais claro ilumina; preserva matiz e transparência |
| Conta-gotas | Segure **Alt** e clique/arraste sobre a arte | Escolhe a cor composta; lupa 4× fora do canvas no canto superior direito |
| Borracha temporária | Segure **Esc**, combinado com o modo desejado | Apaga apenas a subcamada em uso; soltar restaura a ferramenta selecionada |

A sombra leva o valor HSV da cor abaixo diretamente ao valor do tom escolhido, misturado pela opacidade. Não cria pixels nas áreas transparentes. A sombra modifica somente a pintura; os traços e esboços ficam preservados. Ctrl tem prioridade sobre Tab e Shift. As duas caixas de exibir esboços começam marcadas; o rascunho atual começa com 60% de transparência (40% de opacidade), e os outros usam 50%. Ctrl exibe todos sem alterar esses percentuais.

**Navegação e histórico:** roda para zoom, botão do meio para arrastar, **F** para ajustar, **0** para 100%, **Z** para desfazer e **X** para refazer. **B/E** selecionam pincel/borracha.

**Camadas e animação:** adicione e selecione camadas no painel direito. Na timeline, crie ou duplique quadros, ajuste duração e FPS e ative onion skin para ver quadros vizinhos. **Espaço** inicia e para a animação.

**Arquivos:** **Ctrl+S** salva o projeto editável `.tdraw`; **Ctrl+O** abre um projeto. Pelo menu Arquivo, importe PNG como camada ou exporte o quadro/uma sequência PNG. Os esboços são referências e ficam fora da exportação.

### Tutorial de subcamadas

Em **Ajuda → Fazer tutorial**, uma folha de treino independente acompanha quatro exercícios: criar um esboço com Ctrl, desenhar o traço, pintar por baixo com Shift e sombrear com Tab. Cada etapa libera **Próxima etapa** depois de um gesto no modo correto. É possível ajustar tamanho e cor, praticar mais ou sair a qualquer momento. Ao concluir, o guia reaparece. A folha de treino é temporária e não altera nem substitui o documento aberto.

## Estado atual

M1 a M4 implementadas: interface Godot, desenho com pressão e histórico, camadas, projetos editáveis e intercâmbio PNG. O Backlog.md registra tarefas, critérios de aceite, dependências e evidências. Não há prazo ou plataforma final de distribuição definidos.

## Milestones

| Milestone | Resultado esperado | Tarefas |
| --- | --- | --- |
| M1 — Projeto básico da aplicação | Base executável, interface de editor, documento vazio e navegação | DRAW-1 a DRAW-6 |
| M2 — Desenho e mesa digitalizadora | Pincel, borracha, cores, pressão da caneta e desfazer/refazer | DRAW-7 a DRAW-9 |
| M3 — Camadas e arquivos | Composição em camadas, projetos editáveis e importação/exportação PNG | DRAW-10 a DRAW-12 |
| M4 — Animação 2D | Timeline, quadros, onion skin, reprodução e sequência PNG | DRAW-13 a DRAW-15 |
| M5 — Distribuição e usabilidade | Medições de desempenho e pacote desktop validado | DRAW-16 a DRAW-17 |

M1 a M4 estão concluídas. Na M5, medições e pacote Linux estão implementados; a nova validação física do pacote com a Wacom permanece pendente. Animação significa inicialmente quadro a quadro; rigging, áudio e exportação de vídeo não estão incluídos neste planejamento.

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

A [M7 — Otimização](<backlog/milestones/m-6 - m7---otimização.md>) reúne 11 tarefas de medição, rasterização, caches, primeiro contato, finalização, paleta de pintura, conta-gotas, contornos, composição de quadros e arquivos grandes. O [relatório da M7](docs/validation/M7.md) reúne as comparações Linux e Web e o registro separado da sessão física com a Wacom.

A [M8 — Camadas 3D e biblioteca de referências articuladas](<backlog/milestones/m-7 - m8---camadas-3d-e-biblioteca-de-referências-articu.md>) reúne 17 tarefas planejadas: composição 2D/3D com transparência, catálogo visual, objetos compostos com rigs e parâmetros, câmera, poses, persistência, histórico e exportação. Inclui árvores, bonecos masculinos/femininos/crianças, animais, motos, carros, naves, casas modulares, prédios, pedras, montanhas, móveis e cadeiras. Todas as tarefas estão em **To Do**; a funcionalidade ainda não está implementada.

A [M9 — Iluminação 2D e materiais para desenho](<backlog/milestones/m-8 - m9---iluminação-2d-e-materiais-para-desenho.md>) reúne 10 tarefas planejadas para luz ambiente, pontual e direcional, receptores por camada, sombras projetadas, relevo/normais, materiais, presets, animação e exportação iluminada. A linha de base, a integração mista e a validação estão no [relatório M9](docs/validation/M9.md).

A [M10 — Formato de assets GMR e adaptador Godot](<backlog/milestones/m-9 - m10---formato-de-assets-gmr-e-adaptador-godot.md>) reúne 11 tarefas planejadas para o pacote neutro `.gmrtd` (JSON e PNGs em ZIP), camadas lógicas, clipes, pivôs, encaixes, perfis de aparência pronta e iluminação dinâmica, importador Godot, reimportação e leitor independente. Referências 3D são exportadas como sprites 2D; malhas e rigs 3D ficam fora desta entrega. Todas as tarefas estão em **To Do**; a funcionalidade ainda não está implementada.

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
| Espaço | Iniciar/parar animação |
| F ou botão Ajustar | Enquadrar a página; acompanha redimensionamento |
| 0 ou botão 100% | Um pixel do documento por pixel da visualização |
| Arquivo → Sair | Encerrar a aplicação |

Os atalhos de navegação não atuam durante o diálogo. Navegação não altera o documento. Pincel, borracha e cores estão descritos na seção M2; camadas e arquivos estão descritos na seção M3 e animação está disponível na timeline.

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
- **Pressão** pode estar desligada, controlar tamanho ou controlar opacidade. O padrão é tamanho. Traços de mouse sem pressão utilizam força completa. Depois que um gesto recebe pressão de caneta, retornar a zero mantém a ponta fina; não volta ao máximo ao levantar a caneta. Hover e soltura não acrescentam tinta.
- **Z** desfaz e **X** refaz, sem Ctrl. Ctrl+Z, Ctrl+Y e Ctrl+Shift+Z também continuam disponíveis. Os botões do painel têm o mesmo efeito. Um gesto completo ocupa uma operação; uma edição nova após desfazer descarta o futuro.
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

`./bin/test.sh` executa as suítes da M1, M2, M3 e M4; `./bin/test.sh --visual` também renderiza as cenas e gera capturas. A suíte M2 verifica pixels, interpolação, alfa, recorte, histórico, pressão simulada e integração com os controles. Os testes de regressão geram imagens com prefixo `regression-`, preservando as evidências originais da M1.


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

**FPS** define exposições por segundo (1–120). **Duração** define quantas exposições o quadro ocupa (1–600): em 12 FPS, duração 3 corresponde a 0,25 s. **Loop** repete a animação. **▶ / ■**, ou Espaço/Enter fora dos campos e diálogos, iniciam/param a prévia a partir do quadro selecionado. Sem loop, a reprodução termina no final. Parar retorna à seleção de edição anterior. Selecionar outro quadro também encerra a prévia; ferramentas, camadas e histórico ficam bloqueados durante a reprodução.

**Onion** mostra o quadro anterior em vermelho e o próximo em azul, com opacidade ajustável. Nas extremidades há somente o vizinho existente; não há retorno circular. A prévia esconde essas referências. Elas não alteram pixels e não aparecem em PNGs ou sequências exportadas.

Salvar grava todos os quadros, suas camadas, ordem, durações, FPS, loop e esboços em `.tdraw` v3. Projetos v1 abrem como um único quadro; v1 e v2 passam a v3 ao salvar. São permitidos até 240 quadros, com 128 camadas por quadro e os limites totais de pixels/arquivo descritos no [formato](docs/project-format.md).

### Exportar sequência

Em **Arquivo → Exportar sequência PNG**, escolha uma pasta pai e um nome para a subpasta da animação. Ela recebe `frame_0001.png`, `frame_0002.png` etc., nas dimensões do documento, mais `sequence.json` com FPS, loop, ordem e durações. Cada arquivo representa um quadro lógico; durações maiores não duplicam PNGs. Ao reconstruir, mostre cada PNG por `duration_ticks / fps` segundos.

A substituição exige confirmação e aceita somente uma pasta de sequência reconhecida, sem arquivos estranhos. A exportação prepara uma pasta temporária antes de substituir o destino e informa falhas, preservando a sequência anterior. Exportar não limpa alterações nem substitui o projeto editável. Consulte [a validação M4](docs/validation/M4.md).


## Pacote Linux e desempenho (M5)

`./bin/package.sh` gera `dist/turbo-draw-linux-x86_64.tar.xz`, um pacote portátil com runtime Godot embarcado. Extraia e execute `launch.sh`; não é necessário instalar Godot ou Node.js para desenhar. O build baixa somente o template Linux oficial necessário, verifica seu SHA256 e inclui licenças, instruções e checksums. A exportação requer Godot 4.7.2 official, Python 3 e as ferramentas descritas no [guia de distribuição](docs/distribution.md).

O alvo inicial é Linux x86_64/kernel ≥ 5.15/glibc ≥ 2.28, OpenGL 3.3 e janela 960 × 640. A validação foi realizada no Arch Linux com Radeon; outras distribuições e plataformas não foram testadas. `./bin/test-package.sh` valida o pacote fora do repositório e `--visual` também renderiza e captura o editor.

As [medições M5](docs/validation/m5/performance.md) registram cinco cenários, tempos de traço, apresentação, troca de quadros, save/load e pico RSS. Traços ficaram dentro da meta local; muitas camadas semitransparentes e muitos blocos aumentam o custo de composição e arquivos. DRAW-18 e DRAW-19 registram esses gargalos com prioridade alta. Os limites de arquivo não são garantia de fluidez.

O [registro M5](docs/validation/M5.md) separa testes do pacote, evidência histórica da Wacom e a nova validação física pendente. Para o teste físico, execute o pacote com `-- --pen-test`; o diagnóstico é local e a execução comum não registra eventos.


## Esboço por camada e quadro

Segure **Ctrl enquanto desenha** para pintar no esboço separado da camada ativa. Ctrl com a borracha apaga apenas esse esboço. Cor, tamanho, opacidade e pressão funcionam como no desenho normal. É possível esboçar mesmo quando a camada final está oculta.

Logo abaixo de **Camada visível**:

- **Exibir esboço da camada** mantém visível o esboço daquela camada.
- **Exibir todos os esboços** mostra os esboços de todas as camadas do quadro exibido, em todos os quadros ao navegar/reproduzir.

Enquanto Ctrl estiver pressionado, todos os esboços do quadro aparecem temporariamente, mesmo com os checkboxes desmarcados. Soltar Ctrl restaura as preferências; perder o foco da janela também remove esse estado temporário. Cada esboço fica acima da pintura e abaixo do traço da própria camada; a arte das camadas superiores também pode cobri-lo. Durante a edição, a composição abaixo do esboço fica em cache e apenas a região alterada é calculada do esboço até o topo. As opções **Exibir esboço da camada** e **Exibir todos os esboços** começam marcadas em novos documentos e camadas. Projetos salvos mantêm suas preferências.

Pressionar/soltar Ctrl no meio de um gesto muda o destino a partir daquele ponto; cada trecho contínuo no mesmo canal gera um item de histórico. Esboços, preferências, exclusão e duplicação participam de desfazer/refazer. Duplicar um quadro copia os esboços independentemente; criar um quadro vazio não copia os pixels. O salvamento v6 preserva todos os canais e preferências. Ctrl temporário não é salvo. **PNG, sequência PNG e onion skin usam apenas o desenho final**; esboços aparecem na visualização conforme os controles.

Validação automatizada e capturas em [esboços](docs/validation/SKETCHES.md).


Abaixo dos controles de esboço, **Opacidade esboço %** ajusta a intensidade da referência da camada ativa (0–100%, padrão **40% de opacidade = 60% de transparência**). Os rascunhos das outras camadas usam **50% de opacidade = 50% de transparência**. Ctrl exibe todos sem reforçar a opacidade. Isso não altera a tinta do esboço, a opacidade do pincel ou o desenho final. A preferência da camada atual acompanha salvamento, duplicação e desfazer/refazer; projetos com uma opacidade já salva preservam esse ajuste. O painel mostra os percentuais atual e dos outros enquanto Ctrl está pressionado. [Validação](docs/validation/SKETCH_ORDER.md).


Nas opções de esboço, os seletores **Esboço atual** e **Outros esboços** controlam a cor de visualização: azul-claro vivo (`#42CFFF`) para a camada ativa e laranja-claro vivo (`#FFB35C`) para as demais. Trocar a camada ou navegar entre quadros atualiza esses papéis automaticamente. As duas cores valem para o documento, são salvas e possuem desfazer/refazer. A tinta original permanece intacta; apenas a cor exibida muda, preservando o alfa e a opacidade de exibição de cada referência. PNGs e sequências continuam sem esboços.


**Esc** ativa a borracha temporariamente e destaca o botão correspondente. Soltar retorna à ferramenta que estava selecionada, inclusive se já era a borracha. **Ctrl+Esc** apaga apenas o esboço. A troca também funciona no meio de um gesto, com histórico por trecho; perder o foco restaura a ferramenta selecionada. **Espaço** inicia/para a animação, sem interferir na digitação ou nos diálogos. Para deslocar a página, use o botão do meio.

Validação das cores e atalhos em [controles do editor](docs/validation/EDITOR_CONTROLS.md).

### Traço, pintura e sombra

Cada camada de cada quadro contém traço, pintura, sombra e esboço independentes. Sem modificador, o pincel desenha no **traço**. Segure **Shift** para pintar por baixo: o diâmetro da pintura é `4 × tamanho × pressão²`, enquanto o traço no modo de pressão por tamanho usa `tamanho × pressão`. Pintura, borracha e sombra usam a mesma curva de tamanho, além da opacidade escolhida: `4 × tamanho × pressão²`, com mínimo de 1px. Com tamanho 20, 25% de pressão dá 5px, 50% dá 20px e 100% dá 80px.

Ao terminar um traço livre de pintura que fecha uma volta, o interior é preenchido automaticamente com a mesma cor e opacidade. A ponta pode encostar ou cruzar qualquer trecho anterior do próprio gesto; ultrapassar o encontro ou continuar numa cauda não perde o fechamento. A detecção considera a pressão em cada trecho e tolera pequenas folgas de até 2px além da largura da ponta. O preenchimento respeita a seleção e pode ser desfeito junto com o gesto. Contornos abertos e formas geométricas mantêm seu comportamento habitual.

Segure **Tab** para desenhar a máscara de sombra com a cor atual. Ela preserva matiz, saturação e alfa da arte abaixo e ajusta seu valor HSV para o valor do tom escolhido, sem média; a opacidade mistura esse resultado proporcionalmente. Um tom mais claro ilumina, um mais escuro sombreia. Não cria tinta em áreas transparentes. A sombra afeta somente a pintura da própria camada e das camadas inferiores. Traços, inclusive suas bordas semitransparentes, e esboços não recebem sombra. A pintura de camadas superiores ainda pode cobrir os traços inferiores.

Durante o sombreamento à mão livre, a aplicação atualiza apenas o quadrado afetado pelo movimento e mantém o restante estático. Ao soltar a caneta, sincroniza os blocos tocados.

**Esc+Shift** apaga pintura; **Esc+Tab** apaga a máscara de sombra e revela a arte original. Ctrl tem prioridade (esboço), depois Tab (sombra), depois Shift (pintura). Soltar o modificador volta ao traço; mudanças durante um gesto separam o histórico por trecho. Duplicação, undo/redo, salvamento e exportação incluem as novas subcamadas. Arquivos v1–v3 abrem com a arte existente no traço.

### Conta-gotas e paleta de cores

Segure **Alt** e clique ou arraste sobre a arte para amostrar a composição final das camadas visíveis do quadro atual. Transparência, cores de referência dos esboços e onion skin não substituem a cor escolhida. A lupa fixa de **4×** aparece acima do painel direito, fora do canvas, com mira, coordenadas e hexadecimal. Soltar Alt ou perder o foco fecha a lupa; escolher cor não pinta nem apaga.

A paleta **Última + dominantes** começa pela última cor escolhida (borda clara), seguida de até sete cores representativas obtidas por k-means RGB ponderado pela cobertura e alfa somente das subcamadas de pintura visíveis do quadro atual, compostas com a opacidade das camadas. Traços, sombras e esboços não participam do cálculo. Clique numa amostra para usar essa cor. A paleta se recalcula após desenho, undo/redo, alterações de camadas e troca de quadro; não é uma fila de cores repetidas. A extração é determinística e limitada a uma amostra de blocos/pixels para manter a interface responsiva. A última cor fica salva no `.tdraw`; os clusters são reconstruídos ao abrir. Escolher cor não cria operações no histórico de desenho.

**Esc** agora é a borracha temporária. Em diálogos, Esc mantém a função de cancelar. A borracha, inclusive ponta invertida, e o sombreamento usam a mesma resposta gradual de pressão da pintura.

## Formas e grade (M6)

Contribuição de Marcelo Henrique Gonçalves (@billmask), integrada pela PR #1. Tarefas DRAW-35 e DRAW-36 no Backlog; o teste físico das formas com a Wacom continua pendente.

### Formas geométricas

Escolha uma forma pelos botões da paleta **FORMAS**, no painel de ferramentas. As letras não selecionam formas. Encoste a caneta (ou pressione o botão esquerdo) na página, arraste e solte. Durante o arrasto aparece uma prévia; os pixels só mudam ao soltar.

| Forma | Arrasto define | Com opção 1 |
| --- | --- | --- |
| Reta | início e fim | ângulo em múltiplos de 45° |
| Retângulo | caixa entre os cantos | quadrado |
| Quadrado | lado pelo maior eixo | — (sempre regular) |
| Losango | caixa; vértices nos pontos médios | diagonais iguais |
| Triângulo | caixa; vértice superior central | equilátero |
| Círculo | diâmetro pelo maior eixo | — (sempre regular) |
| Elipse | caixa | círculo |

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

O zoom de 100% passa para **0**. Shift e Alt deixam de alterar a geometria das formas; G e P deixam de acionar essas opções. Esc continua cancelando uma forma em andamento. Os números digitados em campos e diálogos não alteram a ferramenta. Os atalhos de arquivos e histórico, como Ctrl+S e Ctrl+Z, permanecem disponíveis.

As formas também respeitam as subcamadas: Ctrl direciona ao esboço, Shift à pintura e Tab à sombra; Alt continua como conta-gotas. Esses modos não alteram proporção nem centro. Esc antes de começar permite apagar com uma forma; durante uma prévia, Esc cancela o arrasto.

[Contribuidores](CONTRIBUTORS.md).

## Balde e seleção

Segure **A** com o pincel ou a borracha e clique: o balde preenche ou apaga uma região contígua da **subcamada em uso**. Os limites são lidos dessa mesma subcamada: traço normalmente, pintura com Shift, sombra com Tab, esboço com Ctrl. Cor, opacidade e seleção são respeitadas. Um preenchimento gera uma operação de desfazer; Esc cancela uma operação grande antes de aplicar a tinta. Soltar A restaura a ferramenta anterior.

Segure **S** e desenhe para selecionar. A área selecionada recebe uma sobreposição azul-ciano, sem alterar o desenho; o início fica marcado por um círculo amarelo. Volte ao início e solte para fechar o contorno e incluir o interior. **Dois toques ou duplo clique com S pressionado usam a varinha mágica:** acrescentam a região contígua da cor tocada na subcamada em uso. Esc junto de S permite subtrair seleção.

Enquanto S estiver pressionado, **1 limpa a seleção** e **2 seleciona tudo**, conforme a barra de contexto. Ao soltar S, a seleção continua limitando pincel, borracha, formas e balde. A seleção é independente por quadro e compartilhada pelas camadas desse quadro. É uma ferramenta da sessão: não altera o estado salvo, não aparece em PNG/onion skin e não é gravada no `.tdraw`.

Os modos temporários não se ativam enquanto você digita em campos ou usa diálogos. Ctrl+S continua salvando o projeto. As letras L, R, Q, D, T, C e O foram liberadas; a escolha das formas ocorre pelos botões.
