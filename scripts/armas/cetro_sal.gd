## Cetro de Sal (gelo), a arma da Curandeira. O que é só dele é o SAL: não quebra nem corta, semeia. Cada golpe deixa cristais
## miúdos plantados no caminho, e o pesado abre uma flor de sal que fere por fora e brilha de cura por dentro.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
## Sal de verdade: branco rosado, com o verde da cura no acento.
const PAL := {"nucleo": Color(1.0, 0.98, 0.97), "energia": Color(0.95, 0.78, 0.84), "borda": Color(0.3, 0.17, 0.26), "fumaca": Color(0.86, 0.82, 0.84),
	"acento": Color(0.55, 0.95, 0.66), "queimado": Color(0.16, 0.12, 0.14), "materia": "gelo"}
const CURA := {"energia": Color(0.46, 0.92, 0.5), "borda": Color(0.06, 0.26, 0.11), "nucleo": Color(1.0, 1.0, 0.86)}
const PO := Color(0.78, 0.72, 0.76)
const VISUAL := {"pal": PAL, "corte": {"pontas": "agulha", "dentes": 1.4, "grosso": 0.62, "fundo": 0.55, "corpo": 0.9, "estica": 1.1}}
const CORTES := {"salina_semeia": {"grosso": 0.45, "corpo": 0.7}}


static func movimentos(mov: Callable, g: Dictionary) -> void:
	var g1: Dictionary = g["g1"]
	var mv: GDScript = load("res://scripts/movimentos.gd")
	mov.call("salina_dir", {"acerto": 0.18, "prox": 0.4, "volta": 0.4, "dur": 0.82}, mv._dir({"acerto": 0.18, "de": [-132.0, 74.0], "ate": [96.0, -20.0], "no": -8.0, "alto": 52.0, "baixo": -22.0, "corpo": 40.0, "desce": 0.07,
			"volta": 0.4, "dur": 0.82}))
	mov.call("salina_esq", {"acerto": 0.18, "prox": 0.4, "volta": 0.4, "dur": 0.82}, mv._esq({"acerto": 0.18, "de": [136.0, 22.0], "ate": [-98.0, 46.0], "no": 4.0, "alto": 16.0, "fim": 28.0, "corpo": 38.0, "desce": 0.05,
			"volta": 0.4, "dur": 0.82}))
	# semeia: o cetro bate no antebraço e a mão esquerda abre em leque, jogando o punhado de sal para a frente
	mov.call("salina_semeia", {"acerto": 0.27, "prox": 0.54, "volta": 0.52, "dur": 1.0}, [
		[0.0, _com(g1, {"tg": -32.0, "qg": -18.0, "m": [-80.0, 26.0, 0.52], "a": [-90.0, 46.0]})],
		[0.14, {"q": [0.04, -0.1, -0.09], "qg": 26.0, "tg": 44.0, "ti": 4.0, "tl": 5.0, "cg": -8.0, "m": [22.0, 18.0, 0.42], "a": [70.0, 82.0], "e": [-0.18, -0.16, 0.2], "pe": [0.04, 0.02, 0.0, 22.0], "pd": [-0.05, -0.18, 0.0, -14.0]}],
		[0.21, {"tg": 14.0, "m": [2.0, 20.0, 0.5], "a": [36.0, 62.0], "e": [0.02, -0.04, 0.42]}],
		[0.27, {"q": [-0.02, -0.16, 0.11], "qg": -14.0, "tg": -26.0, "ti": 18.0, "tl": -3.0, "cg": 0.0, "m": [-34.0, 10.0, 0.6], "a": [-10.0, 34.0], "e": [0.24, -0.02, 0.52], "pe": [0.05, 0.32, 0.0, 2.0], "pd": [-0.06, -0.2, 0.07, -26.0]}],
		[0.35, {"tg": -38.0, "qg": -22.0, "m": [-62.0, 6.0, 0.58], "a": [-40.0, 40.0], "e": [0.46, 0.02, 0.28]}],
		[0.54, {"q": [-0.02, -0.12, 0.08], "tg": -36.0, "ti": 12.0, "e": [0.46, -0.06, 0.18], "m": [-62.0, 0.0, 0.54]}],
		[1.0, g1]])
	for forte in [false, true]:
		# flor: ergue o cetro com as duas mãos, ele gira a cabeça para o céu e desce na vertical, plantado aos pés
		mov.call("salina_flor" + ("_forte" if forte else ""), {"acerto": 0.54, "segura": 0.34, "prox": 0.96, "volta": 0.92, "dur": 1.42, "anda": 0.0}, [
			[0.0, g1],
			[0.16, {"q": [0.0, -0.16, 0.0], "tg": 6.0, "qg": 0.0, "ti": 16.0, "ci": 10.0, "m": [-12.0, -28.0, 0.42], "a": [0.0, 78.0], "e": [-0.12, -0.3, 0.32], "pe": [0.05, 0.12, 0.0, 10.0], "pd": [-0.06, -0.14, 0.0, -20.0]}],
			[0.34, {"q": [0.0, 0.05, -0.05], "ti": -16.0, "tg": -6.0, "ci": -22.0, "m": [-16.0, 66.0, 0.56], "a": [-12.0, 96.0], "e": [-0.02, 0.46, 0.22], "salto": 0.0, "pe": [0.05, 0.1, 0.06, 6.0], "pd": [-0.06, -0.12, 0.05, -18.0]}],
			[0.45, {"ti": -10.0, "m": [-14.0, 62.0, 0.58], "a": [-8.0, 100.0], "e": [0.0, 0.44, 0.28], "salto": 0.3 if forte else 0.08}],
			[0.54, {"q": [0.0, -0.44, 0.08], "qi": 12.0, "ti": 36.0, "ci": 18.0, "m": [-12.0, -38.0, 0.54], "a": [2.0, -46.0], "e": [0.12, -0.42, 0.34], "salto": 0.0, "pe": [0.1, 0.28, 0.0, 14.0], "pd": [-0.12, -0.26, 0.12, -20.0]}],
			[0.6, {"q": [0.0, -0.48, 0.08], "ti": 40.0, "m": [-12.0, -42.0, 0.54], "e": [0.24, -0.4, 0.3]}],
			[0.76, {"q": [0.0, -0.46, 0.07], "ti": 26.0, "ci": -10.0, "e": [0.46, -0.1, 0.16]}],
			[0.92, {"q": [0.0, -0.4, 0.06], "ti": 22.0, "ci": -16.0, "e": [0.48, 0.02, 0.1]}],
			[1.42, g1]])


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	match g.nome:
		"salina_dir", "salina_esq":
			var s := -1.0 if g.nome == "salina_dir" else 1.0
			_semeia(g, g.alcance * 0.78, 0.8 * -s, 0.8 * s, 7, 0.42)
			M.poeira(g.raiz, g.adiante(g.alcance * 0.5), 0.8, g.pal, {"qtd": 5, "cor": PO, "alfa": 0.35, "tam": 0.5, "arco": 1.2, "rumo": g.frente})
		"salina_semeia":
			var mao: Vector3 = g.pe + CIMA * 1.25 + g.frente * 0.55 + g.lado * 0.2
			M.estilhacos(g.raiz, mao, 0.3, g.pal, {"forma": "cristal", "qtd": 16, "tam": 0.09, "vel": 6.4, "dir": g.frente * 2.2, "alto": 0.5, "vida": 1.0, "chao": g.pe.y})
			M.poeira(g.raiz, g.adiante(0.9), g.alcance * 0.5, g.pal, {"qtd": 10, "cor": PO, "alfa": 0.5, "tam": 0.6, "arco": 0.95, "rumo": g.frente, "anda": g.alcance * 0.6, "sobe": 0.4})
			C.depois(g.raiz, 0.08, func() -> void: _semeia(g, g.alcance * 0.62, -0.95, 0.95, 8, 0.5))
			C.depois(g.raiz, 0.13, func() -> void: _semeia(g, g.alcance * 0.9, -0.9, 0.9, 10, 0.62))
		_:
			var o: Vector3 = g.pe
			var f: bool = g.forte()
			var r: float = g.alcance
			M.flor(g.raiz, o, r * 0.9, g.pal, {"qtd": 20 if f else 14, "altura": 1.5 if f else 1.05, "pende": 0.95, "vazio": 0.62, "aneis": 2, "onda": 0.16, "centro": false, "forma": "cristal", "vida": 1.0, "some": 0.5, "brilho": 0.7})
			var verde := _com(g.pal, CURA)
			K.circulo(g.raiz, o, r * 0.55, "sal", verde, {"abre": 0.2, "segura": 0.45, "some": 0.45})
			M.clarao(g.raiz, o, minf(r * 0.7, 3.0), g.pal, G.CHAO)
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, o + CIMA * 0.15), 0.4, r, g.pal, {"pontas": "agulha", "largura": r * 0.32, "dentes": 1.6, "some": 0.34})
			K.gotas(g.raiz, o, r * 0.5, 2.2, verde, {"qtd": 26 if f else 18, "sobe": true, "dura": 0.7, "queda": 0.6, "comprida": 0.4})
			M.poeira(g.raiz, o, r * 0.8, g.pal, {"qtd": 12, "cor": PO, "alfa": 0.42, "tam": 0.8})


