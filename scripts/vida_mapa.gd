## Movimento no mapa: fumaça e lava no vulcão, cachoeira descendo da chapada da vila, folhas no
## vento no Bosque e no Charco, neve fina na Geleira, vaga-lumes de noite e bandos de pássaros.
## Tudo é só enfeite (sem colisão), feito com partículas e malhas simples.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")

var main
var _vaga_lumes: Array = []
var _bandos: Array = []
var _t := 0.0
var _nuvens: Array = []
## Brasas e faíscas levadas pelo vento no Campo de Cinzas (pedido de 12/12): uma nuvem de partículas
## que acompanha o jogador enquanto ele está lá (as partículas ficam no mundo, não andam com ele).
var _brasas: CPUParticles3D
var _brasas_fagulhas: CPUParticles3D
var _cinzas: Array = []


func montar() -> void:
	name = "VidaDoMapa"
	set_meta("relevo", true)
	var relevo = main.relevo
	if relevo.vulcao != Vector3.ZERO:
		_vulcao(relevo.vulcao)
	for r in main.regioes:
		var c: Vector3 = r["centro"]
		match String(r["bioma"]):
			"bosque":
				_folhas(c, float(r["raio"]) + 14.0, Color(0.55, 0.62, 0.25))
				_bando(c + Vector3(0, 34, 0), 26.0, 6)
			"campina":
				_folhas(c, float(r["raio"]) + 8.0, Color(0.85, 0.62, 0.25))
				_vaga_lume(c, float(r["raio"]))
			"charco":
				_folhas(c, float(r["raio"]), Color(0.42, 0.45, 0.22))
				_vaga_lume(c, float(r["raio"]) + 6.0)
			"gelo":
				_neve(c, float(r["raio"]) + 30.0)
			"salinas":
				_bando(c + Vector3(0, 26, 0), 34.0, 4)
			"cinzas":
				_cinzas.append([c, float(r["raio"]) + 26.0])
	if not _cinzas.is_empty():
		_montar_brasas()
	_bando(Vector3(0, 40, 0), 55.0, 7)
	_nuvens_do_vao()
	for l in main.lagos:
		_vaga_lume(l[0], float(l[1]) + 3.0)
	for p in find_children("*", "CPUParticles3D", true, false):
		p.add_to_group("particulas_fixas")  # as de fora da tela param (particulas_fixas.gd)


func _process(delta: float) -> void:
	_t += delta
	_seguir_brasas()
	for nv in _nuvens:
		var mi: MeshInstance3D = nv["no"]
		var f: float = nv["fase"]
		mi.position = nv["base"] + Vector3(sin(_t * 0.05 + f) * 2.5, 0, cos(_t * 0.04 + f) * 2.5)
	if int(_t * 2.0) != int((_t - delta) * 2.0) and main.mist_mat != null:
		var cor: Color = main.mist_mat.albedo_color
		for nv in _nuvens:
			((nv["no"] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("cor", Color(cor.r, cor.g, cor.b, float(nv["alfa"])))
	var noite: bool = main.is_night
	for v in _vaga_lumes:
		v.emitting = noite
	for b in _bandos:
		var raiz: Node3D = b["no"]
		raiz.rotation.y = _t * float(b["vel"]) + float(b["fase"])
		var k := 0
		for ave in raiz.get_children():
			ave.scale.y = 0.55 + 0.45 * absf(sin(_t * 6.0 + k * 0.9))
			k += 1


# ---------------------------------------------------------------- vulcão

func _vulcao(centro: Vector3) -> void:
	var topo := centro
	topo.y = main.altura(centro)
	# o vulcão do usuário (volcano.fbx) veste o cone do relevo: 130 m de largo, ~50 m de alto como o cone
	var pe := centro - Vector3(centro.x, 0, centro.z).normalized() * 66.0
	var casca := Node3D.new()
	casca.name = "VulcaoModelo"
	add_child(casca)
	casca.global_position = Vector3(centro.x, main.altura(pe) - 2.0, centro.z)
	var v := Tripo.objeto(casca, "pai_vulcao", Vector3(130.0, 0, 130.0), 0.0)
	var alto_modelo := float(v.get_meta("altura"))
	topo.y = maxf(topo.y, casca.global_position.y + alto_modelo * 0.86)
	# lago de lava na cratera
	var lava := MeshInstance3D.new()
	lava.mesh = Util.cyl(8.0, 8.0, 0.2, 28)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/lava_lago.gdshader")
	m.set_shader_parameter("ruidos", Fx._ruidos())
	lava.material_override = m
	lava.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lava)
	lava.global_position = topo + Vector3(0, 1.2, 0)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.45, 0.15)
	luz.light_energy = 3.0
	luz.omni_range = 40.0
	add_child(luz)
	luz.global_position = topo + Vector3(0, 6, 0)
	# brasas do tamanho da montanha: de longe as de uma fogueira somem
	var brasas: CPUParticles3D = Fx.embers(self, topo + Vector3(0, 2.0, 0), 6.0, 40)
	brasas.lifetime = 4.5
	brasas.initial_velocity_min = 2.0
	brasas.initial_velocity_max = 5.5
	brasas.scale_amount_min = 2.6
	brasas.scale_amount_max = 6.5
	# coluna de fumaça escura, levada pelo vento: rolos que recebem a luz da cena e saem acesos da cratera
	var p := CPUParticles3D.new()
	p.amount = 34
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 4.0
	p.direction = Vector3.UP
	p.spread = 9.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(1.2, 0.3, 0.4)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.25
	p.scale_amount_curve = Fx.curva_cresce(0.55, 2.6)
	p.mesh = Fx.malha_fumaca(13.0, Color(0.2, 0.18, 0.18), 0.9)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.06, 0.5, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.95), Color(1.5, 1.45, 1.42, 0.7), Color(2.0, 1.95, 1.9, 0)])
	p.color_ramp = ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = topo + Vector3(0, 3, 0)


