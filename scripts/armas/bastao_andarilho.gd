## Bastão do Andarilho (água), a arma dele. O que é só dele é a NÉVOA DA ESTRADA: o bastão não corta, empurra o ar, e
## cada passada deixa um fio de neblina baixa que corre para onde ele apontou, com a luz morna do lampião no meio.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
const PAL := {"nucleo": Color(0.96, 1.0, 1.0), "energia": Color(0.5, 0.72, 0.95), "borda": Color(0.1, 0.18, 0.32), "fumaca": Color(0.66, 0.74, 0.84),
	"acento": Color(1.0, 0.78, 0.42), "queimado": Color(0.07, 0.1, 0.16), "materia": "pedra"}
const VISUAL := {"pal": PAL, "corte": {"pontas": "onda", "dentes": 1.3, "grosso": 0.7, "fundo": 0.4, "corpo": 0.85, "lambe": 0.35, "some": 0.4, "riscos": Vector2(0.7, 0.12)}}
const CORTES := {"estrada_gira": {"some": 0.46, "lambe": 0.6}, "estrada_vento": {"grosso": 0.95}, "estrada_vento_forte": {"grosso": 1.0, "some": 0.5}}
const PONTA := {"estrada_ponta": 0.34}
const NEVOA := Color(0.64, 0.72, 0.82)


