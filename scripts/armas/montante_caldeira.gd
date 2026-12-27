## Montante da Caldeira (fogo): espadão de duas mãos com um canal de lava no meio da lâmina. O que é só dele é a LAVA:
## o corte pinga, a queda abre uma poça e o ataque pesado racha o chão numa brecha acesa que cospe jorros em fila.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
const VISUAL := {"materia": "magma", "puxa": ["borda", 0.1], "corte": {"pontas": "onda", "dentes": 1.5, "grosso": 1.15, "fundo": 0.55, "corpo": 1.15, "cai": 0.45,
	"some": 0.4, "riscos": Vector2(0.8, 0.12), "lambe": 0.35}}
## A lava é grossa: menos branco no miolo e a crosta escura por fora.
const LAVA := {"liso": 1.0, "riscos": Vector2(1.4, 0.22), "pontas": "onda", "petalas": 1.0}
## Lava que sai do chão ainda líquida (a "magma" das peças é a crosta já fria).
const LIQUIDA := {"cor_a": Color(0.34, 0.045, 0.01), "cor_b": Color(0.95, 0.3, 0.05), "cor_c": Color(1.0, 0.72, 0.28)}


# ---------------------------------------------------------------- movimentos

static func movimentos(mov: Callable, g: Dictionary) -> void:
	# guarda: a lâmina em pé do lado direito, um pouco para trás, as duas mãos no cabo comprido
	var ge := _com(g["gm"], {"m": [-40.0, -30.0, 0.4], "a": [-62.0, 70.0], "cabo": -0.19, "tg": -26.0, "qg": -12.0})
	# varrida larga da direita: a lâmina fica para trás e chega por último, puxando o corpo
	mov.call("caldeira_dir", {"acerto": 0.25, "prox": 0.52, "volta": 0.5, "dur": 1.0}, [
		[0.0, ge],
		[0.13, {"q": [-0.08, -0.12, -0.08], "qg": -40.0, "tg": -72.0, "ti": 8.0, "tl": -9.0, "cg": 12.0, "m": [-120.0, -10.0, 0.46], "a": [-186.0, 8.0], "pe": [0.06, 0.18, 0.04, 0.0], "pd": [-0.1, -0.2, 0.0, -50.0]}],
		[0.19, {"q": [-0.02, -0.16, 0.02], "qg": -8.0, "tg": -38.0, "ti": 14.0, "m": [-82.0, -14.0, 0.53], "a": [-128.0, 0.0]}],
		[0.25, {"q": [0.06, -0.19, 0.09], "qg": 26.0, "tg": 18.0, "ti": 18.0, "tl": 6.0, "m": [-12.0, -18.0, 0.6], "a": [-6.0, -7.0], "pe": [0.08, 0.28, 0.0, 10.0], "pd": [-0.1, -0.24, 0.05, -18.0]}],
		[0.32, {"qg": 42.0, "tg": 60.0, "ti": 16.0, "m": [44.0, -12.0, 0.52], "a": [82.0, -4.0]}],
		[0.42, {"q": [0.08, -0.16, 0.05], "qg": 48.0, "tg": 78.0, "ti": 9.0, "tl": 9.0, "cg": -10.0, "m": [66.0, -6.0, 0.45], "a": [140.0, 2.0], "pd": [-0.1, -0.22, 0.1, 6.0]}],
		[0.52, {"tg": 76.0, "m": [66.0, -4.0, 0.44], "a": [150.0, 6.0]}],
		[1.0, ge]])
	# de volta, subindo: sai rente ao chão do lado esquerdo e termina no alto da direita, com o pé trocado
	mov.call("caldeira_esq", {"acerto": 0.25, "prox": 0.52, "volta": 0.5, "dur": 1.0}, [
		[0.0, _com(ge, {"qg": 44.0, "tg": 74.0, "m": [64.0, -8.0, 0.44], "a": [146.0, 2.0], "pe": [0.08, 0.24, 0.0, 14.0], "pd": [-0.1, -0.2, 0.06, 0.0]})],
		[0.12, {"q": [0.09, -0.2, -0.02], "qg": 48.0, "tg": 82.0, "ti": 18.0, "tl": 10.0, "cg": -10.0, "m": [84.0, -38.0, 0.46], "a": [158.0, -26.0], "pe": [0.1, 0.2, 0.0, 36.0], "pd": [-0.1, -0.1, 0.06, -4.0]}],
		[0.19, {"qg": 10.0, "tg": 40.0, "ti": 22.0, "m": [46.0, -44.0, 0.53], "a": [104.0, -30.0]}],
		[0.25, {"q": [-0.02, -0.17, 0.09], "qg": -22.0, "tg": -10.0, "ti": 12.0, "tl": -4.0, "m": [-12.0, -20.0, 0.62], "a": [0.0, -6.0], "pd": [-0.1, 0.24, 0.0, -8.0], "pe": [0.1, -0.18, 0.05, 26.0]}],
		[0.32, {"q": [-0.05, -0.08, 0.07], "qg": -38.0, "tg": -50.0, "ti": -2.0, "m": [-64.0, 22.0, 0.58], "a": [-66.0, 38.0]}],
		[0.42, {"q": [-0.07, -0.04, 0.02], "qg": -44.0, "tg": -70.0, "ti": -10.0, "tl": -9.0, "cg": 12.0, "m": [-84.0, 46.0, 0.5], "a": [-116.0, 74.0]}],
		[0.52, {"tg": -68.0, "m": [-84.0, 48.0, 0.49], "a": [-128.0, 82.0]}],
		[1.0, ge]])
	# a queda: a lâmina dá a volta pelas costas, o corpo salta com ela e o peso todo cai na frente
	mov.call("caldeira_queda", {"acerto": 0.38, "prox": 0.76, "volta": 0.72, "dur": 1.25, "crava": 0.12}, [
		[0.0, _com(ge, {"tg": -60.0, "m": [-82.0, 40.0, 0.48], "a": [-128.0, 80.0]})],
		[0.12, {"q": [0.0, -0.2, -0.02], "qg": -16.0, "tg": -34.0, "ti": 12.0, "tl": 0.0, "cg": 0.0, "m": [-46.0, 40.0, 0.42], "a": [-60.0, 132.0], "salto": 0.0, "pe": [0.08, 0.12, 0.0, 8.0], "pd": [-0.1, -0.16, 0.0, -30.0]}],
		[0.25, {"q": [0.0, 0.07, -0.04], "qi": -6.0, "qg": -8.0, "tg": -12.0, "ti": -24.0, "ci": -6.0, "m": [-10.0, 82.0, 0.5], "a": [-4.0, 206.0], "salto": 0.3, "pe": [0.07, 0.06, 0.24, 2.0], "pd": [-0.08, -0.26, 0.28, -16.0]}],
		[0.32, {"ti": -4.0, "m": [-7.0, 66.0, 0.55], "a": [-2.0, 158.0], "salto": 0.2, "q": [0.0, 0.03, 0.03]}],
		[0.38, {"q": [0.0, -0.36, 0.13], "qi": 18.0, "qg": 3.0, "tg": 5.0, "ti": 50.0, "ci": 14.0, "m": [-3.0, -34.0, 0.61], "a": [0.0, -15.0], "salto": 0.0, "pe": [0.1, 0.38, 0.0, 8.0], "pd": [-0.11, -0.32, 0.1, -18.0]}],
		[0.43, {"q": [0.0, -0.42, 0.14], "ti": 60.0, "m": [-2.0, -56.0, 0.57], "a": [0.0, -27.0]}],
		[0.72, {"q": [0.0, -0.38, 0.12], "ti": 54.0, "ci": -4.0, "m": [-2.0, -56.0, 0.55], "a": [0.0, -26.0]}],
		[1.25, ge]])
	for forte in [false, true]:
		# pesado: a lâmina roda em pé ao lado do corpo, para no alto das costas, desce cravando e a alavanca abre o chão
		mov.call("caldeira_brecha" + ("_forte" if forte else ""), {"acerto": 0.54, "segura": 0.34, "prox": 1.06, "volta": 1.0, "dur": 1.6, "anda": 0.0, "crava": 0.34}, [
			[0.0, ge],
			[0.1, {"q": [-0.03, -0.1, 0.02], "qg": -14.0, "tg": -26.0, "ti": 16.0, "m": [-36.0, -36.0, 0.5], "a": [-20.0, -10.0], "pe": [0.07, 0.14, 0.0, 6.0], "pd": [-0.09, -0.18, 0.0, -34.0]}],
			[0.2, {"q": [-0.06, -0.18, -0.06], "qg": -30.0, "tg": -52.0, "ti": 14.0, "tl": -10.0, "m": [-104.0, -50.0, 0.52], "a": [-172.0, -36.0]}],
			[0.34, {"q": [0.0, 0.05, -0.15], "qg": -12.0, "tg": -20.0, "ti": -28.0, "tl": 0.0, "ci": -8.0, "m": [-12.0, 80.0, 0.48], "a": [-10.0, 214.0], "salto": 0.0, "pe": [0.08, 0.2, 0.16, 4.0], "pd": [-0.11, -0.26, 0.0, -38.0]}],
			[0.45, {"q": [0.0, 0.04, 0.02], "ti": -14.0, "m": [-8.0, 70.0, 0.55], "a": [-3.0, 164.0], "salto": 0.46 if forte else 0.08, "pe": [0.09, 0.34, 0.2, 6.0]}],
			[0.54, {"q": [0.0, -0.44, 0.17], "qi": 22.0, "qg": 3.0, "tg": 5.0, "ti": 56.0, "ci": 16.0, "m": [-3.0, -38.0, 0.61], "a": [0.0, -30.0], "r": 0.0, "salto": 0.0, "pe": [0.11, 0.48, 0.0, 8.0], "pd": [-0.13, -0.4, 0.13, -12.0]}],
			[0.6, {"q": [0.0, -0.5, 0.18], "ti": 64.0, "m": [-2.0, -54.0, 0.57], "a": [0.0, -38.0]}],
			[0.74, {"q": [0.02, -0.46, 0.2], "ti": 58.0, "tl": 8.0, "tg": 12.0, "m": [2.0, -48.0, 0.58], "a": [3.0, -34.0], "r": 34.0}],
			[1.0, {"q": [0.02, -0.44, 0.17], "ti": 54.0, "tl": 6.0, "ci": -10.0, "m": [2.0, -48.0, 0.56], "a": [3.0, -34.0], "r": 30.0}],
			[1.6, _com(ge, {"r": 0.0})]])


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	match g.nome:
		"caldeira_dir", "caldeira_esq":
			# a beira da lâmina risca um sulco aceso e a lava que ela soltou cai em volta
			var s := -1.0 if g.nome == "caldeira_dir" else 1.0
			M.sulco(g.raiz, g.pe, g.frente, g.alcance * 0.86, 0.75 * -s, 0.75 * s, 0.42, g.pal, {"abre": 0.1, "vida": 1.3, "abertura": 0.7})
			_pingos(g.raiz, g.pe + g.frente * g.alcance * 0.7 + CIMA * 1.1, g.pal, 7, g.frente + g.lado * -s * 0.8)
		"caldeira_queda":
			var o: Vector3 = g.cai(0.05)
			G._impacto(g, o, 1.45, {"peso": 0.9, "lajes": true, "cratera": {"vida": 2.2}, "petalas": M._com(LAVA, {"corpo": 1.0, "curva": 1.2}), "rumo": g.frente * 0.3})
			_jorro(g.raiz, o + g.frente * 0.25, 0.2, 1.7, g.pal, 0.03)
			M.poca(g.raiz, o + g.frente * 0.2, 0.95, g.pal, M._com(LIQUIDA, {"vida": 2.4, "abre": 0.22, "seca": 0.9, "calor": 0.9}))
		_:
			var o: Vector3 = g.cai(0.05)
			G._impacto(g, o, 1.7 if g.forte() else 1.4, {"peso": 1.0, "lajes": true, "cratera": false, "petalas": M._com(LAVA, {"corpo": 1.0}), "rumo": g.frente * 0.5})
			if g.forte():
				for a in [-0.42, 0.42]:
					_brecha(g, o, g.frente.rotated(CIMA, a), g.alcance * 0.82, 0.85, 3, 0.05)
			_brecha(g, o, g.frente, g.alcance, 1.35 if g.forte() else 1.1, 5 if g.forte() else 4, 0.0)


