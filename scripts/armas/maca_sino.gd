## Maça-Sino (raio), a arma do Sineiro. O que é só dela é a NOTA: a cabeça é um sino pequeno, e quem apanha é o som. Cada
## toque abre anéis de bronze na altura em que bateu; o pesado repica três vezes e o chão inteiro treme em desenho.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
const PAL := {"nucleo": Color(1.0, 0.97, 0.86), "energia": Color(1.0, 0.7, 0.24), "borda": Color(0.36, 0.18, 0.05), "fumaca": Color(0.52, 0.44, 0.34),
	"acento": Color(1.0, 0.86, 0.52), "queimado": Color(0.09, 0.05, 0.02), "materia": "bronze"}
const VISUAL := {"pal": PAL, "corte": {"pontas": "onda", "dentes": 0.9, "grosso": 0.6, "fundo": 0.22, "corpo": 0.9, "dupla": 1.0}}
const CORTES := {"toque_repique": {"grosso": 0.75, "some": 0.45}, "toque_repique_forte": {"grosso": 0.85, "some": 0.5}}


static func movimentos(mov: Callable, g: Dictionary) -> void:
	var g1: Dictionary = g["g1"]
	var mv: GDScript = load("res://scripts/movimentos.gd")
	# o primeiro toque vem do alto do ombro e passa reto; o segundo volta subindo, de baixo da esquerda para o alto
	mov.call("toque_dir", {"acerto": 0.2, "prox": 0.43, "volta": 0.44, "dur": 0.88}, mv._dir({"acerto": 0.2, "de": [-104.0, 98.0], "ate": [84.0, 2.0], "no": 4.0, "alto": 50.0, "baixo": -6.0, "corpo": 42.0, "desce": 0.12,
			"volta": 0.44, "dur": 0.88}))
	mov.call("toque_esq", {"acerto": 0.2, "prox": 0.43, "volta": 0.44, "dur": 0.88}, mv._esq({"acerto": 0.2, "de": [118.0, -52.0], "ate": [-84.0, 84.0], "no": 6.0, "alto": -34.0, "fim": 48.0, "corpo": 46.0, "desce": 0.04,
			"volta": 0.44, "dur": 0.88}))
	mov.call("toque_alto", {"acerto": 0.3, "prox": 0.58, "volta": 0.56, "dur": 1.05}, mv._cima({"acerto": 0.3, "fundo": 0.3, "incl": 44.0, "lado": -8.0, "fim_el": -36.0, "tras": 184.0, "salto": 0.14,
			"volta": 0.56, "dur": 1.05}))
	for forte in [false, true]:
		# repique: a maça roda por cima da cabeça como o sino solto na torre e desce de uma vez; a mão esquerda puxa a corda
		mov.call("toque_repique" + ("_forte" if forte else ""), {"acerto": 0.6, "segura": 0.32, "prox": 1.02, "volta": 0.96, "dur": 1.48, "anda": 0.0, "rastro": [0.5, 0.65]}, [
			[0.0, g1],
			[0.16, {"q": [0.0, -0.12, 0.0], "tg": -26.0, "qg": -12.0, "ti": 8.0, "m": [-58.0, 26.0, 0.46], "a": [-70.0, 70.0], "e": [0.02, 0.12, 0.38]}],
			[0.32, {"q": [-0.02, 0.0, -0.05], "qg": -18.0, "tg": -34.0, "ti": -12.0, "tl": -4.0, "ci": -10.0, "m": [-44.0, 66.0, 0.52], "a": [-122.0, 44.0], "e": [-0.02, 0.46, 0.2], "salto": 0.0,
				"pe": [0.06, 0.12, 0.05, 6.0], "pd": [-0.08, -0.18, 0.0, -30.0]}],
			[0.42, {"q": [0.0, 0.02, -0.02], "tg": -6.0, "qg": -4.0, "m": [-20.0, 78.0, 0.54], "a": [40.0, 28.0], "e": [0.04, 0.2, 0.3], "salto": 0.14 if forte else 0.05}],
			[0.51, {"q": [0.0, 0.0, 0.02], "tg": -16.0, "ti": -8.0, "m": [-22.0, 72.0, 0.54], "a": [214.0, 54.0], "salto": 0.4 if forte else 0.09}],
			[0.6, {"q": [0.0, -0.42, 0.1], "qi": 16.0, "tg": 10.0, "qg": 4.0, "ti": 48.0, "tl": 0.0, "ci": 14.0, "m": [-4.0, -44.0, 0.62], "a": [360.0, -24.0], "e": [0.14, -0.44, 0.2], "salto": 0.0,
				"pe": [0.1, 0.32, 0.0, 10.0], "pd": [-0.11, -0.28, 0.1, -16.0]}],
			[0.66, {"q": [0.0, -0.46, 0.1], "ti": 52.0, "m": [-3.0, -48.0, 0.6]}],
			# o sino quica na mão: dois rebotes curtos, um por badalada
			[0.74, {"m": [-5.0, -40.0, 0.58], "a": [358.0, -8.0], "ti": 44.0}],
			[0.82, {"m": [-3.0, -47.0, 0.59], "a": [360.0, -22.0], "ti": 48.0}],
			[0.96, {"q": [0.0, -0.4, 0.08], "ti": 40.0, "ci": 0.0, "m": [-5.0, -42.0, 0.57], "a": [357.0, -12.0]}],
			[1.48, _com(g1, {"a": [346.0, 62.0]})]])


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	var boca: Vector3 = g.arma_no_acerto()[1]
	match g.nome:
		"toque_dir", "toque_esq":
			# o som sai da boca do sino para a frente: três anéis que andam e alargam
			var l: Array = []
			for i in 3:
				l.append({"pos": boca + g.frente * 0.15 * i, "eixo": g.frente + CIMA * (0.12 if g.nome == "toque_esq" else -0.05), "de": 0.16 + 0.05 * i, "ate": 0.7 + 0.28 * i, "vida": 0.3 + 0.05 * i, "atraso": 0.045 * i})
			M.aneis(g.raiz, l, g.pal, {"vel": 3.2, "cinta": 0.34, "corpo": 0.7, "cor": g.pal["acento"]})
			K.aro(g.raiz, K.de_frente(boca, g.frente), 0.15, 0.95, g.pal, {"pontas": "onda", "fundo": 0.18, "largura": 0.2, "some": 0.26, "dupla": 1.0})
			G._estrela_na_ponta(g, 0.75, 0.16)
			M.vibra(g.raiz, g.adiante(g.alcance * 0.6), 1.15, g.pal, {"dura": 0.5, "figura": 1 if g.nome == "toque_dir" else 3, "corpo": 0.6})
		"toque_alto":
			var o: Vector3 = g.cai(0.03)
			G._impacto(g, o, 0.95, {"peso": 0.5, "petalas": false, "lajes": false, "faiscas": {"qtd": 12}, "poeira": {"qtd": 7, "alfa": 0.45}})
			M.vibra(g.raiz, o, 2.1, g.pal, {"dura": 0.9, "figura": 4, "vel": 16.0})
			for i in 2:
				K.aro(g.raiz, Transform3D(Basis.IDENTITY, o + CIMA * (0.2 + 0.25 * i)), 0.25, 1.9 - 0.4 * i, g.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.3, "dupla": 1.0, "some": 0.36, "atraso": 0.06 * i})
			K.sino(g.raiz, _local(g.raiz, o), 1.0, g.pal, {"nasce": 0.05, "segura": 0.08, "some": 0.28, "corpo": 0.4})
		_:
			var f: bool = g.forte()
			var r: float = g.alcance
			var o: Vector3 = g.cai(0.03)
			G._impacto(g, o, 1.5 if f else 1.1, {"peso": 0.9 if f else 0.6, "petalas": false, "poeira": {"qtd": 10, "alfa": 0.45}})
			K.sino(g.raiz, _local(g.raiz, g.pe), 2.7 if f else 2.0, g.pal, {"nasce": 0.06, "segura": 0.3, "some": 0.4, "corpo": 0.34, "toques": 3, "balanca": 0.24})
			M.friso(g.raiz, g.pe, r, g.pal, {"vel": 15.0, "dura": 1.0, "letra": 0.3})
			# três badaladas, cada uma mais longe que a outra
			for i in 3:
				C.depois(g.raiz, 0.14 * i, func() -> void:
					var k: float = [0.62, 0.82, 1.0][i]
					K.aro(g.raiz, Transform3D(Basis.IDENTITY, g.pe + CIMA * (0.35 + 0.2 * i)), 0.5, r * k, g.pal, {"pontas": "onda", "fundo": 0.18, "largura": 0.4, "dupla": 1.0, "some": 0.4, "abaula": 0.15})
					M.vibra(g.raiz, g.pe, r * k, g.pal, {"dura": 0.55, "figura": 2 + 2 * i, "vel": 18.0, "corpo": 0.55}))
			if f:
				var l: Array = []
				for i in 7:
					var q: Vector3 = g.no_chao(g.pe + g.frente.rotated(CIMA, TAU * i / 7.0 + 0.2) * r * randf_range(0.65, 0.95))
					l.append([boca, q + CIMA * 0.1])
				K.raios(g.raiz, l, g.pal, {"dura": 0.26, "largo": 0.08, "galhos": 1, "intervalo": 0.025, "torto": 0.18})


# ---------------------------------------------------------------- passiva

## Ressonância: o sino toca sozinho em volta de quem bateu.
static func _ressonancia(e) -> void:
	K.sino(e.main, _local(e.main, e.pos), 2.3, e.pal, {"nasce": 0.08, "segura": 0.35, "some": 0.45, "corpo": 0.36, "toques": 2, "balanca": 0.3})
	for i in 2:
		K.aro(e.main, Transform3D(Basis.IDENTITY, e.pos + CIMA * (0.3 + 0.5 * i)), 0.5, e.raio * (1.0 - 0.15 * i), e.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.4, "dupla": 1.0, "some": 0.42, "atraso": 0.1 * i})
	M.vibra(e.main, e.pos, e.raio, e.pal, {"dura": 0.9, "figura": 5, "vel": 14.0})


## `pos` do mundo no espaço de `pai` (o main não sai da origem, mas a cena de teste pode).
static func _local(pai: Node, pos: Vector3) -> Vector3:
	return (pai as Node3D).to_local(pos) if pai is Node3D else pos


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
