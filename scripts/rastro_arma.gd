## Rastro de luz que segue a ponta da arma durante a parte rápida do golpe (no lugar do leque fixo na frente).
## Guarda as últimas posições do cabo e da ponta e desenha uma fita entre elas que some com o tempo.
extends MeshInstance3D

const VIDA := 0.16

var fonte: Node3D  # o punho da arma (+Y corre pelo cabo)
var base := 0.3
var ponta := 0.8
var cor := Color(1, 1, 1, 0.6)
var gravando := true
## Pedaços por quadro (golpes muito rápidos viram um arco liso, em vez de um leque de poucas pontas).
var pedacos := 1
var _pontos: Array = []  # [tempo, base, ponta]
var _t := 0.0
var _malha := ImmediateMesh.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	mesh = _malha
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# a mesma fita em fiapos das garras e das mãos dos colossos: beira escura por baixo, miolo aceso só na ponta nova
	var pal: Dictionary = load("res://scripts/vfx_basico.gd").viva_de(cor)
	material_override = load("res://scripts/vfx_malhas.gd")._mat("rastro", pal, {"brilho": clampf(cor.a * 1.1, 0.3, 1.0)})
	var m := material_override as ShaderMaterial
	m.set_shader_parameter("corpo", 0.5)
	m.set_shader_parameter("forca", clampf(cor.a * 1.6, 0.5, 1.0))  # a arma comum, sem cor, risca mais leve
	m.set_shader_parameter("riscos", Vector2(0.8, 1.2))
	m.set_shader_parameter("semente", randf())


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
		for p in _lisos():
			var idade := (_t - float(p[0])) / VIDA
			_malha.surface_set_uv(Vector2(idade, 0.0))
			_malha.surface_add_vertex(p[1])
			_malha.surface_set_uv(Vector2(idade, 1.0))
			_malha.surface_add_vertex(p[2])
		_malha.surface_end()
	if not gravando and _pontos.is_empty():
		queue_free()


## Os pontos com `pedacos` partes entre um quadro e outro: a base anda em reta e o cabo gira de uma direção à outra.
func _lisos() -> Array:
	if pedacos <= 1:
		return _pontos
	var r := []
	for i in _pontos.size() - 1:
		var a: Array = _pontos[i]
		var b: Array = _pontos[i + 1]
		var da: Vector3 = a[2] - a[1]
		var db: Vector3 = b[2] - b[1]
		if da.length() < 0.001 or db.length() < 0.001:
			r.append(a)
			continue
		for k in pedacos:
			var u := float(k) / pedacos
			var p: Vector3 = (a[1] as Vector3).lerp(b[1], u)
			r.append([lerpf(a[0], b[0], u), p, p + da.normalized().slerp(db.normalized(), u) * da.length()])
	r.append(_pontos[-1])
	return r
