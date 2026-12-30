## O jogador caindo de uma pedra, de um muro ou de um barranco. Em vez de correr no ar ele abre os braços, deixa as pernas
## soltas e as estica quando o chão chega perto; ao pousar, os joelhos dobram de leve e ele segue no que estava fazendo.
## Cada máquina mede a queda no próprio boneco (quanto ele desceu e onde está o chão debaixo dele): o jogador do outro lado
## do coop cai igual e nada disto vai pela rede. Degrau, escada e ladeira não contam, porque neles o chão está sempre perto.
## Roda antes do porte da arma, que abre o braço dela (PorteArma.QUEDA), e da coreografia: o golpe no ar usa estas pernas.
extends SkeletonModifier3D

## Começa a cair descendo mais depressa que isto (m/s; uns 0,15 s fora do chão) se ainda falta mais que isto (m) até ele.
const VEL := 2.2
const ALTO := 0.6
## Pousou quando falta isto (m): numa ladeira a cápsula do jogador encosta de lado e o meio dela fica até 17 cm acima do chão.
const CHEGOU := 0.2
## Até onde (m) se procura o chão, e de que distância em diante as pernas se esticam para ele.
const PROCURA := 1.5
const ESTICA := 1.1
## Rapidez (1/s) com que a pose entra e sai.
const ENTRA := 9.0
const SAI := 6.0
## A chegada: quanto dura (s), quanto o quadril desce (m) e o tronco se inclina, e com que queda (m/s) é a mais forte.
const POUSO_DUR := 0.38
const POUSO_FUNDO := 0.16
const POUSO_INCL := deg_to_rad(17.0)
const POUSO_VEL := 11.0
## Até quanto (m) o corpo passa do pé que pousou antes de ele ir junto.
const PASSA := 0.45

## Pés a partir da junta do quadril (m: para fora, para cima, para a frente) e quanto a ponta deles aponta para baixo:
## [perna da frente, perna de trás], no ar e chegando ao chão.
const PERNAS := [[Vector3(0.05, -0.56, 0.27), 12.0], [Vector3(0.03, -0.62, -0.3), 52.0]]
const PERNAS_CHAO := [[Vector3(0.06, -0.8, 0.14), 4.0], [Vector3(0.05, -0.78, -0.13), 22.0]]
## Mãos a partir do ombro (m: para fora, para cima, para a frente), a do lado da perna de trás e a do lado da frente: no
## começo e na queda depressa, quando o vento leva os braços para cima.
const MAOS := [[Vector3(0.38, -0.1, 0.2), Vector3(0.4, -0.12, -0.04)], [Vector3(0.38, 0.2, 0.14), Vector3(0.4, 0.17, -0.05)]]

var corpo
var caindo := false
var _chao := PROCURA
var _vy := 0.0
var _vel := 0.0  # a maior velocidade desta queda
var _y := INF
var _peso := 0.0
var _peso_tronco := 0.0
var _outra := false  # outra ação tinha o corpo inteiro
var _frente := 1.0  # perna da frente: 1 = esquerda, -1 = direita
var _tempo := 0.0
var _onde := Vector3.ZERO  # onde ele pousou
var _pouso_t := POUSO_DUR
var _forca := 0.0


static func prender(quem, sk: Skeleton3D) -> Node:
	var c = load("res://scripts/queda_corpo.gd").new()
	c.name = "QuedaCorpo"
	c.corpo = quem
	sk.add_child(c)
	return c


## Quanto da pose de queda está no tronco e nos braços (0..1).
func no_tronco() -> float:
	return smoothstep(0.0, 1.0, _peso_tronco)


## Quanto da pose de queda está nas pernas (0..1).
func nas_pernas() -> float:
	return smoothstep(0.0, 1.0, _peso)


## Quanto (m) o quadril desce agora na chegada ao chão; os pés ficam onde estão e os joelhos dobram (pes_no_chao.gd).
func descida() -> float:
	return POUSO_FUNDO * _pouso()


## A chegada: 0 fora dela, 1 no ponto mais baixo da queda mais alta.
func _pouso() -> float:
	var u := _pouso_t / POUSO_DUR
	return _forca * smoothstep(0.0, 0.24, u) * (1.0 - smoothstep(0.24, 1.0, u))


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null or corpo.dono == null or delta <= 0.0:
		return
	_medir(delta)
	if _ocupado():
		_peso = 0.0
		_peso_tronco = 0.0
		_outra = true
		return
	if caindo and _outra:
		# soltou da parede ou saiu rolando da beira: quem faz a passagem é o suaviza_corpo.gd
		_peso = 1.0
		_peso_tronco = 1.0
	_outra = false
	# mirando ou carregando, o tronco e os braços continuam no que estavam fazendo
	var tronco: bool = caindo and not corpo.mira and corpo.carga <= 0.0
	_peso = move_toward(_peso, 1.0 if caindo else 0.0, delta * (ENTRA if caindo else SAI))
	_peso_tronco = move_toward(_peso_tronco, 1.0 if tronco else 0.0, delta * (ENTRA if tronco else SAI))
	if _peso > 0.0:
		_tempo += delta
		_pose(sk)
	var baque := _pouso()
	if baque > 0.0:
		for par in [["Spine", 0.45], ["Spine2", 0.55], ["Head", -0.5]]:
			corpo._por_base(par[0], Basis(Vector3.RIGHT, POUSO_INCL * baque * float(par[1])) * (corpo._base(par[0]) as Basis))


## Outra ação tem o corpo inteiro.
func _ocupado() -> bool:
	return corpo.montado or corpo.morto or corpo.escalando or corpo.rolando > 0.0 or corpo.esquivando() or corpo.em_movimento()


