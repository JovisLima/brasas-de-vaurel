## Carapaçu: gelo e casco, com um castelo nas costas e um sino no campanário em ruína. O frio cresce do chão em formas
## diferentes: touceira, leque de lascas, crista que segue a pinça, fila que corre, placas de lago partido; do castelo só
## saem pedras das ameias e o toque do sino. (docs/vfx/colossos/conceito.md)
extends "res://scripts/vfx_golpes/base.gd"

const PeleElemental = preload("res://scripts/pele_elemental.gd")

## Voz e braço de cada golpe: [tom da voz do esforço, tom do vento do braço, chance da voz]; 0 = calado. Ver Cena.esforco.
const ESFORCO := {"tesoura": [1.1, 1.3], "varredura": [1.0, 0.85], "geada": [0.86, 0.0, 0.9], "torre": [0.9, 0.0, 1.0], "blocos": [1.0, 0.0, 0.8], "furia": [0.0, 0.0]}
## Cada passo dele no chão: [som, volume, tom, tom da pancada surda, força do tremor]. Ver passo().
const PASSO := ["carapacu_pinca", -22.0, 0.6, 1.1, 0.18]

## Comprimento de cada pinça (do pulso à ponta), na escala do modelo: a direita dele (_e) é a grande.
const PINCA := {"garra_d": 0.232, "garra_e": 0.27}
## A volta das ameias, vista do osso do castelo (torre_a), na escala do modelo: raio e altura.
const AMEIAS := Vector2(0.18, 0.29)


static func prepara(x: Cena) -> void:
	match x.golpe:
		"martelo":
			x.avisos()
			_frio(x, x.de_lado("garra"), 0.36)
		"tesoura":
			x.avisos()
			_frio(x, "garra_d", 0.3)
			_frio(x, "garra_e", 0.3)
		"varredura":
			x.avisos({"varre": x.lado})
			_frio(x, x.de_lado("garra"), 0.45)
			_raspa(x)
		"geada":
			x.avisos()
			_junta_frio(x)
		"torre":
			x.avisos()
			_ergue_a_torre(x)
		"blocos":
			_solta_as_pedras(x)
		"furia":
			_refaz_a_torre(x)
		_:
			x.avisos()


static func acerta(x: Cena) -> void:
	match x.golpe:
		"martelo":
			_martelo(x)
		"tesoura":
			_tesoura(x)
		"varredura":
			_varredura(x)
		"geada":
			_geada(x)
		"torre":
			_torre(x)
		"blocos":
			_blocos(x)
		"furia":
			_furia(x)
		_:
			Malhas.impacto(x.mundo, x.ponto(), x.raio(), x.pal)


## Ponta da pinça no mundo.
static func _ponta(x: Cena, garra: String) -> Vector3:
	return x.osso(garra + "_c") * Vector3(0, float(PINCA[garra]), 0)


## Um lugar em cima da muralha do castelo, a `a` rad em volta dele, `acima` m mais alto que as ameias.
static func _na_muralha(x: Cena, a: float, acima: float = 0.0, fora: float = 1.0) -> Vector3:
	return x.osso("torre_a") * Vector3(cos(a) * AMEIAS.x * fora, AMEIAS.y, sin(a) * AMEIAS.x * fora) + Vector3.UP * acima


static func _sino(x: Cena) -> Vector3:
	return x.osso("sino").origin


## Névoa fria (na variante, a fumaça do elemento).
static func _nevoa(x: Cena) -> Color:
	return Color(x.pal["fumaca"]).lerp(x.pal["nucleo"], 0.45)


## Lascas da pedra das ameias: cinza azulada com limo, coberta de geada (na variante, a pedra do corpo daquele elemento).
static func _ameia(x: Cena, op: Dictionary = {}) -> Dictionary:
	var cores := {"a": Color(0.17, 0.21, 0.21), "b": Color(0.56, 0.63, 0.62)}
	if ":" in x.kind_fx:
		cores = PeleElemental.cores_da_carne("carapacu", x.kind_fx.get_slice(":", 1))
	return Malhas._com({"materia": "pedra", "cor_a": cores["a"], "cor_b": cores["b"]}, op)


## Um pedaço inteiro da muralha (malhas "ameia_0" a "ameia_2"), com a pintura do corpo dele.
static func _muralha(x: Cena, op: Dictionary = {}) -> Dictionary:
	var esq := x.esqueleto()
	var pele: Material = x.chefe.modelo.malha.material_override if esq != null else null
	return Malhas._com(_ameia(x, {"pintura": pele, "tinge": 1.0 if ":" in x.kind_fx else 0.0, "calor": 0.0}) if pele is ShaderMaterial else _ameia(x), op)


## Um pedaço da muralha se solta a `a` rad em volta do castelo e cai a `longe` m dele, em `voo` s. `op`: as de Malhas.projetil.
static func _larga(x: Cena, a: float, i: int, longe: float, voo: float, op: Dictionary = {}) -> void:
	var de := _na_muralha(x, a, 0.0, 1.1)
	var d := de - x.osso("torre_a").origin
	var onde := x.no_chao(x.onde() + Vector3(d.x, 0, d.z).normalized() * longe)
	Malhas.projetil(x.mundo, de, onde, voo, x.pal, _muralha(x, Malhas._com({"forma": "ameia_%d" % (i % 3), "tam": randf_range(0.8, 1.2), "arco": 0.6}, op)))
	Malhas.poeira(x.mundo, onde, 1.0, x.pal, {"qtd": 5, "atraso": voo, "cor": _nevoa(x)})


