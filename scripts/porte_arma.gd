## Como o jogador leva a arma quando não está lutando: em pé na mão direita, com a cabeça dela para cima.
## Os clipes de andar e correr são de mãos vazias e a guarda parada foi feita para ser vista de lado: a arma ia para
## onde o pulso apontasse e, da câmera do jogo, que olha de cima, aparecia de ponta-cabeça.
## Roda logo depois da camada de golpes e só escreve o braço direito: parado, andando, correndo, montado, na cambalhota,
## no salto e nas prévias dos menus. Na carga, escalada, queda ou gesto ele larga o braço na hora; a passagem de uma ação
## para a outra é do suaviza_corpo.gd. O golpe da coreografia vem por cima e, no fim, volta para este porte.
extends SkeletonModifier3D

## Por tipo de arma, [parado, andando, correndo, montado ou mirando]: onde a mão segura o cabo, a partir do ombro direito, e para
## onde a arma aponta (espaço do modelo: +X esquerda, +Y cima, +Z frente; metros). Duas mãos paradas: [] = quem segura é
## o corpo.gd. Montado, a mão sobe e abre: com a coxa levantada na sela, o pé do cabo entrava nela. Na mira a esquerda
## está ocupada e a direita leva a arma sozinha, do mesmo jeito.
## A câmera do jogo desce 53 graus: a arma a mais de 37 graus do prumo já aparece deitada ou caída em algum
## dos lados para onde o jogador vira.
const UMA_MAO := [[Vector3(-0.18, -0.37, 0.24), Vector3(-0.38, 0.9, 0.2)], [Vector3(-0.18, -0.4, 0.16), Vector3(-0.34, 0.93, 0.14)],
	[Vector3(-0.13, -0.34, 0.21), Vector3(-0.32, 0.94, 0.05)], [Vector3(-0.26, -0.34, 0.16), Vector3(-0.3, 0.93, 0.2)]]
const PORTE := {
	"machado": UMA_MAO, "lamina": UMA_MAO, "maca": UMA_MAO,
	# em pé ao lado do corpo, como quem caminha com ele
	"cajado": [[Vector3(-0.2, -0.36, 0.2), Vector3(-0.08, 0.99, 0.06)], [Vector3(-0.18, -0.36, 0.18), Vector3(-0.1, 0.98, 0.12)], [Vector3(-0.15, -0.31, 0.18), Vector3(-0.16, 0.97, 0.04)],
		[Vector3(-0.28, -0.22, 0.1), Vector3(-0.08, 0.99, 0.1)]],
	# no ombro direito, com o cabo por fora dele: a pedra do Malho de Lodo é larga como um barril e ficava dentro da cabeça
	"martelo": [[], [Vector3(-0.13, -0.27, 0.22), Vector3(-0.28, 0.87, -0.36)], [Vector3(-0.13, -0.25, 0.22), Vector3(-0.28, 0.87, -0.36)],
		[Vector3(-0.2, -0.16, 0.24), Vector3(-0.28, 0.91, -0.3)]],
	# de pé ao lado do corpo
	"lanca": [[], [Vector3(-0.2, -0.38, 0.14), Vector3(-0.1, 0.96, 0.14)], [Vector3(-0.17, -0.3, 0.2), Vector3(-0.16, 0.97, 0.04)],
		[Vector3(-0.28, -0.22, 0.1), Vector3(-0.08, 0.99, 0.1)]],
}
const COTOVELO := Vector3(-0.55, -0.45, -0.7)
## No salto o corpo mergulha para a frente e a cabeça passava por dentro da arma: ela abre mais para a direita.
const SALTO := [Vector3(-0.2, -0.34, 0.32), Vector3(-0.45, 0.89, 0.09)]
## Caindo de uma pedra o braço da arma abre para o lado, como o outro (queda_corpo.gd).
const QUEDA := [Vector3(-0.35, -0.12, 0.17), Vector3(-0.42, 0.9, 0.1)]
## Na cambalhota o braço se abre e a arma vai deitada para trás, ao lado de quem rola: em pé, o corpo girava por dentro
## dela. O cotovelo é no espaço do peito, que dá a volta.
const CAMBALHOTA := [Vector3(-0.4, 0.155, 0.11), Vector3(-0.24, 0.12, -0.96)]
const COTOVELO_CAMBALHOTA := Vector3(-0.8, -0.6, 0.3)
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


