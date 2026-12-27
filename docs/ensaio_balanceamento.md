# Ensaio de balanceamento com bots — 21/12/2026

Bots jogaram temporadas inteiras no jogo de verdade (`scenes/main.tscn`, sem tela, main @ ecb53eb, já com o
Silêncio em 3 atos) para achar picos de dificuldade e economia quebrada. Nada do jogo foi alterado: este
documento só aponta problemas e sugere correções. Tabelas dia a dia em
[ensaio_balanceamento_dados.md](ensaio_balanceamento_dados.md); dados brutos em `docs/ensaio_bots/*.json`.

## Como foi feito

- `tests/ensaio_bots.tscn` põe 1 a 6 bots numa temporada (20 dias, ~2 h de jogo) e grava um JSON por dia.
  `tools/relatorio_ensaio.py` transforma os JSONs em tabelas.
- O bot usa as regras reais: golpes, recargas, habilidade do ofício, Frasco de Brasa, coleta, mochila e Baú da
  Vila, compras no Ivo/Nena/Sino/V, Fenda, pedidos do Quadro, baús das regiões, escolta da Caravana, conserto
  da muralha, voto nas bênçãos. Sabe os pontos fracos (corta as âncoras do Tecelão e os Sinos Mudos, afina o
  Arauto e toca o sino contra o Silêncio).
- Simplificações: anda em linha reta sem colidir (não perde tempo em rampa e muro, então coleta um pouco mais
  rápido que uma pessoa); não doma montaria, não pesca nem cozinha, não resgata moradores (Serraria/Pedreira
  ficaram de fora), não gasta pontos da árvore e começa com conta nova (nível 1). Não desvia de golpes.
- 6 temporadas na rodada final: solo nas 3 dificuldades (inteiras) e coop de 3 (Chama Firme e Noite sem Fim) e de 6
  (Chama Firme), gravadas até o dia 19 (o ambiente reiniciou antes da noite 20). Antes disso, 7 temporadas de
  calibração do bot com os mesmos achados.

## Resultado em uma linha por partida

| Partida | Resultado | Sino-Brasa | Colossos | Estoque no fim (madeira / pedra / brasa) |
|---|---|---|---|---|
| Solo, Chama Firme | vitória | nunca abaixo de 100% | caem assim que chegam | 685 / 699 / 2.949 |
| Solo, Sino Rachado | vitória | nunca abaixo de 100% | idem | 565 / 582 / 5.721 |
| Solo, Noite sem Fim | **derrota na noite 20** | 50% na noite 8 (Tecelão), 20% → 0 na noite 20 | o Silêncio ficou com 61% da vida | 476 / 481 / 8.024 |
| Coop 3, Chama Firme | vitória certa (dia 19) | sempre 100% | caem em 60–125 s | 6.159 / 6.203 / 2.689 |
| Coop 3, Noite sem Fim | vitória certa (dia 19) | 97% no pior dia | caem em 60–125 s | 3.576 / 3.608 / 10.708 |
| Coop 6, Chama Firme | vitória certa (dia 19) | sempre 100% | caem em 55–120 s | 14.750 / 14.798 / 4.521 |

## Achados, do mais grave ao menos grave

### 1. A economia quebra a partir do dia 4–7 (grave)

- A vila inteira no máximo (8 torres nível 3, 4 portões nível 3, muralha 3, sino 3, vigias 3, oficinas 3)
  custa ~680 pedra, ~280 brasa, ~250 madeira, ~100 sal, 24 enxofre e 6 cinza-viva. O equipamento de um
  jogador custa mais ~80 pedra, ~60 brasa, ~45 madeira, ~40 sal.
- Muralha, sino e portões no nível 3: **dia 3–7 no solo** e **dia 3–5 no coop**. Depois disso só sobra
  esperar a forja 3 (dia 13). Da metade da temporada em diante o estoque só cresce: o solo termina com
  ~700 de cada material e 3–8 mil de brasa; o coop de 6 com ~15 mil de madeira e pedra.
