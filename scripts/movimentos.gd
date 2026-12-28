## Movimentos do corpo do jogador, um por golpe (combos.gd), em quadros-chave para coreografia.gd. Os das habilidades
## ficam em movimentos_hab.gd, no mesmo formato.
## Cada quadro diz só o que muda; entre um quadro e outro a curva é suave. Ângulos em graus, distâncias em metros,
## tudo no espaço do personagem (frente = +Z, esquerda = +X). O que cada chave quer dizer:
##   t      segundo do movimento             q      quadril para [esquerda, cima, frente]
##   qg/qi/ql  quadril: giro para a esquerda, inclinação para a frente, tombo para a esquerda
##   tg/ti/tl  tronco (peito): o mesmo        cg/ci  cabeça: giro e queixo para baixo
##   m      mão direita vista do peito: [azimute, elevação, distância]   a  para onde a arma aponta: [azimute, elevação]
##          (azimute 0 = frente, -90 = direita, 90 = esquerda; elevação acima de 90 = por cima da cabeça, para trás)
##   r      gira o fio em volta do cabo       cabo   onde a mão esquerda segura o cabo   solta  1 = mão esquerda livre
##   e      mão esquerda livre, vista do ombro esquerdo: [fora, cima, frente]
##   pe/pd  pé esquerdo e direito: [fora do lugar em x, em z, altura do calcanhar, giro]
##   giro   volta do corpo inteiro            salto  altura do salto
##   b      para onde a arma da mão esquerda aponta: [azimute, elevação]   br  gira o fio dela   (só quem tem uma em cada mão)
##   corda  quanto a mão direita puxa a corda do arco (0 a 1)
## E de cada movimento: "acerto" (a arma chega), "prox" (já dá para emendar o próximo golpe), "volta" (começa a voltar à
## guarda), "dur" (fim), "segura" (onde o ataque pesado espera enquanto o botão está apertado), "crava" (quanto a ponta
## entra no chão, em metros), "mao": "esq" (quem bate é a arma da mão esquerda) ou "duas" (batem as duas).
extends RefCounted

const Hab = preload("res://scripts/movimentos_hab.gd")
const Fichas = preload("res://scripts/armas/fichas.gd")

const LANCA := 0.24
const MARTELO := -0.17

static var _t := {}


static func tem(nome: String) -> bool:
	return _tabela().has(nome)


static func de(nome: String) -> Dictionary:
	return _tabela()[nome]


static func nomes() -> Array:
	return _tabela().keys()


static func _tabela() -> Dictionary:
	if _t.is_empty():
		_maos()
		_machados()
		_martelos()
		_lancas()
		_laminas()
		_macas()
		_cetro()
		_cajado()
		_gestos()
		Hab.registrar(_mov, G1, GM, GL)
		Fichas.movimentos(_mov, {"g1": G1, "gm": GM, "gl": GL})
	return _t


## Guarda do movimento registrado. `quadros`: lista de [tempo, {chaves}].
static func _mov(nome: String, tempos: Dictionary, quadros: Array) -> void:
	var qs: Array = []
	for q in quadros:
		var d: Dictionary = (q[1] as Dictionary).duplicate()
		d["t"] = q[0]
		qs.append(d)
	var r := tempos.duplicate()
	r["quadros"] = qs
	_t[nome] = r


## Carregado que dá a volta inteira antes do corte: estica o golpe em `mais` segundos depois do quadro `de` e
## espalha os 360 graus por aí. Em 0,1 s o corpo "piscava" de costas para de frente em vez de girar.
static func _volta_inteira(tempos: Dictionary, quadros: Array, de: float, mais: float, gira: float) -> Array:
	var t := tempos.duplicate()
	for k in ["acerto", "prox", "volta", "dur"]:
		t[k] = float(t[k]) + mais
	if t.has("rastro"):
		t["rastro"] = [float(t["rastro"][0]) + mais, float(t["rastro"][1]) + mais]
	var qs: Array = []
	for q in quadros:
		var d: Dictionary = (q[1] as Dictionary).duplicate()
		var quando := float(q[0])
		if quando > de:
			quando += mais
			d["giro"] = gira * smoothstep(de, de + 0.22 + mais, quando)
		qs.append([quando, d])
	return [t, qs]


# ------------------------------------------------------------------ peças usadas por vários golpes

## Guarda de uma mão e de duas: o começo e o fim de quase todos os golpes.
const G1 := {"q": [0.0, -0.03, 0.0], "qg": -6.0, "qi": 2.0, "ql": 0.0, "tg": -12.0, "ti": 5.0, "tl": 0.0, "cg": 0.0, "ci": 2.0,
	"m": [-40.0, -34.0, 0.42], "a": [-14.0, 62.0], "r": 0.0, "e": [0.10, -0.34, 0.18], "pe": [0.02, 0.07, 0.0, 8.0], "pd": [-0.03, -0.09, 0.0, -18.0],
	"giro": 0.0, "salto": 0.0}


static func _com(base: Dictionary, mais: Dictionary) -> Dictionary:
	var r := base.duplicate()
	r.merge(mais, true)
	return r


# ------------------------------------------------------------------ mãos nuas

static func _maos() -> void:
	# guarda de briga: punhos no queixo
	var g := _com(G1, {"q": [0.0, -0.06, 0.0], "qg": -14.0, "tg": -22.0, "ti": 9.0, "m": [-34.0, 2.0, 0.27], "a": [60.0, 50.0], "e": [-0.02, 0.0, 0.27],
		"pe": [0.02, 0.14, 0.0, 4.0], "pd": [-0.04, -0.15, 0.03, -34.0]})
	_mov("jab", {"acerto": 0.12, "prox": 0.3, "volta": 0.28, "dur": 0.55}, [
		[0.0, g],
		[0.05, {"q": [-0.02, -0.07, -0.02], "tg": -10.0, "qg": -8.0, "e": [0.0, -0.03, 0.2], "m": [-30.0, 2.0, 0.26]}],
		[0.12, {"q": [0.02, -0.08, 0.06], "tg": -40.0, "qg": -22.0, "ti": 14.0, "tl": -4.0, "e": [0.27, 0.03, 0.46], "m": [-44.0, 4.0, 0.26], "pe": [0.02, 0.24, 0.0, 0.0]}],
		[0.17, {"e": [0.27, 0.02, 0.45], "tg": -40.0}],
		[0.3, {"e": [-0.02, -0.02, 0.28], "tg": -24.0, "q": [0.0, -0.06, 0.0]}],
		[0.55, g]])
	_mov("cruzado", {"acerto": 0.15, "prox": 0.36, "volta": 0.34, "dur": 0.65}, [
		[0.0, _com(g, {"tg": -30.0})],
		[0.06, {"q": [-0.03, -0.09, -0.05], "tg": -44.0, "qg": -26.0, "m": [-52.0, -4.0, 0.25], "e": [-0.02, 0.0, 0.26], "pd": [-0.04, -0.17, 0.02, -36.0]}],
		[0.15, {"q": [0.03, -0.1, 0.1], "tg": 34.0, "qg": 26.0, "ti": 14.0, "tl": 5.0, "m": [3.0, 0.0, 0.7], "a": [84.0, 6.0], "e": [0.02, -0.06, 0.18], "pd": [-0.05, -0.17, 0.09, 6.0]}],
		[0.2, {"tg": 40.0, "m": [6.0, -2.0, 0.69], "q": [0.03, -0.1, 0.11]}],
		[0.36, {"tg": -4.0, "qg": 0.0, "m": [-24.0, 0.0, 0.32], "q": [0.0, -0.07, 0.02]}],
		[0.65, g]])
	_mov("gancho", {"acerto": 0.17, "prox": 0.42, "volta": 0.4, "dur": 0.7}, [
		[0.0, g],
		[0.08, {"q": [0.05, -0.12, 0.0], "tg": 30.0, "qg": 20.0, "tl": 10.0, "e": [0.24, -0.1, 0.04], "m": [-28.0, 4.0, 0.26], "pe": [0.02, 0.15, 0.0, 22.0]}],
		[0.17, {"q": [-0.03, -0.09, 0.05], "tg": -44.0, "qg": -30.0, "ti": 10.0, "tl": -6.0, "e": [0.13, 0.05, 0.43], "pe": [0.02, 0.15, 0.08, -34.0]}],
		[0.24, {"tg": -62.0, "qg": -38.0, "e": [0.05, 0.02, 0.45]}],
		[0.42, {"tg": -36.0, "e": [-0.08, -0.02, 0.24]}],
		[0.7, g]])
	_mov("uppercut", {"acerto": 0.22, "prox": 0.5, "volta": 0.46, "dur": 0.85}, [
		[0.0, _com(g, {"tg": -34.0})],
		[0.12, {"q": [-0.04, -0.24, -0.02], "qg": -30.0, "tg": -48.0, "ti": 24.0, "tl": -10.0, "m": [-58.0, -58.0, 0.34], "e": [0.0, 0.0, 0.26], "salto": 0.0, "pe": [0.05, 0.16, 0.0, 6.0], "pd": [-0.07, -0.16, 0.04, -36.0]}],
		[0.22, {"q": [0.02, 0.0, 0.08], "qg": 26.0, "tg": 30.0, "ti": -6.0, "tl": 6.0, "m": [2.0, 22.0, 0.56], "a": [80.0, 40.0], "salto": 0.05, "pd": [-0.05, -0.12, 0.1, 4.0], "ci": -8.0}],
		[0.29, {"q": [0.02, 0.03, 0.08], "tg": 40.0, "ti": -12.0, "m": [6.0, 52.0, 0.56], "salto": 0.1, "e": [0.1, -0.24, 0.02]}],
		[0.42, {"salto": 0.0, "q": [0.0, -0.1, 0.03], "ti": 6.0, "m": [-14.0, 20.0, 0.4]}],
		[0.85, g]])
	for forte in [false, true]:
		_mov("soco_chao" + ("_forte" if forte else ""), {"acerto": 0.42, "segura": 0.24, "prox": 0.8, "volta": 0.74, "dur": 1.2, "anda": 0.0}, [
			[0.0, g],
			[0.12, {"q": [0.0, -0.2, -0.03], "tg": 0.0, "qg": 0.0, "ti": 22.0, "m": [-22.0, -30.0, 0.34], "e": [0.0, -0.2, 0.28], "salto": 0.0}],
			[0.24, {"q": [0.0, 0.02, -0.06], "ti": -16.0, "ci": -6.0, "m": [-18.0, 74.0, 0.5], "a": [70.0, 80.0], "e": [-0.05, 0.46, 0.06], "salto": 0.0, "pe": [0.05, 0.1, 0.05, 10.0], "pd": [-0.05, -0.04, 0.05, -12.0]}],
			[0.34, {"salto": 0.34 if forte else 0.16, "m": [-14.0, 70.0, 0.52], "e": [-0.07, 0.45, 0.1], "ti": -10.0}],
			[0.42, {"q": [0.0, -0.46, 0.08], "qi": 26.0, "ti": 58.0, "ci": 10.0, "salto": 0.0, "m": [-12.0, -64.0, 0.66], "a": [70.0, -20.0], "e": [-0.08, -0.52, 0.34], "pe": [0.08, 0.24, 0.0, 12.0], "pd": [-0.08, -0.26, 0.1, -10.0]}],
			[0.52, {"q": [0.0, -0.48, 0.09], "ti": 60.0}],
			[0.74, {"q": [0.0, -0.42, 0.07], "ti": 52.0, "ci": -4.0}],
			[1.2, g]])


# ------------------------------------------------------------------ machados e espada curta: cortes de uma mão

## Corte da direita para a esquerda. o: de/ate = arma no preparo e no fim [az, el]; no = elevação da arma no acerto;
## corpo = quanto o tronco gira; alto = altura da mão no preparo; baixo = no fim; passo = o pé direito entra.
static func _dir(o: Dictionary) -> Array:
	var ac: float = o.get("acerto", 0.17)
	var g: Dictionary = o.get("guarda", G1)
	var c: float = o.get("corpo", 46.0)
	var de: Array = o.get("de", [-160.0, 34.0])
	var ate: Array = o.get("ate", [100.0, -34.0])
	var no: float = o.get("no", -4.0)
	var alto: float = o.get("alto", 24.0)
	var baixo: float = o.get("baixo", -34.0)
	var desce: float = o.get("desce", 0.09)
	var p: float = 1.0 if o.get("passo", true) else 0.0
	var tw := ac * 0.52
	var ts := ac * 0.76
	return [
		[0.0, g],
		[tw, {"q": [-0.05, -0.05, -0.05], "qg": -c * 0.55, "tg": -c, "ti": -2.0, "tl": -6.0, "cg": 4.0, "m": [-118.0, alto, 0.44], "a": de, "e": [0.02, -0.12, 0.36],
			"pe": [0.03, -0.08, 0.0, 10.0], "pd": [-0.05, -0.12, 0.05 * p, -26.0]}],
		[ts, {"qg": -c * 0.1, "tg": -c * 0.55, "m": [-84.0, alto * 0.7, 0.51], "a": [de[0] + 24.0, de[1] * 0.92]}],
		[ac, {"q": [0.02, -desce, 0.05], "qg": c * 0.32, "tg": c * 0.28, "ti": 11.0, "tl": 4.0, "m": [-15.0, no * 0.6 - 6.0, 0.6], "a": [-3.0, no], "e": [0.2, -0.28, 0.06],
			"pd": [-0.03, -0.12 + 0.34 * p, 0.0, -4.0]}],
		[ac + 0.06, {"qg": c * 0.5, "tg": c * 0.85, "ti": 13.0, "m": [34.0, lerpf(no, baixo, 0.75), 0.53], "a": [lerpf(0.0, ate[0], 0.62), lerpf(no, ate[1], 0.7)]}],
		[ac + 0.15, {"q": [0.03, -desce, 0.04], "qg": c * 0.58, "tg": c, "ti": 13.0, "tl": 5.0, "m": [50.0, baixo, 0.45], "a": ate, "e": [0.3, -0.26, -0.18],
			"pe": [0.03, -0.1, 0.05, 22.0], "pd": [-0.03, -0.12 + 0.34 * p, 0.0, -4.0]}],
		[o.get("volta", 0.4), {"tg": c * 0.8, "m": [44.0, baixo * 0.9, 0.44], "a": [ate[0] * 0.92, ate[1] * 0.7]}],
		[o.get("dur", 0.8), g]]


