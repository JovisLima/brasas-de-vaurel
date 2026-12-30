## Desenhos e sons das Fendas Profundas. Só visual: roda em cada máquina (fendas_profundas.gd chama aqui e, pela rede, nos
## convidados). Tudo sai das peças de sempre (vfx_malhas, festa); as cores são as da arte aprovada: bronze, osso, azul-tinta e o
## coral da Ferida.
extends RefCounted

const Util = preload("res://scripts/util.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")
const Orbe = preload("res://scripts/orbe_vfx.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const Elementos = preload("res://scripts/vfx_elementos.gd")

const CIMA := Vector3.UP
const BRONZE := {"nucleo": Color(1.0, 0.93, 0.74), "energia": Color(0.86, 0.66, 0.32), "borda": Color(0.22, 0.17, 0.09), "fumaca": Color(0.36, 0.33, 0.27),
	"acento": Color(0.55, 0.72, 0.6), "aviso": Color(1.0, 0.8, 0.42), "queimado": Color(0.09, 0.07, 0.04), "materia": "bronze"}
const FERIDA := {"nucleo": Color(1.0, 0.82, 0.7), "energia": Color(1.0, 0.36, 0.26), "borda": Color(0.3, 0.06, 0.07), "fumaca": Color(0.28, 0.2, 0.22),
	"acento": Color(1.0, 0.55, 0.42), "aviso": Color(1.0, 0.4, 0.3), "queimado": Color(0.1, 0.03, 0.04), "materia": "sombra"}
const METAL := {"nucleo": Color(1.0, 0.93, 0.62), "energia": Color(1.0, 0.66, 0.2), "borda": Color(0.62, 0.24, 0.05), "fumaca": Color(0.3, 0.26, 0.23),
	"acento": Color(1.0, 0.74, 0.3), "aviso": Color(1.0, 0.6, 0.2), "queimado": Color(0.07, 0.04, 0.03), "materia": "lodo",
	"materia_a": Color(0.3, 0.09, 0.02), "materia_b": Color(0.85, 0.34, 0.07), "materia_c": Color(1.0, 0.74, 0.28)}
const TINTA := {"nucleo": Color(0.78, 0.92, 1.0), "energia": Color(0.38, 0.6, 0.74), "borda": Color(0.05, 0.09, 0.14), "fumaca": Color(0.16, 0.2, 0.27),
	"acento": Color(0.6, 0.82, 0.9), "queimado": Color(0.03, 0.04, 0.07), "materia": "sombra"}

static var _elo: TorusMesh = null
static var _ferro: StandardMaterial3D = null
static var _vidro: StandardMaterial3D = null


static func _corrente(raiz: Node, de: Vector3, ate: Vector3, dura: float, puxa := false) -> void:
	if not C.ok(raiz):
		return
	if _elo == null:
		_elo = TorusMesh.new()
		_elo.inner_radius = 0.08
		_elo.outer_radius = 0.17
		_elo.rings = 10
		_elo.ring_segments = 5
		_ferro = StandardMaterial3D.new()
		_ferro.albedo_color = Color(0.42, 0.38, 0.28)
		_ferro.roughness = 0.7
		_ferro.metallic = 0.5
	var n := clampi(int(de.distance_to(ate) / 0.24), 2, 48)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _elo
	mm.instance_count = n
	var d := (ate - de).normalized()
	var lado := d.cross(CIMA).normalized()
	for i in n:
		var b := Basis(d * 1.5, lado, d.cross(lado)) if i % 2 == 0 else Basis(d * 1.5, d.cross(lado), -lado)
		mm.set_instance_transform(i, Transform3D(b, d * de.distance_to(ate) * (i + 0.5) / n))
	var no := MultiMeshInstance3D.new()
	no.name = "Gancho"
	no.multimesh = mm
	no.material_override = _ferro
	raiz.add_child(no)
	no.global_position = de
	# sai da mão até a ponta e volta recolhendo
	no.scale = Vector3(0.05, 0.05, 0.05)
	var tw := no.create_tween()
	tw.tween_property(no, "scale", Vector3.ONE, 0.09)
	if puxa:  # volta junto com quem ela pegou
		tw.tween_property(no, "scale", Vector3.ONE * 0.22, dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	else:
		tw.tween_interval(maxf(0.05, dura - 0.3))
		tw.tween_property(no, "scale", Vector3(0.05, 0.05, 0.05), 0.2)
	tw.tween_callback(no.queue_free)


## Golpe de sino: a roda no chão avisa e, em `tempo`, a onda do som corre de `ri` até `re`.
static func badalada(raiz: Node, pos: Vector3, ri: float, re: float, tempo: float) -> void:
	Elementos.aviso(raiz, pos, "terra", tempo, {"ri": ri, "re": re})
	raiz.get_tree().create_timer(tempo, false).timeout.connect(func() -> void:
		Fx.play_em("mg_badalada", pos, 2.0, 0.04, 0.62)
		if not Inimigos.vale(raiz, pos, re):
			return
		for i in 2:
			K.aro(raiz, Transform3D(Basis.IDENTITY, pos + CIMA * (0.3 + 0.7 * i)), maxf(0.4, ri), re - 0.4 * i, BRONZE,
					{"pontas": "onda", "fundo": 0.2, "largura": (re - ri) * (0.55 - 0.15 * i), "some": 0.45, "dupla": 1.0, "abaula": 0.3, "atraso": 0.05 * i})
		M.poeira(raiz, pos, re, BRONZE, {"qtd": C.n(int(8 + re * 1.6)), "de": maxf(0.6, ri), "anda": (re - ri) * 0.8, "tam": 1.1, "alfa": 0.7, "sobe": 0.5})
		M.faiscas(raiz, pos + CIMA * 0.3, re * 0.8, BRONZE, {"qtd": C.n(int(8 + re * 1.5)), "alto": 1.0, "vida": 0.6, "vel": 4.0}))


## A faixa no chão por onde o gancho vai passar.
static func mira(raiz: Node, de: Vector3, ponta: Vector3, meia: float, tempo: float) -> void:
	var d := ponta - de
	M.aviso(raiz, PackedFloat32Array([1, de.x, de.z, atan2(d.z, d.x), Vector2(d.x, d.z).length(), meia, meia]), tempo, BRONZE, {"desenho": 12, "y": de.y + 0.02})
	Fx.play_em("carga", de, -8.0, 0.05, 0.7)


static func gancho(raiz: Node, de: Vector3, ate: Vector3, pegou: bool) -> void:
	Fx.play_em("metal", de, 0.0, 0.08, 0.75)
	if not Inimigos.vale(raiz, de, 10.0):
		return
	_corrente(raiz, de + CIMA * 0.9, ate + CIMA * 0.8, 0.5 if pegou else 0.35, pegou)
	if pegou:
		Fx.play_em("acerto", ate, 0.0)
		M.faiscas(raiz, ate + CIMA * 0.9, 0.5, BRONZE, {"qtd": C.n(12), "alto": 0.8, "vida": 0.5, "vel": 3.0})


## Roda no chão que vai fechar em alguém (a algema do Carcereiro).
static func cerco(raiz: Node, pos: Vector3, raio: float, tempo: float) -> void:
	M.aviso(raiz, PackedFloat32Array([0, pos.x, pos.z, 0, raio, 0, 0]), tempo, BRONZE, {"desenho": 12, "y": pos.y + 0.02})
	Fx.play_em("metal", pos, -8.0, 0.05, 0.6)


static func algema(raiz: Node, pos: Vector3) -> void:
	Fx.play_em("bate_porta", pos, 0.0, 0.05, 1.3)
	if not Inimigos.vale(raiz, pos, 2.0):
		return
	M.aro(raiz, pos + CIMA * 0.15, 1.1, BRONZE, {"de": 1.5, "pula": 0.3, "vida": 1.3, "quebra": 0.9})
	M.faiscas(raiz, pos + CIMA * 0.4, 0.7, BRONZE, {"qtd": C.n(14), "alto": 0.7, "vida": 0.6, "vel": 2.6})


## Metal derretido no chão.
static func poca(raiz: Node, pos: Vector3, raio: float, vida: float) -> void:
	Fx.play_em("acende", pos, -2.0, 0.08, 0.7)
	Fx.play_em("mae_lodo_jorro", pos, -10.0, 0.08, 1.4)
	M.poca(raiz, pos + CIMA * 0.03, raio, METAL, {"vida": vida, "seca": 1.6, "bolhas": 0.55, "calor": 1.0, "abre": 0.3})
	if not Inimigos.vale(raiz, pos, raio):
		return
	M.faiscas(raiz, pos + CIMA * 0.2, raio * 0.6, METAL, {"qtd": C.n(18), "alto": 1.4, "vida": 0.8, "vel": 3.4})
	var no := C.temporario(raiz, pos + CIMA * 0.7, "BrilhoDoMetal", vida)
	if no != null and not C.baixa():
		C.luz(no, Vector3.ZERO, METAL["energia"], 1.6, raio * 2.6, vida)


## Uma batida do sininho da Sineta.
static func toque(raiz: Node, pos: Vector3) -> void:
	Fx.play_em("mg_badalada", pos, 2.0, 0.03, 1.7)
	if Inimigos.vale(raiz, pos, 3.0):
		M.aneis(raiz, [{"pos": pos + CIMA * 1.4, "de": 0.2, "ate": 2.6, "vida": 0.5}], BRONZE, {"cinta": 0.5, "corpo": 0.6, "torto": 0.5})


## O alarme deu certo: o som corre o andar.
static func alarme(raiz: Node, pos: Vector3, raio: float) -> void:
	Fx.play_em("sino", pos, 4.0, 0.02, 1.25)
	if Inimigos.vale(raiz, pos, raio):
		Festa.badalada(raiz, pos, BRONZE["energia"], minf(raio, 9.0), 1.6)


## O Coro canta: letras de sino acendem no chão até onde a voz chega.
static func canto(raiz: Node, pos: Vector3, raio: float, tempo: float) -> void:
	Fx.play_em("silencio_voz", pos, -4.0, 0.04, 1.5)
	if not Inimigos.vale(raiz, pos, raio):
		return
	M.friso(raiz, pos, raio, FERIDA, {"vel": raio / tempo, "dura": tempo, "torto": 0.6})
	var aros: Array = []
	for i in 3:
		aros.append({"pos": pos + CIMA * 2.0, "de": 0.3, "ate": 3.0, "vida": 0.7, "atraso": tempo * 0.3 * i})
	M.aneis(raiz, aros, FERIDA, {"cinta": 0.6, "corpo": 0.5, "torto": 0.3})


## Quem ouviu o canto até o fim.
static func ouviu(raiz: Node, quem: Array) -> void:
	for q: Vector3 in quem:
		if Inimigos.vale(raiz, q, 1.5):
			M.faiscas(raiz, q + CIMA * 0.5, 0.8, FERIDA, {"qtd": C.n(12), "alto": 1.3, "gravidade": -1.0, "vida": 0.9, "vel": 2.0})
	if not quem.is_empty():
		Fx.play_em("mg_coragem", quem[0], -5.0, 0.05, 0.7)


## A bolha de vidro que o Vidreiro sopra em volta de `e`; some sozinho ou em `quebra`.
static func vidro(e: Node3D, tam: float, dura: float) -> void:
	if not C.ok(e):
		return
	if _vidro == null:
		_vidro = StandardMaterial3D.new()
		_vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_vidro.albedo_color = Color(0.45, 0.72, 0.9, 0.16)
		_vidro.emission_enabled = true
		_vidro.emission = Color(0.3, 0.5, 0.7)
		_vidro.emission_energy_multiplier = 0.35
		_vidro.rim_enabled = true
		_vidro.rim = 1.0
		_vidro.rim_tint = 0.2
		_vidro.roughness = 0.15
	var velho := e.get_node_or_null("Vidro")
	if velho != null:
		velho.free()
	var mi := MeshInstance3D.new()
	mi.name = "Vidro"
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 24
	s.rings = 12
	mi.mesh = s
	mi.material_override = _vidro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, tam * 0.85, 0)
	mi.scale = Vector3.ONE * 0.1
	e.add_child(mi)
	Fx.play_em("mg_gelo", e.global_position, -8.0, 0.05, 1.5)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(tam * 0.85, tam * 1.05, tam * 0.85), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.1, dura - 0.6))
	tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.3)
	tw.tween_callback(mi.queue_free)