- A brasa é o maior vazamento: com o triplo de Enfumados (MULT_INIMIGOS = 3), +5% por noite e +1/+2 por
  Enfumado nas dificuldades altas, o solo ganha 15 brasa no dia 1 e 250–400 por dia no fim; o coop de 3 na
  Noite sem Fim ganha 600–1.300 por dia.
- A coleta perto da vila rende muito: com o Machado de Pedra, um bot só colhendo tira ~4 materiais por
  segundo (3 por golpe a cada ~0,5 s, árvores voltando em 40 s). No coop cada jogador soma a mesma coisa e os
  custos não mudam.

Sugestões:
- Custos da vila (torres, portões, muralha, sino, oficinas, vigias) multiplicados por `1 + 0,5 × (jogadores − 1)`.
- Brasa por Enfumado proporcional: com MULT_INIMIGOS = 3, deixar 1 brasa a cada 2 Enfumados comuns
  (ou `ember_drop` 0,5 sorteado), mantendo o Bruto, o chefinho e os colossos como estão.
- Sumidouros de brasa que voltam todo dia: munição das torres (gastam brasa por noite), conserto que custa
  proporcional ao dano, Frasco extra, bênção comprável no Sino, um nível 4 caro nas oficinas/Sino.
- Coleta: `YIELD_PER_HIT` 2 → 1 nas armas de pedra, ou `REGROW_TIME` 40 s → 90 s perto da vila (fora da
  muralha até 38 m), para empurrar o jogador para as regiões de fora.
- Conserto da muralha inteira por 8 madeira é barato demais com esses estoques: escalar pelo nível da muralha.

### 2. Na Chama Firme e no Sino Rachado a vila se defende sozinha (grave)

- Em 4 de 5 temporadas válidas o Sino-Brasa nunca caiu de 100%. Com torres e vigias no nível 2–3 (dia 5–9),
  as levas morrem nos portões. O que ainda pesa é a vida do próprio jogador (cai a 0–40% quase toda noite),
  não a vila.
- A dificuldade não sobe junto: os Enfumados ganham +5% de vida e dano por noite (×1,95 na noite 20), mas as
  torres nível 3 dão ×2,1 de dano e o jogador sai de 28 para 60 de dano por golpe.

Sugestões:
- FORCA_POR_NOITE 5% → 8% a partir da noite 10 (fica ×2,5 na noite 20), ou um degrau +20% depois de cada colosso.
- Enfumados mirando torres e vigias com mais frequência (hoje quase só portões) e o chefinho da leva (Bruto
  Brasa-Negra) indo direto numa torre.
- Torre nível 3 pedir algo do fim de jogo (relíquia/fio/escama) em vez de só enxofre.

### 3. Pico na Noite sem Fim: noite 8 (Tecelão) e noite 20 (Silêncio) no solo (médio)

- Noite 8: as âncoras do Tecelão ficam em volta do ninho, a ~470 m da vila. Quem joga sozinho precisa ir até
  lá e a vila fica sem ninguém: o sino caiu para 50% (numa calibração anterior, sem limpar os Enfumados que
  sobram, foi a 0% e a temporada acabou ali).
- Noite 20: o Silêncio tem 4.550 de vida no solo da Noite sem Fim, se refaz enquanto há Sinos Mudos, e a noite
  traz 302 Enfumados. Enquanto o bot lutava com ele, os Enfumados derrubaram o sino (1.360 de dano). O
  Silêncio ficou com 61% da vida.
- Em coop de 3 as duas noites passaram sem susto (Tecelão em 105 s, sino 97% no pior dia).

Sugestões:
- Âncoras do Tecelão a meio caminho na trilha do ninho até a vila (ou presas nele, a 12 m) em vez de no ninho.
- Na última noite, só a primeira leva de Enfumados (ou metade do total) enquanto o Silêncio estiver vivo.
- Noite sem Fim é para quem tem renome 18: com uma conta assim (pontos na árvore, Cetro, Traje) o pico deve
  ser menor. Vale repetir o ensaio com uma conta veterana antes de mexer nos números.

### 4. Coop: só o Silêncio aumenta com o número de jogadores (médio)