## Corte de volta, da esquerda para a direita (com as costas da mão).
static func _esq(o: Dictionary) -> Array:
	var ac: float = o.get("acerto", 0.17)
	var g: Dictionary = o.get("guarda", G1)
	var c: float = o.get("corpo", 44.0)
	var de: Array = o.get("de", [146.0, -8.0])
	var ate: Array = o.get("ate", [-112.0, 20.0])
	var no: float = o.get("no", -2.0)
	var alto: float = o.get("alto", 4.0)
	var fim: float = o.get("fim", 6.0)
	var desce: float = o.get("desce", 0.08)
	var p: float = 1.0 if o.get("passo", true) else 0.0
	var tw := ac * 0.5
	var ts := ac * 0.74
	return [
		[0.0, _com(g, {"tg": c * 0.7, "qg": c * 0.4, "m": [48.0, alto - 14.0, 0.42], "a": [de[0] * 0.8, de[1]], "pd": [-0.03, 0.12, 0.0, -4.0], "pe": [0.03, -0.1, 0.0, 16.0]})],
		[tw, {"q": [0.05, -0.06, -0.03], "qg": c * 0.55, "tg": c, "ti": 7.0, "tl": 5.0, "cg": -4.0, "m": [62.0, alto, 0.41], "a": de, "e": [0.26, -0.24, -0.06],
			"pe": [0.03, -0.1, 0.05 * p, 14.0]}],
		[ts, {"qg": c * 0.12, "tg": c * 0.5, "m": [36.0, alto * 0.7, 0.49], "a": [de[0] - 26.0, de[1] * 0.85]}],
		[ac, {"q": [-0.01, -desce, 0.05], "qg": -c * 0.3, "tg": -c * 0.3, "ti": 9.0, "tl": -3.0, "m": [-13.0, no * 0.6 - 4.0, 0.62], "a": [-3.0, no], "e": [0.14, -0.24, 0.14],
			"pe": [0.03, -0.1 + 0.3 * p, 0.0, 2.0]}],
		[ac + 0.06, {"qg": -c * 0.5, "tg": -c * 0.85, "m": [-62.0, lerpf(no, fim, 0.7), 0.63], "a": [lerpf(0.0, ate[0], 0.64), lerpf(no, ate[1], 0.7)]}],
		[ac + 0.15, {"q": [-0.04, -desce, 0.02], "qg": -c * 0.6, "tg": -c * 1.05, "ti": 5.0, "tl": -5.0, "m": [-88.0, fim, 0.58], "a": ate, "e": [0.05, -0.16, 0.34],
			"pd": [-0.05, 0.02, 0.05, -34.0], "pe": [0.03, -0.1 + 0.3 * p, 0.0, 2.0]}],
		[o.get("volta", 0.4), {"tg": -c * 0.85, "m": [-80.0, fim, 0.54], "a": [ate[0] * 0.9, ate[1]]}],
		[o.get("dur", 0.8), g]]


## Golpe de cima para baixo na frente. fundo = quanto o corpo desce; chao = a arma bate no chão; salto = pulo no preparo.
static func _cima(o: Dictionary) -> Array:
	var ac: float = o.get("acerto", 0.22)
	var g: Dictionary = o.get("guarda", G1)
	var fundo: float = o.get("fundo", 0.16)
	var incl: float = o.get("incl", 32.0)
	var salto: float = o.get("salto", 0.0)
	var fim_el: float = o.get("fim_el", -44.0)
	var lado: float = o.get("lado", -10.0)
	var tras: float = o.get("tras", 158.0)
	var duas: bool = o.get("duas", false)
	var tw := ac * 0.5
	var ts := ac * 0.72
	var q := [
		[0.0, g],
		[tw * 0.45, {"q": [0.0, -0.06 - salto * 0.5, 0.0], "ti": 8.0}],
		[tw, {"q": [-0.02, 0.02, -0.06], "qg": lado, "tg": lado * 1.6, "ti": -14.0, "tl": -3.0, "ci": -4.0, "m": [lado * 2.0, 66.0, 0.46], "a": [lado, tras], "e": [0.04, 0.02, 0.34],
			"pe": [0.03, 0.1, 0.0, 6.0], "pd": [-0.05, -0.16, 0.05, -24.0], "salto": salto * 0.7}],
		[ts, {"ti": -6.0, "m": [lado * 1.4, 56.0, 0.5], "a": [lado * 0.7, tras - 30.0], "salto": salto}],
		[ac, {"q": [0.01, -fundo, 0.08], "qg": 6.0, "qi": 8.0, "tg": 10.0, "ti": incl, "tl": 0.0, "ci": 8.0, "m": [-2.0, -20.0, 0.58], "a": [1.0, fim_el * 0.42], "e": [0.18, -0.3, 0.0],
			"pe": [0.04, 0.24, 0.0, 4.0], "pd": [-0.06, -0.24, 0.05, -26.0], "salto": 0.0}],
		[ac + 0.05, {"q": [0.01, -fundo - 0.03, 0.09], "ti": incl + 5.0, "m": [0.0, -40.0, 0.55], "a": [2.0, fim_el], "e": [0.22, -0.28, -0.12]}],
		[o.get("volta", 0.42), {"q": [0.01, -fundo * 0.9, 0.07], "ti": incl, "m": [0.0, -40.0, 0.53], "a": [2.0, fim_el + 3.0], "ci": 0.0}],
		[o.get("dur", 0.85), g]]
	if duas:
		for k in q:
			k[1] = _com(k[1], {"solta": 0.0, "cabo": -0.15})
	return q


static func _machados() -> void:
	# machado de madeira: o lenhador (diagonal, tombo de volta e o corte de cima com as duas mãos)
	_mov("lenha_dir", {"acerto": 0.17, "prox": 0.4, "volta": 0.4, "dur": 0.8}, _dir({"de": [-150.0, 52.0], "ate": [84.0, -46.0], "no": -14.0, "alto": 40.0, "baixo": -44.0, "corpo": 42.0}))
	_mov("lenha_esq", {"acerto": 0.17, "prox": 0.4, "volta": 0.4, "dur": 0.8}, _esq({"de": [150.0, -4.0], "ate": [-104.0, 34.0], "no": 0.0, "alto": -4.0, "fim": 16.0}))
	_mov("lenha_cima", {"acerto": 0.22, "prox": 0.48, "volta": 0.44, "dur": 0.9}, _cima({"duas": true}))
	for forte in [false, true]:
		_mov("racha_tora" + ("_forte" if forte else ""), {"acerto": 0.5, "segura": 0.3, "prox": 0.86, "volta": 0.82, "dur": 1.3, "anda": 0.0}, [
			[0.0, _com(G1, {"solta": 1.0, "cabo": -0.15})],
			[0.12, {"q": [-0.02, -0.14, 0.0], "ti": 18.0, "tg": -10.0, "m": [-20.0, -50.0, 0.42], "a": [0.0, -20.0], "solta": 0.0, "pe": [0.05, 0.1, 0.0, 8.0], "pd": [-0.06, -0.16, 0.0, -26.0]}],
			[0.3, {"q": [0.0, 0.05, -0.1], "qg": -8.0, "tg": -14.0, "ti": -24.0, "ci": -8.0, "m": [-46.0, 80.0, 0.46], "a": [6.0, 192.0], "salto": 0.0, "pe": [0.05, 0.12, 0.07, 6.0], "pd": [-0.06, -0.18, 0.02, -24.0]}],
			[0.42, {"salto": 0.38 if forte else 0.14, "ti": -14.0, "m": [-24.0, 76.0, 0.48], "a": [10.0, 160.0], "q": [0.0, 0.02, 0.0]}],
			[0.5, {"q": [0.0, -0.32, 0.1], "qi": 16.0, "qg": 4.0, "tg": 6.0, "ti": 48.0, "ci": 14.0, "m": [0.0, -30.0, 0.6], "a": [0.0, -16.0], "salto": 0.0, "pe": [0.07, 0.32, 0.0, 6.0], "pd": [-0.08, -0.3, 0.09, -20.0]}],
			[0.56, {"q": [0.0, -0.36, 0.11], "ti": 56.0, "m": [0.0, -50.0, 0.56], "a": [0.0, -34.0]}],
			[0.82, {"q": [0.0, -0.32, 0.1], "ti": 50.0, "m": [0.0, -50.0, 0.55], "a": [0.0, -32.0], "ci": -2.0, "solta": 0.0}],
			[1.3, _com(G1, {"solta": 1.0, "cabo": -0.15})]])

	# machado de pedra: talhos largos que varrem; o de cima vem de um pulo
	_mov("talho_largo", {"acerto": 0.18, "prox": 0.42, "volta": 0.42, "dur": 0.85}, _dir({"acerto": 0.18, "de": [-178.0, 8.0], "ate": [128.0, -4.0], "no": -6.0, "alto": 6.0, "baixo": -12.0, "corpo": 60.0, "desce": 0.13}))
	_mov("talho_reves", {"acerto": 0.18, "prox": 0.42, "volta": 0.42, "dur": 0.85}, _esq({"acerto": 0.18, "de": [128.0, -48.0], "ate": [-120.0, 62.0], "no": 2.0, "alto": -44.0, "fim": 42.0, "corpo": 54.0, "desce": 0.05}))
	_mov("talho_salto", {"acerto": 0.27, "prox": 0.52, "volta": 0.48, "dur": 0.95}, _cima({"acerto": 0.27, "salto": 0.26, "fundo": 0.3, "incl": 44.0, "lado": -24.0, "fim_el": -36.0, "volta": 0.48, "dur": 0.95}))
	for forte in [false, true]:
		var voltas := -720.0 if forte else -360.0
		var ac := 0.44
		var fim := 0.86 if forte else 0.62
		_mov("redemoinho" + ("_forte" if forte else ""), {"acerto": ac, "segura": 0.26, "prox": fim + 0.16, "volta": fim + 0.12, "dur": fim + 0.55, "anda": 0.0, "rastro": [0.3, fim]}, [
			[0.0, G1],
			[0.26, {"q": [0.02, -0.16, -0.02], "qg": 30.0, "tg": 58.0, "ti": 10.0, "tl": 4.0, "m": [74.0, -16.0, 0.42], "a": [150.0, -10.0], "e": [0.16, -0.12, 0.3], "giro": 0.0,
				"pe": [-0.1, 0.06, 0.0, 16.0], "pd": [-0.1, 0.2, 0.0, 6.0]}],
			[0.34, {"giro": -24.0, "tg": 10.0, "qg": 6.0, "m": [-20.0, -10.0, 0.56], "a": [36.0, -8.0]}],
			[ac, {"giro": -170.0, "tg": -34.0, "qg": -16.0, "ti": 12.0, "tl": -8.0, "m": [-74.0, -10.0, 0.66], "a": [-72.0, -6.0], "e": [0.42, -0.1, -0.08], "q": [0.0, -0.12, 0.0],
				"pe": [-0.15, 0.07, 0.0, 0.0], "pd": [-0.24, 0.12, 0.09, -20.0]}],
			[fim, {"giro": voltas, "tg": -40.0, "qg": -22.0, "m": [-84.0, -8.0, 0.64], "a": [-92.0, 0.0], "q": [0.0, -0.18, 0.0], "e": [0.4, -0.16, -0.04],
				"pe": [0.04, 0.12, 0.0, 6.0], "pd": [-0.12, -0.18, 0.0, -34.0]}],
			[fim + 0.12, {"tg": -48.0, "m": [-96.0, -4.0, 0.58], "a": [-124.0, 10.0], "q": [-0.03, -0.17, -0.02]}],
			[fim + 0.55, _com(G1, {"giro": voltas})]])

	# racha-névoa: rápido e baixo, corpo sempre girando para o próximo corte
	_mov("raio_dir", {"acerto": 0.14, "prox": 0.33, "volta": 0.34, "dur": 0.7}, _dir({"acerto": 0.14, "de": [-140.0, 62.0], "ate": [70.0, -58.0], "no": -8.0, "alto": 48.0, "baixo": -50.0, "corpo": 38.0, "desce": 0.15, "volta": 0.34, "dur": 0.7}))
	_mov("raio_esq", {"acerto": 0.14, "prox": 0.33, "volta": 0.34, "dur": 0.7}, _esq({"acerto": 0.14, "de": [130.0, 48.0], "ate": [-86.0, -52.0], "no": -6.0, "alto": 34.0, "fim": -40.0, "corpo": 40.0, "desce": 0.16, "volta": 0.34, "dur": 0.7}))
	_mov("raio_giro", {"acerto": 0.24, "prox": 0.52, "volta": 0.5, "dur": 0.95, "rastro": [0.12, 0.38]}, [
		[0.0, _com(G1, {"tg": -40.0, "m": [-84.0, -20.0, 0.5], "a": [-100.0, -20.0]})],
		[0.09, {"q": [-0.02, -0.24, 0.0], "qg": -26.0, "tg": -58.0, "ti": 16.0, "m": [-110.0, -20.0, 0.46], "a": [-160.0, -6.0], "e": [0.0, -0.1, 0.36], "giro": 0.0, "salto": 0.0, "pe": [-0.12, 0.08, 0.0, 0.0], "pd": [-0.08, -0.12, 0.03, -30.0]}],
		[0.24, {"giro": 210.0, "q": [0.0, -0.05, 0.0], "tg": 14.0, "qg": 10.0, "ti": 8.0, "tl": 6.0, "m": [-26.0, -4.0, 0.64], "a": [-6.0, -2.0], "e": [0.36, -0.12, -0.12], "salto": 0.13, "pe": [-0.05, 0.05, 0.06, 0.0], "pd": [-0.06, 0.02, 0.1, -10.0]}],
		[0.37, {"giro": 360.0, "salto": 0.0, "q": [0.02, -0.22, 0.03], "tg": 48.0, "qg": 26.0, "ti": 16.0, "m": [44.0, -18.0, 0.52], "a": [96.0, -12.0], "pe": [0.05, -0.12, 0.0, 16.0], "pd": [-0.05, 0.2, 0.0, 0.0]}],
		[0.5, {"tg": 46.0, "a": [104.0, -14.0]}],
		[0.95, _com(G1, {"giro": 360.0})]])
	for forte in [false, true]:
		# boliche: a roda de raio sai rente ao chão
		_mov("raio_roda" + ("_forte" if forte else ""), {"acerto": 0.44, "segura": 0.28, "prox": 0.78, "volta": 0.72, "dur": 1.15, "anda": 0.0}, [
			[0.0, G1],
			[0.28, {"q": [-0.04, -0.12, -0.12], "qg": -34.0, "tg": -64.0, "ti": 14.0, "tl": -10.0, "cg": 6.0, "m": [-164.0, -8.0, 0.56], "a": [-172.0, 22.0], "e": [0.04, -0.06, 0.42], "salto": 0.0, "giro": 0.0,
				"pe": [0.05, 0.12, 0.0, 8.0], "pd": [-0.08, -0.26, 0.0, -44.0]}],
			[0.37, {"tg": -30.0, "qg": -6.0, "ti": 34.0, "m": [-118.0, -70.0, 0.6], "a": [-150.0, -56.0], "salto": 0.2 if forte else 0.0}],
			[0.44, {"q": [0.0, -0.36, 0.12], "qg": 18.0, "qi": 14.0, "tg": 16.0, "ti": 44.0, "tl": 4.0, "m": [-10.0, -58.0, 0.66], "a": [-2.0, -34.0], "e": [0.32, -0.14, -0.2], "salto": 0.0,
				"pe": [0.08, 0.34, 0.0, 6.0], "pd": [-0.1, -0.34, 0.1, -14.0]}],
			[0.52, {"q": [0.0, -0.32, 0.12], "tg": 40.0, "ti": 30.0, "m": [16.0, 4.0, 0.62], "a": [16.0, 42.0], "e": [0.36, -0.1, -0.26]}],
			[0.72, {"tg": 38.0, "ti": 26.0, "m": [18.0, 12.0, 0.58], "a": [18.0, 56.0], "q": [0.0, -0.28, 0.1]}],
			[1.15, G1]])


