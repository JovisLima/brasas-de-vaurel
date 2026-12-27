## As pernas do jogador vão para onde ele anda de verdade quando o corpo está preso numa direção (mirando, batendo ou
## preparando o ataque pesado: corpo.rumo_livre). Os clipes de andar e correr só sabem ir para a frente, e sem isto ele
## recuava com as pernas correndo para a frente. De lado, o passo aponta para o rumo, o quadril gira até QUADRIL_MAX e o
## tronco desfaz esse giro; para trás o clipe toca ao contrário (corpo.virar_passo). O pé que pisou fica onde pisou, também
## quando o jogador muda de rumo ou de mira no meio do passo.
## Roda logo depois do corpo.gd: os golpes (coreografia.gd) montam o tronco por cima deste quadril. O rumo é medido em cada
## máquina pelo que o boneco andou, então o jogador do outro lado do coop aparece igual e nada disto vai pela rede.
extends SkeletonModifier3D

## Até onde as pernas viram para o rumo; passou disso, elas andam de costas. De lado servem os dois sentidos e fica o que
## pede menos giro (FICA_DE_FRENTE a favor de andar para a frente).
const GIRO_PASSO := deg_to_rad(105.0)
const FICA_DE_FRENTE := deg_to_rad(40.0)
const GIRO_MAX := deg_to_rad(115.0)
## Quanto do giro das pernas o quadril acompanha, e até onde.
const QUADRIL := 0.55
const QUADRIL_MAX := deg_to_rad(55.0)
## Quanto cada parte da coluna desfaz do giro do quadril.
const COLUNA := {"Spine": 0.35, "Spine1": 0.7, "Spine2": 1.0}
## Rapidez (1/s) da mola que leva o quadril, os joelhos e os pés de um lado para o outro.
const MOLA := 16.0
## Segundos para o pé sair de onde estava: ao levantar do chão e quando o passo muda (sentido, andar e correr, sair e parar).
const EMENDA := 0.16
## O pé está pisando enquanto a ponta dele, no clipe, fica a menos disto da altura de descanso; e o máximo que o corpo se
## afasta (m) de onde ele deveria estar antes de o pé desistir e ir junto.
const PISA := 0.022
const SOLTA := 0.35
const PERNA := ["UpLeg", "Leg", "Foot", "ToeBase"]

var corpo
## Para onde joelhos e pés apontam a partir da frente do corpo (rad, + = esquerda), e a velocidade disso.
var _giro := 0.0
var _giro_v := 0.0
var _yaw := 0.0
## O passo do quadro anterior: clipe e sentido ("" = este nó não está mexendo nas pernas).
var _passo := ""
## Por lado, no mundo: onde a ponta ficou no quadro anterior, a sola (do tornozelo à ponta), se o pé está pisando ali, o que
## falta para a ponta e para a sola chegarem à pose nova e há quanto tempo.
var _pes := {}
static var _trilhas := {}  # Animation -> {osso: trilha de rotação}


