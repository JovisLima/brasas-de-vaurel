## Diário de bestiário: cada inimigo derrotado conta na conta do jogador. Na primeira vez abre a
## página com o lore; depois de algumas vitórias, a dica de como enfrentar. Abre com L ou pela pausa.
## No coop, o anfitrião avisa cada convidado de cada inimigo que caiu (todos aprendem juntos).
extends Node

const Elementos = preload("res://scripts/elementos.gd")

## Ordem das páginas: [id, nome, lore, dica, derrotas para liberar a dica].
const PAGINAS := [
	["enfumado", "Enfumado",
		"Fumaça da Névoa Funda que aprendeu a ter forma. Ninguém sabe se já foi gente; os velhos de Vaurel juram que eles cantarolam baixinho as cantigas do porto antes de atacar.",
		"Sozinho é fraco, mas vem em bando. Lute perto de um muro ou de uma torre-brasa e use o rolamento ({dash}) quando ele se encolher para o golpe.", 8],
	["rastejante", "Rastejante",
		"Fumaça que se enfiou num pote de barro rachado e saiu andando em patinhas finas. Corre pelas trilhas antes da onda e morde os calcanhares de quem ficou para trás.",
		"Morre com dois golpes, mas chega primeiro. Armadilhas ({build_trap}) nos portões da muralha cuidam deles antes de você.", 8],
	["cuspidor", "Cuspidor",
		"Tem uma bolsa de brasa inchada na garganta e cospe de longe. Os pescadores contam que dá para ouvir o borbulhar dele no meio da névoa.",
		"Ele para antes de cuspir. Feche a distância nesse instante; de perto ele quase não se defende. A funda do Batedor também alcança.", 8],
	["bruto", "Bruto",
		"Feito de várias fumaças grudadas. Pesado, lento e teimoso, vai direto ao que estiver na frente, seja muro, seja gente.",
		"O golpe dele é lento e empurra pouco. Ataque pelas costas enquanto outro jogador segura a atenção, ou use o golpe carregado.", 6],
	["bruto_elite", "Bruto Brasa-Negra",
		"Um Bruto que engoliu brasa do Sino. Vem no fim da noite, depois das outras levas, e os Enfumados andam atrás dele como cães atrás do dono.",
		"Aguenta muito e bate forte, mas é lento. Lute em grupo e use as torres-brasa. Derrubá-lo rende muita brasa.", 3],
	["pavio", "Pavio Apagado",
		"Encapuzado, e o capuz é um apagador de vela. Os Pavios vêm da Ordem que quer a névoa no escuro e não ligam para gente: querem apagar as torres.",
		"As torres não enxergam o Pavio. Fique de guarda perto delas; uma torre apagada volta sozinha depois de um tempo. Quanto mais torres na vila, mais Pavios vêm em cada leva.", 6],
	["sabotador", "Sabotador",
		"Anda descalço, enrolado em panos e cinza, e ninguém lembra de ter visto o rosto dele. A Ordem o manda na frente, sozinho, com um pé de cabra e uma ordem só: abrir o portão por dentro.",
		"Não aparece até chegar perto de alguém. Um golpe enquanto ele escala o muro o derruba, e um golpe na tranca o interrompe. Deixe alguém do lado de dentro na segunda leva.", 4],
	["abafador", "Abafador",
		"Forrou os punhos com o feltro dos sinos que calou. Onde ele pisa, o som morre a nove passos, e com o som vai a força de quem luta cantando, batendo ou rezando.",
		"No círculo dele as habilidades demoram a voltar. Atordoá-lo quebra o círculo por alguns segundos. O golpe é lento: role ({dash}) e bata pelas costas.", 4],
	["portador_cinza", "Portador de Cinza",
		"Carrega no turíbulo a cinza das vilas que a névoa levou. Diz que não queima ninguém: só devolve aos irmãos o que o fogo tirou deles.",
		"Cura e fortalece quem é da Ordem. Derrube-o primeiro. Um golpe forte ou um atordoamento no meio do gesto estraga a bênção.", 4],
	["irma_calada", "A Irmã Calada",
		"Tocava o sino de uma vila que não está mais no mapa. Na noite em que a névoa a levou, ela parou de tocar para ouvir melhor, e nunca mais disse uma palavra. Fala por sinais, e a Ordem inteira obedece.",
		"Nada do que ela faz tem som: leia os desenhos no chão. Saia do círculo quando ela puser o dedo nos lábios e, quando ela sumir, já role. Vencida, ela quer conversar.", 1],
	["vulto", "Vulto",
		"Um Enfumado que aprendeu a se desfazer. Some num sopro de névoa e volta a ter forma onde ninguém está olhando: atrás de você.",
		"Quando ele some, role ({dash}) para o lado e vire-se. Ele chega sem defesa, e de perto cai rápido. Lute de costas para um muro.", 6],
	["asa", "Asa-Fuligem",
		"Morcego de fuligem que sobe das chaminés da névoa. Não liga para muros nem portões: passa por cima e vai direto no Sino.",
		"É frágil: um golpe derruba. Deixe alguém de guarda no Sino e ponha torres-brasa perto dele, porque a muralha não segura as Asas.", 8],
	["lodinho", "Lodinho",
		"Pedaço de lama viva que se solta da Mãe-Lodo. Cada um quer voltar para ela.",
		"Derrube os filhotes rápido, antes que cerquem você. Fogo seca a Mãe-Lodo e evita que ela solte mais deles.", 8],
	["besourinho", "Besourinho-Raiz",
		"Cria do Besouro-Raiz, do tamanho de um cachorro. Anda em bando pelo Bosque Alto e pela Ilha do Bosque, roendo raiz e calcanhar com a mesma vontade.",
		"A mordida prende o pé por um instante (você fica lento). Não deixe três chegarem juntos: role para fora do bando e pegue um de cada vez.", 8],
	["bruto_pedra", "Bruto de Musgo",
		"Um Bruto que dormiu tanto tempo nos paredões do cânion que o musgo e a pedra grudaram nele. Por baixo, a mesma fumaça teimosa.",
		"Aguenta mais que o Bruto comum e é ainda mais lento. Golpe carregado nas costas, e saia da frente quando ele se encolher.", 6],
	["armadura_oca", "Armadura Oca",
		"Restos das armaduras de pedra que guardavam o Sino Velho. Não há ninguém dentro: só um fio de névoa que ainda lembra a ronda.",
		"Lenta e dura, bate forte. Só o golpe carregado interrompe o golpe dela. Lute em volta: ela demora a girar.", 6],
	["escorinha", "Escorinha",
		"Pingo de lava fria que caiu da Escória Viva e resolveu andar sozinho. Vive no Campo de Cinzas e na Forja Soterrada.",
		"Pesada como um Bruto pequeno. Espere o golpe passar e ataque; com o Traje de Brasa dá para lutar no fundo das Cinzas sem pressa.", 6],
	["ferrao_sal", "Ferrão-de-Sal",
		"Cria do Escorpião de Sal-Gema. Corre pelas Salinas e pela Garganta dos Ecos com o rabo erguido, e o sal do ferrão endurece as juntas de quem leva.",
		"A ferroada deixa você lento por dois segundos. É frágil: um golpe forte derruba. Ataque primeiro, antes que ele chegue.", 8],
	["rastejante_geada", "Rastejante de Geada",
		"Um Rastejante que se escondeu no gelo da Geleira e saiu coberto de geada. Onde ele morde, a pele gela.",
		"A mordida gela e deixa você lento. Na Geleira, use o Traje de Geada e não deixe que cerquem você.", 8],
	["cuspidor_geada", "Cuspidor de Geada",
		"O Cuspidor da Geleira engole neve em vez de brasa. A bola que ele cospe estoura em gelo e prende os pés de quem estiver perto.",
		"Ele para antes de cuspir: role para o lado e feche a distância. Levar a bola deixa você lento, então não fique parado.", 8],
	["sapinho", "Sapinho-Badalo",
		"Filhote do Sapo-Badalo, já com um sininho no papo. Coaxa no Charco do Lodo e cospe bolas de lodo que grudam nas botas.",
		"Cospe de longe e o lodo deixa você lento. A Capa do Charco ignora a lentidão. De perto ele quase não se defende.", 8],
	["lobo_fera", "Lobo de Bioma",
		"Lobos que beberam da névoa e ficaram com a cara da terra onde caçam: gelo no lombo na Geleira, brasa entre as pedras nas Cinzas, espinho e musgo no Bosque.",
		"Vêm em três e cercam. Fique de costas para uma árvore ou rocha e derrube um por vez; um golpe forte corta a mordida.", 8],
	["javali_fera", "Javali Couraçado",
		"A couraça cresce com o tempo: placas de pedra, de gelo ou de brasa, conforme o chão em que ele fuça.",
		"Abaixa a cabeça antes da investida. Role para o lado nesse instante e bata no flanco, onde a couraça não fecha.", 8],
	["besouro_fera", "Besouro-Chifre",
		"Do tamanho de uma carroça pequena, com um chifre que vira gente do avesso. O casco guarda o frio, o fogo ou o musgo do lugar.",
		"O casco aguenta muito e só o golpe carregado interrompe a chifrada. É lento para virar: ataque por trás.", 6],
	["fungo_fera", "Fungo Andante",
		"Ninguém plantou. Um dia o chapéu se ergueu da terra com braços e pernas de raiz, e desde então ronda à procura de quem pise nos filhotes.",
		"As garras soltam esporos que deixam lento. Lute aos poucos: bata, recue e espere os dois braços passarem.", 6],
	["ente", "Ente",
		"Árvore velha que a névoa acordou de mau humor. Anda sozinho, e os bichos menores abrem caminho.",
		"Dá duas garradas seguidas, e a segunda é a que dói. Role depois da primeira e bata pelas costas. Rende bastante brasa.", 3],
	["vulcao", "Gigante-Vulcão",
		"Uma montanha pequena que saiu andando do Campo de Cinzas, com a cratera ainda acesa nos ombros.",
		"Ergue os dois punhos bem alto antes de bater. Saia da frente e castigue enquanto ele se levanta. Melhor em grupo.", 2],
	["caranguejo", "Caranguejo-Rocha",
		"Parece pedra até a pedra abrir as pinças. Vive na beira do mar e nas Salinas.",
		"Empina antes de fechar as pinças. Bata nesse instante para interromper o golpe.", 8],
	["lagosta", "Lagosta-Rubra",
		"Saiu do mar para a terra porque lá embaixo ficou quente demais. Não está feliz com a mudança.",
		"As garras pesam: chegue pelo lado ou por trás, perto da cauda. Deixa carne boa para a panela.", 8],
	["casco_coral", "Casco-de-Coral",
		"Um besouro do fundo do mar que carrega um recife inteiro nas costas.",
		"Muito duro e muito lento. Só o golpe carregado interrompe a chifrada; dê a volta e tenha paciência.", 6],
	["peixe_homem", "Homem-Peixe",
		"Os pescadores juram que já foram gente do porto. Rondam o Charco e as praias em silêncio, e gritam só quando atacam.",
		"É rápido e pula em cima. Espere o bote, role para o lado e responda. Um golpe forte corta o ataque.", 6],
	["brumeiro", "Brumeiro",
		"Um redemoinho de névoa que aprendeu a fazer careta. Gosta de água parada e de assustar viajante.",
		"Frágil, mas o toque gela e deixa lento. Um ou dois golpes desfazem: não deixe três chegarem juntos.", 8],
	["aranha_musgo", "Aranha-Musgo",
		"Parece uma moita até a moita abrir oito olhos. Tece entre as raízes do Bosque e tem paciência de árvore.",
		"Salta em quem está a meia distância, e a picada deixa lento. Quando ela encolher as patas, role para o lado: depois do salto fica um instante parada.", 6],
	["planta_boca", "Boca-de-Raiz",
		"Nasceu onde a névoa regou o chão. Não sai do lugar, e por isso aprendeu a trazer a comida até ela.",
		"Cospe seiva que gruda, sempre onde você está. Ande em curva, chegue perto e corte: colado nela o cuspe é fácil de desviar.", 6],
	["espantalho", "Espantalho Oco",
		"Guardava a plantação de uma vila que não existe mais. Ninguém avisou a ele que pode parar.",
		"Os braços são compridos, e o golpe alcança mais do que parece. Espere a varrida passar antes de entrar.", 6],
	["vespa", "Vespa-Âmbar",
		"O ninho pende das árvores altas e zumbe como um sino longe. Quem ouve de perto já foi visto.",
		"Voa baixo e mergulha com o ferrão. É frágil: acerte logo depois do mergulho, uma de cada vez.", 8],
	["lagarto_gola", "Lagarto-de-Gola",
		"Abre a gola colorida para parecer maior. No Cânion todo mundo tenta parecer maior.",
		"Rápido e em grupo. Encoste numa parede de pedra para não ser cercado e interrompa a mordida com um golpe forte.", 8],
	["abutre", "Abutre da Garganta",
		"Segue os colossos de longe, esperando sobras. Quando a espera cansa, ele mesmo providencia.",
		"Mergulha de longe em linha reta. Saia da reta no último instante e bata enquanto ele retoma altura.", 6],
	["tatu_rocha", "Tatu-Rocha",
		"Come minério e usa o que sobra de armadura. Os mineiros da Pedreira contavam os túneis dele como aviso de veio bom.",
		"Investe de longe com o corpo inteiro. Só o golpe carregado interrompe o preparo; desvie e bata por trás.", 6],
	["golem_minerio", "Golem de Minério",
		"Ferro velho, cristal e pedregulho que o eco do Cânion juntou numa coisa só. Anda sozinho e deixa a estrada tremendo.",
		"Lento e muito duro. Os dois punhos sobem antes de cair: saia da frente e castigue. Rende brasa e pedra.", 3],
	["salamandra", "Salamandra de Brasa",
		"Dorme dentro das rachaduras quentes das Cinzas e acorda de mau humor quando alguém pisa no telhado.",
		"Cospe fogo onde você está. Não fique parado e chegue pelo lado, longe da boca.", 6],
	["morcego_cinza", "Morcego de Cinza",
		"Pendura-se nas árvores queimadas e se confunde com elas. Uma revoada inteira parece cinza caindo para cima.",
		"Cai com um golpe ou dois, mas vem em três. Uma habilidade de área resolve o bando.", 8],
	["serpente_sal", "Serpente de Sal",
		"Troca de pele uma vez por ano e deixa a antiga em pé nas Salinas, para assustar quem conta quantas são.",
		"Ergue o corpo e dá o bote de longe; a picada resseca e deixa lento. Role quando ela recuar a cabeça.", 6],
	["marujo_sal", "Marujo de Sal",
		"O navio encalhou, o mar foi embora, e a tripulação ficou esperando a maré. O sal cuidou deles.",
		"O braço de cristal pesa: o golpe é lento, mas dói. Bata duas vezes e recue.", 6],
	["ieti", "Ieti da Geleira",
		"Os moradores deixam lenha na trilha para ele. Ele não usa fogo, mas gosta que se lembrem.",
		"Muito forte, e o golpe gela e deixa lento. Lute em campo aberto, role para trás dele e não deixe que encurrale o grupo.", 3],
	["tigre_gelo", "Presa-de-Gelo",
		"As presas crescem a cada inverno, e na Geleira é sempre inverno.",
		"Encolhe as patas e salta longe. Role para o lado, nunca para trás, e só o golpe carregado corta o salto.", 5],
	["jacare_lodo", "Jacaré-Lodo",
		"Fica tão quieto no Charco que os cogumelos cresceram nas costas dele. Quem foi colher não voltou.",
		"Avança de repente com a boca aberta. Dê a volta: ele vira devagar, e o couro é bom.", 5],
	["mosquito", "Mosquitão do Charco",
		"Do tamanho de um cachorro e com a mesma educação à mesa.",
		"Pica e deixa lento, sempre em três. É muito frágil: derrube antes que os outros cheguem.", 8],
	["guardiao", "Guardião da Fenda",
		"Mora nas cavernas que se abrem na névoa por pouco tempo. Guarda baús que ninguém sabe quem deixou lá.",
		"A Fenda fecha com o tempo e ao anoitecer. Desça em grupo, derrube os servos primeiro e guarde a habilidade ({skill}) para o Guardião.", 2],
	["besouro_raiz", "Besouro-Raiz",
		"Chefe da Fenda na Ilha do Bosque. Carrega nas costas um bolo de raízes velhas e pedra com musgo, e no meio dele bate um coração de cristal lilás.",
		"As raízes aguentam muito pela frente. Dê a volta e bata no cristal das costas; ele é lento para girar.", 2],
	["escoria", "Escória Viva",
		"Chefe da Fenda na Ilha das Cinzas: lava fria e sucata derretida que aprendeu a andar. O braço é um cadinho rachado.",
		"Bate muito forte e devagar. Espere o golpe passar e ataque a rachadura acesa nas costas.", 2],
	["escorpiao_sal", "Escorpião de Sal-Gema",
		"Chefe da Fenda na Ilha da Geleira, de cristal de sal e casca gelada. O rabo carrega um bulbo lilás que brilha no escuro da caverna.",
		"É o mais rápido dos chefes da Fenda. Fique perto de um aliado e revezem a atenção dele.", 2],
	["sapo_badalo", "Sapo-Badalo",
		"Chefe da Fenda na Ilha do Charco. Engoliu um sino de bronze afundado e agora o papo dele toca quando ele salta.",
		"Os pulos empurram longe. Ataque logo depois que ele cair, antes do próximo salto.", 2],
	["capitao", "Capitão do Acampamento",
		"Todo acampamento da névoa tem um. Usa uma panela amassada como elmo e uma porta de casa amarrada no peito, restos de vilas que caíram.",
		"Derrube os guardas primeiro e lute com ele em grupo. Derrubá-lo rende muita brasa.", 3],
	["carapacu", "Carapaçu",
		"Primeiro colosso da temporada, um caranguejo do tamanho de um morro que desce da Geleira com um castelo em ruínas nas costas. O sino da torre ainda balança a cada passo. Dizem que era de uma vila que não o tocou a tempo.",
		"A concha absorve o dano até rachar. Golpes pesados racham mais rápido, e o ponto fraco brilha nas costas (+50% de dano). Deixa Escamas de Geada para o traje do Ivo.", 2],
	["eco", "Eco-de-Pedra",
		"Gigante de rocha da Garganta dos Ecos, com um arco do cânion nas costas e pinheiros que ainda crescem nele. Os paredões repetem tudo, e ele aprendeu a gritar de volta: cada rugido ainda ecoa nas pedras dias depois.",
		"Saia dos círculos no chão: é onde os pedregulhos dele caem. Quando ele parar para puxar o ar, acerte a fenda acesa nas costas dele: o rugido volta para dentro e ele fica tonto, levando dano em dobro.", 2],
	["mae_lodo", "Mãe-Lodo",
		"Um lago de lama que resolveu andar: uma fera de quatro patas, com uma coroa de raízes e, no lombo, bolsas de seiva onde dormem as crias. Por onde passa, o chão fica mole e as botas grudam.",
		"Ao perder vida ela se divide em Lodinhos, a menos que esteja seca pelo fogo. Leve a luta para perto das torres-brasa: o disparo delas queima e seca a lama. As bolsas acesas no lombo são o ponto fraco (+50% de dano).", 2],
	["tecelao", "O Tecelão de Cinza",
		"Tece fios de cinza entre as pedras e puxa Enfumados de qualquer lado da névoa.",
		"Enquanto houver fios-âncora ele não sente dor. Quebre as âncoras primeiro, de preferência com o grupo dividido. Deixa Fios de Brasa para o traje do Ivo.", 2],
	["arauto", "Arauto de Ferrugem",
		"Uma armadura vazia, com um sino rachado no lugar do peito, uma fornalha nas costas e um leque de trombetas acesas. O som dele embaralha a cabeça de quem chega perto.",
		"Perto dele os controles se invertem. Toque o Sino-Brasa ({interact}) para afinar o som e deixá-lo vulnerável. A fornalha das costas é o ponto fraco (+50% de dano).", 2],
	["silencio", "O Silêncio",
		"Um dragão de sombra que usa as asas como manto, com um sino rachado no peito e uma única brasa presa nas costas. É o fim de toda canção: apaga as luzes e abafa o som enquanto vive.",
		"Chefe final da noite 20, em três atos. O Véu: só sente dor depois de 4 toques do sino reforjado ({interact}); fuja do círculo da Onda Muda. Os Sinos Mudos: quebre os três sinos negros em volta dele, senão ele quase não sente dor e se refaz. A Última Badalada: enfurece, o véu volta (mais 2 toques) e chama Enfumados. Junte os 4 fragmentos antes da noite 20.", 2],
]

