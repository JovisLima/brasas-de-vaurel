## Ergue um andar das Fendas Profundas a partir da planta sorteada (fundo_planta.gd): plataformas redondas com piso em anéis,
## pontes, muretas, enfeites, luzes, correntes, a cidade na névoa lá embaixo, a Ferida e as colisões. SÓ CENÁRIO: inimigos,
## baús e regras são do fendas_profundas.gd. A imagem de referência é a 2-mapa.jpg, aprovada pelo usuário em 29/12/2026.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const ChaoScript = preload("res://scripts/chao.gd")
const Planta = preload("res://scripts/fundo_planta.gd")

## Nos arquivos, de tamanho 1: raio e altura do lugar onde se pisa.
const PLATAFORMA := {"raio": 0.437, "alto": 0.588}
const PONTE := {"alto": 0.149, "larga": 0.21, "z": 1.0}
const MURETA_ALTURA := 1.25
const MURETA_COMPRIDA := 2.75
const FUNDO := -46.0
const CAMADA_FERIDA := 1 << 11
## Triângulos de cada peça repetida, longe da câmera como ela sempre está.
const TRIS := {"fun_mureta": 1300}
## Cor de cada andar: a névoa vai do azul-tinta ao vermelho da Ferida; `forca` é o brilho dela lá embaixo.
const LUZ := [
	{"nevoa": Color(0.118, 0.165, 0.235), "ambiente": Color(0.62, 0.72, 0.9), "forca": 1.0},
	{"nevoa": Color(0.075, 0.15, 0.2), "ambiente": Color(0.5, 0.68, 0.84), "forca": 0.85},
	{"nevoa": Color(0.115, 0.18, 0.18), "ambiente": Color(0.64, 0.78, 0.74), "forca": 1.15},
	{"nevoa": Color(0.17, 0.122, 0.142), "ambiente": Color(0.84, 0.7, 0.7), "forca": 1.45},
	{"nevoa": Color(0.2, 0.1, 0.105), "ambiente": Color(0.9, 0.68, 0.6), "forca": 1.8},
]
## Penumbra: o que clareia as plataformas são as lanternas.
const AMBIENTE := 0.32
const LUAR := 0.16
const COR_PEDRA := Color(0.7, 0.68, 0.63)
const COR_LANTERNA := Color(1.0, 0.72, 0.38)
const COR_CRISTAL := Color(1.0, 0.34, 0.24)
## Casas do atlas das lajotas (4 x 4): a do friso de bronze.
const FRISO := 14

static var _elo: TorusMesh = null
static var _piso: StandardMaterial3D = null
static var _bronze: StandardMaterial3D = null
static var _bloco: StandardMaterial3D = null
static var _halo: StandardMaterial3D = null

var planta: Dictionary
var solo: StaticBody3D
var luz: Dictionary


static func erguer(pai: Node3D, p: Dictionary, onde := Vector3.ZERO) -> Node3D:
	var a: Node3D = load("res://scripts/fundo_andar.gd").new()
	a.name = "Andar%d" % p["andar"]
	a.planta = p
	a.luz = LUZ[p["andar"] - 1]
	a.position = onde
	pai.add_child(a)
	return a


func _ready() -> void:
	solo = StaticBody3D.new()
	add_child(solo)
	_plataformas()
	_calcar()
	_desenho()
	_pontes()
	_beiras()
	_enfeites()
	_entulho()
	_correntes()
	_cidade()


