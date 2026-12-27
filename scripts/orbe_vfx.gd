## Orbe: a bolha de luz com um símbolo facetado girando dentro. É o visual de TUDO o que cai no chão para ser
## pego (drops.gd), dos lumes das ruínas e das peças de artefato. Só visual, sem luz de verdade nem partículas
## paradas: bolha (orbe.gdshader), símbolo (orbe_malhas.gd + orbe_miolo.gdshader), luz no chão
## (orbe_chao.gdshader) e cauda quando voa (orbe_rastro.gdshader). Giro, balanço e brilho moram nos shaders:
## parada no chão ela não gasta CPU.
##   var o := OrbeVfx.criar(pai, "xp")          # o meio da bolha fica ALTO m acima do pai
##   o.nascer()                                  # pula para fora e abre; o.crescer() = juntou mais
##   OrbeVfx.estourar(main, pos, "xp", 1.0)      # alguém pegou
extends Node3D

const C = preload("res://scripts/vfx_camadas.gd")
const Malhas = preload("res://scripts/orbe_malhas.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const BOLHA = preload("res://scripts/orbe.gdshader")
const MIOLO = preload("res://scripts/orbe_miolo.gdshader")
const CHAO = preload("res://scripts/orbe_chao.gdshader")
const RASTRO = preload("res://scripts/orbe_rastro.gdshader")

## Raio da bolha e altura do meio dela, em metros (com o pai em escala 1).
const RAIO := 0.3
const ALTO := 0.5
## Cor da luz de cada coisa. O que não está em MAGICO ganha uma bolha mais discreta.
const CORES := {"xp": Color(0.15, 0.85, 1.0), "brasa": Color(1.0, 0.38, 0.05), "gelo": Color(0.45, 0.72, 1.0), "enxofre": Color(0.98, 0.82, 0.05),
	"sal": Color(0.82, 0.88, 1.0), "cristal_sal": Color(1.0, 0.6, 0.62), "cristal_eco": Color(0.66, 0.42, 1.0), "ambar": Color(1.0, 0.62, 0.1),
	"cinza": Color(0.64, 0.42, 0.95), "obsidiana": Color(0.5, 0.26, 0.95), "ferro": Color(0.95, 0.56, 0.36), "pedra": Color(0.84, 0.8, 0.7),
	"madeira": Color(0.9, 0.64, 0.36), "carne": Color(1.0, 0.42, 0.34), "la": Color(0.96, 0.9, 0.74), "couro": Color(0.9, 0.6, 0.36),
	"pele_neve": Color(0.72, 0.88, 1.0), "peixe": Color(0.5, 0.8, 0.95), "enguia": Color(0.5, 0.95, 0.75), "escama": Color(0.45, 0.82, 1.0),
	"fio": Color(1.0, 0.5, 0.16), "junco": Color(0.66, 0.88, 0.34), "seiva_lodo": Color(0.55, 0.85, 0.25)}
const PADRAO := Color(0.95, 0.72, 0.42)
const MAGICO := ["xp", "brasa", "gelo", "enxofre", "sal", "cristal_sal", "cristal_eco", "ambar", "cinza", "obsidiana", "escama", "fio", "seiva_lodo", "lume", ""]
## Raiozinhos em volta do símbolo (o resto das mágicas: 0,45).
const RAIOS := {"enxofre": 1.0, "xp": 0.6, "sal": 0.15, "cristal_sal": 0.15, "gelo": 0.2, "ambar": 0.0, "seiva_lodo": 0.0}
## Símbolos que já enchem a bolha (os outros crescem um pouco) e os chatos, que balançam em vez de girar.
const CHEIOS := ["xp", "gelo", "sal", "cristal_sal", "lume"]
const CHATOS := ["carne", "couro", "pele_neve", "peixe", "enguia", "junco"]

var tipo := ""
var cor := Color.WHITE
var _fase := 0.0
var _alto := ALTO
var _cheia := Vector3.ONE
var _tw: Tween
var _rastro: MeshInstance3D
var _antes := Vector3.INF
static var _mats := {}
static var _quadro: QuadMesh
static var _caixa: BoxMesh


## Opções: "cor" (a da CORES, se faltar), "pos", "escala", "chao" (false = sem luz no chão), "miolo" (false = só a
## bolha). O chão fica na altura do pai.
static func criar(pai: Node3D, qual: String, op: Dictionary = {}) -> Node3D:
	var o = (load("res://scripts/orbe_vfx.gd") as GDScript).new()
	o._montar(qual, op)
	pai.add_child(o)
	return o


static func cor_de(qual: String) -> Color:
	return CORES.get(qual, PADRAO)


func _montar(qual: String, op: Dictionary) -> void:
	name = "Orbe"
	tipo = qual
	cor = op.get("cor", cor_de(qual))
	position = op.get("pos", Vector3(0, ALTO, 0))
	scale = Vector3.ONE * float(op.get("escala", 1.0))
	_alto = position.y
	_cheia = scale
	_fase = randf()
	if op.get("miolo", true):
		_peca(Malhas.de(qual), _material("miolo", qual, cor), "Miolo")
	_peca(_plano(), _material("bolha", qual, cor), "Bolha")
	if op.get("chao", true):
		if _caixa == null:
			_caixa = BoxMesh.new()
			_caixa.size = Vector3(1.6, 1.2, 1.6)
		_peca(_caixa, _material("chao", qual, cor), "Chao").position.y = -_alto / _cheia.y


static func _plano() -> QuadMesh:
	if _quadro == null:
		_quadro = QuadMesh.new()
		_quadro.size = Vector2.ONE
	return _quadro


func _peca(m: Mesh, mat: Material, nome: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 0.6  # os shaders viram e balançam a malha: a caixa dela não acompanha
	mi.set_instance_shader_parameter("fase", _fase)
	add_child(mi)
	return mi


static func _material(parte: String, qual: String, c: Color) -> ShaderMaterial:
	var chave := parte + qual + c.to_html()
	if _mats.has(chave):
		return _mats[chave]
	var m := ShaderMaterial.new()
	var viva := PortalVfx.viva(c) if c.s > 0.3 else c
	var clara := PortalVfx.clara(viva) if c.s > 0.3 else c.lerp(Color.WHITE, 0.6)
	var funda := Color.from_hsv(viva.h, minf(viva.s + 0.25, 0.95), 0.16)
	var magico := qual in MAGICO
	match parte:
		"miolo":
			m.shader = MIOLO
			m.set_shader_parameter("raio", RAIO * (1.0 if qual in CHEIOS else 1.22))
			m.set_shader_parameter("balanca", 1.0 if qual in CHATOS else 0.0)
			m.set_shader_parameter("aresta", clara)
			if qual == "lume":
				m.set_shader_parameter("tinta", viva.lerp(clara, 0.4))
		"bolha":
			m.shader = BOLHA
			m.set_shader_parameter("energia", PortalVfx.energia())
			m.set_shader_parameter("raio", RAIO)
			m.set_shader_parameter("cor", viva)
			m.set_shader_parameter("cor_clara", clara)
			m.set_shader_parameter("cor_funda", funda)
			m.set_shader_parameter("magia", 1.0 if magico else 0.25)
			m.set_shader_parameter("raios", float(RAIOS.get(qual, 0.45)) if magico else 0.0)
			m.render_priority = 1
		"chao":
			m.shader = CHAO
			m.set_shader_parameter("raio", RAIO * 2.3)
			m.set_shader_parameter("cor", viva)
			m.set_shader_parameter("cor_funda", funda)
			m.set_shader_parameter("forca", 1.0 if magico else 0.5)
			m.render_priority = -1
		"rastro":
			m.shader = RASTRO
			m.set_shader_parameter("energia", PortalVfx.energia())
			m.set_shader_parameter("cor", viva)
			m.set_shader_parameter("cor_clara", clara)
	_mats[chave] = m
	return m


# ---------------------------------------------------------------- nascer, voar e sumir

## Pula para fora do chão e abre, com um quique.
func nascer() -> void:
	scale = _cheia * 0.05
	position.y = _alto * 0.4
	_escala(0.32)
	var pulo := create_tween()
	pulo.tween_property(self, "position:y", _alto + 0.75, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pulo.tween_property(self, "position:y", _alto, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	pulo.tween_property(self, "position:y", _alto + 0.18, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pulo.tween_property(self, "position:y", _alto, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


## Mais da mesma coisa caiu perto e se juntou a ela: incha e volta.
func crescer() -> void:
	if _tw != null and _tw.is_running():
		return
	scale = _cheia * 1.4
	_escala(0.25)


func _escala(dur: float) -> void:
	_tw = create_tween()
	_tw.tween_property(self, "scale", _cheia, dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Chamado a cada quadro por quem move a orbe: correndo, ela ganha cauda; parada, a cauda some.
func andou(delta: float) -> void:
	var agora := global_position
	var passo := agora - _antes
	_antes = agora
	var vel := passo.length() / maxf(delta, 0.001)
	if vel < 3.5 or vel > 60.0:
		if _rastro != null:
			_rastro.visible = false
		return
	if _rastro == null:
		_rastro = _peca(_plano(), _material("rastro", tipo, cor), "Rastro")
		_rastro.top_level = true
	_rastro.visible = true
	var tras := -passo.normalized()
	var esc := global_transform.basis.get_scale().x
	var u := tras.cross(Vector3.UP)
	u = u.normalized() if u.length() > 0.01 else Vector3.RIGHT
	_rastro.global_transform = Transform3D(Basis(u * RAIO * 1.7 * esc, tras * clampf(vel * 0.11, 0.3, 1.3), u.cross(tras) * 0.1), agora)


## Ninguém pegou: encolhe e apaga. Leva junto o pai, que é quem a guardava.
func murchar(pai: Node) -> void:
	if _tw != null:
		_tw.kill()
	var tw := create_tween()
	tw.tween_property(self, "scale", scale * 0.02, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(pai.queue_free)


## Alguém pegou: a bolha estoura e as centelhas correm para `quem`.
static func estourar(raiz: Node, pos: Vector3, qual: String, escala: float = 1.0, quem: Node3D = null) -> void:
	if raiz == null or not raiz.is_inside_tree():
		return
	var no := Node3D.new()
	no.name = "OrbeEstoura"
	raiz.add_child(no)
	no.global_position = pos
	no.scale = Vector3.ONE * escala
	var c := cor_de(qual)
	var bolha := MeshInstance3D.new()
	bolha.mesh = _plano()
	bolha.material_override = _material("bolha", qual, c)
	bolha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolha.extra_cull_margin = 0.6
	bolha.set_instance_shader_parameter("fase", randf())
	no.add_child(bolha)
	var n: int = C.n(9 if qual in MAGICO else 5)
	if n > 0:
		no.add_child(_centelhas(c, n, (quem.global_position + Vector3(0, 0.9, 0) - pos) if quem != null and is_instance_valid(quem) else Vector3.UP))
	var tw := no.create_tween()
	tw.tween_method(func(v: float): bolha.set_instance_shader_parameter("estouro", v), 0.02, 1.0, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(bolha.hide)
	tw.tween_interval(0.35)
	tw.tween_callback(no.queue_free)


static func _centelhas(c: Color, n: int, rumo: Vector3) -> CPUParticles3D:
	var viva := PortalVfx.viva(c) if c.s > 0.3 else c
	var clara := PortalVfx.clara(viva) if c.s > 0.3 else c.lerp(Color.WHITE, 0.6)
	var f := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 1.3)
	f.mesh = q
	f.material_override = PortalVfx.material_fagulha()
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.amount = n
	f.lifetime = 0.55
	f.one_shot = true
	f.explosiveness = 0.95
	f.lifetime_randomness = 0.4
	f.local_coords = false
	f.particle_flag_align_y = true
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = RAIO * 0.8
	f.direction = (rumo.normalized() * 0.6 + Vector3.UP).normalized()
	f.spread = 65.0
	f.gravity = rumo * 5.0 + Vector3(0, 1.0, 0)
	f.initial_velocity_min = 1.2
	f.initial_velocity_max = 3.4
	f.damping_min = 1.0
	f.damping_max = 3.0
	f.scale_amount_min = 0.35
	f.scale_amount_max = 0.85
	var cv := Curve.new()
	cv.add_point(Vector2(0.0, 1.0))
	cv.add_point(Vector2(1.0, 0.0))
	f.scale_amount_curve = cv
	var g := Gradient.new()
	g.set_color(0, clara)
	g.set_color(1, Color(viva, 0.0))
	g.add_point(0.5, viva)
	f.color_ramp = g
	f.emitting = true
	return f
