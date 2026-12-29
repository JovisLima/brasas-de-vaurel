## Ergue um andar das Fendas Profundas a partir da planta sorteada (fundo_planta.gd): lajes, pontes, muretas, enfeites, luzes, a
## Ferida no fundo do abismo e as colisões. SÓ CENÁRIO: inimigos, baús e regras são do fendas_profundas.gd.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const ChaoScript = preload("res://scripts/chao.gd")
const Planta = preload("res://scripts/fundo_planta.gd")

const LAJE := Planta.LAJE
## Nos arquivos, de tamanho 1: altura do lugar onde se pisa e medidas da peça.
const PISO := {"alto": 0.441, "x": 0.913, "z": 0.998}
const PONTE := {"alto": 0.31, "x": 0.336, "z": 0.999}
const PONTE_LARGURA := 4.4
const MURETA_ALTURA := 1.25
const FUNDO := -34.0
## Triângulos de cada peça repetida, longe da câmera como ela sempre está.
const TRIS := {"fun_piso": 2600, "fun_ponte": 3000, "fun_mureta": 1300}
## Cor do ar em cada andar: do azul-tinta ao vermelho da Ferida. `forca` é o brilho dela lá embaixo.
const LUZ := [
	{"ar": Color(0.045, 0.062, 0.095), "ambiente": Color(0.62, 0.72, 0.92), "forca": 1.0},
	{"ar": Color(0.028, 0.045, 0.07), "ambiente": Color(0.5, 0.64, 0.86), "forca": 1.15},
	{"ar": Color(0.05, 0.07, 0.075), "ambiente": Color(0.62, 0.76, 0.76), "forca": 1.35},
	{"ar": Color(0.075, 0.045, 0.07), "ambiente": Color(0.8, 0.64, 0.74), "forca": 1.7},
	{"ar": Color(0.1, 0.035, 0.045), "ambiente": Color(0.92, 0.64, 0.58), "forca": 2.2},
]
## A pedra clara do Tripo estoura perto das lanternas: desce até o tom do calçamento.
const COR_PEDRA := Color(0.74, 0.7, 0.66)
const COR_LANTERNA := Color(1.0, 0.82, 0.52)
const COR_CRISTAL := Color(1.0, 0.34, 0.24)

static var _elo: TorusMesh = null
static var _piso: ShaderMaterial = null

var planta: Dictionary
var solo: StaticBody3D


static func erguer(pai: Node3D, p: Dictionary, onde := Vector3.ZERO) -> Node3D:
	var a: Node3D = load("res://scripts/fundo_andar.gd").new()
	a.name = "Andar%d" % p["andar"]
	a.planta = p
	a.position = onde
	pai.add_child(a)
	return a


func _ready() -> void:
	solo = StaticBody3D.new()
	add_child(solo)
	_lajes()
	_calcar()
	_pontes()
	_beiras()
	_enfeites()
	_ferida()


## O sorteio dos detalhes que não mudam o jogo (giro da laje, mureta que falta) também sai da semente.
func _sorteio(sal: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([planta["semente"], planta["andar"], sal])
	return r


func _por(arquivo: String, onde: Array) -> void:
	Modelos.multi(self, "tripo/" + arquivo, onde, COR_PEDRA, int(TRIS.get(arquivo, 0)))


func _lajes() -> void:
	var r := _sorteio("lajes")
	var l: Array = []
	var forma := BoxShape3D.new()
	forma.size = Vector3(LAJE, 2.0, LAJE)
	for s in planta["salas"]:
		for v in s["lajes"]:
			var pos: Vector3 = Planta.lugar(v)
			var folga := LAJE + 0.12
			var b := Basis(Vector3.UP, r.randi() % 4 * PI / 2.0) * Basis.from_scale(Vector3(folga / PISO["x"], LAJE, folga / PISO["z"]))
			# só a do medalhão fica no nível do pé; as outras descem para o anel delas sumir debaixo do calçamento
			var desce := 0.0 if v == _medalhao(s) else 0.12
			l.append(Transform3D(b, pos - Vector3(0, PISO["alto"] * LAJE + desce, 0)))
			Util.collider(solo, forma, pos - Vector3(0, 1, 0))
	_por("fun_piso", l)


## As lajes do Tripo têm a beira torta e o mesmo desenho: lado a lado, viram um tabuleiro com frestas. Por cima vai um calçamento
## só para a plataforma inteira; a beira de pedra fica à mostra, e no meio um medalhão de bronze.
func _calcar() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for s in planta["salas"]:
		var medalhao := _medalhao(s)
		for v in s["lajes"]:
			if v == medalhao:
				continue
			var c: Vector3 = Planta.lugar(v)
			var a := Vector2(c.x, c.z) - Vector2.ONE * LAJE / 2.0
			var b := a + Vector2.ONE * LAJE
			for d in Planta.LADOS:
				# recua na beira do abismo; entra um pouco na laje do medalhão, que é menor que o quadrado dela
				var recuo := 0.0 if planta["dono"].has(v + d) else 0.55
				if v + d == medalhao:
					recuo = -0.55
				if d.x > 0:
					b.x -= recuo
				elif d.x < 0:
					a.x += recuo
				elif d.y > 0:
					b.y -= recuo
				else:
					a.y += recuo
			for q in [a, Vector2(b.x, a.y), b, a, b, Vector2(a.x, b.y)]:
				st.add_vertex(Vector3(q.x, 0.02, q.y))
	var no := MeshInstance3D.new()
	no.mesh = st.commit()
	no.material_override = _material_piso()
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)


