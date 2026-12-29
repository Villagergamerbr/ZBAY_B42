# ZBAY B42

Achou um cartão na carteira de um zumbi? Passe no caixa eletrônico antes de jogar fora. Se tiver sorte, o antigo dono pode acabar financiando o gerador da sua base.

O **ZBAY B42** é uma releitura do mod ZBAY para a Build 42 de *Project Zomboid*. Nosso objetivo é incorporar as sugestões da comunidade nas discussões do Workshop original, melhorar o desempenho e criar novas maneiras de comprar, vender e sobreviver em Knox County.

Nesta versão, você pode montar uma lista de favoritos, vender ferramentas usadas, encomendar um carro e acompanhar uma entrega pelo mapa. Tudo pelo **KnoxOS 93**, o sistema dos computadores do jogo.

![Prévia simulada do KnoxOS 93 com os aplicativos do ZBAY](docs/knox-desktop.png)

> **Em desenvolvimento · Build 42.23**
>
> Esta branch contém a reformulação da interface. Recomendamos usar uma cópia do seu mundo. Os recursos marcados com **[MP]** são experimentais e ainda precisam de validação em servidor real.

[Primeiros passos](#primeiros-passos) · [Loja](#loja-zbay) · [Entregas](#entregas-e-retiradas) · [Banco](#knox-bank) · [Loot](#dinheiro-e-cartões-em-zumbis) · [FleaNet](#fleanet) · [Veículos](#muldraugh-motors) · [Minijogos](#spiffos-jackpot) · [Economia](#economia-e-estoque) · [Sandbox](#sandbox)

## Primeiros passos

1. Copie a pasta interna `ZBAY_B42` para `%UserProfile%\Zomboid\mods`. Preserve a pasta `common` e confira se existe `Zomboid\mods\ZBAY_B42\42\mod.info`.
2. Ative **ZBAY B42** sem o mod original. A interface está disponível em português brasileiro e inglês.
3. Aproxime-se de um computador de mesa com energia e clique nele com o botão direito. Ligue o computador e escolha a opção de usá-lo. Um gerador que abasteça o local também funciona.
4. Abra o **ZBAY** para fazer sua primeira compra. Se preferir pagar com cartão, visite antes o [Knox Bank](#knox-bank).

### KnoxOS 93

Clique na tela para pular a inicialização. Abra os aplicativos pelos ícones ou pelo menu **Iniciar**. Você pode arrastar a moldura do monitor, rearranjar os atalhos e alternar entre janelas pela barra de tarefas. **Fechar** mantém o computador ligado. **Desligar computador** encerra a sessão.

Em **Configurações**, personalize o papel de parede, a cor das janelas, o tamanho dos ícones e do monitor, a abertura com um ou dois cliques, os sons e a posição das janelas. Reabra o computador para aplicar o tamanho do monitor.

Na aba **Loja e entregas**, escolha os filtros iniciais, a ordenação, o pagamento e o frete preferidos. Você também pode ajustar as notificações e o volume das entregas dentro dos limites do mundo. As preferências ficam salvas por personagem.

## Loja ZBAY

A loja mostra o dinheiro que você carrega e o saldo do Knox Bank enquanto você navega. O catálogo inclui produtos compatíveis de outros mods instalados.

- **Encontrar um produto** — Pesquise pelo nome ou identificador, como `Base.Avocado`. Clique em **Buscar** para abrir ou recolher os filtros laterais. Combine categoria, tipo, faixa de preço, raridade, disponibilidade e origem do item.
- **Comparar produtos** — Alterne entre lista e grade, consulte destaques e recentes ou marque seus favoritos com a estrela. Em **Ofertas**, os filtros atuais continuam valendo.
- **Montar o carrinho** — Use os botões de quantidade ou abra os detalhes do produto para digitar o valor. O carrinho acompanha seu personagem mesmo se você sair de perto, desligar o computador ou recarregar o mundo.
- **Finalizar** — Abra **Carrinho → Revisar pedido**. Confira os produtos, escolha a entrega e selecione dinheiro ou cartão. A tela mostra o frete, o total e quanto vai sobrar ou faltar. A cobrança acontece em **Confirmar e pagar**.

**O carrinho não reserva estoque.** Ao voltar à loja, os preços e quantidades podem mudar. Se a última unidade tiver sido vendida, você precisará rever o pedido.

| Encomenda | Capacidade | Como comprar |
|---|---:|---|
| Caixa comum | 20 kg | Combine produtos até atingir o limite. |
| Caixa de gerador | 40 kg | Compre um único gerador, sem outros itens no pedido. |

## Entregas e retiradas

Construiu sua base no meio do mato? Você pode receber encomendas **sem caixa de correio**.

- **Onde você está** — A pé, em um ponto livre ao ar livre no térreo, clique com o botão direito e escolha **ZBAY - Entregar onde estou**. Confira o marcador e confirme o destino com outro clique direito.
- **Em outro endereço** — Abra **Carrinho → Revisar pedido → Endereços**. Arraste o mapa, use a roda do mouse para ampliar e clique no destino. Você pode dar um nome ao local e salvar até dez endereços por padrão.
- **Nos correios** — Escolha a retirada gratuita e selecione uma agência. A mais próxima aparece primeiro. No mapa, os círculos amarelos indicam as agências, o verde representa seu personagem, os azuis mostram endereços salvos e o vermelho indica o destino.

| Modalidade | Prazo no jogo | Frete padrão |
|---|---:|---|
| Econômico | 48 h | Metade do frete normal |
| Normal | 24 h | $2 por km + $1 por kg |
| Expresso | 1 h | $50 + $2 por km + $1 por kg |
| Retirada nos correios | 24 h | **Grátis**, independentemente do peso e da distância |

A distância é medida em linha reta a partir da posição do comprador na confirmação. Cada 1.000 quadrados equivalem a 1 km. Por exemplo, uma caixa de 8 kg enviada a 3 km custa **$7 no econômico, $14 no normal ou $64 no expresso**.

### Onde retirar

Há nove agências cadastradas em **Brandenburg, Ekron, Fallas Lake, Irvington, Louisville, March Ridge, Riverside, Rosewood e West Point**.

Quando o pedido ficar pronto, procure o **círculo verde no chão** na entrada correta. Saia do veículo e fique no mesmo andar, a até quatro quadrados do marcador. A caixa entra automaticamente no inventário no próximo ciclo de entrega, em até dez minutos do jogo. Pedidos prontos para retirada não expiram.

### Meus pedidos

Abra **Meus pedidos** pela área de trabalho ou pela loja. Selecione a compra e clique em **Rastrear** para consultar o código, o destino, a previsão e o andamento. Os pedidos continuam sendo processados com o computador desligado e depois de recarregar o mundo.

- **Entrega em casa** — No modo solo, procure a caixa com o número do pedido no chão, no local marcado. Você pode receber um aviso e um som de chegada.
- **Mudança de endereço** — Se o local estiver obstruído, redirecione o pedido elegível pelo histórico. Alterar o endereço padrão não muda compras já pagas.
- **Cancelamento** — Você pode cancelar durante a primeira metade do prazo original. Por padrão, o valor integral, incluindo o frete, volta pelo mesmo meio de pagamento. Confira a regra do mundo antes de confirmar.
- **Imprevistos** — Atraso, extravio e risco de receber uma pedra começam em **0%**. Se ativados, o extravio dá reembolso por padrão. Já a pedra substitui a compra inteira sem reembolso. Recarregar o mundo não muda o sorteio.

## Knox Bank

No modo solo, cada personagem tem uma conta própria. O computador e os caixas eletrônicos com energia acessam o mesmo saldo e extrato.

1. Abra o **Knox Bank** e escolha **Emitir cartão**.
2. Para depositar, digite o valor e clique em **Depositar**. A conta pessoal aceita depósitos mesmo sem o cartão. Por padrão, você pode fazer isso no computador ou no caixa eletrônico.
3. Para sacar ou pagar com a conta, leve o **cartão ativo** com você. Ele pode ficar em uma bolsa que você esteja carregando. Um cartão guardado na gaveta da base não serve.
4. Perdeu o cartão? Solicite e confirme a **segunda via**. O cartão anterior perde a validade, e o saldo permanece na conta.

O banco reconhece notas de **$1** e maços de **$100**. Se você depositar $135 carregando dois maços, sobram $65 em dinheiro. O sistema agrupa operações com dinheiro para reduzir o trabalho ao movimentar grandes quantias.

| Opção do Sandbox | Padrão | Efeito |
|---|---:|---|
| Saldo inicial | $0 | Aplicado uma vez na criação da conta |
| Limite por operação | $10.000 | Valor máximo de cada depósito ou saque |
| Somente caixa eletrônico | Desativado | Restringe depósitos e saques ao ATM quando ativado |
| Extrato | 100 | Número de lançamentos recentes mantidos |

## Dinheiro e cartões em zumbis

Por padrão, cada zumbi que morre tem **20% de chance** de receber de $1 a $150 em dinheiro. Valores a partir de $100 podem aparecer em maços. Se o corpo já tiver dinheiro, mesmo dentro de uma bolsa, o ZBAY preserva o valor existente sem acrescentar outro sorteio.

### Achou um cartão na carteira de um zumbi?

No modo solo, leve o cartão a um **ATM com energia**. Se você só tiver um cartão encontrado e estiver sem o seu cartão ativo, o caixa abre diretamente na conta encontrada. Use o seletor de titular para alternar entre os cartões e **Minha conta**. Se mudou algo no inventário, clique em **Atualizar**.

Cada cartão encontrado guarda o próprio saldo e extrato. Você pode sacar o dinheiro ou até fazer um depósito, se estiver se sentindo generoso. **O cartão encontrado só funciona no ATM.** Ele não paga compras nem apostas. Se perder o item, você perde o acesso àquela conta até recuperá-lo.

| Saldo inicial do cartão encontrado | Probabilidade padrão |
|---|---:|
| $0 | 80% |
| $1 a $150 | 19% |
| $151 a $500 | 1% |

O jogo determina quantos cartões aparecem. O Sandbox controla a chance de haver saldo, a chance de uma quantia rara entre os cartões com dinheiro e os limites das duas faixas. Alterar essas opções não sorteia novamente o saldo de cartões já inicializados.

## FleaNet

O **FleaNet** é o mercado de segunda mão do KnoxOS 93. No modo solo, compradores e vendedores simulados movimentam o mercado. As compras usam seu cartão ativo do Knox Bank e as vendas são creditadas na conta.

### Como comprar um lote

1. Abra **FleaNet → Ofertas**. Use as setas ou a roda do mouse para mudar de página.
2. Clique na linha do produto. O painel ao lado mostra quantidade, peso, condição, tempo restante e preço por unidade.
3. Confira o total. **Você compra o lote inteiro.** Se dez pregos custam $20 no anúncio, você paga $20 pelos dez.
4. Clique em **Comprar lote**, confira a confirmação e clique de novo. A caixa vai direto para o inventário, sem frete ou endereço de entrega.

### Como vender

1. Mova os itens para o inventário principal. Comece com materiais ou ferramentas simples, como pregos, cordas e serras. Tire o item dos favoritos e desequipe-o. Itens quebrados, personalizados ou com atributos especiais podem ficar de fora.
2. Abra **Vender**, selecione o produto e informe a quantidade. Cada lote aceita até **100 unidades e 20 kg**.
3. Escolha uma das duas modalidades abaixo. Confira quanto vai receber e clique novamente na ação para confirmar.

| Modalidade | Como funciona |
|---|---|
| **Anunciar** | Você define o preço do lote inteiro. Os itens saem do inventário e aguardam comprador. |
| **Venda imediata** | Você recebe na hora. A cotação padrão parte de 40% do valor de referência, considerando quantidade e condição antes da comissão. |

A comissão padrão é de **5%**, arredondada para baixo em dólares inteiros. Se você anunciar um lote por $80 e ele for vendido pelo preço pedido, o FleaNet fica com $4 e você recebe **$76**.

### Propostas, cancelamentos e histórico

- Em **Meus anúncios**, clique em **Atualizar** para consultar propostas. Você pode **Aceitar oferta**, **Alterar preço** ou **Retirar lote**. No solo, uma oferta simulada que cubra o preço pedido pode concluir a venda automaticamente.
- Ao retirar um lote, inclusive depois do vencimento, você recebe os itens de volta em uma caixa no inventário. A condição dos itens é preservada.
- O **Histórico** guarda até 60 registros recentes de compras, vendas líquidas e retiradas.
- Por padrão, cada vendedor pode manter até 20 anúncios. Cada anúncio dura sete dias do jogo e pode custar até $100.000.

## Muldraugh Motors

Procure um veículo pelo nome ou identificador, filtre por classe e ordene por nome ou preço. O catálogo também aceita veículos compatíveis de outros mods.

**Para examinar o veículo**, segure o botão esquerdo sobre a prévia 3D e arraste para os lados, para cima ou para baixo. Use a roda para ajustar o zoom e **Redefinir vista** para voltar à posição inicial.

| Classe | Novo | Usado |
|---|---:|---:|
| Padrão | $2.500 | $1.500 |
| Pesado | $4.000 | $2.400 |
| Esportivo | $5.500 | $3.300 |

O usado custa **60% do preço do novo** por padrão e recebe 70% de condição nas peças funcionais. Os preços seguem a classe ou o valor definido para o modelo no editor. A demanda da loja ZBAY não altera o preço dos veículos.

### Como receber o veículo e a chave

1. Escolha um espaço livre ao ar livre. Clique com o botão direito e selecione **Muldraugh Motors - Marcar vaga onde estou**. Saia da vaga.
2. No computador, escolha o modelo e confira a área livre necessária. Compare o preço do novo e do usado, o saldo disponível e a forma de pagamento.
3. Confirme a compra. A entrega na vaga é imediata e a chave correspondente vai para o inventário. Veículos com tanque padrão chegam com 25% de combustível.

**Perdeu a chave?** A pé, aproxime-se do veículo e escolha **Motors - Selecionar para segunda via** no menu de contexto. Volte à concessionária, escolha o pagamento e clique em **Segunda via de chave**. Confira o modelo e a localização antes de confirmar. A cópia custa $50 por padrão. Se o veículo sair da área carregada, aproxime-se e selecione-o de novo.

## Spiffo's Jackpot

As partidas usam dinheiro fictício do jogo. No solo, leve o cartão ativo do Knox Bank. As apostas vão de $1 a $500 por padrão. O histórico mostra o resultado líquido das últimas 30 rodadas.

| Jogo | Regras e retorno bruto |
|---|---|
| Duelo | O maior número vence e paga 2× a aposta. Empate devolve o valor. |
| Caça-níqueis | Três símbolos iguais pagam 10×. Um par devolve a aposta. |
| Roleta | Escolha vermelho, preto, par ou ímpar. Acerto paga 2×. Zero perde em todas as opções. |
| Blackjack | Chegue o mais perto possível de 21 sem estourar. Vitória paga 2×, blackjack natural paga 2,5× arredondado para baixo e empate devolve a aposta. |

Se você fechar o aplicativo durante uma mão de blackjack, pode retomar a partida sem pagar a aposta novamente.

O Sandbox permite ativar cada jogo separadamente, definir os limites de aposta e ajustar o volume. **A chance de vitória configurável vale apenas para o Duelo** e começa em 50%.

## Economia e estoque

A loja diferencia um enlatado de um gerador. Por padrão, alimentos podem ter até 30 unidades em estoque, ferramentas até 12, livros de habilidade até quatro e geradores apenas uma. Produtos com baixa capacidade aparecem como **Raro**.

| Regra | Padrão |
|---|---|
| Faixa de preço dos itens | $1 a $100 |
| Chance de começar esgotado | 15% |
| Reposição | 50% da capacidade a cada 72 horas do jogo |
| Ofertas diárias | Até 10 produtos, com até 35% de desconto |
| Demanda | Até 50% de acréscimo conforme as vendas. A reposição reduz a pressão sobre o preço. |
| Variação diária | Desativada. Pode ser configurada de 0% a 90%. |

**Por que o preço não mudou à meia-noite?** A lista de ofertas é renovada diariamente, mas a oscilação dos preços automáticos precisa ser ativada no Sandbox. Mesmo ligada, um preço pode se repetir por arredondamento. No FleaNet, a venda imediata usa o preço de referência e os anúncios mantêm o preço definido pelo vendedor.

### Editor de economia

Ative **Editor de economia** no Sandbox para exibir o aplicativo **Economia**. Pesquise um item ou veículo pelo nome ou identificador. Você pode definir preços por produto ou modelo, bloquear produtos na loja, restringir a revenda no FleaNet e ajustar o estoque da loja.

- **Preço manual** — O item fica fora da variação diária, das ofertas e do acréscimo por demanda. Se você definir um veículo novo em $3.000, o usado passa a $1.800 com a porcentagem padrão.
- **Preço zero** — Retoma o cálculo automático sem apagar os bloqueios.
- **Estoque zero** — Esgota o produto. Deixe o campo vazio para preservar a quantidade.
- **Restaurar padrão** — Remove os ajustes individuais do produto selecionado, inclusive bloqueios e estoque personalizado.

## Diagnóstico e recuperação

Uma encomenda não apareceu? Confira primeiro o destino em **Meus pedidos → Rastrear**. Se houver um obstáculo, libere o local ou redirecione a compra quando essa opção estiver disponível.

Em **Configurações → Diagnóstico**, consulte pedidos, endereços, extrato e estoque. A verificação sozinha não altera o mundo. Para uma ocorrência com recuperação disponível, escolha **Revisar correção**, leia o que será feito e selecione **Confirmar correção**.

## [MP] Multiplayer experimental

- **[MP] Saldo** — O Knox Bank pessoal e os cartões encontrados funcionam no modo solo. No servidor, use **Depositar até $10.000** e **Sacar saldo** no FleaNet. O crédito fica vinculado ao seu usuário e é usado na loja, no mercado, na concessionária e nos minijogos.
- **[MP] Mercado entre jogadores** — Anuncie um lote para outro sobrevivente comprar. Os compradores simulados começam desativados em rede.
- **[MP] Entregas** — O agendamento vem ativado. Aproxime-se do destino para receber a caixa no inventário, inclusive em entregas residenciais. Com o agendamento desligado, a compra é imediata. O atalho de pedidos depende dessa opção.
- **[MP] Chaves** — A segunda via exige uma compra registrada pela concessionária para o mesmo jogador. Compras antigas sem registro de chave não habilitam a emissão.
- **[MP] Administração** — Somente administradores com o editor habilitado podem salvar alterações na economia. O diagnóstico local não corrige dados do servidor.

A sincronização de inventários, as compras simultâneas, a entrega de veículos e a persistência após reiniciar o servidor ainda precisam de validação em partidas reais.

## Sandbox

As **73 opções** estão distribuídas em **10 páginas**. Passe o mouse sobre uma opção para consultar sua finalidade. As preferências pessoais do KnoxOS ficam separadas das regras do mundo.

| Página | Opções | O que você pode ajustar |
|---|---:|---|
| Geral | 3 | FleaNet, Spiffo's Jackpot e editor de economia |
| Economia | 4 | Preços mínimo e máximo, variação diária e revenda |
| Estoque | 9 | Quantidades, reposição, ofertas e demanda |
| Entregas | 21 | Prazos, frete, endereços, mapa, correios, riscos, reembolso, avisos e sons |
| Knox Bank | 4 | Saldo inicial, limite por operação, uso do ATM e extrato |
| FleaNet | 6 | Simulação, venda imediata, comissão e limites de anúncios |
| Muldraugh Motors | 5 | Preços das três classes, porcentagem do usado e segunda via da chave |
| Spiffo's Jackpot | 8 | Jogos disponíveis, apostas, chance do Duelo e volume |
| Loot | 11 | Dinheiro, maços e saldo dos cartões encontrados |
| [MP] Multiplayer | 2 | Compradores simulados e entregas agendadas |

Consulte as [definições do Sandbox](ZBAY_B42/42/media/sandbox-options.txt) para ver os nomes internos, limites e valores padrão.
