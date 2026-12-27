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
| `badalada` | roda 10,5 m com uma fresta de 60° | planta; dois punhos no chão | três arcos de bronze varrem tudo menos a fresta |
| `muralha` | linha atravessada 12 × 1,6 m | planta; empurra o chão com as palmas | fileira de pilares sobe do meio para as pontas e esfarela |
| `blocos` | três rodas em sequência | anda; arremesso de ombro | três blocos lavrados, um por vez |

## Carapaçu (torre na concha, gelo e casco)

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `martelo` | roda 2,6 m | anda; garra fechada desce como martelo | touceira de cristal brota da pancada; geada se espalha |
| `tesoura` | cone 36°, 9 m | anda; as duas garras abrem e fecham na frente | dois cortes que se cruzam e uma fila de lascas onde se encontram |
| `varredura` | cone 110°, 7 m | anda; arrasta a garra pelo chão | espinhos de gelo nascem atrás da garra, um depois do outro, pelo arco |
| `geada` | linha 16 m | planta; crava a garra até o cotovelo | fila de espinhos corre a 22 m/s, cada um maior, a ponta é um cristal gigante |
| `torre` | roda 7,5 m | planta; ergue o corpo nas patas e solta a torre no chão | flor de cristal em três anéis que abrem para fora |
| `blocos` | três rodas em triângulo | anda; a torre sacode | três pedras da torre, com gelo, em arco alto |

Concha: rachar solta pedaços de torre de verdade; juntar a nova faz os pedaços voltarem.

## Tecelão de Cinza (fio, brasa e agulha)

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `chicote` | linha 10 m | anda; um braço chicoteia por cima (furioso, volta com o outro) | fio de cinza com alma de brasa se desenrola rente ao chão e estala na ponta |
| `costura` | quatro rodas em ziguezague e a faixa entre elas | anda; os quatro braços picam em sequência, como agulha de costura | cada picada deixa um ponto de linha; no fim a costura puxa e rasga |
| `varrer` | anel em volta do corpo | anda; destorce o corpo | roda de fios esticados nos quatro fusos passa rente ao chão, vergada para trás |
| `teia` | roda 7 m | planta; enrola um nó e joga para o alto | rede de cinza cai aberta, aperta para o centro e pega fogo de fora para dentro |
| `fusos` | três rodas em triângulo e o meio | anda; solta os fusos das costas | três fusos cravam, os fios ligam um no outro e o triângulo queima |
| `invocar` | nenhum | planta; puxa quatro linhas da névoa | os Enfumados sobem do chão amarrados |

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

## Mãe-Lodo (lodo, raiz e bolha)

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `tapa` | roda 2,6 m | anda; palma aberta mole | coroa de lodo sobe em pontas e cai; poça fica |
| `abraco` | cone 70°, 8 m | anda; os dois braços fecham em concha | parede de lodo empurrada para a frente |
| `barrigada` | roda 7 m à frente | planta; sobe e se joga de barriga | anel de lodo grosso abre e volta |
| `cuspe` | três rodas | anda; o peito enche e a cabeça lança | três bolas de lodo em arco que deixam poça |
| `geiser` | três rodas por jogador, em sequência | planta; enfia os braços no chão | jorros sobem sob os pés |
| `onda` (fase 2) | linha 14 × 10 m | planta; ergue os braços | onda de lodo alta corre pelo chão |
| `dividir` | nenhum | anda | três bolhas incham no corpo e pulam |

## O Silêncio (o final: sombra, sino mudo, a única brasa)

Ideia: os outros acendem, ele apaga. Cada golpe tira luz e som antes de bater.

| Golpe | Aviso | Corpo | Efeito principal |
|---|---|---|---|
| `garras` | cone 90°, 7 m | anda; rasga de cima para baixo | quatro cortes de tinta negra com fio violeta |
| `manto` | anel em volta do corpo | anda; gira o manto | saia de sombra se abre em pinceladas |
| `maos` | roda 1,8 m por jogador | anda; fecha a mão devagar | mãos de sombra sobem do chão e fecham |
| `onda_muda` | roda 12,5 m | planta; leva o dedo ao rosto, abre os braços | luz e som somem, cúpula preta incha e estoura sem barulho |
| `lagrimas` | roda 2,6 m por jogador | anda; cabeça para cima | gotas negras caem com fio de tinta |
| `sopro` (ato 3) | linha 16 m | planta; inclina e sopra | jorro de tinta com rachadura violeta |
| `invocar` | nenhum | anda | rasgos no ar soltam os Enfumados |

## Ordem de trabalho

Eco primeiro, como padrão de qualidade. Depois Sentinela e Carapaçu, Tecelão e Arauto, Mãe-Lodo e Silêncio. Cada leva: animação
no Blender, efeito, foto e vídeo no palco (`tests/palco_colossos.tscn`), conta de dano (`tests/colosso_golpes.tscn`), coop.
