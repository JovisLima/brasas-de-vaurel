## Eco-de-Pedra: pedra do cânion e som que volta. Tudo o que ele faz acontece duas vezes; a segunda é o fantasma da
## primeira, menor, mais pálida e mais longe. Brasa só por dentro da rachadura. (docs/vfx/colossos/conceito.md)
extends "res://scripts/vfx_golpes/base.gd"

const PeleElemental = preload("res://scripts/pele_elemental.gd")

## Voz e braço de cada golpe: [tom da voz do esforço, tom do vento do braço, chance da voz]; 0 = calado. Ver Cena.esforco.
const ESFORCO := {"rasteira": [1.0, 0.8], "fissura": [0.92, 0.0], "palmas": [0.85, 1.1, 1.0], "pedregulho": [0.9, 0.0, 1.0], "rugido": [0.0, 0.0], "furia": [0.0, 0.0]}
## Cada passo dele no chão: [som, volume, tom, tom da pancada surda, força do tremor]. Ver passo().
const PASSO := ["pedra", -18.0, 0.55, 1.0, 0.3]


static func prepara(x: Cena) -> void:
	match x.golpe:
		"furia":
			_bate_no_peito(x)
		"soco":
			x.avisos({"forcas": [1.0, 0.5]})
			_rastro_de_po(x, "mao")
		"rasteira":
			x.avisos({"varre": x.lado})
			_rastro_de_po(x, "mao", 0.4)
		"fissura":
			x.avisos()
			_rastro_de_po(x, "pe")
		"palmas":
			_puxa_o_ar(x)
		"pedregulho":
			_arranca(x)
		"rugido":
			_carrega(x)
		_:
			x.avisos()


static func acerta(x: Cena) -> void:
	match x.golpe:
		"furia":
			_furia(x)
		"soco":
			_soco(x)
		"rasteira":
			_rasteira(x)
		"fissura":
			_fissura(x)
		"palmas":
			_palmas(x)
		"pedregulho":
			_pedregulho(x)
		"rugido":
			_rugido(x)
		_:
			Malhas.impacto(x.mundo, x.ponto(), x.raio(), x.pal)


## Pó que o braço (ou a perna) solta no ar ao descer.
static func _rastro_de_po(x: Cena, osso: String, por: float = 0.26) -> void:
	x.depois(maxf(0.0, x.tempo - 0.24), func() -> void:
		x.po(x.de_lado(osso), por, {"cor": _po(x), "tam": 2.2, "qtd": 26, "vida": 0.5, "raio": 1.6, "casca": true, "ao_longo": 0.05, "alfa": 0.5}))


## Luz de brasa para as rachaduras (só elas: o resto do colosso é pedra e pó).
static func _brasa(x: Cena, op: Dictionary = {}) -> Dictionary:
	return Malhas._com({"cor_luz": x.pal["acento"], "cor_miolo": x.pal["nucleo"]}, op)


## A cor pálida do pó do cânion (o fantasma da pancada).
static func _po(x: Cena) -> Color:
	return Color(x.pal["fumaca"]).lerp(x.pal["nucleo"], 0.4)


## A rocha de cânion do corpo dele (na variante, a pedra do corpo daquele elemento), no que se solta do corpo. O que sai do
## chão fica na cor da pedra do chão.
static func _rocha(x: Cena, op: Dictionary = {}) -> Dictionary:
	var cores := {"a": Color(0.215, 0.12, 0.078), "b": Color(0.6, 0.395, 0.27)}
	if ":" in x.kind_fx:
		cores = PeleElemental.cores_da_carne("eco", x.kind_fx.get_slice(":", 1))
	return Malhas._com({"materia": "pedra", "cor_a": cores["a"], "cor_b": cores["b"]}, op)


# ---------------------------------------------------------------- soco e o eco dele

static func _soco(x: Cena) -> void:
	var p := x.ponto(0)
	var r := x.raio(0)
	Malhas.clarao(x.mundo, p, r * 0.8, x.pal, _brasa(x, {"luz": 2.6, "dura": 0.3, "brilho": 0.5}))
	Malhas.cratera(x.mundo, p, r * 1.7, x.pal, _brasa(x, {"esfria": 0.8, "abre": 0.14}))
	Malhas.lajes(x.mundo, p, r * 1.2, x.pal, _brasa(x, {"ergue": 1.1, "inclina": 0.95, "vida": 1.5}))
	Malhas.jato(x.mundo, p, r * 1.5, 3.4, x.pal, _brasa(x))
	x.lascas(p, r * 0.6, x.pal, {"qtd": 22, "tam": 0.34, "alto": 1.45})
	Malhas.poeira(x.mundo, p, r * 1.25, x.pal, {"qtd": 14, "atraso": 0.05})
	x.treme(p, 0.55)
	x.som("eco_rocha", p, 6.0)
	x.som("pedra", p, 1.0, 0.7)
	# o som corre pelo chão até onde vai bater de novo
	var q := x.ponto(1)
	var espera := x.atraso(1)
	var longe := maxf(1.0, p.distance_to(q))
	var de := r * 0.5
	var pal := _fantasma(x)
	Malhas.onda(x.mundo, p, x.rumo(), de, longe, 0.5, pal, {"vel": (longe - de) / espera, "altura": 1.7, "corpo": 0.8, "dentes": 0.6, "faixas": 2.0, "fio": 0.4})
	x.depois(espera, func() -> void: _eco(x, q, x.raio(1), pal, 0.75))