# ------------------------------------------------------------------ martelos de duas mãos

const GM := {"q": [0.0, -0.05, 0.0], "qg": -10.0, "qi": 2.0, "ql": 0.0, "tg": -22.0, "ti": 6.0, "tl": 0.0, "cg": 0.0, "ci": 2.0,
	"m": [-44.0, -20.0, 0.38], "a": [-150.0, 48.0], "r": 0.0, "e": [0.1, -0.34, 0.18], "cabo": MARTELO, "solta": 0.0,
	"pe": [0.05, 0.12, 0.0, 8.0], "pd": [-0.06, -0.14, 0.0, -30.0], "giro": 0.0, "salto": 0.0}


static func _martelos() -> void:
	# martelo de pedra: varre, volta e crava
	_mov("marreta_dir", {"acerto": 0.26, "prox": 0.54, "volta": 0.52, "dur": 1.0}, [
		[0.0, GM],
		[0.14, {"q": [-0.07, -0.1, -0.07], "qg": -36.0, "tg": -66.0, "ti": 4.0, "tl": -8.0, "cg": 8.0, "m": [-112.0, -2.0, 0.42], "a": [-172.0, 26.0], "pe": [0.06, 0.14, 0.05, 2.0], "pd": [-0.08, -0.18, 0.0, -44.0]}],
		[0.2, {"qg": -8.0, "tg": -40.0, "m": [-80.0, -10.0, 0.48], "a": [-140.0, 16.0]}],
		[0.26, {"q": [0.05, -0.17, 0.08], "qg": 24.0, "tg": 14.0, "ti": 18.0, "tl": 6.0, "m": [-14.0, -26.0, 0.54], "a": [-2.0, -14.0], "pe": [0.07, 0.26, 0.0, 10.0], "pd": [-0.08, -0.22, 0.05, -20.0]}],
		[0.33, {"qg": 38.0, "tg": 52.0, "ti": 18.0, "m": [40.0, -16.0, 0.48], "a": [74.0, 2.0]}],
		[0.44, {"q": [0.07, -0.15, 0.05], "qg": 44.0, "tg": 68.0, "ti": 10.0, "tl": 8.0, "m": [62.0, -4.0, 0.44], "a": [118.0, 22.0], "pd": [-0.08, -0.22, 0.09, 2.0]}],
		[0.54, {"tg": 66.0, "m": [62.0, 0.0, 0.43], "a": [126.0, 28.0]}],
		[1.0, GM]])
	_mov("marreta_esq", {"acerto": 0.25, "prox": 0.54, "volta": 0.52, "dur": 1.0}, [
		[0.0, _com(GM, {"qg": 40.0, "tg": 62.0, "m": [60.0, -4.0, 0.43], "a": [126.0, 24.0], "pe": [0.07, 0.2, 0.0, 14.0], "pd": [-0.08, -0.2, 0.06, 0.0]})],
		[0.12, {"q": [0.08, -0.13, -0.03], "qg": 44.0, "tg": 74.0, "ti": 8.0, "tl": 8.0, "cg": -8.0, "m": [72.0, -12.0, 0.42], "a": [152.0, -12.0], "pe": [0.08, 0.16, 0.0, 34.0], "pd": [-0.08, -0.12, 0.06, -6.0]}],
		[0.19, {"qg": 12.0, "tg": 40.0, "m": [44.0, -20.0, 0.47], "a": [112.0, -16.0]}],
		[0.25, {"q": [-0.03, -0.17, 0.07], "qg": -20.0, "tg": -10.0, "ti": 16.0, "tl": -4.0, "m": [-14.0, -20.0, 0.56], "a": [-2.0, -8.0], "pd": [-0.08, 0.2, 0.0, -8.0], "pe": [0.08, -0.16, 0.05, 26.0]}],
		[0.32, {"qg": -34.0, "tg": -46.0, "ti": 6.0, "m": [-66.0, 4.0, 0.52], "a": [-74.0, 24.0]}],
		[0.44, {"q": [-0.05, -0.12, 0.0], "qg": -40.0, "tg": -62.0, "ti": -4.0, "tl": -8.0, "m": [-92.0, 20.0, 0.46], "a": [-124.0, 52.0]}],
		[0.54, {"tg": -60.0, "m": [-92.0, 24.0, 0.44], "a": [-136.0, 58.0]}],
		[1.0, GM]])
	_mov("marretada", {"acerto": 0.36, "prox": 0.74, "volta": 0.7, "dur": 1.2}, [
		[0.0, _com(GM, {"tg": -44.0, "m": [-80.0, 10.0, 0.42], "a": [-140.0, 50.0]})],
		[0.1, {"q": [0.0, -0.15, 0.0], "ti": 14.0, "tg": -24.0, "m": [-54.0, 14.0, 0.38], "a": [-70.0, 112.0]}],
		[0.22, {"q": [0.0, 0.03, -0.08], "qg": -6.0, "tg": -10.0, "ti": -22.0, "tl": 0.0, "ci": -8.0, "m": [-34.0, 75.0, 0.44], "a": [4.0, 186.0], "salto": 0.0, "pe": [0.06, 0.12, 0.06, 6.0], "pd": [-0.08, -0.18, 0.0, -28.0]}],
		[0.29, {"ti": -12.0, "m": [-14.0, 69.0, 0.48], "a": [-4.0, 158.0], "salto": 0.05, "q": [0.0, 0.02, 0.0]}],
		[0.36, {"q": [0.0, -0.32, 0.1], "qg": 2.0, "qi": 14.0, "tg": 4.0, "ti": 46.0, "ci": 12.0, "m": [-3.0, -34.0, 0.58], "a": [0.0, -18.0], "salto": 0.0, "pe": [0.09, 0.32, 0.0, 8.0], "pd": [-0.1, -0.28, 0.08, -22.0]}],
		[0.41, {"q": [0.0, -0.38, 0.11], "ti": 56.0, "m": [-2.0, -54.0, 0.55], "a": [0.0, -30.0]}],
		[0.7, {"q": [0.0, -0.34, 0.1], "ti": 50.0, "ci": -4.0, "m": [-2.0, -54.0, 0.54], "a": [0.0, -29.0]}],
		[1.2, GM]])
	# pesado: ergue tudo por cima da cabeça e crava (a fila de rochas sai do martelo)
	_mov("estaca", {"acerto": 0.56, "segura": 0.36, "prox": 1.0, "volta": 0.96, "dur": 1.5, "anda": 0.0}, [
		[0.0, GM],
		[0.14, {"q": [-0.06, -0.2, -0.04], "qg": -30.0, "tg": -50.0, "ti": 20.0, "m": [-70.0, -44.0, 0.46], "a": [-120.0, -20.0], "pe": [0.08, 0.1, 0.0, 4.0], "pd": [-0.1, -0.2, 0.0, -44.0]}],
		[0.36, {"q": [0.0, 0.05, -0.14], "qg": -10.0, "tg": -16.0, "ti": -30.0, "tl": -2.0, "ci": -10.0, "m": [-60.0, 67.0, 0.46], "a": [-4.0, 202.0], "salto": 0.0, "pe": [0.08, 0.16, 0.14, 4.0], "pd": [-0.1, -0.24, 0.0, -34.0]}],
		[0.47, {"ti": -14.0, "m": [-42.0, 71.0, 0.46], "a": [-6.0, 156.0], "q": [0.0, 0.0, 0.0], "pe": [0.09, 0.32, 0.1, 6.0]}],
		[0.56, {"q": [0.0, -0.42, 0.14], "qi": 20.0, "qg": 2.0, "tg": 4.0, "ti": 58.0, "ci": 16.0, "m": [-3.0, -40.0, 0.6], "a": [0.0, -16.0], "pe": [0.1, 0.42, 0.0, 8.0], "pd": [-0.12, -0.36, 0.12, -14.0]}],
		[0.61, {"q": [0.0, -0.48, 0.15], "ti": 66.0, "m": [-2.0, -58.0, 0.56], "a": [0.0, -26.0]}],
		[0.96, {"q": [0.0, -0.44, 0.13], "ti": 58.0, "ci": -8.0, "m": [-2.0, -58.0, 0.55], "a": [0.0, -25.0]}],
		[1.5, GM]])
	# carregado: salto alto com o martelo atrás e a queda
	_mov("estaca_forte", {"acerto": 0.5, "prox": 1.1, "volta": 1.05, "dur": 1.6, "anda": 0.0}, [
		[0.0, _com(GM, {"q": [0.0, 0.05, -0.14], "qg": -10.0, "tg": -16.0, "ti": -30.0, "ci": -10.0, "m": [-60.0, 67.0, 0.46], "a": [-4.0, 202.0], "pe": [0.08, 0.16, 0.1, 4.0], "pd": [-0.1, -0.24, 0.0, -34.0]})],
		[0.12, {"q": [0.0, -0.3, -0.04], "ti": 10.0, "m": [-56.0, 54.0, 0.46], "a": [0.0, 186.0], "salto": 0.0, "pe": [0.08, 0.1, 0.0, 8.0], "pd": [-0.1, -0.14, 0.0, -20.0]}],
		[0.3, {"q": [0.0, 0.1, 0.0], "qi": -10.0, "ti": -36.0, "ci": -4.0, "m": [-52.0, 72.0, 0.5], "a": [4.0, 208.0], "salto": 0.72, "pe": [0.05, -0.1, 0.3, 0.0], "pd": [-0.05, -0.2, 0.36, -8.0]}],
		[0.41, {"q": [0.0, 0.0, 0.05], "qi": 10.0, "ti": 4.0, "m": [-34.0, 60.0, 0.54], "a": [0.0, 150.0], "salto": 0.42}],
		[0.5, {"q": [0.0, -0.5, 0.14], "qi": 26.0, "tg": 4.0, "ti": 66.0, "ci": 18.0, "m": [-3.0, -42.0, 0.62], "a": [0.0, -14.0], "salto": 0.0, "pe": [0.13, 0.36, 0.0, 14.0], "pd": [-0.15, -0.3, 0.14, -16.0]}],
		[0.55, {"q": [0.0, -0.56, 0.15], "ti": 74.0, "m": [-2.0, -60.0, 0.56], "a": [0.0, -22.0]}],
		[1.05, {"q": [0.0, -0.5, 0.13], "ti": 64.0, "ci": -12.0, "m": [-2.0, -60.0, 0.55], "a": [0.0, -21.0]}],
		[1.6, GM]])

	# malho do lodo: pêndulo que vem de baixo, volta por cima e o pilão que soca o chão
	_mov("lodo_pendulo", {"acerto": 0.28, "prox": 0.58, "volta": 0.56, "dur": 1.05}, [
		[0.0, GM],
		[0.15, {"q": [-0.08, -0.14, -0.08], "qg": -38.0, "tg": -62.0, "ti": 18.0, "tl": -12.0, "m": [-122.0, -34.0, 0.5], "a": [-168.0, -4.0], "pe": [0.06, 0.12, 0.05, 0.0], "pd": [-0.1, -0.2, 0.0, -46.0]}],
		[0.22, {"qg": -10.0, "tg": -34.0, "ti": 28.0, "m": [-86.0, -62.0, 0.56], "a": [-130.0, -48.0]}],
		[0.28, {"q": [0.02, -0.24, 0.08], "qg": 20.0, "tg": 10.0, "ti": 30.0, "tl": 0.0, "m": [-14.0, -56.0, 0.62], "a": [-4.0, -36.0], "pe": [0.08, 0.28, 0.0, 8.0], "pd": [-0.1, -0.24, 0.05, -20.0]}],
		[0.36, {"q": [0.05, -0.1, 0.08], "qg": 36.0, "tg": 42.0, "ti": 6.0, "m": [30.0, -4.0, 0.58], "a": [40.0, 36.0], "pd": [-0.1, -0.24, 0.1, 4.0]}],
		[0.46, {"q": [0.05, -0.05, 0.05], "tg": 56.0, "ti": -8.0, "tl": 6.0, "m": [46.0, 34.0, 0.52], "a": [70.0, 78.0]}],
		[0.58, {"tg": 54.0, "m": [46.0, 38.0, 0.5], "a": [84.0, 92.0]}],
		[1.05, GM]])
	_mov("lodo_volta", {"acerto": 0.3, "prox": 0.6, "volta": 0.58, "dur": 1.05}, [
		[0.0, _com(GM, {"tg": 50.0, "qg": 30.0, "m": [46.0, 34.0, 0.5], "a": [84.0, 92.0], "pe": [0.08, 0.22, 0.0, 10.0], "pd": [-0.1, -0.2, 0.06, 0.0]})],
		[0.15, {"q": [0.08, -0.12, 0.0], "qg": 40.0, "tg": 70.0, "ti": 12.0, "tl": 12.0, "m": [78.0, 4.0, 0.44], "a": [160.0, 14.0], "pe": [0.08, 0.2, 0.0, 30.0]}],
		[0.24, {"qg": 6.0, "tg": 34.0, "ti": 22.0, "m": [40.0, -40.0, 0.52], "a": [108.0, -30.0]}],
		[0.3, {"q": [-0.02, -0.28, 0.06], "qg": -20.0, "tg": -8.0, "ti": 28.0, "m": [-16.0, -46.0, 0.6], "a": [-4.0, -26.0], "pd": [-0.1, 0.2, 0.0, -10.0], "pe": [0.1, -0.18, 0.05, 24.0]}],
		[0.38, {"qg": -38.0, "tg": -50.0, "ti": 18.0, "m": [-72.0, -26.0, 0.58], "a": [-88.0, -6.0]}],
		[0.5, {"q": [-0.06, -0.2, 0.0], "tg": -70.0, "ti": 8.0, "tl": -8.0, "m": [-100.0, -8.0, 0.5], "a": [-146.0, 20.0]}],
		[1.05, GM]])
	_mov("lodo_queda", {"acerto": 0.38, "prox": 0.74, "volta": 0.7, "dur": 1.2}, [
		[0.0, _com(GM, {"tg": -50.0, "m": [-90.0, -4.0, 0.48], "a": [-140.0, 20.0]})],
		[0.22, {"q": [0.0, 0.04, -0.02], "qg": -4.0, "tg": -6.0, "ti": -8.0, "ci": 14.0, "m": [-18.0, 12.0, 0.54], "a": [12.0, -68.0], "pe": [0.12, 0.08, 0.05, 14.0], "pd": [-0.14, -0.04, 0.05, -20.0], "salto": 0.0}],
		[0.3, {"m": [-6.0, 34.0, 0.56], "a": [6.0, -75.0], "salto": 0.1, "q": [0.0, 0.05, 0.0]}],
		[0.38, {"q": [0.0, -0.36, 0.04], "qi": 10.0, "ti": 34.0, "ci": 22.0, "m": [-6.0, -37.0, 0.5], "a": [4.0, -84.0], "salto": 0.0, "pe": [0.18, 0.12, 0.0, 22.0], "pd": [-0.2, -0.06, 0.0, -26.0]}],
		[0.43, {"q": [0.0, -0.42, 0.05], "ti": 40.0, "m": [-6.0, -40.0, 0.54]}],
		[0.7, {"q": [0.0, -0.36, 0.04], "ti": 34.0, "ci": 4.0}],
		[1.2, GM]])
	for forte in [false, true]:
		# pesado: a pá, que arranca uma onda de lodo do chão
		_mov("lodo_onda" + ("_forte" if forte else ""), {"acerto": 0.6, "segura": 0.36, "prox": 1.02, "volta": 0.96, "dur": 1.5, "anda": 0.0}, [
			[0.0, GM],
			[0.36, {"q": [-0.1, -0.24, -0.12], "qg": -48.0, "tg": -84.0, "ti": 20.0, "tl": -14.0, "cg": 10.0, "m": [-140.0, -18.0, 0.54], "a": [-184.0, 18.0], "giro": 0.0, "salto": 0.0, "pe": [0.08, 0.14, 0.0, -6.0], "pd": [-0.14, -0.28, 0.0, -56.0]}],
			[0.5, {"qg": -12.0, "tg": -40.0, "ti": 40.0, "m": [-94.0, -70.0, 0.62], "a": [-126.0, -58.0], "q": [-0.02, -0.38, 0.0]}],
			[0.6, {"q": [0.04, -0.36, 0.14], "qg": 26.0, "tg": 14.0, "ti": 40.0, "tl": 4.0, "m": [-10.0, -58.0, 0.66], "a": [-2.0, -30.0], "pe": [0.12, 0.38, 0.0, 10.0], "pd": [-0.14, -0.34, 0.1, -12.0]}],
			[0.7, {"q": [0.06, -0.12, 0.14], "qg": 44.0, "tg": 52.0, "ti": 0.0, "m": [34.0, 14.0, 0.6], "a": [38.0, 56.0], "salto": 0.12 if forte else 0.0}],
			[0.82, {"q": [0.06, -0.08, 0.1], "tg": 64.0, "ti": -14.0, "tl": 8.0, "m": [50.0, 50.0, 0.54], "a": [66.0, 104.0], "salto": 0.0}],
			[0.96, {"tg": 62.0, "m": [50.0, 52.0, 0.52], "a": [76.0, 112.0]}],
			[1.5, GM]])


