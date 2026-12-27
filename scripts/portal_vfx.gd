## Portal de energia: o efeito de TODOS os portais do jogo (Portal do Guardião, saída da Arena, Fenda,
## Pedra-Portal e volta à vila). Um nó só, montado por código: véu em vórtice (portal_arco/solto/vazio.gdshader),
## luz pintada no chão em volta (portal_chao.gdshader), fagulhas compridas (centelha.gdshader) e a luz "Luz".
## Abre como um risco de luz que se alarga, fecha murchando e dá um pulso quando alguém atravessa.
##   var v := PortalVfx.criar(pai, {"forma": PortalVfx.ARCO, "meio": Vector2(0.95, 1.42), "cor": cor, "pos": Vector3(0, 1.9, 0.5)})
##   v.abrir(true)          # abre com animação e som; abrir(true, false) = já aparece aberto
## Só visual e local: cada PC monta o seu a partir do estado que já chega pela rede. Quem acorda o que está perto
## (longe ele abre e fecha de uma vez, sem animação nem som), toca o zumbido e percebe quem atravessou é
## scripts/portais.gd.
extends Node3D

## Acabou de fechar (o véu sumiu).
signal fechou

const C = preload("res://scripts/vfx_camadas.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const CHAO = preload("res://scripts/portal_chao.gdshader")
const CENTELHA = preload("res://scripts/centelha.gdshader")

## Arco: enche o vão de um arco de pedra. Solto: oval no ar, com fitas por fora. Vazio: a Fenda.
enum {ARCO, SOLTO, VAZIO}
const VEU := {
	ARCO: preload("res://scripts/portal_arco.gdshader"),
	SOLTO: preload("res://scripts/portal_solto.gdshader"),
	VAZIO: preload("res://scripts/portal_vazio.gdshader"),
}
## O quadro do véu passa da beira para caberem as fitas e a fumaça de fora.
const FOLGA := {ARCO: 1.0, SOLTO: 1.6, VAZIO: 1.7}
const GRUPO := "portais_vfx"
const ABRE := 1.25
const FECHA := 0.7

var forma := ARCO
var cor := Color(1.0, 0.45, 0.12)
var cor_clara := Color(1.0, 0.85, 0.6)
var meio := Vector2(0.92, 1.42)
var deitado := false
var aberto := false
var com_som := true
var tom := 1.0
var luz: OmniLight3D
var _luz_forca := 2.0
var _abertura := 0.0
var _pulso := 0.0
var _veu: MeshInstance3D
var _chao: MeshInstance3D
var _fagulhas: CPUParticles3D
var _mats: Array[ShaderMaterial] = []
var _tw: Tween
var _tw_pulso: Tween
var _perto := false
static var _energia: Texture2D
static var _semente := 0


## Opções: "forma", "meio" (metade da largura e da altura do vão, em metros), "cor", "pos" (centro do vão),
## "deitado" (no chão), "alcance" (luz no chão) e "tras" (quanto dela vai para trás, 0 a 1), "piso" (altura do chão
## a partir do centro do vão), "luz" (energia; 0 = sem), "luz_alcance", "luz_pos", "raio", "fagulhas",
## "som" (false = mudo), "tom" (afinação dos sons: a Fenda é mais grave).
static func criar(pai: Node3D, op: Dictionary) -> Node3D:
	var v = (load("res://scripts/portal_vfx.gd") as GDScript).new()
	v.name = "Veu"
	v._montar(op)
	pai.add_child(v)
	return v


## A cor do portal com mais força: as cores dos artefatos são claras demais para um vórtice.
static func viva(c: Color) -> Color:
	return Color.from_hsv(c.h, clampf(c.s * 1.35 + 0.28, 0.0, 0.94), 1.0)


## A crista da luz puxa para o vizinho mais claro da cor (laranja vira amarelo, azul vira ciano, roxo vira rosa)
## e o meio-tom para o lado oposto (laranja vira vermelho), como brasa e raio de verdade. Só clarear com branco
## deixava o laranja rosado, e só escurecer deixava marrom.
static func clara(c: Color) -> Color:
	return Color.from_hsv(fposmod(c.h + _giro_do_tom(c.h), 1.0), c.s * 0.42, 1.0)


static func media(c: Color, valor := 0.55) -> Color:
	return Color.from_hsv(fposmod(c.h - _giro_do_tom(c.h) * (0.75 if c.h > 0.13 else 0.4), 1.0), minf(c.s * 1.05, 0.96), valor)


static func _giro_do_tom(h: float) -> float:
	return 0.055 if h < 0.13 else (-0.035 if h < 0.45 else (-0.045 if h < 0.68 else 0.045))


## Textura de energia com os níveis de detalhe: a importação do projeto não os guarda, e sem eles o centro do
## vórtice (onde a textura fica minúscula) chuviscaria.
static func energia() -> Texture2D:
	if _energia == null:
		var im: Image = Efeitos.tex("energia").get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGB8)
		im.generate_mipmaps()
		_energia = ImageTexture.create_from_image(im)
	return _energia


