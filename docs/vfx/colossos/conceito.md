# Colossos: coreografia e efeito de cada golpe

Pedido (25 e 26/12/2026): animação, efeito e gráfico de jogo grande para os chefes, "cada animação de habilidade que faça
sentido sem parecer tudo repetido", com Path of Exile 2 e os vídeos do usuário como referência visual.

Antes: os sete dividiam quatro golpes (soco, varrida, pisão, área), a mesma animação, o mesmo círculo no chão e o mesmo
estouro com a cor trocada. Agora cada um tem o seu conjunto em `scripts/golpes_colossos.gd`.

## Regras que valem para todos

- **O corpo conta o golpe antes do chão.** Preparo lento com o peso indo para trás, pancada em 3 a 4 quadros, o punho
  para no chão um instante, o corpo assenta devagar. O tronco puxa o ombro, o ombro puxa o cotovelo, o cotovelo puxa a
  mão. Pedra, ferro e gelo não balançam depois; só lodo, pano e fio têm sobra mole.
- **A forma do aviso é a forma do golpe**: roda, linha, cone, anel ou várias. O miolo do aviso tem o desenho da matéria
  do colosso (rachadura, geada, trama, onda de som, lodo, tinta). Ele enche no sentido em que o golpe corre e fecha na hora.
- **O colosso não desvia do sino.** Os golpes de perto saem por cima da passada. Só o golpe grande e os de longe com
  corpo inteiro o plantam no lugar, com descanso longo entre um e outro.
- **Golpe que corre é golpe que corre também no dano**: a linha de gelo só fere quando chega (o anfitrião conta a frente;
  o convidado só vê). Rolar no tempo certo atravessa.
- **Uma peça principal por golpe**, e nenhuma se repete com a mesma silhueta no mesmo colosso. Camadas na ordem da base
  comum (antecipação, estouro, peça 3D, rachadura, lascas, poeira, sobra).
- **Cor** só de `VfxColossos.paleta(kind_fx)`; matéria pela chave `materia`. A variante elemental troca as duas sozinha.
- **Acabamento fosco**: rugosidade alta, sem brilho artificial; claro forte só no miolo e por 1 a 3 quadros.
- **Limites**: 150 partículas, 4 emissores, 2 luzes de até 0,3 s, 3 transparências grandes sobrepostas; metade na Baixa.

Formas: **roda** (raio), **linha** (comprimento × largura), **cone** (raio, abertura), **anel** (onda que abre a partir do
corpo), **alvos** (um por jogador). "Anda" = por cima da passada; "planta" = corpo inteiro, parado.

## Eco-de-Pedra (pedra do cânion, veio de brasa, o eco)

Ideia: tudo o que ele faz acontece duas vezes. O segundo é o fantasma do primeiro, menor e mais longe.

Corpo (28/12/2026): golem de rocha no estilo dos mascotes novos, feito de 19 pedras inteiras seguras por brasa nas juntas, com um
pedaço da Garganta dos Ecos nas costas: a fenda acesa (ponto fraco), dois paredões, o arco por cima, agulhas de pedra e pinheiros.
Cada pedra é rígida e segue um osso só; os pés ficam cravados onde pisam (`scripts/pes_vivos.gd`). O que se solta do corpo é da
cor da rocha dele; o que sai do chão, da cor do chão.

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `soco` | roda 2,5 m + roda 1,8 m adiante | anda; punho sobe atrás do ombro e desce no chão | lajes do chão saltam; 0,7 s depois o eco: a mesma pancada em pó pálido, mais à frente |
| `rasteira` | cone 100°, 7,3 m | anda; mão aberta raspa o chão de um lado ao outro | matacões rolam com a mão e se espalham pelo arco; sulco curvo |
| `fissura` | linha 12 m | anda; joelho alto e pisão | rachadura abre correndo para a frente, com dentes de pedra crescendo dos dois lados |
| `palmas` | cone fino 16 m | planta; abre os braços e bate as palmas | crescentes de ar comprimido em sequência, cascalho arrancado do chão |
| `pedregulho` | roda 2,8 m por jogador | planta curto; enfia as mãos, arranca um pedaço do chão, joga por cima da cabeça | pedra de verdade sai do buraco, voa girando e se parte |
| `rugido` | roda 15,5 m | planta; encolhe puxando o ar, abre o peito | pedras soltas sobem e tremem durante a carga; a onda levanta o chão em três anéis. Interrompido: as pedras caem |

