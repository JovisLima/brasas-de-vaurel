## Primeira temporada guiada: na primeira temporada da conta, o objetivo da vez segue uma trilha de etapas
## que apresenta os sistemas um de cada vez (machado, coleta, defesa, noite, árvore, exploração, Sino, colosso).
## A ordem é a que dá para cumprir: o Sino nível 2 pede cinza-viva, que só sai da Fenda (dia 3) e dos pedidos.
## Cada etapa cumprida dá XP e um cartão "Novo:" explicando o que se abriu. Enquanto ela vale:
##  - o que aparece todo dia (Fenda, pedidos, Caravana, clima, resgates, eventos) estreia aos poucos (ESTREIA);
##  - a HUD só mostra cada espaço quando ele passa a servir para algo (hud.mostrar_aos_poucos);
##  - uma seta (marca_guia.gd) aponta o alvo da etapa.
## Depois da última etapa (ou no fim da temporada) a conta fica com "guiada_feita" e tudo volta ao normal.
## Só no jogo solo e no anfitrião, e nunca no Desafio da Semana nem no Modo Sem Fim. O convidado novato
## acompanha a etapa do anfitrião (vem na foto rápida, "guia").
extends Node

const XP_ETAPA := 60.0

## [id, título, texto do cartão "Novo:" ao cumprir]. O texto do objetivo sai de _texto(id).
const ETAPAS := [
	["ferramenta", "Faça um machado",
		"Ferramentas: o machado fica na secundária e tira mais material a cada golpe. {trocar_arma} troca de arma."],
	["coleta", "Junte madeira e pedra",
		"Construções: muros e torres seguram os Enfumados. Com 10 madeira, a Nena também faz a sua primeira armadura."],
	["defesa", "Erga uma defesa",
		"A noite: os Enfumados atacam portões e torres. Segure até o amanhecer."],
	["noite", "Sobreviva à primeira noite",
		"Árvore de habilidades: cada nível dá um ponto para gastar nela."],
	["arvore", "Aprenda uma habilidade",
		"Exploração: cada terra tem 3 Pilares de Brasa, 3 peças e um Portal do Guardião. O minimapa mostra as pistas."],
	["pilar", "Acenda um Pilar de Brasa",
		"Sino-Brasa: com mais nível ele ganha vida e libera a Serraria e a Pedreira."],
	["sino", "Melhore o Sino-Brasa",
		"Colossos: eles sobem dos ninhos e vão direto ao Sino. Vá ao encontro deles antes que cheguem."],
	["colosso", "Derrote o primeiro colosso", ""],
]

## Dia em que cada novidade diária aparece pela primeira vez na temporada guiada (fora dela, vale a regra normal).
## A noite 4 é do primeiro colosso; o que fica para o dia 5 chega depois dele.
const ESTREIA := {"fenda": 3, "pedido": 3, "clima": 3, "caravana": 4, "resgate": 5, "evento": 5}

const MACHADO := "machado_madeira"
const COLETA := {"madeira": 20, "pedra": 10}

var main
var etapa := 0
var ativa := false
var _marcas := {}
var _t := 0.0


func _pode() -> bool:
	return not bool(Save.account.get("guiada_feita", false)) and not main.desafio.ativo and not main.sem_fim


func iniciar() -> void:
	ativa = not Rede.cliente() and _pode()
	etapa = 0
	_marcas.clear()


## Temporada salva no meio da guiada: continua da mesma etapa (-1 = ela não estava valendo).
func retomar(n: int) -> void:
	_marcas.clear()
	etapa = maxi(n, 0)
	ativa = n >= 0 and not Rede.cliente() and _pode()


## Vai no salvamento e na foto da rede.
func foto() -> int:
	return etapa if ativa else -1


## Convidado: acompanha a etapa do anfitrião, se a conta dele também for de novato.
func aplicar_rede(n: int) -> void:
	if n < 0:
		if ativa and etapa == ETAPAS.size() - 1 and main.day > 4:
			terminar()
		ativa = false
		return
	if not ativa:
		ativa = _pode()
		etapa = n
	elif n > etapa:
		_cartao(ETAPAS[n - 1])
		etapa = n


## Quem está aprendendo: a temporada guiada de uma conta que ainda não a terminou, já antes de o sino tocar.
func novato() -> bool:
	return ativa or (main.preparo and _pode())


## Esta novidade ainda não estreou?
func adiar(id: String) -> bool:
	return ativa and main.day < int(ESTREIA.get(id, 0))


## Algo aconteceu que conta para uma etapa (ex.: "colosso").
func marcar(id: String) -> void:
	_marcas[id] = true


func _id() -> String:
	return String(ETAPAS[etapa][0]) if ativa and etapa < ETAPAS.size() else ""


func cumprida(id: String) -> bool:
	match id:
		"ferramenta":
			# a arma da classe não conta: o passo é forjar a primeira secundária
			var outra: String = main.player.secundaria()
			return outra != "" and int(Game.WEAPONS[outra]["coleta"]) >= 2
		"coleta":
			return COLETA.keys().all(func(k): return Game.total(k) >= int(COLETA[k])) or cumprida("defesa")
		"defesa":
			return not get_tree().get_nodes_in_group("structures").is_empty() or not get_tree().get_nodes_in_group("traps").is_empty() or main.day >= 2
		"noite":
			return main.day >= 2
		"arvore":
			return not main.player.arvore.is_empty()
		"pilar":
			for s in Game.unlocks:
				if String(s).begins_with("pilar:"):
					return true
			return false
		"sino":
			return main.bell.level >= 2
		"colosso":
			return _marcas.has("colosso") or Game.fragments > 0  # as marcas não vão no salvamento
	return false