## O sorteio dos detalhes que não mudam o jogo (mureta que falta, lajota rachada, torres) também sai da semente.
func _sorteio(sal: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([planta["semente"], planta["andar"], sal])
	return r


func _por(arquivo: String, onde: Array, cor := COR_PEDRA) -> Array:
	if onde.is_empty() or not ResourceLoader.exists("res://assets/modelos/tripo/%s.glb" % arquivo):
		return []
	var antes := get_child_count()
	Modelos.multi(self, "tripo/" + arquivo, onde, cor, int(TRIS.get(arquivo, 0)))
	return get_children().slice(antes)


## O clarão da Ferida só pega estes, por baixo: em cima das plataformas ele passaria pelo chão.
func _por_baixo(nos: Array) -> void:
	for no in nos:
		no.layers |= CAMADA_FERIDA


static func _rumo(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


# ---------------------------------------------------------------- chão

func _plataformas() -> void:
	var r := _sorteio("plataformas")
	var l: Array = []
	for s in planta["salas"]:
		var k: float = (s["raio"] + 0.1) / PLATAFORMA["raio"]
		# as largas não ficam mais fundas na mesma medida: o cone pesaria demais
		var alto := k * lerpf(1.0, 0.72, clampf((s["raio"] - 8.0) / 9.0, 0.0, 1.0))
		l.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3(k, alto, k)), s["meio"] - Vector3(0, PLATAFORMA["alto"] * alto + 0.03, 0)))
		var forma := CylinderShape3D.new()
		forma.radius = s["raio"] + 0.3
		forma.height = 2.0
		Util.collider(solo, forma, s["meio"] - Vector3(0, 1, 0))
		# as lanternas juntas: quem está em cima fica no quente, e o abismo em volta, no azul
		_luz(self, s["meio"] + Vector3(0, 6.5, 0), COR_LANTERNA, 0.36 * s["raio"], s["raio"] * 1.5 + 3.0)
	_por_baixo(_por("fun_plataforma", l))


## O piso em anéis: lajota por lajota, cada uma com um pedaço da pintura e um tom, em volta da rosa dos ventos de bronze.
func _calcar() -> void:
	var r := _sorteio("piso")
	var rosa := SurfaceTool.new()
	rosa.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in planta["salas"]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var miolo := clampf(s["raio"] * 0.21, 1.8, 3.4)
		_anel(st, r, s["meio"], 0.0, miolo * 0.42)
		_anel(st, r, s["meio"], miolo * 0.42, miolo)
		if s["tipo"] != "descanso":
			var lado := miolo * 1.12
			var giro := Basis(Vector3.UP, r.randf() * TAU)
			for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
				rosa.set_normal(Vector3.UP)
				rosa.set_uv(q)
				rosa.add_vertex(s["meio"] + giro * Vector3(q.x * 2.0 - 1.0, 0, q.y * 2.0 - 1.0) * lado + Vector3(0, 0.034, 0))
		var fora: float = s["raio"] + 0.25
		var aneis := roundi((fora - miolo) / 1.12)
		var larga := (fora - miolo) / aneis
		var friso := aneis - 2  # o anel de bronze divide a roda da luta da passagem da beira
		var de := miolo
		for i in aneis:
			if i == friso:
				_anel(st, r, s["meio"], de, de + 0.36, FRISO)
				_anel(st, r, s["meio"], de + 0.36, de + larga)
			else:
				_anel(st, r, s["meio"], de, de + larga, -1, 0.07 if i == aneis - 1 else 0.0)
			de += larga
		st.generate_tangents()
		_malha(st.commit(), _material_piso())
	_malha(rosa.commit(), _material_rosa())


## Uma volta de lajotas entre os raios `a` e `b`. `casa`: a do atlas (-1 = pedra sorteada). `falta`: chance de a lajota ter caído.
func _anel(st: SurfaceTool, r: RandomNumberGenerator, meio: Vector3, a: float, b: float, casa := -1, falta := 0.0) -> void:
	var mr := (a + b) / 2.0
	var quantas := maxi(4, roundi(TAU * mr / (r.randf_range(1.15, 1.75) if casa < 0 else 1.44)))
	var de := r.randf() * TAU
	for i in quantas:
		var c := casa
		if c < 0:
			c = r.randi() % 15
			if c == FRISO:
				c = 15
			if r.randf() < falta:
				continue
		var u0 := r.randi() % 2 if casa < 0 else 0
		var v0 := r.randi() % 2 if casa < 0 else 0
		var tom := r.randf_range(0.82, 1.08) if casa < 0 else 1.0
		var cor := Color(tom, tom * r.randf_range(0.93, 0.97), tom * r.randf_range(0.8, 0.9)) if casa < 0 else Color.WHITE
		var partes := maxi(1, ceili(TAU * mr / quantas / 0.75))
		for k in partes:
			var f0 := float(k) / partes
			var f1 := float(k + 1) / partes
			var q: Array = []
			for par in [[f0, 0.0], [f1, 0.0], [f1, 1.0], [f0, 1.0]]:
				var ang: float = de + TAU * (i + par[0]) / quantas
				var uv := Vector2(absf(u0 - par[0]), absf(v0 - par[1])) * 0.988 + Vector2.ONE * 0.006
				q.append([meio + _rumo(ang) * lerpf(a, b, par[1]) + Vector3(0, 0.02, 0), (Vector2(c % 4, c / 4) + uv) / 4.0])
			for j in [0, 2, 1, 0, 3, 2]:
				st.set_normal(Vector3.UP)
				st.set_color(cor)
				st.set_uv(q[j][1])
				st.add_vertex(q[j][0])


