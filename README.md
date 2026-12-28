# ZBAY B42

Computador, Knox Bank, loja, pedidos e entregas físicas para a Build 42 em modo solo. **Confirmar e pagar** debita o meio selecionado no jogo. Use um save de teste.

## Instalação e teste manual

Copie a pasta interna `ZBAY_B42` para `%UserProfile%\Zomboid\mods`. Confira se existe `Zomboid\mods\ZBAY_B42\42\mod.info` e mantenha a pasta `common`. Ative ZBAY B42 em uma partida solo de teste, sem o original.

- Clique com o botão direito em um computador de mesa existente. Teste de longe, ao lado e atrás de uma parede. A abertura exige aproximação e acesso ao objeto.
- Com energia, ligue cada orientação de appliances_com_01_72 a 75. Confira som, luz, orientação da tela e janela. Feche, use novamente e desligue pelo botão e pelo menu. A luz deve desaparecer e o sprite inicial deve voltar.
- Ande durante a inicialização e repita em outro computador. Não deve sobrar janela ou luz do anterior.
- Teste um apagão antes, durante e depois de ligar. Sem energia, a opção deve ficar indisponível. Repita com gerador ligado e desligado. No exterior, compare a opção de geradores externos ativada e desativada.
- Afaste-se com a janela aberta. Confira o desligamento. Saia e recarregue com o computador ligado e desligado. Um sprite já aceso deve permitir usar ou desligar. Verifique se não aparecem luzes duplicadas.
- Alterne entre português brasileiro e inglês e reinicie o jogo. Confira textos, tamanho da janela e botões. Procure erros de ZBayComputer em `%UserProfile%\Zomboid\console.txt`.

## Loja e carrinho

1. Ligue o computador e clique no monitor **Abrir loja**. Confira os ícones, nomes, identificadores e preços. Use as setas para mudar de página.
2. Escolha uma categoria e depois um tipo. Pesquise por nome ou ID com **Buscar** ou Enter. Para limpar, apague a busca, selecione todas as categorias e busque novamente.
3. Adicione dois produtos diferentes pelos botões + e confira o total. Abra o carrinho, diminua a quantidade com − e confira se a linha desaparece ao chegar a zero.
4. Volte à área de trabalho e abra a loja novamente. O carrinho deve permanecer enquanto o computador continuar ligado. Desligar, perder energia ou sair da sessão descarta o carrinho.
5. Compare **Conferir saldo** antes e depois de colocar notas soltas de dinheiro no inventário ou mochila. Cada Base.Money vale $1. Cada Base.MoneyBundle vale $100. A conta aparece separadamente. Confira se a consulta preserva o dinheiro.
6. Repita com outro mod de itens ativo e procure um produto pelo ID completo. Verifique se a queda de energia também fecha a loja com um filtro aberto.

O catálogo usa os itens carregados na partida e ignora duplicatas, itens ocultos, obsoletos, o módulo ZBY e dinheiro avulso ou em maço. O preço provisório de $1 a $99 é calculado pelo identificador. A configuração de preços do Sandbox será tratada em #24.

## Pedidos e entregas em modo solo

