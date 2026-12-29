## Funda do Batedor (terra), a arma dele. O que é só dela é a PEDRA: roda na tira de couro, sai zunindo e lasca onde bate.
## Cada golpe gira a funda de um jeito (ao lado do corpo, por cima da cabeça, arremesso inteiro), e o pesado solta um
## pedregulho que estoura. O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const VfxTiro = preload("res://scripts/vfx_tiro.gd")

const CIMA := Vector3.UP
const PAL := {"nucleo": Color(1.0, 0.97, 0.88), "energia": Color(0.92, 0.72, 0.4), "borda": Color(0.28, 0.18, 0.09), "fumaca": Color(0.62, 0.55, 0.44),
	"acento": Color(1.0, 0.86, 0.5), "queimado": Color(0.09, 0.07, 0.05), "materia": "pedra"}
const VISUAL := {"pal": PAL, "corte": {"pontas": "lasca", "grosso": 0.5, "some": 0.24}}
const ATIRA := true
## A pedra da funda: cinza do rio, um tom acima do chão, para se ver voando.
const SEIXO := {"materia_a": Color(0.2, 0.18, 0.16), "materia_b": Color(0.62, 0.56, 0.48)}


# ---------------------------------------------------------------- movimentos

## A bolsa da funda é a ponta da arma: "a" acima de 90 passa por cima e por trás, e os giros somam 360.
static func movimentos(mov: Callable, g: Dictionary) -> void:
	var g1: Dictionary = g["g1"]
	var volta := _com(g1, {"a": [-14.0, 422.0]})
	# ao lado: a funda roda em pé, por trás do quadril, e solta de baixo para cima
	mov.call("pedra_lado", {"acerto": 0.25, "prox": 0.48, "volta": 0.46, "dur": 0.9, "eixo": Vector3.RIGHT}, [
		[0.0, g1],
		[0.08, {"q": [-0.03, -0.06, -0.04], "qg": -18.0, "tg": -34.0, "ti": 0.0, "tl": -4.0, "m": [-74.0, 2.0, 0.5], "a": [-10.0, 146.0], "e": [0.02, -0.08, 0.42], "pe": [0.03, 0.14, 0.0, 2.0], "pd": [-0.05, -0.16, 0.0, -34.0]}],
		[0.15, {"tg": -30.0, "m": [-88.0, -26.0, 0.54], "a": [-8.0, 232.0]}],
		[0.205, {"tg": -8.0, "qg": -4.0, "m": [-52.0, -48.0, 0.58], "a": [-4.0, 300.0]}],
		[0.25, {"q": [0.02, -0.11, 0.08], "qg": 10.0, "tg": 12.0, "ti": 10.0, "tl": 0.0, "m": [-16.0, -16.0, 0.66], "a": [0.0, 362.0], "e": [0.2, -0.26, 0.0], "pe": [0.04, 0.24, 0.0, 2.0], "pd": [-0.05, -0.18, 0.06, -20.0]}],
		[0.31, {"tg": 22.0, "ti": 4.0, "m": [-2.0, 14.0, 0.66], "a": [2.0, 402.0]}],
		[0.46, {"tg": 16.0, "m": [-14.0, 18.0, 0.56], "a": [-2.0, 418.0]}],
		[0.9, volta]])
	# por cima: um laço deitado sobre a cabeça, e a mão desce apontando
	mov.call("pedra_cima", {"acerto": 0.26, "prox": 0.48, "volta": 0.46, "dur": 0.9, "eixo": Vector3.RIGHT}, [
		[0.0, _com(g1, {"tg": 14.0, "m": [-14.0, 18.0, 0.54], "a": [-2.0, 58.0]})],
		[0.08, {"q": [0.0, -0.02, -0.03], "tg": -10.0, "qg": -6.0, "ti": -5.0, "ci": -4.0, "m": [-34.0, 70.0, 0.54], "a": [66.0, 24.0], "e": [0.12, -0.02, 0.38], "pe": [0.03, 0.12, 0.0, 6.0], "pd": [-0.05, -0.14, 0.04, -28.0]}],
		[0.14, {"tg": -26.0, "qg": -14.0, "m": [-52.0, 72.0, 0.54], "a": [176.0, 18.0]}],
		[0.2, {"tg": -14.0, "m": [-44.0, 66.0, 0.58], "a": [276.0, 16.0]}],
		[0.26, {"q": [0.02, -0.1, 0.09], "qg": 12.0, "tg": 14.0, "ti": 16.0, "ci": 2.0, "m": [-12.0, 22.0, 0.68], "a": [360.0, 6.0], "e": [0.26, -0.22, -0.06], "pe": [0.04, 0.26, 0.0, 2.0], "pd": [-0.05, -0.2, 0.07, -18.0]}],
		[0.33, {"tg": 34.0, "qg": 22.0, "ti": 20.0, "m": [22.0, -8.0, 0.58], "a": [406.0, -24.0]}],
		[0.46, {"tg": 32.0, "m": [26.0, -18.0, 0.5], "a": [414.0, -16.0]}],
		[0.9, _com(g1, {"a": [346.0, 62.0]})]])
	# duas pedras: arremesso de corpo inteiro, com um passo no ar
	mov.call("pedra_dupla", {"acerto": 0.35, "prox": 0.64, "volta": 0.62, "dur": 1.12, "eixo": Vector3.RIGHT}, [
		[0.0, _com(g1, {"tg": 30.0, "m": [24.0, -16.0, 0.5], "a": [20.0, 10.0]})],
		[0.16, {"q": [-0.05, -0.03, -0.1], "qg": -36.0, "tg": -62.0, "ti": -10.0, "tl": -9.0, "ci": -4.0, "m": [-112.0, 28.0, 0.52], "a": [-24.0, 168.0], "e": [0.0, 0.1, 0.48], "salto": 0.0, "pe": [0.04, 0.2, 0.14, 0.0], "pd": [-0.07, -0.22, 0.0, -48.0]}],
		[0.26, {"tg": -54.0, "m": [-98.0, 44.0, 0.52], "a": [-16.0, 208.0], "salto": 0.05}],
		[0.35, {"q": [0.03, -0.17, 0.13], "qg": 22.0, "tg": 24.0, "ti": 26.0, "tl": 4.0, "m": [-8.0, 16.0, 0.7], "a": [0.0, 8.0], "e": [0.24, -0.3, -0.12], "salto": 0.0, "pe": [0.06, 0.42, 0.0, 4.0], "pd": [-0.07, -0.24, 0.1, -10.0]}],
		[0.42, {"tg": 46.0, "ti": 36.0, "m": [24.0, -26.0, 0.6], "a": [26.0, -52.0]}],
		[0.62, {"q": [0.03, -0.14, 0.09], "tg": 38.0, "ti": 26.0, "m": [26.0, -34.0, 0.5], "a": [28.0, -40.0]}],
		[1.12, g1]])
	for forte in [false, true]:
		# rochedo: a funda pesa. Ele a deixa pendurada atrás, dá o giro com o corpo todo e o pedregulho sai por cima
		mov.call("pedra_rochedo" + ("_forte" if forte else ""), {"acerto": 0.58, "segura": 0.36, "prox": 0.98, "volta": 0.92, "dur": 1.42, "anda": 0.0, "eixo": Vector3.RIGHT}, [
			[0.0, g1],
			[0.18, {"q": [0.0, -0.16, 0.0], "tg": -20.0, "qg": -10.0, "ti": 10.0, "m": [-60.0, 4.0, 0.46], "a": [-10.0, 130.0], "e": [0.0, -0.1, 0.42]}],
			[0.36, {"q": [-0.06, -0.24, -0.14], "qg": -44.0, "tg": -76.0, "ti": -6.0, "tl": -12.0, "cg": 8.0, "m": [-126.0, -14.0, 0.56], "a": [-14.0, 214.0], "e": [0.02, 0.12, 0.52], "salto": 0.0,
				"pe": [0.05, 0.24, 0.06, 0.0], "pd": [-0.1, -0.26, 0.0, -58.0]}],
			[0.47, {"q": [-0.02, -0.04, -0.02], "qg": -14.0, "tg": -36.0, "ti": -12.0, "m": [-86.0, 48.0, 0.6], "a": [-8.0, 168.0], "e": [0.12, 0.1, 0.42], "salto": 0.36 if forte else 0.04}],
			[0.53, {"tg": -8.0, "m": [-40.0, 54.0, 0.68], "a": [-4.0, 104.0], "salto": 0.3 if forte else 0.02}],
			[0.58, {"q": [0.03, -0.3, 0.16], "qg": 24.0, "qi": 10.0, "tg": 22.0, "ti": 34.0, "tl": 4.0, "cg": 0.0, "m": [-8.0, 18.0, 0.72], "a": [0.0, 18.0], "e": [0.26, -0.3, -0.16], "salto": 0.0,
				"pe": [0.08, 0.44, 0.0, 6.0], "pd": [-0.1, -0.3, 0.12, -10.0]}],
			[0.65, {"tg": 44.0, "ti": 46.0, "m": [18.0, -26.0, 0.62], "a": [14.0, -52.0]}],
			[0.92, {"q": [0.02, -0.26, 0.12], "tg": 38.0, "ti": 36.0, "m": [22.0, -34.0, 0.52], "a": [20.0, -44.0]}],
			[1.42, g1]])


