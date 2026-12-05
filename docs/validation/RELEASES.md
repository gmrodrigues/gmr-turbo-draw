# Publicação Web e desktop — DRAW-28

Publicação concluída pelo [GitHub Actions, execução 47582096984](https://github.com/gmrodrigues/gmr-turbo-draw/actions/runs/47582096984), com jobs build, pages e release concluídos com sucesso.

Código publicado: `10a3dc9d174436b1dc2c28c695547ae988fd2a19`. Tag contínua e deployment GitHub Pages conferidos nesse SHA. Este documento registra a execução; mudanças posteriores são publicadas pelo mesmo workflow.

- [Aplicativo Web](https://gmrodrigues.github.io/gmr-turbo-draw/)
- [Downloads desktop](https://github.com/gmrodrigues/gmr-turbo-draw/releases/tag/continuous)
- [Captura do runtime Web em Chromium](releases/web-startup.png)
- [Checksums da publicação](releases/SHA256SUMS)

## Artefatos

Linux x86_64: `TurboDraw-Linux-x86_64.AppImage` e `turbo-draw-linux-x86_64.tar.xz`. Windows x86_64: `TurboDraw-Windows-x86_64.zip`. macOS Intel/Apple Silicon: `TurboDraw-macOS-universal.zip`, com `.app` assinado ad hoc pelo Godot e sem notarização/certificado comercial. AppImage é exclusivo de Linux. Licenças do Godot acompanham os pacotes.

Os quatro hashes do SHA256SUMS foram comparados com os digests SHA256 dos assets retornados pela API do GitHub Releases; todos coincidem. A release contém os quatro pacotes e o manifesto.

## Validação

- 504 verificações headless e 515 gráficas em Xvfb, usando áudio Dummy no runner sem dispositivo de som.
- Exportação dos quatro destinos pelo Godot oficial 4.7.2. Engine, templates e appimagetool com SHA256 fixado.
- Export Web sem threads, compatível com a hospedagem estática do Pages sem cabeçalhos de isolamento.
- Chromium abre o WebAssembly/WebGL exportado e renderiza o guia inicial com créditos, sem erros de script. A captura acima foi inspecionada.
- Testes do pacote Linux: 23 verificações; AppImage executado sem FUSE e submetido ao mesmo smoke test.
- Pages público respondeu HTTP 200 para HTML e WebAssembly; `.wasm` servido como `application/wasm`. Deployment `8317495137` em estado success.
- Ajuda/tutorial: treino separado em quatro etapas, sem substituir documento; validação inclui dimensões mínimas, créditos, avanço após exercício e saída/reinício.

Windows e macOS foram exportados no runner Linux; não houve execução nativa nesses sistemas. A validação física da Wacom permanece separada dos testes de eventos sintéticos.

## Funcionamento contínuo

Push em main executa testes e atualiza Pages, tag e assets da release continuous. Tags v* geram releases versionadas. O workflow pode ser iniciado manualmente. Permissões de escrita limitadas aos jobs de publicação; Actions fixadas por commit.

No navegador, uploads locais abrem/importam arquivos. Salvar e exportar usam downloads; sequência PNG gera ZIP. Os desenhos não são enviados a um serviço de processamento.

Referências técnicas: [export Web no Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html), [JavaScriptBridge](https://docs.godotengine.org/en/stable/classes/class_javascriptbridge.html), [deploy-pages](https://github.com/actions/deploy-pages), [appimagetool 1.9.1](https://github.com/AppImage/appimagetool/tree/1.9.1).
