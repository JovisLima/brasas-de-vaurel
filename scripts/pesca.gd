## Pesca e culinária: na beira dos lagos há pontos de pesca.
## Pescar (F): espere a boia afundar e aperte F de novo na hora certa. Os peixes vão para o estoque.
## Na Fogueira da Vila, peixe vira banquete: todo o grupo ganha um bônus por um tempo.
## A pesca roda no computador de quem pesca (o convidado avisa o anfitrião do que pegou);
## o banquete quem decide é o anfitrião, e a refeição de cada um vai na fotografia rápida.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const VaraPesca = preload("res://scripts/vara_pesca.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")
const Pets = preload("res://scripts/pets.gd")

## Segundos até o peixe morder e janela para puxar.
const ESPERA := Vector2(1.5, 4.0)
const JANELA := 1.0
## A que distância (m) a boia cai de quem pesca e do começo do trapiche, no mínimo.
const DISTANCIA := 4.2
const TRAPICHE := 3.4
## Chance de vir uma Enguia-Brasa em vez de uma Sardela-da-Névoa.
const CHANCE_ENGUIA := 0.2
const PEIXES := {"peixe": "Sardela-da-Névoa", "enguia": "Enguia-Brasa"}
## O desenho de cada prato é assets/interface/icones/comida_<id>.png (tools/blender/icones_3d.py).
const RECEITAS := {
	"caldo": {"nome": "Caldo de Névoa", "custo": {"peixe": 2, "madeira": 2}, "tempo": 180.0, "cura": 3.0, "desc": "recupera 3 de vida por segundo"},
	"espeto": {"nome": "Espeto Salgado", "custo": {"peixe": 2, "sal": 2}, "tempo": 180.0, "cura": 1.0, "desc": "+20% de dano e recupera 1 de vida por segundo"},
	"torta": {"nome": "Torta de Enguia-Brasa", "custo": {"enguia": 1, "peixe": 1, "brasa": 2}, "tempo": 240.0, "cura": 1.5, "desc": "+25% de vida máxima, +15% de velocidade e recupera 1,5 de vida por segundo"},
	"refresco": {"nome": "Peixe no Gelo", "custo": {"peixe": 1, "gelo": 3}, "tempo": 300.0, "cura": 2.0, "desc": "+15% de dano, +10% de velocidade e recupera 2 de vida por segundo (o gelo vem da nevasca e da Geleira)"},
	"ensopado": {"nome": "Ensopado de Viagem", "custo": {"peixe": 2, "sal": 2, "brasa": 2}, "tempo": 300.0, "cura": 1.5, "clima": 0.6, "desc": "frio e calor tiram 60% menos vida e recupera 1,5 de vida por segundo"},
}
const FOGUEIRA_POS := preload("res://scripts/planta_vila.gd").FOGUEIRA

var main
var pontos: Array = []
var fogueira: Node3D
## "", "esperando" (boia na névoa) ou "fisgou" (aperte F!).
var estado := ""
var _t := 0.0
var _ponto: Node3D
## A boia da vara de quem joga aqui (vara_pesca.gd).
var boia: Node3D
var pescados := 0
var _desde := 0.0
var _anda := 0.0


class Ponto extends Node3D:
	var hit_radius := 0.6


func _ready() -> void:
	_montar_pontos()
	fogueira = Ponto.new()
	fogueira.hit_radius = 0.9
	main.add_child(fogueira)
	fogueira.global_position = FOGUEIRA_POS
	Tripo.peca(fogueira, "pr_fogueira", 0.6, Vector3.ZERO, 0.5)
	Fx.embers(fogueira, Vector3(0, 0.3, 0), 0.35, 12)
	Fx.fogo(fogueira, Vector3(0, 0.12, 0), 0.9)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.6, 0.3)
	luz.light_energy = 1.6
	luz.omni_range = 6.0
	luz.position = Vector3(0, 1.0, 0)
	fogueira.add_child(luz)
	Util.sign_label(fogueira, "Fogueira da Vila  (F)", Vector3(0, 2.0, 0))


## Um ponto de pesca no lago da vila (ao sul, fora da muralha) e um no lago de cada região de fora.
func _montar_pontos() -> void:
	for i in mini(main.lagos.size(), main.AREAS.size() + 1):
		var lago: Array = main.lagos[i]
		var c: Vector3 = lago[0]
		# o trapiche fica no lado do lago que dá para o centro da região (ou da vila)
		var alvo: Vector3 = Vector3.ZERO if i == 0 else main.regioes[i - 1]["centro"]
		var para_fora := (alvo - c)
		para_fora.y = 0.0
		_ponto_em(-para_fora.normalized(), c, float(lago[1]))
		pontos[-1].set_meta("lago", i)