## Sentinela do Sino Velho (cantaria e bronze)

Ideia: arquitetura. Blocos lavrados, retos, que sobem e caem em ordem.

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `gancho` | roda 2,4 m | anda; punho vem de baixo para cima | coluna de blocos lavrados sobe sob o alvo, balança e desaba |
| `dois_punhos` | linha 7 × 2,4 m | anda; dois punhos juntos por cima da cabeça | calçada de lajes retas se ergue em fila e tomba |
| `marcha` | três rodas em fila | anda; três pisões, um pé de cada vez | anel de bronze e poeira quadrada em cada pisada |
| `badalada` | roda 10,5 m com uma fresta de 60° | planta; ergue o punho e bate nas próprias portas, que se escancaram com o som | três arcos de bronze saem de dentro do peito e varrem tudo menos a fresta |
| `muralha` | linha atravessada 12 × 1,6 m | planta; crava os punhos, faz força e ergue a parede com as mãos | fileira de pilares sobe do meio para as pontas e esfarela |
| `blocos` | três rodas em sequência | anda; a pedra sobe do chão até as mãos, ele torce o corpo e a empurra do ombro | três blocos lavrados, um por vez |

Corpo (29/12/2026): um templo de pedra que anda, no estilo dos mascotes novos. O peito é a fachada, com frontão, duas colunas e duas
folhas de bronze; atrás delas há uma câmara acesa onde pende o sino velho que ele guarda. A cabeça é outro sino, de bronze, com uma
fenda em brasa no lugar dos olhos; os ombros são telhados com um arco partido em cima de cada um, e entre as pernas pende uma placa de
bronze. O ponto fraco é uma brecha nas costas, onde a parede cedeu e se vê a brasa. São 27 pedras inteiras, uma por osso, que giram em
bolas de bronze: nada estica. Só o bronze ainda se mexe depois da pancada (o sino acena, as folhas saltam e batem, a placa balança).
Na fúria ele agarra as próprias portas, puxa em três trancos e as arranca do batente; daí em diante elas ficam abertas, batem na passada,
e o sino de dentro balança aceso. Na morte ele cai de joelhos, tenta se erguer, dobra uma última vez, e o templo desaba de cima para
baixo: o sino velho sai rolando pelo vão das portas e o resto cai em volta dele, cada pedra no seu tempo e com o seu som.

## Carapaçu (torre na concha, gelo e casco)

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `martelo` | roda 2,6 m | anda; garra fechada desce como martelo | touceira de cristal brota da pancada; geada se espalha |
| `tesoura` | cone 36°, 9 m | anda; as duas garras abrem e fecham na frente | dois cortes que se cruzam e uma fila de lascas onde se encontram |
| `varredura` | cone 110°, 7 m | anda; arrasta a garra pelo chão | espinhos de gelo nascem atrás da garra, um depois do outro, pelo arco |
| `geada` | linha 16 m | planta; crava a garra até o cotovelo | fila de espinhos corre a 22 m/s, cada um maior, a ponta é um cristal gigante |
| `torre` | roda 7,5 m | planta; ergue o corpo nas patas e solta a torre no chão | flor de cristal em três anéis que abrem para fora |
| `blocos` | três rodas em triângulo | anda; a torre sacode | três pedras da torre, com gelo, em arco alto |