func _malha(m: Mesh, mat: Material) -> void:
	var no := MeshInstance3D.new()
	no.mesh = m
	no.material_override = mat
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)


static func _material_piso() -> StandardMaterial3D:
	if _piso == null:
		_piso = StandardMaterial3D.new()
		_piso.albedo_texture = ChaoScript.com_mipmaps("res://assets/texturas/chao/fundo_lajotas.jpg")
		_piso.normal_enabled = true
		_piso.normal_texture = ChaoScript.com_mipmaps("res://assets/texturas/chao/fundo_lajotas_n.jpg")
		_piso.normal_scale = 0.8
		_piso.vertex_color_use_as_albedo = true
		_piso.cull_mode = BaseMaterial3D.CULL_DISABLED
		_piso.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		ArteFosca.foscar(_piso)
	return _piso


static func _material_rosa() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = ChaoScript.com_mipmaps("res://assets/texturas/chao/fundo_rosa.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	ArteFosca.foscar(m)
	return m


## O desenho a giz da Irmã Calada, sempre de pé para a câmera (tools/desenhos_da_irma.py).
func _desenho() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = ChaoScript.com_mipmaps("res://assets/texturas/chao/fundo_desenho_%d.png" % planta["andar"])
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.render_priority = 1  # por cima da rosa de bronze
	ArteFosca.foscar(m)
	# um resto de brilho: na penumbra dos andares o giz ainda se lê
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.22
	var p := PlaneMesh.new()
	p.size = Vector2.ONE * float(Planta.DESENHO[planta["andar"] - 1])
	var no := MeshInstance3D.new()
	no.name = "Desenho"
	no.mesh = p
	no.material_override = m
	no.position = planta["desenho"]["pos"] + Vector3(0, 0.05, 0)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)


func _pontes() -> void:
	var r := _sorteio("pontes")
	var l: Array = []
	for t in planta["pontes"]:
		var vao: float = t["de"].distance_to(t["ate"])
		var meio: Vector3 = (t["de"] + t["ate"]) / 2.0
		var giro := Basis(Vector3.UP, atan2(t["d"].x, t["d"].z))
		var comprida := vao + 2.2
		var alto: float = Planta.PONTE_LARGURA / PONTE["larga"] * 0.9
		l.append(Transform3D(giro * Basis.from_scale(Vector3(Planta.PONTE_LARGURA / PONTE["larga"], alto, comprida / PONTE["z"])), meio - Vector3(0, PONTE["alto"] * alto + 0.02, 0)))
		var forma := BoxShape3D.new()
		forma.size = Vector3(Planta.PONTE_LARGURA, 2.0, vao + 3.0)
		Util.collider(solo, forma, meio - Vector3(0, 1, 0)).basis = giro
		var lado := BoxShape3D.new()
		lado.size = Vector3(0.6, 4.0, vao + 1.2)
		for k in [-1.0, 1.0]:
			Util.collider(solo, lado, meio + giro * Vector3(k * (Planta.PONTE_LARGURA / 2.0 - 0.1), 2.0, 0)).basis = giro
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tabuleiro(st, r, meio, giro, vao + 0.6)
		st.generate_tangents()
		_malha(st.commit(), _material_piso())
	_por_baixo(_por("fun_ponte_arcos", l))


