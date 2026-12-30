## Progressão do personagem: a classe (ofício) tem nível de 1 a 30 e uma árvore, e os dois são DA PARTIDA: toda
## partida nova começa no nível 1 com a árvore vazia. As últimas partidas ficam na conta (Save.account["partidas"])
## para quem continua a temporada salva, ou volta para a sala de um amigo, retomar a classe, o nível e a árvore.
## Quase tudo o que se faz na temporada dá XP (coletar, construir, orbes de XP dos Enfumados, pescar, cozinhar,
## pedidos dos moradores, Fenda, escolta da Caravana, resgates, amanhecer, colossos e o fim da temporada).
## Cada nível dá 1 ponto para a árvore de habilidades do ofício: 3 galhos (Combate, Ofício e Vila) de
## até 10 nós, ligados como nas árvores dos MMORPGs (REQ: o 1º abre o 2º e o 3º; o 10º, o final, pede o galho inteiro). A árvore é desenhada em scripts/arvore_tela.gd. O 3º nó do galho do Ofício libera a segunda habilidade (R). Refazer a árvore é grátis antes de o sino tocar.
## Renome = o nível do jogador, que fica na conta e nunca se perde: sobe com todo o XP ganho, em qualquer partida e
## com qualquer classe (xp_conta). Ele libera cores, itens iniciais e dificuldades. As classes novas se ganham por
## objetivos (classes.gd), contados aqui por feito().
## Quem decide o XP é o anfitrião (ou o jogo solo); cada convidado guarda o seu no próprio computador e manda
## para o anfitrião o ofício, o nível e a árvore (o anfitrião calcula a vida e o dano de todos).
extends Node