## A laje do meio, que mostra o anel de bronze (fora de alcance, se a plataforma não tem uma).
func _medalhao(s: Dictionary) -> Vector2i:
	var v: Vector2i = Planta.laje_de(s["meio"])
	var no_meio: bool = s["lajes"].has(v) and Planta.lugar(v).distance_to(s["meio"]) < 0.5
	return v if no_meio and s["tipo"] not in ["descanso", "tesouro"] else Vector2i(9999, 9999)


static func _material_piso() -> ShaderMaterial:
	if _piso == null:
		_piso = ShaderMaterial.new()
		_piso.shader = preload("res://shaders/cobble_paving_painterly.gdshader")
		_piso.set_shader_parameter("textura", ChaoScript.com_mipmaps("res://assets/texturas/chao/fundo.jpg"))
		_piso.set_shader_parameter("escala_pedras", 13.0)
		for k in ["quant_terra", "quant_musgo", "forca_contato", "tingir_pedra", "forca_anti_repeticao"]:
			_piso.set_shader_parameter(k, 0.0)
	return _piso


func _pontes() -> void:
	var l: Array = []
	var comprimento := LAJE * Planta.VAO + 0.7
	var forma := BoxShape3D.new()
	forma.size = Vector3(PONTE_LARGURA, 2.0, LAJE * Planta.VAO)
	var lado := BoxShape3D.new()
	lado.size = Vector3(0.6, 4.0, LAJE * Planta.VAO)
	for t in planta["pontes"]:
		var meio: Vector3 = (Planta.lugar(t["lajes"][0]) + Planta.lugar(t["lajes"][-1])) / 2.0
		var giro := Basis(Vector3.UP, PI / 2.0 if t["d"].x != 0 else 0.0)
		var alt := comprimento * 0.8
		l.append(Transform3D(giro * Basis.from_scale(Vector3(PONTE_LARGURA / PONTE["x"], alt, comprimento / PONTE["z"])), meio - Vector3(0, PONTE["alto"] * alt - 0.02, 0)))
		Util.collider(solo, forma, meio - Vector3(0, 1, 0)).basis = giro
		for k in [-1.0, 1.0]:
			Util.collider(solo, lado, meio + giro * Vector3(k * (PONTE_LARGURA / 2.0 - 0.1), 2.0, 0)).basis = giro
	_por("fun_ponte", l)


## Mureta em toda beira que dá para o abismo. Umas caíram; a colisão invisível fica, para ninguém despencar.
func _beiras() -> void:
	var r := _sorteio("beiras")
	var l: Array = []
	var forma := BoxShape3D.new()
	forma.size = Vector3(LAJE, 4.0, 0.6)
	var meia := BoxShape3D.new()
	meia.size = Vector3((LAJE - PONTE_LARGURA) / 2.0 + 0.3, 4.0, 0.6)
	for s in planta["salas"]:
		for v in s["lajes"]:
			for d in Planta.LADOS:
				var dono: int = planta["dono"].get(v + d, -99)
				if dono >= 0:
					continue
				var giro := Basis(Vector3.UP, 0.0 if d.x != 0 else PI / 2.0)  # a mureta é comprida em Z no arquivo
				var beira: Vector3 = Planta.lugar(v) + Vector3(d.x, 0, d.y) * (LAJE / 2.0 - 0.35)
				if dono != -99:
					# boca da ponte: só os dois cantos
					for k in [-1.0, 1.0]:
						Util.collider(solo, meia, beira + giro * Vector3(0, 2, k * (LAJE + PONTE_LARGURA) / 4.0)).basis = giro * Basis(Vector3.UP, PI / 2.0)
					continue
				Util.collider(solo, forma, beira + Vector3(0, 2, 0)).basis = giro * Basis(Vector3.UP, PI / 2.0)
				if r.randf() < 0.22:
					continue
				var alt := MURETA_ALTURA / 0.464
				l.append(Transform3D(giro * Basis.from_scale(Vector3(alt * 1.1, alt, LAJE * 0.985)), beira - Vector3(0, 0.05, 0)))
	_por("fun_mureta", l)


