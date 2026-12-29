## Machado-Gancho (terra), a arma do Armadilheiro. O que é só dele é a CORDA: a lâmina tem um gancho amarrado, que pega,
## puxa e arrasta. No pesado o gancho voa, crava lá na frente e volta rasgando o chão.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
const PAL := {"nucleo": Color(1.0, 0.98, 0.84), "energia": Color(0.72, 0.8, 0.34), "borda": Color(0.17, 0.2, 0.07), "fumaca": Color(0.56, 0.5, 0.38),
	"acento": Color(0.96, 0.74, 0.34), "queimado": Color(0.09, 0.08, 0.05), "materia": "pedra"}
const VISUAL := {"pal": PAL, "corte": {"pontas": "lasca", "dentes": 1.1, "grosso": 0.78, "fundo": 0.42, "corpo": 0.98}}
const CORTES := {"engate_puxa": {"pontas": "agulha", "grosso": 0.5, "dentes": 0.7}}
const SEM_CORTE := ["engate_arrasto", "engate_arrasto_forte"]  # quem se vê é o gancho na corda
## Fibra trançada e o ferro do gancho.
const CORDA := {"nucleo": Color(0.96, 0.9, 0.72), "energia": Color(0.68, 0.5, 0.29), "borda": Color(0.17, 0.11, 0.06)}
const FERRO := {"materia_a": Color(0.1, 0.1, 0.11), "materia_b": Color(0.46, 0.46, 0.48)}
const LENHA := {"materia_a": Color(0.2, 0.12, 0.06), "materia_b": Color(0.72, 0.5, 0.28)}


