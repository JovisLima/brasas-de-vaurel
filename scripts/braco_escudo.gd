## Braço do escudo (Baluarte): depois de todas as animações, leva o braço esquerdo para onde fica o de quem segura
## um escudo: dobrado ao lado do corpo andando, à frente do peito no golpe, na Investida de Escudo e na Muralha
## Viva. O escudo já vai preso no antebraço (escudo.gd): aqui só se escreve a rotação do braço, do antebraço e da mão.
## Quem manda na guarda é o player.gd, por `corpo.guarda` ("", "investida" ou "muralha"), e o boneco.gd ("vitrine").
extends SkeletonModifier3D

## pose -> [pulso a partir do ombro (m: + esquerda, + cima, + frente), para onde o cotovelo aponta, para onde a frente
## do escudo olha, quanto a pose acompanha o giro do tronco]
const POSES := {
	"parado": [Vector3(-0.02, -0.3, 0.26), Vector3(0.55, -0.8, -0.35), Vector3(0.62, 0.05, 0.78), 1.0],
	"andando": [Vector3(0.05, -0.3, 0.23), Vector3(0.7, -0.6, -0.45), Vector3(0.85, 0.05, 0.5), 1.0],
	"golpe": [Vector3(-0.04, -0.24, 0.27), Vector3(0.6, -0.8, -0.2), Vector3(0.45, 0.05, 0.9), 0.7],
	# o cotovelo recua e o escudo abre para o lado: a arma passa pela frente do corpo sem atravessar a chapa
	"aberto": [Vector3(0.24, -0.12, -0.1), Vector3(0.7, -0.4, -0.6), Vector3(1.0, 0.1, 0.0), 0.7],
	# aqui o antebraço vai deitado na frente do peito, para o escudo ficar em pé
	"investida": [Vector3(-0.2, -0.2, 0.22), Vector3(0.75, -0.45, 0.47), Vector3(-0.05, 0.12, 1.0), 0.0],
	"muralha": [Vector3(-0.23, -0.18, 0.22), Vector3(0.75, -0.45, 0.47), Vector3(0.0, 0.04, 1.0), 0.0],
	# o escudo sobe na cara de quem está na frente (fim da Investida) e se ergue antes de ser cravado (Muralha Viva)
	"pancada": [Vector3(-0.16, -0.04, 0.4), Vector3(0.75, -0.3, 0.5), Vector3(0.0, 0.3, 1.0), 0.0],
	"erguido": [Vector3(-0.2, 0.0, 0.36), Vector3(0.75, -0.3, 0.5), Vector3(0.0, 0.2, 1.0), 0.0],
	# parado para ser visto (lobby e prévia dos menus): a frente do escudo virada para a câmera, sem tapar o peito
	"vitrine": [Vector3(-0.12, -0.3, 0.25), Vector3(0.8, -0.6, 0.0), Vector3(0.38, 0.16, 0.91), 1.0],
}
## Golpes em que a coreografia usa o braço do escudo: aqui o braço fica com a animação.
const LIVRES := ["escudada", "vigia_escudada"]
## Golpes que armam com a arma do lado do escudo: até que instante do movimento (s) ele fica "aberto".
const ABRE := {"redemoinho": 0.32, "sino_meia_lua": 0.36, "talho_reves": 0.14}
## Habilidades feitas com o escudo: [até que instante do movimento (s), pose]. O corpo fica com a coreografia, e o braço
## sai daqui para a chapa continuar em pé: só com a mão no lugar certo ela deitava e a borda encostava no rosto.
const NAS_HABILIDADES := {
	"investida_escudo": [[0.44, "investida"], [INF, "pancada"]],
	"muralha_viva": [[0.18, "erguido"], [INF, "muralha"]],
}
## Rapidez (1/s) com que o braço passa de uma pose para outra e com que entra e sai do controle.
const RITMO := 14.0
const ENTRA := 7.0
const SAI := 14.0
## O tronco se joga para a frente e o ombro do escudo vai adiante: [inclinação, giro]. Na Muralha Viva é para quem anda
## com ela erguida, encolhido atrás da chapa; parado o corpo inteiro vem do clipe "escudo_firme" (camada_golpes.gd).
const TRONCO := {"investida": [deg_to_rad(20.0), deg_to_rad(-30.0)], "muralha": [deg_to_rad(17.0), deg_to_rad(-40.0)]}

var corpo
var _peso := 0.0
var _pulso := Vector3(-0.02, -0.3, 0.26)
var _cotovelo := Vector3(0.55, -0.8, -0.35)
var _frente := Vector3(0.62, 0.05, 0.78)
var _segue := 1.0
var _tronco := 0.0
var _incl := 0.0
var _giro := 0.0


## Lado de fora do antebraço que vai em `d`, com a referência do cotovelo em `ref` (a mesma conta de Corpo._apontar).
static func fora_do_braco(d: Vector3, ref: Vector3) -> Vector3:
	return d.cross((ref - d * ref.dot(d)).normalized()).normalized()