## Cristais que brotam no arco do golpe, na ordem em que o cetro passa.
static func _semeia(g, raio: float, de: float, ate: float, qtd: int, alto: float) -> void:
	var l: Array = []
	for i in qtd:
		var k := float(i) / (qtd - 1)
		var d: Vector3 = g.frente.rotated(CIMA, -lerpf(de, ate, k) + randf_range(-0.05, 0.05))
		var h := alto * randf_range(0.6, 1.25)
		l.append({"pos": g.no_chao(g.pe + d * raio * randf_range(0.9, 1.08)), "altura": h, "largura": h * 0.4, "pende": d * randf_range(0.2, 0.7), "atraso": 0.012 * i})
	M.espinhos(g.raiz, l, g.pal, {"forma": "cristal", "vida": 0.5, "some": 0.4, "sobe": 0.07, "fim": "esfarela", "sombra": false})


# ---------------------------------------------------------------- passiva

## Sal que cura: em cada um que ficou melhor, um anel de sal que sobe e vira luz verde.
static func _sal_que_cura(e) -> void:
	var verde := _com(e.pal, CURA)
	for q: Vector3 in e.extra[0]:
		K.aro(e.main, Transform3D(Basis.IDENTITY, q + CIMA * 0.15), 1.1, 0.5, e.pal, {"pontas": "agulha", "largura": 0.3, "some": 0.3})
		K.linhas(e.main, q, [K.helice(0.65, 0.3, 1.9, 1.1), K.helice(0.65, 0.3, 1.9, 1.1, PI)], verde, {"largo": 0.045, "risca": 0.35, "segura": 0.1, "some": 0.3, "rabo": 0.5})
		K.gotas(e.main, q, 0.6, 1.9, verde, {"qtd": 10, "sobe": true, "dura": 0.5, "queda": 0.5, "comprida": 0.3})


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
