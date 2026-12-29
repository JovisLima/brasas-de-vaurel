## A postura de quem espera no lobby: peso numa perna, quadril e ombros tortos um contra o outro, cada mão num lugar, e o
## que faz gente parada parecer viva: respira, passa o peso de uma perna para a outra e olha em volta de vez em quando.
## Entra depois do corpo.gd (que deixa todo mundo em pé igual, de braços caídos) e antes dos gestos (gestos_lobby.gd).
## Medidas nos eixos do corpo.gd: +X esquerda, +Y cima, +Z frente, em metros; ângulos em graus.
extends SkeletonModifier3D

const MaoFechada = preload("res://scripts/mao_fechada.gd")

## Cada postura, com o peso na perna direita (no lugar par do palco ela sai espelhada):
## quadril [para o lado do apoio, para baixo], tomba e vira (a bacia), livre [para fora, para a frente, ponta do pé para
## fora] do pé solto, apoio (ponta do pé para fora), peito [inclina, vira, tomba] contra a bacia, cabeca [inclina, vira,
## tomba], e as mãos do lado do apoio e do lado solto (MAOS).
const POSTURAS := {
	"solta": {"quadril": [0.05, 0.008], "tomba": 5.0, "vira": 7.0, "livre": [0.035, 0.1, 26.0], "apoio": 8.0,
		"peito": [0.0, -5.0, 6.5], "cabeca": [1.0, 5.0, -3.0], "maos": ["caida", "coxa"]},
	"cintura": {"quadril": [0.055, 0.008], "tomba": 5.5, "vira": 9.0, "livre": [0.06, 0.09, 30.0], "apoio": 10.0,
		"peito": [-1.0, -6.0, 7.0], "cabeca": [0.0, 7.0, -4.0], "maos": ["cintura", "caida"]},
	"cinto": {"quadril": [0.02, 0.014], "tomba": 2.0, "vira": 4.0, "livre": [0.1, 0.07, 28.0], "apoio": 20.0,
		"peito": [-2.0, -2.0, 2.5], "cabeca": [2.0, 4.0, -2.0], "maos": ["cinto", "cinto"]},
	"juntas": {"quadril": [0.035, 0.004], "tomba": 3.5, "vira": 4.0, "livre": [0.0, 0.07, 20.0], "apoio": 6.0,
		"peito": [2.0, -3.0, 4.0], "cabeca": [3.0, 3.0, -4.0], "maos": ["por_cima", "por_baixo"]},
	"de_lado": {"quadril": [0.05, 0.012], "tomba": 5.0, "vira": 30.0, "livre": [0.03, 0.17, 12.0], "apoio": 22.0,
		"peito": [0.0, -8.0, 6.0], "cabeca": [0.0, -16.0, -3.0], "maos": ["caida", "cinto"]},
	"firme": {"quadril": [0.012, 0.016], "tomba": 1.0, "vira": 5.0, "livre": [0.1, 0.1, 24.0], "apoio": 20.0,
		"peito": [-3.0, -3.0, 2.0], "cabeca": [-1.0, 3.0, 2.0], "maos": ["caida", "coxa"]},
}
## Onde vai cada mão. "ombro": o pulso a partir do ombro; "bacia": a partir do meio do quadril (o cinto fica 7 cm acima).
## x é para fora do corpo. cotovelo: para onde ele aponta. dedos e palma: para onde olham. fecha: de 0 (aberta) a 1 (punho).
const MAOS := {
	"caida": {"ombro": Vector3(0.125, -0.495, 0.0), "cotovelo": Vector3(0.45, 0.0, -1.0), "dedos": Vector3(-0.12, -1.0, 0.18), "palma": Vector3(-1.0, 0.0, -0.25), "fecha": 0.2},
	"coxa": {"ombro": Vector3(0.12, -0.465, 0.1), "cotovelo": Vector3(0.7, 0.0, -1.0), "dedos": Vector3(-0.15, -1.0, 0.3), "palma": Vector3(-1.0, 0.0, -0.4), "fecha": 0.28},
	"cintura": {"bacia": Vector3(0.215, 0.12, 0.02), "cotovelo": Vector3(1.0, 0.0, -0.5), "dedos": Vector3(-0.5, -0.75, 0.55), "palma": Vector3(-0.8, -0.1, -0.7), "fecha": 0.62},
	"cinto": {"bacia": Vector3(0.155, 0.15, 0.15), "cotovelo": Vector3(1.0, 0.0, -0.4), "dedos": Vector3(-0.55, -1.0, 0.12), "palma": Vector3(-0.35, 0.1, -1.0), "fecha": 0.7},
	"por_cima": {"bacia": Vector3(0.075, 0.12, 0.23), "cotovelo": Vector3(1.0, -0.2, -0.4), "dedos": Vector3(-1.0, -0.5, 0.05), "palma": Vector3(-0.2, -0.2, -1.0), "fecha": 0.3},
	"por_baixo": {"bacia": Vector3(0.075, 0.1, 0.185), "cotovelo": Vector3(1.0, -0.2, -0.4), "dedos": Vector3(-1.0, -0.4, 0.05), "palma": Vector3(-0.2, 0.0, -1.0), "fecha": 0.62},
}
## A de cada classe; quem chega e encontra a sua já em uso pega a próxima livre (palco_lobby.gd).
const DA_CLASSE := {"baluarte": "firme", "fundidor": "cintura", "batedor": "de_lado", "curandeira": "juntas", "andarilho": "solta",
	"sineiro": "juntas", "armadilheiro": "cinto", "bardo": "cintura", "cacador": "de_lado", "mago": "solta"}