## A paleta do eco: a mesma matéria, desbotada, sem brasa.
static func _fantasma(x: Cena) -> Dictionary:
	var po := _po(x)
	return Malhas._com(x.pal, {"energia": po, "nucleo": po.lightened(0.5), "borda": Color(x.pal["borda"]).lerp(po, 0.35)})


## A pancada de novo, sem punho: o chão salta sozinho, em pó pálido.
static func _eco(x: Cena, p: Vector3, r: float, pal: Dictionary, forca: float) -> void:
	Malhas.lajes(x.mundo, p, r * 1.05, pal, {"ergue": 1.3 * forca, "inclina": 0.5, "vida": 0.7, "esfria": 0.25})
	Malhas.jato(x.mundo, p, r * 0.9, 3.2 * forca, pal, {"cor": _po(x), "pontas": "agulha", "curva": 1.0, "boca": 0.6, "dura": 0.55, "alfa": 0.75, "duplo": false})
	Malhas.onda(x.mundo, p, Vector3.RIGHT, 0.3, r * 1.9, PI, pal, {"vel": 9.0, "altura": 1.6 * forca, "corpo": 0.8, "fio": 0.4, "faixas": 2.0, "dentes": 0.5})
	Malhas.poeira(x.mundo, p, r * 0.8, pal, {"qtd": 9, "sobe": 1.8, "alfa": 0.5, "atraso": 0.04})
	x.lascas(p, r * 0.5, pal, {"qtd": 9, "tam": 0.17, "alto": 1.4})
	x.treme(p, 0.22 * forca)
	x.som("eco_rocha", p, -4.0, 1.3)
	x.som("pedra", p, -5.0, 0.95)


# ---------------------------------------------------------------- rasteira: ara a terra e leva os matacões

static func _rasteira(x: Cena) -> void:
	var c := x.ponto()
	var f := x.rumo()
	var direita := Vector3(-f.z, 0, f.x)
	var ab: float = x.zonas[0][Golpes.B]
	var l := x.lado
	var r := x.raio() * 0.72
	Malhas.sulco(x.mundo, c, f, r, -ab * l, ab * 0.95 * l, 1.6, x.pal, _brasa(x, {"abre": 0.2, "abertura": 1.3, "esfria": 0.6, "vida": 2.4}))
	var lista: Array = []
	var n := C.n(9)
	for i in n:
		var k := (i + 0.5) / n
		var a := lerpf(-ab, ab * 0.9, k) * l
		var d := f * cos(a) + direita * sin(a)
		var corre := (direita * cos(a) - f * sin(a)) * l
		var tam := randf_range(0.7, 1.15) * lerpf(0.8, 1.45, k)
		lista.append({"pos": x.no_chao(c + d * r * randf_range(0.86, 1.02)), "tam": tam, "atraso": 0.13 * k,
				"vel": corre * randf_range(5.0, 8.0) + d * randf_range(1.5, 4.0) + Vector3.UP * randf_range(3.0, 6.0)})
	Malhas.rolantes(x.mundo, lista, x.pal, {"freio": 2.6, "vida": 1.0})
	Malhas.onda(x.mundo, c, f, r * 0.8, x.raio() + 1.6, ab, x.pal, {"vel": 10.0, "altura": 2.8, "corpo": 0.9, "fio": 0.1, "atraso": 0.04})
	for i in 3:
		var a := lerpf(-ab * 0.7, ab * 0.75, i / 2.0) * l
		var d := f * cos(a) + direita * sin(a)
		var corre := (direita * cos(a) - f * sin(a)) * l
		Malhas.jato(x.mundo, x.no_chao(c + d * r), 1.9, 2.3, x.pal, _brasa(x, {"pende": corre * 1.8 + d * 0.8, "duplo": false, "atraso": 0.05 * i, "calor": 0.3}))
		x.lascas(x.no_chao(c + d * r), 0.9, x.pal, {"qtd": 7, "tam": 0.26, "dir": corre + d * 0.4, "vel": 8.5, "atraso": 0.05 * i})
	var fim := x.no_chao(c + (f * cos(ab * 0.5) + direita * sin(ab * 0.5) * l) * r)
	Malhas.poeira(x.mundo, fim, 2.6, x.pal, {"qtd": 10, "atraso": 0.1, "rumo": direita * l + f * 0.6, "arco": 1.1, "anda": 3.4})
	x.treme(c + f * r, 0.45)
	x.som("eco_rocha", c + f * r, 2.0, 0.86)
	x.som("mg_muralha", c + f * r, 1.0, 0.8)


# ---------------------------------------------------------------- fissura: a rachadura corre e cria dentes dos dois lados

