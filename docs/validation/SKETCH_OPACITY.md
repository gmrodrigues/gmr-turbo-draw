# Opacidade do esboço — DRAW-21

Data: 2026-12-05. Godot 4.7.2 official, Linux, Compatibility/OpenGL. Validação de entrada e interface automatizada; capturas abertas e inspecionadas pelo agente. Não se trata de nova validação física da mesa.

## Regra

Cada camada possui **Opacidade esboço %**, de 0 a 100, inicialmente **25%**. A opacidade visual com Ctrl é `max(90%, valor configurado)`: 0/25/90 usam 90%; 95 mantém 95%; 100 mantém 100%. Soltar Ctrl restaura a preferência. O indicador **Com Ctrl: …%** mostra o valor temporário; o campo configurado continua intacto.

A opacidade multiplica o alfa do esboço apenas ao compor a visualização. Ela não modifica pixels, pressão ou opacidade do pincel, nem inclui esboços nas exportações. A preferência é por camada/quadro, possui undo/redo, é copiada independentemente e é salva no campo opcional `sketch_opacity` de `.tdraw` v3. Arquivos anteriores sem esse campo recebem 25%. Valores inválidos são recusados.

## Evidências

- [Headless](sketch-opacity/tests-headless.txt): **391** verificações, zero falhas (87 de esboços/opacidade e 304 regressões).
- [Renderização](sketch-opacity/tests-visual.txt): **401** verificações, zero falhas (94 de esboços/opacidade e 307 regressões).
- Capturas: [25%](sketch-opacity/opacity-25.png), [Ctrl a 90%](sketch-opacity/ctrl-90.png), [Ctrl preservando 95%](sketch-opacity/ctrl-95.png).
- [Janela mínima](sketch-opacity/minimum.png): painel com rolagem e área útil de desenho preservada.
- Pacote Linux: [headless](sketch-opacity/package/headless.txt), [gráfico](sketch-opacity/package/visual.txt), [integridade](sketch-opacity/package/integrity.txt) e [hash do arquivo atualizado](sketch-opacity/package/archive.sha256).

## Auditoria

| Critério | Verificação |
| --- | --- |
| Padrão 25% e controle 0–100% | Valor do modelo e controle real conferidos; alteração da camada ativa pela interface |
| Ctrl no mínimo 90%, preservando maiores | Alfa composto comparado em 0/25/90/95/100%; pixels do viewport comparados em 25%, 90% e 95% |
| Restauração ao soltar | Imagem volta a 25%, campo mantém valor escolhido e indicador temporário desaparece |
| Pixels preservados | Bytes do bloco de esboço comparados antes/depois das mudanças de opacidade |
| Histórico e duplicação | Undo/redo restaura valores; cópia começa com o mesmo valor e pode ser alterada sem afetar a original |
| Persistência/compatibilidade | Comparação de todas as opacidades após salvar/reabrir; v3 sem campo usa 25%; valores negativos, maiores que 1, string e booleano são recusados |
| Pacote | Runtime exportado confere padrão 25% e reabre preferência de 95%, além do fluxo de desenho/animação/exportação existente |

O cenário de perda de foco da suíte libera explicitamente a tecla sintética antes de começar o próximo gesto, evitando deixar estado de entrada artificial pressionado entre cenários. A aplicação continua removendo o override na perda de foco. Capturas históricas e evidências anteriores foram preservadas.

Atualização DRAW-47: rascunhos passam a ficar sob o traço da própria camada, com novos percentuais e cache de composição inferior. Consulte [a validação atual](SKETCH_ORDER.md).
