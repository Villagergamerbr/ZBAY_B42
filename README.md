# ZBAY B42

Computador, Knox Bank, loja, pedidos e entregas físicas para a Build 42 em modo solo. **Confirmar e pagar** debita o meio selecionado no jogo. Use um save de teste.

## KnoxOS 93 • branch de teste

![Prévia simulada da área de trabalho do KnoxOS 93](docs/knox-desktop.png)

A prévia foi renderizada a partir das chamadas de desenho do painel com fontes aproximadas. A aparência no jogo pode variar.

- Ligue o computador e aguarde 2,4 segundos ou clique na tela para pular. **Fechar** mantém a máquina ligada. **Desligar computador** encerra a sessão.
- Abra aplicativos com dois cliques ou use **Iniciar**. Arraste um ícone até uma posição livre ou solte sobre outro para trocar as posições. Arraste a moldura para mover o computador.
- Em **Iniciar**, alterne o fundo, a abertura por um ou dois cliques e a inicialização. **Restaurar posição dos ícones** reorganiza os atalhos. As escolhas pertencem ao personagem.
- Confira os atalhos com o editor de economia e os minijogos habilitados e desabilitados. [MP] O atalho Meus pedidos segue a configuração de entregas agendadas.
### Janelas e preferências

- Arraste a barra de título. Os três botões minimizam, alternam o tamanho e fecham o aplicativo. O conteúdo dos aplicativos antigos fica centralizado ao maximizar. Em telas menores que o painel mínimo, ele abre em uma janela separada.
- Clique na tarefa ativa para minimizar ou em outra tarefa para restaurar e alternar. Abrir o mesmo atalho recupera a janela existente. O mapa e a revisão da compra usam a mesma tarefa do aplicativo de origem.
- **Configurações** tem quatro abas. Em **Área de trabalho**, ajuste o tamanho do monitor, cores, atalhos, sons, inicialização e comportamento das janelas. Reabra o computador para aplicar o tamanho. As opções de texto ampliado afetam títulos e atalhos.
- Em **Loja e entregas**, escolha filtros iniciais, ordenação, pagamento, frete e avisos. O volume individual é uma porcentagem do limite do Sandbox. A aba **Diagnóstico** mantém as verificações e a confirmação de cada correção.
- Teste o carrinho com o mapa aberto, minimize, abra o banco e volte ao mapa. Repita com a loja e Meus pedidos simultaneamente. Corte a energia com tarefas minimizadas e confirme que não restaram janelas órfãs.

## Instalação e teste manual

Copie a pasta interna `ZBAY_B42` para `%UserProfile%\Zomboid\mods`. Confira se existe `Zomboid\mods\ZBAY_B42\42\mod.info` e mantenha a pasta `common`. Ative ZBAY B42 em uma partida solo de teste, sem o original.

- Clique com o botão direito em um computador de mesa existente. Teste de longe, ao lado e atrás de uma parede. A abertura exige aproximação e acesso ao objeto.
- Com energia, ligue cada orientação de appliances_com_01_72 a 75. Confira som, luz, orientação da tela e janela. Feche, use novamente e desligue pelo botão e pelo menu. A luz deve desaparecer e o sprite inicial deve voltar.
- Ande durante a inicialização e repita em outro computador. Não deve sobrar janela ou luz do anterior.
- Teste um apagão antes, durante e depois de ligar. Sem energia, a opção deve ficar indisponível. Repita com gerador ligado e desligado. No exterior, compare a opção de geradores externos ativada e desativada.
- Afaste-se com a janela aberta. Confira o desligamento. Saia e recarregue com o computador ligado e desligado. Um sprite já aceso deve permitir usar ou desligar. Verifique se não aparecem luzes duplicadas.
- Alterne entre português brasileiro e inglês e reinicie o jogo. Confira textos, tamanho da janela e botões. Procure erros de ZBayComputer em `%UserProfile%\Zomboid\console.txt`.

## Preferências e pedidos

Em **Configurações**, escolha o pagamento inicial da loja, o frete preferido e se deseja avisos e sons de entrega. As mudanças são salvas por personagem. O Sandbox pode desativar sons ou avisos para todos. A retirada continua gratuita. Você pode mudar a escolha no fechamento de cada compra.

Abra **Meus pedidos** diretamente na área de trabalho para consultar itens, rastrear, cancelar ou redirecionar pedidos elegíveis. Voltar retorna à área de trabalho. Na loja e no carrinho, a faixa superior exibe dinheiro físico e saldo Knox Bank. A revisão da compra indica quanto falta para pagar com o método selecionado.

[MP] A loja usa crédito do FleaNet. O atalho de pedidos requer entregas agendadas.

## Loja e carrinho

