## Gestos do lobby: acenar, chamar, agradecer e comemorar. Entra depois de todas as animações e só escreve braços,
## tronco e cabeça, então serve para qualquer personagem, com arma, escudo ou de mãos vazias.
## Medidas nos eixos do corpo.gd: + esquerda, + cima, + frente, a partir do ombro (m).
extends SkeletonModifier3D

const LISTA := [
	{"nome": "Acenar", "texto": "Olá!", "cor": Color(1.0, 0.9, 0.45), "dura": 2.2},
	{"nome": "Chamar", "texto": "Vamos!", "cor": Color(0.55, 1.0, 0.6), "dura": 2.0},
	{"nome": "Agradecer", "texto": "Valeu!", "cor": Color(0.6, 0.85, 1.0), "dura": 2.0},
	{"nome": "Comemorar", "texto": "Pelo Sino!", "cor": Color(1.0, 0.62, 0.3), "dura": 2.4},
]
## Tempo (s) para entrar no gesto e para voltar à pose parada.
const ENTRA := 0.28
const SAI := 0.4
const OSSOS := ["Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]

var corpo
var qual := -1
var _t := 0.0


## Prende os gestos no esqueleto que `pose` (Corpo) anima. null quando o boneco não tem esqueleto próprio.
static func prender(pose_do_corpo) -> SkeletonModifier3D:
	if pose_do_corpo == null or pose_do_corpo._sk == null:
		return null
	var g: SkeletonModifier3D = load("res://scripts/gestos_lobby.gd").new()
	g.corpo = pose_do_corpo
	pose_do_corpo._sk.add_child(g)
	return g


func tocar(i: int) -> void:
	qual = clampi(i, 0, LISTA.size() - 1)
	_t = 0.0


## Altura do pulo da comemoração agora (m): quem mexe no lugar do personagem é o boneco.
func pulo() -> float:
	if qual != 3:
		return 0.0
	return absf(sin(_t * TAU * 1.25)) * 0.13 * _peso()


func _peso() -> float:
	if qual < 0:
		return 0.0
	var dura := float(LISTA[qual]["dura"])
	return smoothstep(0.0, ENTRA, _t) * smoothstep(dura, dura - SAI, _t)


func _process_modification_with_delta(delta: float) -> void:
	if corpo == null or qual < 0:
		return
	_t += delta
	if _t >= float(LISTA[qual]["dura"]):
		qual = -1
		return
	var peso := _peso()
	var antes := {}
	for o in OSSOS:
		antes[o] = (corpo._base(o) as Basis).get_rotation_quaternion()
	match qual:
		0:
			_tronco(-0.04, 0.0, 0.05)
			# com o arco acena a direita, que está livre; com uma lâmina em cada mão, a da esquerda fica de pé
			var s := -1.0 if corpo.tipo == "arco" else 1.0
			var lado := "Right" if s < 0.0 else "Left"
			var de_pe = corpo._base_da_mao_esq(Vector3(0.3, 0.95, 0.0), Vector3(0, 0, 1)) if corpo.tipo == "gemeas" else null
			_mao(lado, Vector3(s * (0.2 + 0.13 * sin(_t * TAU * 1.9)), 0.36, 0.14), Vector3(s * 0.8, -0.5, -0.2), de_pe)
		1:
			var soco := absf(sin(_t * TAU * 0.9))
			_tronco(-0.1 * soco, -0.12, 0.0)
			_mao("Right", Vector3(-0.1, 0.3 + 0.2 * soco, 0.12), Vector3(-0.9, -0.2, 0.1))
		2:
			_tronco(0.42, 0.0, 0.0)
			_mao("Right", Vector3(0.2, -0.2, 0.22), Vector3(-0.8, -0.5, 0.1))
		3:
			var bate := sin(_t * TAU * 1.25)
			_tronco(-0.1, 0.1 * bate, 0.0)
			_mao("Left", Vector3(0.14, 0.42 + 0.06 * bate, 0.06), Vector3(0.9, -0.2, 0.0))
			_mao("Right", Vector3(-0.14, 0.42 - 0.06 * bate, 0.06), Vector3(-0.9, -0.2, 0.0))
	if peso >= 1.0:
		return
	var depois := {}
	for o in OSSOS:
		depois[o] = (corpo._base(o) as Basis).get_rotation_quaternion()
	for o in OSSOS:
		corpo._por_base(o, Basis((antes[o] as Quaternion).slerp(depois[o], peso)))


## Inclina o tronco (`frente`), gira (`lado`) e tomba (`tomba`), em rad; a cabeça segue um pouco menos.
func _tronco(frente: float, lado: float, tomba: float) -> void:
	var antes := {}
	for o in ["Spine", "Spine1", "Spine2", "Neck", "Head"]:
		antes[o] = corpo._base(o)
	for par in [["Spine", 0.35], ["Spine1", 0.7], ["Spine2", 1.0], ["Neck", 1.0], ["Head", 0.8]]:
		var q := float(par[1])
		corpo._por_base(par[0], Basis(Vector3.RIGHT, frente * q) * Basis(Vector3.UP, lado * q) * Basis(Vector3.BACK, tomba * q) * (antes[par[0]] as Basis))


func _mao(lado: String, pulso: Vector3, cotovelo: Vector3, mao = null) -> void:
	corpo._braco(lado, corpo._pos(lado + "Arm") + pulso, cotovelo.normalized(), mao)
