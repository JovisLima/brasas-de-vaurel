## Pesca e culinária: na beira das chapadas há pontos de pesca sobre o mar de névoa.
## Pescar (E): espere a boia afundar e aperte E de novo na hora certa. Os peixes vão para o estoque.
## Na Fogueira da Vila, peixe vira banquete: todo o grupo ganha um bônus por um tempo.
## A pesca roda no computador de quem pesca (o convidado avisa o anfitrião do que pegou);
## o banquete quem decide é o anfitrião, e a refeição de cada um vai na fotografia rápida.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

## Segundos até o peixe morder e janela para puxar.
const ESPERA := Vector2(1.5, 4.0)
const JANELA := 1.0
## Chance de vir uma Enguia-Brasa em vez de uma Sardela-da-Névoa.
const CHANCE_ENGUIA := 0.2
const PEIXES := {"peixe": "Sardela-da-Névoa", "enguia": "Enguia-Brasa"}
const RECEITAS := {
	"caldo": {"nome": "Caldo de Névoa", "custo": {"peixe": 2, "madeira": 2}, "tempo": 90.0, "desc": "recupera 3 de vida por segundo"},
	"espeto": {"nome": "Espeto Salgado", "custo": {"peixe": 2, "sal": 2}, "tempo": 90.0, "desc": "+20% de dano"},
	"torta": {"nome": "Torta de Enguia-Brasa", "custo": {"enguia": 1, "peixe": 1, "brasa": 2}, "tempo": 120.0, "desc": "+25% de vida máxima e +15% de velocidade"},
}
const FOGUEIRA_POS := Vector3(7.5, 0, 6.5)

var main
var pontos: Array = []
var fogueira: Node3D
## "", "esperando" (boia na névoa) ou "fisgou" (aperte E!).
var estado := ""
var _t := 0.0
var _ponto: Node3D
var boia: MeshInstance3D
var linha: MeshInstance3D
var pescados := 0


class Ponto extends Node3D:
	var hit_radius := 0.6


func _ready() -> void:
	_montar_pontos()
	fogueira = Ponto.new()
	fogueira.hit_radius = 0.9
	main.add_child(fogueira)
	fogueira.global_position = FOGUEIRA_POS
	Modelos.add(fogueira, "sobrevivencia/campfire-pit", 1.6)
	Modelos.add(fogueira, "sobrevivencia/campfire-fishing-stand", 1.6, Vector3(0, 0, 0), 0.5)
	Fx.embers(fogueira, Vector3(0, 0.3, 0), 0.35, 12)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.6, 0.3)
	luz.light_energy = 1.6
	luz.omni_range = 6.0
	luz.position = Vector3(0, 1.0, 0)
	fogueira.add_child(luz)
	Util.sign_label(fogueira, "Fogueira da Vila  (E)", Vector3(0, 2.0, 0))
	boia = Util.mesh(main, Util.sphere(0.16), Color(1.0, 0.35, 0.2), Vector3.ZERO, 0.6)
	boia.visible = false
	linha = Util.mesh(main, Util.cyl(0.01, 0.01, 1.0, 4), Color(0.9, 0.9, 0.85))
	linha.visible = false


## Um ponto de pesca na beira da vila (ao sul, fora da muralha) e um em cada chapada de fora.
func _montar_pontos() -> void:
	_ponto_em(Vector3(0, 0, 1), Vector3.ZERO, float(main.PLATEAU_RADIUS))
	for i in main.AREAS.size():
		var r: Dictionary = main.regioes[i]
		var centro: Vector3 = r["centro"]
		var melhor := Vector3.ZERO
		var folga := -1.0
		for k in 12:
			var a := TAU * k / 12.0
			var d := Vector3(cos(a), 0, sin(a))
			var borda: Vector3 = centro + d * float(main.OUTER_RADIUS)
			var perto := INF
			for pt in main.pontas:
				perto = minf(perto, Util.flat_dist(pt, borda))
			if perto > folga:
				folga = perto
				melhor = d
		_ponto_em(melhor, centro, float(main.OUTER_RADIUS))


func _ponto_em(dir: Vector3, centro: Vector3, raio: float) -> void:
	var n := Ponto.new()
	main.add_child(n)
	n.global_position = centro + dir * (raio - 1.6)
	n.rotation.y = Util.yaw_for(dir)
	n.set_meta("dir", dir)
	# um trapiche curto de tábuas sobre a beira
	for j in 4:
		Util.mesh(n, Util.box(Vector3(1.4, 0.12, 0.45)), Color(0.55, 0.4, 0.26), Vector3(0, 0.06, -0.5 - j * 0.5))
	Modelos.add(n, "sobrevivencia/bucket", 1.2, Vector3(0.9, 0, 0.2))
	Modelos.add(n, "sobrevivencia/fish", 1.0, Vector3(-0.8, 0.05, 0.3), 0.8)
	Util.sign_label(n, "Ponto de Pesca  (E)", Vector3(0, 1.8, 0)).modulate = Color(0.7, 0.9, 1.0)
	pontos.append(n)