1. Ligue o computador e clique no monitor **Abrir loja**. Confira os ícones, nomes, identificadores e preços. Use as setas para mudar de página.
2. Escolha uma categoria e depois um tipo. Pesquise por nome ou ID com **Buscar** ou Enter. Para limpar, apague a busca, selecione todas as categorias e busque novamente.
3. Adicione dois produtos diferentes pelos botões + e confira o total. Abra o carrinho, diminua a quantidade com − e confira se a linha desaparece ao chegar a zero.
4. Volte à área de trabalho e abra a loja novamente. O carrinho acompanha o personagem entre computadores, mesmo após desligar, perder energia, se afastar ou recarregar o save. Preços e estoque são verificados novamente ao abrir a loja. Produtos indisponíveis saem do carrinho e as quantidades são limitadas pelo estoque atual.
5. Compare **Conferir saldo** antes e depois de colocar notas soltas de dinheiro no inventário ou mochila. Cada Base.Money vale $1. Cada Base.MoneyBundle vale $100. A conta aparece separadamente. Confira se a consulta preserva o dinheiro.
6. Repita com outro mod de itens ativo e procure um produto pelo ID completo. Verifique se a queda de energia também fecha a loja com um filtro aberto.

O catálogo usa os itens carregados na partida e ignora duplicatas, itens ocultos, obsoletos, o módulo ZBY e dinheiro avulso ou em maço. Os preços seguem as regras em **Economia e Sandbox** abaixo.

## Pedidos e entregas em modo solo

1. Fique no ponto desejado ao ar livre, no térreo e sem veículo. Clique com o botão direito e escolha **ZBAY - Entregar onde estou**. Confira o marcador e clique com o botão direito novamente para confirmar as coordenadas. Não precisa de caixa de correio.
2. Na loja, abra **Carrinho → Revisar pedido**. Confira endereço, prazo, frete e total. O botão à esquerda alterna a modalidade. Confira o cálculo do frete em **Endereços e modalidades**. Ajuste as tarifas e os riscos na página **ZBAY - Entregas**.
3. Selecione **Confirmar e pagar**. Cada pedido cabe em uma única caixa de até 20 kg. Confira se a cobrança inclui o frete uma única vez e se o carrinho esvazia. Sem endereço, dinheiro ou espaço na caixa, o pedido deve ser recusado sem cobrança.
4. Consulte **Meus pedidos** na loja. Use **Anterior** e **Próximo** para consultar outros pedidos. Até a metade do prazo, teste cancelar e confirmar. O padrão é reembolso integral pelo meio de pagamento original, inclusive do frete. Teste também com o reembolso desativado em outro mundo.
5. Faça um pedido expresso, desligue o computador e recarregue o save antes do prazo. Confira a previsão e avance o tempo. O processamento ocorre a cada 10 minutos de jogo, mesmo com o computador desligado. Procure uma única encomenda ZBAY no chão e abra pelo inventário do jogo. Verifique quantidades e IDs. Recarregue novamente e confirme que não apareceu outra caixa.
6. Repita longe da área de entrega e depois com um veículo estacionado no destino. O pedido deve aguardar a área carregar ou o local ser liberado. Para redirecionar, marque e confirme outro endereço e use **Usar novo endereço** em **Meus pedidos**. Só o pedido selecionado será redirecionado.
7. Os pedidos pertencem ao personagem. O histórico registra a entrega no chão, sem verificar a retirada. Se um produto não puder ser criado no vencimento, o pedido falha com devolução integral. A validação em servidor fica para #29.

## Knox Bank

O aplicativo do computador e o caixa eletrônico acessam a mesma conta por personagem. O saldo, a referência do cartão ativo e o extrato ficam no ModData do personagem. O cartão pessoal emitido pelo Knox Bank identifica a conta. Os cartões recuperados de zumbis têm saldo próprio. O Knox Bank opera em solo. Em rede, a loja cobra o crédito do FleaNet.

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

## FleaNet — mercado de segunda mão

Abra **FleaNet** na área de trabalho. Use **+** para selecionar uma linha e clique duas vezes no botão da operação para confirmar. Use **Atualizar** para consultar mudanças. O preço informado vale pelo lote inteiro. Cada lote admite até 100 unidades e 20 kg.

- **Vender** lista materiais e ferramentas simples na raiz do inventário. Exemplos para testar são pregos, corda e serra. Retire-os das bolsas e desequipe-os. Itens favoritos, personalizados ou com estado especial são filtrados. Os lotes guardam tipo, quantidade e condição. Não use itens únicos ou de mods com atributos extras nesta versão.
- **Meus anúncios** permite alterar o preço, aceitar proposta simulada e retirar um lote, inclusive após vencer. Os itens saem do inventário ao anunciar. A retirada e a compra entregam uma caixa diretamente no inventário, sem usar o endereço da loja.
- **Histórico** mostra até 60 compras, vendas líquidas e retiradas recentes. A comissão padrão é de 5%, arredondada para baixo em dólares inteiros. O Sandbox permite ajustar comissão, duração (7 dias), anúncios por vendedor (20), preço máximo ($100.000), simulação e venda imediata.

