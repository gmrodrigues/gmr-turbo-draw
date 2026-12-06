> Atualização DRAW-29–32: Esc substitui Alt para borracha, pintura/borracha/sombra compartilham pressão quadrática e a sombra usa valor alvo direto no formato v5. Consulte [validação atual](PICKER_PRESSURE.md). O registro abaixo descreve a implementação original.

# Traço, pintura e sombra — DRAW-25

Cada camada de cada quadro possui quatro dicionários de blocos independentes: pintura, traço, sombra e esboço. `tiles` continua representando traço para preservar os documentos e APIs existentes. Ordem de composição: pintura → traço → sombra → esboço opcional. A sombra também modifica arte já composta nas camadas inferiores, sem afetar as superiores.

Shift seleciona pintura temporariamente, Tab sombra e Ctrl esboço. Prioridade Ctrl > Tab > Shift > traço. Alt continua sendo a borracha temporária, aplicada somente ao destino atual. Trocar modificador no meio do gesto finaliza o trecho e inicia outro no mesmo ponto; perder foco limpa os modos temporários.

Pintura: diâmetro `4 × tamanho × pressão²`, comparado com `tamanho × pressão` do traço no modo tamanho. Com tamanho 20, os diâmetros são cerca de 1px a 10%, 5px a 25%, 20px a 50%, 45px a 75% e 80px a 100%. A pressão da pintura sempre controla o tamanho; opacidade do pincel permanece aplicada. Mouse com pressão zero continua utilizável pelo fallback existente.

Sombra: o tom atual do pincel fornece valor HSV. Mantém H, S e alfa do pixel abaixo, interpolando seu valor até `(valor abaixo + valor do tom) / 2`, pela cobertura/alfa da máscara e opacidade da camada. Tom claro ilumina; tom escuro escurece. Sem arte abaixo permanece transparente. Apagar a máscara revela o original, sem alterar os pixels do traço ou pintura.

Formato v4 salva os novos canais e rejeita subcamadas inválidas usando as mesmas validações e limites globais dos blocos existentes. Leitores antigos rejeitam v4, evitando abertura com perda silenciosa. Leitura v1–v3 mantém tinta antiga no traço. Undo/redo, cópia independente de quadros e custo do histórico incluem os novos canais.

Validação Godot 4.7.2:

- 483 verificações headless: 452 existentes + 31 novas.
- 494 verificações gráficas: 463 existentes + 31 novas (a suíte de subcamadas atualizada foi executada separadamente).
- Pacote Linux exportado: 23 headless + 24 gráficas, sem falhas.
- Testes novos exercitam composição, brilho, transparência, camadas acima/abaixo, pressão, borracha, undo/redo, persistência v4, duplicação independente, eventos de teclado/ponteiro, prioridades e perda de foco.
- Evidências em [planes/](planes/), captura [editor.png](planes/editor.png).

Os eventos de pressão foram injetados nos testes. A resposta física da Wacom permanece para validação manual.
