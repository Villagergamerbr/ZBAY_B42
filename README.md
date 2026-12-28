# ZBAY B42

Primeira etapa de #16 e #30. Interação local com computadores e área de trabalho. A loja, as compras e a sincronização entre jogadores ficam para etapas futuras.

## Instalação e teste manual

Copie a pasta interna `ZBAY_B42` para `%UserProfile%\Zomboid\mods`. Confira se existe `Zomboid\mods\ZBAY_B42\42\mod.info` e mantenha a pasta `common`. Ative ZBAY B42 em uma partida solo de teste, sem o original.

- Clique com o botão direito em um computador de mesa existente. Teste de longe, ao lado e atrás de uma parede. A abertura exige aproximação e acesso ao objeto.
- Com energia, ligue cada orientação de appliances_com_01_72 a 75. Confira som, luz, orientação da tela e janela. Feche, use novamente e desligue pelo botão e pelo menu. A luz deve desaparecer e o sprite inicial deve voltar.
- Ande durante a inicialização e repita em outro computador. Não deve sobrar janela ou luz do anterior.
- Teste um apagão antes, durante e depois de ligar. Sem energia, a opção deve ficar indisponível. Repita com gerador ligado e desligado. No exterior, compare a opção de geradores externos ativada e desativada.
- Afaste-se com a janela aberta. Confira o desligamento. Saia e recarregue com o computador ligado e desligado. Um sprite já aceso deve permitir usar ou desligar. Verifique se não aparecem luzes duplicadas.
- Alterne entre português brasileiro e inglês e reinicie o jogo. Confira textos, tamanho da janela e botões. Procure erros de ZBayComputer em `%UserProfile%\Zomboid\console.txt`.

## Testes da lógica

Com JDK 21 no PATH e Project Zomboid 42.23 instalado, execute `./tests/run.ps1` no PowerShell. Para outra pasta de instalação, passe o parâmetro `-Game`. O teste usa Kahlua, ISBaseObject e ISBaseTimedAction do jogo. Objetos, energia, fila, sons, telas e eventos são simulados. O resultado esperado é PASS.