### Roteiro solo

1. Em um save de teste, separe alguns pregos e abra **Vender**. Venda duas unidades pela opção imediata e confira o crédito líquido no extrato Knox Bank.
2. Anuncie uma unidade por $500. Salve, recarregue e avance até 12 horas no jogo. Atualize **Meus anúncios**. Aceite a proposta ou altere o preço e aguarde mais 2 horas. Uma oferta simulada que cubra o preço conclui a venda automaticamente.
3. Anuncie outro lote e retire-o. Abra a caixa e confira quantidade e conservação. Repita após o vencimento. Confira se uma segunda retirada é impossível.
4. Com cartão e saldo, compre uma oferta simulada e confira o débito e a caixa. As ofertas são renovadas por dia de mundo. Desative os compradores simulados para testar o modo sem simulação.

### [MP] Roteiro para um servidor de teste

O mercado em rede é experimental. Os comandos foram simulados em Kahlua. Ainda falta verificar sincronização de inventário, permissões, salvamento em disco e concorrência em servidor real. Use um mundo de teste. O crédito do mercado é separado do banco solo e vinculado ao nome de usuário do servidor. A simulação por padrão fica desativada no MP.

1. Com o mesmo mod no servidor e nos clientes, um vendedor anuncia dois pregos por $80 e desconecta. Confira a remoção do lote.
2. O comprador coloca um maço de $100 no inventário principal, sem marcar como favorito. **Depositar** move o dinheiro elegível até $10.000 por ação. Compre o lote, abra a caixa e confira os dois pregos e $20 restantes.
3. Reconecte o vendedor. Com a comissão padrão, espere $76 em créditos. Saque e reconecte. Confira que o crédito não reaparece. Reinicie o servidor com outro anúncio ativo e verifique a persistência.
4. Com dois compradores, tente adquirir simultaneamente o mesmo anúncio. Somente um deve pagar e receber. Teste também retirar anúncio alheio, mudar o preço antes da confirmação, afastar-se do computador e cortar a energia.

## Muldraugh Motors — concessionária

### Segunda via de chave

A pé, aproxime-se do veículo, clique com o botão direito e escolha **Motors - Selecionar para segunda via**. No computador, abra a concessionária e escolha a forma de pagamento. Clique em **Segunda via de chave**, confira o modelo, local da seleção, valor e pagamento, e clique novamente para confirmar. A cópia vai para o inventário. O veículo deve permanecer carregado. Se a referência expirar, selecione-o novamente. O preço padrão de $50 pode ser alterado no Sandbox.

[MP] A emissão exige uma compra registrada pela concessionária nesta versão para o mesmo jogador. Compras antigas sem registro de chave não habilitam segunda via.

### Compra de veículos

O aplicativo lista modelos com motor, ao menos quatro rodas e um assento, incluindo veículos elegíveis de mods. Carcaças e reboques são filtrados. A prévia usa a cena 3D da B42. A capacidade nominal do porta-malas é uma referência para modelos conhecidos da B42.23. O símbolo `--` indica capacidade não mapeada. A capacidade efetiva varia com as peças e a condição.

| Categoria | Novo | Usado |
|---|---:|---:|
| Padrão | $2.500 | $1.500 |
| Pesado | $4.000 | $2.400 |
| Esportivo | $5.500 | $3.300 |

Os três preços-base e a porcentagem do preço de usado (60%) são configuráveis no Sandbox. Os usados recebem condição de 70 nas peças com condição positiva. A entrega é imediata, com 25% no tanque quando o veículo possui tanque padrão.

### Teste em partida solo

1. Em um save de teste, escolha uma área externa plana e livre no térreo, perto do computador. Fique no centro e clique com o botão direito em **Muldraugh Motors - Marcar vaga onde estou**. A vaga é independente do endereço de encomendas.
2. Abra o computador e entre em **Muldraugh Motors**. Alterne os modelos com as setas, confira a prévia, o tamanho da vaga e os valores de novo e usado. A vaga deve estar carregada e livre de obstáculos, personagens e outros veículos. O carro é criado voltado para leste.
3. Escolha dinheiro ou cartão. Confira o total e as coordenadas. Clique em **Comprar** e depois novamente para confirmar. A entrega consome a marcação. Verifique a chave no inventário, teste portas e ignição, inspecione peças e combustível e confira o débito. Reabra o save e confira o carro e a chave.
4. Repita com saldo insuficiente, sem cartão e com uma vaga obstruída depois da marcação. Confira que nenhum veículo ou débito foi criado. Teste um modelo de outro mod separadamente.

### [MP] Teste posterior

