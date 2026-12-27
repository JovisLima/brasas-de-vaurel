## Moradores que largam a rotina quando o enxofre põe fogo na vila: correm até o poço (poco_vila.gd), pegam
## um balde, enchem, correm até o foco e jogam a água, e voltam para encher de novo até o fogo acabar. A ajuda
## é bem pequena de propósito (escolha do usuário): apagar de verdade é trabalho dos jogadores. Cada
## computador move os moradores sozinho (é só visual); quem conta a água é o anfitrião.
## moradores.gd chama conduz() para cada um; se devolver true, o morador já foi movido e animado aqui.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const C = preload("res://scripts/vfx_camadas.gd")

## Quanto cada balde dos moradores tira do foco (o jogador tira 1 por E, de 4).
const AJUDA := 0.04
## Segundos enchendo o balde, jogando a água, e em que momento do gesto a água sai.
const ENCHER := 2.2
const JOGAR := 1.1
const SOLTA := 0.6
## Corrida (m/s) de cada jeito de andar, e o passo de quem volta para a rotina.
const CORRE := {"idosa": 3.0, "crianca": 3.2}
const CORRE_ADULTO := 4.0
const VOLTA := 2.6
## Lugares em volta do foco, do lado do sino (giro em radianos), na ordem em que os moradores chegam.
const EM_VOLTA := [-0.22, 0.22, -0.55, 0.55, -0.85, 0.85]
const PERTO := 45.0

var main
## Quantos estão com balde agora e quantos baldes já foram jogados (para os testes).
var ajudando := 0
var jogados := 0


func _process(_delta: float) -> void:
	if main == null or main.moradores == null or main.vila_arte == null or main.vila_arte.poco == null:
		return
	var recolhidos: bool = main.moradores.hora() < 0.0
	ajudando = 0
	for g in main.moradores.gente:
		if recolhidos:
			g.erase("brigada")
		elif bool(g.get("brigada", {}).get("balde", false)):
			ajudando += 1
	main.vila_arte.poco.emprestar(ajudando)


## Todos vão: divididos entre os focos acesos.
func _foco_de(g: Dictionary) -> Dictionary:
	if main.incendios == null or main.incendios.vila.is_empty():
		return {}
	var l: Array = main.incendios.vila
	return l[int(g["indice"]) % l.size()]


func _foco(id: int) -> Dictionary:
	for q in main.incendios.vila:
		if int(q["id"]) == id:
			return q
	return {}


## O que o morador faz com as mãos agora (pose_oficio.gd).
func acao(g: Dictionary) -> String:
	return String(g.get("brigada", {}).get("acao", ""))


func conduz(g: Dictionary, delta: float) -> bool:
	if main.vila_arte == null or main.vila_arte.poco == null:
		return false
	var b: Dictionary = g.get("brigada", {})
	if b.is_empty():
		if _foco_de(g).is_empty():
			return false
		b = {"fase": "", "balde": false, "acao": ""}
		g["brigada"] = b
		_ir(g, b, "ao_poco", main.vila_arte.poco.lugar(int(g["indice"])))
	var no: Node3D = g["no"]
	var anim := "idle"
	match String(b["fase"]):
		"ao_poco":
			b["acao"] = "balde_vazio" if b["balde"] else ""
			if _andar(g, b, delta):
				anim = "run"
			elif _foco_de(g).is_empty():
				# acabou o fogo: larga o balde e volta para a rotina
				b["balde"] = false
				_ir(g, b, "rotina", main.moradores.onde(g, main.moradores.hora() * main.duracao_dia())[0])
			else:
				b["fase"] = "encher"
				b["t"] = 0.0
				b["balde"] = true
		"encher":
			b["acao"] = "encher"
			_olhar(no, main.vila_arte.poco.position, delta)
			var antes := float(b["t"])
			b["t"] = antes + delta
			if antes < ENCHER * 0.45 and float(b["t"]) >= ENCHER * 0.45 and _perto(no.global_position, 20.0):
				Fx.play_em("agua", main.vila_arte.poco.position + Vector3(0, 0.8, 0), -14.0, 0.15)
			if float(b["t"]) >= ENCHER:
				_ir_ao_fogo(g, b)
		"ao_fogo":
			b["acao"] = "balde_cheio"
			if _foco(int(b["id"])).is_empty():
				_ir_ao_fogo(g, b)  # alguém apagou no caminho: vai para outro foco, ou devolve o balde
			elif _andar(g, b, delta):
				anim = "run"
			else:
				b["fase"] = "jogar"
				b["t"] = 0.0
				b["jogou"] = false
		"jogar":
			b["acao"] = "jogar"
			_olhar(no, b["alvo"], delta)
			b["t"] = float(b["t"]) + delta
			if float(b["t"]) >= SOLTA and not b["jogou"]:
				b["jogou"] = true
				_jogar(no, b)
			if float(b["t"]) >= JOGAR:
				_ir(g, b, "ao_poco", main.vila_arte.poco.lugar(int(g["indice"])))
		"rotina":
			b["acao"] = ""
			if not _foco_de(g).is_empty():
				_ir(g, b, "ao_poco", main.vila_arte.poco.lugar(int(g["indice"])))
			elif _andar(g, b, delta):
				anim = "run"
			else:
				g.erase("brigada")
				return false
	if anim != g["anim"]:
		g["anim"] = anim
		Modelos.tocar(g["modelo"], anim)
		var ap := (g["modelo"] as Node).get_node_or_null("Anim") as AnimationPlayer
		if ap != null:
			ap.speed_scale = 1.0
	return true