static func _fissura(x: Cena) -> void:
	var p := x.ponto()
	var f := x.rumo()
	var direita := Vector3(-f.z, 0, f.x)
	var z: PackedFloat32Array = x.zonas[0]
	var comp := z[Golpes.A]
	var vel := z[Golpes.VEL]
	Malhas.clarao(x.mundo, p, 1.6, x.pal, _brasa(x, {"luz": 2.0, "dura": 0.3}))
	Malhas.lajes(x.mundo, p, 2.1, x.pal, _brasa(x, {"ergue": 0.7, "inclina": 0.8, "vida": 1.4}))
	Malhas.jato(x.mundo, p, 2.6, 1.8, x.pal, _brasa(x, {"curva": 0.9, "duplo": false}))
	Malhas.fenda(x.mundo, p, x.no_chao(p + f * comp), 2.2, x.pal, _brasa(x, {"abre": comp / vel, "abertura": 1.5, "vida": 3.0, "esfria": 1.2, "fundura": 0.8}))
	var lista: Array = []
	var n := 8
	for i in n:
		var k := float(i) / (n - 1)
		var d := lerpf(1.7, comp - 0.5, k)
		var alt := lerpf(1.3, 2.7, pow(k, 1.2))
		for l in [-1.0, 1.0]:
			if i == n - 1 and l > 0.0:
				continue
			var h := alt * randf_range(0.8, 1.2)
			lista.append({"pos": p + f * (d + randf_range(-0.3, 0.3)) + direita * l * (0.9 + 0.5 * k + randf_range(0.0, 0.25)), "altura": h, "largura": h * randf_range(0.42, 0.55),
					"pende": direita * l * randf_range(0.35, 0.7) + f * randf_range(0.2, 0.5), "atraso": d / vel})
	# a ponta: a maior de todas, deitada para a frente
	lista.append({"pos": p + f * comp, "altura": 3.8, "largura": 1.7, "pende": f * 0.5, "atraso": comp / vel})
	Malhas.espinhos(x.mundo, lista, x.pal, {"vida": 1.1, "some": 0.55, "sobe": 0.12})
	for i in 4:
		var d := comp * (0.2 + 0.26 * i)
		var q := x.no_chao(p + f * d)
		var at := d / vel
		x.lascas(q, 0.7, x.pal, {"qtd": 6, "tam": 0.24, "dir": f * 0.7, "vel": 7.5, "atraso": at})
		Malhas.jato(x.mundo, q, 1.7 + 0.25 * i, 1.8 + 0.4 * i, x.pal, _brasa(x, {"pende": f * 1.4, "duplo": false, "atraso": at, "dura": 0.55}))
		if i % 2 == 1:
			Malhas.poeira(x.mundo, q, 2.0, x.pal, {"qtd": 7, "atraso": at + 0.03})
		x.depois(at, func() -> void:
			x.som("pedra", q, -1.0, 0.85 + 0.08 * i)
			x.treme(q, 0.16, 14.0))
	x.treme(p, 0.5)
	x.som("eco_rocha", p, 4.0, 0.92)


# ---------------------------------------------------------------- palmas: paredes de ar

static func _puxa_o_ar(x: Cena) -> void:
	x.avisos()
	var c := x.ponto()
	var f := x.rumo()
	# o cascalho entre os braços se solta do chão enquanto ele abre o peito
	x.depois(x.quadro(9), func() -> void:
		var no := Malhas.suspensas(x.mundo, x.no_chao(c + f * 5.5), 0.4, 3.2, x.pal, {"qtd": 14, "tam": 0.42, "alto": 1.7, "sobe": x.quadro(24)})
		_solta_se_parar(x, "cascalho", no))


static func _palmas(x: Cena) -> void:
	var c := x.ponto()
	var f := x.rumo()
	var z: PackedFloat32Array = x.zonas[0]
	var ate := z[Golpes.A]
	var vel := z[Golpes.VEL]
	var pal := _fantasma(x)
	var cascalho := x.guardado("cascalho")
	if cascalho != null:
		cascalho.soprar(f, 17.0)
	for i in 3:
		Malhas.onda(x.mundo, c, f, z[Golpes.CC] + 0.6, ate - 1.2 * i, z[Golpes.B] * (1.0 - 0.1 * i), pal, {"vel": vel * (1.0 - 0.06 * i), "altura": 4.6 - 1.0 * i, "tomba": 0.75,
				"dentes": 0.45, "faixas": 3.0, "corpo": 0.95 - 0.12 * i, "fio": 0.7 - 0.2 * i, "rabo": 2.0 if i == 0 else 1.2, "atraso": 0.13 * i})
	for i in 4:
		var d := 4.0 + 3.6 * i
		var q := x.no_chao(c + f * d)
		x.lascas(q, 0.5 + d * 0.13, x.pal, {"qtd": 8, "tam": 0.22, "dir": f * 1.6, "vel": 8.0, "alto": 0.7, "atraso": d / vel})
		if i > 0:
			Malhas.poeira(x.mundo, q, 1.0 + d * 0.16, x.pal, {"qtd": 7, "rumo": f, "arco": 0.9, "anda": 4.5, "sobe": 0.6, "atraso": d / vel + 0.04})
	x.treme(c + f * 5.0, 0.5, 34.0)
	var maos := x.osso("mao_d").origin.lerp(x.osso("mao_e").origin, 0.5)
	x.som("trovao", maos, 2.0, 1.45)
	x.som("eco_rocha", maos, 3.0, 1.15)


# ---------------------------------------------------------------- pedregulho: arranca, ergue e joga

const PEDRA := 3.1