func perto(who) -> Node3D:
	for n in pontos:
		if Util.flat_dist(who.global_position, n.global_position) < 2.2:
			return n
	return null


func ativo() -> bool:
	return estado != ""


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
	_t = randf_range(ESPERA.x, ESPERA.y)
	var dir: Vector3 = n.get_meta("dir")
	main.player.facing = dir
	main.player.visual.rotation.y = Util.yaw_for(dir)
	boia.global_position = n.global_position + dir * 4.0 + Vector3(0, -0.4, 0)
	boia.visible = true
	linha.visible = true
	Fx.play("golpe", -6.0)


func parar() -> void:
	estado = ""
	boia.visible = false
	linha.visible = false


func _pegar() -> void:
	var tipo := "enguia" if randf() < CHANCE_ENGUIA else "peixe"
	parar()
	pescados += 1
	Fx.play("sal")
	Fx.burst(boia.global_position, Color(0.8, 0.9, 1.0), 12, 3.0, 0.08)
	if Rede.cliente():
		Rede.acao.rpc_id(1, "pescou", [tipo])
	else:
		receber(tipo)
	main.hud.toast("Você pescou uma %s!" % PEIXES[tipo])


## Anfitrião ou solo: o peixe vai para o estoque da vila.
func receber(tipo: String) -> void:
	if PEIXES.has(tipo):
		Game.add(tipo, 1)


func _process(delta: float) -> void:
	if main == null or estado == "":
		return
	var p = main.player
	if p.dead or _ponto == null or Util.flat_dist(p.global_position, _ponto.global_position) > 3.0:
		parar()
		return
	var ponta: Vector3 = p.global_position + Vector3(0, 1.6, 0) + p.facing * 0.9
	var meio: Vector3 = (ponta + boia.global_position) / 2.0
	var vara: Vector3 = boia.global_position - ponta
	var eixo := vara.normalized()
	var lado := eixo.cross(Vector3.FORWARD if absf(eixo.y) > 0.99 else Vector3.UP).normalized()
	linha.global_transform = Transform3D(Basis(lado, vara, lado.cross(eixo)), meio)
	_t -= delta
	if estado == "esperando":
		boia.position.y = -0.4 + sin(Time.get_ticks_msec() / 300.0) * 0.04
		if _t <= 0.0:
			estado = "fisgou"
			_t = JANELA
			boia.position.y = -0.7
			Fx.burst(boia.global_position, Color(0.85, 0.95, 1.0), 10, 2.5, 0.07)
			Fx.play("bau", -4.0)
	elif estado == "fisgou":
		boia.position.y = -0.7 + sin(Time.get_ticks_msec() / 40.0) * 0.08
		if _t <= 0.0:
			main.hud.toast("O peixe escapou...")
			parar()


func texto_prompt() -> String:
	if estado == "esperando":
		return "Pescando... espere a boia afundar"
	if estado == "fisgou":
		return "FISGOU! Aperte E!"
	return ""


# ---------------------------------------------------------------- culinária

func abrir_cozinha(who) -> void:
	var ops: Array = []
	for id in RECEITAS:
		var r: Dictionary = RECEITAS[id]
		ops.append(main._opt("%s (%s): %s por %d s" % [r["nome"], Game.cost_str(r["custo"]), r["desc"], int(r["tempo"])], Game.can_pay(r["custo"]), cozinhar.bind(id), Color(1.0, 0.85, 0.6)))
	ops.append(main._opt("Fechar", true, Callable()))
	var txt := "Peixe da névoa vira banquete. A refeição vale para todo o grupo, e uma nova substitui a anterior.\nNo estoque: %d Sardela-da-Névoa, %d Enguia-Brasa." % [int(Game.stock.get("peixe", 0)), int(Game.stock.get("enguia", 0))]
	main.menu.open("Fogueira da Vila", txt, ops)


func cozinhar(id: String) -> void:
	var r: Dictionary = RECEITAS[id]
	if not Game.pay_cost(r["custo"]):
		main.hud.toast("Falta ingrediente.")
		return
	for p in main.get_tree().get_nodes_in_group("players"):
		p.comer(id, float(r["tempo"]))
	Fx.play("forja")
	Fx.burst(fogueira.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.7, 0.35), 18, 3.0, 0.1)
	main.aviso_para_todos("Banquete na Fogueira: %s!\nTodo o grupo: %s por %d s." % [r["nome"], r["desc"], int(r["tempo"])], false)