# ---------------------------------------------------------------- a pedra

## A pedra sai da bolsa, na ponta da funda.
static func saida(p) -> Vector3:
	var frente: Vector3 = p.facing
	var alto := 1.35
	if p.corpo.punho != null and p.corpo.punho.is_inside_tree():
		alto = clampf((p.corpo.punho as Node3D).global_position.y - p.global_position.y, 0.9, 1.9)
	return p.global_position + CIMA * alto + frente * 0.9


static func voo(t, pal: Dictionary) -> void:
	var grande: bool = String(t.nome).begins_with("pedra_rochedo")
	var forte: bool = String(t.nome).ends_with("_forte")
	var tam := (0.95 if forte else 0.68) if grande else 0.24
	var pedra := M.solta(t, "pedregulho" if grande else "caco_1", tam, _com(pal, SEIXO), {"calor": 0.25 if grande else 0.0})
	var eixo := Vector3(1.0, randf_range(-0.3, 0.3), 0.0).normalized()
	var de := pedra.basis
	pedra.create_tween().set_loops().tween_method(func(a: float) -> void: pedra.basis = Basis(eixo, -a) * de, 0.0, TAU, 0.32 if grande else 0.16)
	# o assobio: uma fita fina atrás dela
	for x: float in [tam * 0.32, -tam * 0.32]:
		_rabo(t, Vector3(x, 0, 0), pal, 0.16 if grande else 0.1)
		if grande:
			_rabo(t, Vector3(0, x, 0), pal, 0.16)
	var o: Vector3 = t.global_position
	# o couro estala: dois riscos curtos em volta da boca, no rumo do tiro
	K.aro(t.main, K.de_frente(o, t.dir), 0.12, 0.85 if grande else 0.48, pal, {"pontas": "lasca", "largura": 0.26 if grande else 0.16, "some": 0.18})
	if not grande:
		return
	M.poeira(t.main, t._de, 0.9, pal, {"qtd": 8, "alfa": 0.45, "rumo": -t.dir, "arco": 1.2, "sobe": 0.4})
	if not C.baixa():
		var p := C.emissor(t, "brasa", false, 1.0, C.n(16), 0.5)
		p.name = "Fagulhas"  # vfx_tiro.fim solta e apaga
		p.mesh = M.tufo(tam * 0.9)
		p.one_shot = false
		p.explosiveness = 0.0
		p.local_coords = false
		p.initial_velocity_max = 0.5
		p.gravity = Vector3(0, -0.6, 0)
		p.scale_amount_curve = C.curva(0.5, 1.3)
		p.color_ramp = C.rampa(0.5, true)
		p.color_initial_ramp = C.sorteio([Color(pal["fumaca"], 0.5), Color(M.cor_chao(t.main, o).lightened(0.15), 0.5)], [0.5, 0.5])
		p.emitting = true