## As feras que existem em mais de um bioma dividem a página (e a contagem) da família.
const FAMILIAS := {
	"lobo_gelo": "lobo_fera", "lobo_brasa": "lobo_fera", "lobo_musgo": "lobo_fera",
	"javali_gelo": "javali_fera", "javali_brasa": "javali_fera", "javali_musgo": "javali_fera",
	"besouro_gelo": "besouro_fera", "besouro_brasa": "besouro_fera", "besouro_musgo": "besouro_fera",
	"fungo_gelo": "fungo_fera", "fungo_musgo": "fungo_fera",
	"ente_gelo": "ente", "ente_brasa": "ente", "ente_musgo": "ente",
}

var main


func contagem() -> Dictionary:
	var c = Save.account.get("bestiario")
	if not c is Dictionary:
		c = {}
		Save.account["bestiario"] = c
	return c


func derrotas(id: String) -> int:
	return int(contagem().get(FAMILIAS.get(id, id), 0))


func pagina(id: String) -> Array:
	id = FAMILIAS.get(id, id)
	for p in PAGINAS:
		if p[0] == id:
			return p
	return []


func liberadas() -> int:
	var n := 0
	for p in PAGINAS:
		if derrotas(p[0]) > 0:
			n += 1
	return n


## Anfitrião (ou solo): conta para si e avisa os convidados.
func inimigo_caiu(kind: String) -> void:
	registrar(kind)
	if Rede.host():
		Rede.a_todos(&"sinal", ["bestiario", 1, [kind]])