## O chão se abre de `o` até o fim do golpe: a rachadura acesa, as beiradas que levantam e os jorros em fila, cada um maior.
static func _brecha(g, o: Vector3, rumo: Vector3, alcance: float, largo: float, n: int, atraso: float) -> void:
	var fim: Vector3 = g.no_chao(g.pe + rumo * alcance)
	var lado := CIMA.cross(rumo)
	M.fenda(g.raiz, o - rumo * 0.4, fim + rumo * 0.3, largo, g.pal, {"abre": 0.05 * n + 0.04, "vida": 2.6, "atraso": atraso, "brilho": 1.2, "abertura": 1.3})
	var placas: Array = []
	for i in n:
		var k := (i + 0.6) / n
		var q: Vector3 = g.no_chao(o.lerp(fim, k))
		var quando := atraso + 0.05 * i + 0.03
		_jorro(g.raiz, q, lerpf(0.13, 0.24, k), lerpf(1.1, 2.3, k) * (0.8 + 0.2 * largo), g.pal, quando)
		for s: float in [-1.0, 1.0]:
			var h := lerpf(0.3, 0.6, k) * randf_range(0.85, 1.2)
			placas.append({"pos": q + lado * s * largo * 0.42 + rumo * randf_range(-0.2, 0.2), "altura": h, "largura": h * 1.15, "pende": lado * s * randf_range(0.8, 1.2), "atraso": quando})
	M.espinhos(g.raiz, placas, g.pal, {"vida": 1.5, "brilho": 0.5, "esfria": 0.8})
	var raiz: Node = g.raiz
	var pal: Dictionary = g.pal
	C.depois(raiz, atraso + 0.05 * n, func() -> void:
		M.clarao(raiz, fim, largo * 1.5, pal, M._com(G.CHAO, {"luz": 2.5, "dura": 0.5}))
		_pingos(raiz, fim + CIMA * 0.5, pal, 9, rumo)
		M.poeira(raiz, fim, largo * 1.1, pal, {"qtd": 9, "arco": 1.8, "rumo": rumo}))