## As lajotas da ponte, em fiadas desencontradas.
func _tabuleiro(st: SurfaceTool, r: RandomNumberGenerator, meio: Vector3, giro: Basis, comprida: float) -> void:
	var fiadas := roundi(comprida / 1.25)
	var meia := Planta.PONTE_LARGURA / 2.0 - 0.42
	for i in fiadas:
		var z0 := -comprida / 2.0 + comprida * i / fiadas
		var z1 := z0 + comprida / fiadas
		var cortes: Array = [-meia, -meia * 0.36 + r.randf_range(-0.3, 0.3), meia * 0.36 + r.randf_range(-0.3, 0.3), meia] if i % 2 == 0 else [-meia, r.randf_range(-0.4, 0.4), meia]
		for k in cortes.size() - 1:
			var c := r.randi() % FRISO
			var tom := r.randf_range(0.82, 1.06)
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_normal(Vector3.UP)
				st.set_color(Color(tom, tom * 0.95, tom * 0.86))
				st.set_uv((Vector2(c % 4, c / 4) + Vector2(q[0], q[1]) * 0.988 + Vector2.ONE * 0.006) / 4.0)
				st.add_vertex(meio + giro * Vector3(cortes[k + q[0]], 0.028, z0 if q[1] == 0 else z1))


# ---------------------------------------------------------------- beira

## Mureta em volta, menos nas bocas das pontes. Umas caíram; a colisão invisível fica, para ninguém despencar.
func _beiras() -> void:
	var r := _sorteio("beiras")
	var l: Array = []
	for s in planta["salas"]:
		var raio: float = s["raio"]
		var meia_boca := asin((Planta.PONTE_LARGURA / 2.0 + 0.05) / raio)
		var bocas: Array = s["bocas"].duplicate()
		bocas.sort()
		for i in bocas.size():
			var de: float = bocas[i] + meia_boca
			var ate: float = (bocas[i + 1] if i + 1 < bocas.size() else bocas[0] + TAU) - meia_boca
			var quantas := maxi(1, roundi((ate - de) * raio / MURETA_COMPRIDA))
			var passo := (ate - de) / quantas
			var corda := 2.0 * raio * sin(passo / 2.0)
			var caiu := 0
			for k in quantas:
				var a := de + passo * (k + 0.5)
				var giro := Basis(Vector3.UP, -a)  # comprida em Z no arquivo, com o X para fora
				var pos: Vector3 = s["meio"] + _rumo(a) * raio * cos(passo / 2.0)
				var forma := BoxShape3D.new()
				forma.size = Vector3(0.6, 4.0, corda + 0.35)
				Util.collider(solo, forma, pos + Vector3(0, 2, 0)).basis = giro
				# as faltas vêm em trechos, como onde a beira desabou
				if caiu > 0:
					caiu -= 1
					continue
				if r.randf() < 0.13 and k > 0:
					caiu = r.randi_range(0, 2)
					continue
				var alt := MURETA_ALTURA / 0.464
				l.append(Transform3D(giro * Basis.from_scale(Vector3(alt * 1.1, alt * r.randf_range(0.94, 1.04), corda * 1.06)), pos + _rumo(a) * 0.45 - Vector3(0, 0.08, 0)))
	_por("fun_mureta", l)


