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
var _ordem := PackedInt32Array()  # índices de _pontos, na ordem em que a placa desenha
var _olhar := Vector3.ZERO  # de onde a câmera olhava, no chão, quando essa ordem foi feita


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
	_ordem = PackedInt32Array(range(_mm.instance_count))
	# antes de cada desenho, e não no _process: no modo foto a câmera gira com o jogo parado
	RenderingServer.frame_pre_draw.connect(_ordenar)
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
	_pintar()


func _pintar() -> void:
	var n := _ordem.size()
	for vez in n:
		var i := _ordem[vez]
		var q: Array = _pontos[i]
		# cada chama pega em um momento, não todas juntas
		var k := clampf(_pintado * 1.6 - 0.6 * float(i) / n, 0.0, 1.0)
		var h: float = maxf(float(q[1]) * k, 0.001)
		_mm.set_instance_transform(vez, Transform3D(Basis.from_scale(Vector3(h * 0.85, h, 1.0)), q[0] - Vector3(0, h * 0.03, 0)))


## As chamas saem num desenho só, na ordem da lista: a de trás tem de vir primeiro, senão ela aparece por cima da da frente,
## já cortada na linha do telhado. Cada chama é um quadro em pé virado para a câmera, então quem está na frente depende só da
## distância no chão, na direção do olhar. A ordem vale até a câmera girar: jogando ela nunca gira, e a conta é feita uma vez.
func _ordenar() -> void:
	if not is_inside_tree() or not visible or _pintado < 0.0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var olhar := cam.global_basis.z * Vector3(1, 0, 1)
	if olhar.length_squared() < 0.01:
		return  # de cima para baixo não há frente
	olhar = olhar.normalized()
	if olhar.dot(_olhar) > 0.996:  # girou menos de 5 graus
		return
	_olhar = olhar
	var eixo := olhar * global_basis
	var lista: Array = []
	for i in _ordem.size():
		lista.append([eixo.dot(_pontos[i][0]), i])
	lista.sort_custom(func(a, b): return a[0] < b[0])
	for vez in lista.size():
		_ordem[vez] = lista[vez][1]
	_pintar()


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