Use um servidor de teste com dois jogadores. O pagamento usa o crédito do mercado, que pode ser abastecido na aba FleaNet. Marque a mesma vaga com ambos, saia da área e tente comprar ao mesmo tempo. Confira apenas uma cobrança, um veículo visível para ambos e uma chave no inventário do comprador. Reinicie o servidor e valide novamente. A replicação de veículos e chaves ainda exige este teste real.

## Spiffo's Jackpot

Aplicativo da área de trabalho para partidas com dinheiro fictício do jogo. No solo, leve o cartão ativo e mantenha saldo na conta Knox Bank. Em rede, o servidor usa o crédito do FleaNet. Os valores da aposta e dos prêmios aparecem no extrato solo. A aba Histórico mostra o resultado líquido das últimas 30 rodadas.

| Jogo | Regras e retorno bruto |
|---|---|
| Duelo | Dois números de 1 a 100. O maior vence e recebe 2x. Empate devolve a aposta. A probabilidade configurada determina o resultado antes do sorteio dos números exibidos. |
| Caça-níqueis | Três rolos com cinco símbolos. Três iguais pagam 10x, um par devolve a aposta e três diferentes perdem. |
| Roleta | Uma casa de zero e números de 1 a 36. Escolha vermelho, preto, par ou ímpar. Acerto paga 2x. Zero perde em todas as opções. |
| Blackjack | Baralho de 52 cartas sem reposição por mão. Ás vale 1 ou 11. Mesa para em 17. Vitória normal paga 2x, empate devolve a aposta e blackjack natural paga 2,5x arredondado para baixo, salvo empate. |

### Sandbox

- O aplicativo e os quatro jogos começam ativados. Cada jogo pode ser desligado separadamente.
- Aposta mínima de $1 e máxima de $500. Use valores inteiros e mantenha o mínimo menor ou igual ao máximo.
- Duelo começa com 50% de chance de vitória. Entre 1% e 99%, há 1% de empate e o restante é derrota. Em 0% todas as rodadas perdem. Em 100% todas vencem. Essa opção só afeta o Duelo.
- Volume dos efeitos do aplicativo em 30% por padrão. Use 0 para silenciar os efeitos próprios. A configuração de volume geral do jogo permanece intacta.

### Verificação em partida

1. Abra o aplicativo sem o cartão, com saldo insuficiente e com valor inválido. Confira se o saldo não muda. Repita com cartão e saldo. Compare o extrato e o histórico após cada rodada.
2. Confira as animações dos três rolos, a seleção da roleta e o som local. Teste o Duelo com chance de 0% e 100% em mundos de teste.
3. Inicie uma mão de blackjack que peça uma decisão. Feche o aplicativo, desligue o computador e recarregue a partida. A mesma mão deve voltar sem novo débito. Peça carta ou pare. Confira o resultado uma única vez.
4. Se o blackjack ou o aplicativo for desativado com uma mão aberta, o próximo acesso à conta ou ao crédito deve devolver a aposta uma única vez.
5. [MP] Em servidor de teste, deposite pelo FleaNet. Confira se a configuração do servidor prevalece, se a carta oculta permanece escondida e se a mão continua após reconectar. Verifique saldo e histórico em duas contas diferentes.

## Diagnóstico e recuperação

Abra **Configurações** na área de trabalho. Arraste a barra superior para mover a janela. O mesmo vale para **Endereços** e **Rastreamento**. O relatório verifica pedidos, endereços, extrato pessoal e registros de estoque sem escrever no save. Use as setas para selecionar uma ocorrência, **Revisar correção** para conferir a ação e **Confirmar correção** para aplicá-la. Voltar ou verificar novamente cancela a confirmação.

- Um endereço inválido pode ser arquivado em `ZBayOrders.invalidAddresses`. Marque um novo destino antes da compra. Agências conhecidas podem recuperar as coordenadas cadastradas.
- Pedidos bloqueados ou em espera podem ser entregues quando o destino estiver livre e carregado. Os demais pedidos pendentes são sinalizados após uma hora de atraso no jogo. Pedidos encerrados nunca são reenviados pelo painel.
- Contadores negativos de estoque e vendas podem ser zerados. O estoque acima da capacidade explícita pode ser reduzido ao limite.
- Diferenças no extrato, itens de mods ausentes e registros incompletos exigem revisão manual. A ferramenta não recalcula saldos nem apaga históricos.
- [MP] A consulta é restrita aos pedidos e endereços locais. Nenhuma correção é enviada ao servidor.

Para testar em jogo, use uma cópia do mundo. Abra o painel, volte à área de trabalho e simule uma queda de energia com o painel aberto. Bloqueie um ponto de entrega, aguarde o prazo e libere o local. Antes do próximo ciclo, verifique novamente e confirme a nova tentativa. Confira uma única caixa, sem nova cobrança, inclusive após recarregar o mundo.

## Testes da lógica