func _enfeites() -> void:
	var halos: Array = []
	for o in planta["pecas"]:
		if not ResourceLoader.exists("res://assets/modelos/tripo/%s.glb" % o["nome"]):
			continue
		var no := Tripo.peca(self, o["nome"], o["alt"], o["pos"], o["giro"], 0)
		if o["corpo"] > 0.0:
			var forma := CylinderShape3D.new()
			forma.radius = o["corpo"]
			forma.height = 4.0
			Util.collider(solo, forma, o["pos"] + Vector3(0, 2, 0))
		match o["nome"]:
			"fun_lanterna":
				_luz(no, Vector3(0, o["alt"] * 0.72, 0), COR_LANTERNA, 3.4, 9.0)
				halos.append(Transform3D(Basis.from_scale(Vector3.ONE * 2.6), o["pos"] + Vector3(0, o["alt"] * 0.72, 0)))
			"fun_cristal":
				_luz(no, Vector3(0, 1.3, 0), COR_CRISTAL, 1.8, 8.0)
			"fun_arcada":
				for x in [-0.4, 0.0, 0.4]:
					var pilar := CylinderShape3D.new()
					pilar.radius = 0.6
					pilar.height = 4.0
					Util.collider(solo, pilar, o["pos"] + Basis(Vector3.UP, o["giro"]) * Vector3(x * o["alt"], 2, 0))
			"fun_ancora":
				_elos.append([no.position + Vector3(0, o["alt"] * 0.97, 0), Vector3.UP, 26, 0.62])
	_brilhos(halos)
	if planta.has("poco"):
		var poco := Tripo.objeto(_no(planta["poco"]["pos"]), "fun_poco", Vector3(4.2, 0, 0), 0.0, 0)
		var forma := CylinderShape3D.new()
		forma.radius = 2.1
		forma.height = 3.0
		Util.collider(solo, forma, planta["poco"]["pos"] + Vector3(0, 1.5, 0))
		_luz(poco.get_parent(), Vector3(0, 1.8, 0), Color(0.45, 0.8, 1.0), 2.6, 10.0)
	# o arco marca a boca da ponte do chefe
	for t in planta["pontes"]:
		if t["b"] == planta["chefe"] or t["a"] == planta["chefe"]:
			var fora: bool = t["b"] == planta["chefe"]
			var d: Vector3 = t["d"] if fora else -t["d"]
			Tripo.objeto(_no((t["de"] if fora else t["ate"]) - d * 0.6), "fun_arco", Vector3(0, 6.4, 0), atan2(d.x, d.z) + PI / 2.0, 0)


## O miolo aceso das lanternas.
func _brilhos(onde: Array) -> void:
	if onde.is_empty():
		return
	if _halo == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.16, 0.42, 1.0])
		g.colors = PackedColorArray([Color(1.0, 0.9, 0.66), Color(0.95, 0.6, 0.24), Color(0.24, 0.12, 0.04), Color.BLACK])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_halo = StandardMaterial3D.new()
		_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_halo.billboard_keep_scale = true
		_halo.disable_fog = true
		_halo.albedo_texture = t
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = onde.size()
	for i in onde.size():
		mm.set_instance_transform(i, onde[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = _halo
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.sorting_offset = 2.0
	add_child(no)


func _no(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	return n


func _luz(pai: Node3D, pos: Vector3, cor: Color, forca: float, alcance: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = cor
	l.light_energy = forca
	l.omni_range = alcance
	l.distance_fade_enabled = true
	l.distance_fade_begin = 34.0
	l.distance_fade_length = 10.0
	pai.add_child(l)


## Blocos caídos da mureta, encostados na beira: não têm colisão e nenhum passa do joelho.
func _entulho() -> void:
	var r := _sorteio("entulho")
	var l: Array = []
	for s in planta["salas"]:
		for monte in r.randi_range(4, 7):
			var a := r.randf() * TAU
			if s["bocas"].any(func(b): return absf(angle_difference(b, a)) < 4.0 / s["raio"]):
				continue
			for i in r.randi_range(2, 5):
				var t := r.randf_range(0.22, 0.62)
				var pos: Vector3 = s["meio"] + _rumo(a + r.randf_range(-1.3, 1.3) / s["raio"]) * (s["raio"] - r.randf_range(0.2, 1.5) * (1.2 - t))
				var giro := Basis.from_euler(Vector3(r.randf_range(-0.25, 0.25), r.randf() * TAU, r.randf_range(-0.25, 0.25)))
				l.append(Transform3D(giro * Basis.from_scale(Vector3(t * r.randf_range(1.0, 1.5), t * 0.7, t)), pos + Vector3(0, t * 0.27, 0)))
	if l.is_empty():
		return
	if _bloco == null:
		_bloco = _material_piso().duplicate()
		_bloco.uv1_scale = Vector3(0.75, 0.5, 1.0)  # um quarto da folha por face da caixa: uma lajota
		_bloco.albedo_color = Color(0.95, 0.88, 0.77)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = _bloco
	add_child(no)


# ---------------------------------------------------------------- correntes

## [de onde sai, para onde vai, quantos elos, metros entre eles]
var _elos: Array = []


## Correntes gigantes: do lado de cima da tela elas sobem até o escuro; do lado da câmera descem com um peso na ponta, para
## não passar na frente da luta.
func _correntes() -> void:
	var r := _sorteio("correntes")
	var pesos: Array = []
	for s in planta["salas"]:
		var quantas := 3 if s["raio"] < 11.0 else 5
		var de := r.randf() * TAU
		for i in quantas:
			var a := de + TAU * i / quantas + r.randf_range(-0.2, 0.2)
			if s["bocas"].any(func(b): return absf(angle_difference(b, a)) < 4.2 / s["raio"]):
				continue
			if planta.has("porta") and s["id"] == planta["chefe"] and absf(angle_difference(planta["porta"]["ang"], a)) < 6.6 / s["raio"]:
				continue
			var pos: Vector3 = s["meio"] + _rumo(a) * (s["raio"] + 0.75)
			if sin(a) < -0.2:
				_elos.append([pos + Vector3(0, -1.6, 0), (Vector3.UP + _rumo(a) * 0.06).normalized(), 34, 1.25])
			else:
				var n := r.randi_range(9, 16)
				_elos.append([pos + Vector3(0, -0.9, 0), Vector3.DOWN, n, 1.25])
				pesos.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU) * Basis.from_scale(Vector3.ONE * 4.6), pos - Vector3(0, 0.9 + n * 1.25 + 4.3, 0)))
	if not _elos.is_empty():
		if _elo == null:
			_elo = TorusMesh.new()
			_elo.inner_radius = 0.17
			_elo.outer_radius = 0.33
			_elo.rings = 14
			_elo.ring_segments = 6
		if _bronze == null:
			_bronze = StandardMaterial3D.new()
			_bronze.albedo_color = Color(0.2, 0.2, 0.17)
			# some de mansinho quando fica entre a câmera e a luta
			_bronze.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			_bronze.distance_fade_min_distance = 13.0
			_bronze.distance_fade_max_distance = 19.0
			ArteFosca.foscar(_bronze)
		var total := 0
		for e in _elos:
			total += e[2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _elo
		mm.instance_count = total
		var j := 0
		for e in _elos:
			var eixo := Basis(Quaternion(Vector3.UP, e[1])) if e[1] != Vector3.DOWN else Basis.IDENTITY
			for i in e[2]:
				var b := eixo * Basis(Vector3.UP, PI / 2.0 * (i % 2)) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.8, 1.0, 1.35) * (e[3] / 0.62))
				mm.set_instance_transform(j, Transform3D(b, e[0] + e[1] * e[3] * (i + 0.5)))
				j += 1
		var no := MultiMeshInstance3D.new()
		no.multimesh = mm
		no.material_override = _bronze
		add_child(no)
		_por_baixo([no])
	_por_baixo(_por("fun_peso", pesos))