static func movimentos(mov: Callable, g: Dictionary) -> void:
	var gl: Dictionary = g["gl"]
	var mv: GDScript = load("res://scripts/movimentos.gd")
	# varre: sai de baixo, da esquerda, e sobe para a direita, como quem afasta o mato do caminho
	mov.call("estrada_varre", {"acerto": 0.2, "prox": 0.42, "volta": 0.42, "dur": 0.86}, [
		[0.0, gl],
		[0.105, {"q": [0.05, -0.17, -0.02], "qg": 26.0, "tg": 52.0, "ti": 15.0, "tl": 8.0, "m": [66.0, -32.0, 0.42], "a": [122.0, -34.0], "cabo": -0.28, "pe": [0.06, 0.12, 0.0, 22.0], "pd": [-0.06, -0.14, 0.04, -14.0]}],
		[0.155, {"tg": 24.0, "m": [36.0, -30.0, 0.5], "a": [76.0, -28.0]}],
		[0.2, {"q": [-0.01, -0.07, 0.06], "qg": -12.0, "tg": -8.0, "ti": 10.0, "tl": -2.0, "m": [-14.0, -12.0, 0.6], "a": [-2.0, 0.0], "pd": [-0.07, 0.2, 0.0, -10.0], "pe": [0.07, -0.16, 0.05, 18.0]}],
		[0.27, {"tg": -42.0, "ti": 0.0, "m": [-62.0, 20.0, 0.6], "a": [-74.0, 34.0]}],
		[0.36, {"q": [-0.04, -0.02, 0.02], "qg": -32.0, "tg": -58.0, "ti": -6.0, "tl": -5.0, "m": [-88.0, 38.0, 0.52], "a": [-116.0, 58.0]}],
		[0.42, {"a": [-120.0, 60.0]}],
		[0.86, gl]])
	# gira: aproveita o balanço e dá a volta inteira pela direita, com o bastão aberto numa mão e a outra de contrapeso
	mov.call("estrada_gira", {"acerto": 0.32, "prox": 0.6, "volta": 0.58, "dur": 1.08, "rastro": [0.12, 0.44]}, [
		[0.0, _com(gl, {"tg": -58.0, "qg": -32.0, "m": [-88.0, 38.0, 0.52], "a": [-120.0, 60.0], "cabo": -0.28, "giro": 0.0})],
		[0.12, {"q": [0.0, -0.12, 0.0], "qg": -36.0, "tg": -60.0, "ti": 6.0, "tl": -4.0, "m": [-96.0, 10.0, 0.52], "a": [-128.0, 14.0], "solta": 1.0, "e": [0.3, -0.05, 0.3], "giro": -66.0,
			"pe": [-0.08, 0.04, 0.05, 0.0], "pd": [-0.04, -0.06, 0.0, -30.0]}],
		[0.22, {"giro": -226.0, "q": [0.0, -0.05, 0.0], "tg": -40.0, "qg": -18.0, "m": [-74.0, 0.0, 0.6], "a": [-92.0, 4.0], "e": [0.46, 0.0, 0.0], "pe": [-0.06, 0.0, 0.02, 0.0], "pd": [-0.05, 0.04, 0.09, -10.0]}],
		[0.32, {"giro": -360.0, "q": [-0.02, -0.21, 0.06], "tg": -4.0, "qg": -6.0, "ti": 14.0, "m": [-22.0, -14.0, 0.64], "a": [-4.0, -2.0], "e": [0.4, -0.12, -0.14], "pe": [0.08, 0.26, 0.0, 6.0], "pd": [-0.08, -0.22, 0.05, -24.0]}],
		[0.4, {"tg": -44.0, "qg": -26.0, "m": [-66.0, -2.0, 0.6], "a": [-74.0, 10.0], "e": [0.24, -0.16, 0.16]}],
		[0.48, {"tg": -56.0, "qg": -34.0, "m": [-90.0, 8.0, 0.54], "a": [-116.0, 20.0]}],
		[0.58, {"a": [-120.0, 24.0], "solta": 1.0}],
		[1.08, _com(gl, {"giro": -360.0})]])
	# ponta: agacha com o bastão recolhido na cintura e fura reto, na altura do peito, esticando as pernas
	mov.call("estrada_ponta", {"acerto": 0.23, "prox": 0.5, "volta": 0.48, "dur": 0.98, "eixo": Vector3(1, 0, 0)}, [
		[0.0, _com(gl, {"tg": -52.0, "qg": -28.0, "m": [-84.0, 2.0, 0.46], "a": [-70.0, 10.0]})],
		[0.13, {"q": [-0.05, -0.31, -0.1], "qg": -36.0, "tg": -60.0, "ti": 20.0, "tl": -4.0, "ci": -6.0, "m": [-112.0, -40.0, 0.46], "a": [8.0, 6.0], "cabo": 0.42, "pe": [0.04, 0.16, 0.0, 2.0], "pd": [-0.07, -0.24, 0.0, -48.0]}],
		[0.23, {"q": [0.03, 0.0, 0.13], "qg": 0.0, "tg": -14.0, "ti": -2.0, "tl": 3.0, "ci": 0.0, "m": [-34.0, 0.0, 0.58], "a": [6.0, 1.0], "cabo": 0.14, "pe": [0.05, 0.34, 0.0, 2.0], "pd": [-0.07, -0.24, 0.13, -20.0]}],
		[0.29, {"tg": -10.0, "m": [-32.0, 2.0, 0.6], "a": [6.0, 3.0]}],
		[0.48, {"q": [0.01, -0.08, 0.05], "tg": -28.0, "qg": -10.0, "ti": 6.0, "m": [-62.0, -10.0, 0.46], "a": [12.0, 18.0], "cabo": 0.27}],
		[0.98, gl]])
	for forte in [false, true]:
		# vento: uma remada. O bastão vai buscar o ar lá atrás, passa rente ao chão e joga tudo para a frente; o carregado
		# rema em volta de si
		var tempos := {"acerto": 0.54, "segura": 0.34, "prox": 0.96, "volta": 0.9, "dur": 1.42, "anda": 0.0, "rastro": [0.42, 0.68]}
		var quadros := [
			[0.0, gl],
			[0.16, {"q": [0.03, -0.1, 0.04], "tg": 8.0, "qg": 4.0, "ti": 14.0, "m": [-10.0, -6.0, 0.46], "a": [30.0, 50.0]}],
			[0.34, {"q": [-0.08, -0.27, -0.1], "qg": -44.0, "tg": -80.0, "ti": 12.0, "tl": -10.0, "cg": 8.0, "m": [-124.0, -30.0, 0.5], "a": [-164.0, -14.0], "cabo": -0.28, "giro": 0.0, "salto": 0.0,
				"pe": [0.05, 0.14, 0.0, -6.0], "pd": [-0.1, -0.26, 0.0, -56.0]}],
			[0.45, {"q": [-0.02, -0.22, 0.0], "qg": -10.0, "tg": -38.0, "ti": 18.0, "m": [-84.0, -42.0, 0.58], "a": [-110.0, -32.0], "giro": 0.0}],
			[0.54, {"q": [0.04, -0.1, 0.13], "qg": 20.0, "tg": 16.0, "ti": 6.0, "tl": 4.0, "cg": 0.0, "m": [-14.0, -8.0, 0.66], "a": [-2.0, 2.0], "giro": 0.0, "pe": [0.08, 0.36, 0.0, 6.0], "pd": [-0.1, -0.28, 0.1, -12.0]}],
			[0.62, {"tg": 34.0, "ti": -6.0, "m": [14.0, 28.0, 0.62], "a": [24.0, 42.0]}],
			[0.74, {"tg": 42.0, "ti": -8.0, "m": [26.0, 42.0, 0.56], "a": [44.0, 68.0]}],
			[0.9, {"tg": 38.0, "ti": -4.0, "a": [48.0, 72.0]}],
			[1.42, gl]]
		var r: Array = mv._volta_inteira(tempos, quadros, 0.34, 0.16, 360.0) if forte else [tempos, quadros]
		mov.call("estrada_vento" + ("_forte" if forte else ""), r[0], r[1])


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	match g.nome:
		"estrada_varre":
			_neblina(g, g.adiante(g.alcance * 0.5), 1.0, 7, g.frente * 0.7 - g.lado * 0.5)
			_fios(g, g.pe + CIMA * 0.35, g.frente, g.alcance * 0.95, 3, 0.55, -0.35)
		"estrada_gira":
			_rodamoinho(g, g.alcance * 0.95, 0.55, 5)
			_neblina(g, g.pe, g.alcance * 0.8, 12, Vector3.ZERO)
		"estrada_ponta":
			G._aro_de_ponta(g, 0.1, 0.7, {"pontas": "onda", "fundo": 0.3})
			_fios(g, g.pe + CIMA * 0.9, g.frente, g.alcance, 4, 0.3, 0.0)
			_neblina(g, g.adiante(1.0), 0.6, 5, g.frente)
			_lampejo(g)
		_:
			var f: bool = g.forte()
			if f:
				# a remada em volta levanta a neblina toda e ela rola para fora
				M.onda(g.raiz, g.pe, g.frente, 0.8, g.alcance * 1.05, PI, g.pal, {"altura": 1.35, "vel": 11.0, "cor": NEVOA, "macia": 1.0, "dentes": 0.35, "tomba": 0.8, "corpo": 0.7})
				_neblina(g, g.pe, g.alcance * 0.9, 18, Vector3.ZERO)
				_rodamoinho(g, g.alcance, 0.35, 6)
				C.depois(g.raiz, 0.1, func() -> void: _rodamoinho(g, g.alcance * 0.8, 1.5, 5))
			else:
				# a lufada: uma parede baixa de neblina que corre reto até o fim do golpe
				M.onda(g.raiz, g.pe, g.frente, 1.0, g.alcance * 1.04, 0.4, g.pal, {"altura": 1.3, "vel": 14.0, "cor": NEVOA, "macia": 1.0, "dentes": 0.35, "tomba": 0.75, "corpo": 0.75})
				for i in 4:
					C.depois(g.raiz, 0.07 * i, func() -> void: _neblina(g, g.adiante(1.2 + (g.alcance - 1.4) * i / 3.0), 0.65, 5, g.frente))
				_fios(g, g.pe + CIMA * 0.6, g.frente, g.alcance * 1.05, 6, 0.8, 0.0)
			_lampejo(g)