## Frio que escorre da pinça enquanto ela desce.
static func _frio(x: Cena, garra: String, por: float) -> void:
	x.depois(maxf(0.0, x.tempo - por + 0.04), func() -> void:
		x.po(garra + "_c", por, {"cor": _nevoa(x), "tam": 1.7, "qtd": 20, "vida": 0.6, "raio": 1.2, "ao_longo": PINCA[garra] * 0.6, "cai": 1.4, "alfa": 0.5}))


# ---------------------------------------------------------------- martelo: touceira de cristal

const SOBE_PINCA := 0.55  # s depois da batida em que a pinça começa a subir


static func _no_plano(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func _martelo(x: Cena) -> void:
	var p := x.ponto()
	var f := x.rumo()
	var r := x.raio()
	Malhas.clarao(x.mundo, p, r, x.pal, {"luz": 3.0, "dura": 0.35, "brilho": 0.7})
	# feixe de cristais altos, quase em pé, com os de fora deitando: nada de coroa
	var lista: Array = [{"pos": p - f * 0.2, "altura": 4.6, "largura": 1.7, "pende": f * 0.16}]
	var n := C.n(11)
	for i in n:
		var a := TAU * (i + randf_range(-0.25, 0.25)) / n
		var d := Vector3(cos(a), 0, sin(a))
		var fora := randf_range(0.25, 0.8)
		var h := lerpf(3.4, 1.3, fora) * randf_range(0.8, 1.15)
		lista.append({"pos": p + d * r * fora, "altura": h, "largura": h * 0.38, "pende": d * lerpf(0.2, 0.85, fora) + f * 0.12, "atraso": 0.09 * fora})
	# os que nascem encostados na pinça ela quebra ao subir
	var garra := x.de_lado("garra")
	var de := _no_plano(x.osso(garra + "_c").origin)
	var ate := _no_plano(_ponta(x, garra))
	var presos: Array = []
	var livres: Array = []
	for e: Dictionary in lista:
		var q := _no_plano(e["pos"])
		(presos if Geometry2D.get_closest_point_to_segment(q, de, ate).distance_to(q) < 1.1 + float(e["altura"]) * 0.25 else livres).append(e)
	var op := {"forma": "cristal", "fim": "esfarela", "sobe": 0.11, "esfria": 0.7}
	Malhas.espinhos(x.mundo, livres, x.pal, Malhas._com(op, {"vida": 1.15}))
	Malhas.espinhos(x.mundo, presos, x.pal, Malhas._com(op, {"vida": SOBE_PINCA, "some": 0.25}))
	x.depois(SOBE_PINCA, func() -> void:
		x.lascas(p + Vector3.UP, r * 0.5, x.pal, {"qtd": 14, "tam": 0.36, "forma": "cristal", "alto": 0.8})
		x.som("carapacu_gelo", p, -1.0, 1.4))
	Malhas.cratera(x.mundo, p, r * 1.7, x.pal, {"abre": 0.14, "esfria": 0.7, "vida": 2.6, "brilho": 0.8, "fundura": 0.2})
	Malhas.jato(x.mundo, p, r * 1.2, 2.6, x.pal, {"cor": _nevoa(x), "calor": 0.25, "curva": 0.9})
	x.lascas(p, r * 0.6, x.pal, {"qtd": 18, "tam": 0.3, "forma": "cristal", "alto": 1.3, "atraso": 0.03})
	Malhas.poeira(x.mundo, p, r * 1.15, x.pal, {"qtd": 12, "cor": _nevoa(x), "sobe": 0.5, "dura": 1.3})
	x.treme(p, 0.55)
	x.som("carapacu_pinca", p, 5.0, 0.72)
	x.som("colosso_passo", p, 6.0, 1.05)
	x.som("carapacu_gelo", p, 5.0)


# ---------------------------------------------------------------- tesoura: dois cortes que se cruzam

static func _tesoura(x: Cena) -> void:
	var c := x.ponto()
	var f := x.rumo()
	var direita := Vector3(-f.z, 0, f.x)
	var z: PackedFloat32Array = x.zonas[0]
	var ab := z[Golpes.B]
	var vel := z[Golpes.VEL]
	var cruz := (_ponta(x, "garra_d") + _ponta(x, "garra_e")) * 0.5
	var p := x.no_chao(cruz)
	# o estalo no ar, onde as pinças se encontram
	Malhas.petalas(x.mundo, Vector3(p.x, cruz.y - 0.6, p.z), 2.2, 1.0, x.pal, {"pontas": "lasca", "curva": 0.6, "dura": 0.28, "brilho": 0.9, "dupla": false})
	Malhas.faiscas(x.mundo, Vector3(p.x, cruz.y, p.z), 1.6, x.pal, {"qtd": 20, "dir": f, "vel": 15.0, "alto": 0.3})
	# dois riscos no chão em X, cada um com as suas lâminas deitadas para a frente
	for l: float in [-1.0, 1.0]:
		var de := x.no_chao(c + f * 3.2 + direita * l * 3.4)
		var ate := x.no_chao(c + f * 10.6 - direita * l * 2.3)
		var d := (ate - de)
		d.y = 0.0
		var comp := d.length()
		d = d.normalized()
		Malhas.fenda(x.mundo, de, ate, 1.5, x.pal, {"abre": comp / vel, "esfria": 0.5, "vida": 1.9, "brilho": 0.9})
		var lista: Array = []
		var n := 7
		for i in n:
			var k := float(i) / (n - 1)
			var h := lerpf(1.0, 2.5, sin(k * PI * 0.75))
			lista.append({"pos": de + d * comp * lerpf(0.08, 0.96, k), "altura": h, "largura": h * 0.3, "pende": d * randf_range(1.5, 2.0) + direita * randf_range(-0.15, 0.15), "atraso": comp * k / vel})
		Malhas.espinhos(x.mundo, lista, x.pal, {"forma": "cristal", "vida": 0.5, "some": 0.35, "sobe": 0.07, "fim": "esfarela", "esfria": 0.4})
	Malhas.onda(x.mundo, c, f, z[Golpes.CC], z[Golpes.A] + 1.0, ab, x.pal, {"vel": vel, "altura": 2.2, "corpo": 0.55, "fio": 0.7, "dentes": 1.0, "rabo": 2.2, "macia": 1.0, "cor": _nevoa(x)})
	x.lascas(x.no_chao(c + f * 6.0), 1.3, x.pal, {"qtd": 22, "tam": 0.27, "forma": "cristal", "dir": f * 1.4, "vel": 12.0, "alto": 0.5})
	x.treme(p, 0.4)
	x.som("carapacu_pinca", p, 8.0)
	x.som("mg_gelo", p, 1.0, 1.25)


# ---------------------------------------------------------------- varredura: a crista que nasce atrás da pinça

## Riscos de faísca fria no chão enquanto a pinça rala.
static func _raspa(x: Cena) -> void:
	for k in 4:
		x.depois(maxf(0.0, x.tempo - 0.2 + 0.055 * k), func() -> void:
			var p := x.no_chao(_ponta(x, x.de_lado("garra")))
			Malhas.faiscas(x.mundo, p, 0.7, x.pal, {"qtd": 7, "dir": x.rumo() + Vector3.UP * 0.5, "vel": 8.0}))


static func _varredura(x: Cena) -> void:
	var c := x.ponto()
	var f := x.rumo()
	var direita := Vector3(-f.z, 0, f.x)
	var ab: float = x.zonas[0][Golpes.B]
	var l := x.lado
	var r := x.raio() * 0.84
	Malhas.sulco(x.mundo, c, f, r, -ab * l, ab * l, 1.7, x.pal, {"abre": 0.2, "abertura": 1.0, "esfria": 0.7, "vida": 2.6, "brilho": 0.8})
	# pente de lâminas que se inclina no sentido do golpe: uma onda parada no ar
	var lista: Array = []
	var n := 15
	for i in n:
		var k := (i + 0.5) / n
		var a := lerpf(-ab, ab, k) * l
		var d := f * cos(a) + direita * sin(a)
		var corre := (direita * cos(a) - f * sin(a)) * l
		var h := lerpf(1.3, 3.5, pow(k, 0.8)) * randf_range(0.88, 1.1)
		lista.append({"pos": c + d * r * randf_range(0.95, 1.06), "altura": h, "largura": h * 0.42, "pende": corre * 0.75 + d * 0.35, "atraso": 0.2 * k, "dura": 0.12 * k})
		if i % 2 == 0 and not C.baixa():
			lista.append({"pos": c + d * r * randf_range(0.74, 0.82), "altura": h * 0.5, "largura": h * 0.24, "pende": corre * 0.9, "atraso": 0.2 * k + 0.03, "dura": 0.1 * k})
	Malhas.espinhos(x.mundo, lista, x.pal, {"forma": "cristal", "vida": 0.6, "some": 0.4, "sobe": 0.1, "esfria": 0.6, "fim": "afunda"})
	for i in 3:
		var a := lerpf(-ab * 0.7, ab * 0.85, i / 2.0) * l
		var d := f * cos(a) + direita * sin(a)
		var corre := (direita * cos(a) - f * sin(a)) * l
		Malhas.jato(x.mundo, x.no_chao(c + d * r), 1.8, 2.0, x.pal, {"cor": _nevoa(x), "pende": corre * 2.0 + d * 0.6, "duplo": false, "atraso": 0.06 * i, "calor": 0.2})
		x.lascas(x.no_chao(c + d * r), 0.9, x.pal, {"qtd": 7, "tam": 0.24, "forma": "cristal", "dir": corre + d * 0.4, "vel": 8.0, "atraso": 0.06 * i})
	x.treme(c + f * r, 0.4)
	x.som("carapacu_gelo", c + f * r, 4.0, 1.12)
	x.som("mg_gelo", c + f * r, 0.0, 0.85)


# ---------------------------------------------------------------- geada: a pinça enterrada e a fila que corre

## O frio se junta na pinça erguida e lascas de gelo giram em volta dela.
static func _junta_frio(x: Cena) -> void:
	var garra := x.de_lado("garra")
	x.po(garra + "_c", maxf(0.1, x.tempo - 0.1), {"cor": _nevoa(x), "tam": 1.8, "qtd": 22, "vida": 0.7, "raio": 1.4, "ao_longo": PINCA[garra] * 0.55, "cai": 2.2, "alfa": 0.45})
	var p := x.ponto()
	var s := Malhas.suspensas(x.mundo, p, 1.2, 3.4, x.pal, {"qtd": 12, "tam": 0.5, "alto": 2.4, "sobe": maxf(0.4, x.tempo * 0.8), "forma": "cristal"})
	if s != null:
		x.guarda("lascas", s)
		x.ao_parar(s, func(n: Node) -> void:
			if not n.has_meta("foi"):
				n.call(&"cair"))


static func _geada(x: Cena) -> void:
	var z: PackedFloat32Array = x.zonas[0]
	var p := x.ponto()
	var f := x.rumo()
	var comp := z[Golpes.A]
	var vel := z[Golpes.VEL]
	var s = x.guardado("lascas")
	if s != null:
		s.set_meta("foi", true)
		s.soprar(f, 16.0)
	Malhas.clarao(x.mundo, p, 2.4, x.pal, {"luz": 3.0, "dura": 0.4, "brilho": 0.8})
	Malhas.jato(x.mundo, p, 2.2, 3.4, x.pal, {"cor": _nevoa(x), "calor": 0.4, "pende": f * 0.8})
	x.lascas(p, 1.2, x.pal, {"qtd": 12, "tam": 0.3, "forma": "cristal"})
	# os cristais saem aos pares e abrem para os lados, como um zíper: de cima e de frente a fila se lê inteira
	var direita := Vector3(-f.z, 0, f.x)
	var lista: Array = []
	var n := 13 if not C.baixa() else 9
	for i in n:
		var k := (i + 0.4) / n
		var h := lerpf(1.3, 3.7, pow(k, 1.1))
		for l: float in [-1.0, 1.0]:
			lista.append({"pos": p + f * (comp - 1.2) * (k + 0.018 * l + randf_range(-0.015, 0.015)) + direita * l * h * randf_range(0.06, 0.24), "altura": h * randf_range(0.62, 1.25),
					"largura": h * randf_range(0.3, 0.42), "pende": direita * l * randf_range(0.3, 0.95) + f * randf_range(-0.1, 0.45), "atraso": comp * k / vel + 0.02 * l})
	Malhas.espinhos(x.mundo, lista, x.pal, {"forma": "cristal", "vida": 0.95, "esfria": 0.7, "sobe": 0.1, "fim": "esfarela"})
	Malhas.fenda(x.mundo, p, x.no_chao(p + f * (comp - 0.6)), 1.5, x.pal, {"abre": comp / vel, "vida": 2.6, "esfria": 0.8, "brilho": 0.85})
	for i in 4:
		var k := (i + 0.6) / 4.0
		x.lascas(x.no_chao(p + f * comp * k), 0.9, x.pal, {"qtd": 6, "tam": 0.26, "forma": "cristal", "dir": f, "vel": 7.0, "atraso": comp * k / vel})
		Malhas.poeira(x.mundo, x.no_chao(p + f * comp * k), 1.0, x.pal, {"qtd": 4, "cor": _nevoa(x), "atraso": comp * k / vel})
	# no fim da fila, o cristal grande que rasga a terra
	var fim := x.no_chao(p + f * (comp - 0.8))
	Malhas.espinhos(x.mundo, [{"pos": fim, "altura": 6.4, "largura": 2.5, "pende": f * 0.35}, {"pos": fim - f * 0.9 + Vector3(-f.z, 0, f.x) * 1.2, "altura": 3.6, "pende": f * 0.5 + Vector3(-f.z, 0, f.x) * 0.5},
			{"pos": fim - f * 0.8 - Vector3(-f.z, 0, f.x) * 1.2, "altura": 3.9, "pende": f * 0.45 - Vector3(-f.z, 0, f.x) * 0.55}], x.pal,
			{"forma": "cristal", "atraso": comp / vel, "vida": 1.3, "sobe": 0.14, "fim": "esfarela", "esfria": 0.9})
	Malhas.impacto(x.mundo, fim, 2.4, x.pal, {"atraso": comp / vel, "lajes": false, "petalas": false, "poeira": {"cor": _nevoa(x)}, "clarao": {"luz": 2.0}})
	x.treme(p, 0.45)
	x.som("carapacu_pinca", p, 4.0, 0.62)
	x.som("mg_gelo", p, 2.0, 0.7)
	C.depois(x.mundo, comp / vel, func() -> void:
		x.treme(fim, 0.35)
		x.som("carapacu_gelo", fim, 6.0, 0.88))


# ---------------------------------------------------------------- torre: o lago que se parte

## Enquanto ele sobe nas patas, a terra embaixo congela de fora para dentro e cai pedrisco da torre.
static func _ergue_a_torre(x: Cena) -> void:
	for k in 3:
		x.depois(x.tempo * (0.3 + 0.2 * k), func() -> void:
			var t := _na_muralha(x, randf() * TAU, 0.2)
			x.lascas(t, 0.9, x.pal, _ameia(x, {"qtd": 6, "tam": 0.32, "vel": 2.0, "alto": 0.2}))
			x.som("pedra", t, 0.0, 0.8 + 0.1 * k))


static func _torre(x: Cena) -> void:
	var p := x.ponto()
	var r := x.raio()
	var vel: float = x.zonas[0][Golpes.VEL]
	Malhas.clarao(x.mundo, p, r * 0.6, x.pal, {"luz": 3.0, "dura": 0.45, "brilho": 0.6})
	Malhas.cratera(x.mundo, p, r * 1.15, x.pal, {"abre": r / vel, "esfria": 0.8, "vida": 3.0, "abertura": 0.8})
	# muralha de cacos de gelo: três voltas que se erguem uma depois da outra, a de fora mais deitada
	var lista: Array = []
	for a in 3:
		var raio_do_anel: float = r * [0.42, 0.68, 0.93][a]
		var n: int = [9, 13, 17][a] if not C.baixa() else [6, 8, 10][a]
		var g := randf() * TAU
		for i in n:
			var ang := g + TAU * (i + randf_range(-0.15, 0.15)) / n
			var d := Vector3(cos(ang), 0, sin(ang))
			var larga := TAU * raio_do_anel / n * randf_range(0.75, 1.0)
			var h: float = [3.2, 3.0, 2.6][a] * randf_range(0.65, 1.25)
			lista.append({"malha": "caco_%d" % (randi() % 3), "pos": p + d * raio_do_anel, "acima": -0.3, "esc": Vector3(larga * randf_range(0.95, 1.25), h, randf_range(1.6, 2.6)),
					"giro": atan2(d.x, d.z) + randf_range(-0.22, 0.22), "pende": d * ([0.12, 0.38, 0.75][a] + randf_range(-0.15, 0.2)), "atraso": raio_do_anel / vel, "entra": 0.1, "fica": 0.55 + 0.16 * a, "fim": "afunda"})
	Malhas.pecas(x.mundo, lista, x.pal, {"calor": 0.35, "esfria": 0.7})
	Malhas.onda(x.mundo, p, x.rumo(), 2.5, r + 1.5, PI, x.pal, {"vel": vel, "altura": 2.0, "corpo": 0.6, "fio": 0.25, "rabo": 2.0, "macia": 1.0, "cor": _nevoa(x)})
	x.lascas(p, r * 0.5, x.pal, {"qtd": 24, "tam": 0.34, "forma": "cristal", "vel": 11.0})
	Malhas.poeira(x.mundo, p, r * 0.8, x.pal, {"qtd": 16, "cor": _nevoa(x), "dura": 1.4})
	# o castelo sente o tranco: três pedras se soltam das ameias e o sino toca sozinho
	for i in 3:
		_larga(x, TAU * (i + randf() * 0.5) / 3.0, i, randf_range(4.4, 6.2), 0.7 + 0.12 * i)
	x.treme(p, 0.75, 40.0)
	x.som("colosso_passo", p, 11.0, 0.74)
	x.som("carapacu_gelo", p, 7.0, 0.7)
	x.som("sino_gongo", _sino(x), 0.0, 0.8)


# ---------------------------------------------------------------- blocos: as ameias que ele joga

## Onde cada pedra fica pairando antes de voar, em volta do castelo (x é a direita dele, -z a frente): longe do campanário,
## que fica atrás, à esquerda.
const PAIRA := [Vector3(0.0, 1.5, -2.3), Vector3(2.7, 0.7, -0.4), Vector3(-2.5, 0.8, -1.2)]
const PEDRA := [1.7, 1.35, 1.35]


static func _solta_as_pedras(x: Cena) -> void:
	x.avisos()
	var no := x.nas_maos("torre_a", "", x.altura() * 0.42)
	x.guarda("ameias", no)
	x.ao_parar(no, func(n: Node) -> void:
		if not n.has_meta("foi"):
			n.queue_free())
	for i in 3:
		var b := Malhas.solta(no, "ameia_%d" % i, PEDRA[i], x.pal, _muralha(x))
		b.name = "pedra%d" % i
		var lugar: Vector3 = PAIRA[i]
		b.position = Vector3(lugar.x * 0.75, -1.4, lugar.z * 0.75)
		b.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
		var tw := b.create_tween()
		tw.tween_interval(x.tempo * (0.22 + 0.1 * i))
		tw.tween_property(b, "position", lugar, x.tempo * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		x.depois(x.tempo * (0.22 + 0.1 * i), func() -> void:
			if is_instance_valid(b):
				x.lascas(b.global_position, 0.7, x.pal, _ameia(x, {"qtd": 5, "tam": 0.3, "vel": 3.0, "alto": 0.3}))
				x.som("pedra", b.global_position, 0.0, 0.7 + 0.08 * i))
	x.po("torre_b", x.tempo * 0.8, {"cor": _nevoa(x), "tam": 1.6, "qtd": 14, "vida": 0.7, "raio": 2.4, "casca": true, "cai": 3.0, "alfa": 0.4})
	x.som("pedra", x.osso("torre_b").origin, 2.0, 0.65)


static func _blocos(x: Cena) -> void:
	var no = x.guardado("ameias")
	var topo := x.osso("torre_a").origin + Vector3.UP * x.altura() * 0.42
	var saem: Array[Vector3] = []
	for i in 3:
		var pedra = no.get_node_or_null("pedra%d" % i) if no != null else null
		saem.append(pedra.global_position if pedra != null else topo + x.eixos().orthonormalized() * PAIRA[i])
	if no != null:
		no.set_meta("foi", true)
		no.queue_free()
	var f := x.rumo()
	var de := saem[0]
	x.som("sino_gongo", _sino(x), -3.0, 1.1)
	x.som("colosso_vento", de, 6.0, 0.95)
	Malhas.poeira(x.mundo, de, 1.4, x.pal, {"qtd": 6, "cor": _nevoa(x), "sobe": 0.4})
	for i in x.zonas.size():
		var p := x.ponto(i)
		var t := x.atraso(i)
		var r := x.raio(i)
		var tam: float = PEDRA[i % 3]
		Malhas.projetil(x.mundo, saem[i % 3], p, t, x.pal, _muralha(x, {"forma": "ameia_%d" % (i % 3), "tam": tam, "arco": 3.0 + 1.0 * i}))
		# a pedra fica cravada, torta, e o gelo dela racha o chão em volta em cristais baixos
		Malhas.pecas(x.mundo, [{"malha": "ameia_%d" % (i % 3), "pos": p, "acima": -tam * 0.45, "esc": Vector3.ONE * tam, "giro": randf() * TAU, "pende": f * 0.4 + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)),
				"atraso": t, "entra": 0.02, "vem": Vector3(0, 0.3, 0), "fica": 1.3}], x.pal, _muralha(x))
		Malhas.flor(x.mundo, p, r * 0.9, x.pal, {"forma": "cristal", "qtd": 9, "altura": 1.3, "vazio": 0.62, "aneis": 1, "centro": false, "pende": 1.2, "atraso": t, "vida": 0.9, "fim": "esfarela"})
		Malhas.cratera(x.mundo, p, r * 1.4, x.pal, {"atraso": t, "esfria": 0.5, "brilho": 0.7})
		x.lascas(p, r * 0.5, x.pal, _ameia(x, {"qtd": 10, "tam": 0.3, "atraso": t}))
		Malhas.poeira(x.mundo, p, r, x.pal, {"qtd": 8, "atraso": t, "cor": _nevoa(x)})
		C.depois(x.mundo, t, func() -> void:
			x.treme(p, 0.32, 22.0)
			x.som("impacto_pesado", p, 2.0, 0.95 + 0.07 * i)
			x.som("carapacu_gelo", p, 0.0, 1.2 + 0.07 * i))