Com JDK 21 no PATH e Project Zomboid 42.23 instalado, execute `./tests/run.ps1` no PowerShell. Para outra pasta de instalação, passe o parâmetro `-Game`. O teste usa Kahlua, ISBaseObject e ISBaseTimedAction do jogo. Objetos, energia, fila, sons, telas, eventos, dinheiro e colocação de caixas são simulados. O teste copia os dados do personagem para verificar a estrutura do pedido, sem abrir um save real. O teste inclui cenários de compra, estoque e entrega. A criação e a física dos veículos, as chaves e a rede são simuladas.

## Economia e Sandbox

Na página **ZBAY - Economia** do Sandbox, os valores iniciais para itens vão de $1 a $100. Se o mínimo exceder o máximo, vale o mínimo. A loja usa preços por categoria interna, com alguns valores individuais, como $3 para abacate e $18 para martelo. Categorias desconhecidas partem de $12. Esses valores iniciais ainda precisam de balanceamento em jogo.

- **Variação diária** aceita de 0 a 90%. Começa desativada. Com 20%, cada preço automático varia até 20% para cima ou para baixo a partir do valor base, com arredondamento para dólares inteiros. A data e o identificador determinam o resultado. Reabrir o jogo no mesmo dia preserva a cotação. O preço pode se repetir após a meia-noite.
- **Venda imediata** paga 40% por padrão, considerando condição e quantidade antes da comissão. O valor bruto mínimo é $1 por lote. Os anúncios dos jogadores mantêm preços próprios.
- **Editor de economia** começa desligado. Ative para exibir **Economia** na área de trabalho. Busque pelo identificador ou nome, alterne itens e veículos e salve. O preço 0 volta ao cálculo automático e mantém os bloqueios escolhidos. **Restaurar padrão** remove a regra inteira. Preços manuais de itens respeitam os limites e ficam fora da oscilação. O desconto dos usados incide sobre o preço do veículo novo.
- O bloqueio da loja é independente do FleaNet. Liberar um item no FleaNet preserva os requisitos de segurança do inventário. Bloquear encerra anúncios ativos na próxima atualização do mercado. Retire o lote em **Meus anúncios**. Pedidos pagos continuam com o total registrado.
- As regras ficam no ModData global do mundo em `ZBayEconomy42`, versão 1. Desabilitar o editor mantém os ajustes salvos. O mod não importa arquivos Lua do ZBAY antigo.
- [MP] Só administradores com o editor habilitado podem salvar. O servidor valida o computador, o identificador e a revisão, envia a lista ao abrir o computador e distribui as alterações. O Knox Bank continua em modo solo. Em rede, a compra usa o crédito do FleaNet.

### Teste manual de economia

1. Crie um mundo de teste com editor ligado, variação de 20%, mínimo $2 e máximo $100. Busque Base.Avocado, salve $17 e confira na loja. Teste também um valor acima de $100.
2. Deixe uma compra em confirmação até passar da meia-noite. Ao pagar, confira o retorno ao carrinho sem débito. Revise um item automático e o preço manual.
3. Bloqueie um item na loja e outro no FleaNet. Teste a retirada de um lote anterior. Em Muldraugh Motors, ajuste um carro para $3000 e confira $1800 usado com o percentual padrão. Bloqueie o modelo e teste as setas.
4. Salve, saia e recarregue. Confira após atualizar o mod e em um segundo mundo sem regras. Volte ao primeiro mundo e restaure os padrões.
5. [MP] Em servidor de teste, use um administrador e um jogador comum. Confira a visibilidade do editor, alteração com ambos conectados, reconexão e reinício. Com dois administradores, salve revisões conflitantes e confira se a segunda é recusada.

### Correspondência das 23 opções originais

| Opções antigas | Adaptação na B42 |
| --- | --- |
| minZbayItemMoney, maxZbayItemMoney | ItemMin e ItemMax |
| changeSell, SellItem | Variation e Resale, com padrão de revenda da versão B42 |
| editSell, customItems, EditItemTool | Economia, regras por item e bloqueios separados |
| customCars, EditCarTool | Mesmo editor, seção de veículos |
| DeliveryDay, DeliveryHour | NormalHours e ExpressHours medem tempo desde a compra |
| quickDelivery, Refund | ExpressFee e Refund |
| ShowGamble, GambleSetVolume | JackpotEnabled e JackpotVolume |
| customRandSellItems | Bots e MPBots para o FleaNet. LimitedStock controla o catálogo da loja |
| zombieDropMoney, minZombieMoney, maxZombieMoney | ZombieCash, ZombieCashMin, ZombieCashMax e chances de dinheiro e maços |
| ChangeStone, setVolume | DeliveryStoneChance e DeliveryVolume |
| ShowBenz, FixTool | Sem equivalente direto nesta etapa |

## Cartões encontrados em zumbis

