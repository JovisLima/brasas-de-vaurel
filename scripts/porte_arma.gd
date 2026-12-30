## Como o jogador leva a arma quando não está lutando: em pé na mão direita, com a cabeça dela para cima.
## Os clipes de andar e correr são de mãos vazias e a guarda parada foi feita para ser vista de lado: a arma ia para
## onde o pulso apontasse e, da câmera do jogo, que olha de cima, aparecia de ponta-cabeça.
## Roda logo depois da camada de golpes e só escreve o braço que leva arma (o direito; com arma na mão esquerda, também ele):
## parado, andando, correndo, montado, na cambalhota, no salto e nas prévias dos menus. Na carga, escalada, queda ou gesto ele
## larga o braço na hora; a passagem de uma ação para a outra é do suaviza_corpo.gd. O golpe da coreografia vem por cima e, no
## fim, volta para este porte.
extends SkeletonModifier3D

## Por tipo de arma, [parado, andando, correndo, montado ou mirando]: onde a mão segura o cabo, a partir do ombro direito, e para
## onde a arma aponta (null = pulso reto, sem cabo) (espaço do modelo: +X esquerda, +Y cima, +Z frente; metros). Duas mãos
## paradas: [] = quem segura é o corpo.gd. Montado, a mão sobe e abre: com a coxa levantada na sela, o pé do cabo entrava nela.
## Na mira a esquerda está ocupada e a direita leva a arma sozinha, do mesmo jeito.
## A câmera do jogo desce 53 graus: a arma a mais de 37 graus do prumo já aparece deitada ou caída em algum
## dos lados para onde o jogador vira.
const UMA_MAO := [[Vector3(-0.18, -0.37, 0.24), Vector3(-0.38, 0.9, 0.2)], [Vector3(-0.18, -0.4, 0.16), Vector3(-0.34, 0.93, 0.14)],
	[Vector3(-0.13, -0.34, 0.21), Vector3(-0.32, 0.94, 0.05)], [Vector3(-0.26, -0.34, 0.16), Vector3(-0.3, 0.93, 0.2)]]
const EM_PE := [[], [Vector3(-0.2, -0.38, 0.14), Vector3(-0.1, 0.96, 0.14)], [Vector3(-0.17, -0.3, 0.2), Vector3(-0.16, 0.97, 0.04)],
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
	# espadão e âncora: a mão à frente do peito e a arma caída para trás, rente ao ombro por fora
	"montante": [[], [Vector3(-0.1, -0.23, 0.28), Vector3(-0.16, 0.92, -0.3)], [Vector3(-0.1, -0.21, 0.28), Vector3(-0.16, 0.92, -0.3)],
		[Vector3(-0.29, -0.17, 0.14), Vector3(-0.12, 0.97, -0.2)]],
	"ancora": [[], [Vector3(-0.16, -0.22, 0.3), Vector3(-0.12, 0.92, -0.36)], [Vector3(-0.16, -0.2, 0.3), Vector3(-0.12, 0.92, -0.36)],
		[Vector3(-0.32, -0.1, 0.28), Vector3(-0.1, 0.95, -0.33)]],
	"gemeas": UMA_MAO,
	# a funda pende da mão, que fica um pouco afastada para a bolsa balançar fora da perna
	"funda": [[Vector3(-0.2, -0.3, 0.2), null], [Vector3(-0.2, -0.3, 0.18), null], [Vector3(-0.18, -0.22, 0.24), null], [Vector3(-0.3, -0.16, 0.24), null]],
	# punhos de pedra pesados: cotovelos abertos, longe das coxas
	"manopla": [[Vector3(-0.2, -0.36, 0.17), null], [Vector3(-0.19, -0.33, 0.19), null], [Vector3(-0.17, -0.26, 0.24), null], [Vector3(-0.22, -0.3, 0.24), null]],
}
## O mesmo para o que vai na mão esquerda, já do lado dela. O arco vai quase em pé, com a corda para trás.
const PORTE_ESQ := {
	"gemeas": [[Vector3(0.18, -0.37, 0.24), Vector3(0.38, 0.9, 0.2)], [Vector3(0.18, -0.4, 0.16), Vector3(0.34, 0.93, 0.14)],
		[Vector3(0.13, -0.34, 0.21), Vector3(0.32, 0.94, 0.05)], [Vector3(0.26, -0.34, 0.16), Vector3(0.3, 0.93, 0.2)]],
	"manopla": [[Vector3(0.2, -0.36, 0.17), null], [Vector3(0.19, -0.33, 0.19), null], [Vector3(0.17, -0.26, 0.24), null], [Vector3(0.22, -0.3, 0.24), null]],
	"arco": [[Vector3(0.23, -0.4, 0.16), Vector3(0.12, 0.97, 0.2)], [Vector3(0.23, -0.37, 0.18), Vector3(0.12, 0.97, 0.16)],
		[Vector3(0.22, -0.29, 0.22), Vector3(0.14, 0.96, 0.18)], [Vector3(0.38, -0.14, 0.16), Vector3(-0.1, 0.98, 0.16)]],
}
## Mirando, é a mão esquerda que aponta para onde o disparo vai (corpo.gd): a lâmina dela aponta junto, em vez de pender.
const MIRA_GEMEAS := [Vector3(-0.08, -0.12, 0.42), Vector3(-0.06, 0.5, 0.86)]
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
	if _peso <= 0.0:
		return
	if PORTE.has(corpo.tipo):
		_lado("Right", PORTE[corpo.tipo])
	if corpo.punho_esq == null or not PORTE_ESQ.has(corpo.tipo) or corpo.acao == "beber":
		return
	if not corpo.mira:
		_lado("Left", PORTE_ESQ[corpo.tipo])
	elif corpo.tipo == "gemeas":
		_levar("Left", MIRA_GEMEAS[0], MIRA_GEMEAS[1], _peso, COTOVELO * Vector3(-1, 1, 1), 0.0)