const NIVEL_MAX := 30
## Custo em pontos de cada nó de um galho. Galho completo = 23; árvore inteira = 69 (o nível 30 dá 29 pontos).
## Os 5 primeiros (9 pontos) não mudam de custo, de ordem nem de id: as árvores já salvas na conta dependem disso.
const CUSTO_NO := [1, 1, 2, 2, 3, 2, 2, 3, 3, 4]
## Pré-requisitos de cada nó do galho, pelo número (1–10). Vale para os três galhos. Cada nó só pede números
## menores que o dele (limpar() percorre os nós em ordem).
const REQ := {1: [], 2: [1], 3: [1], 4: [2], 5: [3, 4], 6: [4], 7: [3], 8: [6], 9: [7], 10: [5, 8, 9]}
const ArvoreTela = preload("res://scripts/arvore_tela.gd")
const Classes = preload("res://scripts/classes.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
## XP por coisa feita. "coleta" é por unidade de material; os outros, por vez.
const XP := {
	"abates": 0, "coleta": 1, "obras": 8, "salvos": 30,
	"peixe": 8, "banquete": 15, "pedido": 60, "fenda": 80, "caravana": 60, "resgate": 50,
	"amanhecer": 40, "colosso": 150, "pagina": 15,
	"noite_fim": 15, "colosso_fim": 50, "vitoria": 300,
}
const NOMES_GALHO := {"combate": "Combate", "oficio": "Classe", "vila": "Vila"}
const COR_GALHO := {"combate": Color(1.0, 0.55, 0.35), "oficio": Color(1.0, 0.85, 0.45), "vila": Color(0.6, 0.9, 0.55)}

## Galhos iguais para todos os ofícios. "mods": dano/vida/vel/defesa em fração, coleta em unidades,
## obra = desconto nas construções, clima = menos dano de frio/calor, refeicao = refeição dura mais,
## recarga/recarga2 = habilidade Q/R volta mais rápido (fração negativa). As chaves dos nós 6 a 10 são próprias
## de cada um e valem onde o efeito acontece (grep pela chave em player.gd, enemy.gd e structure.gd).
const COMBATE := [
	{"id": "c1", "nome": "Braço Firme", "desc": "+6% de dano", "mods": {"dano": 0.06}},
	{"id": "c2", "nome": "Couro Grosso", "desc": "+8% de vida", "mods": {"vida": 0.08}},
	{"id": "c3", "nome": "Guarda Alta", "desc": "+6% de defesa", "mods": {"defesa": 0.06}},
	{"id": "c4", "nome": "Golpe Pesado", "desc": "+10% de dano", "mods": {"dano": 0.10}},
	{"id": "c5", "nome": "Veterano da Névoa", "desc": "+10% de vida e +6% de defesa", "mods": {"vida": 0.10, "defesa": 0.06}},
	{"id": "c6", "nome": "Fio Quente", "desc": "o golpe carregado causa 20% mais dano", "mods": {"carregado": 0.20}},
	{"id": "c7", "nome": "Rolar e Revidar", "desc": "ao esquivar de um golpe com o rolamento, você causa 25% mais dano por 3 s", "mods": {"revide": 0.25}},
	{"id": "c8", "nome": "Caçador de Colossos", "desc": "+12% de dano em colossos e chefes", "mods": {"dano_chefe": 0.12}},
	{"id": "c9", "nome": "Segundo Fôlego", "desc": "ao ficar com menos de 30% da vida, recupera 25% dela na hora (uma vez a cada 90 s)", "mods": {"folego": 0.25}},
	{"id": "c10", "nome": "Fúria de Vaurel", "desc": "cada inimigo que você derruba dá +6% de dano por 8 s, até 5 vezes (+30%)", "mods": {"furia_abate": 0.06}},
]
const VILA := [
	{"id": "v1", "nome": "Mão Leve", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
	{"id": "v2", "nome": "Pé na Estrada", "desc": "+6% de velocidade", "mods": {"vel": 0.06}},
	{"id": "v3", "nome": "Mestre de Obra", "desc": "muros, torres e armadilhas 25% mais baratos", "mods": {"obra": 0.25}},
	{"id": "v4", "nome": "Pele Curtida", "desc": "frio e calor tiram 35% menos vida", "mods": {"clima": 0.35}},
	{"id": "v5", "nome": "Bom de Garfo", "desc": "refeições duram 50% mais e +1 de coleta", "mods": {"refeicao": 0.5, "coleta": 1}},
	{"id": "v6", "nome": "Fôlego de Estrada", "desc": "correr e escalar gastam 25% menos estamina", "mods": {"estamina": 0.25}},
	{"id": "v7", "nome": "Mão de Pedreiro", "desc": "muros e torres que você constrói têm 25% mais vida", "mods": {"obra_vida": 0.25}},
	{"id": "v8", "nome": "Frasco Fundo", "desc": "+1 carga no Frasco de Brasa, e cada gole cura 50% da vida em vez de 40%", "mods": {"frasco": 1, "frasco_cura": 0.10}},
	{"id": "v9", "nome": "Defensor da Vila", "desc": "dentro da muralha, você causa 12% mais dano e leva 12% menos", "mods": {"defensor": 0.12}},
	{"id": "v10", "nome": "Coração da Vila", "desc": "enquanto você estiver de pé, as torres causam 15% mais dano, e torres, muros e portões levam 15% menos", "mods": {"coracao": 0.15}},
]
## Classes com um galho de luta só delas no lugar do Combate (mesmos ids, custos e pré-requisitos).
## Baluarte: um caminho de dano (Lâmina) e um de tanque (Muralha, em OFICIO). As regras estão em baluarte.gd.
const COMBATE_PROPRIO := {
	"baluarte": [
		{"id": "c1", "nome": "Fio Novo", "desc": "+8% de dano", "mods": {"dano": 0.08}},
		{"id": "c2", "nome": "Olho na Brecha", "desc": "+10% de chance de golpe crítico, que causa o dobro do dano", "mods": {"critico": 0.10}},
		{"id": "c3", "nome": "Estocada Funda", "desc": "o golpe carregado causa 25% mais dano", "mods": {"carregado": 0.25}},
		{"id": "c4", "nome": "Talho Largo", "desc": "o golpe normal acerta com força cheia todos os inimigos na frente, e não só o primeiro", "mods": {"arco_cheio": 1}},
		{"id": "c5", "nome": "Espadachim", "desc": "+10% de dano e +6% de vida", "mods": {"dano": 0.10, "vida": 0.06}},
		{"id": "c6", "nome": "Contragolpe", "desc": "depois de aparar um golpe com o escudo, seu próximo acerto em até 3 s causa 50% mais dano", "mods": {"contragolpe": 0.5}},
		{"id": "c7", "nome": "Rolar e Revidar", "desc": "ao esquivar de um golpe com o rolamento, você causa 25% mais dano por 3 s", "mods": {"revide": 0.25}},
		{"id": "c8", "nome": "Quebra-Carapaça", "desc": "+15% de dano em colossos e chefes", "mods": {"dano_chefe": 0.15}},
		{"id": "c9", "nome": "Sede de Luta", "desc": "seus golpes devolvem 6% do dano que causam em vida", "mods": {"roubo": 0.06}},
		{"id": "c10", "nome": "Dança de Aço", "desc": "cada golpe que acerta dá +4% de dano, até 8 vezes (+32%); acaba se você passar 3 s sem acertar", "mods": {"danca": 0.04}},
	],
	"mago": [
		{"id": "c1", "nome": "Faísca Viva", "desc": "+8% de dano", "mods": {"dano": 0.08}},
		{"id": "c2", "nome": "Bola Inchada", "desc": "a Bola de Fogo estoura num raio de 4 m em vez de 3 m", "mods": {"bola_raio": 1.0}},
		{"id": "c3", "nome": "Dardo que Fura", "desc": "os dardos do cajado atravessam o primeiro inimigo e acertam o de trás", "mods": {"atravessa": 1}},
		{"id": "c4", "nome": "Corrente Longa", "desc": "o Relâmpago em Cadeia pula 5 vezes em vez de 3", "mods": {"raio_saltos": 2}},
		{"id": "c5", "nome": "Sangue Quente", "desc": "+10% de dano e +6% de vida", "mods": {"dano": 0.10, "vida": 0.06}},
		{"id": "c6", "nome": "Orbe Carregado", "desc": "o golpe carregado causa 25% mais dano", "mods": {"carregado": 0.25}},
		{"id": "c7", "nome": "Chão em Chamas", "desc": "onde a Bola de Fogo estoura, o chão queima por 3 s", "mods": {"chao_fogo": 3.0}},
		{"id": "c8", "nome": "Mira no Colosso", "desc": "+12% de dano em colossos e chefes", "mods": {"dano_chefe": 0.12}},
		{"id": "c9", "nome": "Última Centelha", "desc": "quem você derruba estoura e fere os inimigos a até 2,5 m, com metade do dano da arma", "mods": {"estouro": 1}},
		{"id": "c10", "nome": "Tormenta", "desc": "cada poder da Roda dos Elementos puxa o seguinte, que sai logo atrás com metade da força", "mods": {"eco": 0.5}},
	],
}
## Nome e cor dos galhos dessas classes, no lugar de "Combate" e "Ofício (...)".
const GALHO_PROPRIO := {
	"baluarte": {"combate": "Lâmina (dano)", "oficio": "Muralha (tanque)"},
	"mago": {"combate": "Tormenta (dano em área)", "oficio": "Domínio (controle)"},
}
const COR_PROPRIA := {
	"baluarte": {"oficio": Color(0.52, 0.76, 0.95)},
	"mago": {"oficio": Color(0.6, 0.86, 1.0)},
}
## Galho do Ofício: o 3º nó ("q2") libera a segunda habilidade, na tecla R.
const OFICIO := {
	"baluarte": {"nome": "Muralha", "nos": [
		{"id": "o1", "nome": "Passada Firme", "desc": "a Investida de Escudo volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Peito de Bronze", "desc": "+12% de vida", "mods": {"vida": 0.12}},
		{"id": "o3", "nome": "Muralha Viva", "desc": "libera a segunda habilidade: por 5 s, você e os aliados a até 6 m levam 35% menos dano e os Enfumados em volta vêm atrás de você; no fim, uma pancada fere e atordoa em 4 m", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Escudo Largo", "desc": "o escudo segura 32% do dano que vem da frente em vez de 20%", "mods": {"bloqueio": 0.12}},
		{"id": "o5", "nome": "Raiz de Pedra", "desc": "a Muralha Viva volta 30% mais rápido e +8% de defesa", "mods": {"recarga2": -0.30, "defesa": 0.08}},
		{"id": "o6", "nome": "Arremetida", "desc": "a Investida de Escudo vai 2,5 m mais longe e fere 50% mais", "mods": {"investida_longe": 2.5, "investida_dano": 0.5}},
		{"id": "o7", "nome": "Muralha Larga", "desc": "a Muralha Viva protege aliados a até 9 m em vez de 6 m", "mods": {"muralha_raio": 3.0}},
		{"id": "o8", "nome": "Provocação", "desc": "quem leva a Investida de Escudo vem atrás de você por 5 s", "mods": {"investida_provoca": 5.0}},
		{"id": "o9", "nome": "Escudo de Espinhos", "desc": "quem bate de perto no seu escudo leva 12 de dano", "mods": {"espinhos": 12}},
		{"id": "o10", "nome": "Último de Pé", "desc": "a Muralha Viva dura 8 s em vez de 5 s; uma vez por noite, um golpe que derrubaria você deixa você com 40% da vida", "mods": {"muralha_tempo": 3.0, "milagre": 0.40}},
	]},
	"fundidor": {"nome": "Bigorna Viva", "nos": [
		{"id": "o1", "nome": "Onda Curta", "desc": "onda de choque ({skill}) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Couro de Bigorna", "desc": "+10% de vida", "mods": {"vida": 0.10}},
		{"id": "o3", "nome": "Pele de Bigorna", "desc": "libera {skill2}: por 6 s leva 40% menos dano e bate 40% mais forte", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Fornalha Acesa", "desc": "{skill} volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Coração de Forja", "desc": "{skill2} volta 30% mais rápido e +8% de defesa", "mods": {"recarga2": -0.30, "defesa": 0.08}},
		{"id": "o6", "nome": "Onda Larga", "desc": "a onda de choque alcança 6 m em vez de 4,5 m", "mods": {"onda_raio": 1.5}},
		{"id": "o7", "nome": "Pele em Brasa", "desc": "com a Pele de Bigorna ativa, quem bate em você de perto leva 15 de dano", "mods": {"pele_fere": 15}},
		{"id": "o8", "nome": "Metal Quente", "desc": "a onda de choque fere 50% mais e atordoa por 3 s em vez de 2 s", "mods": {"onda_dano": 0.5, "onda_tonto": 1.0}},
		{"id": "o9", "nome": "Escudo do Grupo", "desc": "a Pele de Bigorna também protege aliados a até 6 m: 20% menos dano por 6 s", "mods": {"escudo_grupo": 1}},
		{"id": "o10", "nome": "Colosso de Ferro", "desc": "a Pele de Bigorna dura 9 s em vez de 6 s e termina com uma onda de choque grátis", "mods": {"pele_tempo": 3.0, "pele_onda": 1}},
	]},
	"batedor": {"nome": "Olho de Falcão", "nos": [
		{"id": "o1", "nome": "Mira Calma", "desc": "funda ({skill}) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Pedra Afiada", "desc": "+8% de dano", "mods": {"dano": 0.08}},
		{"id": "o3", "nome": "Chuva de Pedras", "desc": "libera {skill2}: acerta e marca até 5 Enfumados na sua frente", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Passo Largo", "desc": "+6% de velocidade", "mods": {"vel": 0.06}},
		{"id": "o5", "nome": "Tiro de Mestre", "desc": "{skill2} volta 30% mais rápido e +8% de dano", "mods": {"recarga2": -0.30, "dano": 0.08}},
		{"id": "o6", "nome": "Pedra Dupla", "desc": "a funda acerta também um segundo inimigo a até 5 m do alvo, com metade do dano", "mods": {"funda_dupla": 1}},
		{"id": "o7", "nome": "Chuva Grossa", "desc": "a Chuva de Pedras acerta até 8 inimigos em vez de 5", "mods": {"chuva_alvos": 3}},
		{"id": "o8", "nome": "Marca Funda", "desc": "suas marcas duram 8 s em vez de 5 s", "mods": {"marca_tempo": 3.0}},
		{"id": "o9", "nome": "Pedras Pesadas", "desc": "quem é atingido pela Chuva de Pedras fica 30% mais lento por 3 s", "mods": {"chuva_lenta": 3.0}},
		{"id": "o10", "nome": "Presa Marcada", "desc": "você causa 25% mais dano em inimigos marcados; quando derruba um deles, a funda volta na hora", "mods": {"dano_marcado": 0.25}},
	]},
	"curandeira": {"nome": "Sal Bento", "nos": [
		{"id": "o1", "nome": "Sal Fino", "desc": "círculo de sal ({skill}) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Mão Morna", "desc": "+10% de vida", "mods": {"vida": 0.10}},
		{"id": "o3", "nome": "Sal de Socorro", "desc": "libera {skill2}: cura 35% da vida de quem está a até 9 m e tira lentidão", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Bênção da Maré", "desc": "{skill} volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Salmoura Viva", "desc": "{skill2} volta 30% mais rápido e +6% de defesa", "mods": {"recarga2": -0.30, "defesa": 0.06}},
		{"id": "o6", "nome": "Círculo Largo", "desc": "o círculo de sal tem 5,5 m de raio em vez de 4 m", "mods": {"sal_raio": 1.5}},
		{"id": "o7", "nome": "Socorro Distante", "desc": "o Sal de Socorro alcança 14 m em vez de 9 m", "mods": {"socorro_raio": 5.0}},
		{"id": "o8", "nome": "Sal Demorado", "desc": "o círculo de sal dura 9 s em vez de 6 s", "mods": {"sal_tempo": 3.0}},
		{"id": "o9", "nome": "Pele de Sal", "desc": "quem é curado pelo Sal de Socorro leva 20% menos dano por 5 s", "mods": {"socorro_escudo": 5.0}},
		{"id": "o10", "nome": "Milagre da Maré", "desc": "o Sal de Socorro também levanta aliados caídos no alcance, com metade da vida; uma vez por noite, um golpe que derrubaria você a deixa com 35% da vida", "mods": {"milagre": 0.35}},
	]},
	"andarilho": {"nome": "Passo de Névoa", "nos": [
		{"id": "o1", "nome": "Bruma Curta", "desc": "corrida na névoa ({skill}) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Pernas de Ponte", "desc": "+6% de velocidade", "mods": {"vel": 0.06}},
		{"id": "o3", "nome": "Salto de Névoa", "desc": "libera {skill2}: salta 7 m para a frente e atordoa quem estiver onde cair", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Mochila Funda", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
		{"id": "o5", "nome": "Filho da Névoa", "desc": "{skill2} volta 30% mais rápido e +8% de dano", "mods": {"recarga2": -0.30, "dano": 0.08}},
		{"id": "o6", "nome": "Névoa Longa", "desc": "a corrida na névoa dura 5 s em vez de 3 s", "mods": {"nevoa_tempo": 2.0}},
		{"id": "o7", "nome": "Queda Pesada", "desc": "o pouso do salto alcança 5 m em vez de 3,5 m e fere 50% mais", "mods": {"pouso_raio": 1.5, "pouso_fere": 0.5}},
		{"id": "o8", "nome": "Manto de Bruma", "desc": "durante a corrida na névoa, você leva 40% menos dano", "mods": {"manto": 0.4}},
		{"id": "o9", "nome": "Pouso Firme", "desc": "depois do salto, você causa 25% mais dano por 4 s", "mods": {"pouso_dano": 0.25}},
		{"id": "o10", "nome": "Sombra da Névoa", "desc": "você causa 30% mais dano em inimigos tontos; derrubar um inimigo até 4 s depois do salto faz o salto voltar na hora", "mods": {"dano_tonto": 0.3, "salto_volta": 1}},
	]},
	"sineiro": {"nome": "Badalo Longo", "nos": [
		{"id": "o1", "nome": "Corda Leve", "desc": "sino de mão ({skill}) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Bronze no Peito", "desc": "+6% de defesa", "mods": {"defesa": 0.06}},
		{"id": "o3", "nome": "Dobre de Reparo", "desc": "libera {skill2}: conserta 30% de torres, portões e muros a até 10 m", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Sino-Mestre", "desc": "{skill} volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Dobre Final", "desc": "{skill2} volta 30% mais rápido e +8% de dano", "mods": {"recarga2": -0.30, "dano": 0.08}},
		{"id": "o6", "nome": "Eco Longe", "desc": "o bônus de dano do sino de mão alcança 13 m em vez de 9 m", "mods": {"sino_raio": 4.0}},
		{"id": "o7", "nome": "Bronze Reforçado", "desc": "o Dobre de Reparo conserta 45% em vez de 30%", "mods": {"reparo": 0.15}},
		{"id": "o8", "nome": "Toque Demorado", "desc": "o bônus do sino de mão dura 12 s em vez de 8 s", "mods": {"sino_tempo": 4.0}},
		{"id": "o9", "nome": "Dobre Protetor", "desc": "o que o Dobre de Reparo conserta leva 30% menos dano por 8 s", "mods": {"reparo_escudo": 8.0}},
		{"id": "o10", "nome": "Grande Badalada", "desc": "o sino de mão atordoa por 2 s e fere (25 de dano) os inimigos em todo o alcance, e cura 15% da vida dos aliados", "mods": {"badalada": 25}},
	]},
	"armadilheiro": {"nome": "Mãos de Mola", "nos": [
		{"id": "o1", "nome": "Molas Prontas", "desc": "armadilha grátis ({skill}) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Bolsos de Ferro", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
		{"id": "o3", "nome": "Torre de Bolso", "desc": "libera {skill2}: ergue uma torre-brasa grátis na sua frente, com metade da vida de uma torre comum; só uma por vez, recarga de 5 min", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Oficina Ambulante", "desc": "{skill} volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Engenho Fino", "desc": "{skill2} volta 30% mais rápido e +8% de vida", "mods": {"recarga2": -0.30, "vida": 0.08}},
		{"id": "o6", "nome": "Espinhos Longos", "desc": "suas armadilhas ferem 40% mais", "mods": {"espinho_dano": 0.4}},
		{"id": "o7", "nome": "Torre Reforçada", "desc": "a Torre de Bolso tem 50% mais vida e causa 25% mais dano", "mods": {"bolso_vida": 0.5, "bolso_dano": 0.25}},
		{"id": "o8", "nome": "Armadilha Dupla", "desc": "a habilidade {skill} arma duas armadilhas lado a lado", "mods": {"armadilha_dupla": 1}},
		{"id": "o9", "nome": "Mola Travada", "desc": "suas armadilhas prendem por 2 s em vez de 1 s", "mods": {"espinho_tonto": 1.0}},
		{"id": "o10", "nome": "Mestre das Engenhocas", "desc": "suas torres atiram em dois alvos de uma vez, e suas armadilhas ferem todos a até 3 m", "mods": {"engenhocas": 1}},
	]},
	"bardo": {"nome": "Voz Longa", "nos": [
		{"id": "o1", "nome": "Fôlego Fundo", "desc": "canção ({skill}) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Corda de Tripa", "desc": "+8% de vida", "mods": {"vida": 0.08}},
		{"id": "o3", "nome": "Refrão de Coragem", "desc": "libera {skill2}: o grupo a até 9 m leva 30% menos dano por 6 s e perde lentidão e confusão", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Cantiga do Porto", "desc": "{skill} volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Coro de Vaurel", "desc": "{skill2} volta 30% mais rápido e +6% de velocidade", "mods": {"recarga2": -0.30, "vel": 0.06}},
		{"id": "o6", "nome": "Voz que Alcança", "desc": "a canção alcança 12 m em vez de 9 m", "mods": {"cancao_raio": 3.0}},
		{"id": "o7", "nome": "Refrão Longo", "desc": "o Refrão de Coragem dura 9 s em vez de 6 s", "mods": {"refrao_tempo": 3.0}},
		{"id": "o8", "nome": "Canção de Cura", "desc": "a canção cura 5 de vida por segundo em vez de 3", "mods": {"cancao_cura": 2.0}},
		{"id": "o9", "nome": "Refrão de Guerra", "desc": "o Refrão de Coragem também dá 15% mais dano ao grupo", "mods": {"refrao_dano": 1}},
		{"id": "o10", "nome": "Hino de Vaurel", "desc": "a canção também dá 20% mais dano ao grupo e deixa 30% mais lentos os inimigos no alcance", "mods": {"hino": 1}},
	]},
	"cacador": {"nome": "Rastro Fundo", "nos": [
		{"id": "o1", "nome": "Laço Rápido", "desc": "laço ({skill}) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Faca de Esfola", "desc": "+8% de dano", "mods": {"dano": 0.08}},
		{"id": "o3", "nome": "Rede de Caça", "desc": "libera {skill2}: prende e marca todos os Enfumados a até 7 m por 2 s", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Couro de Caça", "desc": "+10% de vida", "mods": {"vida": 0.10}},
		{"id": "o5", "nome": "Golpe de Misericórdia", "desc": "{skill2} volta 30% mais rápido e +8% de dano", "mods": {"recarga2": -0.30, "dano": 0.08}},
		{"id": "o6", "nome": "Laços de Sobra", "desc": "você mantém até 5 laços armados em vez de 3", "mods": {"lacos": 2}},
		{"id": "o7", "nome": "Rede Larga", "desc": "a Rede de Caça alcança 10 m em vez de 7 m", "mods": {"rede_raio": 3.0}},
		{"id": "o8", "nome": "Nó Firme", "desc": "o laço prende por 4,5 s em vez de 3 s", "mods": {"laco_tempo": 1.5}},
		{"id": "o9", "nome": "Rede de Espinhos", "desc": "a Rede de Caça também causa 30 de dano", "mods": {"rede_dano": 30}},
		{"id": "o10", "nome": "Rei da Caçada", "desc": "o bônus de dano em inimigos presos ou tontos sobe de 30% para 60%, e cada um que você derruba adianta a Rede de Caça em 3 s", "mods": {"presa": 0.3, "rede_adianta": 3.0}},
	]},
	"mago": {"nome": "Domínio", "nos": [
		{"id": "o1", "nome": "Roda Leve", "desc": "a Roda dos Elementos ({skill}) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Gelo que Fica", "desc": "a Fileira de Gelo e a Conjunção congelam por 2 s em vez de 1,4 s", "mods": {"gelo_tempo": 0.6}},
		{"id": "o3", "nome": "Conjunção", "desc": "libera {skill2}: num círculo de 5 m onde você mirar, cai um meteoro, o gelo prende quem estiver ali e os raios fecham", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Vento de Fogo", "desc": "a Bola de Fogo e o ataque pesado do cajado empurram os inimigos uns 3 m", "mods": {"empurra": 12.0}},
		{"id": "o5", "nome": "Cabeça Fria", "desc": "a Conjunção volta 30% mais rápido e +8% de vida", "mods": {"recarga2": -0.30, "vida": 0.08}},
		{"id": "o6", "nome": "Choque Pesado", "desc": "o raio dos seus poderes atordoa por 1 s em vez de 0,35 s", "mods": {"raio_tonto": 0.65}},
		{"id": "o7", "nome": "Conjunção Larga", "desc": "a Conjunção cobre 6,5 m em vez de 5 m", "mods": {"conj_raio": 1.5}},
		{"id": "o8", "nome": "Fileira Larga", "desc": "a Fileira de Gelo fica 60% mais larga", "mods": {"gelo_largo": 0.6}},
		{"id": "o9", "nome": "Olho da Tormenta", "desc": "antes do gelo, a Conjunção arrasta os inimigos para o meio do círculo", "mods": {"conj_puxa": 1}},
		{"id": "o10", "nome": "Senhor dos Três", "desc": "você causa 30% mais dano em inimigos congelados ou tontos, e cada um que derruba assim adianta a Conjunção em 2 s", "mods": {"dano_tonto": 0.3, "rede_adianta": 2.0}},
	]},
}
## Recarga da segunda habilidade (R) de cada ofício, em segundos.
const RECARGA_Q2 := {"baluarte": 24.0, "fundidor": 32.0, "batedor": 20.0, "curandeira": 32.0, "andarilho": 12.0, "sineiro": 50.0, "armadilheiro": 300.0, "bardo": 26.0, "cacador": 30.0, "mago": 32.0}
const NOME_Q2 := {"baluarte": "Muralha Viva", "fundidor": "Pele de Bigorna", "batedor": "Chuva de Pedras", "curandeira": "Sal de Socorro", "andarilho": "Salto de Névoa", "sineiro": "Dobre de Reparo", "armadilheiro": "Torre de Bolso", "bardo": "Refrão de Coragem", "cacador": "Rede de Caça", "mago": "Conjunção"}

## Quantas partidas a conta guarda (as mais velhas saem).
const PARTIDAS_GUARDADAS := 4
## Quem entra com a partida andando recebe de uma vez esta parte do XP do anfitrião, para não ficar no nível 1
## no meio dos Enfumados do dia 8.
const XP_ATRASADO := 0.75

## Partida em andamento ("" fora dela, no lobby: aí todo nível é 1).
static var partida_id := ""
static var _fora := {"oficio": "", "progresso": {}}

var main
## Anfitrião: XP e feitos que ainda vão para cada convidado (junta um pouco para não mandar a cada golpe).
var _pendente := {}
var _feitos_pendentes := {}
var _envio_t := 0.0
var _salvar_t := 0.0
var _sujo := false
## Convidado: o que já mandou ao anfitrião ("oficio|nivel|arvore").
var _enviado := ""
## XP do fim da temporada que cada jogador ganhou (noites, colossos e vitória), para a tela do fim.
var bonus_fim := 0


# ---------------------------------------------------------------- tabelas

static func xp_para_subir(nivel: int) -> int:
	return 200 + 80 * (nivel - 1)


## XP total para chegar ao nível `nivel` (nível 1 = 0).
static func xp_total(nivel: int) -> int:
	var t := 0
	for n in range(1, nivel):
		t += xp_para_subir(n)
	return t


static func nivel_de_xp(xp: int) -> int:
	var n := 1
	while n < NIVEL_MAX and xp >= xp_total(n + 1):
		n += 1
	return n


## [XP dentro do nível, XP para o próximo] (no nível máximo, [0, 0]).
static func barra(xp: int) -> Vector2i:
	var n := nivel_de_xp(xp)
	if n >= NIVEL_MAX:
		return Vector2i.ZERO
	return Vector2i(xp - xp_total(n), xp_para_subir(n))


static func pontos_do_nivel(nivel: int) -> int:
	return maxi(0, nivel - 1)


## Os três galhos do ofício: {"combate": [...], "oficio": [...], "vila": [...]}.
static func galhos(oficio: String) -> Dictionary:
	var of: Dictionary = OFICIO.get(oficio, OFICIO["fundidor"])
	return {"combate": COMBATE_PROPRIO.get(oficio, COMBATE), "oficio": of["nos"], "vila": VILA}


static func nome_galho(oficio: String, g: String) -> String:
	if GALHO_PROPRIO.get(oficio, {}).has(g):
		return GALHO_PROPRIO[oficio][g]
	if g == "oficio":
		return "%s (%s)" % [NOMES_GALHO[g], OFICIO.get(oficio, OFICIO["fundidor"])["nome"]]
	return NOMES_GALHO[g]


static func cor_galho(oficio: String, g: String) -> Color:
	return COR_PROPRIA.get(oficio, {}).get(g, COR_GALHO[g])


## Nó pelo id ("c3", "o2", "v1") ou {} se não existir.
static func no(oficio: String, id: String) -> Dictionary:
	for g in galhos(oficio).values():
		for n in g:
			if n["id"] == id:
				return n
	return {}


static func custo_no(id: String) -> int:
	var i := int(id.substr(1)) - 1
	return CUSTO_NO[clampi(i, 0, CUSTO_NO.size() - 1)]


static func gastos(arvore: Array) -> int:
	var s := 0
	for id in arvore:
		s += custo_no(String(id))
	return s


## Só os nós válidos, com os pré-requisitos, sem passar dos pontos (para o que chega pela rede ou do disco).
static func limpar(oficio: String, arvore: Array, nivel: int) -> Array:
	var r: Array = []
	var pontos := pontos_do_nivel(nivel)
	for g in galhos(oficio).values():
		for n in g:
			if not arvore.has(n["id"]) or not reqs_ok(r, n["id"]):
				continue
			if gastos(r) + custo_no(n["id"]) > pontos:
				continue
			r.append(n["id"])
	return r


## Os nós que este nó pede já foram aprendidos?
static func reqs_ok(arvore: Array, id: String) -> bool:
	for k in REQ.get(int(id.substr(1)), []):
		if not arvore.has("%s%d" % [id.substr(0, 1), k]):
			return false
	return true


static func pode_aprender(oficio: String, arvore: Array, nivel: int, id: String) -> bool:
	if arvore.has(id) or no(oficio, id).is_empty():
		return false
	if not reqs_ok(arvore, id):
		return false
	return gastos(arvore) + custo_no(id) <= pontos_do_nivel(nivel)


## Soma de um efeito em todos os nós aprendidos.
static func mod(oficio: String, arvore: Array, chave: String) -> float:
	var s := 0.0
	for id in arvore:
		var n := no(oficio, String(id))
		if not n.is_empty():
			s += float(n["mods"].get(chave, 0.0))
	return s


static func tem_q2(oficio: String, arvore: Array) -> bool:
	return arvore.has("o3") and OFICIO.has(oficio)


# ---------------------------------------------------------------- partida e conta (deste computador)

## Entra numa partida: sem `id`, uma nova (nível 1, árvore vazia); com o id de uma guardada, retoma a classe, o nível
## e a árvore dela.
static func abrir_partida(id: String = "") -> void:
	partida_id = id if id != "" else "%08x%08x" % [randi(), randi()]
	var guardadas = Save.account.get("partidas")
	if not guardadas is Dictionary:
		guardadas = {}
		Save.account["partidas"] = guardadas
	# as que nem começaram (o jogo foi aberto e fechado) não ocupam lugar
	for vazia in guardadas.keys():
		if vazia != partida_id and String(guardadas[vazia].get("oficio", "")) == "":
			guardadas.erase(vazia)
	if not guardadas.has(partida_id):
		guardadas[partida_id] = {"oficio": "", "progresso": {}}
	guardadas[partida_id]["quando"] = Time.get_unix_time_from_system()
	var ids: Array = guardadas.keys()
	ids.sort_custom(func(x, y): return float(guardadas[x].get("quando", 0)) > float(guardadas[y].get("quando", 0)))
	for velha in ids.slice(PARTIDAS_GUARDADAS):
		guardadas.erase(velha)


## Saiu para o lobby: nenhum nível vale até a próxima partida começar.
static func fechar_partida() -> void:
	partida_id = ""
	_fora = {"oficio": "", "progresso": {}}


static func _partida() -> Dictionary:
	var guardadas = Save.account.get("partidas")
	if partida_id != "" and guardadas is Dictionary and guardadas.has(partida_id):
		return guardadas[partida_id]
	return _fora


static func _dados(oficio: String) -> Dictionary:
	var pr: Dictionary = _partida()["progresso"]
	if not pr.has(oficio) or not pr[oficio] is Dictionary:
		pr[oficio] = {"xp": 0, "arvore": []}
	return pr[oficio]


## Classe com que este jogador está nesta partida ("" se ainda não começou). Vale até o fim dela.
static func oficio_da_partida() -> String:
	return String(_partida().get("oficio", ""))


static func travar_oficio(oficio: String) -> void:
	_partida()["oficio"] = oficio


## Nível e árvore para o salvamento da temporada, e de volta: voltam os do momento em que ela foi salva. Salvamentos
## de antes de o nível ser da partida não têm isto: continuam com o nível que a classe tinha na conta.
static func xp_e_arvore(oficio: String) -> Dictionary:
	return _dados(oficio).duplicate(true)


static func retomar(salvo: Dictionary) -> void:
	abrir_partida(String(salvo.get("partida", "")))
	var of := String(salvo.get("oficio", Classes.PADRAO))
	travar_oficio(of)
	var d = salvo.get("progresso")
	if not d is Dictionary:
		if xp_de(of) > 0:
			return
		d = Dictionary(Save.account.get("progresso", {})).get(of)
	if d is Dictionary:
		_dados(of)["xp"] = int(d.get("xp", 0))
		_dados(of)["arvore"] = Array(d.get("arvore", [])).duplicate()


## Nível com que a temporada salva continua, para mostrar no lobby.
static func nivel_salvo(salvo: Dictionary) -> int:
	var d = salvo.get("progresso")
	if not d is Dictionary:
		d = Dictionary(Save.account.get("progresso", {})).get(String(salvo.get("oficio", "")))
	return nivel_de_xp(int(d.get("xp", 0))) if d is Dictionary else 1


## Classe e nível que este jogador tinha numa partida em que já esteve ({} = nunca esteve nela, ou faz tempo).
static func guardado(id: String) -> Dictionary:
	var guardadas = Save.account.get("partidas")
	if not guardadas is Dictionary or not guardadas.has(id) or not Game.OFICIOS.has(guardadas[id].get("oficio", "")):
		return {}
	var of := String(guardadas[id]["oficio"])
	return {"oficio": of, "nivel": nivel_de_xp(int(Dictionary(guardadas[id]["progresso"].get(of, {})).get("xp", 0)))}


## Nível em que começa quem entra pela primeira vez numa temporada que já anda.
static func nivel_atrasado(xp_do_anfitriao: int) -> int:
	return nivel_de_xp(int(xp_do_anfitriao * XP_ATRASADO))


## Testes e fotos: a classe com este XP e esta árvore na partida aberta.
static func definir(oficio: String, xp: int, arvore: Array = []) -> void:
	_dados(oficio)["xp"] = xp
	_dados(oficio)["arvore"] = arvore.duplicate()


static func xp_de(oficio: String) -> int:
	return int(_dados(oficio).get("xp", 0))


static func nivel(oficio: String) -> int:
	return nivel_de_xp(xp_de(oficio))


static func arvore_de(oficio: String) -> Array:
	var d := _dados(oficio)
	return limpar(oficio, Array(d.get("arvore", [])), nivel(oficio))


## XP do renome `r` para o seguinte: os primeiros vêm rápido, e uma temporada inteira rende uns 28.
static func xp_do_renome(r: int) -> int:
	return mini(300 + 60 * r, 1200)


## Todo o XP que este jogador já ganhou. As contas de antes começam com o que dá o renome que tinham
## (a soma dos níveis ganhos em cada ofício).
static func xp_conta() -> int:
	if not Save.account.has("xp_conta"):
		var antes := 0
		var pr = Save.account.get("progresso")
		if pr is Dictionary:
			for o in pr:
				antes += nivel_de_xp(int(pr[o].get("xp", 0))) - 1
		var soma := 0
		for r in antes:
			soma += xp_do_renome(r)
		Save.account["xp_conta"] = soma
	return int(Save.account["xp_conta"])


static func renome() -> int:
	return renome_de_xp(xp_conta())


static func renome_de_xp(xp: int) -> int:
	var r := 0
	while xp >= xp_do_renome(r):
		xp -= xp_do_renome(r)
		r += 1
	return r


## [XP dentro do renome atual, XP até o próximo], para a barra.
static func barra_renome() -> Vector2i:
	var xp := xp_conta()
	var r := 0
	while xp >= xp_do_renome(r):
		xp -= xp_do_renome(r)
		r += 1
	return Vector2i(xp, xp_do_renome(r))


## Classe escolhida na conta (a que entra na próxima partida).
static func oficio_escolhido() -> String:
	var o := String(Save.account.get("oficio", Classes.PADRAO))
	if not Game.OFICIOS.has(o) or not Save.is_unlocked(o):
		o = Classes.PADRAO
	return o


# ---------------------------------------------------------------- XP (anfitrião ou solo)

## Dá XP a um jogador. No anfitrião, o de um convidado é juntado e mandado pela rede.
func dar_xp(p, qtd: float) -> void:
	if Rede.cliente() or p == null or not is_instance_valid(p) or not p.is_in_group("players"):
		return
	if main.state != "playing" or main.preparo:
		return
	var n := int(round(qtd * mult()))
	if n <= 0:
		return
	# soma da temporada, para a tela do fim (fim_temporada.gd)
	p.set_meta("xp_temporada", int(p.get_meta("xp_temporada", 0)) + n)
	if p == main.player:
		ganhar(n)
	elif p.remoto:
		_pendente[p.peer_id] = int(_pendente.get(p.peer_id, 0)) + n


## XP que nasce neste computador (pesca, páginas do bestiário): vai direto para a conta daqui.
func xp_local(qtd: float) -> void:
	if main.state != "playing" or main.preparo:
		return
	var n := int(round(qtd * mult()))
	if n > 0:
		ganhar(n)


## XP igual para todos os jogadores da partida. `campo`: o feito que vem junto ("colossos", "fendas", "pedidos"...).
func dar_xp_todos(qtd: float, campo: String = "", quanto: int = 1) -> void:
	for p in main.get_tree().get_nodes_in_group("players"):
		dar_xp(p, qtd)
		if campo != "":
			feito(p, campo, quanto)


## Vindo do diário (abates, coleta, obras, aliados levantados).
func anotado(p, campo: String, valor: float) -> void:
	if XP.has(campo):
		dar_xp(p, float(XP[campo]) * valor)
	if campo == "abates":
		feito(p, campo, int(valor))


## Conta um feito para os objetivos das classes (classes.gd). No anfitrião, o de um convidado vai pela rede.
func feito(p, campo: String, n: int = 1) -> void:
	if Rede.cliente() or n <= 0 or p == null or not is_instance_valid(p) or not p.is_in_group("players"):
		return
	if main.state == "lost" or main.preparo:
		return
	if p == main.player:
		receber_feito(campo, n)
	elif p.remoto:
		var d: Dictionary = _feitos_pendentes.get_or_add(p.peer_id, {})
		d[campo] = maxi(int(d.get(campo, 0)), n) if campo in Classes.MAIOR else int(d.get(campo, 0)) + n


## Guarda o feito na conta deste computador e comemora a classe que ele liberou.
func receber_feito(campo: String, n: int) -> void:
	_sujo = true
	for id in Classes.somar(campo, n):
		_salvar(true)
		Fx.play("sino", -2.0, 0.0)
		main.hud.show_message("Classe nova liberada: %s!\n%s: feito. Ela está na seleção de classes da próxima partida." % [Game.OFICIOS[id]["nome"], Classes.OBJETIVOS[id]["texto"]], 6.0)


## Dificuldade e modificadores multiplicam o XP.
func mult() -> float:
	var m := float(main.dif().get("xp", 1.0)) if main.has_method("dif") else 1.0
	var no_desafio: bool = main.get("desafio") != null and main.desafio.ativo  # lá os modificadores da conta não valem
	for k in ["nevoa_densa", "sino_fragil"]:
		if Save.mod_active(k) and not no_desafio:
			m += 0.25
	return m


## XP do fim da temporada: noites, colossos e a vitória.
func fim_de_temporada(venceu: bool, noites: int, colossos: int) -> void:
	var total := noites * int(XP["noite_fim"]) + colossos * int(XP["colosso_fim"]) + (int(XP["vitoria"]) if venceu else 0)
	bonus_fim = int(round(total * mult()))
	var antes_estado: String = main.state
	var antes_preparo: bool = main.preparo
	main.state = "playing"
	main.preparo = false
	dar_xp_todos(total)
	if venceu:
		for p in main.get_tree().get_nodes_in_group("players"):
			feito(p, "noites", noites)
			feito(p, "colossos")
	main.state = antes_estado
	main.preparo = antes_preparo
	_enviar_pendentes()
	_salvar(true)


# ---------------------------------------------------------------- XP (cada computador guarda o seu)

## Soma XP à classe atual (e à conta: é o que faz o renome subir) e avisa quando sobe de nível.
func ganhar(n: int, na_conta: bool = true) -> void:
	if na_conta:
		Save.account["xp_conta"] = xp_conta() + n
	var of: String = main.player.oficio
	var antes := nivel(of)
	var d := _dados(of)
	d["xp"] = int(d.get("xp", 0)) + n
	_sujo = true
	var depois := nivel(of)
	main.player.nivel = depois
	if depois > antes:
		_subiu(of, depois)


func _subiu(of: String, nv: int) -> void:
	_salvar(true)
	Fx.play("sino", -4.0, 0.1)
	Festa.nivel(main, main.player)
	var livres := pontos_do_nivel(nv) - gastos(arvore_de(of))
	main.hud.show_message("%s chegou ao nível %d!\n%d ponto%s para a árvore de habilidades (%s)." % [Game.OFICIOS[of]["nome"], nv, livres, "" if livres == 1 else "s", Game.tecla("arvore")], 3.5)
	main.player.apply_loadout()


func _salvar(agora := false) -> void:
	if agora or _sujo:
		_sujo = false
		_salvar_t = 0.0
		Save.save_account()


## Convidado: chegou XP do anfitrião. `atrasado`: o de quem entrou no meio da partida (só vale nela, não no renome).
func receber_xp(n: int, atrasado: bool = false) -> void:
	if n > 0:
		ganhar(n, not atrasado)


func _enviar_pendentes() -> void:
	for peer in _pendente:
		var n := int(_pendente[peer])
		if n > 0 and Rede.host():
			Rede.sinal.rpc_id(int(peer), "xp", int(peer), [n])
	_pendente.clear()
	for peer in _feitos_pendentes:
		if Rede.host() and Rede.prontos.has(int(peer)):
			Rede.sinal.rpc_id(int(peer), "feitos", int(peer), [_feitos_pendentes[peer]])
	_feitos_pendentes.clear()


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	_envio_t += delta
	if _envio_t >= 1.5:
		_envio_t = 0.0
		_enviar_pendentes()
	_salvar_t += delta
	if _salvar_t >= 20.0:
		_salvar()
	var p = main.player
	if Rede.cliente():
		_sincronizar_convidado(p)
	else:
		p.nivel = nivel(p.oficio)


## Convidado: a classe, o nível e a árvore vão para o anfitrião quando mudam. Quem já esteve nesta partida volta com
## a classe que tinha nela.
func _sincronizar_convidado(p) -> void:
	if not main.pronto_na_rede:
		return
	if _enviado == "":
		p.oficio = oficio_da_partida() if Game.OFICIOS.has(oficio_da_partida()) else oficio_escolhido()
		travar_oficio(p.oficio)
		carregar(p)
		main._apply_cosmetic()  # o traje é o da classe desta partida
	var sig := "%s|%d|%s" % [p.oficio, p.nivel, ",".join(p.arvore)]
	if sig != _enviado:
		_enviado = sig
		Rede.acao.rpc_id(1, "progresso", [p.oficio, p.nivel, p.arvore, String(Save.account.get("id_conta", ""))])


## Põe no jogador deste computador o nível e a árvore que a classe dele tem nesta partida.
func carregar(p) -> void:
	p.nivel = nivel(p.oficio)
	p.arvore = arvore_de(p.oficio)
	p.apply_loadout()


## Anfitrião: o convidado mandou ofício, nível e árvore. A classe só muda antes de o sino tocar.
func receber_progresso(p, oficio: String, nv: int, arvore: Array, conta := "") -> void:
	nv = clampi(nv, 1, NIVEL_MAX)
	var chegou: bool = not p.has_meta("progresso_ok")
	if Game.OFICIOS.has(oficio) and oficio != p.oficio and (main.preparo or chegou):
		p.oficio = oficio
		p.skill_cd = 0.0
	if main.preparo or chegou:
		main.arma_da_classe(p)
	p.set_meta("progresso_ok", true)
	if conta != "":
		p.set_meta("id_conta", conta)
	if chegou:
		main.devolver_ao_convidado(p)
	p.nivel = nv
	p.arvore = limpar(p.oficio, arvore, nv)
	p.apply_loadout()
	if chegou and not main.preparo:
		alcancar(p)


## Anfitrião: quem chega no nível 1 com a temporada andando ganha de uma vez parte do XP do anfitrião.
func alcancar(p) -> void:
	var n := int(xp_de(main.player.oficio) * XP_ATRASADO)
	if p.nivel == 1 and n > 0 and p.has_meta("progresso_ok"):
		Rede.sinal.rpc_id(p.peer_id, "xp", p.peer_id, [n, true])


# ---------------------------------------------------------------- menus

## Árvore do jogador deste computador. Refazer é grátis, uma vez por partida.
## Na tela: a árvore desenhada (arvore_tela.gd), com nós que se clicam. Nos testes sem tela (menu.desvio),
## vira uma lista de botões, um por nó que dá para aprender.
func abrir_arvore(voltar: Callable = Callable(), foco: String = "") -> void:
	var p = main.player
	var of: String = p.oficio
	var nv := nivel(of)
	var arv := arvore_de(of)
	var fechar := voltar if voltar.is_valid() else Callable(main.menu, "close")
	if main.menu.desvio.is_valid() or not main.menu.is_inside_tree():
		var ops: Array = []
		var gs := galhos(of)
		for g in ["combate", "oficio", "vila"]:
			for nn in gs[g]:
				if pode_aprender(of, arv, nv, nn["id"]):
					ops.append(main._opt("%s  ·  aprender %s (%d pt): %s" % [nome_galho(of, g), nn["nome"], custo_no(nn["id"]), nn["desc"]],
						true, _aprender.bind(nn["id"], voltar), COR_GALHO[g]))
		ops.append(main._opt("Refazer a árvore (uma vez por partida: os pontos voltam)", pode_refazer() and not arv.is_empty(), _refazer.bind(voltar)))
		ops.append(main._opt("Voltar" if voltar.is_valid() else "Fechar", true, voltar))
		main.menu.open("Árvore de habilidades", "%s  ·  nível %d" % [Game.OFICIOS[of]["nome"], nv], ops, true)
		return
	main.menu.open("Árvore de habilidades", "", [], true)
	var tela: Array = ArvoreTela.criar(get_script(), of, arv, nv, xp_de(of),
		func(id): _aprender(id, voltar),
		_refazer.bind(voltar), pode_refazer(), voltar, fechar, foco)
	main.menu.list.add_child(tela[0])
	# a árvore inteira cabe sem rolar (o menu comum para em 62% da altura da tela)
	main.menu.call_deferred("_ajustar_altura", 0.8)
	if tela[1] != null:
		(tela[1] as Control).call_deferred("grab_focus")


func pode_refazer() -> bool:
	return main.preparo or not bool(_partida().get("refez", false))


func _aprender(id: String, voltar: Callable) -> void:
	var p = main.player
	var arv := arvore_de(p.oficio)
	if not pode_aprender(p.oficio, arv, nivel(p.oficio), id):
		return
	arv.append(id)
	_dados(p.oficio)["arvore"] = arv
	_salvar(true)
	carregar(p)
	Fx.play("bau")
	var n := no(p.oficio, id)
	for g in galhos(p.oficio):
		if n in galhos(p.oficio)[g]:
			Festa.aprende(main, p, cor_galho(p.oficio, g))
	main.hud.toast("Aprendido: %s.%s" % [n["nome"], (" Segunda habilidade na tecla %s!" % Game.tecla("skill2")) if n.get("q2", false) else ""])
	abrir_arvore(voltar, id)


func _refazer(voltar: Callable) -> void:
	var p = main.player
	_dados(p.oficio)["arvore"] = []
	if not main.preparo:
		_partida()["refez"] = true
	_salvar(true)
	carregar(p)
	main.hud.toast("Árvore refeita. Os pontos voltaram.")
	abrir_arvore(voltar)