# ---------------------------------------------------------------- nuvens no vão

## Nuvens baixas no vão em volta da chapada da vila (como na arte: a vila parece flutuar na névoa).
func _nuvens_do_vao() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9133
	for i in 48:
		var a := rng.randf() * TAU
		var r := rng.randf_range(50.0, 84.0)
		var pos := Vector3(cos(a), 0, sin(a)) * r
		if main.dist_trilha(pos) < 7.0:
			continue
		pos.y = main.altura(pos) + rng.randf_range(0.8, 3.5)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		var tam := rng.randf_range(9.0, 16.0)
		q.size = Vector2(tam, tam * rng.randf_range(0.6, 0.9))
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/nevoa_fiapo.gdshader")
		m.set_shader_parameter("semente", rng.randf() * 50.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.position = pos
		mi.rotation = Vector3(-PI / 2.0, rng.randf() * TAU, 0)
		_nuvens.append({"no": mi, "base": pos, "fase": rng.randf() * TAU, "alfa": rng.randf_range(0.18, 0.32)})


# ---------------------------------------------------------------- vento, neve, vaga-lumes, pássaros

func _folhas(centro: Vector3, raio: float, cor: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(raio, 4.0, raio)
	p.direction = Vector3(1, 0, 0.3)
	p.spread = 30.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0.3, -0.35, 0.1)
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.particle_flag_rotate_y = true
	var q := QuadMesh.new()
	q.size = Vector2(0.27, 0.16)
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/folha_ar.gdshader")
	m.set_shader_parameter("cor_a", Color(cor.r * 0.62, cor.g * 0.66, cor.b * 0.6))
	m.set_shader_parameter("cor_b", cor.lightened(0.08))
	q.material = m
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.15, Color(1, 1, 1, 1))
	ramp.add_point(0.85, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	add_child(p)
	p.global_position = centro + Vector3(0, main.altura(centro) + 5.0, 0)


func _montar_brasas() -> void:
	_brasas = _nuvem_brasas(70, Vector2(0.55, 1.35), 4.5)
	_brasas_fagulhas = _nuvem_brasas(40, Vector2(0.3, 0.75), 2.2)


## As brasas do jogo (Fx.malha_brasa), sem luz própria, subindo e indo com o vento em redemoinhos largos.
func _nuvem_brasas(qtd: int, tam: Vector2, vida: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = qtd
	p.lifetime = vida
	p.lifetime_randomness = 0.35
	p.local_coords = false
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(22.0, 1.5, 16.0)
	p.direction = Vector3(1.0, 0.45, 0.35)
	p.spread = 25.0
	p.initial_velocity_min = 1.6
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0.6, 0.35, 0.15)  # o vento quente leva para o lado e para cima
	p.damping_min = 0.2
	p.damping_max = 0.6
	p.tangential_accel_min = -0.5
	p.tangential_accel_max = 0.5
	p.particle_flag_align_y = true
	p.mesh = Fx.malha_brasa()
	p.scale_amount_min = tam.x
	p.scale_amount_max = tam.y
	p.scale_amount_curve = Fx._curva_brasa
	p.color_ramp = Fx._rampa_brasa
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func _seguir_brasas() -> void:
	if _brasas == null or main.player == null or not is_instance_valid(main.player):
		return
	var pos: Vector3 = main.player.global_position
	var dentro := false
	for c in _cinzas:
		if Util.flat_dist(pos, c[0]) < float(c[1]):
			dentro = true
			break
	for p in [_brasas, _brasas_fagulhas]:
		p.emitting = dentro
		if dentro:
			p.global_position = pos + Vector3(-6.0, 0.6, -3.0)


func _neve(centro: Vector3, raio: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 160
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(raio, 2.0, raio)
	p.direction = Vector3(0.3, -1, 0)
	p.spread = 15.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0.4, -0.6, 0)
	p.scale_amount_min = 0.55
	p.scale_amount_max = 1.3
	p.tangential_accel_min = -0.4
	p.tangential_accel_max = 0.4
	# floco macio que recebe a luz da cena: de noite é cinza azulado, e não um ponto branco aceso
	var q := QuadMesh.new()
	q.size = Vector2(0.19, 0.19)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Fx._textura_macia()
	m.albedo_color = Color(0.95, 0.97, 1.0)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = centro + Vector3(0, main.altura(centro) + 16.0, 0)


func _vaga_lume(centro: Vector3, raio: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 30
	p.lifetime = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(raio, 1.0, raio)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.4
	p.gravity = Vector3.ZERO
	p.color = Color(0.72, 1.0, 0.2)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	p.mesh = malha_vagalume()
	p.color_ramp = rampa_vagalume()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	p.global_position = centro + Vector3(0, main.altura(centro) + 1.2, 0)
	_vaga_lumes.append(p)


## O vaga-lume em partícula (vagalume_ar.gdshader), a mesma malha e o mesmo material para todos: cada um pisca e passeia
## no seu ritmo. Usa também luzes_mata.gd.
static var _malha_vaga: QuadMesh = null
static var _rampa_vaga: Gradient = null


static func malha_vagalume() -> QuadMesh:
	if _malha_vaga == null:
		_malha_vaga = QuadMesh.new()
		_malha_vaga.size = Vector2(0.36, 0.36)
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/vagalume_ar.gdshader")
		_malha_vaga.material = m
	return _malha_vaga


static func rampa_vagalume() -> Gradient:
	if _rampa_vaga == null:
		_rampa_vaga = Gradient.new()
		_rampa_vaga.offsets = PackedFloat32Array([0.0, 0.15, 0.85, 1.0])
		_rampa_vaga.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	return _rampa_vaga


## Bando de pássaros dando voltas no alto (asas de duas tábuas finas que batem).
func _bando(centro: Vector3, raio: float, quantos: int) -> void:
	var raiz := Node3D.new()
	add_child(raiz)
	raiz.global_position = Vector3(centro.x, main.altura(centro) + centro.y, centro.z)
	var cor := Color(0.16, 0.14, 0.15)
	for i in quantos:
		var ave := Node3D.new()
		raiz.add_child(ave)
		var a := 0.35 * i
		ave.position = Vector3(cos(a) * (raio + (i % 3) * 2.0), (i % 2) * 1.5, sin(a) * (raio + (i % 3) * 2.0))
		ave.rotation.y = -a
		for s in [-1.0, 1.0]:
			var asa := Util.mesh(ave, Util.box(Vector3(0.7, 0.05, 0.25)), cor, Vector3(0.35 * s, 0, 0))
			asa.rotation.z = 0.35 * s
			asa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bandos.append({"no": raiz, "vel": randf_range(0.08, 0.14) * (1.0 if randf() < 0.5 else -1.0), "fase": randf() * TAU})