static func prender(quem, sk: Skeleton3D) -> Node:
	if not quem.clipes:
		return null
	var c = load("res://scripts/pernas_no_rumo.gd").new()
	c.name = "PernasNoRumo"
	c.corpo = quem
	sk.add_child(c)
	return c


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null:
		return
	var dt: float = delta * corpo.ap.speed_scale  # a pausa do acerto vale aqui também
	var frente: Basis = (corpo.modelo as Node3D).global_basis.orthonormalized()
	var yaw := frente.get_euler().y
	if _passo != "":
		# o corpo virou: as pernas continuam apontadas para o mesmo lado do mundo
		_giro = clampf(_giro - angle_difference(_yaw, yaw), -GIRO_MAX, GIRO_MAX)
	_yaw = yaw
	var livre: bool = corpo.rumo_livre() and corpo.no_passo()
	var rumo: float = corpo.rumo() if livre else 0.0
	corpo.virar_passo(livre and _de_costas(rumo))
	if corpo.de_costas:
		rumo = wrapf(rumo + PI, -PI, PI)
	if not livre and (corpo.montado or corpo.morto or corpo.escalando or corpo.esquivando() or corpo.em_movimento()):
		# outra ação tomou o corpo inteiro: quem faz a passagem é o suaviza_corpo.gd
		_giro = 0.0
		_giro_v = 0.0
		_passo = ""
		_pes.clear()
		return
	_mola(rumo, dt)
	var passo: String = (corpo.ap.current_animation + ("-" if corpo.de_costas else "+")) if livre else ""
	if passo == "" and _passo == "" and _pes.is_empty() and absf(_giro) < 0.01:
		return
	var lugar: Vector3 = (corpo.modelo as Node3D).global_position
	if _pes.is_empty():
		for lado in ["Left", "Right"]:
			var p: Vector3 = corpo._pos(lado + "ToeBase")
			_pes[lado] = {"ponta": lugar + frente * p, "sola": frente * (p - corpo._pos(lado + "Foot")), "pisa": false, "falta": Vector3.ZERO, "falta_sola": Vector3.ZERO, "t": EMENDA, "ts": EMENDA}
	# a pose pura do passo, sem a mistura do AnimationPlayer: no meio de uma troca ela junta os dois sentidos do clipe
	var hip: int = corpo._o["Hips"]
	var hip_q := sk.get_bone_pose_rotation(hip)
	if passo != "":
		_por_clipe(sk)
	var pernas := {}
	for lado in ["Left", "Right"]:
		var l := []
		for n in PERNA:
			l.append(corpo._pos(lado + n))
			l.append(corpo._base(lado + n))
		pernas[lado] = l
	sk.set_bone_pose_rotation(hip, hip_q)
	# o quadril vira para o rumo e a coluna desfaz
	var quanto := clampf(_giro * QUADRIL, -QUADRIL_MAX, QUADRIL_MAX)
	var coluna := {}
	for n in COLUNA:
		coluna[n] = corpo._base(n)
	corpo._por_base("Hips", Basis(Vector3.UP, quanto) * (corpo._base("Hips") as Basis))
	for n in COLUNA:
		corpo._por_base(n, Basis(Vector3.UP, quanto * (1.0 - float(COLUNA[n]))) * (coluna[n] as Basis))
	# a ponta do pé anda em cima da linha do rumo e o pé aponta para _giro
	var linha := Basis(Vector3.UP, rumo if livre else _giro)
	var gira := Basis(Vector3.UP, _giro)
	var parou := passo == ""
	for lado in ["Left", "Right"]:
		var l: Array = pernas[lado]
		var pe: Dictionary = _pes[lado]
		var junta: Vector3 = corpo._pos(lado + "UpLeg")
		var ponta := junta + linha * ((l[6] as Vector3) - (l[0] as Vector3))
		ponta.y = (l[6] as Vector3).y
		var alvo := lugar + frente * ponta
		var sola := frente * gira * ((l[6] as Vector3) - (l[4] as Vector3))
		pe["t"] = float(pe["t"]) + dt
		pe["ts"] = float(pe["ts"]) + dt
		if passo != _passo:
			pe["falta"] = (pe["ponta"] as Vector3) - alvo
			pe["falta_sola"] = (pe["sola"] as Vector3) - sola
			pe["t"] = 0.0
			pe["ts"] = 0.0
		var preso: Vector3 = ((pe["ponta"] as Vector3) - alvo) * Vector3(1, 0, 1)
		pe["pisa"] = not parou and ponta.y < (corpo._p(lado + "ToeBase") as Vector3).y + PISA and preso.length() < SOLTA
		if pe["pisa"]:
			pe["falta"] = preso
			pe["t"] = 0.0
		pe["ponta"] = alvo + (pe["falta"] as Vector3) * (1.0 - smoothstep(0.0, 1.0, float(pe["t"]) / EMENDA))
		pe["sola"] = sola + (pe["falta_sola"] as Vector3) * (1.0 - smoothstep(0.0, 1.0, float(pe["ts"]) / EMENDA))
		_perna(lado, l, junta, frente.inverse() * ((pe["ponta"] as Vector3) - lugar), frente.inverse() * (pe["sola"] as Vector3), gira)
	_passo = passo
	if parou and absf(_giro) < 0.01 and minf(_pes["Left"]["t"], _pes["Right"]["t"]) >= EMENDA:
		_pes.clear()