static func _arranca(x: Cena) -> void:
	x.avisos()
	x.depois(x.quadro(12), func() -> void:
		var buraco := x.no_chao(x.osso("mao_d").origin.lerp(x.osso("mao_e").origin, 0.5))
		x.guarda("buraco", null)
		Malhas.cratera(x.mundo, buraco, 3.2, x.pal, _brasa(x, {"esfria": 0.5, "abre": 0.25, "vida": 3.4}))
		Malhas.poeira(x.mundo, buraco, 1.8, x.pal, {"qtd": 9})
		x.treme(buraco, 0.25)
		x.som("pedra", buraco, 2.0, 0.65))
	# a pedra sobe com as mãos, pingando terra
	x.depois(x.quadro(15), func() -> void:
		var no := x.nas_maos("mao_d", "mao_e", 0.0)
		no.ao_longo = 0.06  # no meio dos punhos, não dos pulsos
		no.segue()
		var pedra := Malhas.solta(no, "pedregulho", PEDRA, x.pal)
		pedra.rotation = Vector3(0.4, randf() * TAU, 0.3)
		x.guarda("pedra", no)
		Malhas.lajes(x.mundo, x.no_chao(no.global_position), 2.0, x.pal, {"ergue": 0.35, "inclina": 1.0, "falta": 0.5, "esfria": 0.3, "vida": 2.4})
		var p := C.emissor(no, "brasa", false, 1.0, C.n(16), 0.8)
		p.mesh = Malhas.tufo(1.5)
		p.anim_speed_min = 1.0
		p.anim_speed_max = 1.0
		p.one_shot = false
		p.explosiveness = 0.0
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = PEDRA * 0.4
		p.gravity = Vector3(0, -7.0, 0)
		p.initial_velocity_max = 0.4
		p.scale_amount_curve = C.curva(0.5, 1.4)
		p.color_ramp = C.rampa(0.5, true)
		p.color_initial_ramp = C.sorteio([Color(Malhas.cor_chao(x.mundo, no.global_position), 0.55), Color(x.pal["fumaca"], 0.45)], [0.6, 0.4])
		p.emitting = true
		x.som("mg_muralha", no.global_position, 0.0, 0.7))
	_ao_parar(x, func() -> void:
		var no := x.guardado("pedra")
		if no == null:
			return
		# tonto com a pedra na mão: ela cai ali mesmo
		var p := (no as Node3D).global_position
		no.queue_free()
		Malhas.rolantes(x.mundo, [{"pos": p, "tam": PEDRA, "vel": Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))}], x.pal, {"freio": 2.0}))


static func _pedregulho(x: Cena) -> void:
	var no := x.guardado("pedra") as Node3D
	var de := no.global_position if no != null else x.osso("mao_d").origin.lerp(x.osso("mao_e").origin, 0.5)
	if no != null:
		no.queue_free()
	var ate := x.ponto()
	var voo := x.atraso()
	Malhas.projetil(x.mundo, de, ate + Vector3(0, PEDRA * 0.2, 0), voo, x.pal, {"tam": PEDRA, "arco": maxf(1.5, de.distance_to(ate) * 0.1), "giro": 1.4, "calor": 0.0})
	x.som("colosso_vento", de, 6.0, 0.85)
	x.treme(de, 0.2)
	var rumo := ate - de
	rumo.y = 0.0
	rumo = rumo.normalized()
	x.depois(voo, func() -> void: _quebra(x, ate, x.raio(), rumo))


## A pedra se parte: metades seguem rolando no rumo do arremesso.
static func _quebra(x: Cena, p: Vector3, r: float, rumo: Vector3) -> void:
	var lista: Array = []
	var n := C.n(7)
	for i in n:
		var d := rumo.rotated(Vector3.UP, randf_range(-1.5, 1.5))
		lista.append({"pos": p + Vector3(d.x, 0.5, d.z) * 0.8, "tam": PEDRA * randf_range(0.2, 0.42), "vel": d * randf_range(3.5, 7.5) + Vector3.UP * randf_range(3.5, 7.0)})
	Malhas.rolantes(x.mundo, lista, x.pal, {"freio": 2.2, "vida": 1.1})
	Malhas.clarao(x.mundo, p, r * 0.7, x.pal, {"luz": 2.2, "dura": 0.3})
	Malhas.cratera(x.mundo, p, r * 1.35, x.pal, _brasa(x, {"esfria": 0.5, "abertura": 1.3}))
	Malhas.jato(x.mundo, p, r * 1.35, 4.4, x.pal, _brasa(x, {"pende": rumo * 1.6}))
	x.lascas(p, r * 0.6, x.pal, {"qtd": 24, "tam": 0.42, "alto": 1.45, "dir": rumo * 0.5})
	Malhas.onda(x.mundo, p, rumo, 0.6, r * 1.8, PI, x.pal, {"vel": 13.0, "altura": 2.2, "corpo": 0.9, "fio": 0.1})
	Malhas.poeira(x.mundo, p, r, x.pal, {"qtd": 14, "sobe": 1.6})
	x.treme(p, 0.7)
	x.som("eco_rocha", p, 7.0, 0.82)
	x.som("pedra", p, 2.0, 0.6)


# ---------------------------------------------------------------- rugido: o vale inteiro responde

