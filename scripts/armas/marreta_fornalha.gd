## Marreta da Fornalha (fogo), a arma do Fundidor. O que é só dela é a FORJA: a cabeça é uma fornalha acesa, e cada pancada
## trata o chão como ferro na bigorna: chapa em brasa, chuva de fagulha amarela e a marca quadrada da batida.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
const VISUAL := {"puxa": ["acento", 0.3], "materia": "pedra",
	"corte": {"pontas": "chama", "dentes": 1.6, "grosso": 0.9, "fundo": 0.5, "corpo": 0.95, "lambe": 0.55, "riscos": Vector2(1.0, 0.16)}}
const CORTES := {"forja_tempera": {"some": 0.42, "lambe": 0.8}, "forja_bigorna": {"grosso": 1.1}, "forja_bigorna_forte": {"grosso": 1.25}}
## Ferro quente: as fagulhas da bigorna são mais amarelas que o fogo.
const FAGULHA := {"energia": Color(1.0, 0.72, 0.22), "nucleo": Color(1.0, 0.96, 0.74)}


static func movimentos(mov: Callable, g: Dictionary) -> void:
	var gm: Dictionary = g["gm"]
	# bate: sai de trás do ombro direito e desce atravessado, como o ferreiro na bigorna
	mov.call("forja_bate", {"acerto": 0.27, "prox": 0.55, "volta": 0.53, "dur": 1.0}, [
		[0.0, gm],
		[0.15, {"q": [-0.05, 0.0, -0.07], "qg": -24.0, "tg": -42.0, "ti": -12.0, "tl": -7.0, "cg": 6.0, "ci": -4.0, "m": [-76.0, 48.0, 0.43], "a": [-64.0, 152.0], "pe": [0.06, 0.14, 0.06, 4.0], "pd": [-0.08, -0.18, 0.0, -40.0]}],
		[0.21, {"qg": -4.0, "tg": -16.0, "ti": 4.0, "m": [-42.0, 38.0, 0.5], "a": [-30.0, 108.0]}],
		[0.27, {"q": [0.03, -0.26, 0.09], "qg": 14.0, "qi": 8.0, "tg": 16.0, "ti": 34.0, "tl": 4.0, "cg": 0.0, "ci": 9.0, "m": [-6.0, -28.0, 0.58], "a": [4.0, -18.0], "pe": [0.08, 0.28, 0.0, 8.0], "pd": [-0.09, -0.24, 0.06, -20.0]}],
		[0.33, {"q": [0.04, -0.29, 0.09], "tg": 28.0, "ti": 40.0, "m": [12.0, -46.0, 0.54], "a": [22.0, -36.0]}],
		[0.55, {"tg": 26.0, "ti": 33.0, "m": [14.0, -44.0, 0.52], "a": [26.0, -34.0]}],
		[1.0, gm]])
	# rebate: a cabeça ricocheteia do chão e sobe da esquerda, abrindo o peito
	mov.call("forja_rebate", {"acerto": 0.26, "prox": 0.55, "volta": 0.53, "dur": 1.0}, [
		[0.0, _com(gm, {"qg": 14.0, "tg": 26.0, "ti": 33.0, "m": [14.0, -44.0, 0.52], "a": [26.0, -34.0], "pe": [0.08, 0.28, 0.0, 8.0], "pd": [-0.09, -0.24, 0.0, -20.0]})],
		[0.13, {"q": [0.08, -0.26, 0.0], "qg": 36.0, "tg": 60.0, "ti": 28.0, "tl": 11.0, "cg": -8.0, "m": [58.0, -46.0, 0.45], "a": [128.0, -38.0], "pe": [0.09, 0.2, 0.0, 32.0], "pd": [-0.09, -0.14, 0.05, -4.0]}],
		[0.2, {"qg": 10.0, "tg": 24.0, "ti": 16.0, "m": [26.0, -42.0, 0.54], "a": [70.0, -30.0]}],
		[0.26, {"q": [-0.02, -0.08, 0.09], "qg": -10.0, "tg": -6.0, "ti": 3.0, "tl": -3.0, "cg": 0.0, "m": [-10.0, -4.0, 0.6], "a": [-3.0, 10.0], "pd": [-0.09, 0.16, 0.0, -6.0], "pe": [0.09, -0.12, 0.05, 24.0]}],
		[0.34, {"q": [-0.03, 0.02, 0.06], "tg": -36.0, "ti": -12.0, "ci": -6.0, "m": [-42.0, 42.0, 0.54], "a": [-48.0, 76.0]}],
		[0.44, {"tg": -46.0, "qg": -24.0, "m": [-58.0, 54.0, 0.48], "a": [-76.0, 116.0]}],
		[0.55, {"m": [-60.0, 55.0, 0.46], "a": [-82.0, 122.0]}],
		[1.0, gm]])
	# têmpera: aproveita a marreta no alto, dá a volta inteira com ela deitada e termina de joelho, com a cabeça no chão
	mov.call("forja_tempera", {"acerto": 0.42, "prox": 0.76, "volta": 0.72, "dur": 1.25, "rastro": [0.16, 0.46]}, [
		[0.0, _com(gm, {"qg": -24.0, "tg": -46.0, "ti": -12.0, "m": [-60.0, 55.0, 0.46], "a": [-82.0, 122.0], "giro": 0.0})],
		[0.13, {"q": [-0.05, -0.16, -0.05], "qg": -34.0, "tg": -64.0, "ti": 10.0, "m": [-112.0, -6.0, 0.44], "a": [-168.0, 10.0], "giro": 0.0, "salto": 0.0, "pe": [-0.12, 0.08, 0.0, 0.0], "pd": [-0.08, -0.14, 0.04, -36.0]}],
		[0.27, {"giro": 170.0, "q": [0.0, -0.06, 0.0], "qg": 6.0, "tg": 4.0, "ti": 12.0, "tl": 6.0, "m": [-28.0, -8.0, 0.6], "a": [-14.0, 4.0], "salto": 0.08, "pe": [-0.05, 0.05, 0.06, 0.0], "pd": [-0.08, 0.06, 0.1, -10.0]}],
		[0.35, {"giro": 300.0, "ti": -4.0, "m": [-24.0, 46.0, 0.54], "a": [-10.0, 96.0], "salto": 0.12}],
		[0.42, {"giro": 360.0, "q": [0.02, -0.4, 0.09], "qi": 12.0, "qg": 6.0, "tg": 8.0, "ti": 46.0, "tl": 0.0, "ci": 12.0, "m": [-4.0, -38.0, 0.58], "a": [2.0, -20.0], "salto": 0.0, "pe": [0.1, 0.34, 0.0, 10.0], "pd": [-0.1, -0.28, 0.1, -18.0]}],
		[0.48, {"q": [0.02, -0.46, 0.1], "ti": 54.0, "m": [-2.0, -56.0, 0.55], "a": [2.0, -30.0]}],
		[0.76, {"q": [0.02, -0.4, 0.09], "ti": 46.0, "ci": -2.0, "m": [-2.0, -56.0, 0.54], "a": [2.0, -28.0]}],
		[1.25, _com(gm, {"giro": 360.0})]])
	for forte in [false, true]:
		# bigorna: moinho inteiro. A marreta desce por trás das costas, sobe pelo lado e cai na vertical; a carregada pula junto
		mov.call("forja_bigorna" + ("_forte" if forte else ""), {"acerto": 0.58, "segura": 0.34, "prox": 1.02, "volta": 0.96, "dur": 1.5, "anda": 0.0}, [
			[0.0, gm],
			[0.14, {"q": [0.05, -0.2, 0.04], "qg": 22.0, "tg": 36.0, "ti": 26.0, "m": [24.0, -44.0, 0.5], "a": [40.0, -40.0], "pe": [0.07, 0.2, 0.0, 16.0], "pd": [-0.08, -0.16, 0.0, -16.0]}],
			[0.34, {"q": [-0.09, -0.2, -0.14], "qg": -46.0, "tg": -80.0, "ti": 8.0, "tl": -12.0, "cg": 14.0, "m": [-138.0, -26.0, 0.52], "a": [-176.0, -24.0], "salto": 0.0, "pe": [0.08, 0.16, 0.0, -4.0], "pd": [-0.12, -0.28, 0.0, -56.0]}],
			[0.44, {"q": [-0.02, 0.02, -0.04], "qg": -20.0, "tg": -34.0, "ti": -16.0, "tl": -4.0, "cg": 0.0, "ci": -8.0, "m": [-78.0, 52.0, 0.5], "a": [-120.0, 148.0], "salto": 0.4 if forte else 0.08, "pe": [0.08, 0.1, 0.12, 4.0]}],
			[0.51, {"q": [0.0, 0.0, 0.03], "tg": -8.0, "ti": -4.0, "m": [-26.0, 66.0, 0.52], "a": [-12.0, 132.0], "salto": 0.42 if forte else 0.06}],
			[0.58, {"q": [0.0, -0.46, 0.13], "qi": 20.0, "qg": 4.0, "tg": 6.0, "ti": 60.0, "ci": 16.0, "m": [-3.0, -40.0, 0.61], "a": [0.0, -14.0], "salto": 0.0, "pe": [0.11, 0.4, 0.0, 10.0], "pd": [-0.13, -0.34, 0.12, -14.0]}],
			[0.63, {"q": [0.0, -0.53, 0.14], "ti": 68.0, "m": [-2.0, -59.0, 0.56], "a": [0.0, -24.0]}],
			[0.96, {"q": [0.0, -0.47, 0.13], "ti": 58.0, "ci": -10.0, "m": [-2.0, -59.0, 0.55], "a": [0.0, -23.0]}],
			[1.5, gm]])


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	var quente := _com(g.pal, FAGULHA)
	match g.nome:
		"forja_bate":
			var o: Vector3 = g.cai(0.04)
			_chapa(g, o, 0.75, 0.9)
			_fagulhas(g, o, 0.8, quente, 16, g.frente)
		"forja_rebate":
			var topo: Vector3 = g.arma_no_acerto(0.02)[1]
			_fagulhas(g, topo, 0.6, quente, 12, g.frente * 0.6 - g.lado * 0.8 + CIMA)
			M.sulco(g.raiz, g.pe, g.frente, g.alcance * 0.72, -0.7, 0.55, 0.4, g.pal, {"abre": 0.09, "vida": 1.1, "abertura": 0.7, "brilho": 0.5})
			M.petalas(g.raiz, g.adiante(g.alcance * 0.62), 0.55, 1.25, g.pal, {"pontas": "chama", "petalas": 1.4, "boca": 0.4, "curva": 1.0, "sobe": 0.9, "pende": g.lado * -0.5, "dura": 0.4, "dupla": false, "arco": 0.5, "rumo": g.frente})
		"forja_tempera":
			var o: Vector3 = g.cai(0.05)
			_chapa(g, o, 0.95, 1.1)
			_fagulhas(g, o, 1.0, quente, 22, Vector3.ZERO)
			_roda_de_fogo(g, g.alcance * 0.94, 9, 0.75)
		_:
			var o: Vector3 = g.cai(0.05)
			var f: bool = g.forte()
			_chapa(g, o, 1.5 if f else 1.15, 1.7)
			_fagulhas(g, o, 1.6 if f else 1.2, quente, 34 if f else 24, Vector3.ZERO)
			G._impacto(g, o, 1.7 if f else 1.25, {"peso": 1.2 if f else 0.8, "lajes": false, "cratera": false, "faiscas": false, "petalas": {"pontas": "chama", "corpo": 0.95}, "poeira": {"cor": g.pal["fumaca"], "alfa": 0.4}})
			_roda_de_fogo(g, g.alcance * 0.92, 14 if f else 11, 1.15 if f else 0.9)
			if f:
				_roda_de_fogo(g, g.alcance * 0.55, 7, 0.8, 0.0)
				M.cratera(g.raiz, g.pe, g.alcance * 0.95, g.pal, {"abre": 0.2, "vida": 2.2, "abertura": 0.7, "brilho": 0.6})


