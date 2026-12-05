# Pacote desktop Linux — M5

## Plataforma inicial

Linux x86_64, kernel ≥ 5.15, glibc ≥ 2.28, CPU com SSE4.2, OpenGL ≥ 3.3, X11 ou Wayland/XWayland. Janela mínima 960 × 640; recomenda-se 4 GB de RAM para o sistema, com memória disponível conforme a complexidade do documento. Testado no Arch Linux/kernel 7.3.4, Ryzen 7 5700U e Radeon/Mesa 26.2.7. Outros sistemas, distribuições e arquiteturas permanecem sem validação.

O piso kernel/glibc deriva do ELF e dos símbolos requeridos pelo template Linux oficial, não de um teste em uma distribuição antiga. OpenGL e SSE4.2 seguem os requisitos do renderizador Compatibility do [Godot](https://docs.godotengine.org/en/stable/about/system_requirements.html). Veja [medidas e limites](validation/m5/performance.md) antes de trabalhar com muitas camadas densas.

## Instalar e executar

O build produz `dist/turbo-draw-linux-x86_64.tar.xz` e seu `.sha256`. No diretório do arquivo:

```sh
sha256sum --check turbo-draw-linux-x86_64.tar.xz.sha256
tar -xJf turbo-draw-linux-x86_64.tar.xz
cd turbo-draw-linux-x86_64
sha256sum --check SHA256SUMS
./launch.sh
```

A pasta é portátil e pode ser movida. Não requer sudo, Godot, Node.js, npm ou fontes do repositório. O executável contém o PCK. Se o gerenciador de arquivos remover permissões, execute `chmod +x launch.sh turbo-draw`. Guarde seus projetos `.tdraw` numa pasta de sua escolha. Preferências/logs usam os diretórios XDG do usuário; apagar o pacote não apaga seus projetos.

O arquivo de instruções e as licenças do runtime e de terceiros acompanham o pacote. A distribuição utiliza o runtime oficial do Godot, sem o editor. Não há instalador de drivers, configuração automática da mesa, associação global de extensão ou atualização automática.

## Reproduzir a exportação

Dependências de build: Godot **4.7.2 stable official ed1daf0bf**, Python 3, Bash, `sha256sum` e `rg`. A aplicação distribuída não depende dessas ferramentas. A exportação usa [o preset Linux](../export_presets.cfg) e o [fluxo CLI oficial](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html).

```sh
./bin/package.sh
./bin/test-package.sh
./bin/test-package.sh --visual
```

Na primeira execução, o build obtém somente `templates/linux_release.x86_64` do TPZ oficial por HTTP Range, evitando baixar as outras plataformas. Verifica o CRC do ZIP e o SHA256 fixado `d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63`. O cache fica em `.local/templates/`, ignorado. Range inválido, arquivo incompleto, hash inesperado ou erro de importação/exportação interrompem o build. Não usa templates de outra versão.

Dados XDG do build são temporários. O pacote exclui testes de desenvolvimento, docs, backlog, ferramentas Node, configurações privadas e diagnósticos locais. O autoteste opcional `-- --self-test` permanece no PCK para testar o runtime real; ele usa dados de usuário e sai ao concluir. Prefira `bin/test-package.sh`, que isola esses dados, extrai em pasta temporária com espaços, verifica checksums e restringe PATH a ferramentas do sistema. A execução comum não roda o autoteste.

O tar normaliza proprietário e timestamps; a ordem dos arquivos é fixa. A reprodução é verificada por duas exportações locais e comparação do SHA256 do arquivo final. Isso não promete igualdade com outras versões, builds customizados do engine ou ambientes ainda não testados. O artefato permanece em `dist/`, ignorado pelo Git; os fontes, preset, instruções e hashes de validação são versionados.

## Wacom

A CTL-4100 conectada é identificada como `056a:0374`. Pressão física foi validada na M2; [o registro](validation/M2.md) identifica ambiente, faixa recebida e limitações. Não anuncia inclinação nem borracha invertida. Botões laterais dependem do mapeamento do driver/sessão gráfica: direito dá borracha temporária; meio dá pan. Os testes automatizados do pacote não substituem um teste físico de pressão.

Para validar uma instalação:

```sh
./launch.sh -- --pen-test
```

Faça traços fracos/fortes em tamanho e opacidade, use borracha e histórico, salve/reabra o `.tdraw`, duplique um quadro, altere o desenho e reproduza. O diagnóstico registra eventos recebidos apenas por esta aplicação em `user://pen-test.json` (ou no caminho `TURBO_DRAW_PEN_REPORT`). A execução comum não registra eventos. O estado da nova verificação física M5 fica em [M5.md](validation/M5.md), separado da evidência histórica e dos testes sintéticos.
