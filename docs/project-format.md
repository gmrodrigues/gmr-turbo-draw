# Projeto Turbo Draw `.tdraw`, versões 1, 2, 3, 4 e 5

Um arquivo `.tdraw` é um ZIP padrão com manifesto JSON UTF-8 e imagens PNG de blocos. Não usa a desserialização de Resources ou scripts. A abertura nunca extrai caminhos para o sistema de arquivos; somente entradas declaradas e canônicas são lidas pelo ZIPReader.

## Manifesto v1 (compatibilidade)

O arquivo obrigatório `manifest.json` tem este formato:

```json
{
  "format": "gmr-turbo-draw",
  "version": 1,
  "width": 512,
  "height": 384,
  "active_layer_id": 2,
  "layers": [
    {
      "id": 1,
      "name": "Fundo",
      "visible": true,
      "opacity": 1.0,
      "tiles": []
    },
    {
      "id": 2,
      "name": "Desenho",
      "visible": true,
      "opacity": 0.5,
      "tiles": [{"x": 0, "y": 0, "file": "layers/2/0_0.png"}]
    }
  ]
}
```

Esse exemplo requer a entrada `layers/2/0_0.png`. Camadas aparecem da inferior para a superior, com IDs inteiros únicos de 1 a 2147483647. A camada ativa deve existir. IDs de novas camadas são derivados dos existentes; o contador não é persistido. Se o limite numérico for atingido, é escolhido um identificador livre.

Dimensões e coordenadas devem ser números inteiros; strings numéricas não são aceitas. Nome é uma string não vazia de até 128 caracteres. Visibilidade é booleana. Opacidade é um número finito de 0 a 1, multiplicado pelo alfa dos pixels durante a composição.

## Blocos

Cada bloco tem **64 × 64 pixels**, incluindo os blocos das bordas. `x` e `y` são índices não negativos dos blocos, não posições de pixels. O caminho deve ser exatamente `layers/<id>/<x>_<y>.png`. Os PNGs são convertidos para RGBA8 na leitura. A área do último bloco que ultrapassa as dimensões da página precisa ter alfa zero. Blocos inteiramente transparentes não precisam existir e são descartados na leitura.

São permitidas as entradas de diretório opcionais `layers/` e `layers/<id>/` necessárias aos blocos. Arquivos extras, caminhos fora do padrão, blocos duplicados, IDs duplicados ou referências ausentes são recusados. Não há preview obrigatório, compactação de histórico ou dados executáveis.

## Limites da versão 1

- Dimensões de 1 a 8192 pixels em cada eixo.
- De 1 a 128 camadas.
- Até 16384 blocos no total de todas as camadas, equivalente a até 256 MiB de pixels RGBA8 decodificados.
- ZIP e soma dos conteúdos descompactados de até 256 MiB; manifesto de até 4 MiB; PNG de bloco de até 128 KiB.
- ZIP padrão de um único disco, sem criptografia ou ZIP64, com métodos Store ou Deflate.

O índice central é conferido antes de ler/descompactar as entradas, e os cabeçalhos PNG são conferidos antes da decodificação. Arquivos fora dos limites ou versões futuras são recusados com mensagem e sem substituir o documento. O limite de tamanho do arquivo também se aplica ao salvar; uma imagem com dados pouco compressíveis pode atingir esse limite antes do limite de blocos.

## Salvamento e estado de sessão

O escritor produz um temporário na mesma pasta, fecha o ZIP e faz uma leitura completa de validação antes de renomeá-lo para o destino. Em caso de erro, remove o temporário e preserva o arquivo anterior. Essa operação não promete recuperação após queda de energia ou falhas do sistema de arquivos.

Dimensões, conteúdo e metadados das camadas e seleção ativa são persistidos. Histórico, zoom, pan, ferramenta, cor, tamanho e pressão são estado de sessão. Um projeto aberto começa sem histórico e com estado de edição limpo. A camada selecionada é preservada no salvamento, mas uma seleção posterior isolada não marca conteúdo como alterado.

## PNG e intercâmbio

PNG importado é convertido para RGBA8, posicionado em (0,0) numa nova camada e recortado às dimensões atuais. PNG exportado é a composição visível nas dimensões da página, com alfa, sem o quadriculado, sem zoom e sem dados de camadas. Ambos são separados do formato editável.


