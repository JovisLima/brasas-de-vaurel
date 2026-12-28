## Pedidos dos moradores: a cada amanhecer (do dia 2 em diante) alguém da vila prega um pedido no
## Quadro de Pedidos, ao lado do Sino-Brasa. Vale até o próximo amanhecer e paga em brasa e material.
##   entregar: trazer material do estoque até o quadro (E para entregar);
##   cacar: derrotar inimigos (conta sozinho);
##   visitar: levar uma tocha até uma região do mapa (conta quando alguém chega lá).
## O anfitrião (ou o jogo solo) decide tudo; o convidado recebe o pedido na fotografia lenta.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")

const QUADRO_POS := preload("res://scripts/planta_vila.gd").QUADRO_PEDIDOS
## Quem pede (os moradores resgatados entram na lista quando chegam à vila).
const QUEM := ["Ivo Malho", "Nena Couraça", "Mestra Ilda", "Pipa Faísca"]
## [recurso, quantidade base] dos pedidos de entrega.
const ENTREGAS := [["madeira", 30], ["pedra", 24], ["sal", 10], ["peixe", 4]]
const FALAS := {
	"entregar": "\"Preciso de %d %s até amanhã. Deixe no quadro, que eu pago bem.\"",
	"cacar": "\"Os Enfumados estão rondando demais. Derrube %d deles e a vila agradece.\"",
	"visitar": "\"Leve esta tocha até %s e acenda o marco de lá. Dizem que afasta a névoa.\"",
}
const RAIO_VISITA := 10.0

var main
var quadro: Node3D
## Pedido do dia: {} se não houver.
var atual: Dictionary = {}


class Ponto extends Node3D:
	var hit_radius := 1.0


func _ready() -> void:
	quadro = Ponto.new()
	main.add_child(quadro)
	quadro.global_position = QUADRO_POS
	quadro.rotation.y = -0.15
	# quadro de pedidos do Tripo (vil_quadro.glb): tábua com papéis pregados e telhadinho
	Tripo.objeto(quadro, "vil_quadro", Vector3(0, 2.4, 0))
	Util.sign_label(quadro, "Quadro de Pedidos  (F)", Vector3(0, 2.9, 0))


func ativo() -> bool:
	return not atual.is_empty() and not bool(atual.get("feita", false))


## Anfitrião: novo pedido ao amanhecer.
func sortear(dia: int, rng: RandomNumberGenerator) -> void:
	atual = {}
	if dia < 2:
		return
	var quem: Array = QUEM.duplicate()
	for id in main.resgates.na_vila:
		quem.append(String(main.resgates.PESSOAS[id]["nome"]))
	var tipos := ["entregar", "cacar", "visitar"]
	var tipo: String = tipos[rng.randi() % tipos.size()]
	var p := {"tipo": tipo, "quem": quem[rng.randi() % quem.size()], "prog": 0, "feita": false}
	match tipo:
		"entregar":
			var e: Array = ENTREGAS[rng.randi() % ENTREGAS.size()]
			p["alvo"] = e[0]
			p["qtd"] = int(round(float(e[1]) * (1.0 + 0.04 * dia)))
		"cacar":
			p["alvo"] = "inimigos"
			p["qtd"] = 8 + dia
		"visitar":
			var ops: Array = []
			for r in main.regioes:
				# só regiões sem frio/calor e fora da névoa que já subiu
				if String(r.get("clima", "")) == "" and not main.na_nevoa(r["centro"]):
					ops.append(r)
			if ops.is_empty():
				p["tipo"] = "cacar"
				p["alvo"] = "inimigos"
				p["qtd"] = 8 + dia
			else:
				var r: Dictionary = ops[rng.randi() % ops.size()]
				p["alvo"] = r["nome"]
				p["pos"] = r["centro"]
				p["qtd"] = 1
	p["brasa"] = 6 + dia / 2
	p["extra"] = ["madeira", "pedra", "sal"][rng.randi() % 3] if p["tipo"] != "entregar" or p["alvo"] == "peixe" else ("sal" if p["alvo"] != "sal" else "pedra")
	p["extra_qtd"] = 4 + dia / 3 if p["extra"] == "sal" else 8 + dia / 2
	atual = p


func texto() -> String:
	if atual.is_empty():
		return ""
	var nome_alvo: String = Game.NOMES_ESTOQUE.get(atual["alvo"], atual["alvo"]) if atual["tipo"] == "entregar" else String(atual["alvo"])
	match String(atual["tipo"]):
		"entregar":
			return "Trazer %d %s ao Quadro" % [int(atual["qtd"]), nome_alvo.to_lower()]
		"cacar":
			return "Derrotar %d Enfumados (%d/%d)" % [int(atual["qtd"]), int(atual["prog"]), int(atual["qtd"])]
		"visitar":
			return "Levar a tocha até %s" % nome_alvo
	return ""


