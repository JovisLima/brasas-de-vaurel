## Como o jogador leva a arma quando não está lutando: em pé na mão direita, com a cabeça dela para cima.
## Os clipes de andar e correr são de mãos vazias e a guarda parada foi feita para ser vista de lado: a arma ia para
## onde o pulso apontasse e, da câmera do jogo, que olha de cima, aparecia de ponta-cabeça.
## Roda logo depois da camada de golpes e só escreve o braço direito: parado, andando, correndo, montado e nas prévias
## dos menus. Em golpe, carga, esquiva, salto, escalada, queda ou gesto ele larga o braço na hora; a passagem de uma ação
## para a outra é do suaviza_corpo.gd.
extends SkeletonModifier3D

## Por tipo de arma, [parado, andando, correndo, montado]: onde a mão segura o cabo, a partir do ombro direito, e para
## onde a arma aponta (null = pulso reto, sem cabo) (espaço do modelo: +X esquerda, +Y cima, +Z frente; metros). Duas mãos
## paradas: [] = quem segura é o corpo.gd. Montado, a mão sobe e abre: com a coxa levantada na sela, o pé do cabo entrava nela.
## A câmera do jogo desce 53 graus: a arma a mais de 37 graus do prumo já aparece deitada ou caída em algum
## dos lados para onde o jogador vira.
const UMA_MAO := [[Vector3(-0.18, -0.37, 0.24), Vector3(-0.38, 0.9, 0.2)], [Vector3(-0.18, -0.4, 0.16), Vector3(-0.34, 0.93, 0.14)],
	[Vector3(-0.13, -0.34, 0.21), Vector3(-0.32, 0.94, 0.05)], [Vector3(-0.26, -0.34, 0.16), Vector3(-0.3, 0.93, 0.2)]]
const EM_PE := [[], [Vector3(-0.2, -0.38, 0.14), Vector3(-0.1, 0.96, 0.14)], [Vector3(-0.15, -0.3, 0.2), Vector3(-0.16, 0.97, 0.04)],
	[Vector3(-0.28, -0.22, 0.1), Vector3(-0.08, 0.99, 0.1)]]
const PORTE := {
	"machado": UMA_MAO, "lamina": UMA_MAO, "maca": UMA_MAO,
	# em pé ao lado do corpo, como quem caminha com ele
	"cajado": [[Vector3(-0.2, -0.36, 0.2), Vector3(-0.08, 0.99, 0.06)], [Vector3(-0.18, -0.36, 0.18), Vector3(-0.1, 0.98, 0.12)], [Vector3(-0.15, -0.31, 0.18), Vector3(-0.16, 0.97, 0.04)],
		[Vector3(-0.28, -0.22, 0.1), Vector3(-0.08, 0.99, 0.1)]],
	# no ombro direito, com o cabo por fora dele: a pedra do Malho de Lodo é larga como um barril e ficava dentro da cabeça
	"martelo": [[], [Vector3(-0.13, -0.27, 0.22), Vector3(-0.28, 0.87, -0.36)], [Vector3(-0.13, -0.25, 0.22), Vector3(-0.28, 0.87, -0.36)],
		[Vector3(-0.2, -0.16, 0.24), Vector3(-0.28, 0.91, -0.3)]],
	# de pé ao lado do corpo
	"lanca": EM_PE, "foice": EM_PE,
	# espadão e âncora são estreitos: descansam no ombro
	"montante": [[], [Vector3(0.0, -0.3, 0.23), Vector3(-0.14, 0.86, -0.48)], [Vector3(0.0, -0.28, 0.23), Vector3(-0.14, 0.86, -0.48)],
		[Vector3(-0.29, -0.17, 0.14), Vector3(-0.12, 0.97, -0.2)]],
	"ancora": [[], [Vector3(0.0, -0.27, 0.23), Vector3(-0.12, 0.87, -0.46)], [Vector3(0.0, -0.25, 0.23), Vector3(-0.12, 0.87, -0.46)],
		[Vector3(-0.29, -0.16, 0.16), Vector3(-0.19, 0.95, -0.24)]],
	"gemeas": UMA_MAO,
	# punhos de pedra pesados: cotovelos abertos, longe das coxas
	"manopla": [[Vector3(-0.2, -0.36, 0.17), null], [Vector3(-0.19, -0.33, 0.19), null], [Vector3(-0.17, -0.26, 0.24), null], [Vector3(-0.22, -0.3, 0.24), null]],
}
## O mesmo para o que vai na mão esquerda, já do lado dela. O arco vai quase em pé, com a corda para trás.
const PORTE_ESQ := {
	"gemeas": [[Vector3(0.18, -0.37, 0.24), Vector3(0.38, 0.9, 0.2)], [Vector3(0.18, -0.4, 0.16), Vector3(0.34, 0.93, 0.14)],
		[Vector3(0.13, -0.34, 0.21), Vector3(0.32, 0.94, 0.05)], [Vector3(0.26, -0.34, 0.16), Vector3(0.3, 0.93, 0.2)]],
	"manopla": [[Vector3(0.2, -0.36, 0.17), null], [Vector3(0.19, -0.33, 0.19), null], [Vector3(0.17, -0.26, 0.24), null], [Vector3(0.22, -0.3, 0.24), null]],
	"arco": [[Vector3(0.17, -0.42, 0.14), Vector3(0.3, 0.93, 0.22)], [Vector3(0.17, -0.4, 0.14), Vector3(0.3, 0.93, 0.22)],
		[Vector3(0.16, -0.32, 0.18), Vector3(0.3, 0.92, 0.26)], [Vector3(0.28, -0.22, 0.1), Vector3(0.12, 0.98, 0.16)]],
}
const COTOVELO := Vector3(-0.55, -0.45, -0.7)
## Meio do balanço da mão nos clipes, a partir do ombro, e quanto dele sobra na mão que leva a arma. A cabeça da arma
## fica um pouco para trás da mão que balança (INERCIA).
const MEIO := Vector3(-0.06, -0.38, 0.05)
const BALANCO := Vector3(0.3, 0.3, 0.35)
const INERCIA := 0.3
const VEL_ANDA := 0.4
## Rapidez (1/s) com que o braço assenta no fim de um golpe (só no corpo sem suaviza_corpo.gd) e muda de ritmo.
const ASSENTA := 4.0
const TROCA := 5.0