static func vidro_quebra(raiz: Node, pos: Vector3, e) -> void:
	if e != null and is_instance_valid(e) and e.has_node("Vidro"):
		e.get_node("Vidro").queue_free()
	Fx.play_em("orbe_cristal", pos, 3.0, 0.05, 0.6)
	if Inimigos.vale(raiz, pos, 2.0):
		M.estilhacos(raiz, pos + CIMA, 0.9, TINTA, {"qtd": C.n(14), "tam": 0.22, "vel": 4.5, "alto": 1.1, "vida": 0.9, "forma": "caco"})


## O golpe bateu na porta do Porteiro.
static func porta(raiz: Node, pos: Vector3, de: Vector3) -> void:
	Fx.play_em("portao_golpe", pos, -2.0, 0.1, 1.4)
	if Inimigos.vale(raiz, pos, 2.0):
		var d := (de - pos)
		d.y = 0.0
		M.faiscas(raiz, pos + CIMA * 1.3 + d.normalized() * 1.1, 0.35, BRONZE, {"qtd": C.n(10), "alto": 0.6, "vida": 0.4, "vel": 3.6})


## A Cicatriz se parte em duas.
static func racha(raiz: Node, pos: Vector3) -> void:
	Fx.play_em("terra_brota", pos, 0.0, 0.08, 1.3)
	if not Inimigos.vale(raiz, pos, 3.0):
		return
	M.clarao(raiz, pos + CIMA * 0.05, 1.8, FERIDA, {"dura": 0.35})
	M.estilhacos(raiz, pos + CIMA * 0.6, 0.8, FERIDA, {"qtd": C.n(12), "tam": 0.2, "vel": 4.0, "alto": 1.0, "vida": 0.9, "forma": "lasca"})
	M.poeira(raiz, pos, 1.6, FERIDA, {"qtd": C.n(12), "alfa": 0.55, "calor": 0.3})


