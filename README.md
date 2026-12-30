# Vaurel: The Last Bell

Jogo de sobrevivência coop (1 a 6 jogadores) sobre chapadas num mar de névoa. Feito em **Godot 4.6**.

## Protótipo 0.1 (fase 2 do plano)

- Uma chapada com o **Sino-Brasa** no centro, árvores e rochas.
- **Coleta:** bata em árvores (madeira) e rochas (pedra). Elas voltam a crescer depois de 65 s.
- **Combate:** os **Enfumados** sobem da névoa à noite e atacam você, as construções e o sino. Cada um derrubado vale 1 brasa.
- **Construção:** muro (4 madeira) bloqueia o caminho; torre-brasa (6 pedra + 2 brasa) atira sozinha.
- **Dia e noite:** dia de 75 s, noite de 55 s, ondas maiores a cada noite. Perto do sino, de dia, você se cura.
- **Primeiro colosso:** na noite 3 surge o **Carapaçu**. Derrube-o para vencer o protótipo. Se o sino apagar, você perde.

## Protótipo 0.2: crafting e ofícios

- **Ofícios:** ao começar você escolhe entre **Fundidor** (mais 25% de vida; Q solta uma onda de choque que fere e atordoa) e **Armadilheiro** (torres pela metade do custo; G monta armadilhas de espinhos; Q põe uma armadilha grátis). Dá para trocar no **Altar dos Ofícios**.
- **Forja:** troque material por armas (Machado de Pedra, Martelo-Brasa) e armaduras (Gibão de Casca, Couraça de Pedra). Armas melhores também coletam mais por golpe.
- **Sino-Brasa:** gaste pedra e brasa para subir o sino até o nível 3. No nível 3 ele solta um pulso que fere Enfumados por perto.

## Protótipo 0.3: mundo maior

- **Quatro chapadas de fora**, ligadas à vila por pontes com corrimão: Bosque Alto (madeira), Pedreira Rachada (pedra), Salinas (sal-cristal) e Ruína do Sino Velho (brasa).
- **Acampamentos:** cada chapada tem guardas que só perseguem quem chega perto e voltam para casa. Os que caem renascem ao amanhecer.
- **Baús:** um em cada chapada. Abra com E; eles se enchem de novo a cada amanhecer.
- **Sal-cristal:** terceiro material. Só quebra com ferramenta de pedra ou melhor. Faz a Lança de Sal-Cristal, o Manto de Sal e o nível 3 do sino.
- **Novos Enfumados:** rastejante (rápido e fraco), cuspidor (cospe brasa de longe) e bruto (lento e resistente). As ondas misturam os tipos conforme as noites passam.
- O dia agora dura 100 s.

## Protótipo 0.4: sensação de jogo

- **Sons gerados por código** (`scripts/fx.gd`): golpe, impacto, madeira, pedra, sal, morte, dano, estrondo do colosso, forja, baú, sino ao amanhecer e trompa da noite.
- **Partículas:** lascas ao coletar, faíscas ao acertar, fumaça e brasas quando um Enfumado cai, brasas subindo do sino e da forja.
- **Tremor de câmera** em golpes, dano, habilidade e na pancada do Carapaçu.
- **Textos flutuantes** com o material ou a brasa ganha. O personagem balança ao andar.

## Protótipo 0.5: menus e controle

- **Menu principal** (Novo jogo, Opções, Sair) com a vila ao fundo.
- **Pausa** com Esc ou Start: continuar, opções, reiniciar, voltar ao menu principal, sair.
- **Opções** salvas em disco: volume, tela cheia e tremor de câmera.
- **Controle de videogame:** analógico esquerdo move, A ataca, X usa forja/altar/sino/baú, Y habilidade, RB muro, LB torre, B armadilha, Start pausa.

## Protótipo 0.6: os seis ofícios do roteiro

| Ofício | Passiva | Habilidade (Q) |
| --- | --- | --- |
| Fundidor | +25% de vida | Onda de choque que fere e atordoa |
| Batedor | Anda 15% mais rápido | Funda no Enfumado à frente; marca o alvo (+50% de dano) |
| Curandeira-de-Sal | Recupera vida devagar | Círculo de sal que cura e empurra Enfumados |
| Armadilheiro | Torres pela metade, armadilhas (G) | Armadilha grátis |
| Andarilho | Anda 20% mais rápido | Corre sobre a névoa por 3 s |
| Sineiro | — | Sino de mão: +40% de dano para você e torres por perto |

## Protótipo 0.7: temporada completa

Uma temporada tem 20 noites (cerca de 3 horas). Cada colosso sobe numa noite fixa, a noite só acaba quando ele cai, e cada um tem um ponto fraco, como no roteiro:

| Noite | Colosso | Como vencer | Recompensa |
| --- | --- | --- | --- |
| 4 | Carapaçu | Quebrar a concha (absorve 75% do dano) para expor a carne | Fragmento + Armadura de Carapaça |
| 8 | O Tecelão de Cinza | Cortar os 3 fios-âncora na borda antes de atacar | Fragmento + gancho (avanço com Shift) |
| 12 | Mãe-Lodo | Usar fogo (torres, pulso do sino, Martelo-Brasa) para ela não se dividir; evitar a lama | Fragmento + resina (torres +50%) |
| 16 | Arauto de Ferrugem | O sino dele inverte os controles; afinar no Sino-Brasa (E) o deixa vulnerável | Último fragmento: o sino é reforjado |
| 20 | O Silêncio | Apaga as luzes e o som; tocar o sino reforjado 4 vezes (E) para poder feri-lo | Fim da temporada |

A névoa também sobe um pouco a cada noite.

## Protótipo 0.8: salvamento e Memórias

- **Salvamento automático a cada amanhecer** (`user://temporada.json`): dia, estoque, fragmentos, recompensas, sino, ofício, equipamento e construções. No menu principal aparece "Continuar temporada".
- **Memórias** (`user://conta.json`): ao fim de cada temporada, ganha ou perdida, você leva Memórias (noites sobrevividas + 5 por colosso + 20 pela vitória).
- **O que as Memórias liberam** (nunca poder bruto): Curandeira-de-Sal (10), cor Cobre (15), Andarilho (25), Névoa Densa (30), Sineiro (40), cor Cinza de Sino (50), Sino Frágil (60). Fundidor, Batedor e Armadilheiro começam liberados.
- **Modificadores** dão +50% de Memórias cada: Névoa Densa (+50% Enfumados) e Sino Frágil (sino com metade da vida).
- **Modo de teste** nas Opções libera tudo, para testar sem jogar várias temporadas.

## Protótipo 0.9: história

- **Mestra Ilda Ferroa**, a guardiã do sino, fica na vila. Ela apresenta a temporada e, a cada fragmento do sino recuperado, conta um pedaço do que aconteceu com Vaurel.
- **Caravana do Sal** (Tobias, o mercador de pernas de pau): chega de barca nos dias pares, desce no Cais do Sal e vai a pé até a vila. Entra pelo portão, dorme na vila e vai embora pelo mar na manhã seguinte. Faz trocas de material e oferece um contrato por visita.
- **A Voz do Poço**, nas ruínas do Sino Velho: fala por enigmas sobre o próximo colosso e dá uma bênção por dia (+25% de dano até o amanhecer).
- **Ordem do Pavio Apagado**: a partir da noite 6 surgem os Pavios, que ignoram a vila e vão direto apagar as torres por 15 segundos. As torres não os enxergam; quem tem que pará-los é você. Cada leva traz um Pavio a mais para cada duas torres de pé, no lugar de Enfumados comuns.
  Junto da segunda leva vêm também o Sabotador (chega escondido, sobe o muro e arranca a tranca do portão por dentro; um golpe o
  interrompe), o Abafador (no círculo dele as habilidades demoram mais para voltar) e o Portador de Cinza (cura e fortalece os outros).
- **A Irmã Calada**: na noite 19 a líder da Ordem vem para um duelo sem som nenhum. Vencida, ela faz uma proposta, e o grupo vota:
  tocar o sino ou calar o sino. A escolha muda a última noite e a cena final.

## Protótipo 0.10: modelos 3D