## Um jorro de lava: a coluna rasgada que sobe do chão, a crosta escura que ela levanta e os respingos.
static func _jorro(raiz: Node, pos: Vector3, raio: float, alto: float, pal: Dictionary, atraso: float) -> void:
	M.petalas(raiz, pos, raio * 2.6, alto, pal, M._com(LAVA, {"pontas": "chama", "boca": 0.4, "curva": 2.1, "sobe": 0.9, "abre": 0.1, "dura": 0.55, "corpo": 1.1,
			"brilho": 0.8, "dupla": false, "atraso": atraso, "torce": 0.5}))
	M.jato(raiz, pos, raio * 2.3, alto * 0.5, pal, {"cor": LIQUIDA["cor_b"], "escura": LIQUIDA["cor_a"], "calor": 1.0, "duplo": false, "dura": 0.6, "atraso": atraso})
	M.estilhacos(raiz, pos + CIMA * 0.3, 0.3, M._com(pal, {"materia_a": LIQUIDA["cor_a"], "materia_b": LIQUIDA["cor_b"]}), {"forma": "gota", "qtd": 5, "tam": 0.09,
			"vel": 3.0 + alto, "atraso": atraso + 0.05, "vida": 1.0})


## Gotas de lava que se soltam da lâmina e quicam no chão, com as faíscas delas.
static func _pingos(raiz: Node, pos: Vector3, pal: Dictionary, qtd: int, rumo: Vector3) -> void:
	M.estilhacos(raiz, pos, 0.4, M._com(pal, {"materia_a": LIQUIDA["cor_a"], "materia_b": LIQUIDA["cor_b"]}), {"forma": "gota", "qtd": qtd, "tam": 0.1, "vel": 3.2, "dir": rumo, "vida": 1.1, "alto": 0.6, "chao": pos.y - 1.1})
	M.faiscas(raiz, pos, 0.5, pal, {"qtd": qtd, "dir": rumo, "vida": 0.55})


# ---------------------------------------------------------------- passiva

## Caldeira: a lava transborda de quem levou o golpe, abre uma poça e respinga em roda.
static func _transborda(e) -> void:
	M.poca(e.main, e.pos, e.raio * 0.8, e.pal, M._com(LIQUIDA, {"vida": 2.0, "abre": 0.2, "seca": 0.8, "calor": 1.0}))
	M.petalas(e.main, e.pos, e.raio * 0.8, e.raio * 0.36, e.pal, M._com(LAVA, {"boca": 0.35, "curva": 1.0, "dura": 0.4, "corpo": 0.95, "brilho": 0.6, "dupla": false}))
	for i in 4:
		var a := TAU * (i + randf() * 0.5) / 4.0
		_jorro(e.main, e.pos + Vector3(cos(a), 0, sin(a)) * e.raio * 0.45, 0.12, randf_range(0.8, 1.2), e.pal, 0.02 + 0.03 * i)
	M.clarao(e.main, e.pos, e.raio * 0.9, e.pal, M._com(G.CHAO, {"luz": 2.0, "dura": 0.5}))


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