- Enfumados por noite e vida dos colossos são os mesmos para 1 ou 6 jogadores (só o Silêncio ganha +35% de
  vida por jogador a mais). No coop de 6, Carapaçu, Eco, Mãe-Lodo e Arauto caíram em 55–120 s; no solo eles
  andam ~5 min até a vila e caem quando chegam.
- No coop o problema da economia (achado 1) cresce na mesma proporção dos jogadores.

Sugestões:
- Vida dos colossos `× (1 + 0,35 × (jogadores − 1))`, igual ao Silêncio.
- Enfumados por noite `× (1 + 0,3 × (jogadores − 1))`.

### 5. A Caravana do Sal nunca chegou (médio)

- Em todas as temporadas, a Caravana dos dias pares terminou em "fugiu" ou não chegou até a noite, mesmo com
  um bot escoltando o Tobias do começo ao fim. Sem bicho puxando, a carroça anda 1,3 m/s; a rota tem ~255 m e
  ele para sempre que há Enfumado a 5 m (emboscada no início e outra no caminho). Isso dá mais de 200 s num dia
  de 240 s.
- Consequência: as receitas da Machado Racha-Névoa, da Lança Maré-de-Sal e da Couraça Brasa-Viva só vêm da
  Caravana. Ninguém consegue fazê-las a pé. O bot ficou com o Martelo-Brasa do dia 2–4 até o dia 13 (dez dias
  com a mesma arma).
- O bot não doma montaria, então este achado vale para "Caravana a pé". Com o bicho puxando, a velocidade dobra.

Sugestões:
- Velocidade a pé 1,3 → 2,0 m/s, ou a Caravana sair de 150 m em vez de ~285 m.
- Tobias não fugir: com a vida a zero, ele "se esconde" e chega no dia seguinte.
- Receita rara também como recompensa de pedido do Quadro ou da Fenda.

### 6. O baú da Fenda dá raras e lendárias que pulam a forja e a receita (médio)

- O baú raro da Fenda libera uma arma rara ou lendária (`_arma_rara`), e arma liberada aparece no Ivo como
  "pegar de volta (grátis)" sem olhar o nível da forja nem a receita. Com a Fenda aberta no dia 2–3, dá para ter
  a Lâmina do Primeiro Sino ou a Maça da Fonte no começo da temporada.
- No ensaio a Lâmina chegou de graça no dia 13 (o bot só pegava depois da forja 3), mas uma pessoa pode pegar
  bem antes.

Sugestão: em `_opcao_arma`, a arma liberada pela Fenda respeitar `oficina` (forja nível 2 para raras, 3 para
lendárias), e o baú da Fenda só sortear lendárias depois do 3º colosso.

### 7. Enfumados que sobram ao amanhecer (baixo)

- No fim da temporada sobram 30–60 Enfumados vivos quando o dia nasce. Eles continuam atacando portões de dia,
  enquanto o grupo está fora colhendo. Numa calibração sem conserto, eles derrubaram os 4 portões e depois o
  sino, de dia (dias 15 e 19).

Sugestão: os Enfumados que sobram se desfazem com o sol (dano por segundo de dia) ou recuam para a névoa.
Foi aplicada e depois desfeita, a pedido do usuário (23/12): quem sobra da noite continua atacando de dia até
cair, e ninguém novo aparece para atacar a vila antes do anoitecer.

### 8. Pequenos

- Mochila: cada material cabe numa pilha só, até 60. Os 16 quadradinhos quase nunca enchem: o limite real é
  60 do material que se está colhendo, e isso obriga a voltar ao baú a cada ~15 s de coleta perto da vila.
- Torre nível 3 pede enxofre, que só vem do Campo de Cinzas (calor) ou da chuva de cinzas. Sem traje, no solo
  da Noite sem Fim o bot nunca chegou à torre 3.
- XP: conta nova chega ao nível 20–30 numa temporada, ok.
- Duração: 131–134 min no solo (alvo ~2 h), ok.

## O que eu mudaria primeiro