No modo solo, quando um zumbi morre, o ZBAY identifica os cartões de crédito que já estavam no inventário dele, inclusive dentro de carteiras. Os tipos aceitos são `Base.CreditCard` e `Base.CreditCard_Stolen`. A quantidade de cartões que aparece no mundo continua a cargo do jogo. Se faltar a marca da morte, o ATM inicializa o saldo uma única vez. Isso também permite usar cartões antigos cuja origem já não pode ser determinada. Cartões emitidos ou revogados pelo Knox Bank e cartões entregues pela loja a partir desta versão ficam excluídos.

Se houver apenas um cartão encontrado e nenhum cartão pessoal ativo no inventário, o ATM abre direto no cartão encontrado. Use o seletor no topo para voltar a **Minha conta** ou escolher outro cartão pelo número. O saldo e o extrato acompanham o item. Depósitos consomem dinheiro físico e saques devolvem notas e maços. O limite bancário por operação continua valendo. Para trocar de cartão após mover itens, use **Atualizar**. Se o cartão sair do inventário antes da operação, a tentativa é cancelada.

O computador só acessa a conta pessoal. Compras, apostas e emissão de segunda via continuam vinculadas ao Knox Bank. Perder o cartão encontrado significa perder acesso ao saldo até recuperar o item.

### Sandbox

| Opção | Padrão | Efeito |
| --- | --- | --- |
| LootCards | Ligado | Habilita a identificação na morte e a leitura no ATM |
| LootCardFunded | 20% | Chance de o cartão começar com dinheiro |
| LootCardRare | 5% | Chance de saldo alto entre os cartões com dinheiro |
| LootCardCommon | $150 | Teto da faixa comum |
| LootCardMax | $500 | Teto absoluto do sorteio inicial |

Com os padrões, 80% começam vazios, 19% entre $1 e $150 e 1% entre $151 e $500. Se o teto absoluto for menor ou igual ao comum, todos os cartões com dinheiro usam a faixa de $1 até o teto absoluto. Os limites do sorteio não restringem depósitos. Mudar os parâmetros não sorteia novamente o saldo de um cartão existente.

### Teste manual em um mundo solo

1. Para forçar cartões vazios, configure a chance de saldo em 0%. Para garantir saldo comum, use 100% com saldo e 0% de saldo alto. Para garantir saldo alto, use 100% em ambas. Mantenha os tetos padrão. Em cada cenário, procure cartões em zumbis mortos após a configuração.
2. Leve dois cartões ao ATM, um dentro de uma bolsa. Selecione um deles e deposite $100. Saque $35 e confira o acréscimo líquido de $65 apenas no cartão selecionado. Guarde-o e recolha-o. Salve, recarregue o mundo e confira o mesmo saldo e extrato.
3. Retire o cartão do inventário com o ATM aberto e tente sacar. A operação deve falhar sem afetar a conta pessoal. Guarde o cartão pessoal e tente pagar uma compra com os encontrados. O pagamento por cartão deve ser recusado.

## Dinheiro em zumbis e eventos de entrega

Os sorteios de dinheiro e de cartões são independentes. O dinheiro é gerado na morte, em solo ou no servidor. Não há varredura de cadáveres antigos. Se o inventário já tiver notas ou maços, inclusive dentro de bolsas, o ZBAY preserva o dinheiro existente e não acrescenta outro valor. Os limites se aplicam apenas ao dinheiro gerado pelo ZBAY.

| Opção Sandbox | Padrão | Comportamento |
| --- | --- | --- |
| ZombieCash | Ligado | Habilita dinheiro nos zumbis |
| ZombieCashChance | 20% | Chance por zumbi sem dinheiro |
| ZombieCashMin | $1 | Menor valor sorteado |
| ZombieCashMax | $150 | Maior valor sorteado |
| ZombieBundles | Ligado | Permite agrupar notas de $1 em maços de $100 |
| ZombieBundleChance | 100% | Chance de agrupar quando o valor sorteado atinge $100 |
| DeliveryNotice | Ligado | Aviso visual com o número do pedido ao aguardar a área, bloquear, falhar ou entregar |
| DeliverySound | Ligado | Alerta de interface local quando a caixa aparece no chão. O volume geral do jogo também se aplica |
| DeliveryVolume | 50% | Volume do efeito de entrega. Zero silencia |
| DeliveryStoneChance | 0% | Risco por pedido de receber uma única pedra no lugar da compra, sem reembolso |

Os limites de dinheiro vão de $1 a $500 e incluem os extremos. Se o mínimo exceder o máximo, vale o mínimo. A conversão em maços preserva o valor sorteado. Ativar muitos drops com notas avulsas pode aumentar bastante a quantidade de objetos em hordas.

Os eventos de entrega valem para os pedidos da loja em modo solo. Se houver risco de pedra, a revisão mostra a chance antes do pagamento. O resultado fica salvo no pedido após o pagamento. Alterações posteriores, bloqueios, redirecionamentos e recargas não refazem o sorteio. Pedidos anteriores à atualização seguem com o conteúdo original. Falhas técnicas continuam com devolução integral.

