# Histórico com Z e X

DRAW-45: Z desfaz e X refaz sem Ctrl. Ambos também funcionam enquanto Shift é usado no modo pintura. Botões, ajuda e README indicam os novos atalhos; Ctrl+Z, Ctrl+Y e Ctrl+Shift+Z continuam disponíveis.

Os atalhos reutilizam as operações de histórico existentes: finalizam o gesto em andamento e respeitam o bloqueio durante reprodução. Campos de texto, diálogos, Alt, Meta e repetição automática não acionam os novos atalhos.

`tests/history_keys_test.gd`: 13 verificações headless e 13 gráficas aprovadas. Exercita entrada de teclado, desfazer/refazer, textos dos botões, modificadores, campos, diálogos, compatibilidade e gesto em andamento. Logs em `history-keys/`.

Suíte completa `./bin/test.sh`: 816 verificações aprovadas, nenhuma falha.