## Trapiche na margem, de frente para a água (dir aponta da margem para o meio do lago).
func _ponto_em(dir: Vector3, centro: Vector3, raio: float) -> void:
	var n := Ponto.new()
	main.add_child(n)
	n.global_position = centro - dir * (raio + 1.0)
	n.rotation.y = Util.yaw_for(dir)
	n.set_meta("dir", dir)
	# um trapiche curto de tábuas sobre a água (kit do Meshy: tábuas gastas, postes e corda)
	Tripo.objeto(n, "kit_pier", Vector3(1.6, 0.0, 2.1)).position += Vector3(0, -0.35, -1.0)
	Tripo.peca(n, "pr_balde", 0.4, Vector3(0.9, 0, 0.2))
	Tripo.peca(n, "kit_poste_lanterna", 2.2, Vector3(-1.0, 0, 0.1), PI / 2.0)
	Tripo.peca(n, "bic_sardela", 0.15, Vector3(-0.8, 0.05, 0.3), 0.8)
	Util.sign_label(n, "Ponto de Pesca  (F)", Vector3(0, 1.8, 0)).modulate = Color(0.7, 0.9, 1.0)
	pontos.append(n)


func perto(who) -> Node3D:
	for n in pontos:
		if Util.flat_dist(who.global_position, n.global_position) < 2.2:
			return n
	return null


func ativo() -> bool:
	return estado != ""


## A Casquinha está com quem joga aqui? Ela fareja o peixe: ele morde antes, dá mais tempo de puxar e vem mais enguia (pets.gd).
func _casquinha() -> bool:
	return main.pets.tem_companheiro(main.player, "eremita")


## E do jogador local: começa a pescar, puxa a linha ou deixa passar para o resto do jogo.
func quer_interagir(who) -> bool:
	if who != main.player:
		return false
	if estado == "fisgou":
		_pegar()
		return true
	if estado == "esperando":
		main.hud.toast("Cedo demais! O peixe fugiu.")
		parar()
		return true
	var n := perto(who)
	if n == null or main.menu.is_open or main.menu.just_closed():
		return false
	comecar(n)
	return true


func comecar(n: Node3D) -> void:
	_ponto = n
	estado = "esperando"
	# a boia ainda voa até a água antes de o peixe poder morder
	_t = VaraPesca.SOLTA + VaraPesca.VOO + randf_range(ESPERA.x, ESPERA.y) * (Pets.PESCA_ESPERA if _casquinha() else 1.0)
	_desde = 0.0
	_anda = 0.0
	var p = main.player
	var alvo := alvo_de(p.global_position)
	var dir: Vector3 = alvo - p.global_position
	dir.y = 0.0
	p.facing = dir.normalized()
	p.velocity = Vector3.ZERO
	p.gesto("pesca_lanca", alvo)
	if p.corpo != null and p.corpo.acoes != null and p.corpo.acoes.vara != null:
		boia = p.corpo.acoes.vara.boia


## Onde a boia cai para quem pesca em `pos`: sempre na água funda do lago mais perto, na direção do meio dele, depois
## do trapiche. Só depende da posição, então cada tela do coop chega ao mesmo lugar.
func alvo_de(pos: Vector3) -> Vector3:
	var n: Node3D = pontos[0]
	for m in pontos:
		if Util.flat_dist(pos, m.global_position) < Util.flat_dist(pos, n.global_position):
			n = m
	var i := int(n.get_meta("lago"))
	var c: Vector3 = main.lagos[i][0]
	var raio := float(main.lagos[i][1])
	var agua: float = main.relevo.nivel_lago(i) - 0.9 * main.clima.seca
	var de := Vector3(pos.x, 0, pos.z)
	var meio := Vector3(c.x, 0, c.z)
	var ate := de.distance_to(meio)
	var dir := (meio - de) / maxf(ate, 0.01)
	var d := minf(DISTANCIA, ate)
	while d < ate:
		var p := de + dir * d
		# a margem do lago é ondulada (main._disco_irregular): dentro de 78% do raio é água em qualquer lado
		if p.distance_to(meio) <= raio * 0.78 and Util.flat_dist(p, n.global_position) >= TRAPICHE and main.altura(p) < agua - 0.15:
			return Vector3(p.x, agua, p.z)
		d += 0.25
	return Vector3(c.x, agua, c.z)


func parar(fim: String = "pesca_recolhe") -> void:
	estado = ""
	var corpo = main.player.corpo
	if corpo != null and corpo.acao.begins_with("pesca"):
		if not main.player.gesto(fim, corpo.acao_ponto):
			corpo.parar_acao()


