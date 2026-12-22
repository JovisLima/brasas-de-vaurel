## Pesca e culinária: na beira dos lagos há pontos de pesca.
## Pescar (E): espere a boia afundar e aperte E de novo na hora certa. Os peixes vão para o estoque.
## Na Fogueira da Vila, peixe vira banquete: todo o grupo ganha um bônus por um tempo.
## A pesca roda no computador de quem pesca (o convidado avisa o anfitrião do que pegou);
## o banquete quem decide é o anfitrião, e a refeição de cada um vai na fotografia rápida.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")

## Segundos até o peixe morder e janela para puxar.
const ESPERA := Vector2(1.5, 4.0)
const JANELA := 1.0
## Chance de vir uma Enguia-Brasa em vez de uma Sardela-da-Névoa.
const CHANCE_ENGUIA := 0.2
const PEIXES := {"peixe": "Sardela-da-Névoa", "enguia": "Enguia-Brasa"}
const RECEITAS := {
	"caldo": {"nome": "Caldo de Névoa", "custo": {"peixe": 2, "madeira": 2}, "tempo": 90.0, "cura": 3.0, "desc": "recupera 3 de vida por segundo"},
	"espeto": {"nome": "Espeto Salgado", "custo": {"peixe": 2, "sal": 2}, "tempo": 90.0, "cura": 1.0, "desc": "+20% de dano e recupera 1 de vida por segundo"},
	"torta": {"nome": "Torta de Enguia-Brasa", "custo": {"enguia": 1, "peixe": 1, "brasa": 2}, "tempo": 120.0, "cura": 1.5, "desc": "+25% de vida máxima, +15% de velocidade e recupera 1,5 de vida por segundo"},
	"refresco": {"nome": "Peixe no Gelo", "custo": {"peixe": 1, "gelo": 3}, "tempo": 150.0, "cura": 2.0, "desc": "+15% de dano, +10% de velocidade e recupera 2 de vida por segundo (o gelo vem da nevasca e da Geleira)"},
	"ensopado": {"nome": "Ensopado de Viagem", "custo": {"peixe": 2, "sal": 2, "brasa": 2}, "tempo": 150.0, "cura": 1.5, "clima": 0.6, "desc": "frio e calor tiram 60% menos vida e recupera 1,5 de vida por segundo"},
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
var _boia_y := 0.0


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
	Util.sign_label(fogueira, "Fogueira da Vila  (E)", Vector3(0, 2.0, 0))
	boia = Util.mesh(main, Util.sphere(0.16), Color(1.0, 0.35, 0.2), Vector3.ZERO, 0.6)
	boia.visible = false
	linha = Util.mesh(main, Util.cyl(0.01, 0.01, 1.0, 4), Color(0.9, 0.9, 0.85))
	linha.visible = false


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
	boia.global_position = n.global_position + dir * 4.0 + Vector3(0, 0.08, 0)
	_boia_y = n.global_position.y
	boia.visible = true
	linha.visible = true
	Fx.play("golpe", -6.0)


## Altura da água na boia; com o lago seco, a boia fica no leito.
func _base_y() -> float:
	return _boia_y - 0.9 * main.clima.seca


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
	main.progressao.xp_local(main.ProgressaoScript.XP["peixe"])


## Anfitrião ou solo: o peixe vai para o estoque da vila.
func receber(tipo: String) -> void:
	if PEIXES.has(tipo):
		Game.coletar(main.ator(), tipo, 1)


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
		boia.position.y = _base_y() + 0.08 + sin(Time.get_ticks_msec() / 300.0) * 0.04
		if _t <= 0.0:
			estado = "fisgou"
			_t = JANELA
			boia.position.y = _base_y() - 0.04
			Fx.burst(boia.global_position, Color(0.85, 0.95, 1.0), 10, 2.5, 0.07)
			Fx.play("bau", -4.0)
	elif estado == "fisgou":
		boia.position.y = _base_y() - 0.04 + sin(Time.get_ticks_msec() / 40.0) * 0.08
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
		return "FISGOU! Aperte E!"
	return ""


# ---------------------------------------------------------------- culinária

func abrir_cozinha(who) -> void:
	var ops: Array = []
	for id in RECEITAS:
		var r: Dictionary = RECEITAS[id]
		ops.append(main._opt("%s (%s): %s por %d s" % [r["nome"], Game.cost_str(r["custo"]), r["desc"], int(r["tempo"])], Game.can_pay(r["custo"]), cozinhar.bind(id), Color(1.0, 0.85, 0.6), "peixe"))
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
	Fx.burst(fogueira.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.7, 0.35), 18, 3.0, 0.1)
	main.aviso_para_todos("Banquete na Fogueira: %s!\nTodo o grupo: %s por %d s." % [r["nome"], r["desc"], int(r["tempo"])], false)