## Pose que o braço procura agora ("" = o braço fica com a animação).
func pose() -> String:
	if corpo.morto or corpo.escalando or corpo.mira or corpo.duas_maos() or corpo.punho_esq != null or corpo.rolando > 0.0 or corpo.esquivando() \
			or corpo.em_movimento() or corpo.acao != "":
		return ""
	if corpo.em_golpe():
		var t: float = corpo.golpe_t * (corpo.coreo.ritmo if corpo.coreo != null else 1.0) + corpo.golpe_ini
		for par in NAS_HABILIDADES.get(corpo.golpe, []):
			if t < par[0]:
				return par[1]
		if corpo.golpe in LIVRES or corpo.tipo == "soco":
			return ""
		return "aberto" if t < float(ABRE.get(String(corpo.golpe).trim_suffix("_forte"), 0.0)) else "golpe"
	if corpo.preparo >= 0.0 and ABRE.has(corpo.preparo_nome):
		return "aberto"
	if POSES.has(corpo.guarda):
		return corpo.guarda
	if corpo.carga > 0.0:
		return "golpe"
	return "andando" if corpo.vel > 0.6 and not corpo.montado else "parado"


func _process_modification_with_delta(delta: float) -> void:
	if corpo == null or corpo._sk == null:
		return
	var nome := pose()
	_peso = move_toward(_peso, 0.0 if nome == "" else 1.0, delta * (SAI if nome == "" else ENTRA))
	var quer_tronco := 1.0 if not corpo.em_golpe() and (nome == "investida" or (nome == "muralha" and corpo.vel > 0.6 and not corpo.montado)) else 0.0
	if quer_tronco > 0.0:
		var ja := 1.0 - exp(-RITMO * delta) if _tronco > 0.0 else 1.0
		_incl = lerpf(_incl, TRONCO[nome][0], ja)
		_giro = lerpf(_giro, TRONCO[nome][1], ja)
	_tronco = move_toward(_tronco, quer_tronco, delta * 9.0)
	if nome != "":
		var alvo: Array = POSES[nome]
		var f := 1.0 - exp(-RITMO * delta)
		_pulso = _pulso.lerp(alvo[0], f)
		_cotovelo = _cotovelo.lerp(alvo[1], f)
		_frente = _frente.lerp(alvo[2], f)
		_segue = lerpf(_segue, float(alvo[3]), f)
	if _tronco > 0.0:
		_jogar_tronco()
	if _peso > 0.0:
		_levar_braco(smoothstep(0.0, 1.0, _peso))


## O ombro esquerdo vai na frente e o tronco se inclina, com as pernas ainda correndo.
func _jogar_tronco() -> void:
	var t := smoothstep(0.0, 1.0, _tronco)
	var antes := {}
	for o in ["Spine", "Spine1", "Spine2", "Neck", "Head"]:
		antes[o] = corpo._base(o)
	for par in [["Spine", 0.4], ["Spine1", 0.75], ["Spine2", 1.0], ["Neck", 0.5]]:
		var q := float(par[1]) * t
		var giro := Basis(Vector3.RIGHT, _incl * q) * Basis(Vector3.UP, _giro * q)
		corpo._por_base(par[0], giro * (antes[par[0]] as Basis))
	# a cabeça continua olhando para onde ele corre
	corpo._por_base("Head", (antes["Head"] as Basis).slerp(corpo._b("Head"), 0.85 * t))


func _levar_braco(peso: float) -> void:
	# o braço acompanha o giro do tronco (nos golpes ele gira bastante); na guarda o escudo fica de frente
	var peito: Vector3 = (corpo._base("Spine2") as Basis) * (corpo._b("Spine2") as Basis).inverse() * Vector3(0, 0, 1)
	var giro := Basis(Vector3.UP, atan2(peito.x, peito.z) * _segue)
	var ombro: Vector3 = corpo._pos("LeftArm")
	var l1: float = corpo._len["LeftBraco"]
	var l2: float = corpo._len["LeftAntebraco"]
	var pulso := ombro + giro * _pulso
	var polo := (giro * _cotovelo).normalized()
	var cotovelo: Vector3 = corpo._ik(ombro, pulso, l1, l2, polo)
	var fim := ombro + (pulso - ombro).normalized() * minf(ombro.distance_to(pulso), l1 + l2)
	var ref0 := Vector3(0, 0, -1)
	var antes := {}
	for o in ["LeftArm", "LeftForeArm", "LeftHand"]:
		antes[o] = (corpo._base(o) as Basis).get_rotation_quaternion()
	corpo._apontar("LeftArm", "LeftForeArm", cotovelo - ombro, corpo._dobradica(pulso - ombro, polo).cross(cotovelo - ombro), ref0)
	# o antebraço gira em volta de si até o escudo olhar para onde a pose pede
	var d := (fim - cotovelo).normalized()
	var frente := giro * _frente
	frente = (frente - d * frente.dot(d)).normalized()
	corpo._apontar("LeftForeArm", "LeftHand", d, frente.cross(d), ref0)
	corpo._por_base("LeftHand", (corpo._base("LeftForeArm") as Basis) * (corpo._b("LeftForeArm") as Basis).inverse() * (corpo._b("LeftHand") as Basis))
	if peso >= 1.0:
		return
	var depois := {}
	for o in antes:
		depois[o] = (corpo._base(o) as Basis).get_rotation_quaternion()
	for o in antes:
		corpo._por_base(o, Basis((antes[o] as Quaternion).slerp(depois[o], peso)))