static func movimentos(mov: Callable, g: Dictionary) -> void:
	var g1: Dictionary = g["g1"]
	var mv: GDScript = load("res://scripts/movimentos.gd")
	mov.call("engate_dir", {"acerto": 0.18, "prox": 0.4, "volta": 0.4, "dur": 0.82}, mv._dir({"acerto": 0.18, "de": [-148.0, 6.0], "ate": [84.0, -50.0], "no": -12.0, "alto": 4.0, "baixo": -44.0, "corpo": 52.0, "desce": 0.16,
			"volta": 0.4, "dur": 0.82}))
	# puxa: estica o braço à esquerda do inimigo, engata e arranca para o quadril, com o corpo sentando para trás
	mov.call("engate_puxa", {"acerto": 0.23, "prox": 0.46, "volta": 0.44, "dur": 0.88, "rastro": [0.1, 0.33]}, [
		[0.0, _com(g1, {"tg": 44.0, "qg": 24.0, "m": [46.0, -40.0, 0.44], "a": [84.0, -46.0], "pd": [-0.03, 0.14, 0.0, -4.0], "pe": [0.03, -0.08, 0.0, 16.0]})],
		[0.09, {"q": [0.05, -0.06, 0.03], "qg": 24.0, "tg": 44.0, "ti": 8.0, "tl": 6.0, "m": [50.0, 10.0, 0.52], "a": [92.0, 30.0], "e": [0.26, -0.2, -0.08]}],
		[0.17, {"q": [0.04, -0.12, 0.11], "qg": 12.0, "tg": 22.0, "ti": 20.0, "m": [16.0, 2.0, 0.72], "a": [44.0, -2.0], "pe": [0.05, 0.3, 0.0, 6.0], "e": [0.3, -0.22, -0.12]}],
		[0.23, {"tg": 2.0, "qg": -4.0, "q": [0.0, -0.15, 0.03], "m": [-6.0, -10.0, 0.66], "a": [14.0, -8.0]}],
		[0.31, {"q": [-0.04, -0.19, -0.08], "qg": -28.0, "tg": -42.0, "ti": 2.0, "tl": -4.0, "m": [-62.0, -34.0, 0.42], "a": [-6.0, 0.0], "e": [0.08, -0.12, 0.4], "pe": [0.05, 0.26, 0.0, 0.0], "pd": [-0.06, -0.12, 0.0, -36.0]}],
		[0.44, {"q": [-0.04, -0.17, -0.07], "tg": -50.0, "qg": -30.0, "m": [-84.0, -38.0, 0.4], "a": [-14.0, 14.0]}],
		[0.88, g1]])
	# crava: vem do ombro esquerdo e finca o bico no chão, com o joelho dobrado
	mov.call("engate_crava", {"acerto": 0.27, "prox": 0.54, "volta": 0.52, "dur": 1.0, "crava": 0.12}, mv._cima({"acerto": 0.27, "fundo": 0.3, "incl": 40.0, "lado": 18.0, "fim_el": -58.0, "tras": 136.0, "salto": 0.05,
			"volta": 0.52, "dur": 1.0}))
	for forte in [false, true]:
		# arrasto: arremesso por baixo, o gancho corre na corda até o fim, e a puxada traz tudo de volta
		var tempos := {"acerto": 0.5, "segura": 0.32, "prox": 0.98, "volta": 0.94, "dur": 1.46, "anda": 0.0}
		var quadros := [
			[0.0, g1],
			[0.15, {"q": [0.02, -0.1, 0.03], "tg": 10.0, "ti": 14.0, "m": [-14.0, -30.0, 0.46], "a": [10.0, 20.0], "e": [0.0, -0.24, 0.36]}],
			[0.32, {"q": [-0.07, -0.22, -0.11], "qg": -40.0, "tg": -68.0, "ti": 10.0, "tl": -8.0, "cg": 6.0, "m": [-126.0, -24.0, 0.54], "a": [-152.0, -4.0], "e": [0.02, -0.06, 0.44], "giro": 0.0, "salto": 0.0,
				"pe": [0.05, 0.18, 0.0, 0.0], "pd": [-0.09, -0.24, 0.0, -50.0]}],
			[0.42, {"q": [-0.01, -0.28, 0.02], "qg": -8.0, "tg": -30.0, "ti": 20.0, "m": [-78.0, -58.0, 0.6], "a": [-98.0, -46.0], "giro": 0.0}],
			[0.5, {"q": [0.04, -0.27, 0.17], "qg": 16.0, "tg": 14.0, "ti": 24.0, "tl": 3.0, "cg": 0.0, "m": [-8.0, -18.0, 0.71], "a": [0.0, 2.0], "e": [0.3, -0.2, -0.1], "giro": 0.0, "pe": [0.08, 0.42, 0.0, 6.0], "pd": [-0.1, -0.28, 0.1, -14.0]}],
			[0.62, {"tg": 18.0, "ti": 26.0, "m": [-4.0, -12.0, 0.72], "a": [0.0, 4.0]}],
			[0.76, {"q": [-0.05, -0.28, -0.09], "qg": -30.0, "tg": -48.0, "ti": -4.0, "tl": -4.0, "m": [-80.0, -34.0, 0.4], "a": [-8.0, 12.0], "e": [0.02, -0.22, 0.42], "pe": [0.08, 0.34, 0.0, 0.0], "pd": [-0.1, -0.34, 0.0, -46.0]}],
			[0.94, {"q": [-0.05, -0.24, -0.08], "tg": -44.0, "m": [-78.0, -36.0, 0.4], "a": [-10.0, 18.0]}],
			[1.46, g1]]
		var r: Array = mv._volta_inteira(tempos, quadros, 0.32, 0.18, 360.0) if forte else [tempos, quadros]
		mov.call("engate_arrasto" + ("_forte" if forte else ""), r[0], r[1])


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	match g.nome:
		"engate_dir":
			G._pedacos(g, 6, 0.08)
			M.sulco(g.raiz, g.pe, g.frente, g.alcance * 0.8, -0.7, 0.5, 0.34, g.pal, {"abre": 0.08, "vida": 1.0, "abertura": 0.6, "brilho": 0.4})
		"engate_puxa":
			# a corda estica do cinto ao gancho e a terra vem junto com ela
			var a: Array = g.arma_no_acerto(-0.06)
			_esticada(g, g.pe + CIMA * 0.95 - g.lado * 0.2, a[1], 0.16)
			M.estilhacos(g.raiz, g.adiante(g.alcance * 0.8), 0.45, g.pal, {"qtd": 9, "tam": 0.09, "vel": 4.2, "dir": -g.frente * 1.3, "vida": 0.8, "chao": g.pe.y})
			M.poeira(g.raiz, g.adiante(g.alcance * 0.75), 0.7, g.pal, {"qtd": 6, "alfa": 0.45, "rumo": -g.frente, "arco": 0.8, "anda": 1.2, "sobe": 0.4})
			_arranco(g, a[1])
		"engate_crava":
			var o: Vector3 = g.cai(0.03)
			G._impacto(g, o, 0.95, {"peso": 0.55, "petalas": {"pontas": "lasca", "corpo": 0.9}, "lajes": false, "poeira": {"qtd": 7, "alfa": 0.45}})
			_estacas_em(g.raiz, o, 0.62, 5, 0.75, g.pal, 0.35)
		_:
			var f: bool = g.forte()
			var mao: Vector3 = g.arma_no_acerto()[1]
			if f:
				# o carregado varre a frente toda: três ganchos em leque
				for k: float in [-0.62, 0.0, 0.62]:
					_gancho(g, mao, g.frente.rotated(CIMA, k), g.alcance * (1.0 if k == 0.0 else 0.92), 1.25)
			else:
				_gancho(g, mao, g.frente, g.alcance, 1.0)


