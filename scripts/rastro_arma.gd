## Rastro de luz que segue a ponta da arma durante a parte rápida do golpe (no lugar do leque fixo na frente).
## Guarda as últimas posições do cabo e da ponta e desenha uma fita entre elas que some com o tempo.
extends MeshInstance3D

const VIDA := 0.16

var fonte: Node3D  # o punho da arma (+Y corre pelo cabo)
var base := 0.3
var ponta := 0.8
var cor := Color(1, 1, 1, 0.6)
var gravando := true
var _pontos: Array = []  # [tempo, base, ponta]
var _t := 0.0
var _malha := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _malha
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m


func _process(delta: float) -> void:
	_t += delta
	if gravando and is_instance_valid(fonte) and fonte.is_inside_tree():
		var g := fonte.global_transform
		var eixo := g.basis.y.normalized()
		_pontos.append([_t, g.origin + eixo * base, g.origin + eixo * ponta])
	elif not is_instance_valid(fonte):
		gravando = false
	while not _pontos.is_empty() and _t - float(_pontos[0][0]) > VIDA:
		_pontos.pop_front()
	_malha.clear_surfaces()
	if _pontos.size() >= 2:
		_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for p in _pontos:
			var k := 1.0 - (_t - float(p[0])) / VIDA
			_malha.surface_set_color(Color(cor.r, cor.g, cor.b, cor.a * k * 0.18))
			_malha.surface_add_vertex(p[1])
			_malha.surface_set_color(Color(cor.r, cor.g, cor.b, cor.a * k * 0.7))
			_malha.surface_add_vertex(p[2])
		_malha.surface_end()
	if not gravando and _pontos.is_empty():
		queue_free()
