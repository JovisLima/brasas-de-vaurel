## Primeira temporada guiada: na primeira temporada da conta, o objetivo da vez segue uma trilha de etapas
## que apresenta os sistemas um de cada vez (coleta, Sino, defesa, noite, exploração, árvore, colosso).
## Cada etapa cumprida dá XP e um cartão "Novo:" explicando o que se abriu. Depois da última (ou ao fim da
## temporada) a conta fica com "guiada_feita" e as próximas temporadas usam o objetivo normal.
## Só no jogo solo e no anfitrião, e nunca no Desafio da Semana nem no Modo Sem Fim.
extends Node

const XP_ETAPA := 60.0

## [id, título, texto do objetivo, texto do cartão "Novo:" ao cumprir]
const ETAPAS := [
	["ferramenta", "Faça um machado", "Você chegou quase sem nada. Pegue galhos e pedrinhas do chão (E) ou bata em árvores e pedras (3 golpes = 1 material). Com 5 madeira e 3 pedra, o Ivo forja o Machado de Madeira.",
		"Ferramentas: com o machado, cada golpe tira material na hora. Ferramentas melhores tiram mais."],
	["coleta", "Junte madeira e pedra", "Golpeie árvores e pedras (qualquer uma do mapa) até ter 20 madeira e 10 pedra.",
		"Melhorar o Sino-Brasa: fale com o Sino (E) para subir de nível e ganhar vida e plantas novas."],
	["sino", "Melhore o Sino-Brasa", "Fale com o Sino (E) e suba para o nível 2.",
		"Construções: aperte B para erguer torres e armadilhas perto dos portões."],
	["torre", "Erga uma defesa", "Aperte B e construa uma torre ou armadilha perto de um portão.",
		"A noite: os Enfumados atacam portões e torres. Segure até o amanhecer."],
	["noite", "Sobreviva à primeira noite", "Quando a névoa subir, defenda os portões até o dia 2.",
		"Exploração: cada terra tem 3 Pilares de Brasa, 3 peças e um Portal do Guardião. O minimapa mostra as pistas."],
	["pilar", "Acenda um Pilar de Brasa", "Explore fora da muralha e acenda um Pilar de Brasa (E).",
		"Árvore de habilidades: cada nível dá pontos. Aperte K para aprender."],
	["arvore", "Aprenda uma habilidade", "Aperte K e escolha uma habilidade na árvore da sua classe.",
		"Colossos: eles sobem dos ninhos e vão direto ao Sino. Vá ao encontro deles antes que cheguem."],
	["colosso", "Derrote o primeiro colosso", "Prepare-se e vença o colosso que sobe na noite dele.",
		""],
]

var main
var etapa := 0
var ativa := false
var _marcas := {}
var _t := 0.0


func iniciar() -> void:
	ativa = not Rede.cliente() and not bool(Save.account.get("guiada_feita", false)) and not main.desafio.ativo and not main.sem_fim
	etapa = 0
	_marcas.clear()


## Algo aconteceu que conta para uma etapa (ex.: "colosso").
func marcar(id: String) -> void:
	_marcas[id] = true


func cumprida(id: String) -> bool:
	match id:
		"ferramenta":
			return int(Game.WEAPONS[main.player.weapon_id]["coleta"]) >= 2  # a espada do Baluarte não conta: lenha é com machado
		"coleta":
			return Game.total("madeira") >= 20 and Game.total("pedra") >= 10 or main.bell.level >= 2
		"sino":
			return main.bell.level >= 2
		"torre":
			return not get_tree().get_nodes_in_group("structures").is_empty() or not get_tree().get_nodes_in_group("traps").is_empty()
		"noite":
			return main.day >= 2
		"pilar":
			for s in Game.unlocks:
				if String(s).begins_with("pilar:"):
					return true
			return false
		"arvore":
			return not main.player.arvore.is_empty()
		"colosso":
			return _marcas.has("colosso")
	return false


## [título, texto] da etapa atual, ou [] quando não está guiando.
func objetivo() -> Array:
	if not ativa or etapa >= ETAPAS.size():
		return []
	var e: Array = ETAPAS[etapa]
	return ["%s  (%d/%d)" % [e[1], etapa + 1, ETAPAS.size()], e[2]]


func _process(delta: float) -> void:
	if not ativa or main.preparo or main.state != "playing":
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
		Fx.play("sino", -4.0, 0.0)
		var novo := String(e[3])
		main.hud.show_message("Etapa cumprida: %s  (+%d XP)%s" % [e[1], int(XP_ETAPA), ("\nNovo: " + novo) if novo != "" else ""], 6.0)
		if etapa >= ETAPAS.size():
			terminar()


func terminar() -> void:
	if not ativa:
		return
	ativa = false
	Save.account["guiada_feita"] = true
	Save.save_account()