func _montar(op: Dictionary) -> void:
	add_to_group(GRUPO)
	forma = op.get("forma", ARCO)
	meio = op.get("meio", meio)
	deitado = op.get("deitado", false)
	com_som = op.get("som", true)
	tom = op.get("tom", 0.82 if forma == VAZIO else 1.0)
	position = op.get("pos", Vector3.ZERO)
	visible = false
	cor = viva(op.get("cor", cor))
	cor_clara = clara(cor)
	var funda := Color.from_hsv(fposmod(cor.h - 0.02, 1.0), 0.9, 0.17 if forma != VAZIO else 0.07)
	_semente += 1
	var s := fposmod(float(_semente) * 0.618, 1.0)

	_veu = MeshInstance3D.new()
	_veu.name = "Pano"
	var q := QuadMesh.new()
	q.size = meio * 2.0 * float(FOLGA[forma]) + (Vector2(0.1, 0.1) if forma == ARCO else Vector2.ZERO)
	_veu.mesh = q
	_veu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if deitado:
		_veu.rotation.x = -PI / 2.0
	var m := _material(VEU[forma], s)
	m.set_shader_parameter("cor_funda", funda)
	m.set_shader_parameter("cor_media", media(cor))
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("raio", op.get("raio", meio.x * 1.08))
	m.set_shader_parameter("estica", 1.0 if deitado else 1.32)
	m.set_shader_parameter("gira", 1.0 if _semente % 2 == 0 else -1.0)
	_veu.material_override = m
	add_child(_veu)

	# luz pintada no chão
	var alcance: float = op.get("alcance", 4.4)
	var piso: float = op.get("piso", -meio.y if not deitado else 0.0)
	_chao = MeshInstance3D.new()
	_chao.name = "Chao"
	var cx := BoxMesh.new()
	cx.size = Vector3(alcance * 2.0, 4.4, alcance * 2.0)
	_chao.mesh = cx
	_chao.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chao.position.y = piso
	var mc := _material(CHAO, s)
	mc.set_shader_parameter("modo", 1 if deitado else 0)
	mc.set_shader_parameter("larg", meio.x)
	mc.set_shader_parameter("alcance", alcance)
	mc.set_shader_parameter("tras", op.get("tras", 0.55))
	mc.render_priority = -1
	_chao.material_override = mc
	add_child(_chao)

	_fagulhas = _montar_fagulhas(int(op.get("fagulhas", 18)))
	_luz_forca = op.get("luz", 2.2)
	if _luz_forca > 0.0:
		luz = OmniLight3D.new()
		luz.name = "Luz"
		luz.light_color = cor.lerp(Color.WHITE, 0.15)
		luz.omni_range = op.get("luz_alcance", 7.5)
		luz.omni_attenuation = 1.3
		luz.light_specular = 0.25
		luz.shadow_enabled = false
		luz.position = op.get("luz_pos", Vector3(0, 0.2, 0.9) if not deitado else Vector3(0, 0.9, 0))
		add_child(luz)
	_aplicar()


func _material(sh: Shader, s: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("energia", energia())
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("cor_clara", cor_clara)
	m.set_shader_parameter("semente", s)
	_mats.append(m)
	return m


static var _mat_fagulha: ShaderMaterial


static func material_fagulha() -> ShaderMaterial:
	if _mat_fagulha == null:
		_mat_fagulha = ShaderMaterial.new()
		_mat_fagulha.shader = CENTELHA
		_mat_fagulha.set_shader_parameter("desenho", Efeitos.tex("centelha"))
	return _mat_fagulha


## Fagulhas que saem da beira do vão girando com o vórtice.
func _montar_fagulhas(qtd: int) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.name = "Fagulhas"
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 1.5)
	f.mesh = q
	f.material_override = material_fagulha()
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.amount = maxi(C.n(qtd), 1)
	f.lifetime = 2.0
	f.lifetime_randomness = 0.5
	f.local_coords = false
	f.particle_flag_align_y = true
	var pts := PackedVector3Array()
	var nor := PackedVector3Array()
	var topo := meio.y - meio.x
	for i in 40:
		var a := TAU * float(i) / 40.0
		var p := Vector2(cos(a), sin(a)) * meio
		if forma == ARCO:
			p = Vector2(cos(a) * meio.x, topo + sin(a) * meio.x) if sin(a) > 0.0 else Vector2(signf(cos(a)) * meio.x, lerpf(topo, -meio.y, float(i % 10) / 10.0))
		var fora := Vector2(cos(a), sin(a))
		var tang := Vector2(-fora.y, fora.x)
		var n := Vector3(fora.x * 0.8 + tang.x * 0.55, fora.y * 0.8 + tang.y * 0.55, 0.75)
		var onde := Vector3(p.x, p.y, 0.05)
		if deitado:
			onde = Vector3(p.x * 0.9, 0.1, -p.y * 0.9)
			n = Vector3(fora.x * 0.25 + tang.x * 0.4, 1.0, -(fora.y * 0.25 + tang.y * 0.4))
		pts.append(onde)
		nor.append(n.normalized())
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
	f.emission_points = pts
	f.emission_normals = nor
	f.direction = Vector3(0, 0, 1)
	f.spread = 22.0
	f.gravity = Vector3(0, 0.25, 0)
	f.initial_velocity_min = 0.45
	f.initial_velocity_max = 1.5
	f.damping_min = 0.15
	f.damping_max = 0.5
	f.scale_amount_min = 0.24
	f.scale_amount_max = 0.78
	var cv := Curve.new()
	cv.add_point(Vector2(0.0, 0.15))
	cv.add_point(Vector2(0.18, 1.0))
	cv.add_point(Vector2(0.6, 0.8))
	cv.add_point(Vector2(1.0, 0.0))
	f.scale_amount_curve = cv
	var g := Gradient.new()
	g.set_color(0, Color(cor_clara, 0.0))
	g.add_point(0.12, Color(cor_clara, 1.0))
	g.add_point(0.5, Color(cor, 1.0))
	g.set_color(g.get_point_count() - 1, Color(cor.darkened(0.2), 0.0))
	f.color_ramp = g
	f.emitting = false
	add_child(f)
	return f