# ---------------------------------------------------------------- fúria: as pedras voltam para a torre e o inverno sai dela

static func _refaz_a_torre(x: Cena) -> void:
	var n := 12
	for i in n:
		var a := TAU * (i * 0.382 + 0.08)
		var de := x.em_volta(a, randf_range(4.5, 8.5))
		Malhas.poeira(x.mundo, de, 1.1, x.pal, {"qtd": 4, "cor": _nevoa(x), "atraso": x.quadro(2.0 + 1.3 * i)})
		x.depois(x.quadro(2.0 + 1.3 * i), func() -> void:
			var t := _na_muralha(x, a + randf_range(-0.4, 0.4), randf_range(-0.8, 0.5)) if i % 3 != 2 else x.osso("torre_b").origin + Vector3(randf_range(-0.8, 0.8), randf_range(1.0, 2.2), randf_range(-0.8, 0.8))
			var voo := randf_range(0.36, 0.48)
			Malhas.projetil(x.mundo, de - Vector3(0, 0.4, 0), t, voo, x.pal, _muralha(x, {"forma": "ameia_%d" % (i % 3), "tam": randf_range(0.9, 1.6), "arco": 2.2, "trilha": false}))
			x.depois(voo, func() -> void:
				x.lascas(t, 0.6, x.pal, _ameia(x, {"qtd": 3, "tam": 0.2, "vel": 3.0}))
				x.som("pedra", t, -3.0 + 0.4 * i, 0.75 + 0.035 * i)))
	x.som("sino", _sino(x), -4.0, 0.8)


