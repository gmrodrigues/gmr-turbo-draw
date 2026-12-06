# Opções numéricas por ferramenta — DRAW-34

> Registro da branch de teste anterior ao merge. A integração com a main está documentada em [PR_INTEGRATION.md](PR_INTEGRATION.md).

Implementação na branch de teste `test/pr-1-numeric`, baseada na PR #1 (`f47114df38d585e30837186068b3061789840510`). Esta branch não incorpora as alterações posteriores da main.

As formas usam 1 para proporção/ângulo, 2 para centro, 3 para preenchimento (exceto reta), 4 para grade e 5 para ímã. Pincel e borracha usam 1 e 2 para grade e ímã das formas. As teclas alternam opções; não precisam ser mantidas pressionadas. Shift/Alt deixam de alterar a geometria, e P/G/Shift+G deixam de alternar essas opções. Zoom de 100% passa para 0.

A barra inferior mostra somente as opções da ferramenta ativa e seus estados. A janela mínima mantém pelo menos 500×400px de área de desenho. As capturas `context-options.png` e `context-minimum.png` foram inspecionadas visualmente.

Validação: 411 verificações headless e 414 gráficas, sem falhas, pelos comandos `./bin/test.sh` e `./bin/test.sh --visual --audio-driver Dummy`. A nova suíte `tests/context_test.gd` cobre atalhos durante arrasto, isolamento de Shift/Alt, contexto da reta/pincel/borracha, proteção de campos e diálogos, repetição de teclas, combinação com Ctrl/Shift e layout mínimo. A validação não substitui o teste físico da mesa.

```
Headless
RESULT: 42 checks, 0 failures
RESULT M2: 55 checks, 0 failures
RESULT M3: 121 checks, 0 failures
RESULT M4: 86 checks, 0 failures
RESULT M6: 82 checks, 0 failures
RESULT CONTEXT: 25 checks, 0 failures
Gráfico
RESULT: 42 checks, 0 failures
RESULT M2: 55 checks, 0 failures
RESULT M3: 121 checks, 0 failures
RESULT M4: 89 checks, 0 failures
RESULT M6: 82 checks, 0 failures
RESULT CONTEXT: 25 checks, 0 failures
```