## A marca da batida: placas que saltam em brasa e a rachadura por baixo.
static func _chapa(g, o: Vector3, raio: float, vida: float) -> void:
	var no := M.lajes(g.raiz, o, raio, g.pal, {"ergue": raio * 0.24, "inclina": 0.6, "vida": vida, "some": 0.45, "rumo": g.frente, "brilho": 0.9, "esfria": vida * 0.8})
	M.cratera(g.raiz, o, raio * 1.35, g.pal, {"abre": 0.08, "vida": vida * 1.2, "abertura": 0.8, "brilho": 0.7, "esfria": vida * 0.7})
	if no != null:
		C.luz(no, CIMA * 0.7, g.pal["energia"], 2.4, raio * 4.0, 0.28)
	K.aro(g.raiz, Transform3D(Basis.IDENTITY, o + CIMA * 0.12), raio * 0.3, raio * 1.5, g.pal, {"pontas": "chama", "largura": raio * 0.45, "some": 0.26, "lambe": 0.6})


## Fagulha de ferro batido: leque de riscos curtos e grãos que quicam ainda acesos.
static func _fagulhas(g, o: Vector3, raio: float, pal: Dictionary, qtd: int, dir: Vector3) -> void:
	M.faiscas(g.raiz, o + CIMA * 0.2, raio, pal, {"qtd": qtd, "dir": dir * 0.7, "alto": 0.9, "vel": 7.5, "vida": 0.6, "gravidade": 11.0})
	M.estilhacos(g.raiz, o + CIMA * 0.15, raio * 0.4, pal, {"qtd": int(qtd * 0.4), "tam": 0.07, "vel": 5.2, "dir": dir * 0.6, "vida": 1.0, "forma": "caco", "brilho": 1.4, "chao": g.pe.y})


