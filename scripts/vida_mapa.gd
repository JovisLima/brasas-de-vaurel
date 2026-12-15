## Movimento no mapa: fumaça e lava no vulcão, cachoeira descendo da chapada da vila, folhas no
## vento no Bosque e no Charco, neve fina na Geleira, vaga-lumes de noite e bandos de pássaros.
## Tudo é só enfeite (sem colisão), feito com partículas e malhas simples.
extends Node3D

const Util = preload("res://scripts/util.gd")
const ChaoScript = preload("res://scripts/chao.gd")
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
	_cachoeira()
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
			((nv["no"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = Color(cor.r, cor.g, cor.b, float(nv["alfa"]))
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
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.35, 0.05)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.32, 0.05)
	m.emission_energy_multiplier = 3.5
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
	Fx.embers(self, topo + Vector3(0, 2.0, 0), 6.0, 40)
	# coluna de fumaça escura, levada pelo vento
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 14.0
	p.preprocess = 14.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 5.0
	p.direction = Vector3.UP
	p.spread = 10.0
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(1.2, 0.3, 0.4)
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.5))
	curva.add_point(Vector2(1, 2.4))
	p.scale_amount_curve = curva
	p.mesh = _bolha(4.5, Color(0.32, 0.29, 0.29, 0.32))
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.8))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	add_child(p)
	p.global_position = topo + Vector3(0, 3, 0)


# ---------------------------------------------------------------- cachoeira

## Água que cai da beira da chapada (para o lado do lago da vila) e espuma embaixo.
func _cachoeira() -> void:
	if main.lagos.is_empty():
		return
	var lago: Vector3 = main.lagos[0][0]
	var dir := Vector3(lago.x, 0, lago.z).normalized()
	# acha a beira: o último ponto alto antes de cair
	var r := 30.0
	while r < 60.0 and main.altura(dir * (r + 1.0)) > -0.6:
		r += 1.0
	var topo := dir * r
	var y0 := 0.15
	var y1: float = main.altura(dir * (r + 2.2)) - 0.5
	var lado := Vector3(-dir.z, 0, dir.x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := 8
	var largura := 3.2
	for k in passos + 1:
		var f := float(k) / passos
		# a água sai para fora e cai (curva de queda)
		var c := dir * lerpf(r - 0.6, r + 1.8, pow(f, 0.5))
		c.y = lerpf(y0, y1, f * f * 0.6 + f * 0.4)
		for s in [-1.0, 1.0]:
			var q: Vector3 = c + lado * s * largura * (0.5 + 0.12 * f)
			st.set_uv(Vector2(0.5 + 0.5 * s, f * 3.0))
			st.set_normal(dir)
			st.add_vertex(q)
	for k in passos:
		var a := k * 2
		for i in [a, a + 2, a + 1, a + 1, a + 2, a + 3]:
			st.add_index(i)
	var queda := MeshInstance3D.new()
	queda.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://scripts/cachoeira.gdshader")
	queda.material_override = sm
	queda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(queda)
	# riacho no alto (de onde a água vem) e espuma embaixo
	var rs := SurfaceTool.new()
	rs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 2:
		var c := dir * (r - 9.0 + k * 8.6)
		for s in [-1.0, 1.0]:
			rs.set_normal(Vector3.UP)
			rs.add_vertex(c + lado * s * largura * 0.45 + Vector3(0, 0.07, 0))
	for i in [0, 2, 1, 1, 2, 3]:
		rs.add_index(i)
	var riacho := MeshInstance3D.new()
	riacho.mesh = rs.commit()
	riacho.material_override = ChaoScript.material_agua()
	add_child(riacho)
	var esp := CPUParticles3D.new()
	esp.amount = 24
	esp.lifetime = 2.5
	esp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	esp.emission_box_extents = Vector3(largura * 0.6, 0.3, 1.0)
	esp.direction = Vector3.UP
	esp.spread = 40.0
	esp.initial_velocity_min = 0.8
	esp.initial_velocity_max = 1.6
	esp.gravity = Vector3(0, 0.1, 0)
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.6))
	curva.add_point(Vector2(1, 1.8))
	esp.scale_amount_curve = curva
	esp.mesh = _bolha(0.9, Color(0.95, 0.97, 1.0, 0.5))
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.7))
	ramp.set_color(1, Color(1, 1, 1, 0))
	esp.color_ramp = ramp
	add_child(esp)
	esp.global_position = dir * (r + 2.2) + Vector3(0, main.altura(dir * (r + 2.2)) + 0.3, 0)
	esp.rotation.y = Util.yaw_for(dir)


# ---------------------------------------------------------------- nuvens no vão

## Nuvens baixas no vão em volta da chapada da vila (como na arte: a vila parece flutuar na névoa).
func _nuvens_do_vao() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.add_point(0.45, Color(1, 1, 1, 0.55))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	tex.gradient = g
	var rng := RandomNumberGenerator.new()
	rng.seed = 9133
	for i in 70:
		var a := rng.randf() * TAU
		var r := rng.randf_range(44.0, 72.0)
		var pos := Vector3(cos(a), 0, sin(a)) * r
		if main.dist_trilha(pos) < 7.0:
			continue
		pos.y = main.altura(pos) + rng.randf_range(0.8, 3.5)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		var tam := rng.randf_range(10.0, 18.0)
		q.size = Vector2(tam, tam)
		mi.mesh = q
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		mi.position = pos
		mi.rotation = Vector3(-PI / 2.0, rng.randf() * TAU, 0)
		_nuvens.append({"no": mi, "base": pos, "fase": rng.randf() * TAU, "alfa": rng.randf_range(0.55, 0.9)})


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
	q.size = Vector2(0.22, 0.14)
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
	_brasas = _nuvem_brasas(70, 0.09, 4.5, Color(1.0, 0.55, 0.15), 3.2)
	_brasas_fagulhas = _nuvem_brasas(40, 0.045, 2.2, Color(1.0, 0.85, 0.45), 6.0)


## Partículas acesas (sem luz própria: só emissão, para não pesar) subindo e indo com o vento.
func _nuvem_brasas(qtd: int, tam: float, vida: float, cor: Color, energia: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = qtd
	p.lifetime = vida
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
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(cor.r * energia * 0.4, cor.g * energia * 0.4, cor.b * energia * 0.4)
	q.material = m
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.9, 0.6, 0))
	ramp.add_point(0.1, Color(1, 0.85, 0.5, 1))
	ramp.add_point(0.7, Color(1, 0.45, 0.15, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.6, 0.15, 0.05, 0))
	p.color_ramp = ramp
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
	var esf := SphereMesh.new()
	esf.radius = 0.05
	esf.height = 0.1
	esf.radial_segments = 4
	esf.rings = 2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 1, 1, 0.85)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	esf.material = m
	p.mesh = esf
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
	var esf := SphereMesh.new()
	esf.radius = 0.06
	esf.height = 0.12
	esf.radial_segments = 4
	esf.rings = 2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 1.0, 0.45)
	m.emission_enabled = true
	m.emission = Color(0.9, 1.0, 0.35)
	m.emission_energy_multiplier = 5.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	esf.material = m
	p.mesh = esf
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.5, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.emitting = false
	add_child(p)
	p.global_position = centro + Vector3(0, main.altura(centro) + 1.2, 0)
	_vaga_lumes.append(p)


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


func _bolha(raio: float, cor: Color) -> SphereMesh:
	var esf := SphereMesh.new()
	esf.radius = raio
	esf.height = raio * 2.0
	esf.radial_segments = 8
	esf.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	esf.material = m
	return esf