static func chegou(t, alvo, pal: Dictionary) -> void:
	var o: Vector3 = t.global_position
	var pedra := _com(pal, SEIXO)
	if alvo == null:
		# acabou o embalo: ela cai, quica e para
		M.projetil(t.main, o, _chao(t, o + t.dir * 0.9), 0.22, pedra, {"forma": "caco_1", "tam": 0.24, "arco": 0.0, "trilha": false, "calor": 0.0, "fica": 0.35})
		return
	VfxTiro.som("terra", o)
	K.estrela(t.main, Vector3.ZERO, 0.6, pal, {"dura": 0.12, "giro": randf() * PI}).global_position = o
	K.aro(t.main, K.de_frente(o, t.dir), 0.1, 0.62, pal, {"pontas": "lasca", "largura": 0.28, "some": 0.2, "abaula": 0.2})
	M.estilhacos(t.main, o, 0.22, pedra, {"qtd": 8, "tam": 0.075, "vel": 4.4, "dir": -t.dir * 0.9, "vida": 0.8, "forma": "caco", "chao": o.y - 1.0})
	M.poeira(t.main, _chao(t, o), 0.4, pal, {"qtd": 4, "alfa": 0.4, "sobe": 0.9, "tam": 0.4})


## O pedregulho bate: racha o chão, abre em lascas e deixa pedaços rolando.
static func estouro(t, centro: Vector3, r: float, pal: Dictionary) -> void:
	var grande := r > 2.4
	var pedra := _com(pal, SEIXO)
	VfxTiro.som("terra", centro, 4.0)
	M.impacto(t.main, centro, r * 0.8, pal, {"peso": 1.0 if grande else 0.6, "clarao": G.CHAO, "lajes": {"vida": 1.4}, "petalas": {"pontas": "lasca", "corpo": 0.95}, "cratera": {"vida": 1.8, "brilho": 0.5},
			"poeira": {"qtd": 14, "alfa": 0.55}, "rumo": t.dir * 0.3})
	M.estilhacos(t.main, centro + CIMA * 0.3, r * 0.3, pedra, {"qtd": 18 if grande else 12, "tam": 0.2 if grande else 0.15, "vel": 6.5, "vida": 1.5, "forma": "caco", "dir": t.dir * 0.4})
	K.aro(t.main, Transform3D(Basis.IDENTITY, centro + CIMA * 0.18), 0.3, r, pal, {"pontas": "lasca", "largura": r * 0.32, "dentes": 1.3, "some": 0.3})
	if C.baixa():
		return
	var l: Array = []
	for i in (4 if grande else 3):
		var d: Vector3 = t.dir.rotated(CIMA, randf_range(-1.1, 1.1))
		l.append({"pos": centro + d * 0.4, "vel": d * randf_range(2.4, 4.2), "tam": randf_range(0.22, 0.4) * (1.2 if grande else 0.9), "atraso": 0.03 * i})
	M.rolantes(t.main, l, pedra, {"vida": 1.1})