1. Custos e Enfumados escalando com o número de jogadores (achados 1 e 4) e meia brasa por Enfumado comum.
2. Fenda respeitando a forja (achado 6) e Caravana alcançável a pé (achado 5).
3. Força dos Enfumados subindo mais rápido depois da noite 10 e Enfumados mirando torres (achado 2).
4. Âncoras do Tecelão mais perto e última noite com menos Enfumados enquanto o Silêncio vive (achado 3).

Depois de cada mudança, rodar de novo o ensaio (mesmas sementes) e comparar as tabelas.

## Depois das correções (mesmas sementes)

Correções aplicadas no PR seguinte (pedido do usuário em 21/12): custos da vila +50% por jogador a mais;
Enfumados +30% e colossos +35% por jogador a mais; meia brasa por Enfumado comum (o orbe de XP não muda);
força da noite +8% por noite depois da 10 (era +5%); Enfumados que sobram somem ao amanhecer; conserto da
muralha custa por nível; Caravana com 450 de vida e mais rápida a pé; Fenda só dá lendária depois do 3º colosso
e o Ivo guarda armas acima do nível da forja; âncoras do Tecelão no centro da região por onde ele passa
(~285 m, eram ~470 m). Também: num quadro lento saem todos os Enfumados atrasados, não só um (antes, com
FPS baixo, a noite trazia menos inimigos do que devia). Tabelas em
[ensaio_balanceamento_depois.md](ensaio_balanceamento_depois.md); dados em `docs/ensaio_bots/depois/`.

| Partida | Antes | Depois | Estoque no fim, antes → depois (madeira / brasa) |
|---|---|---|---|
| Solo, Chama Firme | vitória, Sino sempre 100% | vitória, Sino sempre 100% | 685 / 2.949 → 939 / 1.719 |
| Solo, Sino Rachado | vitória, Sino sempre 100% | vitória, Sino 79% na noite 14 e **41% na noite 20** | 565 / 5.721 → 839 / 3.275 |
| Solo, Noite sem Fim | **derrota na noite 20**; Sino 50% na noite 8 | **vitória**; Sino 100% na noite 8, 98% na 20 | 476 / 8.024 → 617 / 4.401 |
| Coop 3, Chama Firme | fácil (gravada até o dia 19) | vitória fácil; Silêncio com 4.420 de vida cai em 393 s | 6.159 / 2.689 (dia 19) → 5.491 / 1.972 |
| Coop 3, Noite sem Fim | fácil (gravada até o dia 19) | **derrota na noite 20** (Sino 1%; Silêncio com 7.735 de vida não caiu) | 3.576 / 10.708 (dia 19) → 2.056 / 7.269 |
| Coop 6, Chama Firme | fácil (gravada até o dia 19) | vitória fácil; ~250 Enfumados por noite (antes ~110–170) | 14.750 / 4.521 (dia 19) → 11.581 / 5.292 |

O que resolveu:
- **Pico da noite 8 na Noite sem Fim** sumiu: o Tecelão cai antes de chegar à vila (o Sino não perde vida).
- **Sino Rachado** agora aperta: o Sino cai a 79% e 41% nas noites fortes. Chama Firme segue tranquila, o que
  combina com ser a dificuldade normal.
- **Sobras ao amanhecer**: de até 50–59 Enfumados para 0 (somem ao sol). Desde 26/12 eles ficam e continuam
  atacando (pedido do usuário); os números deste relatório são de antes disso.
- **Coop escala**: colossos com +35% por jogador e Enfumados chegando em número certo com 6 jogadores.
- **Brasa**: 40–45% menos no fim da temporada solo.
- **Fenda**: a primeira lendária só aparece depois do 3º colosso.
- **Caravana**: chegou pela primeira vez (dia 2 em 5 das 6 partidas) e vendeu a receita da Racha-Névoa.

O que ainda não resolveu:
- **Economia continua sobrando no fim**: a vila fica no máximo por volta do dia 13 e madeira/pedra acumulam
  (em coop 6 ainda passam de 11 mil). Menos brasa não basta; falta onde gastar no fim (sugestões: torre nível 3
  e muralha nível 4 pedindo material de colosso, Bênçãos compráveis com brasa, ou recursos voltando mais devagar).
