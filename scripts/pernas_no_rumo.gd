## As pernas do jogador vão para onde ele anda de verdade quando o corpo está preso numa direção (mirando, batendo ou
## preparando o ataque pesado: corpo.rumo_livre). Os clipes de andar e correr só sabem ir para a frente, e sem isto ele
## recuava com as pernas correndo para a frente. De lado, o passo aponta para o rumo, o quadril gira até QUADRIL_MAX e o
## tronco desfaz esse giro; para trás o clipe toca ao contrário (corpo.virar_passo).
## Roda logo depois do corpo.gd: os golpes (coreografia.gd) montam o tronco por cima deste quadril, e no fim da pilha o
## pes_no_chao.gd prende no mundo o pé que está pisando. O rumo é medido em cada máquina pelo que o boneco andou, então o
## jogador do outro lado do coop aparece igual e nada disto vai pela rede.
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
## O pé está pisando enquanto a ponta dele, no clipe, fica a menos disto (m) da altura de descanso.
const PISA := 0.028
## Quando a passada estica (corpo.passada): quanto (m) o quadril baixa por vez a mais, e o ponto (m à frente do quadril) a
## partir do qual ela cresce para os dois lados.
const PASSADA_BAIXA := 0.24
const PASSADA_MEIO := 0.2
const PERNA := ["UpLeg", "Leg", "Foot", "ToeBase"]

var corpo
## Para o pes_no_chao.gd: as pernas são as do passo; que pés estão pisando e a que altura está a ponta de cada um no clipe;
## quantas vezes o passo mudou de clipe ou de sentido.
var andando := false
var pisa := {"Left": false, "Right": false}
var alto := {"Left": 0.0, "Right": 0.0}
var trocas := 0
## Para onde joelhos e pés apontam a partir da frente do corpo (rad, + = esquerda), e a velocidade disso.
var _giro := 0.0
var _giro_v := 0.0
var _yaw := 0.0
var _passo := ""
static var _trilhas := {}  # Animation -> {osso: trilha de rotação, "": trilha da posição do quadril}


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
	var yaw := (corpo.modelo as Node3D).global_basis.orthonormalized().get_euler().y
	if absf(_giro) > 0.0:
		# o corpo virou: as pernas continuam apontadas para o mesmo lado do mundo
		_giro = clampf(_giro - angle_difference(_yaw, yaw), -GIRO_MAX, GIRO_MAX)
	_yaw = yaw
	andando = corpo.rumo_livre() and corpo.no_passo()
	var rumo: float = corpo.rumo() if andando else 0.0
	corpo.virar_passo(andando and _de_costas(rumo))
	if corpo.de_costas:
		rumo = wrapf(rumo + PI, -PI, PI)
	var passo: String = (corpo.ap.current_animation + ("-" if corpo.de_costas else "+")) if andando else ""
	if passo != _passo:
		_passo = passo
		trocas += 1
	if not andando and (corpo.montado or corpo.morto or corpo.escalando or corpo.esquivando() or corpo.em_movimento()):
		# outra ação tomou o corpo inteiro: quem faz a passagem é o suaviza_corpo.gd
		_giro = 0.0
		_giro_v = 0.0
		return
	_mola(rumo, delta * corpo.ap.speed_scale)  # a pausa do acerto vale aqui também
	var estica: float = corpo.passada - 1.0
	if not andando and absf(_giro) < 0.01 and estica <= 0.0:
		_giro = 0.0
		_giro_v = 0.0
		return
	# a pose pura do passo, sem a mistura do AnimationPlayer: no meio de uma troca ela junta os dois sentidos do clipe
	var hip: int = corpo._o["Hips"]
	var hip_q := sk.get_bone_pose_rotation(hip)
	var sobe := 0.0  # o quadril da pose também vem da mistura: quanto o do clipe está mais alto
	if andando:
		sobe = _por_clipe(sk) - (corpo._pos("Hips") as Vector3).y
	# passada comprida: o quadril baixa um pouco para a perna alcançar o chão lá na frente
	var baixa := estica * PASSADA_BAIXA
	sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip) - corpo._a_inv * Vector3(0, baixa, 0) / corpo._k)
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
	var linha := Basis(Vector3.UP, rumo if andando else _giro)
	var gira := Basis(Vector3.UP, _giro)
	for lado in ["Left", "Right"]:
		var l: Array = pernas[lado]
		var junta: Vector3 = corpo._pos(lado + "UpLeg")
		var vai := (l[6] as Vector3) - (l[0] as Vector3)
		if andando:
			vai.z += (vai.z - PASSADA_MEIO) * estica
		var ponta := junta + linha * vai
		ponta.y = (l[6] as Vector3).y + sobe + baixa
		alto[lado] = ponta.y
		pisa[lado] = andando and ponta.y < (corpo._p(lado + "ToeBase") as Vector3).y + PISA
		_perna(lado, l, ponta - junta, gira)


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


## Escreve o giro do quadril e as pernas do clipe que está tocando, no instante dele. Devolve a altura do quadril do clipe.
func _por_clipe(sk: Skeleton3D) -> float:
	var a: Animation = corpo.ap.get_animation(corpo.ap.current_animation)
	if not _trilhas.has(a):
		var t := {}
		var pre := sk.get_bone_name(corpo._o["Hips"]).trim_suffix("Hips")
		for i in a.get_track_count():
			var osso := String(a.track_get_path(i).get_concatenated_subnames()).trim_prefix(pre)
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and (osso == "Hips" or osso.trim_prefix("Left").trim_prefix("Right") in PERNA):
				t[osso] = i
			elif a.track_get_type(i) == Animation.TYPE_POSITION_3D and osso == "Hips":
				t[""] = i
		_trilhas[a] = t
	var onde: float = corpo.ap.current_animation_position
	for osso in _trilhas[a]:
		if osso != "":
			sk.set_bone_pose_rotation(corpo._o[osso], a.rotation_track_interpolate(_trilhas[a][osso], onde))
	return (corpo._a * a.position_track_interpolate(_trilhas[a][""], onde) * corpo._k).y


## Leva a perna do clipe (`l`: posição e base de cada osso) até a `ponta` pedida (a partir da junta do quadril). Ela gira
## inteira com `gira` e as juntas só mudam no que falta: andando reto, a perna é a do clipe.
func _perna(lado: String, l: Array, ponta: Vector3, gira: Basis) -> void:
	var joelho := gira * ((l[2] as Vector3) - (l[0] as Vector3))
	var pe := gira * ((l[4] as Vector3) - (l[0] as Vector3))
	var tornozelo := ponta - gira * ((l[6] as Vector3) - (l[4] as Vector3))
	var reta := pe.normalized()
	# perna quase esticada: o joelho dobra para onde o pé aponta
	var polo := joelho - reta * joelho.dot(reta) + gira * Vector3(0, 0, 0.02)
	var novo: Vector3 = corpo._ik(Vector3.ZERO, tornozelo, corpo._len[lado + "Coxa"], corpo._len[lado + "Canela"], polo)
	corpo._por_base(lado + "UpLeg", Basis(Quaternion(joelho.normalized(), novo.normalized())) * gira * (l[1] as Basis))
	corpo._por_base(lado + "Leg", Basis(Quaternion((pe - joelho).normalized(), (tornozelo - novo).normalized())) * gira * (l[3] as Basis))
	corpo._por_base(lado + "Foot", gira * (l[5] as Basis))
	corpo._por_base(lado + "ToeBase", gira * (l[7] as Basis))