## Conta mais uma derrota. Avisa quando abre a página ou a dica.
func registrar(kind: String) -> void:
	kind = FAMILIAS.get(kind, kind)
	var p := pagina(kind)
	if p.is_empty():
		return
	var c := contagem()
	var n := int(c.get(kind, 0)) + 1
	c[kind] = n
	if n == 1:
		Save.save_account()
		if main != null and main.hud != null:
			main.hud.toast("Bestiário: nova página, %s. Aperte {bestiario} para ler." % p[1])
			main.progressao.xp_local(main.ProgressaoScript.XP["pagina"])
	elif n == int(p[4]):
		Save.save_account()
		if main != null and main.hud != null:
			main.hud.toast("Bestiário: dica nova sobre %s ({bestiario}). Agora você bate %d%% mais forte nele." % [p[1], int(round((BONUS_DOMINADO - 1.0) * 100.0))])
			main.progressao.xp_local(main.ProgressaoScript.XP["pagina"])


## Página completa (dica liberada): quem conhece o inimigo bate mais forte nele.
const BONUS_DOMINADO := 1.1


func dominado(kind: String) -> bool:
	var p := pagina(kind)
	return not p.is_empty() and derrotas(kind) >= int(p[4])


func bonus_dano(kind: String) -> float:
	return BONUS_DOMINADO if dominado(kind) else 1.0