func _medir(dt: float) -> void:
	var y: float = corpo.dono.global_position.y
	var desceu := y - _y if _y != INF else 0.0
	_y = y
	if caindo:
		_onde = corpo.dono.global_position
	_pouso_t += dt
	if absf(desceu) > 1.5 or _ocupado():
		_vy = 0.0  # teletransporte, ou a descida é de outra ação
		caindo = false
		return
	_vy = lerpf(_vy, desceu / dt, clampf(dt * 20.0, 0.0, 1.0))
	if not caindo and _vy > -VEL and not _outra:
		return
	_chao = corpo.pes.chao_abaixo(PROCURA) if corpo.pes != null else 0.0
	if caindo:
		_vel = maxf(_vel, -_vy)
		if _chao < CHEGOU or (_vy > -0.4 and _tempo > 0.12):
			caindo = false
			_pouso_t = 0.0
			_forca = clampf(_vel / POUSO_VEL, 0.0, 1.0)
			if _peso >= 1.0:
				var lado := "Left" if _frente > 0.0 else "Right"
				var ponta: Vector3 = (corpo._p(lado + "ToeBase") as Vector3) - (corpo._p(lado + "Foot") as Vector3)
				corpo.pousar(lado, (PERNAS_CHAO[0][0] as Vector3).z + ponta.z)
	elif _chao > ALTO:
		caindo = true
		_vel = 0.0
		_tempo = 0.0
		_frente = 1.0 if (corpo._pos("LeftFoot") as Vector3).z >= (corpo._pos("RightFoot") as Vector3).z else -1.0


func _pose(sk: Skeleton3D) -> void:
	var o: Dictionary = corpo._o
	var hip: int = o["Hips"]
	var antes := {}
	for n in corpo.OSSOS:
		antes[n] = sk.get_bone_pose_rotation(o[n])
	var hip_antes := sk.get_bone_pose_position(hip)
	var perto := 1.0 - smoothstep(0.1, ESTICA, _chao)
	var vento := smoothstep(3.0, 11.0, _vel)
	var tronco := no_tronco()
	if tronco > 0.0:
		var giro := deg_to_rad(9.0) * _frente
		var incl := deg_to_rad(lerpf(13.0, 7.0, perto))
		corpo._por_base("Hips", Basis(Vector3.UP, -giro) * Basis(Vector3.RIGHT, incl * 0.4) * (corpo._b("Hips") as Basis), (corpo._p("Hips") as Vector3) - Vector3(0, 0.02, 0))
		for par in [["Spine", 0.35], ["Spine1", 0.7], ["Spine2", 1.0]]:
			corpo._por_base(par[0], Basis(Vector3.UP, giro * (2.0 * float(par[1]) - 1.0)) * Basis(Vector3.RIGHT, incl * float(par[1])) * (corpo._b(par[0]) as Basis))
		var peito := (corpo._base("Spine2") as Basis) * (corpo._b("Spine2") as Basis).inverse()
		# olha para onde vai pousar
		corpo._por_base("Neck", Basis(Vector3.RIGHT, deg_to_rad(12.0)) * (corpo._b("Neck") as Basis))
		corpo._por_base("Head", Basis(Vector3.RIGHT, deg_to_rad(18.0)) * (corpo._b("Head") as Basis))
		var i := 0
		for lado in ["Left", "Right"]:
			var s := 1.0 if lado == "Left" else -1.0
			i = 1 if s == _frente else 0
			var mao: Vector3 = (MAOS[0][i] as Vector3).lerp(MAOS[1][i], vento)
			mao += Vector3(0.0, 0.05 * sin(_tempo * 11.0 + i * 2.0), 0.05 * cos(_tempo * 11.0 + i * 2.0))
			mao.x *= s
			corpo._por_base(lado + "Shoulder", Basis(Vector3.BACK, deg_to_rad(7.0) * s * vento) * peito * (corpo._b(lado + "Shoulder") as Basis))
			corpo._braco(lado, (corpo._pos(lado + "Arm") as Vector3) + mao, Vector3(0.25 * s, -0.7, -0.6).normalized(), null)
		sk.set_bone_pose_position(hip, hip_antes.lerp(sk.get_bone_pose_position(hip), tronco))
		for n in corpo.OSSOS:
			sk.set_bone_pose_rotation(o[n], (antes[n] as Quaternion).slerp(sk.get_bone_pose_rotation(o[n]), tronco))
	var pernas := nas_pernas()
	var ficou := Vector3.ZERO
	if not caindo:
		# já no chão, o pé da frente fica onde pousou e o corpo passa por cima dele
		ficou = (corpo.modelo as Node3D).global_basis.orthonormalized().inverse() * (_onde - corpo.dono.global_position)
		ficou = Vector3(ficou.x, 0.0, ficou.z).limit_length(PASSA)
	for lado in ["Left", "Right"]:
		var s := 1.0 if lado == "Left" else -1.0
		var i := 0 if s == _frente else 1
		var pe: Vector3 = (PERNAS[i][0] as Vector3).lerp(PERNAS_CHAO[i][0], perto)
		pe.x *= s
		if i == 0:
			pe += ficou
		var ponta := lerpf(PERNAS[i][1], PERNAS_CHAO[i][1], perto)
		corpo._perna(lado, (corpo._pos(lado + "UpLeg") as Vector3) + pe, Vector3(0.12 * s, 0.0, 1.0).normalized(),
			Basis(Vector3.RIGHT, deg_to_rad(ponta)) * (corpo._b(lado + "Foot") as Basis))
		for n in [lado + "UpLeg", lado + "Leg", lado + "Foot", lado + "ToeBase"]:
			sk.set_bone_pose_rotation(o[n], (antes[n] as Quaternion).slerp(sk.get_bone_pose_rotation(o[n]), pernas))