## "madeira 3/5, pedra 1/3": o que já há do que a etapa pede.
func _contagem(custo: Dictionary) -> String:
	var p: PackedStringArray = []
	for k in custo:
		p.append("%s %d/%d" % [Game.NOMES_ESTOQUE.get(k, k), mini(Game.total(k), int(custo[k])), int(custo[k])])
	return ", ".join(p)


func _texto(id: String) -> String:
	var e := Game.tecla("interact")
	match id:
		"ferramenta":
			var custo: Dictionary = Game.WEAPONS[MACHADO]["custo"]
			if Game.can_pay(custo):
				return "Você já tem o material. Fale com Ivo Malho (%s) e forje o Machado de Madeira." % e
			return "Pegue galhos e pedrinhas do chão (%s) para o Machado de Madeira: %s." % [e, _contagem(custo)]
		"coleta":
			return "Golpeie árvores e pedras, dentro ou fora da muralha: %s." % _contagem(COLETA)
		"defesa":
			return "Vá até um portão e aperte %s para erguer um muro (%s) ou %s para uma torre-brasa (%s). A torre gasta munição, que o Ivo fabrica." % [
				Game.tecla("build_wall"), Game.cost_text("muro"), Game.tecla("build_tower"), Game.cost_text("torre")]
		"noite":
			if not main.is_night:
				return "A névoa sobe quando o dia acabar. Até lá, junte mais material ou faça uma armadura com a Nena."
			return "Defenda os portões até o amanhecer. %s rola, %s usa a habilidade e %s bebe o Frasco de Brasa." % [
				Game.tecla("dash"), Game.tecla("skill"), Game.tecla("frasco")]
		"arvore":
			return "Aperte %s e escolha uma habilidade na árvore da sua classe." % Game.tecla("arvore")
		"pilar":
			return "Siga uma estrada para fora da muralha, ache um Pilar de Brasa e acenda (%s). Custa %s, que sai dos Enfumados e dos baús." % [
				e, Game.cost_str(main.exploracao.CUSTO_PILAR)]
		"sino":
			var c: Dictionary = main.custo_vila(Game.BELL_LEVELS[1]["custo"])
			if Game.can_pay(c):
				return "Você já tem o material. Fale com o Sino (%s) e suba para o nível 2." % e
			if Game.total("cinza") >= int(c["cinza"]):
				return "Para o nível 2: %s." % _contagem(c)
			return "Para o nível 2: %s. A cinza-viva vem do baú da Fenda na Névoa, que se abre no dia 3, e dos pedidos do Quadro." % _contagem(c)
	return "Ele sobe na noite 4. Melhore portões e torres (%s) e vá ao encontro dele." % Game.tecla("melhorar")


## [título, texto] da etapa atual, ou [] quando não está guiando.
func objetivo() -> Array:
	if _id() == "":
		return []
	return ["%s  (%d/%d)" % [ETAPAS[etapa][1], etapa + 1, ETAPAS.size()], _texto(_id())]


## Onde fica o que a etapa pede (marca_guia.gd põe a seta em cima), ou null.
func alvo() -> Node3D:
	var pos: Vector3 = main.player.global_position
	match _id():
		"ferramenta":
			var custo: Dictionary = Game.WEAPONS[MACHADO]["custo"]
			if Game.can_pay(custo):
				return main.ivo
			var falta_madeira: bool = Game.total("madeira") < int(custo["madeira"])
			var falta_pedra: bool = Game.total("pedra") < int(custo["pedra"])
			return main.coleta_chao.mais_perto(pos, "" if falta_madeira and falta_pedra else ("galho" if falta_madeira else "pedrinha"))
		"defesa":
			var melhor: Node3D = null
			for g in get_tree().get_nodes_in_group("portoes"):
				if melhor == null or g.global_position.distance_to(pos) < melhor.global_position.distance_to(pos):
					melhor = g
			return melhor
		"sino":
			return main.bell if Game.can_pay(main.custo_vila(Game.BELL_LEVELS[1]["custo"])) else null
	return null


func _cartao(e: Array) -> void:
	Fx.play("sino", -4.0, 0.0)
	var novo := String(e[2])
	main.hud.show_message("Etapa cumprida: %s  (+%d XP)%s" % [e[1], int(XP_ETAPA), ("\nNovo: " + novo) if novo != "" else ""], 6.0)


func _process(delta: float) -> void:
	if not ativa or Rede.cliente() or main.preparo or main.state != "playing" or main.tutorial.ativo():
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	# várias etapas podem já estar cumpridas (quem joga rápido): avança uma por vez, com o cartão de cada
	if etapa < ETAPAS.size() and cumprida(String(ETAPAS[etapa][0])):
		var e: Array = ETAPAS[etapa]
		etapa += 1
		main.progressao.dar_xp_todos(XP_ETAPA)
		_cartao(e)
		if etapa >= ETAPAS.size():
			terminar()


func terminar() -> void:
	if not ativa:
		return
	ativa = false
	Save.account["guiada_feita"] = true
	Save.save_account()