1. Fique no ponto desejado ao ar livre, no térreo e sem veículo. Clique com o botão direito e escolha **ZBAY - Entregar onde estou**. Confira o marcador e clique com o botão direito novamente para confirmar as coordenadas. Não precisa de caixa de correio.
2. Na loja, abra **Carrinho → Revisar pedido**. Confira endereço, prazo, frete e total. O botão à esquerda alterna a modalidade. A entrega normal leva 24 horas de jogo e tem frete grátis. A expressa leva 1 hora e custa $50 de frete por padrão. Ajuste os prazos, o frete expresso e o reembolso nas opções Sandbox do ZBAY.
3. Selecione **Confirmar e pagar**. Cada pedido cabe em uma única caixa de até 20 kg. Confira se a cobrança inclui o frete uma única vez e se o carrinho esvazia. Sem endereço, dinheiro ou espaço na caixa, o pedido deve ser recusado sem cobrança.
4. Consulte **Meus pedidos** na loja. Use **Anterior** e **Próximo** para consultar outros pedidos. Até a metade do prazo, teste cancelar e confirmar. O padrão é reembolso integral pelo meio de pagamento original, inclusive do frete. Teste também com o reembolso desativado em outro mundo.
5. Faça um pedido expresso, desligue o computador e recarregue o save antes do prazo. Confira a previsão e avance o tempo. O processamento ocorre a cada 10 minutos de jogo, mesmo com o computador desligado. Procure uma única encomenda ZBAY no chão e abra pelo inventário do jogo. Verifique quantidades e IDs. Recarregue novamente e confirme que não apareceu outra caixa.
6. Repita longe da área de entrega e depois com um veículo estacionado no destino. O pedido deve aguardar a área carregar ou o local ser liberado. Para redirecionar, marque e confirme outro endereço e use **Usar novo endereço** em **Meus pedidos**. Só o pedido selecionado será redirecionado.
7. Os pedidos pertencem ao personagem. O histórico registra a entrega no chão, sem verificar a retirada. Se um produto não puder ser criado no vencimento, o pedido falha com devolução integral. A validação em servidor fica para #29.

## Knox Bank

O aplicativo do computador e o caixa eletrônico acessam a mesma conta por personagem. O saldo, a referência do cartão ativo e o extrato ficam no ModData do personagem. O cartão físico não armazena dinheiro. O modo multijogador permanece desativado para as operações bancárias e os pedidos.

| Opção Sandbox | Padrão | Efeito |
|---|---|---|
| Saldo inicial | $0 | Aplicado uma vez, na criação da conta |
| Limite por operação | $10.000 | Cada depósito ou saque |
| Somente caixa eletrônico | Desativado | Quando ativado, depósitos e saques ficam restritos ao ATM |
| Extrato | 100 | Quantidade máxima de lançamentos recentes |

### Validação em partida

1. Entre em um save solo de teste com duas unidades de `Base.MoneyBundle` na mochila e nenhuma nota. Abra o computador e escolha **Knox Bank**. Clique em **Emitir cartão**. A emissão cria um cartão Knox Bank com o modelo de `Base.CreditCard`.
2. Deposite $135. Com as opções padrão, confira $135 na conta e $65 no inventário. Saque $110. Espere $25 na conta e $175 em dinheiro, incluindo um maço. Use **Atualizar** após mover itens manualmente.
3. Guarde o cartão em uma gaveta. O saque e o pagamento no cartão devem ser recusados. Solicite a segunda via e confirme. Deixe apenas o cartão antigo no inventário e verifique se continua recusado. Recupere o novo cartão.
4. Use o botão direito em um caixa eletrônico ligado e compare saldo e extrato. Afaste-se ou interrompa a energia para verificar o fechamento. Teste também um mundo com a opção de depósitos e saques somente no ATM.
5. Reponha o saldo. Em **Carrinho → Revisar pedido**, alterne **Usar cartão** e **Usar dinheiro**. O meio ativo aparece junto ao total. Compre no cartão e cancele durante a preparação com reembolso habilitado. Confira um único estorno do valor com frete no extrato. Repita em dinheiro e verifique que a conta permanece igual.
6. Saia e recarregue o save. Confira o saldo, o extrato e a validade do cartão. Outro personagem deve ter conta independente.
7. Para avaliar travamentos, repita o depósito com 200, 1.000 e 10.000 notas, inclusive em bolsas. Compare com maços. A suíte verifica valores e operações agrupadas em inventários simulados. Desempenho e persistência em disco exigem validação em jogo.

## Testes da lógica

Com JDK 21 no PATH e Project Zomboid 42.23 instalado, execute `./tests/run.ps1` no PowerShell. Para outra pasta de instalação, passe o parâmetro `-Game`. O teste usa Kahlua, ISBaseObject e ISBaseTimedAction do jogo. Objetos, energia, fila, sons, telas, eventos, dinheiro e colocação de caixas são simulados. O teste copia os dados do personagem para verificar a estrutura do pedido, sem abrir um save real. O resultado esperado é PASS.
