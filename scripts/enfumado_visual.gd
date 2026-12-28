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
## Tombo de quem morreu, em segundos (ver morrer).
const QUEDA := 0.6

static var _material: ShaderMaterial = null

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
var _fumo: CPUParticles3D  # fumaça da base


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
	p.preprocess = p.lifetime  # já nasce com o ciclo cheio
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
	# baforada desenhada e escura: o degradê redondo e claro virava uma bola branca aos pés dele
	p.mesh = Fx.malha_fumaca(0.6 * altura, Color.WHITE)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.3, 0.29, 0.4, 0.0))
	ramp.add_point(0.25, Color(0.28, 0.27, 0.38, 0.5))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.24, 0.24, 0.34, 0.0))
	p.color_ramp = ramp
	p.position = Vector3(0, 0.12 * altura, 0)
	add_child(p)
	_fumo = p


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
	_mover_malha(_golpe)


## Leva para o shader a passada e o golpe (-1 recolhido, 1 garras cravadas) de agora.
func _mover_malha(golpe: float) -> void:
	_golpe = golpe
	if malha != null:
		malha.material_override.set_shader_parameter("mov", Vector3(_andar, _golpe, _fase))


## Morte (Combate.cadaver): sem esqueleto para dobrar, ele cai inteiro de costas, os braços abertos descem até o chão e a
## fumaça da base para de sair. Devolve quanto tempo dura.
func morrer() -> float:
	set_process(false)
	_fumo.emitting = false
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tw.tween_property(_corpo, "rotation", Vector3(deg_to_rad(108.0), 0, 0), QUEDA)
	_tw.tween_property(_corpo, "position:y", 0.42 * altura, QUEDA)  # gira nos pés: aqui as costas encostam no chão
	_tw.tween_method(_mover_malha, _golpe, -0.45, QUEDA)
	return QUEDA


## Corta o golpe no meio (tonto ou interrompido): as garras recolhem.
func largar_gesto(_nome: String) -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = create_tween()
	_tw.tween_property(self, "_golpe", 0.0, 0.15).set_trans(Tween.TRANS_SINE)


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
		"dano", "dano_andando":
			var tw := create_tween()
			tw.tween_property(_corpo, "position:z", 0.12 * altura, 0.06)
			tw.tween_property(_corpo, "position:z", 0.0, 0.18)
