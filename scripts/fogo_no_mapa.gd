## Um fogo grande no mapa: várias chamas pintadas (um MultiMesh só), fumaça escura, brasas e, se pedido,
## uma luz. `forca` (0 a 1) cresce e apaga tudo junto. Usado por incendios.gd no mato e na vila.
extends Node3D

const Qualidade = preload("res://scripts/qualidade.gd")

var forca := 0.0
var _pontos: Array = []  # [posição local, altura da chama]
var _mm: MultiMesh
var _fumaca: CPUParticles3D
var _brasas: CPUParticles3D
var _luz: OmniLight3D
var _pintado := -1.0


func montar(pontos: Array, raio: float, com_luz: bool) -> void:
	_pontos = _espalhar(pontos)
	if DisplayServer.get_name() == "headless":
		return
	var nivel := Qualidade.atual()
	var fr := float(Qualidade.DADOS[nivel]["particulas"])
	var quantas := maxi(3, int(ceil(_pontos.size() * (0.6 if nivel == "baixa" else 1.0))))
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	var par := Fx.chama()
	_mm.mesh = par[0]
	_mm.instance_count = mini(quantas, _pontos.size())
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	mmi.material_override = par[1]
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.extra_cull_margin = 3.0
	add_child(mmi)
	var meio := Vector3.ZERO
	var alto := 0.0
	for q in pontos:
		meio += q[0]
		alto += float(q[1])
	meio /= maxi(1, pontos.size())
	alto /= maxi(1, pontos.size())
	_fumaca = CPUParticles3D.new()
	_fumaca.amount = maxi(12, int(40 * fr))
	_fumaca.lifetime = 5.0
	_fumaca.emitting = false
	_fumaca.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_fumaca.emission_sphere_radius = raio * 0.55
	_fumaca.direction = Vector3.UP
	_fumaca.spread = 12.0
	_fumaca.initial_velocity_min = 0.8
	_fumaca.initial_velocity_max = 1.5
	_fumaca.gravity = Vector3(0.28, 0.12, 0.1)
	_fumaca.mesh = Fx.malha_fumaca(2.6, Color.WHITE, 0.85)
	_fumaca.scale_amount_curve = Fx.curva_cresce(0.35, 1.5)
	_fumaca.angle_min = 0.0
	_fumaca.angle_max = 360.0
	_fumaca.color_ramp = _rampa_fumaca()
	_fumaca.position = meio + Vector3(0, 0.6 + alto * 0.55, 0)  # nasce na ponta das chamas, e não na frente delas
	add_child(_fumaca)
	_brasas = Fx.embers(self, meio + Vector3(0, 0.5, 0), raio * 0.7, maxi(5, int(16 * fr)))
	_brasas.emitting = false
	if com_luz and nivel != "baixa":
		_luz = OmniLight3D.new()
		_luz.light_color = Color(1.0, 0.55, 0.22)
		_luz.omni_range = raio * 2.0 + 4.0
		_luz.position = meio + Vector3(0, 1.6, 0)
		_luz.shadow_enabled = false
		_luz.light_energy = 0.0
		add_child(_luz)


## Cada chama grande ganha duas menores encostadas: o fogo vira uma massa só, e não chamas soltas.
## As grandes vêm primeiro, para a qualidade Baixa cortar as pequenas.
func _espalhar(pontos: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([pontos.size(), pontos[0][0] if not pontos.is_empty() else 0])
	var saida: Array = pontos.duplicate()
	for q in pontos:
		for k in 2:
			var a := rng.randf() * TAU
			var h: float = float(q[1]) * rng.randf_range(0.35, 0.7)
			saida.append([q[0] + Vector3(cos(a), 0.0, sin(a)) * float(q[1]) * rng.randf_range(0.25, 0.5), h])
	return saida


func definir(f: float) -> void:
	forca = f
	if _mm == null:
		return
	visible = f > 0.01
	_fumaca.emitting = f > 0.3
	_brasas.emitting = f > 0.3
	if absf(f - _pintado) < 0.015 and _pintado >= 0.0:
		return
	_pintado = f
	for i in _mm.instance_count:
		var q: Array = _pontos[i]
		# cada chama pega em um momento, não todas juntas
		var k := clampf(f * 1.6 - 0.6 * float(i) / maxi(1, _mm.instance_count), 0.0, 1.0)
		var h: float = maxf(float(q[1]) * k, 0.001)
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(h * 0.85, h, 1.0)), q[0] - Vector3(0, h * 0.03, 0)))


func _process(_delta: float) -> void:
	if _luz != null and visible:
		var t := Time.get_ticks_msec() / 1000.0 + position.x
		_luz.light_energy = 2.0 * forca * (0.86 + 0.1 * sin(t * 7.3) + 0.06 * sin(t * 13.1))


# Nasce escura junto da chama e clareia ao subir: numa cor só ela some contra o chão da vila. A luz da cena faz o resto.
static func _rampa_fumaca() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.5, 1.0])
	g.colors = PackedColorArray([Color(0.06, 0.05, 0.047, 0.0), Color(0.06, 0.05, 0.047, 0.95), Color(0.24, 0.215, 0.2, 0.85), Color(0.5, 0.48, 0.46, 0.0)])
	return g