func _pegar() -> void:
	var tipo := "enguia" if randf() < (Pets.PESCA_ENGUIA if _casquinha() else CHANCE_ENGUIA) else "peixe"
	parar("pesca_enguia" if tipo == "enguia" else "pesca_puxa")
	pescados += 1
	Fx.play("sal")
	if Rede.cliente():
		Rede.acao.rpc_id(1, "pescou", [tipo])
	else:
		receber(tipo)
	main.hud.toast("Você pescou uma %s!" % PEIXES[tipo])
	main.progressao.xp_local(main.ProgressaoScript.XP["peixe"])


## Anfitrião ou solo: o peixe vai para o estoque da vila.
func receber(tipo: String) -> void:
	if PEIXES.has(tipo):
		Game.coletar(main.ator(), tipo, 1)


func _process(delta: float) -> void:
	if main == null or estado == "":
		return
	var p = main.player
	_desde += delta
	_anda = _anda + delta if Vector2(p.velocity.x, p.velocity.z).length() > 1.0 else 0.0
	var largou: bool = _desde > 0.2 and p.corpo != null and p.corpo.acoes != null and not p.corpo.acao.begins_with("pesca")
	if p.dead or _ponto == null or largou or _anda > 0.12 or Util.flat_dist(p.global_position, _ponto.global_position) > 3.0:
		# saiu andando, rolou, atacou ou levou a pior: recolhe a linha
		parar()
		return
	_t -= delta
	if estado == "esperando":
		if _t <= 0.0:
			estado = "fisgou"
			_t = Pets.PESCA_JANELA if _casquinha() else JANELA
			var onde := alvo_de(p.global_position)
			if p.corpo != null and p.corpo.acao.begins_with("pesca"):
				onde = p.corpo.acao_ponto
			p.gesto("pesca_fisgou", onde)
			Agua.fisgou(main, onde)
			Fx.play("bau", -4.0)
	elif estado == "fisgou":
		if _t <= 0.0:
			main.hud.toast("O peixe escapou...")
			parar()


func texto_prompt() -> String:
	if estado == "esperando":
		if main.clima.estado_lago == "gelo":
			return "Pescando no buraco do gelo... espere a boia afundar"
		if main.clima.estado_lago == "seco":
			return "O lago secou: espere um peixe pular perto da linha"
		return "Pescando... espere a boia afundar"
	if estado == "fisgou":
		return "FISGOU! Aperte {interact}!"
	return ""


# ---------------------------------------------------------------- culinária

func abrir_cozinha(who) -> void:
	var ops: Array = []
	var topo := {}  # o fim das barras: o maior valor entre os pratos
	for k in ["cura", "tempo"]:
		topo[k] = RECEITAS.values().map(func(r): return float(r[k])).max()
	for id in RECEITAS:
		var r: Dictionary = RECEITAS[id]
		var o: Dictionary = main._opt("%s (%s): %s por %d s" % [r["nome"], Game.cost_str(r["custo"]), r["desc"], int(r["tempo"])], Game.can_pay(r["custo"]), cozinhar.bind(id), Color(1.0, 0.85, 0.6), "comida_" + id)
		o.merge({"nome": r["nome"], "forma": "quadro", "estado": "%d s" % int(r["tempo"]), "verbo": "Cozinhar", "custo": r["custo"], "grupo": "Pratos",
			"ficha": {"titulo": r["nome"], "tipo": "Vale para todo o grupo", "texto": [["Efeito", r["desc"]]],
				"stats": [["Vida por segundo", float(r["cura"]), null, false, "", topo["cura"]], ["Duração", float(r["tempo"]), null, false, " s", topo["tempo"]]],
				"nota": "Uma refeição nova substitui a anterior."}})
		ops.append(o)
	ops.append(main._opt("Fechar", true, Callable()))
	var txt := "Peixe da névoa vira banquete. A refeição vale para todo o grupo, e uma nova substitui a anterior.\nNo estoque: %d Sardela-da-Névoa, %d Enguia-Brasa." % [Game.total("peixe"), Game.total("enguia")]
	main.menu.open("Fogueira da Vila", txt, ops)


func cozinhar(id: String) -> void:
	var r: Dictionary = RECEITAS[id]
	if not Game.pay_cost(r["custo"]):
		main.hud.toast("Falta ingrediente.")
		return
	for p in main.get_tree().get_nodes_in_group("players"):
		p.comer(id, float(r["tempo"]))
	main.progressao.dar_xp_todos(main.ProgressaoScript.XP["banquete"])
	Fx.play("forja")
	Agua.banquete(main, fogueira.global_position + Vector3(0, 1.0, 0))
	main.aviso_para_todos("Banquete na Fogueira: %s!\nTodo o grupo: %s por %d s." % [r["nome"], r["desc"], int(r["tempo"])], false)