# ------------------------------------------------------------------ lanças

const GL := {"q": [0.0, -0.05, 0.0], "qg": -16.0, "qi": 2.0, "ql": 0.0, "tg": -34.0, "ti": 6.0, "tl": 0.0, "cg": 0.0, "ci": 2.0,
	"m": [-46.0, -34.0, 0.36], "a": [16.0, 22.0], "r": 0.0, "e": [0.1, -0.34, 0.18], "cabo": LANCA, "solta": 0.0,
	"pe": [0.03, 0.14, 0.0, 6.0], "pd": [-0.05, -0.16, 0.0, -36.0], "giro": 0.0, "salto": 0.0}


## Estocada: puxa a lança para trás e empurra reto. alt = altura da mão no fim; mira = elevação da ponta; fundo = o corpo.
## O ombro esquerdo fica na frente e o cabo corre ao lado do quadril direito, apontando para o meio: com o peito aberto
## para o alvo, a mão esquerda não alcançava o cabo e puxava o pé dele para dentro da barriga.
static func _estocada(o: Dictionary) -> Array:
	var ac: float = o.get("acerto", 0.16)
	var g: Dictionary = o.get("guarda", GL)
	var mira: float = o.get("mira", -4.0)
	var alt: float = o.get("alt", -10.0)
	var fundo: float = o.get("fundo", 0.14)
	var tras: float = o.get("tras", 1.0)
	var rola: float = o.get("rola", 0.0)
	return [
		[0.0, g],
		[ac * 0.52, {"q": [-0.05, -0.08, -0.09 * tras], "qg": -34.0, "tg": -58.0, "ti": 0.0, "tl": -4.0, "m": [-116.0, alt - 20.0, 0.42], "a": [8.0, mira * 0.6], "cabo": 0.42, "r": rola,
			"pe": [0.03, 0.12, 0.05, 2.0], "pd": [-0.06, -0.2, 0.0, -46.0]}],
		[ac, {"q": [0.03, -fundo, 0.12], "qg": 2.0, "tg": -14.0, "ti": 16.0, "tl": 3.0, "m": [-36.0, alt - 4.0, 0.52], "a": [11.0, mira], "cabo": 0.14, "pe": [0.05, 0.34, 0.0, 2.0], "pd": [-0.07, -0.26, 0.07, -22.0]}],
		[ac + 0.05, {"tg": -10.0, "m": [-34.0, alt - 4.0, 0.54]}],
		[ac + 0.17, {"q": [0.01, -fundo * 0.8, 0.05], "tg": -28.0, "qg": -10.0, "ti": 9.0, "m": [-66.0, alt - 12.0, 0.44], "a": [11.0, mira + 6.0], "cabo": 0.27, "r": rola}],
		[o.get("dur", 0.75), g]]


## Volta de quem terminou com a haste apontada para a esquerda: ela passa pela frente do corpo, rolando na mão, até ficar
## de pé na guarda. Pelo caminho mais curto, o cabo cruzava a cabeça.
static func _volta_haste(volta: float, dur: float) -> Array:
	var d := dur - volta
	return [
		[volta + d * 0.28, {"m": [22.0, -26.0, 0.5], "a": [52.0, 2.0], "r": 75.0}],
		[volta + d * 0.57, {"m": [-26.0, -22.0, 0.46], "a": [14.0, 34.0], "r": 150.0}],
		[dur, _com(GL, {"r": 150.0})]]