### Teste em jogo

1. Em um mundo de teste, configure chance de dinheiro em 100%, mínimo e máximo em $125 e maços em 100%. Mate novos zumbis. Nos corpos sem dinheiro prévio, confira um maço e 25 notas. Deposite o total no Knox Bank.
2. Desative os maços e confira 125 notas. Com chance de dinheiro em 0%, o loot nativo ainda pode aparecer. Verifique que os cartões continuam independentes.
3. Faça uma entrega expressa. Bloqueie o endereço no vencimento, espere mais um ciclo de 10 minutos e libere o local. Confira um aviso por mudança de estado e um único efeito ao receber a caixa. Repita com som desligado e depois com avisos desligados.
4. Em um save de teste, configure o risco em 100%, confira o alerta antes de pagar e peça um produto barato. Recarregue durante o transporte. Confira a pedra, o histórico e a ausência de estorno. Volte o risco a 0% para entregas normais.
5. Confira no console se as opções do Sandbox aparecem sem erros de formatação em português e inglês.
6. [MP] Em servidor de teste, dois clientes devem ver o mesmo dinheiro em cada cadáver e conseguir recolhê-lo uma única vez.

## Estoque e ofertas da loja ZBAY

A loja informa o estoque disponível, marca raros e esgotados e limita a quantidade no carrinho. **Ofertas** filtra a busca e a categoria atuais. Para ver todas as promoções, limpe a busca e escolha todas as categorias. A lista muda à meia-noite do jogo. Uma oferta esgotada permanece até o dia seguinte. Preços fixados pelo editor não recebem descontos nem acréscimos de demanda.

| Sandbox | Padrão | Efeito |
| --- | --- | --- |
| LimitedStock | Ligado | Limita quantidades. Desligado, suspende escassez e demanda. Ofertas têm ajuste próprio. |
| StockMin / StockMax | 1 / 30 | Limites iniciais para produtos que começam disponíveis. O mínimo prevalece em caso de conflito. |
| StockEmpty | 15% | Probabilidade de um produto começar esgotado |
| RestockHours | 72 h | Intervalo de tempo no mundo a partir da inicialização do estoque |
| RestockPercent | 50% | Fração da capacidade reposta por ciclo, arredondada para cima. 100% enche e 0% pausa. |
| DailyOffers | 10 | Máximo de ofertas por dia entre os produtos elegíveis. Zero desativa. |
| DiscountMax | 35% | Teto do desconto. O preço final é arredondado para cima em dólares inteiros. |
| DemandMax | 50% | Acréscimo proporcional às unidades vendidas em relação à capacidade. Cada reposição reduz a demanda. |

A capacidade usa a categoria interna do jogo. Com os padrões, comida, água, materiais e munição têm limites de 30, 30, 30 e 24 unidades, respectivamente. Ferramentas chegam a 12, eletrônicos a 7, armas a 6, livros de habilidade a 4 e geradores a 1. A loja usa 18 como limite para categorias desconhecidas. A indicação de raridade identifica as categorias com até 20% da capacidade geral. O sorteio inicial usa uma semente persistente por mundo. Só os produtos alterados precisam de registros individuais.

Em **Economia**, escolha um produto, informe o novo estoque e salve. Zero esgota o item, o campo vazio preserva a quantidade e um valor maior que a capacidade normal amplia o limite daquele produto. **Restaurar padrão** remove os ajustes de preço, bloqueios e estoque desse produto, retomando o cálculo do mundo. A edição manual de quantidade zera a demanda acumulada.

O carrinho não reserva produtos. O pagamento confirma a baixa. Cancelar antes do envio ou falhar na criação da caixa devolve as unidades uma única vez, até a capacidade. Pedidos pagos antes da atualização não geram estoque ao serem cancelados. Uma entrega com pedra conta como concluída. O histórico de pedidos mantém os preços pagos.

### Validação no jogo

1. Em um mundo solo de teste, ligue o editor, use reposição de 50% a cada hora e deixe os preços automáticos. Compare Food, ToolWeapon e Base.Generator. Ajuste um alimento para duas unidades, compre ambas e confira o aviso de esgotado. Cancele antes do envio e confira a devolução.
2. Esgote o alimento novamente. Salve, recarregue antes da reposição e verifique a quantidade. Com a capacidade padrão de 30, aguarde uma hora para repor 15 e outra para completar 30.
3. Em **Ofertas**, compare os produtos antes e depois da meia-noite. Confira o preço de um item sem oferta após várias vendas e depois de uma reposição. Fixe um preço no editor e confira que ele permanece estável.
4. [MP] Em servidor de teste, abasteça o crédito pelo FleaNet. Para testar a entrega imediata, desative **[MP] Entregas agendadas**. Limites por compra de 40 produtos distintos, 999 unidades no total e 20 kg. Confira o valor no carrinho e clique duas vezes em **[MP] Comprar**.
5. [MP] Ajuste o estoque para uma unidade. Faça dois jogadores confirmarem simultaneamente. Confira apenas uma cobrança, uma caixa e o estoque zerado para ambos. Reinicie o servidor e valide persistência, conteúdo da caixa e permissões. O teste automatizado simula mensagens em Kahlua. A replicação real ainda exige validação.