const PULSO := deg_to_rad(65.0)

var corpo
var qual := "solta"
var espelha := false
## De perto (rosto, orelha, pescoço) ele olha para a câmera e só respira.
var quieto := false
## Quem acena (gestos_lobby.gd) abre as mãos.
var gestos
var _dedos
var _t := 0.0
var _sorte := RandomNumberGenerator.new()
## 1 = peso na perna de apoio; perto de -0.5, na outra.
var _peso := 1.0
var _peso_para := 1.0
var _troca_em := 8.0
var _olha := Vector2.ZERO  # [vira, inclina] da cabeça (graus), por cima da postura
var _olha_para := Vector2.ZERO
var _olha_em := 3.0


static func prender(pose_do_corpo, semente: int) -> SkeletonModifier3D:
	if pose_do_corpo == null or pose_do_corpo._sk == null:
		return null
	var p: SkeletonModifier3D = load("res://scripts/postura_lobby.gd").new()
	p.corpo = pose_do_corpo
	p._sorte.seed = semente
	p._t = p._sorte.randf() * 20.0
	p._troca_em = p._sorte.randf_range(5.0, 12.0)
	p._olha_em = p._sorte.randf_range(2.0, 6.0)
	pose_do_corpo._sk.add_child(p)
	p._dedos = MaoFechada.prender(pose_do_corpo._sk)
	return p


## A postura de quem é da classe `oficio`, ou a primeira livre se alguém na sala já está nela.
static func livre_para(oficio: String, em_uso: Array) -> String:
	var dele := String(DA_CLASSE.get(oficio, "solta"))
	if dele in em_uso:
		for id in POSTURAS:
			if not id in em_uso:
				return id
	return dele


func _vive(dt: float) -> void:
	_t += dt
	_troca_em -= dt
	if _troca_em <= 0.0:
		_peso_para = 1.0 if _peso_para < 0.5 else _sorte.randf_range(-0.55, 0.1)
		_troca_em = _sorte.randf_range(4.0, 7.0) if _peso_para < 0.5 else _sorte.randf_range(9.0, 16.0)
	_peso += (_peso_para - _peso) * (1.0 - exp(-dt * 2.4))
	_olha_em -= dt
	if _olha_em <= 0.0:
		var volta := _olha_para != Vector2.ZERO
		_olha_para = Vector2.ZERO if volta else Vector2(_sorte.randf_range(16.0, 34.0) * (1.0 if _sorte.randf() < 0.5 else -1.0), _sorte.randf_range(-7.0, 5.0))
		_olha_em = _sorte.randf_range(4.0, 9.0) if volta else _sorte.randf_range(1.4, 3.2)
	_olha += ((Vector2.ZERO if quieto else _olha_para) - _olha) * (1.0 - exp(-dt * 4.5))