func _lado(lado: String, p: Array) -> void:
	var s := Vector3(1.0 if lado == "Right" else -1.0, 1.0, 1.0)
	var no_ar := _saltando()
	if (no_ar or corpo.esquivando()) and p[1][1] == null:
		return  # punho sem cabo: o clipe serve
	if corpo.esquivando():
		var peito: Basis = (corpo._base("Spine2") as Basis) * (corpo._b("Spine2") as Basis).inverse()
		_levar(lado, CAMBALHOTA[0] * s, CAMBALHOTA[1] * s, _peso, peito * (COTOVELO_CAMBALHOTA * s), 0.0)
		return
	if no_ar:
		var salto: Array = p[3] if corpo.tipo == "arco" else [SALTO[0] * s, SALTO[1] * s]  # o arco é comprido para os dois lados da mão
		_levar(lado, salto[0], salto[1], _peso, COTOVELO * s)
		return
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
	var dir = null
	if parado[1] != null:
		dir = (parado[1] as Vector3).lerp(p[1][1], anda).lerp(p[2][1], corre).lerp(QUEDA[1] * s, cai)
	_levar(lado, mao.lerp(QUEDA[0] * s, cai), dir, peso, COTOVELO * s, 1.0 - cai)


func _levar(lado: String, mao: Vector3, dir, peso: float, cotovelo: Vector3, balanco := 1.0) -> void:
	var sk := get_skeleton()
	var meio := MEIO * Vector3(1.0 if lado == "Right" else -1.0, 1.0, 1.0)
	var ombro: Vector3 = corpo._pos(lado + "Arm")
	var solto := ((corpo._pos(lado + "Hand") as Vector3) - ombro - meio).limit_length(0.4) * _anda * balanco
	var antes := {}
	for nome in [lado + "Arm", lado + "ForeArm", lado + "Hand"]:
		antes[corpo._o[nome]] = sk.get_bone_pose_rotation(corpo._o[nome])
	var p := ombro + mao + solto * BALANCO
	corpo._braco(lado, p, cotovelo, null)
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
		if not corpo.tipo in corpo.COM_FRENTE:
			base = corpo._menos_torcido(lado, base, 1.0)
		corpo._braco(lado, p - base * pega, cotovelo, base, corpo.PULSO_PARADO)
	if peso < 1.0:
		for i in antes:
			sk.set_bone_pose_rotation(i, (antes[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), peso))
