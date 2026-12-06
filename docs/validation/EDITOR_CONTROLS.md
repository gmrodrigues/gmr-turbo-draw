> Atualização DRAW-29: a borracha temporária passou de Alt para Esc; Alt agora é conta-gotas. Consulte [conta-gotas, pressão e sombra](PICKER_PRESSURE.md). O registro abaixo descreve a validação original.

# Cores dos esboços e atalhos temporários — DRAW-22 a DRAW-24

Data: 2026-12-05. Godot 4.7.2 official, Linux, Compatibility/OpenGL. Entrada e fluxos automatizados; capturas abertas e inspecionadas pelo agente. Não foi realizado novo teste físico da mesa.

## Resultado

| Execução | Resultado |
| --- | --- |
| [Headless](alt-eraser/tests-headless.txt) | 452 verificações, zero falhas |
| [Gráfica](alt-eraser/tests-visual.txt) | 463 verificações, zero falhas |
| [Pacote headless](alt-eraser/package/headless.txt) | 23 verificações, zero falhas |
| [Pacote gráfico](alt-eraser/package/visual.txt) | 24 verificações, zero falhas |
| [Integridade](alt-eraser/package/integrity.txt) e [SHA256 do arquivo](alt-eraser/package/archive.sha256) | Pacote atualizado em `dist/turbo-draw-linux-x86_64.tar.xz` |

As suítes finais incluem M1 44, M2 55, M3 121, M4 86/89, esboços 120/128 e atalhos 26 verificações. Os dois testes novos da M1 substituem a antiga navegação por Espaço+arrastar pela reprodução solicitada. O pan com botão do meio permanece verificado.

## Auditoria das solicitações

| Pedido | Evidência |
| --- | --- |
| Dois color pickers nas opções de esboço | ColorPickerButtons com swatches e legendas Esboço atual / Outros esboços |
| Azul-claro vivo e laranja-claro vivo por padrão | Defaults exatos `#42CFFF` e `#FFB35C`, verificados no modelo, painel, renderização e pacote |
| Atual versus demais | Selecionar outra camada troca os papéis automaticamente; navegar/duplicar quadros preserva os papéis da camada ativa de cada quadro |
| Cor não destrutiva | Composição substitui somente RGB, conserva alfa e opacidade; bytes originais comparados antes/depois; alfa parcial e reforço Ctrl conferidos |
| Preferências salvas | Duas cores do documento com undo/redo, leitura/escrita v3 e fallback para arquivos anteriores; strings RGB malformadas, sinais, espaços e tipos inválidos recusados |
| Exportação limpa | PNG e sequência excluem esboços, inclusive após escolher novas cores |
| Alt temporário | Pincel persistente permanece selecionado no modelo; botão Borracha fica destacado durante Alt; soltar restaura pincel ou borracha anterior |
| Ctrl+Alt | Apaga somente o esboço e mantém o desenho final; soltar Alt mantendo Ctrl volta ao pincel de esboço |
| Alt durante gesto/foco | Cada trecho usa a ferramenta correspondente e participa do histórico; perder foco remove override e restaura destaque; Alt sem pintar não altera histórico |
| Espaço inicia/para | Eventos de teclado alternam prévia e edição, inclusive com botão Pincel focado; repetição da tecla é ignorada |
| Texto e diálogos | Espaço não inicia reprodução no nome da camada, em Novo documento ou no seletor de cor; volta a funcionar ao fechar diálogo |
| Pacote desktop | Runtime exportado recebe Alt e Espaço, apaga/restaura, salva/reabre cores e anima pelo relógio real; exporta sequência sem referências |

## Capturas inspecionadas

- [Seletores e cores com Ctrl](sketch-colors/pickers-ctrl.png).
- [Cores com opacidade normal de 25%](sketch-colors/pickers-25.png).
- [Janela mínima](sketch-colors/minimum.png), com rolagem no painel direito.
- [Alt pressionado](alt-eraser/held.png), com trecho apagado e Borracha destacada.
- [Alt solto](alt-eraser/released.png), com retorno ao Pincel.

## Isolamento dos testes e compatibilidade

As janelas gráficas dos testes são unfocusable e usam mouse passthrough na janela nativa X11, evitando que movimentos físicos do mouse/mesa substituam amostras sintéticas. A cena real continua recebendo os eventos injetados; essa configuração pertence somente ao harness/autoteste e não à execução normal. Referência: [Window.mouse_passthrough](https://docs.godotengine.org/en/stable/classes/class_window.html#class-window-property-mouse-passthrough). Os testes aguardam a entrega de cada trecho de movimento antes de alternar modificadores.

Cores são campos opcionais de visualização da v3; projetos anteriores continuam abrindo com os padrões novos. A tinta original dos esboços não é recolorida. Alt e Espaço não são preferências persistidas. Espaço+arrastar deixa de ser um atalho de pan; as instruções atuais foram atualizadas. Capturas e registros históricos foram preservados. A validação física pendente da M5 continua separada destes testes automatizados.