Corpo (27/12/2026): caranguejo no estilo dos mascotes novos, com castelo em ruínas, campanário e sino de bronze nas costas.
Casco, castelo e placas são rígidos; só as juntas dobram, e o sino balança. Ele não torce o tronco: vira o corpo inteiro, com as
seis patas presas ao chão (`scripts/patas_vivas.gd`). O ponto fraco é um rombo na muralha de trás, com brasas dentro: é a única
luz quente dele em qualquer elemento, e o sino é de bronze em todos.

Concha: a pedra do castelo racha em brasa e solta pedaços de muralha de verdade (`assets/efeitos/malhas/ameia_*.res`); juntar a
nova faz os pedaços voltarem. Na morte o sino se solta da torre e rola pelo chão.

## Tecelão de Cinza (fio, brasa e agulha)

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `chicote` | linha 10 m | anda; um braço chicoteia por cima (furioso, volta com o outro) | fio de cinza com alma de brasa se desenrola rente ao chão e estala na ponta |
| `costura` | quatro rodas em ziguezague e a faixa entre elas | anda; os quatro braços picam em sequência, como agulha de costura | cada picada deixa um ponto de linha; no fim a costura puxa e rasga |
| `varrer` | anel em volta do corpo | anda; a aranha inteira destorce | roda de fios esticados nas quatro garras passa rente ao chão, vergada para trás |
| `teia` | roda 7 m | planta; enrola um nó e joga para o alto | rede de cinza cai aberta, aperta para o centro e pega fogo de fora para dentro |
| `fusos` | três rodas em triângulo e o meio | anda; solta os carretéis do casulo | três fusos cravam, os fios ligam um no outro e o triângulo queima |
| `invocar` | nenhum | planta; puxa quatro linhas da névoa | os Enfumados sobem do chão amarrados |

Corpo (28/12/2026): aranha de osso no estilo dos mascotes novos. Seis patas sustentam, quatro garras compridas à frente são as
agulhas, e uma coroa de cinco carretéis em brasa sai do casulo de cinza. Ossos rígidos, sem mola; ela não tem cintura e vira
inteira, com as patas presas ao chão. O ponto fraco é o rasgo atrás do casulo, com brasas dentro. Na morte as garras pendem de fios
que arrebentam um a um, as patas se fecham como as de aranha morta e o fogo vem das pontas para o meio.

Fios-âncora: corda de cinza e brasa da pedra ao tear dele; quando a âncora cai, o fogo corre pela corda.

## Arauto de Ferrugem (sino desafinado e ferro velho)

O som dele se vê: o pó do chão para em figuras de sino (Chladni), mais agudas a cada toque.

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `malho` | roda 2,7 m, figura de sino | anda; o sino vem de cima (furioso, emenda no pisão) | o beiço de bronze se solta, roda como moeda e se parte em gomos |
| `volteio` | cone 120°, 8,4 m, elos de corrente | anda; o sino sai do cabo e gira pela corrente, da direita para a esquerda | pincelada larga de ferrugem e ouro atrás do sino |
| `pisao` | roda 3,6 m no pé, chapa rebitada | anda; pisa | chapas de ferro enterradas se arrancam e caem uma sobre a outra |
| `dobre` | roda 13 m, figura aguda | planta; balança o sino três vezes | cada toque corre rente ao chão e redesenha a figura; rolar no tempo atravessa |
| `pregao` | linha 18 m | planta; vira o sino como corneta | argolas de pó saem da boca do sino e o chão guarda as notas |
| `toll` | nenhum | anda; sacode o sino no alto | argolas tortas, fora do compasso, e figura rachada no chão: controles invertidos |
| `sinos` (fase 2) | roda 2,4 m por jogador | planta; aponta para cima e baixa a maça | um sino enferrujado despenca em cada um, toca uma vez e abre em cacos |