## Línguas de fogo em pé, em volta de quem bate, a `raio` m: acendem em sequência, no sentido da marreta.
static func _roda_de_fogo(g, raio: float, qtd: int, alto: float, gira: float = 0.018) -> void:
	for i in qtd:
		var d: Vector3 = g.frente.rotated(CIMA, TAU * i / qtd)
		var q: Vector3 = g.no_chao(g.pe + d * raio)
		M.petalas(g.raiz, q, alto * 0.34, alto * randf_range(0.85, 1.2), g.pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.5, "curva": 0.95, "sobe": 0.95, "pende": d * alto * 0.4,
				"dura": 0.42, "dupla": false, "atraso": gira * i, "corpo": 0.95})


# ---------------------------------------------------------------- passiva

## Fornalha: quem levou a terceira pancada pega fogo.
static func _fornalha(e) -> void:
	load("res://scripts/vfx_habilidades.gd")._chama(e)
	var quente := _com(e.pal, FAGULHA)
	K.estrela(e.main, Vector3.ZERO, 0.8, quente, {"dura": 0.16, "giro": randf()}).global_position = e.pos + CIMA * 1.1
	M.faiscas(e.main, e.pos + CIMA * 1.0, 0.5, quente, {"qtd": 12, "vida": 0.5, "alto": 1.0})


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