static func _lancas() -> void:
	_mov("sal_estocada", {"acerto": 0.16, "prox": 0.36, "volta": 0.36, "dur": 0.75, "eixo": Vector3(1, 0, 0)}, _estocada({"mira": -10.0, "alt": -20.0, "fundo": 0.17, "rola": -75.0}))
	_mov("sal_alta", {"acerto": 0.16, "prox": 0.36, "volta": 0.36, "dur": 0.75, "eixo": Vector3(1, 0, 0)}, _estocada({"mira": 8.0, "alt": 8.0, "fundo": 0.08, "rola": -75.0}))
	_mov("sal_varrida", {"acerto": 0.22, "prox": 0.48, "volta": 0.46, "dur": 0.95}, [
		[0.0, GL],
		[0.12, {"q": [-0.06, -0.12, -0.05], "qg": -34.0, "tg": -66.0, "ti": 8.0, "tl": -6.0, "m": [-118.0, -12.0, 0.42], "a": [-132.0, 4.0], "cabo": -0.28, "pe": [0.04, 0.12, 0.0, 2.0], "pd": [-0.06, -0.2, 0.0, -46.0]}],
		[0.17, {"tg": -36.0, "qg": -6.0, "m": [-82.0, -20.0, 0.5], "a": [-96.0, -4.0]}],
		[0.22, {"q": [0.02, -0.22, 0.06], "qg": 20.0, "tg": 12.0, "ti": 22.0, "m": [-20.0, -34.0, 0.6], "a": [-4.0, -14.0], "pe": [0.05, 0.26, 0.0, 8.0], "pd": [-0.07, -0.24, 0.06, -16.0]}],
		[0.29, {"qg": 36.0, "tg": 50.0, "m": [36.0, -30.0, 0.52], "a": [74.0, -14.0]}],
		[0.38, {"q": [0.05, -0.2, 0.04], "tg": 66.0, "m": [56.0, -24.0, 0.46], "a": [112.0, -8.0]}],
		[0.48, {"tg": 62.0, "a": [114.0, -4.0], "cabo": -0.28, "r": 0.0}]] + _volta_haste(0.46, 0.95))
	for forte in [false, true]:
		# pesado: ergue a lança de ponta para baixo e crava no chão à frente (o sal brota em fila; carregado, em volta).
		# O ombro esquerdo fica na frente e a haste passa por fora do direito; ela só sai do chão quando a volta começa
		_mov("sal_cravo" + ("_forte" if forte else ""), {"crava": 0.3, "acerto": 0.52, "segura": 0.32, "prox": 0.92, "volta": 0.88, "dur": 1.4, "anda": 0.0, "eixo": Vector3(1, 0, 0)}, [
			[0.0, GL],
			[0.14, {"q": [0.0, -0.18, 0.0], "tg": -30.0, "ti": 16.0, "m": [-8.0, -16.0, 0.4], "a": [14.0, 44.0]}],
			[0.32, {"q": [0.0, 0.05, -0.06], "qg": -8.0, "tg": -34.0, "ti": -16.0, "ci": 4.0, "m": [-56.0, 54.0, 0.63], "a": [24.0, -68.0], "cabo": 0.2, "salto": 0.0, "pe": [0.06, 0.12, 0.1, 4.0], "pd": [-0.08, -0.16, 0.0, -28.0]}],
			[0.43, {"m": [-48.0, 56.0, 0.68], "a": [14.0, -52.0], "salto": 0.42 if forte else 0.1, "tg": -32.0, "ti": -8.0, "q": [0.0, 0.04, 0.0]}],
			[0.52, {"q": [0.0, -0.36, 0.1], "qi": 16.0, "tg": -26.0, "qg": -10.0, "ti": 42.0, "ci": 18.0, "m": [-50.0, -20.0, 0.48], "a": [17.0, -48.0], "salto": 0.0, "pe": [0.09, 0.3, 0.0, 8.0], "pd": [-0.1, -0.26, 0.08, -20.0]}],
			[0.57, {"q": [0.0, -0.4, 0.11], "tg": -24.0, "ti": 48.0, "m": [-42.0, -19.0, 0.46]}],
			[0.88, {"q": [0.0, -0.36, 0.1], "tg": -26.0, "ti": 42.0, "ci": -4.0, "m": [-50.0, -20.0, 0.46], "a": [20.0, -44.0]}],
			[1.08, {"m": [-54.0, 2.0, 0.56], "a": [40.0, 47.0]}],
			[1.4, GL]])

	# lança da maré: água corrente, um golpe nasce do outro
	_mov("mare_rasteira", {"acerto": 0.2, "prox": 0.42, "volta": 0.42, "dur": 0.85}, [
		[0.0, GL],
		[0.1, {"q": [0.06, -0.2, -0.02], "qg": 30.0, "tg": 58.0, "ti": 18.0, "tl": 8.0, "m": [70.0, -28.0, 0.42], "a": [122.0, -14.0], "cabo": -0.28, "pe": [0.08, 0.12, 0.0, 24.0], "pd": [-0.06, -0.14, 0.04, -14.0]}],
		[0.15, {"tg": 28.0, "m": [40.0, -34.0, 0.5], "a": [84.0, -20.0]}],
		[0.2, {"q": [-0.02, -0.34, 0.05], "qg": -16.0, "tg": -10.0, "ti": 30.0, "m": [-14.0, -40.0, 0.6], "a": [-2.0, -20.0], "pd": [-0.08, 0.22, 0.0, -10.0], "pe": [0.1, -0.2, 0.05, 20.0]}],
		[0.27, {"tg": -44.0, "m": [-66.0, -30.0, 0.6], "a": [-82.0, -16.0]}],
		[0.36, {"q": [-0.04, -0.28, 0.0], "qg": -34.0, "tg": -60.0, "ti": 22.0, "m": [-92.0, -18.0, 0.52], "a": [-124.0, -4.0]}],
		[0.85, GL]])
	_mov("mare_molinete", {"acerto": 0.24, "prox": 0.5, "volta": 0.5, "dur": 0.95, "eixo": Vector3(0, 1, 0), "rastro": [0.08, 0.44]}, [
		[0.0, _com(GL, {"tg": -50.0, "m": [-80.0, -10.0, 0.5], "a": [-124.0, 0.0]})],
		[0.1, {"q": [0.0, -0.06, 0.0], "tg": -26.0, "qg": -10.0, "ti": -4.0, "ci": -4.0, "m": [-26.0, 58.0, 0.42], "a": [-110.0, 8.0], "solta": 1.0, "e": [0.34, -0.02, 0.12], "cabo": 0.0, "pe": [0.05, 0.12, 0.0, 6.0], "pd": [-0.06, -0.14, 0.0, -30.0]}],
		[0.24, {"tg": 20.0, "qg": 14.0, "m": [-18.0, 78.0, 0.5], "a": [90.0, -4.0], "q": [0.02, -0.02, 0.02]}],
		[0.42, {"tg": -10.0, "qg": -4.0, "m": [-24.0, 49.0, 0.42], "a": [330.0, 4.0], "e": [0.3, -0.1, 0.16]}],
		[0.52, {"tg": -44.0, "qg": -20.0, "m": [-84.0, 4.0, 0.44], "a": [372.0, 12.0], "solta": 0.0, "cabo": 0.3}],
		[0.95, _com(GL, {"a": [376.0, 22.0]})]])
	_mov("mare_estocada", {"acerto": 0.2, "prox": 0.42, "volta": 0.42, "dur": 0.9, "eixo": Vector3(1, 0, 0)}, _estocada({"acerto": 0.2, "mira": 4.0, "alt": -4.0, "fundo": 0.2, "tras": 1.5, "dur": 0.9}))
	for forte in [false, true]:
		_mov("mare_onda" + ("_forte" if forte else ""), {"acerto": 0.56, "segura": 0.3, "prox": 0.96, "volta": 0.9, "dur": 1.4, "anda": 0.0, "rastro": [0.33, 0.66]}, [
			[0.0, GL],
			[0.3, {"q": [0.05, -0.2, -0.04], "qg": 38.0, "tg": 72.0, "ti": 12.0, "tl": 6.0, "m": [80.0, -10.0, 0.42], "a": [148.0, 6.0], "cabo": -0.28, "giro": 0.0, "salto": 0.0, "pe": [-0.1, 0.08, 0.0, 20.0], "pd": [-0.08, 0.14, 0.0, 6.0]}],
			[0.44, {"giro": -200.0, "tg": 0.0, "qg": 0.0, "m": [-30.0, -26.0, 0.58], "a": [-6.0, -2.0], "salto": 0.2 if forte else 0.08, "pe": [-0.12, 0.06, 0.04, 0.0], "pd": [-0.1, 0.0, 0.1, -10.0]}],
			[0.56, {"giro": -360.0, "q": [-0.02, -0.34, 0.08], "qg": -20.0, "tg": -16.0, "ti": 28.0, "m": [-22.0, -34.0, 0.68], "a": [-12.0, -9.0], "salto": 0.0, "pd": [-0.1, 0.28, 0.0, -8.0], "pe": [0.12, -0.24, 0.07, 16.0]}],
			[0.64, {"tg": -56.0, "qg": -36.0, "m": [-72.0, -17.0, 0.62], "a": [-92.0, 0.0]}],
			[0.76, {"tg": -70.0, "ti": 16.0, "m": [-96.0, 0.0, 0.56], "a": [-130.0, 12.0], "q": [-0.05, -0.28, 0.04]}],
			[0.9, {"tg": -66.0, "a": [-132.0, 14.0]}],
			[1.4, _com(GL, {"giro": -360.0})]])

	# fuso de cinza: agulha rápida, roda de fiar e broca
	_mov("fuso_pica", {"acerto": 0.12, "prox": 0.26, "volta": 0.27, "dur": 0.6, "eixo": Vector3(1, 0, 0)}, _estocada({"acerto": 0.12, "mira": -6.0, "alt": -14.0, "fundo": 0.1, "tras": 0.6, "dur": 0.6}))
	_mov("fuso_pica_alto", {"acerto": 0.12, "prox": 0.28, "volta": 0.28, "dur": 0.62, "eixo": Vector3(1, 0, 0)}, _estocada({"acerto": 0.12, "mira": 12.0, "alt": 14.0, "fundo": 0.05, "tras": 0.6, "dur": 0.62}))
	_mov("fuso_roda", {"acerto": 0.24, "prox": 0.5, "volta": 0.48, "dur": 0.9, "eixo": Vector3(0, 0, 1), "rastro": [0.06, 0.44]}, [
		[0.0, GL],
		[0.09, {"q": [0.0, -0.1, -0.03], "tg": -12.0, "qg": -6.0, "ti": 4.0, "m": [-20.0, -4.0, 0.48], "a": [-60.0, 34.0], "solta": 1.0, "e": [0.24, 0.0, 0.2], "cabo": 0.0}],
		[0.17, {"a": [-90.0, 0.0], "m": [-14.0, 0.0, 0.5]}],
		[0.24, {"q": [0.0, -0.12, 0.05], "a": [-90.0, -100.0], "m": [-10.0, 2.0, 0.52], "ti": 8.0, "tg": 2.0}],
		[0.36, {"a": [-90.0, -270.0], "m": [-14.0, 0.0, 0.5]}],
		[0.46, {"a": [-90.0, -340.0], "m": [-24.0, -10.0, 0.44], "tg": -22.0, "solta": 1.0}],
		[0.9, _com(GL, {"a": [-196.0, -338.0]})]])
	_mov("fuso_broca", {"acerto": 0.26, "prox": 0.56, "volta": 0.52, "dur": 1.0, "eixo": Vector3(1, 0, 0), "rastro": [0.18, 0.42]}, [
		[0.0, GL],
		[0.15, {"q": [-0.06, -0.12, -0.14], "qg": -34.0, "tg": -58.0, "ti": 2.0, "m": [-116.0, -16.0, 0.42], "a": [8.0, -2.0], "r": 0.0, "cabo": 0.42, "pe": [0.03, 0.08, 0.05, 0.0], "pd": [-0.08, -0.24, 0.0, -50.0]}],
		[0.26, {"q": [0.03, -0.26, 0.16], "qg": 2.0, "tg": -14.0, "ti": 22.0, "tl": 3.0, "m": [-36.0, -10.0, 0.54], "a": [11.0, -5.0], "r": 300.0, "cabo": 0.14, "pe": [0.06, 0.44, 0.0, 0.0], "pd": [-0.1, -0.34, 0.1, -16.0]}],
		[0.42, {"q": [0.03, -0.27, 0.17], "tg": -10.0, "m": [-34.0, -10.0, 0.56], "r": 720.0}],
		[0.54, {"qg": -10.0, "tg": -26.0, "m": [-64.0, -16.0, 0.46], "r": 720.0, "cabo": 0.26}],
		[1.0, _com(GL, {"r": 720.0})]])
	for forte in [false, true]:
		# pesado: roda por cima da cabeça e finca de pé; a trama de sombra sobe em volta
		_mov("fuso_trama" + ("_forte" if forte else ""), {"acerto": 0.62, "segura": 0.34, "prox": 1.02, "volta": 0.96, "dur": 1.45, "anda": 0.0, "eixo": Vector3(0, 1, 0), "rastro": [0.1, 0.5]}, [
			[0.0, GL],
			[0.12, {"q": [0.0, -0.08, 0.0], "tg": -10.0, "ti": -4.0, "ci": -6.0, "m": [-8.0, 60.0, 0.58], "a": [-84.0, 12.0], "solta": 1.0, "e": [0.36, 0.02, 0.1], "cabo": 0.0}],
			[0.34, {"q": [0.0, -0.02, 0.0], "tg": 6.0, "m": [-27.0, 79.0, 0.52], "a": [250.0, 6.0], "salto": 0.0, "pe": [0.08, 0.06, 0.05, 12.0], "pd": [-0.1, -0.06, 0.05, -20.0]}],
			[0.5, {"tg": 0.0, "ti": -10.0, "m": [-20.0, 74.0, 0.5], "a": [540.0, 60.0], "salto": 0.34 if forte else 0.12, "e": [0.2, 0.2, 0.2]}],
			[0.62, {"q": [0.0, -0.3, 0.05], "qi": 8.0, "ti": 26.0, "ci": 16.0, "m": [-8.0, -14.0, 0.46], "a": [540.0, 96.0], "solta": 0.0, "cabo": -0.24, "salto": 0.0, "pe": [0.16, 0.12, 0.0, 20.0], "pd": [-0.18, -0.1, 0.0, -26.0]}],
			[0.68, {"q": [0.0, -0.34, 0.05], "m": [-8.0, -20.0, 0.46]}],
			[0.96, {"q": [0.0, -0.3, 0.05], "ti": 22.0, "ci": 0.0, "a": [540.0, 97.0], "cabo": -0.24}],
			[1.45, _com(GL, {"a": [556.0, 22.0]})]])


# ------------------------------------------------------------------ espadas