## O puxão: o ar que estava em volta do inimigo vem em leque para o quadril de quem puxou.
static func _arranco(g, garra: Vector3) -> void:
	var fim: Vector3 = g.pe + CIMA * 0.9 + g.frente * 0.45 - g.lado * 0.15
	var de: Vector3 = g.adiante(g.alcance * 1.02) + CIMA * 0.9
	var l: Array = []
	for i in 7:
		var k := (i / 6.0 - 0.5) * 2.0
		var ini: Vector3 = de + g.lado * k * 0.95 - g.frente * 0.45 * k * k + CIMA * (0.5 * cos(i * 2.3))
		var fio: Array = []
		for j in 13:
			var u := j / 12.0
			fio.append(ini.lerp(fim, u) + g.lado * k * 0.3 * sin(u * PI) - g.pe)
		l.append(fio)
	K.linhas(g.raiz, g.pe, l, g.pal, {"largo": 0.07, "risca": 0.17, "segura": 0.0, "some": 0.16, "rabo": 0.55, "intervalo": 0.008})
	K.estrela(g.raiz, Vector3.ZERO, 0.55, g.pal, {"dura": 0.14, "giro": randf()}).global_position = garra


## O gancho voa rente ao chão com a corda atrás, crava, e a puxada rasga o chão de volta.
static func _gancho(g, mao: Vector3, dir: Vector3, longe: float, tam: float) -> void:
	if not C.ok(g.raiz):
		return
	var de: Vector3 = mao
	var ate: Vector3 = g.no_chao(g.pe + dir * longe) + CIMA * 0.28
	const VAI := 0.13
	const ESPERA := 0.07
	const VEM := 0.2
	var no := Node3D.new()
	no.name = "Gancho"
	g.raiz.add_child(no)
	no.global_position = de
	no.look_at(no.global_position + dir, CIMA)
	var ferro := _com(g.pal, FERRO)
	for s: float in [-1.0, 0.0, 1.0]:
		var ponta := M.solta(no, "garra", 0.34 * tam, ferro)
		ponta.basis = Basis(CIMA, s * 0.7) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3.ONE * 0.34 * tam)
	var tw := no.create_tween()
	tw.tween_property(no, "global_position", ate, VAI)
	tw.tween_interval(ESPERA)
	tw.tween_property(no, "global_position", g.pe + dir * 0.9 + CIMA * 0.6, VEM).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(no.queue_free)
	_esticada(g, de, ate, VAI, ESPERA + VEM * 0.7)
	M.poeira(g.raiz, g.no_chao(g.pe + dir * 1.2), 0.6, g.pal, {"qtd": 5, "alfa": 0.45, "rumo": dir, "arco": 0.6, "anda": 1.3, "sobe": 0.3})
	C.depois(g.raiz, VAI, func() -> void:
		var q: Vector3 = ate - CIMA * 0.28
		M.impacto(g.raiz, q, 0.85 * tam, g.pal, {"peso": 0.5, "clarao": G.CHAO, "lajes": false, "cratera": false, "petalas": {"pontas": "lasca", "corpo": 0.95}, "rumo": -dir})
		K.estrela(g.raiz, Vector3.ZERO, 0.8 * tam, g.pal, {"dura": 0.16, "giro": randf()}).global_position = ate)
	C.depois(g.raiz, VAI + ESPERA, func() -> void:
		M.fenda(g.raiz, ate - CIMA * 0.28, g.pe + dir * 0.9, 0.62 * tam, g.pal, {"abre": VEM, "vida": 1.8, "brilho": 0.5})
		var n := 6
		for i in n:
			var k := float(i) / n
			C.depois(g.raiz, VEM * k, func() -> void:
				var p: Vector3 = g.no_chao(g.pe + dir * lerpf(longe, 1.1, k))
				M.estilhacos(g.raiz, p, 0.35, g.pal, {"qtd": 5, "tam": 0.11 * tam, "vel": 3.8, "dir": -dir * 0.9, "vida": 0.8, "chao": p.y})
				M.poeira(g.raiz, p, 0.55, g.pal, {"qtd": 3, "alfa": 0.5, "tam": 0.6, "rumo": -dir, "arco": 1.0, "sobe": 0.5})))


