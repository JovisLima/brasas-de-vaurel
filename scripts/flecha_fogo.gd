## Flecha de fogo dos vigias: a haste com o pano em chamas na ponta e o voo em curva até o braseiro apagado
## (quem escolhe o alvo é fogos_vila.gd; quem puxa o arco é arco_vigia.gd). Só visual. Aponta para -Z, com a
## origem na ponta de trás, onde a corda pega.
extends Node3D

const Util = preload("res://scripts/util.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Malhas = preload("res://scripts/vfx_malhas.gd")
const VfxTiro = preload("res://scripts/vfx_tiro.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")

const COMPRIDA := 0.84
## Peso (m/s²) e velocidade (m/s) que dão a curva do voo.
const PESO := 15.0
const RAPIDA := 17.0
## Altura (m) do que a flecha precisa vencer: muralha, portaria e telhados.
const ALTO_MURO := 5.6
const ALTO_PORTARIA := 8.4
const ALTO_CASA := 6.4
const MADEIRA := Color(0.5, 0.37, 0.23)

## Rastro do voo, para ficar largo na ponta e fino na cauda: [meia largura (m) para o lado e para cima, segundos].
const RASTRO := [[Vector3(0.06, 0, 0), 0.3], [Vector3(0, 0.045, 0), 0.4]]

var _pano: Node3D
var _no_ar: CPUParticles3D  # a chama que fica no caminho; no voo, a do dardo toma o lugar dela
var _dardo: MeshInstance3D
var _emissores: Array = []
var _luz: OmniLight3D
var _fitas: Array = []


func _init() -> void:
	name = "FlechaDeFogo"


func _ready() -> void:
	_pau(0.011, 0.011, COMPRIDA * 0.95, MADEIRA, -COMPRIDA * 0.475)
	_pau(0.003, 0.021, 0.08, Color(0.4, 0.4, 0.42), -COMPRIDA)
	var pano := _pau(0.034, 0.028, 0.13, Color(0.2, 0.13, 0.09), -COMPRIDA * 0.86)
	pano.mesh.radial_segments = 7
	for i in 3:
		var pena := Node3D.new()
		add_child(pena)
		pena.rotation.z = TAU * i / 3.0
		Util.mesh(pena, Util.box(Vector3(0.003, 0.034, 0.13)), Color(0.66, 0.63, 0.58), Vector3(0, 0.024, -0.09))
	_pano = Node3D.new()
	add_child(_pano)
	_pano.position.z = -COMPRIDA * 0.86


func _pau(ponta: float, pe: float, comprido: float, cor: Color, meio: float) -> MeshInstance3D:
	var m := Util.mesh(self, Util.cyl(ponta, pe, comprido, 6), cor, Vector3(0, 0, meio))
	m.rotation.x = -PI / 2.0
	return m


## O pano pega fogo: chama que fica para trás quando a flecha voa, brasas soltas e uma luz pequena.
func acender() -> void:
	if not _emissores.is_empty() or DisplayServer.get_name() == "headless":
		return
	var pal := C.paleta(Color(1.0, 0.5, 0.15))
	var escuro := _emissor("fumaca", false, 0.26, C.n(9), 0.75)
	escuro.gravity = Vector3(0, 1.1, 0)
	escuro.color = pal["fumaca"]
	escuro.color_ramp = C.rampa(0.4, true)
	escuro.scale_amount_curve = C.curva(0.5, 1.5)
	var chama := _emissor("chama_4x4", false, 0.34, C.n(12), 0.34, true)
	_no_ar = chama
	chama.gravity = Vector3(0, 2.4, 0)
	chama.angle_min = -14.0
	chama.angle_max = 14.0
	chama.anim_speed_min = 1.0
	chama.anim_speed_max = 1.0
	chama.anim_offset_max = 0.5
	chama.color_ramp = C.rampa(0.95)
	chama.scale_amount_curve = C.curva(1.0, 0.35)
	# esta fica presa no pano: a outra vai ficando no caminho
	var presa := _emissor("chama_4x4", false, 0.26, C.n(6), 0.2, true)
	presa.local_coords = true
	presa.angle_min = -14.0
	presa.angle_max = 14.0
	presa.anim_speed_min = 1.0
	presa.anim_speed_max = 1.0
	presa.anim_offset_max = 0.5
	presa.color_ramp = C.rampa(0.95)
	presa.scale_amount_curve = C.curva(1.0, 0.5)
	var brasas := _emissor("brasa", true, 0.055, C.n(12), 0.8)
	brasas.initial_velocity_max = 0.9
	brasas.gravity = Vector3(0, -1.6, 0)
	brasas.color = pal["energia"]
	brasas.color_ramp = C.rampa(1.0)
	brasas.scale_amount_curve = C.curva(1.0, 0.2)
	_luz = C.luz(_pano, Vector3.ZERO, pal["energia"], 1.5, 5.0, 0.0)


func _emissor(tex: String, aditivo: bool, tam: float, qtd: int, vida: float, folha: bool = false) -> CPUParticles3D:
	var p := C.emissor(_pano, tex, aditivo, tam, qtd, vida, folha)
	p.one_shot = false
	p.explosiveness = 0.0
	p.spread = 25.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.45
	p.emitting = true
	_emissores.append(p)
	return p


## O rastro: fitas de fogo encostadas duas a duas pelo miolo quente, deitadas e em pé, para aparecer de qualquer
## lado (a câmera do jogo olha de cima, e as partículas sozinhas, a 17 m/s, viram pontos soltos).
func _riscar() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pal := C.paleta(Color(1.0, 0.5, 0.15))
	var meio := Vector3(0, 0, -COMPRIDA * 0.9)
	if _no_ar != null:
		_no_ar.emitting = false
	# a labareda deita com o vento e lambe a haste inteira
	_dardo = VfxTiro.dardo(_pano, "fogo", 0.15, 0.2, {"bola": 0.35, "ritmo": 1.7, "brilho": 1.1})
	var mat := _dardo.material_override as ShaderMaterial
	create_tween().tween_method(func(k: float) -> void: mat.set_shader_parameter("cauda", k), 0.2, 1.7, 0.14)
	for r in RASTRO:
		for lado in [-1.0, 1.0]:
			_fitas.append(Malhas.rastro(get_parent(), self, meio + r[0] * lado, meio, pal, {"dura": r[1], "corpo": 0.7, "brilho": 1.25, "riscos": Vector2(1.6, 0.8)}))


## A chama solta no ar termina de sumir, e a flecha vai junto.
func _acabar() -> void:
	for f in get_children():
		if f != _pano:
			f.visible = false
	for p in _emissores:
		p.emitting = false
	if _dardo != null:  # o estouro de quem chegou toma o lugar dela
		var mat := _dardo.material_override as ShaderMaterial
		create_tween().tween_method(func(k: float) -> void:
			mat.set_shader_parameter("cauda", 1.7 * k)
			mat.set_shader_parameter("forca", minf(1.0, k * 2.0)), 1.0, 0.0, 0.1)
	for r in _fitas:
		if is_instance_valid(r):
			r.soltar()
	if _luz != null:
		_luz.queue_free()
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(queue_free)


## [altura da curva acima da reta (m), segundos de voo] de `de` até `para`, passando por cima do que há no caminho.
static func voo(main, de: Vector3, para: Vector3) -> Array:
	var t := clampf(Util.flat_dist(de, para) / RAPIDA, 0.55, 1.6)
	var alto := PESO * t * t / 8.0
	for k in range(1, 16):
		var s := k / 16.0
		var p := de.lerp(para, s)
		if Util.flat_dist(p, para) < 1.8 or Util.flat_dist(p, de) < 1.2:
			continue
		var falta := _teto(main, p) - p.y
		if falta > 0.0:
			alto = maxf(alto, falta / (4.0 * s * (1.0 - s)))
	alto = minf(alto, 12.0)
	return [alto, sqrt(8.0 * alto / PESO)]


static func _teto(main, p: Vector3) -> float:
	var r := Vector2(p.x, p.z).length()
	if absf(r - main.MURO_RAIO) < 1.6:
		for g in main.get_tree().get_nodes_in_group("portoes"):
			if (p - g.global_position).dot(g.dir) > -3.0 and Util.flat_dist(p, g.global_position) < 5.2:
				return ALTO_PORTARIA
		return ALTO_MURO
	return ALTO_CASA if r < main.MURO_RAIO and main.multidao.vao(p) < 0.4 else 0.0


## Quanto o arco aponta para cima (rad) para a flecha fazer essa curva.
static func mira(de: Vector3, para: Vector3, alto: float, dura: float) -> float:
	return atan2(para.y - de.y + 4.0 * alto, maxf(Util.flat_dist(de, para), 0.1))


## Solta uma flecha acesa em `main`, que voa e some ao chegar.
static func soltar(main, de: Vector3, para: Vector3, alto: float, dura: float) -> void:
	var f = load("res://scripts/flecha_fogo.gd").new()
	main.add_child(f)
	f.acender()
	var onde := func(s: float) -> Vector3: return de.lerp(para, s) + Vector3(0, 4.0 * alto * s * (1.0 - s), 0)
	var voar := func(s: float) -> void:
		var p: Vector3 = onde.call(s)
		var dir: Vector3 = onde.call(minf(s + 0.02, 1.02)) - p
		f.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.normalized().y) < 0.98 else Vector3.BACK), p - dir.normalized() * COMPRIDA)
	voar.call(0.0)
	f._riscar()
	var tw: Tween = f.create_tween()
	tw.tween_method(voar, 0.0, 1.0, dura)
	tw.tween_callback(func() -> void:
		Inimigos.flecha_bate(main, para, -f.global_basis.z)
		f._acabar())