- **Caravana só chega no dia 2**: nas idas seguintes ela foge (o medo dela dispara com os monstros que andam
  de dia a partir do dia 4). Próximo ajuste: medo só com inimigo muito perto ou escolta com mais folga.
- **Novo pico: coop 3 na Noite sem Fim perde na noite 20**. O Silêncio com +35% por jogador (7.735 de vida)
  não caiu; nesse ensaio só 2 dos 3 bots atacam (o 3º defende a vila), então pessoas devem ir melhor, mas
  vale baixar `COLOSSO_COOP`/`SILENCIO_COOP` para ~0,25 só na Noite sem Fim, ou rodar mais sementes antes.

## Rodada 3: Pira de Oferenda e corrida mais lenta (22/12)

Mudanças desde a rodada anterior: **Pira de Oferenda** (ideia do usuário: oferecer madeira, pedra, sal e brasa
enche a barra; cheia, a equipe ganha uma Bênção do Sino nova por dois amanheceres, no máximo 2, e cada
acendimento pede mais); Tobias ignora bichos e segue depois de 20 s encolhido; Silêncio +25% por jogador na
Noite sem Fim; noites de colosso com 25% menos Enfumados; âncoras do Tecelão a ~145 m da vila; força depois
da noite 10 de volta a +5%/noite. E a **corrida mais lenta da main (PR 131)**: andar 7,5 → 5 m/s, correr
10,9 → 7 m/s. Rodadas com no máximo 2 partidas ao mesmo tempo (com 3 o bot joga pior). Dados em
`docs/ensaio_bots/rodada3/`.

| Partida | Resultado | Pior noite do Sino | Pira acesa | Caravana chegou | Estoque no fim (madeira / pedra / brasa) |
|---|---|---|---|---|---|
| Solo, Chama Firme | vitória | 80% (noite 20) | 3 vezes | 1 de 11 | 221 / 264 / 228 |
| Solo, Sino Rachado | vitória | 80% (noite 20) | 4 | 3 de 11 | 183 / 200 / 235 |
| Solo, Noite sem Fim (3 sementes) | **derrota nas 3**: noites 7, 8 e 16 | 0–18% | 1–4 | 1–2 | ~200 / 200 / 220 |
| Grupo de 3, Chama Firme | vitória | 100% sempre | 5 | 3 de 13 | 231 / 203 / 324 |
| Grupo de 6, Chama Firme | vitória | 100% sempre | 6 | 2 de 10 | 202 / 203 / 434 |
| Grupo de 3, Noite sem Fim (2 sementes) | **derrota nas 2**: noites 8 e 10 | 4–8% | 2–3 | 2–3 | ~270 / 320 / 300 |

O que mostra:
- **A sobra acabou**: o estoque no fim caiu de ~900 madeira e 1.700 brasa (solo) e 11 mil madeira (grupo de 6)
  para ~200 de cada. A pira acende de 3 a 6 vezes por temporada.
- **Chama Firme ficou bem para solo e grupo** (vence, com a noite 20 apertando no solo). No grupo ainda é fácil:
  Sino sempre 100% e colossos caindo em 45–150 s (o Silêncio leva ~400 s).
- **Noite sem Fim ficou pesada demais com a corrida lenta**, no solo e no grupo de 3: perde entre as noites 7 e
  16. Antes da corrida nova o solo vencia e o grupo chegava à noite 20. As causas que o bot mostra: o Sino fica
  no nível 2 por mais tempo (falta cinza-viva), e as noites com evento (maré: ×1,5 Enfumados) e de colosso
  derrubam os portões enquanto o grupo está fora.
- **Caravana** chega mais (1 a 3 vezes por temporada), mas ainda foge na maioria das idas.
- Nada mudou na dificuldade depois desta rodada: o usuário decide depois de testar em grupo e sozinho.

## Rodada 4: Noite sem Fim mais leve e grupo mais duro (22/12)