## Corda esticada entre dois pontos: risca em `risca` s, fica `segura` s e some.
static func _esticada(g, de: Vector3, ate: Vector3, risca: float, segura: float = 0.12) -> void:
	var fio: Array = []
	for i in 11:
		var k := i / 10.0
		fio.append((ate - de) * k - CIMA * 0.12 * sin(k * PI))
	K.linhas(g.raiz, de, [fio], _com(g.pal, CORDA), {"corda": 1.0, "largo": 0.035, "risca": risca, "segura": segura, "some": 0.16, "afina": 0.0})


## Estacas de madeira em roda, com a ponta para dentro.
static func _estacas_em(raiz: Node, o: Vector3, raio: float, n: int, alto: float, pal: Dictionary, pende: float) -> void:
	var l: Array = []
	for i in n:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / n + randf_range(-0.12, 0.12))
		var h := alto * randf_range(0.8, 1.2)
		l.append({"pos": o + d * raio * randf_range(0.9, 1.05), "altura": h, "largura": h * 0.22, "pende": -d * pende, "atraso": 0.012 * i})
	M.espinhos(raiz, l, _com(pal, LENHA), {"forma": "espinho", "vida": 0.8, "some": 0.35, "sobe": 0.09, "brilho": 0.15, "esfria": 0.1})


# ---------------------------------------------------------------- passiva

## Terreno armado: a armadilha fecha em volta do alvo, estacas para dentro e a corda correndo em laço.
static func _estacas(e) -> void:
	_estacas_em(e.main, e.pos, e.raio * 0.92, 11, 1.25, e.pal, 0.62)
	_estacas_em(e.main, e.pos, e.raio * 0.5, 6, 0.85, e.pal, 0.35)
	var volta: Array = []
	for i in 33:
		var a := TAU * i / 32.0
		volta.append(Vector3(sin(a) * e.raio, 0.16 + 0.05 * sin(a * 5.0), cos(a) * e.raio))
	K.linhas(e.main, e.pos, [volta], _com(e.pal, CORDA), {"corda": 1.0, "largo": 0.05, "risca": 0.14, "segura": 0.4, "some": 0.3, "fecha": e.raio * 0.45, "afina": 0.0})
	M.poeira(e.main, e.pos, e.raio * 0.8, e.pal, {"qtd": 10, "alfa": 0.5})


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