func _enfeites() -> void:
	for o in planta["pecas"]:
		var no := Tripo.peca(self, o["nome"], o["alt"], o["pos"], o["giro"], 0)
		var forma := CylinderShape3D.new()
		forma.radius = {"fun_lanterna": 0.45, "fun_estatua": 1.2, "fun_sino_caido": 1.4, "fun_ancora": 1.15}.get(o["nome"], 0.42 * float(o["alt"]))
		forma.height = 3.0
		Util.collider(solo, forma, o["pos"] + Vector3(0, 1.5, 0))
		match o["nome"]:
			"fun_lanterna":
				_luz(no, Vector3(0, o["alt"] * 0.72, 0), COR_LANTERNA, 1.5, 12.0)
			"fun_cristal":
				_luz(no, Vector3(0, 1.3, 0), COR_CRISTAL, 1.6, 8.0)
			"fun_ancora":
				_corrente(no.position + Vector3(0, o["alt"] * 0.97, 0))
	if planta.has("poco"):
		var poco := Tripo.objeto(_no(planta["poco"]["pos"]), "fun_poco", Vector3(3.6, 0, 0), 0.0, 0)
		var forma := CylinderShape3D.new()
		forma.radius = 1.8
		forma.height = 3.0
		Util.collider(solo, forma, planta["poco"]["pos"] + Vector3(0, 1.5, 0))
		_luz(poco.get_parent(), Vector3(0, 1.8, 0), Color(0.45, 0.8, 1.0), 2.6, 9.0)
	# o arco marca a boca da ponte do chefe
	for t in planta["pontes"]:
		if t["b"] == planta["chefe"] or t["a"] == planta["chefe"]:
			var fora: bool = t["b"] == planta["chefe"]
			var d: Vector2i = t["d"] if fora else -t["d"]
			var boca: Vector2i = t["lajes"][0 if fora else -1]
			var onde: Vector3 = Planta.lugar(boca) - Vector3(d.x, 0, d.y) * (LAJE / 2.0 - 0.4)
			Tripo.objeto(_no(onde), "fun_arco", Vector3(0, 6.4, 0), 0.0 if d.x != 0 else PI / 2.0, 0)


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


## Corrente que sobe da peça para o escuro: a cidade está pendurada nelas.
func _corrente(de: Vector3) -> void:
	if _elo == null:
		_elo = TorusMesh.new()
		_elo.inner_radius = 0.17
		_elo.outer_radius = 0.33
		_elo.rings = 14
		_elo.ring_segments = 6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _elo
	mm.instance_count = 26
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 2.0 * (i % 2)) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(0.8, 1.0, 1.35)), Vector3(0, 0.62 * i, 0)))
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.235, 0.21)
	ArteFosca.foscar(m)
	no.material_override = m
	no.position = de
	add_child(no)


func _ferida() -> void:
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for v in planta["dono"]:
		lo = lo.min(Vector2(v))
		hi = hi.max(Vector2(v))
	var meio := (lo + hi) / 2.0 * LAJE
	var raio := (hi - lo).length() * LAJE / 2.0 + 70.0
	var p := PlaneMesh.new()
	p.size = Vector2(raio, raio) * 2.0
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ferida.gdshader")
	m.set_shader_parameter("ruido", ArteFosca.ruido())
	m.set_shader_parameter("forca", LUZ[planta["andar"] - 1]["forca"])
	m.set_shader_parameter("cor_ar", LUZ[planta["andar"] - 1]["ar"])
	m.set_shader_parameter("raio", raio)
	var no := MeshInstance3D.new()
	no.mesh = p
	no.material_override = m
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.position = Vector3(meio.x, FUNDO, meio.y)
	add_child(no)
	# clarão que sobe do fundo e pega a rocha por baixo das lajes
	var sobe := DirectionalLight3D.new()
	sobe.light_color = COR_CRISTAL
	sobe.light_energy = 0.3 * float(LUZ[planta["andar"] - 1]["forca"])
	sobe.rotation_degrees = Vector3(78, 20, 0)
	add_child(sobe)