static func _furia(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var t := x.osso("torre_b").origin
	var voltas: Array = []
	for i in 3:
		voltas.append({"pos": t + Vector3.UP * (0.5 + i), "eixo": Vector3.UP, "de": 1.2, "ate": 6.0 + 1.6 * i, "vida": 0.6, "atraso": 0.12 * i})
	Malhas.aneis(x.mundo, voltas, x.pal, {"vel": -2.0, "cinta": 1.4, "cor": _nevoa(x)})
	C.luz(x.mundo, t, x.pal["energia"], 5.0, 16.0, 0.35)
	# o frio desce da torre e corre rente ao chão
	Malhas.onda(x.mundo, c, x.frente(), 2.5, 14.0, PI, x.pal, {"vel": 19.0, "altura": 1.7, "corpo": 0.65, "fio": 0.15, "rabo": 2.6, "macia": 1.0, "cor": _nevoa(x)})
	Malhas.poeira(x.mundo, c, 7.0, x.pal, {"qtd": 20, "tam": 4.2, "dura": 2.0, "sobe": 0.8, "anda": 6.5, "de": 3.0, "cor": _nevoa(x), "calor": 0.3, "alfa": 0.5})
	Malhas.flor(x.mundo, c, 6.4, x.pal, {"qtd": 22, "altura": 2.5, "pende": 0.75, "vazio": 0.62, "aneis": 2, "forma": "cristal", "vida": 1.6, "esfria": 0.9, "fim": "esfarela"})
	# lascas de gelo que sobem, param no ar em volta dele e saem voando
	var s := Malhas.suspensas(x.mundo, c, 4.5, 9.0, x.pal, {"qtd": 26, "tam": 0.75, "alto": 6.5, "sobe": 0.55, "forma": "cristal"})
	if s != null:
		C.depois(x.mundo, 1.15, func() -> void:
			if is_instance_valid(s):
				s.explodir(15.0)
				x.som("mg_gelo", c, 4.0, 1.15))
	x.treme(c, 0.8, 44.0)
	x.som("sino_gongo", t, 3.0, 0.72)
	x.voz("furia", 9.0)
	x.som("carapacu_gelo", c, 5.0, 0.6)


## Em fúria a torre despeja frio, que escorre pelo casco e gela o chão em volta.
static func em_furia(x: Cena) -> void:
	x.po("torre_b", 1.0, {"cor": _nevoa(x), "tam": 2.6, "qtd": 26, "vida": 1.5, "raio": 2.9, "casca": true, "cai": 3.6, "alfa": 0.5})
	Malhas.poeira(x.mundo, x.no_chao(x.onde()), 3.0, x.pal, {"qtd": 18, "tam": 2.8, "de": 3.0, "anda": 2.6, "sobe": 0.3, "dura": 1.8, "alfa": 0.32, "calor": 0.0, "cor": _nevoa(x)})
	var a := randf() * TAU
	var lista: Array = []
	for i in 4:
		var h := randf_range(0.8, 1.7)
		lista.append({"pos": x.em_volta(a + 0.2 * i, randf_range(4.6, 6.4)), "altura": h, "largura": h * 0.4, "pende": (x.em_volta(a, 1.0) - x.em_volta(a, 0.0)) * 0.5, "atraso": 0.07 * i})
	Malhas.espinhos(x.mundo, lista, x.pal, {"forma": "cristal", "vida": 0.9, "esfria": 0.5, "sobe": 0.14, "fim": "esfarela"})


# ---------------------------------------------------------------- morte: o próprio inverno o congela, e ele estilhaça

static func morre(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	x.voz("morte", 7.0)
	# as patas da esquerda dele escorregam e o casco bate no chão desse lado; o tranco arranca o sino da trave
	x.depois(x.quadro(22), func() -> void: _desaba(x, x.em_volta(-PI * 0.5, 3.4), 2.0, 0.35))
	x.depois(x.quadro(24), func() -> void:
		x.lascas(_sino(x), 0.7, x.pal, _ameia(x, {"qtd": 8, "tam": 0.26, "vel": 4.0, "alto": 0.5}))
		x.som("sino", _sino(x), 1.0, 1.12))
	x.depois(x.quadro(56), func() -> void: _desaba(x, x.em_volta(-PI * 0.5, 1.4), 4.4, 0.7))
	x.depois(x.quadro(59), func() -> void:
		var s := x.no_chao(_sino(x))
		Malhas.poeira(x.mundo, s, 1.8, x.pal, {"qtd": 9, "cor": _nevoa(x)})
		x.lascas(s, 0.6, x.pal, {"qtd": 7, "tam": 0.2, "vel": 5.0})
		x.treme(s, 0.35)
		x.som("sino_gongo", s, 6.0, 0.78))
	# a geada sobe do chão pelo corpo, que vai parando
	x.pele("toma_cor", Color(x.pal["nucleo"]).lerp(Color(0.86, 0.94, 1.0), 0.6))
	x.pele("toma_cor2", Color(x.pal["energia"]).darkened(0.35))
	x.pele("toma_liso", 0.35)
	x.pele_vai("toma", 0.0, 1.0, 1.15, x.quadro(59))
	x.congela(x.quadro(66), 0.75)
	x.depois(x.quadro(59), func() -> void:
		var lista: Array = []
		for i in (22 if not C.baixa() else 12):
			var a := TAU * i * 0.382
			var k := (i + 0.5) / 22.0
			var h := randf_range(0.9, 2.0) * (1.25 - 0.5 * k)
			lista.append({"pos": x.em_volta(a, 3.2 + 3.4 * k), "altura": h, "largura": h * 0.4, "pende": (x.em_volta(a, 1.0) - x.em_volta(a, 0.0)) * randf_range(0.2, 0.7), "atraso": 0.75 * k})
		Malhas.espinhos(x.mundo, lista, x.pal, {"forma": "cristal", "vida": 1.5, "esfria": 0.8, "sobe": 0.16, "fim": "esfarela"})
		Malhas.poeira(x.mundo, c, 5.0, x.pal, {"qtd": 16, "tam": 3.6, "dura": 1.8, "sobe": 0.5, "anda": 3.0, "cor": _nevoa(x), "calor": 0.0, "alfa": 0.5})
		x.som("mg_gelo", c, 3.0, 0.62))
	var t0 := x.quadro(90)
	x.pele_vai("apaga", 0.0, 1.0, 0.7, x.quadro(66))
	x.quebra(t0, 1.5, {"de": Vector3(0, 5.0, 0), "corre": 24.0, "racha": 0.8, "acaso": 0.12, "vai": Vector3(5.2, 4.6, 4.6), "some": 3.8,
			"calor": 0.8, "esfria": 0.6, "cor": x.pal["energia"], "dentro": Color(x.pal["nucleo"]).lerp(x.pal["energia"], 0.4).darkened(0.15), "miolo": _ameia(x) if x.kind_fx.ends_with(":terra") else {}})
	x.depois(t0, func() -> void: x.som("mg_gelo", c, 5.0, 1.3))
	x.depois(t0 + 0.35, func() -> void: x.som("carapacu_gelo", c, 6.0, 0.95))
	x.depois(t0 + 0.86, func() -> void:
		Malhas.clarao(x.mundo, c, 6.0, x.pal, {"luz": 4.0, "dura": 0.4, "brilho": 0.7})
		x.lascas(c + Vector3(0, 3.0, 0), 4.0, x.pal, {"qtd": 34, "tam": 0.42, "forma": "cristal", "vel": 14.0, "alto": 1.3})
		Malhas.onda(x.mundo, c, x.frente(), 3.0, 11.0, PI, x.pal, {"vel": 17.0, "altura": 1.5, "corpo": 0.6, "fio": 0.1, "rabo": 2.4, "macia": 1.0, "cor": _nevoa(x)})
		Malhas.poeira(x.mundo, c, 6.0, x.pal, {"qtd": 14, "tam": 6.0, "dura": 3.0, "sobe": 5.0, "anda": 3.5, "de": 2.0, "cor": _nevoa(x), "calor": 0.4, "alfa": 0.6})
		x.treme(c, 0.8, 44.0)
		x.som("carapacu_desaba", c, 10.0)
		x.som("colosso_passo", c, 6.0, 0.9)
		x.som("sino_gongo", c, 1.0, 0.6))
	C.depois(x.mundo, t0 + 7.0, x.chefe.queue_free)


## A concha quebra: a torre racha, larga as ameias uma atrás da outra, e o frio que ela guardava desce pelo casco até o chão.
static func acontece(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var topo := x.osso("torre_b").origin
	x.voz("voz", 6.0, 1.15)
	x.som("carapacu_desaba", topo, 8.0, 1.1)
	x.som("carapacu_gelo", topo, 6.0)
	x.treme(c, 0.6, 40.0)
	for i in 4:
		x.depois(0.08 * i, func() -> void:
			var p := x.na_pele("torre_b", 2.3) + Vector3(0, [1.6, -1.2, 0.4, 2.2][i], 0)
			x.lascas(p, 2.0, x.pal, _ameia(x, {"qtd": 8, "tam": 0.45, "vel": 7.5, "alto": 0.8}))
			x.lascas(p, 1.6, x.pal, {"qtd": 9, "tam": 0.6, "forma": "cristal", "vel": 10.0, "alto": 1.0}))
	for i in 10:
		x.depois(0.05 * i, func() -> void:
			_larga(x, TAU * 0.382 * i, i, randf_range(3.8, 6.6), randf_range(0.75, 1.0), {"tam": randf_range(1.0, 1.8), "arco": randf_range(0.8, 2.6), "giro": randf_range(0.6, 1.4), "fica": 1.3}))
	x.po("torre_b", 0.8, {"cor": _nevoa(x), "tam": 2.6, "qtd": 30, "vida": 1.3, "raio": 2.9, "casca": true, "cai": 5.0, "alfa": 0.6})
	Malhas.clarao(x.mundo, c, 6.0, x.pal, {"luz": 2.5, "dura": 0.35, "brilho": 0.3})
	for i in 4:
		var q := x.em_volta([2.2, -1.5, 0.9, -2.6][i], [4.2, 5.0, 5.8, 3.8][i])
		x.depois(0.36 + 0.13 * i, func() -> void: _desaba(x, q, 1.8 - 0.25 * (i % 2), 0.2))
	x.depois(0.5, func() -> void:
		Malhas.onda(x.mundo, c, x.frente(), 2.5, 9.5, PI, x.pal, {"vel": 13.0, "altura": 1.4, "corpo": 0.6, "fio": 0.1, "rabo": 2.4, "macia": 1.0, "cor": _nevoa(x)}))


static func _desaba(x: Cena, p: Vector3, r: float, forca: float) -> void:
	Malhas.lajes(x.mundo, p, r, x.pal, _ameia(x, {"ergue": 0.5 + 0.12 * r, "inclina": 0.6, "vida": 1.7, "calor": 0.0}))
	Malhas.poeira(x.mundo, p, r * 1.2, x.pal, {"qtd": 8 + int(r * 1.5), "cor": _nevoa(x)})
	x.lascas(x.osso("torre_a").origin, 1.4, x.pal, _ameia(x, {"qtd": 6, "tam": 0.4, "vel": 3.0, "alto": 0.3}))
	x.treme(p, forca)
	x.som("colosso_passo", p, 9.0, 0.85)
	x.som("pedra", p, 2.0, 0.7)
