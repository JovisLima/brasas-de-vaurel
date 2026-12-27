## Visual do Enfumado (modelo do Tripo, sem esqueleto): flutua sobre uma cauda de fumaça,
## balança o corpo, ondula a fumaça e golpeia com as garras. O movimento fica no shader
## (scripts/enfumado.gdshader); aqui só se controla o estado e a fumaça que solta na base.
## Responde a Modelos.tocar_monstro() pelo método acao(), então funciona igual no coop.
extends Node3D

const ARQUIVO := "res://assets/modelos/tripo/ini_enfumado.glb"
const SHADER := preload("res://scripts/enfumado.gdshader")
const Vista := preload("res://scripts/vista.gd")
const Modelos := preload("res://scripts/modelos.gd")
## Altura do modelo no arquivo, em metros.
const ALTURA_ARQUIVO := 0.918
## Vem às dezenas no ataque: um quarto dos triângulos do arquivo, igual na câmera do jogo (ver TRIS em inimigo_tripo.gd).
const TRIS := 4950

static var _material: ShaderMaterial = null
static var _fumaca_tex: Texture2D = null

var malha: MeshInstance3D
var altura := 1.5
var _corpo: Node3D
var _t := 0.0
var _fase := 0.0
var _andar := 0.0
var _andar_alvo := 0.0
var _golpe := 0.0
var _na_tela := true  # fora da tela não balança (conferido 5 vezes por segundo)
var _olhar_left := 0.0
var _tw: Tween


static func criar(parent: Node3D, alt: float, tinta: Color = Color.WHITE) -> Node3D:
	var n: Node3D = new()
	n.altura = alt
	n.name = "Enfumado"
	parent.add_child(n)
	n._montar(tinta)
	return n


func _montar(tinta: Color) -> void:
	_fase = randf() * TAU
	_t = randf() * 10.0
	_corpo = Node3D.new()
	add_child(_corpo)
	var m: Node3D = load(ARQUIVO).instantiate()
	m.rotation.y = PI  # o arquivo olha para +Z; o jogo usa -Z
	m.scale = Vector3.ONE * (altura / ALTURA_ARQUIVO)
	_corpo.add_child(m)
	malha = _achar_malha(m)
	if malha != null:
		if not Vista.em_previa(self):
			malha.mesh = Modelos.leve(malha.mesh, TRIS)
		malha.material_override = _material_para(malha, tinta)
		malha.material_override.set_shader_parameter("mov", Vector3(_andar, _golpe, _fase))
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_fumaca()


static func _achar_malha(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var r := _achar_malha(c)
		if r != null:
			return r
	return null


## Um material para todos os Enfumados (o que muda de um para outro vai nos parâmetros de instância).
static func _material_para(mi: MeshInstance3D, tinta: Color) -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		var base := mi.get_active_material(0) as StandardMaterial3D
		if base != null:
			_material.set_shader_parameter("textura", base.albedo_texture)
			_material.set_shader_parameter("relevo", base.normal_texture)
		_material.set_shader_parameter("altura", ALTURA_ARQUIVO)
	# cópia por Enfumado: andar, golpe e brilho de cada um vão em uniforms do material
	var m := _material.duplicate() as ShaderMaterial
	if tinta == Color.WHITE:
		return m
	m.set_shader_parameter("tinta", tinta)
	return m


## Fumaça que escorre da base e fica para trás quando ele anda.
func _fumaca() -> void:
	var p := CPUParticles3D.new()
	p.amount = 10
	p.lifetime = 1.6
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22 * altura
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0, 0.25, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.5))
	curva.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = curva
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.55 * altura
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = _textura_fumaca()
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	q.material = mat
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.55, 0.58, 0.7, 0.0))
	ramp.add_point(0.25, Color(0.5, 0.53, 0.66, 0.55))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.42, 0.44, 0.56, 0.0))
	p.color_ramp = ramp
	p.position = Vector3(0, 0.12 * altura, 0)
	add_child(p)


static func _textura_fumaca() -> Texture2D:
	if _fumaca_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		_fumaca_tex = t
	return _fumaca_tex


func _process(delta: float) -> void:
	_olhar_left -= delta
	if _olhar_left <= 0.0:
		_olhar_left = 0.2
		_na_tela = Vista.ve(self)
	if not _na_tela:
		return
	_t += delta
	_andar = move_toward(_andar, _andar_alvo, delta * 3.0)
	# flutua um palmo acima do chão, balançando
	_corpo.position.y = altura * (0.07 + sin(_t * 2.2 + _fase) * 0.035)
	_corpo.rotation.z = sin(_t * 1.3 + _fase) * 0.05
	_corpo.rotation.x = -0.12 * _andar + sin(_t * 1.9 + _fase) * 0.03 - 0.1 * maxf(_golpe, 0.0)
	if malha != null:
		malha.material_override.set_shader_parameter("mov", Vector3(_andar, _golpe, _fase))


## Estados vindos de Modelos.tocar_monstro(): andar, parado, atacar, dano.
func acao(nome: String) -> void:
	match nome:
		"andar":
			_andar_alvo = 1.0
		"parado":
			_andar_alvo = 0.0
		"atacar":
			# recolhe as garras, crava para a frente e volta
			if _tw != null and _tw.is_valid():
				_tw.kill()
			_tw = create_tween()
			_tw.tween_property(self, "_golpe", -0.55, 0.22).set_trans(Tween.TRANS_SINE)
			_tw.tween_property(self, "_golpe", 1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_tw.tween_interval(0.12)
			_tw.tween_property(self, "_golpe", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		"dano":
			var tw := create_tween()
			tw.tween_property(_corpo, "position:z", 0.12 * altura, 0.06)
			tw.tween_property(_corpo, "position:z", 0.0, 0.18)
