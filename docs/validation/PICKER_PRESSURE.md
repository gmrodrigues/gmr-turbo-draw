# Conta-gotas, pressão e sombra previsível — DRAW-29 a DRAW-32

## Controles

Alt ativa conta-gotas temporário. Clicar ou arrastar escolhe a cor da composição final do quadro atual, respeitando visibilidade, pintura, traço e sombra, sem amostrar referências de esboço/onion skin. Transparência não substitui uma cor válida. O RGB amostrado fica opaco no seletor, evitando que a transparência da camada modifique a opacidade do próximo pincel.

A lupa está fixa no topo do painel direito, fora do canvas e acima da rolagem. Mostra 48×32 pixels do documento em 192×128 pixels de tela (4×), filtro nearest, mira, hexadecimal e coordenadas. Soltar Alt/perder foco desativa e fecha a lupa. Escolher cor não pinta, apaga ou acrescenta undo.

Esc ativa a borracha temporária e retorna à ferramenta anterior ao soltar. Ctrl+Esc apaga esboço, Shift+Esc pintura, Tab+Esc sombra. Esc continua cancelando diálogos e não intercepta campos de texto. Ajuda, README e testes do pacote foram atualizados.

## Paleta

Primeiro slot: última cor escolhida, com borda clara; preferência persistida no campo opcional `last_chosen_color` do projeto. Outros até sete slots: centros k-means RGB dos pixels finais visíveis do quadro, ponderados pela cobertura/alfa e ordenados pelo peso. A escolha é uma preferência de ferramenta e não acrescenta uma operação de histórico.

Extração determinística: até 128 blocos uniformemente selecionados, amostragem de aproximadamente 8192 pixels, histograma RGB de 5 bits por canal, até 512 bins mais significativos e oito iterações. Inicialização weighted farthest-first, sem aleatoriedade; resultados derivados não precisam de serialização. Atualização com debounce após traços, undo/redo, camadas e quadros. Não é um inventário exaustivo de cada pixel de imagens grandes.

## Pressão e soltura

Pintura, sombra e borracha (incluindo ponta invertida) compartilham diâmetro `max(1px, 4 × tamanho × pressão²)`. Com tamanho 20: 25% → 5px, 50% → 20px, 100% → 80px. O traço normal mantém seu modo de pressão configurável.

O fallback de pressão completa aplica-se a gestos de mouse sem amostras de pressão. Depois que um gesto recebe pressão, voltar a zero não significa mouse e não amplia a ponta. Movimento sem contato finaliza o gesto; soltar o botão não acrescenta um carimbo usando a pressão anterior. Isso evita a bolinha terminal e segmentos até a posição de hover.

## Sombra direta

Nova composição: `V_final = lerp(V_base, V_tom, alfa_máscara × opacidade_camada)`. Cobertura total aplica exatamente o valor escolhido, mantendo H/S e alfa da base. Reusar uma cor amostrada em sombra não calcula outra média e não escurece repetidamente. Opacidade parcial continua misturando o efeito; sem base transparente não cria pixels. Exportar uma máscara sem arte abaixo produz uma imagem transparente sem erro.

Formato gravado v5 identifica a mudança de semântica. Projetos v1–v4 continuam legíveis; seus tons de máscara armazenados passam a ser interpretados como alvos diretos e a aparência das sombras antigas pode mudar. Leitores antigos rejeitam v5.

## Validação

Testes específicos incluem clustering/determinismo/ocultação, seleção sem edição, lupa e posição, persistência/compatibilidade, Esc em diálogo, foco e layout mínimo, pressão nos pixels, retorno a zero/hover, mouse, valor direto e reutilização de tom sombreado. Os eventos de pressão são sintéticos; este registro não comprova um novo teste físico da Wacom.

Evidências locais em [picker/](picker/). A publicação pelo workflow também verifica Chromium/WebAssembly, pacote Linux e AppImage. A execução e os downloads estão confirmados abaixo.

### Publicação confirmada

[Actions 47640260491](https://github.com/gmrodrigues/gmr-turbo-draw/actions/runs/47640260491): build, pages e release concluídos com sucesso no commit `2a84ac23e31858ad56660b22333c79b37fd66501`. 549 verificações headless, 560 gráficas, runtime Chromium sem erro de script e 26 verificações em cada pacote Linux/AppImage aprovadas. Os testes gráficos incluem os 44 casos específicos da nova suíte e exportação transparente de máscara sem base.

Tag continuous e deployment Pages `8324723211` conferidos nesse SHA. [Web](https://gmrodrigues.github.io/gmr-turbo-draw/) responde HTTP 200; [downloads desktop](https://github.com/gmrodrigues/gmr-turbo-draw/releases/tag/continuous) atualizados. Os quatro hashes do manifesto foram comparados com os digests da API dos assets publicados e coincidem.

[Resultados do CI](picker/ci-results.txt), [captura web inspecionada](picker/web-startup.png), [lupa ativa](picker/active.png), [checksums](picker/SHA256SUMS). A execução nativa de Windows/macOS e a validação física da mesa permanecem fora desses testes.