Corpo (28/12/2026): armadura vazia no estilo dos mascotes novos. O peito é um sino rachado com um badalo solto dentro, a cabeça é
um elmo de boca aberta, nas costas vai uma fornalha acesa (o ponto fraco) e dela sai um leque de cinco trombetas em brasa. A mão
direita leva a maça de sino, que corre pela corrente no golpe giratório. Ferro e bronze são rígidos: os braços e as pernas giram em
bolas de ferro dentro de aros de bronze; só balançam o badalo, os sininhos, as placas da saia e a capa de farrapos. No pregão e na
fúria as cinco trombetas respondem ao sino da mão, cada uma com a sua argola de pó. Na morte ele cai de joelhos, tenta erguer a maça,
o sino bate no chão desafinado, a fornalha apaga num suspiro de fumaça pelas trombetas e a armadura vazia cai peça por peça, cada uma
no seu tempo e com o seu som; o sino do peito dobra por último em cima do monte.

## Mãe-Lodo (lodo, raiz e bolha)

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `tapa` | roda 2,6 m | anda; a pata sobe acima da cabeça e o corpo desce em cima dela | coroa de lodo sobe em pontas e cai; a poça fica |
| `abraco` | cone 70°, 8 m | anda; ergue o peito e fecha as duas patas rente ao chão | parede de lodo empurrada para a frente |
| `barrigada` | roda 6,6 m à frente | planta; salta com as quatro patas e cai de barriga | anel de lodo abre, bate na beira e volta; ela fica caída |
| `cuspe` | três rodas de 2 m | anda; o pescoço recolhe, as bolsas incham e a cabeça chicoteia três vezes | três bolas de lodo saem da boca em arco e deixam poça |
| `geiser` | três rodas por jogador, em sequência | planta; enterra as patas da frente e bombeia com o peso do peito | jorros sobem sob os pés |
| `onda` (fase 2) | linha 14 × 10 m | planta; empina nas patas de trás e desaba | onda de lodo alta corre pelo chão |
| `dividir` | nenhum | planta; sacode-se como cachorro molhado, as bolsas estouram | três crias saltam das bolsas do lombo e viram lodinhos |

Corpo (28/12/2026): fera do charco no estilo dos mascotes novos, de quatro patas, com pescoço de urso e rabo grosso. Coroa de raízes
trançadas na cabeça, boca que abre com a garganta de seiva acesa, veias de seiva nas patas, musgo que pende sempre no prumo e, no
lombo, três bolsas de seiva com as crias dentro (o ponto fraco: incham no preparo, estouram ao dividir e enchem de novo). Casca e
madeira são duras; só balançam o rabo, as bolsas e o musgo. As patas ficam cravadas onde pisam e trocam em diagonal
(`scripts/quatro_patas.gd`). O lodo dos efeitos tem a cor do corpo, e só o miolo é âmbar. Na morte ela empina, uiva, desaba de peito,
a coroa tomba para o lado e o corpo derrete na poça.

## O Silêncio (o final: sombra, sino mudo, a única brasa)

Ideia: os outros acendem, ele apaga. Um dragão de sombra em pé no ar, com as asas fechadas como manto, um sino rachado no peito e a
única brasa num rasgo das costas. Cada golpe tira luz (mancha no chão e uma lâmpada que subtrai) e som antes de bater. A tinta é
preta; o que a desenha é uma luz fria de um lado só. Ele voa batendo as asas: a batida, o corpo que sobe com ela e a cauda atrás estão
nos clipes, e nas curvas o jogo inclina o corpo (`"inclina"` em `inimigo_tripo.TIPOS`).

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `garras` (do ato 2 em diante, as duas mãos) | cone 90°, 7,4 m | desliza; rasga de cima para baixo, atravessado | quatro cortes de tinta ficam parados no ar e estalam; quatro riscos em arco no chão |
| `manto` | anel de 4,9 a 9,4 m (colado nele não pega) | planta; fecha as asas no corpo e abre girando | a noite vai atrás das asas: cortina de pinceladas da beira delas até o chão, no sentido do giro |
| `maos` | três rodas de 1,9 m por jogador, em sequência | planta; mergulha os braços na própria sombra e puxa três vezes | a mão sobe do chão em volta de cada um e se fecha |
| `onda_muda` | roda 12,5 m | planta; rege com as mãos e as asas, de boca aberta para o céu, engole e corta | fios sobem da beira até uma bola de noite em cima da boca, o mundo fica abafado e a cúpula de seda preta estoura sem barulho |
| `lagrimas` (ato 2) | três rodas de 2,6 m por jogador | desliza; mãos no rosto | gota preta cai por um fio e abre em coroa |
| `sopro` (ato 3) | linha 16 m | planta; recua o pescoço e despeja pela boca | o jato cai da boca e corre até o fim da faixa, com pinceladas compridas |
| `invocar` (ato 3) | nenhum | planta; abre o ar como cortina | dois rasgos; de cada um sai um Enfumado |
| `ato` (troca de ato) | nenhum | desaba e se ergue | a luz some num raio de 17 m e a tinta irrompe em flor |