# ---------------------------------------------------------------- abrir, fechar e atravessar

## `festa` = animação e som (só com o jogador deste PC por perto). `dur` = segundos para abrir ou fechar (0 = o normal).
func abrir(sim: bool, festa: bool = true, dur: float = 0.0) -> void:
	if sim == aberto:
		return
	aberto = sim
	if _tw != null:
		_tw.kill()
	_ligar()
	if not festa or not _perto or not is_inside_tree():
		visible = sim
		_abertura = 1.0 if sim else 0.0
		_aplicar()
		if not sim:
			fechou.emit()
		return
	if sim:
		visible = true
		_som("portal_abre", 3.0)
		_jato(26, 1.0)
		_pulsar(0.8)
	else:
		_som("portal_fecha", 1.0)
	if dur <= 0.0:
		dur = ABRE if sim else FECHA
	_tw = create_tween()
	_tw.tween_method(_por_abertura, _abertura, 1.0 if sim else 0.0, dur).set_trans(Tween.TRANS_CUBIC if sim else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if sim else Tween.EASE_IN)
	if not sim:
		_tw.tween_callback(func():
			visible = false
			fechou.emit())


## Alguém entrou ou saiu por aqui: onda do meio para a beira, jato de fagulhas e o som da travessia.
func atravessar() -> void:
	if not visible:
		return
	_som("portal_passa", 2.0)
	_jato(30, 1.5)
	_pulsar(0.75)


## Longe do jogador só fica o véu: fagulhas, chão e luz dormem (portais.gd decide).
func por_perto(sim: bool) -> void:
	if sim == _perto:
		return
	_perto = sim
	_ligar()


func acordado() -> bool:
	return _perto


func _ligar() -> void:
	_chao.visible = _perto
	_fagulhas.emitting = _perto and aberto
	if luz != null:
		luz.visible = _perto


func _por_abertura(v: float) -> void:
	_abertura = v
	_aplicar()


func _pulsar(dur: float) -> void:
	if _tw_pulso != null:
		_tw_pulso.kill()
	_tw_pulso = create_tween()
	_tw_pulso.tween_method(func(v: float):
		_pulso = v
		_aplicar(), 1.0, 0.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _aplicar() -> void:
	for m in _mats:
		m.set_shader_parameter("abertura", _abertura)
		m.set_shader_parameter("pulso", _pulso)
	if luz != null:
		luz.light_energy = _luz_forca * _abertura * (1.0 + 1.6 * _pulso)


## Jato curto de fagulhas para fora, por cima das que já orbitam.
func _jato(qtd: int, forca: float) -> void:
	if not is_inside_tree() or not _perto:
		return
	var f: CPUParticles3D = _fagulhas.duplicate()
	f.name = "Jato"
	f.amount = maxi(C.n(qtd), 1)
	f.one_shot = true
	f.explosiveness = 0.92
	f.lifetime = 0.95
	f.initial_velocity_min = 1.6 * forca
	f.initial_velocity_max = 4.6 * forca
	f.damping_min = 2.0
	f.damping_max = 4.5
	f.scale_amount_min = 0.35
	f.scale_amount_max = 1.1
	add_child(f)
	f.emitting = true
	f.create_tween().tween_callback(f.queue_free).set_delay(1.6)  # presa à fagulha: morre junto se o portal sumir antes


func _som(nome: String, db: float) -> void:
	if com_som and is_inside_tree():
		Fx.play_em(nome, global_position, db, 0.05, tom)