# ---------------------------------------------------------------- telas

func abrir(voltar: Callable = Callable()) -> void:
	var ops: Array = []
	for p in PAGINAS:
		var n := derrotas(p[0])
		if n <= 0:
			ops.append(main._opt("???  ·  ainda não derrotado", true, Callable(), Color(0.6, 0.56, 0.52)))
			ops[-1]["parado"] = true
			ops[-1]["previa"] = {"criatura": _modelo(p[0]), "sombra": true}
			continue
		var dica := "dica liberada" if n >= int(p[4]) else "dica em %d derrotas" % (int(p[4]) - n)
		ops.append(main._opt("%s  ·  %d derrotado%s  ·  %s" % [p[1], n, "" if n == 1 else "s", dica], true, abrir_pagina.bind(p[0], voltar), Color(1.0, 0.88, 0.7)))
		ops[-1]["previa"] = {"criatura": _modelo(p[0])}
	ops.append(main._opt("Voltar" if voltar.is_valid() else "Fechar", true, voltar))
	main.menu.open("Bestiário", "%d de %d páginas. Cada inimigo derrotado conta aqui, de uma temporada para outra." % [liberadas(), PAGINAS.size()], ops, true)


func abrir_pagina(id: String, voltar: Callable = Callable()) -> void:
	var p := pagina(id)
	var n := derrotas(id)
	var texto := "%s\n\n%s\n\nDerrotados: %d" % [p[2], _elemento(id), n]
	if n >= int(p[4]):
		texto += "\n\nDica: %s" % p[3]
	else:
		texto += "\n\nDica: derrote mais %d para descobrir." % (int(p[4]) - n)
	var volta: Dictionary = main._opt("Voltar ao bestiário", true, abrir.bind(voltar))
	volta["previa"] = {"criatura": _modelo(id)}
	volta["volta"] = true
	main.menu.open(p[1], texto, [volta], true)


## Linha do elemento: o que funciona contra ele. As famílias mudam com a terra, e os colossos com o tempo do dia.
static func _elemento(id: String) -> String:
	if id.ends_with("_fera") or id == "ente":
		return "Elemento: o da terra em que vive (Terra no Bosque, Gelo na Geleira, Fogo nas Cinzas)."
	var t := Elementos.texto_alvo(Elementos.do_inimigo(id))
	if Elementos.NOME_VARIANTE.has(id):
		t += "\nO tempo do dia pode trocar o elemento dele: chuva traz Água, trovoada Raio, nevasca Gelo, chuva de cinzas Fogo e neblina Sombra."
	return t


## A criatura que aparece no quadro ao lado (as famílias mostram a do Bosque).
static func _modelo(id: String) -> String:
	return String({"lobo_fera": "lobo_musgo", "javali_fera": "javali_musgo", "besouro_fera": "besouro_musgo", "fungo_fera": "fungo_musgo", "ente": "ente_musgo"}.get(id, id))