## Brasa, um material e 1 cinza-viva (o Sino pede cinza-viva para subir de nível).
func recompensa() -> Dictionary:
	var r := {"brasa": int(atual["brasa"]), String(atual["extra"]): int(atual["extra_qtd"])}
	r["cinza"] = int(r.get("cinza", 0)) + 1
	return r


func fala() -> String:
	var t: String = FALAS[atual["tipo"]]
	match String(atual["tipo"]):
		"entregar":
			return t % [int(atual["qtd"]), String(Game.NOMES_ESTOQUE.get(atual["alvo"], atual["alvo"])).to_lower()]
		"cacar":
			return t % int(atual["qtd"])
	return t % String(atual["alvo"])


# ---------------------------------------------------------------- andamento (anfitrião)

func inimigo_caiu(e) -> void:
	if ativo() and atual["tipo"] == "cacar" and not e.is_colossus:
		atual["prog"] = int(atual["prog"]) + 1
		if int(atual["prog"]) >= int(atual["qtd"]):
			_concluir()


func _process(_delta: float) -> void:
	if Rede.cliente() or main == null or main.state != "playing" or not ativo() or atual["tipo"] != "visitar":
		return
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, atual["pos"]) < RAIO_VISITA:
			Festa.chegada(main, p.global_position)
			_concluir()
			return


func abrir(who) -> void:
	var ops: Array = []
	var txt := ""
	if atual.is_empty():
		txt = "Ainda não há pedidos. A cada amanhecer alguém da vila prega um aqui."
	elif bool(atual["feita"]):
		txt = "Pedido de hoje cumprido! Amanhã tem outro."
	else:
		txt = "%s\nPedido de %s. Vale até o próximo amanhecer." % [fala(), atual["quem"]]
		var ficha := {"titulo": texto(), "tipo": "Pedido de %s" % atual["quem"]}
		if atual["tipo"] == "entregar":
			var custo := {String(atual["alvo"]): int(atual["qtd"])}
			var entrega := "Entregar %s" % Game.cost_str(custo)
			ops.append(main._cartao(entrega, Game.can_pay(custo), entregar.bind(who), main.icone_de(custo), {"nome": entrega, "verbo": "Entregar", "custo": custo, "recebe": recompensa(), "ficha": ficha}))
		else:
			ficha["stats"] = [["Feito", int(atual["prog"]), null, false, " / %d" % int(atual["qtd"]), int(atual["qtd"])]]
			ops.append(main._cartao(texto(), false, Callable(), "espada" if atual["tipo"] == "cacar" else "mapa", {"nome": texto(), "estado": "em andamento", "selo": "andamento", "recebe": recompensa(), "ficha": ficha}))
	ops.append(main._opt("Fechar", true, Callable()))
	main.menu.open("Quadro de Pedidos", txt, ops)


func entregar(_who = null) -> void:
	if not ativo() or atual["tipo"] != "entregar":
		return
	if not Game.pay_cost({String(atual["alvo"]): int(atual["qtd"])}):
		main.hud.toast("Falta material.")
		return
	_concluir()


func _concluir() -> void:
	atual["feita"] = true
	atual["prog"] = int(atual["qtd"])
	var rec := recompensa()
	for k in rec:
		Game.add(k, int(rec[k]))
	main.progressao.dar_xp_todos(main.ProgressaoScript.XP["pedido"], "pedidos")
	Fx.play("forja")
	_selo()
	main.aviso_para_todos("Pedido de %s cumprido!\n+%s." % [atual["quem"], Game.cost_str(rec)], false)


## O selo de pedido cumprido fecha em cima do quadro ou, longe dele, em cima de quem joga nesta máquina.
func _selo() -> void:
	var onde := quadro.global_position + Vector3(0, 2.6, 0)
	if main.player != null and Util.flat_dist(quadro.global_position, main.player.global_position) > 14.0:
		onde = main.player.global_position + Vector3(0, 3.3, 0)
	Festa.missao(main, onde)


# ---------------------------------------------------------------- rede e salvamento

func foto() -> Dictionary:
	return atual.duplicate()


func aplicar_rede(d: Dictionary) -> void:
	var antes_feita := bool(atual.get("feita", false))
	var novo := String(d.get("tipo", "")) != String(atual.get("tipo", "")) or String(d.get("alvo", "")) != String(atual.get("alvo", ""))
	atual = d.duplicate()
	if ativo() and novo:
		main.hud.toast("Pedido no Quadro: %s" % texto())
	elif bool(atual.get("feita", false)) and not antes_feita and not novo:
		main.hud.toast("Pedido de %s cumprido!" % atual["quem"])
		_selo()