## As pernas vão de costas para este rumo?
func _de_costas(rumo: float) -> bool:
	if absf(rumo) > GIRO_PASSO:
		return true
	return PI - absf(rumo) < GIRO_PASSO and absf(wrapf(rumo + PI, -PI, PI) - _giro) + FICA_DE_FRENTE < absf(rumo - _giro)


## Mola sem balanço (conta exata, que não depende dos quadros por segundo) levando _giro até `alvo` pela frente do corpo.
func _mola(alvo: float, dt: float) -> void:
	var d := _giro - alvo
	var k := _giro_v + MOLA * d
	var e := exp(-MOLA * dt)
	_giro = alvo + (d + k * dt) * e
	_giro_v = (_giro_v - MOLA * k * dt) * e


## Escreve o giro do quadril e as pernas do clipe que está tocando, no instante dele.
func _por_clipe(sk: Skeleton3D) -> void:
	var a: Animation = corpo.ap.get_animation(corpo.ap.current_animation)
	if not _trilhas.has(a):
		var t := {}
		var pre := sk.get_bone_name(corpo._o["Hips"]).trim_suffix("Hips")
		for i in a.get_track_count():
			var osso := String(a.track_get_path(i).get_concatenated_subnames()).trim_prefix(pre)
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and (osso == "Hips" or osso.trim_prefix("Left").trim_prefix("Right") in PERNA):
				t[osso] = i
		_trilhas[a] = t
	for osso in _trilhas[a]:
		sk.set_bone_pose_rotation(corpo._o[osso], a.rotation_track_interpolate(_trilhas[a][osso], corpo.ap.current_animation_position))


## Leva a perna do clipe (`l`: posição e base de cada osso) até a `ponta` e a `sola` pedidas. Ela gira inteira com `gira` e
## as juntas só mudam no que falta: andando reto, a perna é a do clipe.
func _perna(lado: String, l: Array, junta: Vector3, ponta: Vector3, sola: Vector3, gira: Basis) -> void:
	var joelho := gira * ((l[2] as Vector3) - (l[0] as Vector3))
	var pe := gira * ((l[4] as Vector3) - (l[0] as Vector3))
	var reta := pe.normalized()
	# perna quase esticada: o joelho dobra para onde o pé aponta
	var polo := joelho - reta * joelho.dot(reta) + gira * Vector3(0, 0, 0.02)
	var tornozelo := ponta - sola - junta
	var novo: Vector3 = corpo._ik(Vector3.ZERO, tornozelo, corpo._len[lado + "Coxa"], corpo._len[lado + "Canela"], polo)
	corpo._por_base(lado + "UpLeg", Basis(Quaternion(joelho.normalized(), novo.normalized())) * gira * (l[1] as Basis))
	corpo._por_base(lado + "Leg", Basis(Quaternion((pe - joelho).normalized(), (tornozelo - novo).normalized())) * gira * (l[3] as Basis))
	var giro_pe := Basis(Quaternion((gira * ((l[6] as Vector3) - (l[4] as Vector3))).normalized(), sola.normalized())) * gira
	corpo._por_base(lado + "Foot", giro_pe * (l[5] as Basis))
	corpo._por_base(lado + "ToeBase", giro_pe * (l[7] as Basis))