## O braço da arma não está ocupado com golpe, carga, escalada, queda nem gesto (beber é com o esquerdo).
## No golpe da coreografia ele continua escrito: no clipe de andar a mão é vazia, e a arma passava por dentro do corpo
## na volta à guarda.
func _livre() -> bool:
	return not (corpo.morto or corpo.escalando or corpo.carga > 0.0 or (corpo.em_golpe() and not corpo.golpe_na_coreo)
		or (corpo.rolando > 0.0 and not corpo.esquivando()) or (corpo.em_movimento() and not _saltando())
		or not corpo.acao in ["", "beber"] or (corpo.harpa != null and corpo.harpa.estado != 0))


func _saltando() -> bool:
	return corpo.em_movimento() and corpo.ap.current_animation == corpo.CLIPE_SALTO[0]


func _process_modification_with_delta(delta: float) -> void:
	if corpo == null or get_skeleton() == null:
		return
	var dt: float = delta * (corpo.ap.speed_scale if corpo.ap != null else 1.0)
	var vel: float = corpo.vel if not corpo.montado else 0.0
	_anda = move_toward(_anda, 1.0 if vel > VEL_ANDA else 0.0, dt * TROCA)
	_corre = move_toward(_corre, 1.0 if vel > corpo.CLIPE_CORRE else 0.0, dt * TROCA)
	var quer := 1.0 if _livre() else 0.0
	_peso = quer if corpo.suaviza != null else move_toward(_peso, quer, dt * (ASSENTA if quer > 0.0 else 10.0))
	if not PORTE.has(corpo.tipo) or _peso <= 0.0:
		return
	if corpo.esquivando():
		var peito: Basis = (corpo._base("Spine2") as Basis) * (corpo._b("Spine2") as Basis).inverse()
		_levar(CAMBALHOTA[0], CAMBALHOTA[1], _peso, peito * COTOVELO_CAMBALHOTA, 0.0)
		return
	if _saltando():
		_levar(SALTO[0], SALTO[1], _peso)
		return
	var p: Array = PORTE[corpo.tipo]
	var peso := _peso
	var cai: float = corpo.queda.no_tronco() if corpo.queda != null else 0.0
	var parado: Array = p[3 if corpo.montado or corpo.mira else 0]
	if parado.is_empty():
		# sai da pose de duas mãos do corpo.gd conforme ela dá lugar ao andar, sem passar pela mão vazia do clipe
		peso *= maxf(clampf(2.0 * (1.0 - corpo.influence), 0.0, 1.0), cai)
		parado = p[1]
	if peso <= 0.0:
		return
	var anda := 0.0 if corpo.mira else _anda
	var corre := 0.0 if corpo.mira else _corre
	var mao: Vector3 = (parado[0] as Vector3).lerp(p[1][0], anda).lerp(p[2][0], corre)
	var dir: Vector3 = (parado[1] as Vector3).lerp(p[1][1], anda).lerp(p[2][1], corre)
	_levar(mao.lerp(QUEDA[0], cai), dir.lerp(QUEDA[1], cai), peso, COTOVELO, 1.0 - cai)


func _levar(mao: Vector3, dir: Vector3, peso: float, cotovelo := COTOVELO, balanco := 1.0) -> void:
	var sk := get_skeleton()
	var ombro: Vector3 = corpo._pos("RightArm")
	var solto := ((corpo._pos("RightHand") as Vector3) - ombro - MEIO).limit_length(0.4) * _anda * balanco
	var antes := {}
	for nome in ["RightArm", "RightForeArm", "RightHand"]:
		antes[corpo._o[nome]] = sk.get_bone_pose_rotation(corpo._o[nome])
	var p := ombro + mao + solto * BALANCO
	var y := (dir - Vector3(0, 0, solto.z * INERCIA)).normalized()
	# primeiro o braço com o pulso reto; depois a mão gira em volta do cabo até ficar o mais perto disso
	corpo._braco("Right", p, cotovelo, null)
	var base: Basis = corpo._menos_torcido("Right", corpo._base_da_mao(y, Vector3(0, 0, 1)), 1.0)
	corpo._braco("Right", corpo._pulso(p, base), cotovelo, base, corpo.PULSO_PARADO)
	if peso < 1.0:
		for i in antes:
			sk.set_bone_pose_rotation(i, (antes[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), peso))