# ---------------------------------------------------------------- a cidade e a Ferida

func _cidade() -> void:
	var r := _sorteio("cidade")
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for s in planta["salas"]:
		lo = lo.min(s["meio"] - Vector3.ONE * s["raio"])
		hi = hi.max(s["meio"] + Vector3.ONE * s["raio"])
	var meio := (lo + hi) / 2.0
	var raio := maxf(hi.x - lo.x, hi.z - lo.z) / 2.0 + 75.0
	var postos := {"fun_torre": [], "fun_aqueduto": []}
	var passo := 17.0
	var n := ceili(raio / passo)
	for ix in range(-n, n + 1):
		for iz in range(-n, n + 1):
			var pos := Vector3(meio.x + (ix + r.randf_range(-0.36, 0.36)) * passo, 0, meio.z + (iz + r.randf_range(-0.36, 0.36)) * passo)
			var quem := r.randf()
			var alto := r.randf_range(24.0, 40.0)
			if pos.distance_to(meio) > raio or quem < 0.2:
				continue
			# longe das plataformas uma ou outra passa da altura de quem luta; perto, o topo fica bem embaixo
			var perto := INF
			for s in planta["salas"]:
				perto = minf(perto, s["meio"].distance_to(pos) - s["raio"])
			for t in planta["pontes"]:
				perto = minf(perto, Planta._ate_a_ponte(t, pos) - 2.0)
			var teto := -13.0 if perto < 9.0 else (-8.0 if perto < 26.0 else 6.0)
			if perto >= 24.0 and r.randf() < 0.35:
				alto *= 1.5
			var pe := minf(FUNDO, teto - alto)
			var giro := Basis(Vector3.UP, r.randi() % 4 * PI / 2.0 + r.randf_range(-0.25, 0.25))
			if quem < 0.74:
				postos["fun_torre"].append(Transform3D(giro * Basis.from_scale(Vector3(alto * r.randf_range(0.9, 1.35), alto, alto * r.randf_range(0.9, 1.35))), pos + Vector3(0, pe, 0)))
			else:
				var k := alto * 0.95
				postos["fun_aqueduto"].append(Transform3D(giro * Basis.from_scale(Vector3(k, k, k)), pos + Vector3(0, minf(FUNDO + 2.0, teto - k), 0)))
	for nome in postos:
		for no in _por(nome, postos[nome]):
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			no.lod_bias = 6.0  # a simplificação automática derrete as torres
			no.material_override = _tinta(preload("res://shaders/cidade_funda.gdshader"), raio, _pintura(no))
	var p := PlaneMesh.new()
	p.size = Vector2(raio, raio) * 2.6
	var mar := MeshInstance3D.new()
	mar.mesh = p
	mar.material_override = _tinta(preload("res://shaders/ferida.gdshader"), raio * 1.3, null)
	mar.position = Vector3(meio.x, FUNDO + 4.0, meio.z)
	mar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mar)
	_chamas(r, meio, raio)
	# clarão que sobe do fundo e pega a rocha por baixo das plataformas
	var sobe := DirectionalLight3D.new()
	sobe.light_color = COR_CRISTAL
	sobe.light_energy = 0.8 * float(luz["forca"])
	sobe.rotation_degrees = Vector3(83, 20, 0)
	sobe.light_cull_mask = CAMADA_FERIDA
	add_child(sobe)