## Alguém some na sombra ou sai dela.
static func sombra(raiz: Node, pos: Vector3, some: bool) -> void:
	Fx.play_em("sombra", pos, -4.0, 0.08, 0.9 if some else 1.2)
	if Inimigos.vale(raiz, pos, 2.0):
		M.poeira(raiz, pos, 1.3, TINTA, {"qtd": C.n(16), "alfa": 0.7, "sobe": 1.3, "calor": 0.0})


## A Enguia passa pela beira.
static func beira(raiz: Node, pos: Vector3) -> void:
	Fx.play_em("pedra", pos, 0.0, 0.08, 0.8)
	if Inimigos.vale(raiz, pos, 2.0):
		M.poeira(raiz, pos, 1.6, TINTA, {"qtd": C.n(16), "alfa": 0.6, "sobe": 1.0, "calor": 0.0})
		M.estilhacos(raiz, pos, 1.0, TINTA, {"qtd": C.n(8), "tam": 0.24, "vel": 3.2, "alto": 1.0, "vida": 0.9, "forma": "lasca"})


## As luzes da Mãe das Iscas: a primeira é a dela e treme; as outras duas são só luz.
static func iscas(raiz: Node, luzes: Array, tempo: float) -> void:
	for i in luzes.size():
		var no := C.temporario(raiz, luzes[i] + CIMA * 0.8, "Isca", tempo)
		if no == null:
			return
		var o := Orbe.criar(no, "xp", {"cor": Color(0.62, 0.95, 0.9), "escala": 2.6})
		if i == 0:
			var tw := o.create_tween().set_loops(int(tempo / 0.16))
			tw.tween_property(o, "position", Vector3(0.12, 0.05, 0), 0.08)
			tw.tween_property(o, "position", Vector3(-0.12, 0, 0), 0.08)