Pedido do usuário depois da rodada 3: Noite sem Fim com 1,35x Enfumados (era 1,6x; vida e dano iguais) e Sino
nível 3 com 3 cinza-viva (era 4); no coop, colossos +50% (era +35%) e Enfumados +40% (era +30%) por jogador a
mais; Tobias só se assusta com monstro a 3 m e espera no máximo 10 s. Main nova juntada. Dados em
`docs/ensaio_bots/rodada4/`.

| Partida | Rodada 3 | Rodada 4 | Pior noite do Sino (rodada 4) |
|---|---|---|---|
| Solo, Chama Firme | vitória | vitória | 92% (noite 11) |
| Solo, Noite sem Fim (3 sementes) | derrota nas noites 7, 8 e 16 | derrota nas noites **18**, 9 e 9 | — |
| Grupo de 3, Chama Firme | vitória, Sino sempre 100% | vitória, **noite 20 aperta** | 41% (noite 20) |
| Grupo de 6, Chama Firme | vitória, Sino sempre 100% | vitória, Sino sempre 100% | 100% |
| Grupo de 3, Noite sem Fim (2 sementes) | derrota nas noites 8 e 10 | derrota nas noites 10 e 10 | — |

- **Caravana**: agora chega de 2 a 6 vezes por temporada (antes 1 a 3).
- **Sobra**: continua controlada (~200–450 de cada no fim; a pira acende de 3 a 6 vezes).
- **Grupo de 3 na Chama Firme ficou no ponto**; o de 6 ainda é fácil (colossos caem em 1,5–3 min).
- **Noite sem Fim melhorou pouco**: o solo passou a cair mais tarde em uma semente, mas ainda perde nas noites
  9–18; o grupo de 3 perde na noite 10 (Eco). No coop deste ensaio só metade dos bots sai para o colosso (a
  outra metade defende a vila), então pessoas devem ir um pouco melhor.

## Rodada 5: Noite sem Fim com vida 1,5x e grupos grandes mais duros (22/12)

Mudanças: vida dos Enfumados e colossos na Noite sem Fim 1,75x → 1,5x; do 4º jogador em diante cada jogador soma +80% de vida aos colossos e +60% de Enfumados (até o 3º seguem +50% e +40%). Duas temporadas por vez. Dados em `docs/ensaio_bots/rodada5/`.

| Partida | Rodada 4 | Rodada 5 |
|---|---|---|
| Solo Noite sem Fim, semente 1 | perdeu na noite 18 | **venceu**, Sino a 21% na noite 20 |
| Solo Noite sem Fim, semente 2 | perdeu na 9 | perdeu na 7 (noite com Maré, 146 Enfumados) |
| Solo Noite sem Fim, semente 3 | perdeu na 9 | perdeu na 20 com o Silêncio a 98 de vida (de 3.900) |
| Grupo de 3, Noite sem Fim, semente 1 | perdeu na 10 | perdeu na 8 (Tecelão sem dano) |
| Grupo de 3, Noite sem Fim, semente 2 | perdeu na 10 | perdeu na 10 (Eco com 4.338 de 5.400) |
| Grupo de 6, Chama Firme, semente 1 | venceu, Sino 100% | venceu, Sino 99%; Silêncio levou 413 s |

Leitura: o solo na Noite sem Fim chegou perto do ponto (uma vitória, uma derrota por um fio no Silêncio, uma derrota cedo numa noite de Maré). O grupo de 3 na Noite sem Fim ainda cai cedo, nos colossos: com 3 bots um fica defendendo e os outros dois não dão conta de 4.800–5.400 de vida. O grupo de 6 na Chama Firme ficou mais lento contra o Silêncio, mas o Sino quase não sofre.

## Rodada 6: colossos mais leves no grupo da Noite sem Fim, grupo de 6 mais duro (22/12, PR 152)

Mudanças: na Noite sem Fim os colossos ganham +30% de vida por jogador até o 3º (era +50%); do 4º jogador em diante colossos +100% e Enfumados +90% por jogador (eram +80% e +60%). Dados em `docs/ensaio_bots/rodada6/`.