## Fúria, corpo enfurecido, morte e momentos da luta

A fúria é um golpe do kit ("furia"; no Silêncio, "ato"), interrompe o que ele fazia e não fere ninguém. Na pancada dela o
corpo cresce, a pele acende e entra o que escapa dele até o fim da luta (`em_furia`). A morte (`morre`) tem clipe próprio e o
corpo vira a matéria de que ele é feito.

| Colosso | Fúria | O que escapa do corpo depois | Morte | Momento que não é golpe |
|---|---|---|---|---|
| Eco-de-Pedra | três batidas no peito, e a serra responde: o chão se ergue em rodas | lascas quentes caem dele e o chão racha onde pisa | a brasa apaga, as pedras desabam uma a uma e o eco do último rugido parte o monte em cascalho | `engasga`: o rugido volta para dentro e estoura nas costas |
| Sentinela | agarra as portas do próprio peito e as arranca do batente, e o templo se ergue em volta | as portas ficam abertas e o sino velho lá dentro não para de zumbir | a última badalada, e o templo desaba em volta do sino que guardava | |
| Carapaçu | as pedras voltam para a torre e o inverno sai dela | a torre despeja frio, que escorre pelo casco e gela o chão | o próprio inverno o congela, e ele estilhaça | `concha`: a torre larga as ameias e o frio desce até o chão |
| Tecelão | a teia inteira pega fogo e volta para ele | os fios soltos das garras queimam enquanto ele anda | o boneco cujos fios arrebentam, e o fogo leva o pano | os fios-âncora se partem e queimam até ele (`anchor.gd`) |
| Arauto | o sino da mão contra o do peito, até soltar lasca; as cinco trombetas respondem e cospem labareda | as juntas cospem faísca, a ferrugem escorre e as trombetas engasgam brasa | a fornalha apaga, a ferrugem toma tudo e a armadura vazia cai peça por peça | `afinado`: o som sai redondo e as letras acendem inteiras no chão |
| Mãe-Lodo | o chão inteiro ferve com ela e estoura de dentro para fora | o lodo escorre dos braços e borbulha onde ela pisa | perde a forma e volta a ser poça | `seca`: vapor e cascas de barro |
| O Silêncio | (`ato`) desaba em tinta e se ergue de novo | a beira das asas queima em tinta: línguas pretas sobem dela e ficam para trás | o sino volta a soar; ele desaba no chão de asas abertas, e a claridade sai do peito e corre em raios até a ponta das asas e da cauda | `toque` e `rompe`: o sino reforjado arranca tiras do véu; os Sinos Mudos se partem (`anchor.gd`) |

**Som.** Cada um tem voz (sai antes de uns golpes, não de todos), vento antes da pancada, a pancada da sua matéria, fúria,
morte e passo. O chão treme no passo conforme a distância. Quem leva o golpe é jogado para o lado da pancada, e a câmera vai
junto.

## Ordem de trabalho

Eco primeiro, como padrão de qualidade. Depois Sentinela e Carapaçu, Tecelão e Arauto, Mãe-Lodo e Silêncio. Cada leva: animação
no Blender, efeito, foto e vídeo no palco (`tests/palco_colossos.tscn`), conta de dano (`tests/colosso_golpes.tscn`), coop.