var corpo
var _peso := 1.0
var _anda := 0.0
var _corre := 0.0


static func prender(quem, sk: Skeleton3D) -> Node:
	if quem.punho == null:
		return null
	var c = load("res://scripts/porte_arma.gd").new()
	c.name = "PorteArma"
	c.corpo = quem
	sk.add_child(c)
	return c


## O braço da arma não está ocupado com golpe, carga, esquiva, salto, escalada nem gesto (beber é com o esquerdo).
func _livre() -> bool:
	return not (corpo.morto or corpo.escalando or corpo.carga > 0.0 or corpo.em_golpe() or corpo.em_coreografia() or corpo.rolando > 0.0
		or corpo.esquivando() or corpo.em_movimento() or not corpo.acao in ["", "beber"] or (corpo.harpa != null and corpo.harpa.estado != 0))


func _process_modification_with_delta(delta: float) -> void:
	if corpo == null or get_skeleton() == null:
		return
	var dt: float = delta * (corpo.ap.speed_scale if corpo.ap != null else 1.0)
	var vel: float = corpo.vel if not corpo.montado else 0.0
	_anda = move_toward(_anda, 1.0 if vel > VEL_ANDA else 0.0, dt * TROCA)
	_corre = move_toward(_corre, 1.0 if vel > corpo.CLIPE_CORRE else 0.0, dt * TROCA)
	var quer := 1.0 if _livre() else 0.0
	_peso = quer if corpo.suaviza != null else move_toward(_peso, quer, dt * (ASSENTA if quer > 0.0 else 10.0))
	if _peso <= 0.0:
		return
	if PORTE.has(corpo.tipo):
		_lado("Right", PORTE[corpo.tipo])
	if corpo.punho_esq != null and PORTE_ESQ.has(corpo.tipo) and corpo.acao != "beber":
		_lado("Left", PORTE_ESQ[corpo.tipo])


func _lado(lado: String, p: Array) -> void:
	var peso := _peso
	var parado: Array = p[3 if corpo.montado else 0]
	if parado.is_empty():
		# sai da pose de duas mãos do corpo.gd conforme ela dá lugar ao andar, sem passar pela mão vazia do clipe
		peso *= clampf(2.0 * (1.0 - corpo.influence), 0.0, 1.0)
		parado = p[1]
	if peso <= 0.0:
		return
	var mao: Vector3 = (parado[0] as Vector3).lerp(p[1][0], _anda).lerp(p[2][0], _corre)
	var dir = null
	if parado[1] != null:
		dir = (parado[1] as Vector3).lerp(p[1][1], _anda).lerp(p[2][1], _corre)
	_levar(lado, mao, dir, peso)


func _levar(lado: String, mao: Vector3, dir, peso: float) -> void:
	var sk := get_skeleton()
	var s := Vector3(1.0 if lado == "Right" else -1.0, 1.0, 1.0)
	var ombro: Vector3 = corpo._pos(lado + "Arm")
	var solto := ((corpo._pos(lado + "Hand") as Vector3) - ombro - MEIO * s).limit_length(0.4) * _anda
	var antes := {}
	for nome in [lado + "Arm", lado + "ForeArm", lado + "Hand"]:
		antes[corpo._o[nome]] = sk.get_bone_pose_rotation(corpo._o[nome])
	var p := ombro + mao + solto * BALANCO
	var polo := COTOVELO * s
	corpo._braco(lado, p, polo, null)
	if dir != null:
		# primeiro o braço com o pulso reto; depois a mão gira em volta do cabo até ficar o mais perto disso
		var y := ((dir as Vector3) - Vector3(0, 0, solto.z * INERCIA)).normalized()
		var pega: Vector3 = corpo.punho.position
		var base: Basis
		if lado == "Right":
			base = corpo._base_da_mao(y, Vector3(0, 0, 1))
		else:
			base = corpo._base_da_mao_esq(y, Vector3(0, 0, 1))
			pega = corpo.punho_esq.position
		if corpo.tipo != "arco":  # o arco tem frente: a corda fica para trás
			base = corpo._menos_torcido(lado, base, 1.0)
		corpo._braco(lado, p - base * pega, polo, base, corpo.PULSO_PARADO)
	if peso < 1.0:
		for i in antes:
			sk.set_bone_pose_rotation(i, (antes[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), peso))