static func _carrega(x: Cena) -> void:
	x.avisos()
	var c := x.ponto()
	var no := Malhas.suspensas(x.mundo, c, 3.5, x.raio() * 0.85, x.pal, {"qtd": 30, "tam": 0.85, "alto": 3.6, "sobe": x.tempo * 0.8})
	_solta_se_parar(x, "pedras", no)
	# o ar é puxado para dentro, cada vez mais depressa
	var pal := _fantasma(x)
	for i in 4:
		Malhas.onda(x.preparo, c, Vector3.RIGHT, x.raio() * 0.95, 2.2, PI, pal, {"vel": 9.0 + 3.0 * i, "altura": 0.9 + 0.2 * i, "tomba": 0.9, "corpo": 0.4, "fio": 0.25, "dentes": 0.7, "atraso": x.tempo * [0.06, 0.32, 0.54, 0.72][i]})
	# o rugido ao contrário: enche até o instante em que ele solta (2,5 s de gravação)
	x.som("eco_puxa", c + Vector3(0, 9, 0), 6.0, 2.5 / maxf(0.5, x.tempo))


static func _rugido(x: Cena) -> void:
	var c := x.ponto()
	var ate := x.raio()
	var vel: float = x.zonas[0][Golpes.VEL]
	var pedras := x.guardado("pedras")
	if pedras != null:
		pedras.explodir(15.0)
	var pal := _fantasma(x)
	Malhas.clarao(x.mundo, c, ate * 0.4, x.pal, {"luz": 3.0, "dura": 0.5})
	for i in 3:
		Malhas.onda(x.mundo, c, Vector3.RIGHT, 1.2, ate + 0.5, PI, pal, {"vel": vel * (1.0 - 0.12 * i), "altura": 4.0 - 1.0 * i, "tomba": 0.8, "dentes": 0.5, "faixas": 3.0,
				"corpo": 0.92 - 0.15 * i, "fio": 0.8 - 0.25 * i, "atraso": 0.17 * i})
	# o chão sobe em três anéis conforme a onda passa
	var lista: Array = []
	for a in 3:
		var r: float = ate * [0.33, 0.63, 0.92][a]
		var n := C.n([12, 18, 24][a])
		for i in n:
			var g := TAU * (i + randf_range(-0.3, 0.3)) / n
			var d := Vector3(cos(g), 0, sin(g))
			var h: float = randf_range(0.9, 1.6) * [1.25, 1.05, 0.85][a]
			lista.append({"pos": c + d * r * randf_range(0.95, 1.05), "altura": h, "largura": h * randf_range(0.9, 1.3), "pende": d * randf_range(0.5, 0.9), "atraso": r / vel})
	Malhas.espinhos(x.mundo, lista, x.pal, {"vida": 0.45, "some": 0.5, "sobe": 0.1, "esfria": 0.3})
	for i in 6:
		var g := TAU * i / 6.0
		var q := x.no_chao(c + Vector3(cos(g), 0, sin(g)) * ate * 0.6)
		Malhas.poeira(x.mundo, q, 2.6, x.pal, {"qtd": 5, "atraso": ate * 0.6 / vel, "rumo": Vector3(cos(g), 0, sin(g)), "arco": 0.8, "anda": 5.0})
	x.treme(c, 0.95, 45.0)
	x.voz("furia", 9.0, 1.12)
	x.som("trovao", c, 1.0, 0.75)


# ---------------------------------------------------------------- ajudantes

## Pedras no ar que caem se o golpe não sair.
static func _solta_se_parar(x: Cena, nome: String, no: Node) -> void:
	if no == null:
		return
	x.guarda(nome, no)
	x.ao_parar(no, func(n: Node) -> void: n.call(&"cair"))


## Roda se o preparo for interrompido (e também no fim normal: quem chama confere se ainda há o que fazer). Adiado: na hora
## em que o preparo sai, o mundo não aceita peça nova, e a pedra que devia cair da mão sumia.
static func _ao_parar(x: Cena, c: Callable) -> void:
	if is_instance_valid(x.preparo):
		x.preparo.tree_exiting.connect(c, CONNECT_DEFERRED)


# ---------------------------------------------------------------- fúria: três batidas no peito, e a serra responde

const BATIDAS := [26.0, 35.0, 44.0]