static func _laminas() -> void:
	# lâmina do sino quebrado: esgrima solta, o braço livre sempre equilibrando
	_mov("sino_corte", {"acerto": 0.16, "prox": 0.36, "volta": 0.38, "dur": 0.78}, _dir({"acerto": 0.16, "de": [-156.0, 44.0], "ate": [112.0, -30.0], "no": -6.0, "alto": 34.0, "baixo": -30.0, "corpo": 48.0, "volta": 0.38, "dur": 0.78}))
	_mov("sino_sobe", {"acerto": 0.16, "prox": 0.36, "volta": 0.38, "dur": 0.78}, _esq({"acerto": 0.16, "de": [118.0, -56.0], "ate": [-96.0, 78.0], "no": 6.0, "alto": -48.0, "fim": 58.0, "corpo": 46.0, "desce": 0.02, "volta": 0.38, "dur": 0.78}))
	_mov("sino_giro", {"acerto": 0.25, "prox": 0.46, "volta": 0.46, "dur": 0.9, "rastro": [0.12, 0.36]}, [
		[0.0, _com(G1, {"tg": -40.0, "m": [-84.0, 40.0, 0.52], "a": [-100.0, 70.0]})],
		[0.1, {"q": [0.0, -0.12, 0.0], "qg": -24.0, "tg": -54.0, "ti": 6.0, "m": [-112.0, -4.0, 0.48], "a": [-150.0, 4.0], "e": [0.02, -0.04, 0.42], "giro": 0.0, "pe": [-0.14, 0.07, 0.0, 0.0], "pd": [-0.06, -0.12, 0.04, -30.0]}],
		[0.25, {"giro": 250.0, "q": [0.0, -0.08, 0.0], "qg": 8.0, "tg": 10.0, "ti": 9.0, "tl": 6.0, "m": [-30.0, -4.0, 0.66], "a": [-10.0, -4.0], "e": [0.42, -0.04, -0.1], "pe": [-0.14, 0.07, 0.03, 0.0], "pd": [-0.08, 0.08, 0.1, -10.0]}],
		[0.36, {"giro": 360.0, "q": [0.02, -0.14, 0.03], "qg": 22.0, "tg": 42.0, "m": [38.0, -10.0, 0.56], "a": [82.0, -8.0], "pe": [0.04, -0.12, 0.0, 14.0], "pd": [-0.04, 0.18, 0.0, 0.0]}],
		[0.46, {"tg": 46.0, "m": [44.0, -12.0, 0.5], "a": [96.0, -8.0]}],
		[0.9, _com(G1, {"giro": 360.0})]])
	_mov("sino_ponta", {"acerto": 0.21, "prox": 0.46, "volta": 0.44, "dur": 0.9, "eixo": Vector3(0, 1, 0)}, [
		[0.0, _com(G1, {"tg": 30.0, "m": [30.0, -16.0, 0.5], "a": [70.0, -4.0]})],
		[0.11, {"q": [-0.05, -0.08, -0.11], "qg": -36.0, "tg": -64.0, "ti": -2.0, "m": [-124.0, 4.0, 0.42], "a": [-2.0, 2.0], "e": [0.0, 0.02, 0.44], "pe": [0.02, 0.1, 0.05, 0.0], "pd": [-0.06, -0.2, 0.0, -48.0]}],
		[0.21, {"q": [0.04, -0.24, 0.16], "qg": 16.0, "tg": 34.0, "ti": 18.0, "tl": 4.0, "m": [-7.0, 0.0, 0.72], "a": [0.0, 0.0], "e": [0.34, 0.06, -0.3], "pd": [-0.03, -0.32, 0.1, -20.0], "pe": [0.05, 0.42, 0.0, 0.0]}],
		[0.27, {"tg": 38.0, "m": [-5.0, 0.0, 0.73]}],
		[0.44, {"q": [0.02, -0.2, 0.1], "tg": 26.0, "m": [-14.0, -8.0, 0.62], "a": [-4.0, 10.0]}],
		[0.9, G1]])
	for forte in [false, true]:
		# pesado: lâmina guardada no quadril e o corte que solta a meia-lua
		var tempos := {"acerto": 0.5, "segura": 0.32, "prox": 0.9, "volta": 0.84, "dur": 1.35, "anda": 0.0}
		var quadros := [
			[0.0, _com(G1, {"solta": 1.0, "cabo": -0.1})],
			[0.32, {"q": [0.04, -0.26, -0.06], "qg": 34.0, "tg": 64.0, "ti": 20.0, "tl": 8.0, "cg": -6.0, "m": [84.0, -40.0, 0.4], "a": [168.0, -14.0], "e": [0.05, -0.42, 0.14], "giro": 0.0, "salto": 0.0, "pe": [0.08, -0.16, 0.0, 34.0], "pd": [-0.03, 0.22, 0.0, 0.0]}],
			[0.43, {"tg": 30.0, "qg": 8.0, "m": [50.0, -28.0, 0.5], "a": [120.0, -10.0], "e": [0.24, -0.34, 0.0], "giro": 0.0, "salto": 0.2 if forte else 0.0}],
			[0.5, {"q": [-0.03, -0.24, 0.12], "qg": -22.0, "tg": -20.0, "ti": 16.0, "tl": -4.0, "m": [-12.0, -6.0, 0.68], "a": [-4.0, -2.0], "e": [0.36, -0.12, 0.04], "giro": 0.0, "salto": 0.0, "pd": [-0.03, 0.34, 0.0, 0.0], "pe": [0.08, -0.26, 0.08, 20.0]}],
			[0.57, {"qg": -38.0, "tg": -58.0, "m": [-70.0, 14.0, 0.68], "a": [-86.0, 20.0]}],
			[0.68, {"q": [-0.04, -0.18, 0.08], "tg": -72.0, "ti": 4.0, "m": [-94.0, 28.0, 0.62], "a": [-122.0, 44.0], "e": [0.08, -0.1, 0.4]}],
			[0.84, {"tg": -68.0, "m": [-92.0, 28.0, 0.6], "a": [-124.0, 46.0]}],
			[1.35, _com(G1, {"solta": 1.0})]]
		var r := _volta_inteira(tempos, quadros, 0.32, 0.12, -360.0) if forte else [tempos, quadros]
		_mov("sino_meia_lua" + ("_forte" if forte else ""), r[0], r[1])

	# espadas de quem leva escudo: o escudo à frente do corpo e a pancada dele no fim
	var ge := _com(G1, {"tg": -26.0, "qg": -14.0, "e": [-0.04, -0.18, 0.34], "pe": [0.03, 0.14, 0.0, 4.0], "pd": [-0.04, -0.14, 0.0, -34.0]})
	_mov("vigia_corte", {"acerto": 0.17, "prox": 0.38, "volta": 0.38, "dur": 0.8}, _escudo_a_frente(_dir({"guarda": ge, "de": [-150.0, 56.0], "ate": [80.0, -44.0], "no": -10.0, "alto": 44.0, "baixo": -40.0, "corpo": 38.0, "passo": false})))
	_mov("vigia_reves", {"acerto": 0.17, "prox": 0.38, "volta": 0.38, "dur": 0.8}, _escudo_a_frente(_esq({"guarda": ge, "de": [140.0, 6.0], "ate": [-106.0, 10.0], "no": -2.0, "alto": 6.0, "fim": 4.0, "corpo": 40.0, "passo": false})))
	_mov("vigia_estocada", {"acerto": 0.17, "prox": 0.38, "volta": 0.38, "dur": 0.8, "eixo": Vector3(0, 1, 0)}, [
		[0.0, ge],
		[0.09, {"q": [-0.04, -0.08, -0.08], "qg": -30.0, "tg": -56.0, "m": [-122.0, -6.0, 0.42], "a": [0.0, 0.0], "e": [-0.1, -0.14, 0.42]}],
		[0.17, {"q": [0.02, -0.16, 0.1], "qg": 8.0, "tg": 16.0, "ti": 14.0, "m": [-12.0, -4.0, 0.7], "a": [0.0, -2.0], "e": [0.12, -0.18, 0.22], "pe": [0.04, 0.3, 0.0, 0.0], "pd": [-0.05, -0.22, 0.06, -24.0]}],
		[0.22, {"tg": 20.0, "m": [-10.0, -4.0, 0.71]}],
		[0.38, {"tg": -10.0, "m": [-40.0, -16.0, 0.5], "a": [-6.0, 24.0], "e": [-0.02, -0.18, 0.32]}],
		[0.8, ge]])
	_mov("vigia_escudada", {"acerto": 0.2, "prox": 0.46, "volta": 0.44, "dur": 0.9}, [
		[0.0, ge],
		[0.11, {"q": [0.05, -0.16, -0.08], "qg": 26.0, "tg": 38.0, "ti": 12.0, "tl": 6.0, "e": [0.06, -0.2, 0.16], "m": [-30.0, -40.0, 0.4], "a": [-40.0, 50.0], "pe": [0.05, 0.06, 0.05, 20.0], "pd": [-0.05, -0.16, 0.0, -20.0]}],
		[0.2, {"q": [-0.02, -0.14, 0.15], "qg": -26.0, "tg": -52.0, "ti": 16.0, "tl": -4.0, "e": [-0.16, -0.02, 0.5], "m": [-104.0, -20.0, 0.5], "a": [-100.0, 40.0], "pe": [0.05, 0.36, 0.0, 0.0], "pd": [-0.06, -0.24, 0.07, -30.0]}],
		[0.26, {"tg": -56.0, "e": [-0.17, 0.0, 0.52]}],
		[0.44, {"q": [0.0, -0.1, 0.06], "tg": -40.0, "e": [-0.08, -0.12, 0.42]}],
		[0.9, ge]])
	for forte in [false, true]:
		_mov("vigia_talho" + ("_forte" if forte else ""), {"acerto": 0.48, "segura": 0.3, "prox": 0.86, "volta": 0.8, "dur": 1.3, "anda": 0.0}, [
			[0.0, ge],
			[0.3, {"q": [-0.04, -0.12, -0.1], "qg": -28.0, "tg": -52.0, "ti": 6.0, "m": [-96.0, 46.0, 0.48], "a": [-120.0, 116.0], "e": [-0.12, -0.06, 0.46], "salto": 0.0, "pe": [0.05, 0.16, 0.0, 0.0], "pd": [-0.08, -0.24, 0.0, -46.0]}],
			[0.4, {"tg": -20.0, "qg": -4.0, "m": [-44.0, 52.0, 0.56], "a": [-50.0, 104.0], "salto": 0.3 if forte else 0.06, "q": [0.0, -0.02, 0.02], "e": [0.1, -0.08, 0.34]}],
			[0.48, {"q": [0.03, -0.32, 0.12], "qg": 20.0, "qi": 10.0, "tg": 26.0, "ti": 36.0, "m": [-6.0, -26.0, 0.64], "a": [0.0, -20.0], "e": [0.26, -0.2, 0.08], "salto": 0.0, "pd": [-0.04, 0.3, 0.0, 0.0], "pe": [0.08, -0.24, 0.06, 18.0]}],
			[0.54, {"q": [0.03, -0.36, 0.13], "tg": 38.0, "ti": 42.0, "m": [12.0, -44.0, 0.58], "a": [22.0, -48.0]}],
			[0.8, {"tg": 34.0, "ti": 34.0, "m": [12.0, -42.0, 0.55], "a": [24.0, -46.0], "q": [0.03, -0.3, 0.1]}],
			[1.3, ge]])


## Com escudo a mão esquerda não larga a frente do corpo.
static func _escudo_a_frente(qs: Array) -> Array:
	for q in qs:
		if (q[1] as Dictionary).has("e") and q[0] > 0.0:
			var e: Array = q[1]["e"]
			q[1]["e"] = [lerpf(e[0], -0.04, 0.55), lerpf(e[1], -0.16, 0.6), lerpf(e[2], 0.34, 0.65)]
	return qs


# ------------------------------------------------------------------ maças