## Manifesto v2 (compatibilidade)

A versão 2 mantém `format`, `width` e `height`, substituindo `layers`/`active_layer_id` da raiz por:

```json
{
  "frames": [{
    "id": 1,
    "duration_ticks": 1,
    "active_layer_id": 1,
    "layers": [{"id": 1, "name": "Camada 1", "visible": true, "opacity": 1.0, "tiles": []}]
  }],
  "active_frame_id": 1,
  "fps": 12,
  "loop": true
}
```

A raiz contém também `version: 2`. A ordem do array determina a reprodução; IDs não determinam a ordem. Há de 1 a 240 quadros, cada um com 1 a 128 camadas; IDs de quadros são únicos e IDs de camadas são únicos no documento inteiro. Durações são inteiros de 1 a 600 exposições, FPS inteiro de 1 a 120 e loop booleano. Seleções ativas devem existir.

Os blocos usam caminhos `frames/<frame_id>/layers/<layer_id>/<x>_<y>.png`; diretórios opcionais correspondentes são aceitos. Valem os mesmos limites totais de 16384 blocos, 256 MiB e manifesto de 4 MiB da v1, compartilhados por todos os quadros. A leitura v1 cria quadro 1 com duração 1, FPS 12 e loop ativo. A leitura v2 preserva os quadros; a escrita atual produz v3. Histórico, reprodução e onion skin continuam sendo estado de sessão.

## Sequência PNG

`sequence.json` tem `format: "gmr-turbo-draw-sequence"`, `version: 1`, `width`, `height`, `fps`, `loop` e um array ordenado `frames`. Cada item registra `file` (`frame_0001.png` em diante), `frame_id`, `duration_ticks` e `duration_seconds`. A duração normativa é `duration_ticks / fps`. PNGs têm composição RGBA nas dimensões do documento e excluem onion skin. Não é um projeto editável nem um contêiner de vídeo.


## Manifesto v3 (escrita atual)

A estrutura de quadros v2 é mantida. A raiz acrescenta `show_all_sketches` (booleano obrigatório) e cada camada acrescenta `sketch_visible` (booleano obrigatório) e `sketch_tiles` (array obrigatório, possivelmente vazio). Os itens de `sketch_tiles` têm os mesmos campos, dimensões, recorte e validação dos blocos finais, com caminho canônico `frames/<frame_id>/layers/<layer_id>/sketch/<x>_<y>.png`. Diretórios opcionais correspondentes são aceitos; outros conteúdos e duplicatas são recusados.

A versão 3 evita que leitores antigos ignorem silenciosamente esboços. Projetos v1/v2 são lidos com canais de esboço vazios e preferências desativadas. O limite de 16384 blocos e 256 MiB é **compartilhado** por desenho final e esboços de todas as camadas/quadros. Esboços preservam cor e alfa RGBA8, usando o mesmo orçamento de histórico, que continua sendo estado de sessão.

As preferências individual e global são persistidas e participam do histórico. O override transitório Ctrl pertence à visualização e não é serializado. Esboços são referências: não entram na composição usada para exportar PNG/sequência ou nas referências onion skin. A visualização intercala cada esboço acima de sua camada, independentemente da visibilidade/opacidade dos pixels finais dessa camada.


### Opacidade do esboço (extensão compatível da v3)

Cada camada pode conter `sketch_opacity`, número finito de 0 a 1. A ausência em arquivos v3 anteriores significa 0,25; v1/v2 também iniciam com 0,25. A escrita atual grava o campo. É uma preferência de visualização por camada, copiada e incluída no histórico junto aos metadados. Ctrl aplica temporariamente `max(0.9, sketch_opacity)` na composição visual, sem mudar o valor salvo nem os pixels. Como as imagens não mudam, não há perda de dados ao abrir com um leitor v3 anterior que desconheça a preferência.


### Cores de visualização dos esboços (extensão compatível da v3)

A raiz pode conter `current_sketch_color` e `other_sketch_color`, strings RGB com exatamente seis dígitos hexadecimais, sem `#` ou alfa. Defaults quando ausentes: `42cfff` e `ffb35c`. v1/v2 também recebem esses defaults. Valores de outros tipos ou com caracteres inválidos são recusados. O escritor atual inclui os dois campos.