## Cada batida no peito solta pó e levanta mais um pouco as pedras do chão.
static func _bate_no_peito(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var pedras: Array = []
	for i in 3:
		x.depois(x.quadro(BATIDAS[i]), func() -> void:
			var t := x.osso("peito")
			var p := t.origin + Vector3(0, 1.8, 0) + x.frente() * 2.0
			x.lascas(p, 0.7, x.pal, _rocha(x, {"qtd": 9, "tam": 0.26, "dir": x.frente() * 0.8, "vel": 7.0}))
			x.po("peito", 0.12, {"cor": _po(x), "tam": 2.2, "qtd": 14, "raio": 2.6, "casca": true, "vida": 0.6})
			pedras.append(Malhas.suspensas(x.mundo, c, 4.0 + 2.6 * i, 6.5 + 2.6 * i, x.pal, {"qtd": 11, "tam": 0.75, "alto": 4.6 - 0.8 * i, "sobe": 0.45}))
			Malhas.onda(x.mundo, c, Vector3.RIGHT, 1.6, 7.0 + 2.5 * i, PI, _fantasma(x), {"vel": 17.0, "altura": 0.8 + 0.25 * i, "corpo": 0.5, "fio": 0.2, "dentes": 0.6})
			x.treme(c, 0.18 + 0.08 * i, 36.0)
			x.som("colosso_passo", p, 7.0 + i, 1.35 - 0.12 * i)
			x.som("impacto_pesado", p, 2.0 + i, 0.72 - 0.06 * i))
	x.depois(x.tempo - 0.02, func() -> void:
		for n in pedras:
			if is_instance_valid(n):
				n.explodir(13.0))


## Os punhos no chão abrem o cânion em volta dele, e o eco levanta a beira mais duas vezes, cada vez mais longe e mais baixa.
static func _furia(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var f := x.frente()
	for l in [-1.0, 1.0]:
		var p := x.em_volta(l * 0.56, 5.6)
		Malhas.lajes(x.mundo, p, 2.4, x.pal, _brasa(x, {"ergue": 1.0, "inclina": 0.9, "vida": 1.5}))
		Malhas.jato(x.mundo, p, 2.6, 3.0, x.pal, _brasa(x))
	Malhas.clarao(x.mundo, c + f * 3.0, 5.0, x.pal, _brasa(x, {"luz": 3.0, "dura": 0.5, "brilho": 0.6}))
	for i in 7:
		var a := TAU * (i + 0.5) / 7.0 + randf_range(-0.18, 0.18)
		Malhas.fenda(x.mundo, x.em_volta(a, 1.8), x.em_volta(a + randf_range(-0.12, 0.12), randf_range(10.0, 14.0)), 2.0, x.pal,
				_brasa(x, {"abre": 0.32, "abertura": 1.3, "vida": 3.4, "esfria": 1.9, "fundura": 0.7}))
	for volta in 3:
		var r: float = [8.6, 12.2, 15.4][volta]
		var alto: float = [4.4, 2.5, 1.2][volta]
		var n := C.n([15, 20, 24][volta])
		var espera: float = [0.05, 0.4, 0.72][volta]
		var lista: Array = []
		for i in n:
			var a := TAU * (i + randf_range(-0.3, 0.3)) / n
			var q := x.em_volta(a, r * randf_range(0.93, 1.07))
			var fora := (q - c).normalized()
			var h: float = alto * randf_range(0.55, 1.15)
			lista.append({"pos": q, "altura": h, "largura": h * randf_range(0.42, 0.62), "pende": fora * randf_range(0.35, 0.75), "atraso": espera + randf_range(0.0, 0.08)})
		Malhas.espinhos(x.mundo, lista, x.pal, {"vida": 1.5 - 0.35 * volta, "some": 0.6, "sobe": 0.13, "esfria": 0.5})
		Malhas.onda(x.mundo, c, Vector3.RIGHT, r * 0.55, r + 1.5, PI, _fantasma(x), {"vel": 21.0, "altura": 2.8 - 0.8 * volta, "corpo": 0.8 - 0.18 * volta, "fio": 0.35, "dentes": 0.6, "atraso": maxf(0.0, espera - 0.12)})
		x.depois(espera, func() -> void:
			x.treme(c, [0.95, 0.5, 0.25][volta], 45.0)
			x.som("eco_rocha", c, 7.0 - 4.0 * volta, 0.72 + 0.16 * volta)
			if volta != 1:  # ruge, e o vale devolve
				x.voz("furia", 8.0 - 6.0 * volta, 0.92 + 0.04 * volta))
	Malhas.poeira(x.mundo, c, 8.0, x.pal, {"qtd": 20, "anda": 6.0, "tam": 3.2, "atraso": 0.06})


## Em fúria a brasa não cabe nele: lascas quentes caem do corpo e o chão racha onde ele pisa.
static func em_furia(x: Cena) -> void:
	var p := x.na_pele(["peito", "peito", "braco_d_a", "braco_e_a"].pick_random(), 2.4)
	x.lascas(p, 1.4, x.pal, _rocha(x, {"qtd": 7, "tam": 0.5, "vel": 3.5, "alto": 0.3}))
	Malhas.faiscas(x.mundo, p, 1.4, x.pal, {"qtd": 16, "vel": 4.5, "alto": 0.8, "largo": 0.1, "vida": 0.9, "gravidade": 7.0})
	x.po("peito", 0.6, {"cor": _po(x), "tam": 1.8, "qtd": 14, "vida": 1.1, "raio": 2.8, "casca": true, "cai": 3.5, "alfa": 0.5})
	Malhas.cratera(x.mundo, x.no_chao(x.osso(x.de_lado("pe")).origin), 2.2, x.pal, {"vida": 1.6, "esfria": 0.7, "abertura": 0.8, "brilho": 0.7})


# ---------------------------------------------------------------- engasga: o rugido volta para dentro

## Golpe nas costas no meio da carga: o ar que ele puxava entra todo de uma vez, o peito estufa e estoura para trás.
static func acontece(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var f := x.frente()
	var peito := x.osso("peito").origin
	x.som("eco_puxa", peito, 6.0, 2.2)
	Malhas.aneis(x.mundo, [{"pos": peito + f * 5.5, "eixo": -f, "de": 4.4, "ate": 0.7, "vida": 0.3}, {"pos": peito + f * 6.5, "eixo": -f, "de": 5.4, "ate": 0.9, "vida": 0.34, "atraso": 0.05}],
			x.pal, {"vel": 11.0, "cinta": 1.1, "corpo": 0.8, "cor": _po(x)})
	x.depois(0.3, func() -> void:
		var costas := x.osso("peito").origin + Vector3(0, 1.6, 0) - f * 2.6
		x.lascas(costas, 2.0, x.pal, _rocha(x, {"qtd": 24, "tam": 0.75, "vel": 10.0, "dir": -f, "alto": 0.7}))
		for i in 3:
			var p := x.na_pele(["peito", "braco_d_a", "braco_e_a"][i], 2.4)
			x.lascas(p, 1.8, x.pal, _rocha(x, {"qtd": 9, "tam": 0.95, "vel": 7.0, "alto": 0.8}))
			Malhas.faiscas(x.mundo, p, 2.2, x.pal, {"qtd": 14, "vel": 11.0, "alto": 0.8, "largo": 0.13, "vida": 0.7})
		x.po("cabeca", 0.6, {"cor": _po(x), "tam": 2.2, "qtd": 20, "vida": 1.2, "raio": 1.2, "cai": -2.0, "alfa": 0.6})
		Malhas.clarao(x.mundo, c, 6.0, x.pal, _brasa(x, {"luz": 3.0, "dura": 0.4, "brilho": 0.4}))
		x.po("peito", 0.7, {"cor": _po(x), "tam": 2.6, "qtd": 26, "vida": 1.2, "raio": 2.8, "casca": true, "cai": 2.0, "alfa": 0.6})
		Malhas.cratera(x.mundo, c, 4.6, x.pal, _brasa(x, {"vida": 2.6, "esfria": 0.7, "abertura": 0.9, "brilho": 0.55}))
		Malhas.poeira(x.mundo, c, 5.0, x.pal, {"qtd": 14, "tam": 2.8, "dura": 1.4, "sobe": 1.2, "cor": _po(x)})
		x.voz("voz", 7.0, 1.3)
		x.som("eco_rocha", costas, 8.0, 1.1)
		x.treme(c, 0.6, 40.0))


# ---------------------------------------------------------------- morte: as pedras se largam, e o eco do último rugido as desfaz

## Onde cada pedra dele bate no chão no clipe "morrer": [quadro, para o lado "d" (m), para a frente (m), raio do pó (m), tremor].
## Medido por tools/blender/impactos_morte.py: refazer se o clipe mudar.
const CAI := [
	[116, 1.6, 1.7, 2.3, 0.42],  # perna_d_b + perna_d_a, 9 m/s
	[121, 1.9, 0.3, 2.0, 0.34],  # pe_d, 8 m/s
	[124, 2.8, 4.8, 2.4, 0.22],  # mao_d, 5 m/s
	[124, -1.4, 1.1, 2.3, 0.25],  # perna_e_a + perna_e_b + pe_e, 6 m/s
	[127, -5.6, 1.2, 2.8, 0.24],  # braco_e_b, 4 m/s
	[129, -0.0, 3.2, 2.9, 0.60],  # quadril + perna_d_a + perna_d_b + perna_e_b + pe_d, 17 m/s
	[130, 5.1, 1.0, 2.8, 0.34],  # braco_d_b, 6 m/s
	[130, -0.1, 8.2, 1.3, 0.25],  # cabeca + queixo, 10 m/s
	[132, 3.4, 8.5, 1.6, 0.39],  # agulha_d1, 12 m/s
	[134, -6.6, 3.7, 0.9, 0.21],  # agulha_e2, 11 m/s
	[138, 6.6, 3.4, 1.2, 0.30],  # agulha_d2, 12 m/s
	[139, -6.9, 6.0, 1.3, 0.34],  # agulha_e1, 13 m/s
	[142, 2.4, 9.0, 1.6, 0.10],  # agulha_d1, 3 m/s
	[143, 5.7, 6.2, 2.9, 0.60],  # ombreira_d + agulha_d3, 11 m/s
	[145, -3.7, 8.7, 2.9, 0.60],  # ombreira_e, 11 m/s
	[145, -2.1, 0.3, 2.2, 0.22],  # perna_d_b, 5 m/s
	[146, 0.0, 11.6, 2.9, 0.60],  # peito + arco_c, 8 m/s
	[147, -6.6, 3.1, 2.6, 0.33],  # braco_e_a, 6 m/s
	[149, -1.8, 4.0, 2.5, 0.60],  # arco_e + perna_d_a, 13 m/s
	[149, 5.1, 2.6, 2.5, 0.29],  # braco_d_a, 6 m/s
	[153, 1.9, 3.4, 2.4, 0.43],  # arco_d, 9 m/s
	[158, -1.0, 15.1, 2.9, 0.31],  # peito, 4 m/s
	[165, -3.7, 8.4, 2.1, 0.16],  # perna_e_b, 4 m/s
	[168, -1.4, 12.1, 2.7, 0.33],  # coluna, 6 m/s
]
const MONTE := 195.0  # quadro em que a última pedra para

static func morre(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var f := x.frente()
	x.voz("voz", 4.0, 0.8)
	x.depois(x.quadro(30), func() -> void: _tomba_pesado(x, x.em_volta(0.0, 1.2), 3.0, 0.6))
	x.depois(x.quadro(46), func() -> void: _tomba_pesado(x, x.no_chao(x.osso("mao_d").origin), 1.9, 0.35))
	x.depois(x.quadro(49), func() -> void: _tomba_pesado(x, x.no_chao(x.osso("mao_e").origin), 1.9, 0.35))
	# o último rugido, para o céu
	x.depois(x.quadro(60), func() -> void:
		x.voz("morte", 9.0)
		x.treme(c, 0.3, 40.0))
	# apaga a brasa que segurava as pedras: o pó escorre das juntas e elas se largam, do arco para os pés
	x.pele_vai("apaga", 0.0, 1.0, 0.8, x.quadro(86))
	x.depois(x.quadro(90), func() -> void:
		x.some_o_resto()
		x.som("mg_muralha", c + Vector3(0, 5, 0), 2.0, 0.62)
		x.po("peito", 1.1, {"cor": _po(x), "tam": 2.4, "qtd": 34, "vida": 1.2, "raio": 3.0, "casca": true, "cai": 5.0, "alfa": 0.55}))
	for q: Array in CAI:
		x.depois(x.quadro(q[0]), func() -> void: _cai(x, c + f * float(q[2]) + Vector3(f.z, 0, -f.x) * float(q[1]), q[3], q[4]))
	var meio := x.no_chao(c + f * 5.0)
	x.depois(x.quadro(134), func() -> void:
		Malhas.poeira(x.mundo, meio, 6.0, x.pal, {"qtd": 18, "tam": 4.6, "dura": 2.6, "sobe": 2.4, "anda": 5.0, "de": 4.0, "alfa": 0.55, "calor": 0.0, "cor": _po(x)}))
	# o rugido volta do fundo do vale, e o que resta dele vira cascalho
	var volta := x.quadro(MONTE) + 1.1
	x.depois(volta, func() -> void:
		x.voz("morte", 0.0, 0.86)
		for i in 3:
			Malhas.onda(x.mundo, meio, Vector3.RIGHT, 17.0, 2.5, PI, _fantasma(x), {"vel": 13.0, "altura": 1.7 - 0.35 * i, "tomba": 0.9, "corpo": 0.6, "fio": 0.3, "dentes": 0.6, "faixas": 2.0, "atraso": 0.2 * i}))
	x.quebra(volta + 0.95, 1.5, {"de": f * 5.0, "corre": 14.0, "racha": 0.4, "acaso": 0.3, "vai": Vector3(1.0, 1.2, 1.8), "some": 3.2, "mingua": 0.8,
			"dentro": Color(_rocha(x)["cor_a"]).lightened(0.08), "miolo": _rocha(x, {"achata": 0.72})})
	x.depois(volta + 1.35, func() -> void:
		Malhas.poeira(x.mundo, meio, 7.0, x.pal, {"qtd": 20, "tam": 3.8, "dura": 2.4, "sobe": 1.6, "anda": 3.5, "de": 4.5, "alfa": 0.6, "calor": 0.0, "cor": _po(x)})
		x.lascas(meio + Vector3(0, 1.2, 0), 4.0, x.pal, _rocha(x, {"qtd": 26, "tam": 0.4, "vel": 5.0, "alto": 0.6}))
		x.treme(meio, 0.35, 36.0)
		x.som("eco_rocha", meio, 5.0, 0.9)
		x.som("mg_muralha", meio, 1.0, 0.8))
	C.depois(x.mundo, volta + 6.6, x.chefe.queue_free)


## Uma pedra do corpo dele que chega ao chão em `p`.
static func _cai(x: Cena, p: Vector3, r: float, forca: float) -> void:
	p = x.no_chao(p)
	if r > 1.7:
		Malhas.lajes(x.mundo, p, r * 0.9, x.pal, {"ergue": 0.35 + 0.15 * r, "inclina": 0.6, "vida": 3.2, "calor": 0.0})
	Malhas.poeira(x.mundo, p, r, x.pal, {"qtd": 5 + int(r * 2.0), "sobe": 0.9, "calor": 0.0, "cor": _po(x)})
	x.lascas(p + Vector3(0, 0.4, 0), r * 0.5, x.pal, _rocha(x, {"qtd": 4 + int(r * 2.0), "tam": 0.12 + 0.09 * r, "vel": 4.0 + r}))
	x.treme(p, forca, 34.0)
	x.som("pedra", p, -2.0 + 2.0 * r, 1.15 - 0.17 * r)
	if r > 1.7:
		x.som("eco_rocha", p, 1.0 + 1.5 * r, 1.0 - 0.09 * r)


## Joelho ou punho de pedra que cai de peso morto.
static func _tomba_pesado(x: Cena, p: Vector3, r: float, forca: float) -> void:
	Malhas.lajes(x.mundo, p, r, x.pal, {"ergue": 0.5 + 0.2 * r, "inclina": 0.6, "vida": 1.6, "calor": 0.0})
	Malhas.jato(x.mundo, p, r * 1.2, r * 0.8, x.pal, {"duplo": false, "calor": 0.0})
	Malhas.poeira(x.mundo, p, r * 1.3, x.pal, {"qtd": 9})
	x.treme(p, forca)
	x.som("eco_rocha", p, 5.0, 0.72)
	x.som("pedra", p, 0.0, 0.65)