static func _macas() -> void:
	# tenaz do carapaçu: engancha por fora e puxa para si, rebate e esmaga
	_mov("tenaz_gancho", {"acerto": 0.19, "prox": 0.42, "volta": 0.42, "dur": 0.85}, [
		[0.0, G1],
		[0.1, {"q": [-0.05, -0.08, -0.04], "qg": -26.0, "tg": -52.0, "ti": 4.0, "tl": -6.0, "m": [-108.0, -4.0, 0.5], "a": [-120.0, 16.0], "e": [0.0, -0.1, 0.38], "pd": [-0.06, -0.18, 0.0, -36.0], "pe": [0.04, 0.12, 0.0, 6.0]}],
		[0.19, {"q": [0.02, -0.14, 0.08], "qg": 16.0, "tg": 18.0, "ti": 16.0, "m": [-22.0, -8.0, 0.68], "a": [18.0, -6.0], "e": [0.26, -0.2, 0.0], "pe": [0.05, 0.24, 0.0, 6.0]}],
		[0.25, {"tg": 32.0, "m": [8.0, -14.0, 0.62], "a": [66.0, -6.0]}],
		[0.36, {"q": [0.0, -0.16, -0.06], "qg": 6.0, "tg": 24.0, "ti": 4.0, "m": [-4.0, -44.0, 0.34], "a": [54.0, 14.0], "e": [0.3, -0.24, -0.16]}],
		[0.85, G1]])
	_mov("tenaz_volta", {"acerto": 0.19, "prox": 0.42, "volta": 0.42, "dur": 0.85}, _esq({"acerto": 0.19, "de": [120.0, 30.0], "ate": [-126.0, -8.0], "no": 2.0, "alto": 20.0, "fim": -12.0, "corpo": 50.0, "desce": 0.13, "volta": 0.42, "dur": 0.85}))
	_mov("tenaz_esmaga", {"acerto": 0.27, "prox": 0.54, "volta": 0.52, "dur": 1.0}, _cima({"acerto": 0.27, "fundo": 0.28, "incl": 42.0, "lado": -20.0, "fim_el": -34.0, "tras": 170.0, "volta": 0.52, "dur": 1.0, "duas": true}))
	for forte in [false, true]:
		# pesado: abre os braços como a garra e fecha de uma vez
		_mov("tenaz_mordida" + ("_forte" if forte else ""), {"acerto": 0.48, "segura": 0.3, "prox": 0.86, "volta": 0.8, "dur": 1.3, "anda": 0.0}, [
			[0.0, G1],
			[0.3, {"q": [0.0, -0.1, -0.12], "qg": -4.0, "tg": -8.0, "ti": -16.0, "ci": -4.0, "m": [-98.0, 20.0, 0.62], "a": [-112.0, 36.0], "e": [0.46, 0.14, -0.08], "salto": 0.0, "pe": [0.08, 0.12, 0.04, 10.0], "pd": [-0.1, -0.2, 0.0, -26.0]}],
			[0.4, {"m": [-80.0, 10.0, 0.66], "a": [-86.0, 20.0], "e": [0.42, 0.08, 0.16], "ti": -4.0, "salto": 0.22 if forte else 0.05}],
			[0.48, {"q": [0.0, -0.3, 0.14], "qi": 12.0, "tg": 6.0, "ti": 34.0, "m": [-12.0, -20.0, 0.62], "a": [18.0, -12.0], "e": [-0.18, -0.2, 0.44], "salto": 0.0, "pe": [0.1, 0.34, 0.0, 10.0], "pd": [-0.12, -0.26, 0.08, -18.0]}],
			[0.54, {"q": [0.0, -0.34, 0.12], "ti": 38.0, "m": [0.0, -26.0, 0.54], "a": [44.0, -10.0], "e": [-0.22, -0.24, 0.38]}],
			[0.8, {"q": [0.0, -0.28, 0.08], "ti": 28.0, "m": [-4.0, -30.0, 0.5], "a": [40.0, 0.0], "e": [-0.16, -0.24, 0.34]}],
			[1.3, G1]])

	# badalo do arauto: vai e vem de sino, sempre por baixo
	_mov("badalo_dir", {"acerto": 0.2, "prox": 0.43, "volta": 0.44, "dur": 0.88}, [
		[0.0, G1],
		[0.11, {"q": [-0.06, -0.07, -0.06], "qg": -30.0, "tg": -54.0, "ti": 8.0, "tl": -12.0, "m": [-122.0, -22.0, 0.54], "a": [-142.0, 14.0], "e": [0.04, -0.12, 0.38], "pd": [-0.06, -0.18, 0.0, -38.0], "pe": [0.04, 0.1, 0.05, 6.0]}],
		[0.16, {"tg": -26.0, "qg": -6.0, "m": [-80.0, -56.0, 0.6], "a": [-108.0, -44.0]}],
		[0.2, {"q": [0.02, -0.18, 0.06], "qg": 14.0, "tg": 10.0, "ti": 18.0, "tl": 2.0, "m": [-14.0, -44.0, 0.66], "a": [-4.0, -34.0], "e": [0.24, -0.26, 0.02], "pe": [0.05, 0.24, 0.0, 6.0]}],
		[0.27, {"q": [0.05, -0.1, 0.06], "tg": 42.0, "ti": 4.0, "m": [36.0, 2.0, 0.6], "a": [56.0, 26.0]}],
		[0.37, {"tg": 54.0, "ti": -4.0, "tl": 10.0, "m": [52.0, 26.0, 0.52], "a": [88.0, 62.0], "e": [0.3, -0.24, -0.16], "pd": [-0.06, -0.18, 0.08, 0.0]}],
		[0.88, G1]])
	_mov("badalo_esq", {"acerto": 0.2, "prox": 0.43, "volta": 0.44, "dur": 0.88}, [
		[0.0, _com(G1, {"tg": 50.0, "m": [52.0, 24.0, 0.5], "a": [92.0, 64.0], "pe": [0.05, 0.2, 0.0, 8.0], "pd": [-0.06, -0.16, 0.06, 0.0]})],
		[0.1, {"q": [0.07, -0.08, 0.0], "qg": 32.0, "tg": 60.0, "ti": 6.0, "tl": 12.0, "m": [70.0, 6.0, 0.48], "a": [132.0, 40.0], "e": [0.28, -0.22, -0.1]}],
		[0.155, {"tg": 28.0, "qg": 8.0, "m": [40.0, -46.0, 0.54], "a": [92.0, -36.0]}],
		[0.2, {"q": [-0.02, -0.2, 0.05], "qg": -14.0, "tg": -8.0, "ti": 18.0, "m": [-14.0, -42.0, 0.66], "a": [-4.0, -32.0], "e": [0.14, -0.22, 0.2], "pd": [-0.05, 0.2, 0.0, -6.0], "pe": [0.05, -0.14, 0.05, 16.0]}],
		[0.27, {"q": [-0.05, -0.12, 0.03], "tg": -40.0, "ti": 6.0, "m": [-68.0, -8.0, 0.66], "a": [-72.0, 20.0]}],
		[0.37, {"tg": -58.0, "ti": 0.0, "tl": -10.0, "m": [-94.0, 18.0, 0.6], "a": [-108.0, 56.0], "e": [0.02, -0.12, 0.4]}],
		[0.88, G1]])
	_mov("badalo_cima", {"acerto": 0.26, "prox": 0.52, "volta": 0.5, "dur": 0.95}, _cima({"acerto": 0.26, "fundo": 0.22, "incl": 36.0, "lado": -26.0, "fim_el": -24.0, "tras": 150.0, "volta": 0.5, "dur": 0.95}))
	for forte in [false, true]:
		# pesado: a batida no gongo, com o corpo todo e as duas mãos
		var g2 := _com(G1, {"solta": 1.0, "cabo": -0.12})
		_mov("badalo_gongo" + ("_forte" if forte else ""), {"acerto": 0.52, "segura": 0.32, "prox": 0.92, "volta": 0.86, "dur": 1.35, "anda": 0.0}, [
			[0.0, g2],
			[0.14, {"solta": 0.0, "tg": -30.0, "m": [-70.0, -20.0, 0.42], "a": [-90.0, 30.0]}],
			[0.32, {"q": [-0.1, -0.16, -0.08], "qg": -52.0, "tg": -92.0, "ti": 6.0, "tl": -8.0, "cg": 0.0, "m": [-134.0, -2.0, 0.5], "a": [-196.0, 18.0], "giro": 0.0, "salto": 0.0, "pe": [0.05, 0.12, 0.05, -10.0], "pd": [-0.14, -0.24, 0.0, -60.0]}],
			[0.44, {"qg": -8.0, "tg": -40.0, "m": [-78.0, -10.0, 0.56], "a": [-126.0, 8.0], "salto": 0.12 if forte else 0.0}],
			[0.52, {"q": [0.05, -0.24, 0.12], "qg": 34.0, "tg": 26.0, "ti": 18.0, "tl": 6.0, "m": [-8.0, -12.0, 0.64], "a": [0.0, -4.0], "salto": 0.0, "pe": [0.09, 0.34, 0.0, 12.0], "pd": [-0.1, -0.28, 0.1, 0.0]}],
			[0.58, {"tg": 34.0, "m": [2.0, -10.0, 0.64], "a": [12.0, -4.0]}],
			[0.7, {"tg": 22.0, "ti": 8.0, "m": [-14.0, -8.0, 0.56], "a": [-24.0, 10.0], "q": [0.03, -0.2, 0.06]}],
			[0.86, {"tg": 16.0, "m": [-22.0, -12.0, 0.52], "a": [-30.0, 18.0], "solta": 0.0}],
			[1.35, g2]])

	# maça da fonte morna: o oito da água, sem parar entre um golpe e outro
	_mov("fonte_onda", {"acerto": 0.19, "prox": 0.42, "volta": 0.43, "dur": 0.86}, _dir({"acerto": 0.19, "de": [-140.0, 24.0], "ate": [120.0, 24.0], "no": -20.0, "alto": 20.0, "baixo": 4.0, "corpo": 50.0, "desce": 0.14, "volta": 0.43, "dur": 0.86}))
	_mov("fonte_sobe", {"acerto": 0.19, "prox": 0.42, "volta": 0.43, "dur": 0.86}, [
		[0.0, _com(G1, {"tg": 44.0, "m": [50.0, 2.0, 0.46], "a": [116.0, 24.0]})],
		[0.1, {"q": [0.05, -0.2, 0.0], "qg": 22.0, "tg": 48.0, "ti": 22.0, "tl": 8.0, "m": [52.0, -52.0, 0.5], "a": [96.0, -44.0], "e": [0.26, -0.2, -0.1], "pe": [0.05, 0.12, 0.0, 20.0]}],
		[0.19, {"q": [0.0, -0.04, 0.07], "qg": -10.0, "tg": 0.0, "ti": 0.0, "m": [0.0, -4.0, 0.64], "a": [2.0, 8.0], "e": [0.2, -0.24, 0.1], "pd": [-0.04, 0.16, 0.0, -4.0]}],
		[0.26, {"tg": -26.0, "ti": -12.0, "m": [-22.0, 46.0, 0.62], "a": [-16.0, 74.0], "q": [-0.02, 0.0, 0.05]}],
		[0.36, {"tg": -36.0, "ti": -14.0, "tl": -6.0, "m": [-44.0, 66.0, 0.54], "a": [-40.0, 122.0], "e": [0.12, -0.16, 0.26]}],
		[0.86, G1]])
	_mov("fonte_cai", {"acerto": 0.25, "prox": 0.52, "volta": 0.5, "dur": 0.95}, _cima({"acerto": 0.25, "fundo": 0.24, "incl": 38.0, "lado": -16.0, "fim_el": -38.0, "tras": 166.0, "volta": 0.5, "dur": 0.95, "salto": 0.08}))
	for forte in [false, true]:
		# pesado: um giro da maça por cima e a batida que abre a nascente, a mão livre puxando a água para o alto
		_mov("fonte_jorro" + ("_forte" if forte else ""), {"acerto": 0.54, "segura": 0.32, "prox": 0.98, "volta": 0.94, "dur": 1.45, "anda": 0.0}, [
			[0.0, G1],
			[0.18, {"q": [0.0, -0.1, 0.0], "tg": -20.0, "m": [-40.0, 40.0, 0.46], "a": [-100.0, 40.0], "e": [0.1, -0.2, 0.3]}],
			[0.32, {"q": [0.0, 0.03, -0.08], "qg": -10.0, "tg": -20.0, "ti": -18.0, "ci": -8.0, "m": [-24.0, 74.0, 0.5], "a": [-20.0, 196.0], "e": [0.12, -0.1, 0.34], "salto": 0.0, "pe": [0.06, 0.12, 0.07, 6.0], "pd": [-0.08, -0.18, 0.0, -28.0]}],
			[0.45, {"m": [-14.0, 66.0, 0.54], "a": [-8.0, 158.0], "salto": 0.34 if forte else 0.1, "ti": -8.0, "q": [0.0, 0.0, 0.0]}],
			[0.54, {"q": [0.0, -0.4, 0.1], "qi": 16.0, "tg": 14.0, "ti": 46.0, "ci": 14.0, "m": [-4.0, -46.0, 0.62], "a": [0.0, -28.0], "e": [0.2, -0.3, 0.1], "salto": 0.0, "pe": [0.09, 0.3, 0.0, 10.0], "pd": [-0.1, -0.28, 0.1, -16.0]}],
			[0.68, {"q": [0.0, -0.42, 0.1], "ti": 44.0, "ci": -6.0, "e": [0.14, 0.02, 0.4]}],
			[0.82, {"q": [0.0, -0.38, 0.08], "ti": 32.0, "ci": -16.0, "e": [0.12, 0.42, 0.24], "tg": -6.0}],
			[0.94, {"ti": 28.0, "e": [0.13, 0.46, 0.2]}],
			[1.45, G1]])


# ------------------------------------------------------------------ cetro de brasa negra (bastão)