func _process_modification_with_delta(delta: float) -> void:
	if corpo == null:
		return
	_vive(delta)
	var p: Dictionary = POSTURAS[qual]
	var s := -1.0 if not espelha else 1.0  # lado do apoio: -1 direita, +1 esquerda
	var w := _peso
	var ar := sin(_t * 1.55)  # respira a cada 4 s
	var q: Array = p["quadril"]
	var livre: Array = p["livre"]
	# bacia: sobe do lado do apoio e o lado solto vem para a frente
	var vira := deg_to_rad(float(p["vira"])) * s
	var bacia := Basis(Vector3.UP, vira) * Basis(Vector3.BACK, deg_to_rad(float(p["tomba"])) * s * w)
	var onde: Vector3 = corpo._p("Hips") + Vector3(float(q[0]) * s * w + 0.006 * sin(_t * 0.7), -float(q[1]) - 0.004 * w * w + 0.002 * ar, 0.004 * sin(_t * 0.53))
	corpo._por_base("Hips", bacia * corpo._b("Hips"), onde)
	# coluna: volta da bacia torta para os ombros tombados para o outro lado
	var peito: Array = p["peito"]
	var alvo := Vector3(deg_to_rad(float(peito[0]) - 1.1 * ar), vira + deg_to_rad(float(peito[1])) * s + deg_to_rad(_olha.x) * 0.16, -deg_to_rad(float(peito[2]) - float(p["tomba"]) * 0.5) * s * w)
	var de := Vector3(0.0, vira, deg_to_rad(float(p["tomba"])) * s * w)
	var tronco := Basis.IDENTITY
	for par in [["Spine", 0.3], ["Spine1", 0.65], ["Spine2", 1.0]]:
		tronco = _giro(de.lerp(alvo, par[1]))
		corpo._por_base(par[0], tronco * corpo._b(par[0]))
	# cabeça no prumo, um pouco tombada
	var cab: Array = p["cabeca"]
	var olhar := Vector3(deg_to_rad(float(cab[0]) + _olha.y - 0.5 * ar), deg_to_rad(float(cab[1]) * s + _olha.x) + vira * 0.25, deg_to_rad(float(cab[2])) * s * w)
	corpo._por_base("Neck", _giro(alvo.lerp(olhar, 0.5)) * corpo._b("Neck"))
	corpo._por_base("Head", _giro(olhar) * corpo._b("Head"))
	var maos: Array = p["maos"]
	if _dedos != null:
		var apoio := float(MAOS[maos[0]]["fecha"])
		var solta := float(MAOS[maos[1]]["fecha"])
		_dedos.oficio = [0.1, 0.1] if gestos != null and gestos.qual >= 0 else ([solta, apoio] if espelha else [apoio, solta])
	var pernas := Basis(Vector3.UP, vira * 0.7)
	for lado: String in ["Left", "Right"]:
		var l := 1.0 if lado == "Left" else -1.0
		var solto := l != s
		# ombros sobem um nada com o ar
		corpo._por_base(lado + "Shoulder", tronco * Basis(Vector3.BACK, deg_to_rad(1.2 * ar) * l) * corpo._b(lado + "Shoulder"))
		var pe: Vector3 = corpo._p(lado + "Foot")
		var ponta := deg_to_rad(float(livre[2]) if solto else float(p["apoio"])) * l
		pe = pernas * (pe + (Vector3(float(livre[0]) * l, 0, float(livre[1])) if solto else Vector3(0, 0, -0.02)))
		var gira := Basis(Vector3.UP, ponta + vira * 0.7)
		corpo._perna(lado, pe, gira * Vector3(0.06 * l, 0, 1).normalized(), gira * corpo._b(lado + "Foot"))
		_mao(lado, l, MAOS[maos[1 if solto else 0]], tronco, bacia)


static func _giro(a: Vector3) -> Basis:
	return Basis(Vector3.UP, a.y) * Basis(Vector3.RIGHT, a.x) * Basis(Vector3.BACK, a.z)


func _mao(lado: String, l: float, m: Dictionary, tronco: Basis, bacia: Basis) -> void:
	var fora := Vector3(l, 1, 1)
	var pulso: Vector3
	var eixo := tronco
	if m.has("ombro"):
		# o braço caído pende do ombro: segue o giro do tronco, não o tombo dele
		eixo = Basis(Vector3.UP, tronco.get_euler().y)
		pulso = corpo._pos(lado + "Arm") + eixo * ((m["ombro"] as Vector3) * fora)
	else:
		eixo = bacia
		pulso = corpo._pos("Hips") + eixo * ((m["bacia"] as Vector3) * fora)
	var mao = null
	if m.has("dedos"):
		mao = _base_da_mao(lado, eixo * ((m["dedos"] as Vector3) * fora), eixo * ((m["palma"] as Vector3) * fora))
	corpo._braco(lado, pulso, eixo * ((m["cotovelo"] as Vector3) * fora).normalized(), mao, PULSO)


## Mão com os dedos para `dedos` e a palma virada para `palma`.
func _base_da_mao(lado: String, dedos: Vector3, palma: Vector3) -> Basis:
	var sk: Skeleton3D = corpo._sk
	var pre: String = sk.get_bone_name(corpo._o["Hips"]).trim_suffix("Hips")
	if sk.find_bone(pre + lado + "HandMiddle1") < 0:
		return corpo._base(lado + "Hand")
	var d0: Vector3 = corpo._a * (MaoFechada.em(sk, pre, lado + "HandMiddle1") - MaoFechada.em(sk, pre, lado + "Hand"))
	var n0: Vector3 = corpo._a * MaoFechada.palma(sk, pre, lado)
	return corpo._quadro(dedos, palma) * corpo._quadro(d0, n0).inverse() * corpo._b(lado + "Hand")