static func fim(_t, _pal: Dictionary) -> void:
	pass


# ---------------------------------------------------------------- passiva

## Ricochete: a pedra quica do alvo nos vizinhos, um risco e uma lasca em cada.
static func _ricochete(e) -> void:
	var de: Vector3 = e.pos + CIMA * 1.05
	var pedra := _com(e.pal, SEIXO)
	K.estrela(e.main, Vector3.ZERO, 0.8, e.pal, {"dura": 0.16, "giro": randf()}).global_position = de
	for q: Vector3 in e.extra[0]:
		var ate := q + CIMA * 1.0
		var voo := clampf(de.distance_to(ate) / 24.0, 0.07, 0.25)
		M.projetil(e.main, de, ate, voo, pedra, {"forma": "caco_1", "tam": 0.3, "arco": 0.35, "giro": 3.0, "trilha": false, "calor": 0.0})
		var fio: Array = []
		for i in 9:
			var k := i / 8.0
			fio.append((ate - de) * k + CIMA * 0.35 * sin(k * PI))
		K.linhas(e.main, de, [fio], e.pal, {"largo": 0.05, "risca": voo, "segura": 0.02, "some": 0.2, "rabo": 0.7})
		var d := (ate - de).normalized()
		K.aro(e.main, K.de_frente(ate, d), 0.1, 0.65, e.pal, {"pontas": "lasca", "largura": 0.28, "some": 0.2, "atraso": voo})
		M.estilhacos(e.main, ate, 0.2, pedra, {"qtd": 7, "tam": 0.08, "vel": 4.0, "dir": d * 0.6, "vida": 0.7, "forma": "caco", "atraso": voo, "chao": q.y})


# ---------------------------------------------------------------- ajudantes

static func _chao(t, v: Vector3) -> Vector3:
	return M._no_chao(load("res://scripts/efeitos.gd")._terreno(t.main), Vector3(v.x, t._de.y, v.z))


## Fita que nasce em ponta atrás da pedra.
static func _rabo(t, meia: Vector3, pal: Dictionary, dura: float) -> void:
	var r = M.rastro(t.main, t, Vector3.ZERO, Vector3.ZERO, pal, {"dura": dura, "corpo": 0.8, "brilho": 0.7})
	if r != null:
		r.create_tween().tween_property(r, "ponta", meia, 0.06)


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