São preferências do documento com histórico; o papel atual/demais depende da camada ativa de cada quadro exibido. A visualização substitui o RGB pela cor correspondente e conserva o alfa original multiplicado pela opacidade normal ou pelo reforço Ctrl. Os PNGs de blocos mantêm as cores originais; exportações finais não incluem referências. Leitores v3 anteriores podem ignorar essas preferências sem perder pixels.

## Manifesto v4: subcamadas

A escrita passa a v4 para impedir abertura incompleta em leitores antigos. Mantém campos de v3, com `tiles` para o traço e dois arrays obrigatórios por camada: `paint_tiles` e `shadow_tiles`. Seus caminhos canônicos são `frames/<frame>/layers/<layer>/paint/<x>_<y>.png` e `frames/<frame>/layers/<layer>/shadow/<x>_<y>.png`. Compartilham o limite global de blocos, validação PNG, coordenadas e memória. v1–v3 continuam aceitos, recebendo pintura/sombra vazias.

Ordem por camada: pintura, traço, máscara de sombra, esboço opcional. A máscara usa RGB para armazenar o tom e alfa para cobertura. A composição altera apenas o valor HSV da arte já composta abaixo: interpolar entre valor original e média com o tom, usando alfa da máscara × opacidade da camada. Alfa original, matiz e saturação são preservados.

O campo opcional de raiz `last_chosen_color` guarda a última cor do pincel em oito dígitos hexadecimais RGBA. Ausência usa `293b69ff`; valores inválidos são rejeitados. A paleta k-means é derivada dos pixels finais do quadro atual e não precisa ser serializada. A escolha é uma preferência de ferramenta, sem operação extra de undo.

## Versão 5: valor previsível de sombra

O formato gravado passa a v5 para identificar a nova semântica da sombra. Não há média com o tom abaixo: `V_final = lerp(V_base, V_tom, alfa_máscara × opacidade_camada)`. Em cobertura total, o valor final é exatamente o do tom escolhido; reaplicar esse tom não escurece novamente. Matiz, saturação e alfa vêm da arte abaixo.

Leitura de v1–v4 continua disponível. Máscaras antigas conservam seus tons armazenados, agora interpretados como valores alvo diretos; portanto a aparência das sombras antigas pode mudar, conforme a nova regra solicitada. Leitores anteriores rejeitam v5 para evitar uma abertura silenciosa usando a fórmula antiga.

## Preservação dos traços na composição

A sombra altera somente a contribuição da pintura acumulada, preservando os traços de todas as camadas e os esboços. A composição mantém contribuições RGB pré-multiplicadas separadas para pintura e traços; fontes superiores continuam ocluindo ambas na ordem normal das camadas. Bordas semitransparentes dos traços mantêm sua contribuição original. A estrutura do arquivo permanece v5; máscaras existentes passam a obedecer essa regra ao abrir.

## Versão 6: grade e formas com todas as subcamadas

A escrita passa a v6 e acrescenta o objeto obrigatório `grid`: `mode` (`cartesian`/`polar`), `visible`, `magnet`, `spacing_x`, `spacing_y`, `origin_x`, `origin_y`, `radius_step` e `angle_step`. Espaçamentos e raio variam de 2 a 1024 px; o passo angular, de 1 a 90°; a origem deve estar dentro das dimensões da página. A validação ocorre antes de aplicar os valores.

Traço, pintura, sombra, esboço, cores e metadados da v5 permanecem preservados. Leitores anteriores rejeitam v6 para evitar perda silenciosa da grade. Projetos v1–v5 continuam aceitos e recebem a grade padrão se ela não estiver presente.

A versão de teste original da PR #1 usava v3 para grade, antes de incorporar os esboços da main. Ela é identificada pela presença de `grid` e ausência de `show_all_sketches`; seus pixels são lidos como traço e a grade é validada. O v3 da main continua exigindo os campos dos esboços. A próxima gravação de ambos usa v6.

## Seleção da sessão

Cada quadro mantém uma máscara de seleção temporária em blocos L8. Ela limita a rasterização e o balde em todas as camadas e subcamadas do quadro, sem integrar a imagem composta. Não é serializada no manifesto nem nos PNGs; a estrutura de projeto permanece v6. Ao reabrir, o desenho permanece idêntico e a seleção começa desativada.