## Endereços e modalidades

O Sandbox tem 10 páginas ZBAY. Geral reúne os controles de ativação. Economia, Estoque, Entregas, Knox Bank, FleaNet, Muldraugh Motors, Spiffo's Jackpot, Loot e Multiplayer agrupam as opções específicas. As 58 opções anteriores mantêm os mesmos nomes internos e padrões. Há 14 opções novas. Passe o mouse sobre uma delas para consultar a finalidade e o padrão.

Em **Carrinho → Revisar pedido → Endereços**, selecione um endereço salvo ou clique no mapa. Arraste para mover, use a roda para ampliar e salve com um nome opcional. Os marcadores são circulares. Verde indica o personagem, azul os endereços, vermelho o destino e amarelo as agências. Ao salvar o mesmo ponto com outro nome, o registro é atualizado. O limite inicial é de dez endereços. Também é possível marcar pelo botão direito em um local externo livre no térreo. O endereço antigo é incorporado à lista na primeira abertura.

A loja verifica se o destino está livre ao marcar e ao entregar quando a área está carregada. Um bloqueio permite redirecionar para outro endereço residencial pelo histórico. Trocar o destino padrão não altera compras pagas. Use **Meus pedidos → Rastrear** para consultar o ponto da compra, o código, a previsão, o estado e o horário de chegada.

| Modalidade | Prazo padrão | Frete |
| --- | --- | --- |
| Econômica | 48 horas | Metade do valor normal |
| Normal | 24 horas | Tarifa base de $0 mais distância e peso |
| Expressa | 1 hora | Tarifa base de $50 mais distância e peso |
| Retirada nos correios | 24 horas | Sempre $0 |

O cálculo usa a distância em linha reta da posição do comprador ao destino na confirmação, com 1.000 quadrados por km. O padrão é $2 por km e $1 por kg de peso nominal dos produtos. O total é arredondado ao dólar mais próximo. Para restaurar as tarifas antigas, zere os dois adicionais. Os pedidos já pagos mantêm valores e prazos.

As agências são ordenadas por distância e usam as portas cadastradas em `ZBAY_B42/42/media/lua/shared/ZBayPostOffices.lua`. Ao abrir o painel, a lista vai da agência mais próxima do personagem à mais distante em linha reta. Há nove opções disponíveis em Rosewood, March Ridge, West Point, Brandenburg, Ekron, Irvington, Riverside, Fallas Lake e Louisville. Quando o pedido está pronto e a área está carregada, um círculo verde no chão indica a porta correta. Ele desaparece após a última retirada nessa agência. A retirada acontece automaticamente no próximo ciclo de dez minutos do jogo quando o comprador estiver no mesmo andar, a até quatro quadrados da porta, fora de veículo. A caixa vai para o inventário. Pedidos prontos não expiram. Não há tarifa por peso ou distância na retirada.

Atraso e extravio começam em zero. O atraso acrescenta de uma até 12 horas por padrão. O extravio devolve o total com frete por padrão. Os resultados são sorteados uma vez após o pagamento. O extravio tem prioridade sobre o risco de pedra. Atraso não amplia o prazo de cancelamento. Falha técnica ao criar o pacote continua devolvendo o pagamento e o estoque.

### Validação das entregas

1. Em um save antigo, abra o endereço anterior. Salve dois locais, renomeie um, exclua o outro e recarregue. Confira a marcação por clique, zoom e arraste no mapa.
2. Compare os três fretes para o mesmo destino e peso. Faça um pedido, altere o endereço padrão e confira o destino original em **Rastrear**. Repita com o mapa desligado.
3. Teste atraso de 100 com limite de uma hora. Teste extravio de 100 com reembolso ativado e depois desativado. Confira o saldo após recarregar e restaure os padrões.
4. Confira a lista por distância, o marcador e o total sem frete. Faça duas compras para uma agência e aguarde o prazo longe dela. Aproxime-se, aguarde o ciclo de entrega e confira as duas caixas uma única vez.
5. [MP] O servidor valida preço, frete, crédito do FleaNet, estoque, destino e identidade. Por padrão, também na entrega residencial o comprador precisa se aproximar para receber a caixa no inventário. Há até 15 registros por conta, preservando os pedidos pendentes. Teste outra conta na porta, reconexão, reinício e cobrança única. Desative o agendamento para conservar a compra imediata anterior. As operações em rede ainda precisam de validação em servidor real.