| Partida | Rodada 5 | Rodada 6 |
|---|---|---|
| Grupo de 3, Noite sem Fim, semente 1 | perdeu na noite 8 | perdeu na 12 (Tecelão em 119 s, Eco em 57 s) |
| Grupo de 3, Noite sem Fim, semente 2 | perdeu na 10 | perdeu na 10 |
| Grupo de 6, Chama Firme, semente 1 | venceu, Sino 99% | venceu, Sino a 58% na noite 20 |
| Grupo de 6, Chama Firme, semente 2 | (não rodou) | venceu, Sino 99% |

Leitura: os colossos deixaram de ser o problema do grupo de 3 na Noite sem Fim. Nas duas derrotas o colosso da noite nem chegou à vila e não levou dano: o Sino caiu pelos Enfumados (181–213 na noite, dois portões caídos) enquanto os bots cuidavam do colosso. O próximo ajuste seria nos Enfumados do grupo nessa dificuldade. O grupo de 6 apertou numa semente e seguiu folgado na outra.

## Rodada 7: menos Enfumados no grupo da Noite sem Fim (22/12, PR 152)

Mudança: na Noite sem Fim os Enfumados somam +20% por jogador até o 3º (era +40%). Dados em `docs/ensaio_bots/rodada7/`.

| Partida | Rodada 6 | Rodada 7 |
|---|---|---|
| Grupo de 3, Noite sem Fim, semente 1 | perdeu na noite 12 | perdeu na 8 (Tecelão com metade da vida; 127 Enfumados, dois portões caídos) |
| Grupo de 3, Noite sem Fim, semente 2 | perdeu na 10 | **venceu**, Sino a 60% na noite 20 |

Leitura: a Noite sem Fim em grupo passou a ser vencível. A derrota da semente 1 foi na noite do Tecelão, com poucos Enfumados: os bots saem para cortar as âncoras e a vila fica sem ninguém. Na rodada 6 a mesma semente passou dessa noite, então é a variação de sorteio da luta com o colosso. Os golpes dos colossos vão mudar em outro PR; depois disso vale uma rodada curta de conferência antes de mexer neles.

## Conferência com os golpes novos dos colossos (22/12, depois do PR 158)

Mesmas regras da rodada 7, com a main que troca o golpe em área repetido por soco, varrida, pisão e arremesso. Dados em `docs/ensaio_bots/conferencia_golpes/`.

| Partida | Antes (rodada 4 ou 7) | Com os golpes novos |
|---|---|---|
| Solo Chama Firme, semente 1 | venceu, Sino a 92% | **perdeu na noite 20**: Silêncio chegou à vila em 321 s e ficou com 921 de 2.600; Sino levou 1.689 com todos os Enfumados mortos e nenhum portão caído |
| Grupo de 3, Chama Firme, semente 1 | venceu, Sino a 41% na noite 20 | venceu, Sino sempre a 100% |
| Solo Noite sem Fim, semente 1 | venceu, Sino a 21% | venceu, Sino a 8% |
| Grupo de 3, Noite sem Fim, semente 2 | venceu, Sino a 60% | perdeu na noite 12 (Mãe-Lodo com 1.195 de 3.120, dois bots caídos) |

Leitura: em grupo os colossos ficaram mais fáceis, como esperado (soco e varrida pegam só à frente). Sozinho o Silêncio ficou mais duro: na rodada 4 ele morria 33 s depois de chegar à vila, agora o Sino cai antes. Vale olhar o dano do Silêncio no Sino e no jogador sozinho antes de mexer em outra coisa.

## Como rodar de novo

```
godot --headless --path . res://tests/ensaio_bots.tscn -- --jogadores=1 --dificuldade=chama_firme --semente=1 --saida=/tmp/solo.json
python3 tools/relatorio_ensaio.py /tmp/solo.json > resumo.md
```

Cada temporada leva ~20 min (tempo do jogo ×6) e usa ~4 GB de memória. Opções: `--jogadores=1..6`,
`--dificuldade=brasa_fraca|chama_firme|sino_rachado|noite_sem_fim`, `--semente=N`, `--dias=N` (para antes),
`--escala=6`, `--depurar=1` (mostra o que cada bot faz a cada 10 s).