func _ir(g: Dictionary, b: Dictionary, fase: String, alvo: Vector3) -> void:
	var trilha: Array = main.moradores._a_estrela((g["no"] as Node3D).global_position, alvo)
	b["fase"] = fase
	b["trilha"] = trilha
	b["andou"] = 0.0
	b["comp"] = main.moradores._comprimento(trilha)
	b["vel"] = VOLTA if fase == "rotina" else float(CORRE.get(String(g["perfil"]), CORRE_ADULTO))


func _ir_ao_fogo(g: Dictionary, b: Dictionary) -> void:
	var foco := _foco_de(g)
	if foco.is_empty():
		_ir(g, b, "ao_poco", main.vila_arte.poco.lugar(int(g["indice"])))
		return
	b["id"] = int(foco["id"])
	b["alvo"] = foco["pos"]
	var vez := int(int(g["indice"]) / float(main.incendios.vila.size()))
	_ir(g, b, "ao_fogo", _lugar_no_fogo(foco, vez))


## De onde jogar a água: do lado do sino, cada um num canto, sem ficar dentro de outra casa.
func _lugar_no_fogo(foco: Dictionary, vez: int) -> Vector3:
	var para_centro: Vector3 = -(foco["pos"] as Vector3)
	para_centro.y = 0.0
	var giro := float(EM_VOLTA[vez % EM_VOLTA.size()])
	var p := Vector3.ZERO
	for k in [1.0, 0.6, 0.25]:
		p = foco["pos"] + para_centro.normalized().rotated(Vector3.UP, giro * k) * (float(foco["raio"]) + 1.7)
		p.y = 0.0
		if main.multidao.livre(p, 0.4):
			break
	return p


## Corre até o fim da trilha, em volta das construções e das pessoas (multidao.gd). false = chegou.
func _andar(g: Dictionary, b: Dictionary, delta: float) -> bool:
	var no: Node3D = g["no"]
	var corpo = g["corpo"]
	var fim: Vector3 = b["trilha"][-1]
	b["andou"] = float(b["andou"]) + delta
	var falta := Util.flat_dist(no.global_position, fim)
	# lugar já ocupado por outro balde: enche ou joga dali mesmo. E ninguém fica preso no caminho para sempre
	if falta < 0.12 or (falta < 1.0 and main.multidao.ocupado(corpo, fim)) or float(b["andou"]) > float(b["comp"]) / float(b["vel"]) * 2.5 + 6.0:
		corpo.firme = true
		return false
	corpo.firme = false
	main.multidao.andar(corpo, Vector3(fim.x, main.altura(fim), fim.z), float(b["vel"]), delta)
	var v: Vector2 = corpo.vel
	if v.length() > 0.3:
		no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(Vector3(v.x, 0, v.y).normalized()), clampf(9.0 * delta, 0.0, 1.0))
	return true


func _olhar(no: Node3D, para: Vector3, delta: float) -> void:
	var dir := para - no.global_position
	dir.y = 0.0
	if dir.length() > 0.05:
		no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(dir.normalized()), clampf(9.0 * delta, 0.0, 1.0))


func _perto(pos: Vector3, d: float) -> bool:
	return main.player != null and is_instance_valid(main.player) and Util.flat_dist(main.player.global_position, pos) < d


## A água sai do balde. O anfitrião desconta do foco; todos veem o jato e o chiado.
func _jogar(no: Node3D, b: Dictionary) -> void:
	jogados += 1
	var foco := _foco(int(b["id"]))
	if _perto(no.global_position, PERTO):
		_jato(no, b["alvo"])
	if not foco.is_empty() and not Rede.cliente():
		main.incendios.jogar_agua(foco, AJUDA)


func _jato(no: Node3D, alvo: Vector3) -> void:
	var dir := alvo - no.global_position
	dir.y = 0.0
	dir = dir.normalized()
	var boca := no.global_position + Vector3(0, 1.15, 0) + dir * 0.7
	# lâmina de água em arco (gotas esticadas no sentido do voo) e borrifo em volta
	var par := [[C.n(46), 0.2, 5.2, 8.0], [C.n(22), 0.1, 3.8, 20.0]]
	for q in par:
		var p := C.emissor(main, "gota", false, float(q[1]), int(q[0]), 0.75)
		p.global_position = boca
		p.explosiveness = 0.8
		p.direction = (dir + Vector3(0, 0.55, 0)).normalized()
		p.spread = float(q[3])
		p.initial_velocity_min = float(q[2]) * 0.75
		p.initial_velocity_max = float(q[2]) * 1.15
		p.gravity = Vector3(0, -9.8, 0)
		p.color = Color(0.36, 0.55, 0.66, 0.75)
		p.color_ramp = C.rampa(0.9)
		p.emitting = true
		get_tree().create_timer(1.6).timeout.connect(p.queue_free)
	# onde a água bate: vapor curto
	var bate := boca + dir * 2.0 + Vector3(0, -0.4, 0)
	C.depois(no, 0.4, func():
		Fx.play_em("agua", bate, -9.0, 0.15)
		Fx.burst(bate, Color(0.8, 0.8, 0.78, 0.45), 5, 1.4, 0.4, 1.0, 1.5))