func _pintura(no: Node) -> Texture2D:
	var m = no.material_override if no.material_override != null else (no.multimesh.mesh.surface_get_material(0) if no is MultiMeshInstance3D else null)
	return m.albedo_texture if m is BaseMaterial3D else null


func _tinta(sh: Shader, raio: float, pintura: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ruido", ArteFosca.ruido())
	m.set_shader_parameter("nevoa", luz["nevoa"])
	m.set_shader_parameter("forca", luz["forca"])
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("origem", global_position)
	if pintura != null:
		m.set_shader_parameter("cor", pintura)
	return m


## Colunas de fogo que sobem entre as torres, em grupos apertados, onde a Ferida se abre.
func _chamas(r: RandomNumberGenerator, meio: Vector3, raio: float) -> void:
	var l: Array = []
	var ruido := ArteFosca.ruido().get_image()
	for i in 900:
		if l.size() > 150.0 * float(luz["forca"]):
			break
		var c := meio + _rumo(r.randf() * TAU) * raio * 0.85 * sqrt(r.randf())
		if ruido != null and ruido.get_pixel(posmod(int(c.x / 150.0 * ruido.get_width()), ruido.get_width()), posmod(int(c.z / 150.0 * ruido.get_height()), ruido.get_height())).r < 0.55:
			continue
		var a := r.randf() * PI
		# a do meio do grupo é a mais alta
		var pico := r.randf_range(24.0, 40.0)
		var quantas := r.randi_range(3, 5)
		for k in quantas:
			var fora := absf(k - (quantas - 1) / 2.0) / (quantas / 2.0)
			var alto := pico * (1.0 - 0.55 * fora) * r.randf_range(0.85, 1.1)
			var pos := c + _rumo(a) * ((k - (quantas - 1) / 2.0) * r.randf_range(1.8, 2.8))
			l.append(Transform3D(Basis(Vector3.UP, -a + r.randf_range(-0.5, 0.5)) * Basis.from_scale(Vector3(r.randf_range(3.6, 6.0), alto, 1)), pos + Vector3(0, FUNDO + 3.0 + alto / 2.0, 0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = l.size()
	for i in l.size():
		mm.set_instance_transform(i, l[i])
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.material_override = _tinta(preload("res://shaders/chama_ferida.gdshader"), raio, null)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