- **Modelos 3D de verdade** no lugar das formas simples. Eles vêm dos pacotes gratuitos da [Kenney](https://kenney.nl): Survival Kit, Nature Kit, Castle Kit e Animated Characters Protagonists, todos com licença CC0, que permite uso comercial sem dar crédito.
- **Personagens animados**: o jogador, a Mestra Ilda e o Tobias têm animações de parado, correr, atacar e cair.
- **Árvores e rochas variadas**: cada uma sorteia entre vários modelos.
- **Construções**: o muro virou uma paliçada de troncos e a torre-brasa virou uma torre de pedra. A forja ganhou bigorna, bancada e lenha; os baús viraram arcas.
- **Cenário**: tendas e fogueiras na vila, capim, flores e cogumelos nas chapadas, pedras na borda, colunas nas ruínas e árvores nas chapadas distantes.
- Os modelos ficam em `assets/modelos/`, com a licença de cada pacote junto. 

## Protótipo 0.11: monstros e colossos

- **Inimigos com modelos animados**: os monstros vêm do Quaternius (Cute Animated Monsters e Animated Monster Pack), com licença CC0. Os animais selvagens (carneiro, potro, javali, lhama, lobo) usam o Farm Animals Pack e o Animal Pack Vol.2 do Quaternius (CC0, do OpenGameArt).
- **Cinco terras separadas pelo mar** (scripts/relevo.gd, main.TERRAS): Terra do Sino (vila e Campina) e as ilhas do Bosque, das Cinzas, da Geleira e do Charco, no máximo dois biomas cada; só se atravessa de barca ou pela Pedra-Portal. A barca se chama pelo sino do cais; todos embarcam (com a montaria), andam pelo convés e o barqueiro leva em 9 a 15 segundos. Cada bioma tem um material próprio para as armaduras (Game.MATERIAIS_BIOMA).
- **Exploração** (scripts/exploracao.gd): em cada terra, sorteados por partida, 3 Pilares de Brasa (mostram no minimapa onde procurar as peças), 3 peças do artefato, o Portal do Guardião com 3 encaixes que leva à Arena do chefe da terra, 3 acampamentos de monstros e bandos de animais. Tudo volta ao amanhecer.
  - Enfumado é um fantasma.
  - Rastejante é um caranguejo.
  - Cuspidor é um ciclope.
  - Bruto é um yeti.
  - Pavio é uma caveira.
  - Lodinho é uma gosma.
  - Todos ganham um tom acinzentado de névoa.
- **Colossos**:
  - O Carapaçu é um caranguejo gigante, com a torre em ruínas como concha.
  - A Mãe-Lodo é uma gosma de lama.
  - O Tecelão de Cinza é uma criatura de tentáculos.
  - O Arauto de Ferrugem é um demônio que carrega o sino desafinado.
  - O Silêncio é um dragão escuro envolto em sombra.
- **Animações**: os monstros andam, ficam parados e atacam.
- `tests/galeria.tscn` tira fotos de todos os inimigos e colossos de dia, para conferir os modelos.

## Protótipo 0.74: esqueletos e animações feitos no Blender

Os modelos do Tripo vinham sem esqueleto e eram animados por um shader. Agora 31 deles têm rig e
animações de verdade, feitos no Blender pelos scripts de `tools/blender/`:

- **Colossos**: o Carapaçu anda de lado com as oito patas e golpeia com as pinças; o Eco-de-Pedra
  arranca e arremessa pedras e ruge antes da carga; a Sentinela e o Arauto badalam o sino com o
  corpo todo; a Mãe-Lodo bamboleia e se divide; o Tecelão tece com os quatro braços e invoca; o
  Silêncio flutua com o manto ondulando.
- **Inimigos**: brutos, pavio, guardião, cuspidor, capitão, escória e urso andam, golpeiam do seu
  jeito (marreta, soco, gancho, bote) e caem ao morrer. O Rastejante e o Escorpião de Sal-Gema
  andam com as patas em onda; o Asa-Fuligem bate as asas e dá rasantes; o Vulto ondula como
  fumaça; o Besouro-Raiz carrega o casco de raízes.
- **Fauna e montaria**: carneiro, potro, javali, lhama, lobo e o Brasalisco trotam em pares
  diagonais, pastam ou farejam parados, atacam (cabeçada, cuspe, mordida) e tombam de lado. Montado,
  o Brasalisco respira quando o cavaleiro para e acelera a passada conforme a velocidade.
- O jogo toca as animações do arquivo quando ele tem esqueleto (`inimigo_tripo.gd`): o golpe do
  ataque cai no fim do preparo, e os corpos ficam caídos um instante antes de afundar.
- Para refazer um modelo: com o Blender aberto, rode `construir.py` (os originais sem rig ficam fora
  do repositório). `tests/fotos_rig.tscn` fotografa cada animação dentro do jogo.

## Protótipo 0.73: visual estilizado (menos "low-poly de cor lisa")

`scripts/visual.gd` muda o visual com os mesmos modelos CC0, tudo feito em código:
- **Luz em faixas** (toon) e borda clara contra a luz em todos os materiais. Os pacotes vinham marcados como metal, o que escurecia tudo; agora o tom é ajustado na mão.
- **Pincelada** nas cores lisas: uma textura de ruído feita no jogo, projetada pelo mundo, dá variação de tom como pintura à mão.
- **Contorno** escuro fino nos personagens e monstros.
- **Luz e pós-processamento:** brilho nas brasas e luzes, oclusão de ambiente (no Forward+) e curva de cor com sombras lilás e luzes âmbar.
- **Mais miudezas no chão** (capim, flores, pedrinhas) pelos biomas e dentro da vila.
- **Opções > Visual estilizado:** desliga tudo isso, vale ao reiniciar o jogo.

Fotos de antes e depois: `tests/fotos_visual.tscn` (`-- <pasta> antes|depois`).

## Protótipo 0.72: níveis visíveis no Sino-Brasa e nos portões

- **Sino-Brasa:** no nível 2 ganha dois braseiros na frente. No nível 3 ganha estandartes de Vaurel nos lados e uma coroa de brasas girando sobre o telhado.
- **Portões:** no nível 2 ganham braseiros no alto dos pilares. No nível 3, o braseiro fica maior e aparecem estandartes dos dois lados. Isso vale além das cintas de ferro e das pontas que já existiam.
- As árvores derrubáveis da vila não nascem mais em cima da trilha, logo na saída do portão.
- Um golpe em modelo com textura agora volta ao brilho que ele tinha antes.
- `tools/limpar_modelo.gd` corta o fundo e tira o "metal" de modelos gerados por IA de imagem para 3D, para usar com modelos que vierem depois.

Fotos de cada nível: `tests/fotos_niveis.tscn` (`-- <pasta> antes|depois`).

## Protótipo 0.71: material da página da Steam

- `tests/steam_vitrine.tscn` gera 7 capturas de jogo em 1920x1080 e as cápsulas nos tamanhos da Steam:
  - capa 920x430, pequena 462x174, principal 1232x706 e vertical 748x896;
  - biblioteca: capa 600x900, cabeçalho 920x430, herói 3840x1240 (sem texto) e logo 1280x720 com fundo transparente.
  - Rode com xvfb em 1920x1080. A opção `--so-capsulas` refaz só as cápsulas.
- `tests/trailer_steam.tscn` é um trailer de cerca de 55 s gravado pelo Movie Maker da Godot, com imagem e som do jogo. Para 1920x1080, crie um `override.cfg` com `window/size/viewport_width=1920` e `viewport_height=1080` antes de gravar. Os comandos estão no topo do script.
- O material gerado fica fora do repositório, em `/mnt/project-files/steam/` (ver `LEIA.md` lá).

## Protótipo 0.70: Eco-de-Pedra, Vulto, Asa-Fuligem e Chuva de Brasas

- **Eco-de-Pedra**, colosso novo da Garganta dos Ecos (o cânion, que não tinha chefe), na **noite 10**. Ele arremessa pedregulhos em quem está por perto: um círculo escuro com borda vermelha marca onde cada um vai cair. De tempos em tempos para e puxa o ar para o **Rugido-Eco**: o chão escurece até onde a onda chega. Um golpe nas costas durante a carga interrompe o rugido e o deixa tonto e exposto (dano em dobro). Se ninguém interromper, a onda fere e atrasa todos dentro do círculo. Na fase 2 tudo vem mais rápido.
- O Eco-de-Pedra não guarda fragmento do Sino-Mãe. A recompensa é a **Pedra-Eco**: portões e muralha levam 30% menos dano. Ele tem página no bestiário, mascote raro (Ecozinho) e tema próprio ("Determined Pursuit", de Emma_MA, CC0). Também entra no rodízio do Modo Sem Fim.
- **Vulto** (a partir da noite 5): some numa nuvem de névoa e reaparece atrás de quem está caçando.
- **Asa-Fuligem** (a partir da noite 7): morcego de fuligem frágil que voa por cima da muralha e dos portões, direto em quem estiver perto ou no Sino.
- **Chuva de Brasas**, evento raro (7% das noites sem colosso, a partir da noite 4, nunca duas seguidas). Estrelas de brasa caem perto dos jogadores, com o círculo no chão antes de cair, e ferem gente e Enfumados. Cada estrela deixa um cristal que vale +4 brasa para quem passar por cima.
- No coop, o anfitrião decide onde tudo cai e quem pega o cristal. Os convidados veem os círculos, as quedas e os cristais.
- Fotos: `tests/fotos_variedade.tscn`.

## Protótipo 0.69: menu de teste do desenvolvedor

- **F1** abre o menu de teste durante a partida (também aparece na pausa). Ele só existe rodando pela Godot (build de depuração) ou com "Modo de teste" ligado em Opções. No coop só o anfitrião usa.
- Tempo: pular para o anoitecer ou o dia seguinte, escolher uma noite e ir direto para ela (com o colosso dela), acelerar o tempo (×1, ×2, ×4, ×8).
- Colossos e monstros: chamar qualquer colosso agora, derrotar o colosso vivo (cai com todas as recompensas, como numa luta), limpar os monstros.
- Material e equipamento: +200 de cada recurso, forja e curtume no máximo com relíquias liberadas, qualquer arma direto na mão, +3 pontos de talento, +500 Memórias e Lascas na conta.
- Truques: imortal (frio, calor e névoa também), Sino indestrutível, habilidades sem recarga, teleporte (vila, regiões, Fenda, perto do colosso), escolher o evento da vez, revelar o mapa inteiro.
- Fotos: `tests/fotos_teste.tscn`.

## Protótipo 0.68: modo foto

- **P** (ou "Modo foto" na pausa) abre o modo foto. O HUD e as placas somem e a câmera gira livre em volta do personagem: WASD ou o botão direito do mouse para girar, a roda ou R/F para aproximar.
- **T** troca o filtro (Natural, Viva, Sépia, Preto e branco, Brasa). **Y** liga o desfoque de fundo, que só aparece no renderizador Forward+, o padrão do jogo. **U** esconde o personagem. As teclas 5 a 8 fazem emotes.
- No jogo solo o mundo congela (C solta). No coop o mundo segue andando.
- **Enter** tira a foto sem o painel, com um clarão, e salva em `user://fotos/` (o caminho completo aparece no painel).
- Esc ou P saem e devolvem câmera, filtro e HUD. A tecla P pode ser trocada em Opções > Controles.
- Fotos: `tests/fotos_modo_foto.tscn`.

## Protótipo 0.67: ofícios Bardo e Caçador

- **Bardo** (20 Memórias), suporte do grupo. Passiva: quem anda a até 9 m dele bate 10% mais forte. Q, a Canção de Vaurel: por 10 s a canção segue o bardo, com uma roda lilás no chão e notas subindo. Quem está dentro corre 15% mais, leva 15% menos dano e recupera 3 de vida por segundo.
- **Caçador** (35 Memórias), armadilhas de caça. Passiva: +30% de dano em Enfumados presos ou tontos. Q arma um laço na frente dele (até 3; o mais velho se solta). O primeiro que pisa fica preso 3 s e marcado 6 s (+50% de dano). Os laços se juntam ao Armadilheiro e a quem atordoa.
- Combos novos: **Contraponto** (Fundidor ou Sineiro atordoa e o Bardo bate: x1,5 e cura 6 de quem está perto) e **Abate Certo** (a Curandeira prende no sal e o Caçador bate: x1,5). Esmagar e Sal na Ferida também valem com o laço.
- Os dois têm árvore de talentos (2 caminhos de 3 níveis) e manequim na Sala dos Ofícios.
- No coop, a canção e os laços valem para o grupo: o anfitrião calcula, e o convidado vê as notas, a roda e os laços. Os laços ficam no salvamento.
- Fotos: `tests/fotos_oficios.tscn`.

## Protótipo 0.66: minimapa com névoa de guerra

- O minimapa começa coberto de névoa, com só a vila à mostra. A névoa some num raio de 34 m em volta de cada jogador.
- No coop o grupo explora junto: cada tela revela por todos os jogadores que vê, e o anfitrião manda o mapa do grupo a cada 8 s.
- Ruínas, ninho do colosso e bichos selvagens só aparecem no mapa depois que alguém viu aquele lugar. O colosso, as marcas e os jogadores aparecem sempre.
- O mapa explorado vai junto do salvamento da temporada.
- Fotos: `tests/fotos_minimapa.tscn`.

## Protótipo 0.65: cenas de abertura e final

- **Abertura** (quando o sino toca o Dia 1): quatro tomadas com faixas de cinema. A câmera passa pelas chapadas e pela névoa, pelo Sino-Brasa e pela direção de um ninho, e termina no seu personagem.
- **Final** (quando o Silêncio cai): três tomadas, do sino até a vila em paz. Depois disso aparecem a mensagem de vitória e a oferta do Modo Sem Fim.
- Espaço, Enter ou Esc pulam a cena; o Esc não abre a pausa junto. Durante a cena, o HUD e as placas do mundo somem e o personagem fica parado.
- No coop, cada jogador vê a sua: o convidado vê a abertura quando o anfitrião toca o sino e o final quando a temporada é vencida.
- Nova opção: "Cenas de abertura e final: sim/não".
- Fotos: `tests/fotos_cenas.tscn`.

## Protótipo 0.64: coop por código de sala

- Quem hospeda recebe um código de 8 letras (ex.: `K7PA-4XQM`) em vez de um IP. Quem entra digita o código em "Entrar numa sala" (aceita minúsculas, com ou sem traço; o IP continua valendo).
- O código guarda o endereço do anfitrião e 8 bits de conferência, então uma letra errada é recusada na hora, sem tentar conectar. Não há servidor no meio: nada de conta, nada de custo.
- Ao hospedar, o jogo pede ao roteador para abrir a porta 24680 UDP sozinho (UPnP). Se o roteador aceitar, aparece o código "pela internet"; se não, aparece o motivo (UPnP desligado ou CGNAT da operadora) e o que fazer. O código "na mesma casa" funciona sempre na mesma rede.
- Ao fechar a sala ou sair do jogo, a porta é fechada no roteador.
- O teste de coop agora entra pelo código.

## Protótipo 0.63: salvar no meio da temporada

- A temporada agora salva o momento exato: hora do dia ou da noite, onde você está, o pedido do dia e, à noite, as levas que faltam, os Enfumados vivos e o colosso com a vida e o escudo que tinha.
- Salva sozinha a cada 90 s, e também ao fechar a janela do jogo.
- No menu de pausa: "Salvar e voltar ao menu principal". A opção antiga virou "Voltar ao menu principal sem salvar".
- Na tela principal, Continuar mostra "de onde parou" (ou "noite") quando o salvamento é do meio.
- Não salva no Desafio da Semana, na preparação nem como convidado do coop (quem guarda a partida é o anfitrião).

## Protótipo 0.62: tela principal

- **A primeira tela agora é um menu principal com o personagem em 3D** no centro da vila, com o mascote, e a câmera girando devagar.
- **Modos à esquerda:** continuar, nova temporada, dificuldade (troca ali mesmo), Desafio da Semana, hospedar ou entrar numa sala do coop, seu nome.
- **Conta à direita:** nome e título, renome, Memórias, Lascas de Sino, conquistas, mascote e recorde do Modo Sem Fim.
- **Abas embaixo:** Mascote, Loja, Aparência, Conquistas, Bestiário, Diário, Memórias e Opções. Ao fechar uma aba, a tela volta.
- **Sala do coop:** hospedando, a tela mostra a sala (quem entrou e o seu IP) e os convidados aparecem em 3D ao lado do seu personagem. "Começar temporada com a sala" leva todo mundo para o hub de preparação, como antes.

## Protótipo 0.61: mundo vivo

- **Moradores da vila** (Tia Odete, Bento Cardo, Lia Funda, Zeca Lenha, Rosa Sal e o pequeno Joca): andam entre a fogueira, as bancas e as tendas durante o dia, param um pouco e se recolhem ao entardecer. Somem à noite.
- **Falas:** quem passa perto ouve uma frase que combina com a hora (manhã, tarde, entardecer) e com o que acontece (noite de colosso chegando, portão caído).
- A rotina sai da hora do dia e da semente do mundo, então no coop todo mundo vê os moradores no mesmo lugar, sem tráfego de rede.
- **Luz conforme a hora:** manhã rosada com sol baixo e névoa mais densa, meio-dia claro, entardecer dourado com céu laranja. O sol anda pelo céu e as sombras giram.

## Protótipo 0.60: sensação de impacto

- **Números de dano** saltam do monstro a cada golpe (amarelos e maiores nos golpes fortes). Dá para desligar em Opções.
- **Faíscas** no ponto do acerto, saindo para longe de quem bateu, com um clarão curto.
- **Pausa no acerto:** a animação de quem bate e de quem apanha congela por um instante (não mexe no tempo do jogo, então vale no coop).
- **Tranco de câmera** (o zoom fecha e volta) e tremor mais forte no golpe carregado.
- **Reação dos monstros:** tombam para trás quando apanham, além do empurrão e do brilho que já havia.
- No coop, o convidado sente o próprio golpe na hora e vê a reação dos monstros quando a vida deles cai.

## Protótipo 0.59: efeitos sonoros

- **Sons gravados (CC0, OpenGameArt)** no lugar dos sintetizados: passos (terra e pedra, conforme o chão), golpes, acertos, madeira e pedra coletadas, estrondo, portão abrindo e apanhando, martelo do Ivo, cliques do menu.
- **Monstros têm voz:** grunhem quando avistam alguém e quando caem; Brutos, Cuspidores, Pavios e colossos soam diferentes. O Silêncio sussurra.
- **Sino:** o sino sintetizado ganhou uma camada de gongo grave.
- **Som de fundo** (`scripts/ambiente.gd`): vila de dia, pássaros no Bosque/Campina/Charco, vento lá fora (mais forte na Geleira, no Cânion, à noite e na nevasca), grilos à noite. As camadas sobem e descem devagar.
- Sons dos outros jogadores e dos monstros vêm da posição deles no mundo. Créditos em `assets/sons/CREDITOS.md`.

## Protótipo 0.58: chão pintado dos biomas

- **Cada bioma tem a sua textura de chão:** grama florida na vila e na campina, folhagem no Bosque, pedra rachada na Pedreira, sal rachado nas Salinas, terra laranja no Cânion, brasas no Campo de Cinzas (que brilham um pouco), gelo na Geleira e terra com brotos no Charco.
- As texturas se misturam suave na divisa entre biomas, e cada uma é lida em duas escalas para não aparecer a repetição.
- As trilhas viraram terra batida com textura.
- Shader em `scripts/chao.gdshader`; pesos por vértice em `scripts/chao.gd`. Créditos em `assets/texturas/chao/CREDITOS.md`.

## Protótipo 0.57: portões e mercadores na defesa

- **A muralha tem portões de verdade** (Bosque, Pedreira, Salinas e Ruína). Eles abrem sozinhos para quem é da vila e seguram os Enfumados.
- **Os monstros só batem nos portões e nas torres.** Muros e trechos da muralha não são mais alvo: eles servem para guiar os monstros até os portões. Quem está fora contorna a muralha até o portão mais perto.
- Os portões têm mais vida que os trechos (480 / 850 / 1300), sobem de nível com a muralha e são consertados no mesmo menu.
- **Quando um portão cai,** Ivo, Nena e os moradores resgatados pegam as armas: saem da banca, batem nos monstros que entram na vila e voltam ao lugar quando o portão é consertado e a vila fica limpa. O dano do Ivo e da Nena cresce com o nível da oficina.
- Tudo aparece igual para os convidados no coop.

## Protótipo 0.56: passivas e habilidades das armas

- **Toda arma tem uma passiva.** As comuns e raras têm passivas leves (golpe mais rápido, chance de atordoar, queimadura, lentidão). As lendárias têm passivas mais fortes.
- **Lendárias com duas habilidades:** **Especial** (C, com recarga) e **Suprema** (Tab, gasta a Fúria, que enche a cada golpe). Algumas são de dano, outras de suporte:
  - Lâmina do Sino (dano): Corte do Sino / Sino Rachado.
  - Tenaz do Carapaçu (suporte): Casco Partilhado / Muralha de Carapaça.
  - Malho da Mãe-Lodo (dano): Afundar / Maré de Lodo.
  - Fuso de Cinza (suporte): Fio Curador / Tear da Vida (levanta aliados caídos).
  - Badalo do Arauto (suporte): Toque de Coragem / Dobre do Arauto.
- **Nova lendária: Maça da Fonte Morna** (suporte, forja nível 3). A cada 4 golpes, conjura uma fonte que cura o grupo por 5 s. Especial: Chuva Morna (cura e limpa lentidão e confusão). Suprema: Nascente (fonte grande que cura e protege por 10 s).
- O HUD mostra a recarga da Especial e a Fúria da Suprema. A forja do Ivo mostra a passiva, as duas habilidades e o tipo de cada arma.
- Efeitos visuais feitos no próprio Godot (partículas, luz e anéis). Tudo funciona no coop.
- Controle: direcional direita = Especial, esquerda = Suprema.

## Protótipo 0.55: acessibilidade e controle

- **Teclas remapeáveis:** Opções → **Controles e teclas**. Escolha a ação e aperte a tecla nova (Esc cancela). Se outra ação usava a tecla, as duas trocam. Há um botão para voltar ao padrão. Fica salvo.
- **Controle (gamepad):** toda ação tem o seu botão (tabela em [Controles](#controles)); com LB ou RB segurado, os outros ganham uma segunda ação. Nos menus, o direcional anda, o A escolhe, o B fecha e LB e RB trocam de aba.
- Os avisos e a lista de controles (H) mostram a **tecla de verdade**: a trocada ou o botão do controle, se é ele que está em uso.
- **Tamanho do texto e da interface:** 100%, 115%, 130% ou 150% (Opções).

## Protótipo 0.54: Loja de Vaurel e cosméticos

- **Lascas de Sino:** toda temporada rende Lascas para a conta de cada jogador, no coop também (5 + 1 por noite + 5 por colosso, +20 na vitória).
- **Loja de Vaurel** (menu principal): 7 capas e 5 pinturas de arma. As melhores pedem um título de renome (Guardião da Vila, Sineiro de Vaurel, Lenda da Névoa). Só enfeite, sem poder e sem dinheiro real.
- O que você compra já veste. Dá para trocar no Espelho d'Água, nas abas **Capa** e **Pintura da arma**.
- No coop, todos veem a capa e a pintura de cada um.

## Protótipo 0.53: conquistas e títulos

- **13 conquistas na conta**, valendo para todas as temporadas. Exemplos: chegar à noite 10, vencer sem cair, ver 3 colossos caírem, derrubar 150 inimigos, levantar 5 aliados, jogar 10 temporadas, ganhar um mascote, chegar à noite 25 no Modo Sem Fim.
- **Cada conquista libera um título** ("Intocável", "Anjo do Sino", "Quebra-Colossos"...). Escolha no menu principal, em **Conquistas e títulos**.
- O título aparece **no quadro do lobby** e **em cima do personagem** no coop.
- Quase todas são conferidas pelo diário no fim da temporada: cada jogador confere as próprias, na própria conta.

## Protótipo 0.52: diário da temporada

- O jogo anota o que cada um fez na temporada: **dano**, **abates**, **coleta**, **obras**, **aliados levantados** e **quedas**.
- No fim da temporada (vitória, derrota ou fim do Modo Sem Fim) o **Diário da Temporada** abre para todos. No coop ele mostra os destaques: mais dano, mais Enfumados derrubados, mais material coletado, mais construções e mais aliados levantados.
- O último diário fica na conta: menu principal → **Diário da última temporada**.

## Protótipo 0.51: levantar aliado no coop

- **Caído no coop:** quem cai espera 15 s para voltar no Sino-Brasa (no solo continuam 8 s).
- **Levantar:** chegue perto de um aliado caído e **segure E** por 2 s. Ele levanta ali mesmo, com metade da vida, sem precisar andar de volta. O aviso mostra a barra ("Levantando Fulano... 60%").
- Quem decide é o anfitrião; cada aliado levantado conta para o diário da temporada.

## Protótipo 0.50: mascotes dos colossos

- Quando um colosso cai, **cada jogador** tem uma chance muito baixa (3%; 1,5% no Silêncio) de ganhar a versão mascote dele:
  - Carapacinho (Carapaçu), Tecelãozinho (Tecelão de Cinza), Lodinha (Mãe-Lodo), Badalinho (Arauto de Ferrugem) e Silencinho (O Silêncio).
- O mascote fica **na conta** e acompanha o jogador em todas as temporadas seguintes, já desde a preparação. É só enfeite: não luta e não dá bônus.
- No menu principal, **"Mascotes"** mostra os que você já tem (e "???" nos que faltam) e deixa escolher qual levar, ou nenhum.
- No coop, o anfitrião sorteia para cada jogador e avisa o sortudo; cada um guarda o mascote na própria conta, e todos veem os mascotes uns dos outros.

## Protótipo 0.49: lobby da preparação e Sala dos Ofícios

- Antes do Dia 1 a vila vira **lobby**:
  - **Sala dos Ofícios**: um manequim de cada ofício em volta do Altar, na cor do ofício. E no manequim mostra o papel, a habilidade, a vida e a velocidade, e deixa escolher na hora.
  - **Boneco de treino** ao lado: aguenta os golpes e a habilidade (Q), mostra o dano de cada golpe e nunca cai.
  - **Quadro do lobby** (coop): à direita da tela, quem está na partida, com nome, ofício e se já está pronto.
  - Os convidados marcam **"Estou pronto!"** no Sino-Brasa; o anfitrião vê quantos estão prontos antes de tocar (dá para começar mesmo assim).
- **Seu nome**: no menu principal ("Seu nome no coop"). Ele fica na conta e aparece em cima do personagem para os outros jogadores.
- A Sala e o boneco somem quando a temporada começa. O Quadro de Pedidos mudou para perto do Ivo, para dar espaço à Sala.

## Protótipo 0.48: obras que evoluem

- O menu da **Muralha da vila** agora melhora também as torres e as produtoras, todas de uma vez:
  - **Torres-brasa**: Torre de pedra (nível 2, depois do 1º colosso: +50% de dano, +70% de vida, alcance maior) e Torre brasa-viva (nível 3, depois do 2º colosso: dano dobrado, vida 2,4×, alcance 30% maior e queima mais longa). Cada nível muda a torre: anel de pedra e bandeirinha, depois estandarte, fagulhas e chama maior.
  - **Serraria e Pedreira**: Bancada de mestre (90 madeira e 90 pedra) rende 5 a cada 32 s em vez de 3 a cada 40 s.
- Os **muros que os jogadores erguem** ficam mais fortes junto com a muralha da vila (×1,6 e ×2,3 de vida), com base de pedra e depois friso de brasa.
- É aqui que a madeira e a pedra que sobram das produtoras viram defesa. No coop, os níveis vão para todos e ficam no salvamento.

## Protótipo 0.47: ruínas da Geleira e do Campo de Cinzas

- Duas ruínas no fundo dos biomas de clima, ao lado do Poço de Névoa de cada ninho. Só dá para explorar com o traje certo (lá o frio/calor tira até 14 de vida por segundo):
  - **Santuário de Gelo**, na Geleira do Vento, com 3 Lumes de Gelo-Azul;
  - **Forja Soterrada**, no Campo de Cinzas, com 3 Foles da Forja.
- Acender o primeiro lume (E) acorda 4 guardiões mais fortes que o normal e começa a contagem: 30 s para acender os 3. Se o tempo acabar, eles se apagam.
- Com os 3 acesos e os guardiões no chão, abre o **Relicário**: 18 de brasa, 10 de sal e uma arma rara que o grupo ainda não tem (ou mais 10 de brasa). Cada ruína paga uma vez por temporada.
- As ruínas aparecem no minimapa como quadradinhos azul e laranja. No coop, o estado vai para todos.

## Protótipo 0.46: pedidos dos moradores

- **Quadro de Pedidos** na vila, perto da forja do Ivo (marcado no minimapa). A cada amanhecer, do dia 2 em diante, alguém da vila prega um pedido que vale até o próximo amanhecer:
  - **Entrega**: trazer madeira, pedra, sal ou peixe até o quadro (E para entregar);
  - **Caça**: derrotar uma quantidade de Enfumados (conta sozinho, o HUD mostra o andamento);
  - **Tocha**: levar a tocha até uma região do mapa, que pisca no minimapa (fora dos biomas de frio e calor).
- Quem pede: Ivo, Nena, Mestra Ilda, Pipa e os moradores resgatados que já se mudaram para a vila.
- A recompensa é brasa e um material, e cresce com os dias. No coop o pedido é do grupo: qualquer um pode cumprir.

## Protótipo 0.45: tempo que muda

- Do dia 2 em diante, 40% dos dias amanhecem com um **tempo**, que vale até o próximo amanhecer (nunca o mesmo duas vezes seguidas):
  - **Neblina Densa** (desde o dia 2): quase não se vê nada, mas os Enfumados também enxergam pouco de dia, dá para passar perto sem ser notado.
  - **Nevasca** (desde o dia 3): neve caindo, todos andam 15% mais devagar e, fora da muralha, sem o Traje de Geada, perde 1,5 de vida por segundo.
  - **Chuva de Cinzas** (desde o dia 6): cinza quente caindo e céu alaranjado; fora da muralha, sem o Traje de Brasa, perde 1,5 de vida por segundo, mas cada Enfumado deixa +1 brasa.
- Dentro da muralha da vila todo mundo fica abrigado. Dentro da Geleira e do Campo de Cinzas vale o clima do bioma, que é mais forte.
- O HUD mostra o tempo do dia; os convidados do coop recebem o mesmo tempo do anfitrião, e o tempo vai no salvamento.

## Protótipo 0.44: noites em levas

- A noite agora vem em **4 levas** (eram 3): a primeira (35% dos inimigos) chega ao anoitecer, a segunda (27%) a um quarto da noite, a terceira (22%) na metade e a última (16%) faltando 50 s para o amanhecer. Cada leva nova toca um aviso para todos. Nas noites sem colosso vêm 30% mais inimigos do que na época das 3 levas.
- A partir da noite 3, nas noites sem colosso, a última leva traz o **Bruto Brasa-Negra**: um Bruto maior, com brasa por dentro, 520 de vida, golpe forte e 10 de brasa ao cair. Ele ganhou página no bestiário.
- Nas noites de colosso as levas continuam chegando enquanto ele estiver de pé.

## Protótipo 0.43: temporada de cerca de 3 horas

- **Dia de 6 min e noite de 3 min** desde 29/12/2026, para dar tempo de explorar (antes 4 min e 1 min 30 s). Um ciclo leva 9 min, e as 20 noites somam 3 h, mais o que as lutas dos colossos passarem da noite.
- A Fenda na névoa fica aberta por 4 min 15 s (antes 2 min 50 s), acompanhando o dia mais longo.
- O que rende ou volta sozinho (Serraria e Pedreira, árvores, rochas, bichos) ficou mais lento na mesma proporção: por dia, a vila ganha o mesmo de antes. As refeições duram o dobro, para continuar cobrindo uma noite. O desafio "Dias Curtos" continua cortando 30% do dia (4 min 12 s).

## Protótipo 0.42: balanceamento e progressão

A temporada agora avança em fases, e cada colosso abre a próxima.

| Quando | O que abre |
| --- | --- |
| Dias 1 a 4 | Só armas comuns (dano 20 a 38). Geleira e Campo de Cinzas ferem demais para explorar. |
| Depois do 1º colosso (Carapaçu, noite 4) | Forja do Ivo nível 2 (armas raras, dano 44 a 48) e curtume da Nena nível 2. As escamas do Carapaçu viram o Traje de Geada e abrem a Geleira. |
| Depois do 2º colosso (Tecelão, noite 8) | Os fios do Tecelão viram o Traje de Brasa e abrem o Campo de Cinzas. Tear da Nena nível 3. |
| Depois do 3º colosso (Mãe-Lodo, noite 12) | Forja do Ivo nível 3: as lendárias (dano 54 a 64). |

- **Armas comuns mais fracas.** Machado de Pedra 28, Lança de Sal 34 e Martelo-Brasa 38, abaixo das raras.
- **Relíquias.** Os colossos deixam a relíquia da lendária. Antes da forja nível 3 ela fica guardada com o Ivo, e na forja nível 3 ele a forja de graça.
- **Ordem dos colossos.** O Tecelão passou para a noite 8 e a Mãe-Lodo para a noite 12, para o calor abrir no meio da temporada.
- **Frio e calor.** Sem o traje, tiram 6 de vida por segundo na borda do bioma e até 14 no meio, e ninguém se cura lá dentro.
- **Noites mais duras.** Os Enfumados ganham +5% de vida e de dano por noite (+95% na noite 20). Isso soma com a dificuldade escolhida.
- No Modo Sem Fim tudo já fica liberado.

## Protótipo 0.41: Serraria e Pedreira

- **Duas construções que produzem sozinhas.** Desde 23/12 têm lugar fixo na vila (uma de cada lado do poço) e começam paradas: chegue perto e aperte E para ativar com materiais. Ficam trancadas até o Sino-Brasa subir de nível.
  - **Serraria**: custa 60 de madeira e 8 de pedra, libera no Sino nível 2 e rende 3 de madeira a cada 40 s.
  - **Pedreira**: custa 60 de pedra e 12 de madeira, libera no Sino nível 3 e rende 3 de pedra a cada 40 s.
  - É uma de cada por vila. Partidas salvas com as antigas em outro ponto: elas vão para o lugar fixo, e a repetida volta em materiais para o Baú da Vila.
- Produzem durante o dia e a noite da partida, mas não no hub de preparação. Cada entrega aparece como número flutuante (+3 madeira, +3 pedra).
- O menu do Sino avisa o que o próximo nível libera, e o aviso de melhoria diz o que já dá para ativar.
- No coop só o anfitrião produz, e o estoque é o da vila, igual para todos.

## Protótipo 0.40: arte da interface

- **A interface usa a arte pintada que o Jovanildo gerou.** São painéis de pedra escura com bordas de cobre, botões com estado normal, aceso e pressionado, uma barra de rolagem de cobre, um botão de fechar (X) nos menus, ícones de itens, as barras do HUD com coração e sino, e o emblema do dia.
  - Os originais ficam em `assets/interface/originais/`.
  - O script `tools/recortar_interface.py` recorta as peças, tira o fundo preto e reduz cada uma ao tamanho de uso. Os painéis e botões viram 9-slice (`StyleBoxTexture`) em `scripts/tema.gd`. Se faltar uma peça, o jogo volta para a caixa desenhada em código.
- **HUD**:
  - o cartão de cima tem o emblema do dia, que fica azulado à noite;
  - a vida aparece na barra do coração e o Sino-Brasa na barra do sino;
  - o estoque mostra os ícones de madeira, pedra, sal, brasa, peixe, escama de geada e fio de brasa.
- **Menus**: as opções das lojas ganham ícones:
  - armas e trajes no Ivo;
  - armaduras na Nena;
  - trocas do Tobias e da Dona Fia;
  - receitas da Fogueira;
  - melhoria do sino.
- **Tela de conversa com NPC**. Tem o retrato na moldura redonda, o nome na plaquinha, a fala no quadro do meio e as opções na coluna da direita, que rola. Ao passar o mouse ou focar uma opção, o detalhe dela (preço, efeito) aparece embaixo da fala.
  - O **Ivo** já tem o retrato.
  - Nena, Tobias, Ilda, Pipa, a Voz do Poço, os vigias e os resgatados usam a mesma moldura, com a inicial do nome no lugar do retrato, até a arte deles chegar. Os prompts para gerar essa arte estão em `/mnt/project-files/arte-interface/prompts-conversa-npc.md`.
- Fotos de antes e depois: `tests/fotos_interface.tscn`.

## Protótipo 0.39: frio e calor

- **A Geleira do Vento gela e o Campo de Cinzas queima.** Quem fica nesses biomas sem o traje certo perde 4 de vida por segundo. Na primeira vez aparece um aviso, e enquanto você estiver lá uma etiqueta no HUD mostra "Frio" ou "Calor".
- **Os colossos dos elementos deixam o material do traje**, 2 por jogador na partida:
  - o **Carapaçu**, agora com a concha coberta de geada, sobe sempre da Geleira e deixa **Escamas de Geada**;
  - o **Tecelão de Cinza** sobe sempre do Campo de Cinzas e deixa **Fios de Brasa**.
- **Os trajes são sempre forjados pelo Ivo**, com o material do colosso e recursos comuns:
  - **Traje de Geada**: 2 escamas de geada, 10 madeira e 6 sal. Protege do frio.
  - **Traje de Brasa**: 2 fios de brasa, 10 pedra e 6 sal. Protege do calor.
  
  O traje forjado já vem vestido. No Ivo dá para trocar entre os que você já tem ou tirar o traje. O traje vestido aparece no canto da habilidade.
- Cada jogador tem os próprios trajes: tudo vai no salvamento e na sincronização do coop. O bestiário e as dicas da Pipa falam dos trajes.

## Protótipo 0.38: mapa contínuo com biomas

- **Uma terra só, sem ilhas nem pontes.** O mapa agora é um disco grande e contínuo de uns 530 m de largura, com a vila no meio. Ele acaba em penhascos sobre a Névoa Funda.
- **Oito biomas em volta da vila**, um em cada área e ninho, cada um com cor de chão e cenário próprios:
  - Bosque Alto: pinheiros densos;
  - Pedreira Rachada: rochas altas;
  - Salinas: chão branco de sal;
  - Ruína do Sino Velho: campina com colunas;
  - Garganta dos Ecos: cânion de pedra avermelhada;
  - Campo de Cinzas: cinza escura, árvores mortas e brasas no chão;
  - Geleira do Vento (antigo Mirante do Vento): neve e pinheiros gelados;
  - Charco do Lodo (antiga Lagoa Seca): árvores escuras, cogumelos e poças com vitórias-régias.
  
  Os biomas se misturam suavemente nas fronteiras.
- **Trilhas de terra** saem dos quatro portões da muralha até cada área, e de cada área até o seu ninho. A Caravana e os colossos vêm por elas.
- **Lagos**: um ao sul da vila e um em cada área, com um ponto de pesca na margem. Não dá para entrar nem construir na água.
- **Poço de Névoa** no meio de cada ninho, cercado de rochas: é dali que o colosso sobe.
- As **ondas** sobem da névoa num anel em volta da vila, a uns 50 m do sino.
- O **minimapa** mostra as cores dos biomas, as trilhas, os lagos, o ninho do colosso da noite e a parte já engolida pela névoa.
- A **Névoa que Sobe** começa na beira do mapa, a 270 m, e fecha 7 m por noite como antes.
- **Desempenho**: árvores e rochas do cenário usam MultiMesh. Só as grandes têm colisão.
- Fotos do mapa: `tests/fotos_mapa.tscn`.

## Protótipo 0.37: interface nova

- **Tema de Vaurel** em todos os menus: painel de carvão com borda de brasa, título com filete aceso, botões com borda que acende ao passar o mouse ou com as setas, e itens bloqueados apagados. Listas longas (forja, bestiário, talentos) rolam dentro do painel.
- **HUD mais limpo.** Só o essencial fica na tela:
  - em cima, à esquerda, um cartão com dia ou noite e o tempo, barras de vida e do Sino-Brasa, e os 4 fragmentos;
  - logo abaixo, etiquetas pequenas só do que está acontecendo agora (evento, Fenda, Caravana, banquete, pontos de talento, Desafio);
  - embaixo, à esquerda, a habilidade (Q) e o ofício; embaixo, à direita, o estoque com cores (peixe e enguia só quando houver);
  - o colosso aparece numa faixa no alto, e o que o E faz aqui e os avisos curtos ficam em pílulas no meio, embaixo.
- A lista de controles fica escondida: **H** mostra e esconde.
- **Nomes no mundo só por perto.** As placas (Forja, Altar, NPCs, baús…) aparecem quando você chega a uns 7 m e somem de longe. Nas Opções, "Nomes no mundo: sempre" volta ao jeito antigo. Nomes de jogadores, emotes, marcas e fios-âncora continuam sempre visíveis.

## Protótipo 0.36: diário de bestiário

- Cada inimigo derrotado conta no **Bestiário**, que fica na conta e vale de uma temporada para outra.
- A primeira derrota de cada tipo abre a página, com o **lore** daquele inimigo. Depois de algumas derrotas aparece a **dica** de como enfrentá-lo: 6 a 8 para os comuns e 2 para o Guardião da Fenda e os colossos.
- São 12 páginas: os 6 Enfumados comuns, o Guardião da Fenda e os 5 colossos.
- Abre com **L**, pela pausa ou pelo menu principal. Um aviso curto diz quando uma página ou dica nova foi liberada.
- No coop, o anfitrião avisa cada convidado de cada inimigo que cai, e todo o grupo aprende junto, cada um na própria conta.

## Protótipo 0.35: Modo Sem Fim

- Depois de calar o Silêncio, um menu oferece **Seguir no Modo Sem Fim** ou começar uma nova temporada.
- No Sem Fim as noites continuam depois da 20. A cada noite os inimigos têm **+12% de vida e +6% de dano**, e as ondas crescem.
- A cada 3 noites (23, 26, 29…) sobe um colosso, em rodízio: Carapaçu, Tecelão, Mãe-Lodo e Arauto. Cada um derrubado dá brasa, 1 ponto de talento e uma nova votação de bênção.
- Quando o Sino-Brasa se apaga, você leva mais Memórias (2 por noite depois da 20 e 5 por colosso) e a conta guarda o **recorde** de noites. O recorde aparece na próxima vitória.
- O progresso no Sem Fim é salvo junto com a temporada. No coop, o anfitrião decide seguir, e o grupo todo continua junto.

## Protótipo 0.34: perdidos na névoa que se mudam para a vila

- Em alguns amanheceres (a partir do dia 2), alguém aparece **perdido numa chapada de fora**, cercado de Enfumados. Um aviso diz em qual chapada, e o ponto pisca no minimapa.
- Derrube os inimigos em volta e aperte **E** para resgatar. Se a noite chegar antes, a névoa leva a pessoa de volta, e ela pode aparecer outro dia.
- Quem é resgatado **se muda para a vila** para sempre (fica na conta) e ajuda todo mundo:

| Pessoa | Na vila |
| --- | --- |
| Dona Fia Balança, trocadora | banca de trocas: madeira, pedra, sal-cristal e brasa, uma coisa pela outra |
| Quim Roldana, torreiro | torres-brasa dão +20% de dano |
| Tito Sola, sapateiro | +6% de velocidade para todos |
| Bia Erva-Doce, herbanária | +10% de vida máxima para todos |

- No coop, o anfitrião sorteia e confere o resgate, e qualquer jogador pode resgatar. Quem se mudou fica na conta do anfitrião e vale para o grupo todo.

## Protótipo 0.33: árvore de talentos por ofício

- Cada jogador ganha **1 ponto de talento** a cada amanhecer e a cada colosso derrubado. Os pontos livres aparecem no topo da tela.
- No **Altar dos Ofícios**, a opção "Talentos de ‹ofício›" abre a árvore do ofício atual. Cada ofício tem **2 caminhos de 3 níveis**. Ao aprender o primeiro nível de um caminho, o outro fecha.
- Os níveis custam 1, 2 e 3 pontos (6 para completar um caminho). Cada ofício guarda a própria árvore, então dá para montar mais de um ao longo da temporada.
- "Esquecer os talentos" devolve todos os pontos daquele ofício, e aí você pode trocar de caminho.
- Os talentos valem a temporada inteira e são salvos junto com ela.

| Ofício | Caminho A | Caminho B |
| --- | --- | --- |
| Fundidor | Muralha Viva (vida e defesa) | Martelo Rubro (dano e onda de choque mais rápida) |
| Batedor | Olho de Falcão (dano e funda mais rápida) | Pés Ligeiros (velocidade, coleta e vida) |
| Curandeira-de-Sal | Sal Bento (círculo mais rápido, vida e defesa) | Sal Ardente (dano e coleta) |
| Andarilho | Passo de Névoa (velocidade e corrida mais rápida) | Batedor de Trilhas (coleta, vida e dano) |
| Sineiro | Badalo Longo (sino mais rápido e vida) | Sino de Guerra (dano e defesa) |
| Armadilheiro | Mãos de Mola (armadilha mais rápida e coleta) | Caçador de Bruma (dano, vida e velocidade) |

- No coop, o anfitrião dá os pontos para todos, o convidado escolhe no Altar pelo menu que chega do anfitrião, e os talentos de cada um aparecem para todos.

## Protótipo 0.32: casas, móveis e baú pessoal

> **Desligado por enquanto.** A Prancheta de Obras não aparece e não dá para erguer casa, pôr móveis nem abrir o baú pessoal. O que já estava na conta fica guardado. Para religar, troque `ATIVO` para `true` em `scripts/casas.gd`.

- **Prancheta de Obras** (na vila, perto da Pipa): escolha a casa e posicione com o corpo. Ela aparece à sua frente, verde quando o lugar serve e vermelha quando não serve; E confirma e Esc cancela.
- As casas ficam no **Terreno das Casas**, entre a muralha e a beira da vila, longe das pontes, dos caminhos e da casa dos outros.

| Casa | Custo |
| --- | --- |
| Barraca de Lona | 10 madeira |
| Cabana de Tábuas | 20 madeira, 8 pedra |
| Torreta de Pedra | 22 pedra, 6 sal-cristal, 6 brasa |

- **Móveis** (E na sua casa): cama, barril, caixote, bancada com bigorna, vaso de flores, fogareiro e estandarte, até 10. Cada móvel dá +2% de vida máxima ao dono, e a cama vira o ponto de volta quando você cai. Dá para recolher o último (o material volta).
- Mudar a casa de lugar é grátis e os móveis vão junto. Trocar de modelo custa o novo.
- **Baú pessoal**, na frente da casa: guarda até 60 de material do estoque da vila, de uma temporada para outra.
- A casa, os móveis e o baú ficam na conta de cada jogador. No coop, o convidado traz a casa dele ao entrar; o anfitrião confere o lugar, cobra e mostra para todos.

## Protótipo 0.31: emotes e marcas no mapa

Para o grupo se entender no coop sem voz:

- **1 a 4:** balão sobre o personagem: "Aqui!", "Socorro!", "Vamos!", "Valeu!". No controle, segure RB e use o direcional.
- **N ou botão do meio do mouse:** marca o chão onde está o cursor, até 60 m. No controle, use o direcional para cima, e a marca cai à frente do personagem.
- A marca mostra quem marcou e dura 7 s. Se houver Enfumado a menos de 7 m, ela vira "Perigo!" em vermelho. Senão, fica "Venham aqui!" em amarelo.
- As marcas também piscam no minimapa.
- No coop, quem pede manda para o anfitrião, que repassa para todos.

## Protótipo 0.30: Desafio da Semana

No menu principal: **Desafio da Semana**. No coop, o anfitrião começa pelo menu da partida coop.

- A semana (ISO, por exemplo 2026-S49) decide a semente do mapa e duas regras especiais. Todo mundo que joga naquela semana pega o mesmo mapa e as mesmas regras.
- O desafio é sempre em Chama Firme, sem modificadores das Memórias e sem salvamento (é numa sentada só).
- Regras possíveis:

| Regra | Efeito |
| --- | --- |
| Dias Curtos | o dia dura 30% menos |
| Sem Muros | não dá para erguer muros (torres e armadilhas valem) |
| Névoa Apressada | a névoa sobe o dobro a cada noite |
| Enfumados Duros | Enfumados com +40% de vida |
| Sino Trincado | o Sino-Brasa tem metade da vida |
| Colheita Magra | cada golpe de coleta rende metade (mínimo 1) |

- Pontos: 100 por noite, 400 por colosso e 1500 pela vitória. Vencendo, até mais 500 pela vida que sobrou no sino.
- **Placar local:** as 10 melhores tentativas de cada semana ficam na conta deste computador, com data e se foi solo ou em grupo. Não há servidor; no coop, cada jogador guarda o resultado do grupo no próprio placar.
- "Nova temporada" depois de um desafio volta para uma temporada normal, num mapa novo.

## Protótipo 0.29: pesca e culinária

**Pesca:** há um Ponto de Pesca na beira de cada chapada de fora e um ao sul da vila, fora da muralha.

- E lança a linha no mar de névoa. Quando a boia afunda ("FISGOU!"), aperte E de novo em até 1 s.
- Puxar cedo espanta o peixe, e demorar deixa ele escapar.
- Vem uma Sardela-da-Névoa (peixe) ou, com 20% de chance, uma Enguia-Brasa (enguia). Os dois vão para o estoque da vila.

**Culinária:** na Fogueira da Vila, o peixe vira banquete para todo o grupo. Uma refeição nova substitui a anterior.

| Receita | Ingredientes | Efeito | Tempo |
| --- | --- | --- | --- |
| Caldo de Névoa | 2 peixe, 2 madeira | recupera 3 de vida por segundo | 180 s |
| Espeto Salgado | 2 peixe, 2 sal-cristal | +20% de dano | 180 s |
| Torta de Enguia-Brasa | 1 enguia, 1 peixe, 2 brasa | +25% de vida máxima e +15% de velocidade | 240 s |

No coop, cada um pesca no próprio computador e o peixe vai para o estoque comum. O banquete vale para todos.

## Protótipo 0.28: masmorras na névoa

A partir do dia 2, cada amanhecer tem 55% de chance de abrir uma **Fenda na Névoa** numa chapada de fora (o minimapa mostra um ponto roxo e o HUD conta o tempo).

- A Fenda fica aberta por 110 s, ou até anoitecer. Quem estiver dentro quando ela fecha é cuspido de volta para a chapada.
- Lá embaixo há uma caverna curta, iluminada por cristais, com quatro servos e o **Guardião da Fenda** (chefe menor, 650 de vida).
- Derrotados todos, aparece o **Baú Raro da Fenda**: 10 brasa, 8 sal-cristal, 8 pedra e uma arma rara ou lendária que o grupo ainda não tem (ela fica liberada com o Ivo também).
- Dentro da caverna a névoa que sobe não sufoca.
- No coop, qualquer um entra pela Fenda (E). O anfitrião leva cada jogador para dentro e para fora.

## Protótipo 0.27: pets e montarias

Nas quatro chapadas de fora vivem criaturas que dá para domar com um petisco do estoque (fale com elas com E).

| Criatura | Papel | Petisco | O que faz |
| --- | --- | --- | --- |
| Brasalisco | montaria | 4 sal-cristal, 2 brasa | F monta e desmonta; montado, você corre 70% mais rápido |
| Cogumelo-Lanterna | companheiro | 4 madeira, 2 sal-cristal | segue você, brilha à noite e cura 2 de vida por segundo por perto |

- Cada jogador tem uma montaria e um companheiro. Domar outro da mesma espécie solta o antigo.
- Atacar, rolar, usar a habilidade ou construir desce da montaria. Cair também.
- Os bichos domados seguem o dono e alcançam de uma vez se ficarem a mais de 30 m.
- O minimapa mostra os selvagens (verde-claro) e os seus (laranja). A névoa que sobe leva os selvagens das chapadas engolidas.
- No coop, cada um doma o seu; o anfitrião decide e todos veem quem está montado.
- Modelos: Yellow Dragon e Mushroom, do pacote de monstros do Quaternius (CC0), já no projeto.

## Protótipo 0.26: modos de dificuldade

Escolha no Sino-Brasa, na preparação: opção "Dificuldade". A escolha fica salva na conta e na temporada.

| Modo | Enfumados e colossos | Quantidade | Memórias | Brasa extra | Libera com |
| --- | --- | --- | --- | --- | --- |
| Brasa Fraca | 70% de vida e dano | 75% | x0,75 | – | sempre |
| Chama Firme | normal | normal | x1 | – | sempre |
| Sino Rachado | +35% vida, +25% dano | +30% | x1,5 | +1 por Enfumado | 20 Memórias |
| Noite sem Fim | +75% vida, +50% dano | +60% | x2,2 | +2 por Enfumado | 60 Memórias |

- Os modificadores das Memórias (Névoa Densa e Sino Frágil) somam com o modo.
- No coop, vale o modo do anfitrião.

## Protótipo 0.25: renome entre temporadas

- As **Memórias** (ganhas em toda temporada, vencida ou perdida) agora também dão **títulos de renome**:

  | Memórias | Título | Enfeite na vila |
  | --- | --- | --- |
  | 0 | Recém-chegado | nenhum ainda |
  | 20 | Carregador de Brasa | bandeirolas em volta do sino |
  | 50 | Guardião da Vila | lanternas acesas no terreiro |
  | 90 | Sineiro de Vaurel | estandartes nos portões |
  | 140 | Lenda da Névoa | nenhum (a estátua de brasa saiu a pedido do usuário) |

- Novo **Quadro de Renome** no hub, ao lado da Pipa. Ele mostra o título, o próximo título, tudo que as Memórias liberam e os modificadores e cores para ligar.
- Novos desbloqueios:
  - itens iniciais: Braseiro cheio (55), Lança de Sal-Cristal (70) e Manto de Sal (100);
  - cores: Brasa Viva (80) e Névoa Funda (120).
- O fim da temporada avisa quando você ganha um título novo.

## Protótipo 0.24: escolta da Caravana do Sal

- Nos dias de caravana (dias pares ou o evento Caravana Fora de Hora), Tobias não aparece mais pronto na vila. Ele chega de barca ao Cais do Sal e caminha pela trilha até a vila; o portão se abre quando ele está chegando.
- Os Enfumados fazem uma emboscada no começo do caminho e outra no meio da trilha, e vão atrás do Tobias. Se houver Enfumado perto, ele se encolhe e espera a escolta. A vida dele aparece no HUD, e o minimapa mostra onde ele está.
- **Se ele chegar**: abre as trocas e o contrato, e vende **2 itens raros** sorteados entre:
  - Machado Racha-Névoa;
  - Lança Maré-de-Sal;
  - Couraça Brasa-Viva;
  - Manto de Sal;
  - Sal Antigo (+200 de vida ao sino).
  
  Os itens raros não dependem do nível da oficina.
- **Se ele chegar**, fica até a manhã seguinte e volta a pé para a barca, que some no mar aberto.
- **Se ele cair**: foge para a névoa e não há caravana nesse dia.
- No coop, todos veem o Tobias andando e a vida dele.

## Protótipo 0.23: a Névoa que Sobe

- A cada noite, a névoa avança 7 m em direção à vila. Ela começa além dos ninhos (240 m) e para em 100 m, quando as chapadas de fora ficam pela metade.
- Tudo o que ela engole some de vez: árvores, pedras e sal-cristal não voltam mais, e os baús param de se encher.
- Quem fica dentro da névoa engolida perde 6 de vida por segundo. O Andarilho, correndo sobre a névoa, não sufoca.
- Uma parede e uma tampa de névoa mostram o limite. O minimapa desenha o círculo e apaga as regiões engolidas. O jogo avisa quando uma região é engolida.
- O resultado: vale explorar longe nos primeiros dias, porque o mapa encolhe e a temporada ganha um relógio natural.
- No coop, o anfitrião decide o avanço e os convidados recebem o raio.

## Protótipo 0.22: Bênçãos do Sino

Depois de cada colosso derrubado, o Sino-Brasa oferece 3 bênçãos sorteadas e o grupo vota numa delas. A escolhida vale até o fim da temporada.

- **Solo**: você escolhe.
- **Coop**: cada jogador vota na própria tela e vence a mais votada. Empate é sorteado entre as empatadas. Se alguém não votar em 25 s, a votação fecha com os votos que houver.
- Bênçãos:
  - Vigor do Sino: +20% de vida.
  - Passo Leve: +10% de velocidade.
  - Lâmina Benta: +15% de dano.
  - Mãos de Ferreiro: +1 material por golpe de coleta.
  - Brasa Farta: +1 brasa por Enfumado.
  - Torres Ardentes: +30% de dano nas torres.
  - Vigias Abençoados: +50% de vida e dano nos vigias.
  - Sino Vivo: o sino recupera 2 de vida por segundo.
- As bênçãos ficam salvas com a temporada. A tabela fica em `Game.BENCAOS`.

## Protótipo 0.21: combos entre ofícios

Um ofício prepara o inimigo e outro aproveita. Quem prepara e quem bate precisam ser de ofícios diferentes, então os combos aparecem quando o grupo mistura ofícios no coop. Cada combo mostra o nome sobre o inimigo e rende +1 brasa.

| Combo | Prepara | Aproveita | Efeito |
| --- | --- | --- | --- |
| Esmagar | Armadilheiro (armadilha prende) | Fundidor | dano x2 |
| Sal na Ferida | Armadilheiro (armadilha prende) | Curandeira | dano x1,5 e +12 de vida |
| Tiro Certeiro | Fundidor ou Sineiro (atordoa) | Batedor | dano x2 |
| Badalada | Batedor (marca) | Sineiro | dano x1,5 e eco que fere em volta |
| Emboscada | Batedor (marca) | Armadilheiro | dano x1,75 |
| Rasteira de Névoa | Curandeira (círculo de sal) | Andarilho | dano x1,75 e derruba |

A Pipa explica os combos ("Combos entre ofícios"). A tabela fica em `Game.COMBOS`.

## Protótipo 0.20: fases e pontos fracos dos colossos

- **Ponto fraco**: todo colosso tem uma brasa acesa nas costas. Golpes por trás dão +50% de dano e mostram "Ponto fraco!". Vale cercar o colosso: um jogador segura a frente e os outros batem por trás.
- **Fase 2**: com metade da vida, o colosso se enfurece. Fica 25% mais rápido, bate 20% mais forte e ataca mais vezes. A defesa própria de cada um volta em parte:
  - Carapaçu: junta uma nova concha (meia concha).
  - Mãe-Lodo: espalha lama duas vezes mais rápido.
  - Tecelão: prende-se em 3 novos fios-âncora, que precisam ser cortados de novo.
  - Arauto: toca o sino desafinado a cada 6 s.
  - Silêncio: volta e pede mais 2 toques do sino reforjado.
- No coop, todos recebem o aviso de fúria.

## Protótipo 0.19: esquiva e golpe carregado

- **Rolamento (Shift)**: uma cambalhota rápida na direção em que você anda. Durante o rolamento você não leva dano. Recarrega em 0,9 s. Com o Gancho do Tecelão, o rolamento vai mais longe e recarrega mais rápido.
- **Golpe carregado**: segure o ataque. Quando a arma soltar brasas, solte o botão. O golpe dá 2,5x o dano, alcança mais longe, varre quase tudo em volta, deixa os Enfumados tontos e coleta o dobro. Enquanto carrega, você anda mais devagar.
- Funciona no coop: o golpe carregado do convidado é calculado pelo anfitrião, e o rolamento também protege o convidado.

## Protótipo 0.18: eventos aleatórios

A partir do dia 2, cada dia (45% de chance) e cada noite sem colosso (35%) pode trazer um evento. Assim, cada temporada sai diferente. O mesmo evento nunca vem duas vezes seguidas. O nome do evento aparece no HUD.

| Evento | Quando | Efeito |
| --- | --- | --- |
| Colheita Farta | dia | Árvores e pedras rendem o dobro. |
| Vento de Cauda | dia | Todos andam 20% mais rápido. |
| Caravana Fora de Hora | dia | Tobias chega mesmo em dia ímpar, com contrato novo. |
| Maré de Névoa | noite | Vem metade a mais de Enfumados, mas cada um deixa +1 brasa. |
| Lua de Cinza | noite | Os Enfumados têm +30% de vida, mas a noite é 25% mais curta. |
| Calmaria | noite | Vem metade dos Enfumados. |

- Os eventos ficam em `Game.EVENTOS`, para ajustar ou criar novos.
- O evento do dia fica salvo junto com a temporada.
- No coop, o anfitrião sorteia o evento e todos recebem o mesmo.

## Protótipo 0.17: tutorial no hub

- Nova personagem na vila: **Pipa Faísca**, aprendiz da Mestra Ilda.
- Na primeira preparação da conta, a Pipa oferece um tutorial curto (dá para recusar). São 5 passos, com o objetivo escrito no canto da tela:
  1. Coletar material.
  2. Falar com o Ivo.
  3. Erguer um muro.
  4. Abrir o Baú da Partida.
  5. Tocar o Sino-Brasa.
- Depois, falar com a Pipa dá dicas sobre noite, colossos, ofícios e vigias. Durante a preparação também dá para repetir o tutorial.
- No coop, o tutorial aparece só para quem joga na própria máquina. Os convidados podem falar com a Pipa para ver as dicas.

## Protótipo 0.16: música

- Trilha que muda sozinha, com transição suave: **vila** no menu e na preparação, **dia**, **noite** e um **tema para cada colosso** enquanto ele está vivo.
- O Silêncio abafa a própria música enquanto está vivo.
- Nova opção **Música** (volume separado dos efeitos) em Opções.
- Todas as faixas são CC0 do OpenGameArt. A lista com autores fica em `assets/musica/CREDITOS.md`.

## Protótipo 0.15: coop online (até 6 jogadores)

- **Hospedar**: no menu inicial, escolha **Hospedar partida coop**. O jogo mostra os IPs da sua máquina para passar aos amigos.
- **Entrar**: escolha **Entrar numa partida coop** e digite o IP do anfitrião. O último IP fica salvo.
- O anfitrião roda o mundo inteiro: Enfumados, colossos, dia e noite, construções e o estoque, que é compartilhado. Cada convidado anda com o próprio personagem, escolhe o próprio ofício no Altar, compra nas lojas, constrói e luta. As ações dele são feitas pelo anfitrião.
- Os convidados aparecem com nome e aparência própria, e como pontos no minimapa.
- Conexão direta pela porta **24680 (UDP)**:
  - Na mesma rede (LAN), basta usar o IP local do anfitrião.
  - Pela internet, o anfitrião precisa abrir a porta 24680 UDP no roteador (redirecionamento de porta), ou todos podem usar um programa grátis de LAN virtual e entrar pelo IP dessa rede.
- Se o anfitrião sair, os convidados voltam ao menu inicial.
- Teste automático do coop: `tests/coop.sh <caminho-da-godot>` abre um anfitrião e um convidado e confere o mundo, menus, combate, compras, construção e a saída.

## Protótipo 0.14: mapa grande e colossos que atravessam o mapa

- **Mapa maior**: tem cerca de 440 m de ponta a ponta. A vila fica no centro, com quatro chapadas a 110 m (com 28 m de raio). Mais longe, a 195 m, ficam quatro **ninhos**:
  - Garganta dos Ecos
  - Campo de Cinzas
  - Mirante do Vento
  - Lagoa Seca
- **Ninhos**: cada um se liga por ponte a uma das chapadas de dentro e tem recursos, acampamento com guardas mais fortes e um baú melhor.
- **Pontes**: ficaram mais largas (5 m).
- **Dia**: dura 6 min, para dar tempo de explorar (a noite dura 3 min).
- **Colossos**: sobem da névoa num ninho sorteado e caminham ponte por ponte até o portão e o Sino-Brasa. Assim dá para ir ao encontro deles e lutar antes que cheguem.
  - O aviso da noite diz em que ninho o colosso subiu e em que direção.
  - Um facho vermelho mostra de longe onde ele está.
  - O HUD mostra a distância e o rumo até ele.
  - Ele para de andar para lutar com quem chegar perto (14 m). Se cair na névoa, sobe de novo no caminho.
  - Os fios-âncora do Tecelão ficam em volta do ninho dele.
- **Mapinha no canto**: mostra as chapadas, as pontes, o Sino-Brasa, você e o colosso.
- **Colisão**:
  - Os Enfumados ficam numa camada própria, e os colossos passam por eles e por cima do corrimão.
  - Os jogadores, os vigias e os Enfumados continuam presos pelo corrimão.

## Protótipo 0.13: equipamento visível, armas raras e lendárias, NPCs aprimoráveis

- **Equipamento visível**: a arma fica presa na mão do personagem e acompanha as animações. Cada armadura tem peças próprias presas ao corpo: gibão com gola de pelego, couraça com ombreiras, manto com capa e capuz, carapaça com casco nas costas e elmo com chifres, e a Couraça Brasa-Viva com veios de brasa.
- **Armas raras** (Ivo, forja nível 2):
  - Machado Racha-Névoa: 25% de chance de atordoar.
  - Lança Maré-de-Sal: cada golpe solta uma onda que fere tudo numa linha.
- **Armas lendárias**:
  - Lâmina do Primeiro Sino (Ivo, forja nível 3): 20% de golpe crítico.
  - Cada colosso deixa cair uma, que gira num facho de luz até alguém pegar (E):
    - Tenaz do Carapaçu: marca o alvo.
    - Malho de Lodo Seco: respingo em área.
    - Fuso de Cinza: rouba vida.
    - Badalo do Arauto: a cada 5 golpes, uma badalada atordoa em volta.
- **Arsenal**: armas que você já teve ficam com o Ivo e voltam de graça. A loja mostra a raridade com cor e estrela, e a habilidade embaixo do nome.
- **Oficinas**: Ivo (forja) e Nena (curtume) sobem até o nível 3 e liberam itens melhores; a forja ganha chaminé, esmeril e braseiro, e o curtume ganha varal e tear. Nena faz a Couraça Brasa-Viva (rara), que queima quem bate de perto.
- **Treino dos vigias**: fale com qualquer vigia (E). Recrutas → Veteranos (elmo, ombreiras, escudo de ferro) → Guarda do Sino (lança de brasa, capa vermelha). Cada nível dá mais vida e dano.
- O salvamento guarda o nível das oficinas e o treino dos vigias.
- `tests/vitrine.tscn` tira fotos de perto de todas as armas, armaduras, vigias e da loja.

## Protótipo 0.12: preparação, lojas, vigias e muralha

- **Preparação (hub)**: antes do Dia 1 o tempo fica parado na vila.
  - **Baú da Partida**: escolha até 2 itens para levar, como lenha, pedras, brasas, Machado de Pedra ou Gibão de Casca. Com 30 Memórias o baú abre um terceiro espaço, e algumas opções só aparecem com Memórias.
  - **Espelho d'Água**: personaliza o personagem em duas abas. Em Aparência há 5 visuais; em Tom da roupa há 5 tons grátis, mais Cobre e Cinza de Sino vindos das Memórias. A escolha fica salva para as próximas temporadas.
  - Para começar a temporada, toque o Sino-Brasa (E).
- **Lojas com NPCs**:
  - **Ivo Malho**, o ferreiro da forja, vende armas.
  - **Nena Couraça**, a curtidora, vende armaduras.
  - O pagamento é em madeira, pedra, sal e brasa.
- **Muralha da vila**: um anel de paliçada já pronto, com um portão onde chega cada ponte.
  - Perto da muralha, E abre o menu dela.
  - Ela pode ser reforçada para Muralha de pedra (nível 2) e Muralha de pedra-brasa (nível 3).
  - Também pode ser consertada, o que reergue os trechos que caíram.
  - Os Enfumados derrubam trechos para passar.
- **Bases de torre**: duas ao lado de cada portão. E constrói a torre-brasa ali.
- **Vigias**: Dora, Bento, Lia e Caio guardam os portões e atacam os Enfumados que chegam perto. Se caírem, levantam no amanhecer.

Ainda não tem: coop online e música.

## Controles

As teclas se trocam em Opções > Controles; os botões do controle são fixos.

| Ação | Teclado e mouse | Controle |
| --- | --- | --- |
| Mover | WASD ou setas | Analógico esquerdo |
| Mirar | Mouse | Analógico direito |
| Combo da arma | Botão esquerdo, Espaço ou J | A |
| Ataque pesado (segurar carrega; volta em 3 s, ou 6 s se foi carregado) | Botão direito ou U | Segurar A |
| Trocar de arma | Tab | L3 |
| Rolar (segurar corre) | Shift | RT |
| Habilidade e segunda habilidade | E e R | Y e Select |
| Especial e Suprema da arma lendária | 1 e 2 | direcional → e ← |
| Acorde da harpa (Bardo) | Botão do meio | B |
| Frasco de Brasa (cura) | Ctrl | direcional ↓ |
| Falar e interagir | F | X |
| Melhorar (torre, portão, vigia, Ivo, Nena, Sino) | V | LB + X |
| Montar | X | LT |
| Muro, torre-brasa e armadilha (Armadilheiro) | B, T e G | RB, LB e B |
| Árvore de habilidades | K | LB + Y |
| Inventário | I | LB + → |
| Bestiário | L | LB + ← |
| Minimapa: perto, longe, inteiro | M | LB + ↑ |
| Voltar para a vila (emergência) | Y | LB + ↓ |
| Marcar no mapa | N ou botão do meio | direcional ↑ |
| Emotes | 5, 6, 7 e 8 | RB + direcional |
| O que está ajudando ou atrapalhando você | mouse em cima do ícone | R3 |
| Mostrar os controles | H | LB + Select |
| Modo foto | P | LB + Start |
| Pausa | Esc | Start |

## Como rodar

1. Baixe o Godot 4.6 em https://godotengine.org/download (versão padrão, não a .NET).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** para jogar.

## Organização

- `scenes/main.tscn` cena principal (só aponta para o script).
- `scripts/main.gd` mundo, ciclo de dia e noite, ondas, construção.
- `scripts/player.gd`, `enemy.gd`, `bell.gd`, `structure.gd`, `resource_node.gd`, `station.gd`, `menu.gd`, `hud.gd`.
- `scripts/game.gd` autoload com controles, estoque e as tabelas de ofícios, receitas e níveis do sino. Para balancear o jogo, mexa nos números de lá.

## Gerar o jogo (Windows e Linux)

1. Na Godot, abra **Editor > Gerenciar modelos de exportação** e baixe os modelos da versão 4.6.3 (uma vez só).
2. Abra **Projeto > Exportar**, escolha **Windows** ou **Linux** e clique em **Exportar projeto**. O arquivo sai em `builds/`.

## Teste automático

`godot --headless --path . res://tests/smoke_test.tscn` roda o jogo sem tela, passa por ofícios, forja, construção, noites e o colosso, e imprime `SMOKE OK` se tudo funcionou. Ele também roda sozinho no GitHub a cada PR (`.github/workflows/testes.yml`).

`godot --path . res://tests/screenshot.tscn -- <pasta>` tira fotos da vila, da forja, das Salinas e da noite.

`godot --headless --path . --fixed-fps 30 res://tests/armas_na_mao.tscn` confere que nenhuma arma aparece de ponta-cabeça na mão do jogador (uns 10 segundos). Rode depois de mexer em arma, pegada ou pose; ele também roda nos testes do GitHub.

## Modelos do Tripo: Ivo
- O Ivo Malho agora usa o primeiro modelo gerado no Tripo (`assets/modelos/tripo/npc_ivo.glb`, 18,8 mil triângulos, textura 1K).
- `scripts/tripo.gd` coloca personagens do Tripo no jogo e reaproveita as animações que já existem (parado, andar, correr, atacar, soco, morrer): copia a rotação de cada osso do esqueleto da Kenney para o esqueleto "mixamorig" do Tripo e endireita braços e pernas, porque o Tripo vem em A-pose. Para um personagem novo do Tripo, basta `Tripo.personagem(no, "nome_do_arquivo", altura)`.
- Guia de estilo e os 186 prompts: `arte-tripo/` nos arquivos do projeto.
- Fotos: `tests/fotos_tripo.tscn`.
- Monstros da noite (Enfumado, Vulto, Rastejante, Cuspidor, Bruto, Bruto Brasa-Negra, Pavio e Asa-Fuligem), Brumeiro, Lodinho e Sapinho-Badalo: corpos do Tripo com esqueleto e animações próprias (`tools/separar_noite.py` e `tools/blender/noite.py`). Quem é de fumaça (`"nevoa"` em `scripts/inimigo_tripo.gd`) tem só o que é sólido na malha; a fumaça é feita na hora por `scripts/nevoa_corpo.gd`.
- Carneiro, Potro, Javali, Lhama, Lobo, Urso Cinzento, Brasalisco, Lagosta e Casquinha (`eremita`) no mesmo estilo: `tools/separar_padrao.py` e `tools/blender/padrao.py`. O Urso anda nas quatro patas e ataca de pé, com uma patada. O Capitão do acampamento (gancho de direita, capa de pele que balança) e a Ruína Andante com a Ruininha (casa de pedra inteira, sino solto no arco) também.
- A casa que o jogador ergue (antes "Cabana de Tábuas", agora "Casa Pequena") usa o modelo do Tripo `assets/modelos/tripo/vil_casa_pequena.glb`. O arquivo original tinha 10,8 MB com texturas 4K; ficou com 3 MB (texturas 2K, sem a textura de metal/rugosidade, que deixava o visual menos pintado). A malha tem 53,6 mil triângulos e a Godot gera versões mais leves para longe (LOD) ao importar.
- Lote de NPCs do Tripo: Ivo (refeito), Nena, Mestra Ilda, Pipa, Tobias (corpo + pernas-de-pau), vigias (recruta nos níveis 1 e 2, Guarda do Sino no 3, com a lança presa na mão do esqueleto do Tripo) e a Voz do Poço (poço + criança de névoa flutuando). Alturas: Ivo 2,15 m, Tobias 1,9 m sobre pernas de 2,2 m, vigias 1,8 m, Nena 1,75 m, Ilda 1,65 m, Pipa 1,35 m, criança 1,0 m. `Tripo.personagem` centraliza o modelo na base. Pipa veio sem esqueleto e fica parada.
- Segundo lote de NPCs do Tripo: vigia veterano (nível 2 da torre), os resgatados Fia (1,6 m), Quim (1,85 m), Tito (1,6 m) e Bia (1,7 m), e os 6 moradores com rotina, que andam com as animações reaproveitadas: Odete 1,6 m, Bento 1,8 m, Lia 1,65 m, Zeca 1,85 m, Rosa 1,7 m e Joca (criança) 1,25 m.
- Construções da vila do Tripo (`Tripo.objeto(no, "arquivo", tamanho, giro)` apoia o objeto no chão e o centraliza; um eixo com 0 segue a escala da altura):
  - Sino-Brasa com um modelo por nível (`vil_sino_n1..n3`, 5,0 / 5,4 / 5,8 m); o reforjado continua acendendo o metal.
  - Torre-brasa com um modelo por nível (`vil_torre_n1..n3`, 5,0 / 5,6 / 6,4 m); a chama, a luz e o tiro saem do braseiro de cada modelo.
  - Muralha com um trecho por nível (`vil_muro_n1..n3`, paliçada, pedra com passarela, pedra com ameias), também no muro que o jogador ergue, e um pilar com braseiro (`vil_muro_pilar`) a cada seis trechos.
  - Portão (`vil_portao`, 11 × 6 m): torres e arco ficam de pé quando o portão cai; só as folhas, que abrem no arco, quebram. As laterais de pedra têm colisão.
  - Base de torre vazia (`vil_base_torre`) e laço do Caçador (`vil_laco`).
  - Fotos: `godot --path . --rendering-driver opengl3 res://tests/fotos_tripo.tscn -- <pasta> vila`.
- Natureza do Tripo: árvores (pinheiro com neve na Geleira, árvore copada no resto), rochas redonda e em pilha, sal-cristal, capim, flores, arbusto, pedrinhas e lajes da trilha. Os recursos (árvore, rocha, sal) usam `Tripo.objeto` com malha mais leve; os enfeites espalhados pelo mapa usam `Modelos.multi(..., max_tris)`, que pega um dos níveis de detalhe (LOD) gerados na importação (`Modelos.leve`), em pedaços de 60 m. Escala e triângulos de cada um: `TRIPO_ESC` e `TRIPO_TRIS` no `main.gd`. Ainda são CC0: cactos, cogumelos, tocos e a coluna quebrada. Fotos: `... res://tests/fotos_tripo.tscn -- <pasta> natureza` (imprime os triângulos na tela de cada bioma).
- Segundo lote de natureza do Tripo: pinheiro, pinheirinho e pedra com neve (Geleira), árvore de outono e coluna quebrada (Campina e Ruína do Sino Velho), árvore queimada (Cinzas), cogumelos, tronco e toco (Bosque, Charco, Cinzas) e a rocha de penhasco (`ROCHA`, Cânion, Pedreira, Cinzas, Geleira e a borda do mapa). As árvores de recurso seguem o bioma (`ARVORE_BIOMA` em `resource_node.gd`). Ainda CC0: cactos.
- Peças de paisagem do Tripo (`pai_*`), onde cada uma é usada (lista também no `main.gd`, junto de `ROCHA_BIOMA`):
  - `pai_rocha_penhasco` (`ROCHA`): agulhas da Pedreira, beira do mapa nos biomas sem peça própria e anel do Poço de Névoa dos ninhos.
  - `pai_penhasco_gelo` (Geleira), `pai_agulha_canion` (Cânion) e `pai_pico_vulcanico` (Cinzas): os enfeites grandes de pedra desses biomas e a beira do mapa neles, nas mesmas posições da rocha comum.
  - `pai_pico_nevado` e `pai_vulcao`: em cima das chapadas distantes, além da Névoa, do lado da Geleira e das Cinzas. Para usar em outro lugar (relevo): `Tripo.objeto(no, "pai_vulcao", Vector3(largura, 0, 0))`.
  - `nat_musgo`: poste coberto de musgo, entre os enfeites grandes do Charco.
- Segundo lote de construções do Tripo (texturas reduzidas para 2K): casas (barraca, cabana, casa pequena, casa comprida, casa dupla, torreta; `casas.gd` aceita peças `tripo/...` com altura em metros), forja, altar, espelho e baú da partida (`station.gd`), quadro de renome e quadro de pedidos, curtume atrás da Nena, banca de troca atrás da Dona Fia, barracas e moinho no acampamento da vila e nos acampamentos dos guardas, serraria e pedreira (produtoras) e a ponte de pedra na saída dos portões. Fotos: `... res://tests/fotos_tripo.tscn -- <pasta> vila2`.
- Ofícios do jogador do Tripo (`ofc_<ofício>.glb`, 1,85 m): cada ofício tem o seu personagem, no jogador, nos convidados do coop e nos manequins da Sala dos Ofícios (1,7 m). Trocar de ofício refaz o modelo e põe de volta lenço, arma, armadura e capa (`player._montar_modelo`). O tom do Espelho d'Água só puxa um pouco a cor; a pele da Kenney não vale para os modelos do Tripo.
- `Equipamento.anexo` nos personagens do Tripo: ossos do tronco (quadril, peito, costas, pescoço, cabeça) usam os eixos do modelo (+X esquerda, +Y cima, +Z frente), mesmo com o esqueleto girado; as peças de armadura ficam menores (`ARMADURA_TRIPO`).
- Capa cosmética do Tripo (`cos_capa.glb`), tingida com a cor de cada capa da loja e com brilho nas raras (`CAPA_TAM`, `CAPA_FECHO`). Fotos: `... res://tests/fotos_tripo.tscn -- <pasta> oficios`.
- Textos na tela: nomes no mundo menores e só bem de perto (`PLACA_PERTO`/`PLACA_LONGE` no `main.gd`); o "(E)" aparece só na placa do que o E vai usar agora (`st_perto`). Falas dos moradores num balão pequeno com quebra de linha, uma por vez e só do morador mais perto.
- Árvores e rochas com tamanhos variados no mapa todo (`TRIPO_ESC` e `main.porte_de`, sorteado pela posição, sem mudar onde nada fica). Dentro da muralha fica só metade das árvores, e menores.
- Jeito de andar dos moradores (`PERFIS` em `moradores.gd`): idosa devagar e com paradas longas, criança rápida e às vezes correndo, apressada, sossegada, passo firme. Os vigias voltam ao posto andando em passo firme e só correm atrás de monstros. Fotos: `... res://tests/fotos_tripo.tscn -- <pasta> vida`.
- Colossos do Tripo (lote 9), todos sem esqueleto e animados por código como o Carapaçu (`scripts/inimigo_tripo.gd` + `inimigo_tripo.gdshader`): Eco-de-Pedra, Arauto de Ferrugem, Mãe-Lodo e a Sentinela do Sino Velho andam como bípedes pesados; o Tecelão de Cinza tem patas de aranha embaixo e quatro braços tecendo em cima (modo 6); o Silêncio flutua com o manto ondulando e desfiando fumaça (modo 3). Cada um tem uma brasa acesa nas costas (o ponto fraco) e, na fase 2, o que brilha pulsa mais forte. O Fio-âncora do Tecelão é o cristal `col_ancora.glb`. O facho vermelho em cima dos colossos começa acima da cabeça (antes tingia o modelo).
- Cuspidor (bípede, boca acesa) e Lodinho (bolha que anda aos pulos, amassando ao cair: modo 5) também saíram do Quaternius para o Tripo.
- Kits de objetos do Tripo (lote 10): cada kit veio numa imagem com 6 peças em grade 2x3 e foi separado com `tools/separar_kit_objetos.py`. `Tripo.peca(no, "arquivo", altura, pos, giro)` põe uma peça (com até 2.500 triângulos, pelo LOD da importação). Onde estão: baús (`pr_bau`, `pr_bau_raro` na Fenda e nas ruínas), lumes das ruínas (`ru_lume`), fogueira da pesca (`pr_fogueira`), balde e peixe nos pontos de pesca, barris, caixotes, sacos de sal e pilhas de madeira nas casas da vila e nas produtoras, estandarte e bancada/fogareiro da forja, acampamentos (paliçada, estandarte, fogueira, caixotes, rack de armas, caldeirão, tenda e totem de cada terra), Pilar de Brasa (`are_pilar_brasa`), peças dos artefatos (`art_peca_<terra>`) e os encaixes do portal, colunas da Arena (`are_coluna`, `ru_pilar`), balsa inteira/furada e bote (`trv_*`), Pedra-Portal, destroços do náufrago e Santuário Afogado nas ilhotas, juncos dos lagos, malho do Ivo e martelo da Ilda na mão, vara com lanterna ao lado da Pipa. Ainda sem uso: escudo-sino, apagador, sino de mão, funda, harpa e enguia. Fotos: `godot --path . res://tests/fotos_lote10.tscn -- <pasta>`.
- Lote 11 do Tripo (o que faltava):
  - Fauna animada por código em quatro patas (modo 7 do `inimigo_tripo`: pares em diagonal, cabeça que balança, rabo que abana): carneiro, potro, javali, lhama, lobo e o Brasalisco (agora um lagarto-de-brasa; montado, o jogador fica nas costas). O Urso Cinzento anda de pé. Carneiro, potro e javali vieram de lado no kit e foram girados no arquivo para olhar para +Z.
  - Cogumelo-Lanterna e os seis mascotes dos colossos pulam atrás do dono (modo 5); o Silencinho flutua (modo 3). `mascotes.gd` usa `masc_<colosso>` do `inimigo_tripo`.
  - Chefes da Fenda por terra (`masmorra.chefe_da_terra`): Besouro-Raiz (Bosque), Escória Viva (Cinzas), Escorpião de Sal-Gema (Geleira), Sapo-Badalo (Charco); o Guardião segue na Terra do Sino. Têm página no bestiário e são "pesados" no combate.
  - Capitão do acampamento (`capitao`, `acp_chefinho`): o elite de todo acampamento (`exploracao.ELITE_ACAMPAMENTO`). O Bruto Brasa-Negra segue como chefinho da última leva da noite.
  - Trajes de Geada e de Brasa no corpo (`kit_traje_*`, mesmo formato das armaduras): aparecem por cima da armadura enquanto o jogador está no frio/calor que o traje protege (`player._veste_agora`).
  - Portal do Guardião (`are_portal`) e chão da Arena (`are_piso`), boca da Fenda (`ru_entrada_fenda`), paredes da caverna e saídas (`ru_rocha_caverna`), forja soterrada na ruína das Cinzas, portão e torres de vigia no Forte de Paliçada, cais do Tripo, vitória-régia nos lagos, cama e vaso (e os outros móveis) nas casas.
  - Miudezas que ainda eram CC0 trocadas por peças do Tripo: pedras dos lagos, fogueira das regiões, laje das ruínas e das peças do artefato, cogumelos e pedras da caverna, arbusto da Bia.
  - Fotos antes/depois: `godot --path . res://tests/fotos_lote11.tscn -- <pasta>`.