## Cajado, numa mão só: fica em pé ao lado do corpo e a ponta cai para a frente quando o dardo sai (tiro.gd). A mão
## esquerda puxa o ar para dentro do orbe e empurra junto. O corpo não anda: só o tronco e o peso trocam de pé.
static func _cajado() -> void:
	var gc := _com(G1, Hab.CAJADO)
	_mov("cajado_dir", {"acerto": 0.18, "prox": 0.42, "volta": 0.4, "dur": 0.86, "anda": 0.55, "eixo": Vector3(1, 0, 0)}, [
		[0.0, gc],
		[0.1, {"q": [-0.04, -0.07, -0.07], "qg": -24.0, "tg": -42.0, "ti": 0.0, "tl": -3.0, "m": [-88.0, 6.0, 0.42], "a": [-120.0, 72.0], "e": [-0.06, 0.02, 0.44], "pe": [0.03, 0.12, 0.0, 2.0], "pd": [-0.06, -0.18, 0.0, -40.0]}],
		[0.18, {"q": [0.02, -0.11, 0.08], "qg": 8.0, "tg": 16.0, "ti": 13.0, "tl": 2.0, "m": [-26.0, 4.0, 0.64], "a": [4.0, 28.0], "e": [0.3, -0.16, 0.0], "pe": [0.04, 0.24, 0.0, 0.0], "pd": [-0.05, -0.2, 0.06, -24.0]}],
		[0.23, {"tg": 20.0, "ti": 14.0, "m": [-22.0, 2.0, 0.66], "a": [6.0, 20.0]}],
		[0.4, {"q": [0.0, -0.07, 0.03], "tg": 4.0, "m": [-46.0, -8.0, 0.54], "a": [-8.0, 48.0], "e": [0.2, -0.26, 0.12]}],
		[0.86, gc]])
	_mov("cajado_esq", {"acerto": 0.18, "prox": 0.42, "volta": 0.4, "dur": 0.86, "anda": 0.55, "eixo": Vector3(1, 0, 0)}, [
		[0.0, gc],
		[0.1, {"q": [0.04, -0.07, -0.05], "qg": 18.0, "tg": 34.0, "ti": 2.0, "tl": 4.0, "m": [14.0, 8.0, 0.38], "a": [104.0, 66.0], "e": [0.2, -0.3, 0.1], "pe": [0.05, 0.14, 0.04, 16.0], "pd": [-0.05, -0.12, 0.0, -18.0]}],
		[0.18, {"q": [-0.02, -0.11, 0.08], "qg": -10.0, "tg": -14.0, "ti": 13.0, "tl": -2.0, "m": [-14.0, 6.0, 0.64], "a": [0.0, 28.0], "e": [0.02, -0.02, 0.48], "pe": [0.04, 0.22, 0.0, 0.0], "pd": [-0.05, -0.2, 0.05, -28.0]}],
		[0.23, {"tg": -20.0, "m": [-16.0, 3.0, 0.66], "a": [-2.0, 20.0]}],
		[0.4, {"q": [0.0, -0.07, 0.03], "tg": -14.0, "m": [-32.0, -6.0, 0.54], "a": [-8.0, 48.0], "e": [0.06, -0.16, 0.36]}],
		[0.86, gc]])
	# leque: a ponta varre da direita para a esquerda e larga três dardos no meio do caminho
	_mov("cajado_leque", {"acerto": 0.24, "prox": 0.54, "volta": 0.52, "dur": 1.0, "anda": 0.4}, [
		[0.0, gc],
		[0.13, {"q": [-0.05, -0.1, -0.08], "qg": -34.0, "tg": -62.0, "ti": 4.0, "tl": -6.0, "cg": 12.0, "m": [-112.0, 14.0, 0.48], "a": [-138.0, 38.0], "e": [-0.14, 0.02, 0.46], "pe": [0.05, 0.16, 0.0, 0.0], "pd": [-0.08, -0.22, 0.0, -48.0]}],
		[0.24, {"q": [0.02, -0.14, 0.08], "qg": 10.0, "tg": 8.0, "ti": 14.0, "tl": 2.0, "cg": 0.0, "m": [-24.0, 8.0, 0.66], "a": [-8.0, 24.0], "e": [0.32, -0.04, 0.12], "pe": [0.06, 0.28, 0.0, 4.0], "pd": [-0.07, -0.22, 0.06, -20.0]}],
		[0.31, {"qg": 24.0, "tg": 40.0, "m": [16.0, 4.0, 0.62], "a": [54.0, 22.0], "e": [0.42, -0.1, -0.12]}],
		[0.52, {"q": [0.02, -0.1, 0.04], "tg": 34.0, "m": [6.0, -4.0, 0.52], "a": [40.0, 44.0], "e": [0.36, -0.2, -0.06]}],
		[1.0, gc]])
	# orbe: o cajado sobe, a mão esquerda junta a energia na ponta, e os dois empurram. O pé do cajado, comprido, passa ao
	# lado do corpo
	for forte in [false, true]:
		_mov("cajado_orbe" + ("_forte" if forte else ""), {"acerto": 0.5, "segura": 0.32, "prox": 0.88, "volta": 0.82, "dur": 1.34, "anda": 0.0, "eixo": Vector3(1, 0, 0)}, [
			[0.0, gc],
			[0.16, {"q": [-0.02, -0.12, -0.05], "qg": -20.0, "tg": -34.0, "ti": 6.0, "m": [-52.0, 16.0, 0.46], "a": [-10.0, 88.0], "e": [-0.08, 0.12, 0.42], "salto": 0.0, "pe": [0.05, 0.14, 0.0, 2.0], "pd": [-0.08, -0.2, 0.0, -42.0]}],
			[0.32, {"q": [-0.05, -0.16, -0.11], "qg": -30.0, "tg": -54.0, "ti": -4.0, "tl": -5.0, "cg": 8.0, "m": [-74.0, 34.0, 0.46], "a": [-24.0, 78.0], "e": [-0.18, 0.3, 0.42]}],
			[0.42, {"q": [0.0, -0.06 if forte else -0.12, 0.0], "tg": -20.0, "qg": -6.0, "m": [-44.0, 34.0, 0.54], "a": [2.0, 70.0], "e": [0.0, 0.18, 0.48], "salto": 0.14 if forte else 0.03}],
			[0.5, {"q": [0.03, -0.2, 0.13], "qg": 10.0, "tg": 6.0, "ti": 20.0, "tl": 3.0, "cg": 0.0, "m": [-26.0, 6.0, 0.64], "a": [6.0, 14.0], "e": [0.16, 0.0, 0.5], "salto": 0.0, "pe": [0.06, 0.36, 0.0, 0.0], "pd": [-0.08, -0.28, 0.09, -18.0]}],
			[0.57, {"tg": 9.0, "ti": 22.0, "m": [-21.0, -1.0, 0.68], "a": [7.0, 11.0]}],
			[0.82, {"q": [0.02, -0.16, 0.09], "tg": 4.0, "ti": 14.0, "m": [-36.0, -8.0, 0.54], "a": [10.0, 26.0], "e": [0.24, -0.12, 0.32]}],
			[1.34, gc]])


static func _cetro() -> void:
	_mov("cetro_estocada", {"acerto": 0.17, "prox": 0.38, "volta": 0.38, "dur": 0.8, "eixo": Vector3(1, 0, 0)}, _estocada({"acerto": 0.17, "mira": 2.0, "alt": -6.0, "fundo": 0.1, "dur": 0.8}))
	_mov("cetro_varrida", {"acerto": 0.2, "prox": 0.42, "volta": 0.42, "dur": 0.88}, [
		[0.0, GL],
		[0.11, {"q": [-0.05, -0.08, -0.05], "qg": -32.0, "tg": -62.0, "ti": 2.0, "tl": -6.0, "m": [-108.0, 14.0, 0.44], "a": [-146.0, 40.0], "cabo": -0.26, "pe": [0.04, 0.12, 0.0, 2.0], "pd": [-0.06, -0.2, 0.0, -44.0]}],
		[0.155, {"tg": -32.0, "qg": -4.0, "m": [-74.0, 6.0, 0.52], "a": [-104.0, 26.0]}],
		[0.2, {"q": [0.02, -0.13, 0.06], "qg": 20.0, "tg": 14.0, "ti": 14.0, "m": [-16.0, -16.0, 0.6], "a": [-2.0, -4.0], "pe": [0.05, 0.24, 0.0, 6.0], "pd": [-0.07, -0.22, 0.05, -16.0]}],
		[0.27, {"tg": 50.0, "qg": 34.0, "m": [36.0, -24.0, 0.52], "a": [72.0, -18.0]}],
		[0.37, {"q": [0.04, -0.12, 0.04], "tg": 64.0, "m": [54.0, -26.0, 0.46], "a": [110.0, -22.0], "r": 0.0}]] + _volta_haste(0.42, 0.88))
	_mov("cetro_batida", {"acerto": 0.27, "prox": 0.52, "volta": 0.52, "dur": 1.0, "eixo": Vector3(1, 0, 0)}, [
		[0.0, GL],
		[0.14, {"q": [0.0, 0.04, -0.02], "qg": -6.0, "tg": -10.0, "ti": -8.0, "ci": 0.0, "m": [-16.0, 18.0, 0.46], "a": [2.0, 84.0], "cabo": -0.24, "salto": 0.0, "pe": [0.08, 0.1, 0.06, 10.0], "pd": [-0.1, -0.08, 0.04, -22.0]}],
		[0.2, {"m": [-14.0, 24.0, 0.46], "salto": 0.05}],
		[0.27, {"q": [0.0, -0.2, 0.04], "qi": 6.0, "tg": 0.0, "ti": 16.0, "ci": 8.0, "m": [-10.0, -32.0, 0.46], "a": [0.0, 86.0], "salto": 0.0, "pe": [0.14, 0.14, 0.0, 16.0], "pd": [-0.16, -0.08, 0.0, -24.0]}],
		[0.32, {"q": [0.0, -0.23, 0.04], "m": [-10.0, -36.0, 0.46]}],
		[0.52, {"q": [0.0, -0.18, 0.03], "ti": 12.0, "ci": 0.0}],
		[1.0, GL]])
	for forte in [false, true]:
		# pesado: a foice de sombra, um giro largo com o bastão estendido
		var tempos := {"acerto": 0.52, "segura": 0.32, "prox": 0.94, "volta": 0.88, "dur": 1.4, "anda": 0.0, "rastro": [0.4, 0.66]}
		var quadros := [
			[0.0, GL],
			[0.32, {"q": [-0.08, -0.18, -0.08], "qg": -46.0, "tg": -84.0, "ti": 10.0, "tl": -8.0, "cg": 6.0, "m": [-126.0, 30.0, 0.5], "a": [-190.0, 34.0], "cabo": -0.3, "giro": 0.0, "salto": 0.0, "pe": [0.05, 0.12, 0.0, -4.0], "pd": [-0.1, -0.24, 0.0, -54.0]}],
			[0.44, {"tg": -36.0, "qg": -6.0, "m": [-80.0, 14.0, 0.58], "a": [-118.0, 22.0], "giro": 0.0, "salto": 0.16 if forte else 0.0}],
			[0.52, {"q": [0.03, -0.26, 0.1], "qg": 26.0, "tg": 18.0, "ti": 22.0, "tl": 4.0, "m": [-14.0, -18.0, 0.66], "a": [-2.0, -8.0], "giro": 0.0, "salto": 0.0, "pe": [0.08, 0.32, 0.0, 8.0], "pd": [-0.1, -0.28, 0.08, -10.0]}],
			[0.6, {"tg": 58.0, "qg": 42.0, "m": [42.0, -26.0, 0.56], "a": [84.0, -20.0]}],
			[0.72, {"q": [0.05, -0.22, 0.06], "tg": 74.0, "ti": 14.0, "m": [62.0, -26.0, 0.48], "a": [124.0, -20.0]}],
			[0.88, {"tg": 70.0, "a": [126.0, -18.0], "r": 0.0}]] + _volta_haste(0.88, 1.4)
		var r := _volta_inteira(tempos, quadros, 0.32, 0.12, 360.0) if forte else [tempos, quadros]
		_mov("cetro_foice" + ("_forte" if forte else ""), r[0], r[1])


# ------------------------------------------------------------------ gestos que não são golpe

static func _gestos() -> void:
	# troca de arma: a mão sobe por cima do ombro direito, larga uma arma nas costas e volta com a outra
	_mov("troca_arma", {"acerto": 0.2, "prox": 0.36, "volta": 0.32, "dur": 0.56, "anda": 1.0}, [
		[0.0, _com(G1, {"solta": 1.0})],
		[0.11, {"q": [0.0, -0.05, -0.02], "tg": -16.0, "ti": 4.0, "tl": -4.0, "cg": -10.0, "m": [-100.0, 40.0, 0.42], "a": [-140.0, 74.0], "e": [0.12, -0.24, 0.2]}],
		[0.2, {"q": [0.0, -0.06, -0.03], "qg": -10.0, "tg": -30.0, "ti": 8.0, "tl": -8.0, "cg": -22.0, "ci": 6.0, "m": [-140.0, 50.0, 0.36], "a": [168.0, -58.0], "e": [0.14, -0.2, 0.26]}],
		[0.24, {"m": [-138.0, 54.0, 0.36], "a": [170.0, -50.0]}],
		[0.36, {"q": [0.0, -0.09, 0.02], "qg": 4.0, "tg": 8.0, "ti": 6.0, "tl": 0.0, "cg": 0.0, "ci": 0.0, "m": [-34.0, 6.0, 0.5], "a": [-10.0, 48.0], "e": [0.1, -0.26, 0.16]}],
		[0.56, _com(G1, {"solta": 1.0})]])