## Vento em roda: fios que saem dos pés, giram com o bastão e abrem até `raio`, subindo `alto` m.
static func _rodamoinho(g, raio: float, alto: float, n: int) -> void:
	var l: Array = []
	for i in n:
		l.append(K.helice(raio * randf_range(0.2, 0.4), raio * randf_range(0.85, 1.0), alto * randf_range(0.7, 1.1), -randf_range(0.5, 0.75), TAU * i / n + randf_range(-0.2, 0.2), 0.12))
	K.linhas(g.raiz, g.pe, l, g.pal, {"largo": 0.08, "risca": 0.28, "segura": 0.02, "some": 0.34, "rabo": 0.6, "gira": -0.4, "intervalo": 0.012})


## Neblina baixa que escorre pelo chão.
static func _neblina(g, o: Vector3, raio: float, qtd: int, anda: Vector3) -> void:
	var op := {"qtd": qtd, "cor": NEVOA, "alfa": 0.42, "tam": 0.85, "sobe": 0.22}
	if anda != Vector3.ZERO:
		op.merge({"rumo": anda, "arco": 0.9, "anda": raio * 1.5})
	M.poeira(g.raiz, o, raio, g.pal, op)


## Fios de vento que saem à frente, ondulando, cada um na sua altura. `dobra` joga a ponta para a direita (-) ou esquerda (+).
static func _fios(g, de: Vector3, dir: Vector3, longe: float, n: int, abre: float, dobra: float) -> void:
	var l: Array = []
	for i in n:
		var k := (float(i) / maxf(1.0, n - 1.0) - 0.5) * 2.0
		var fio: Array = []
		for j in 13:
			var u := j / 12.0
			fio.append(dir * longe * u + g.lado * (k * abre * (0.4 + 0.6 * u) + dobra * u * u + 0.12 * sin(u * 7.0 + i)) + CIMA * (0.25 * k * cos(i * 2.0) + 0.12 * sin(u * 5.0 + i * 2.0)))
		l.append(fio)
	K.linhas(g.raiz, de, l, g.pal, {"largo": 0.045, "risca": 0.2, "segura": 0.0, "some": 0.26, "rabo": 0.5, "intervalo": 0.018})


## A luz morna do lampião pisca na ponta do bastão.
static func _lampejo(g) -> void:
	var morna := _com(g.pal, {"energia": g.pal["acento"], "borda": Color(0.4, 0.2, 0.06)})
	K.estrela(g.raiz, Vector3.ZERO, 0.8, morna, {"dura": 0.2, "giro": randf()}).global_position = g.arma_no_acerto()[1]


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
