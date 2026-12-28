## O desenho por trás de Fx.burst, Fx.smoke, Fx.faiscas, Fx.rastro_cuspe e Util.ring: os efeitos curtos que o jogo
## inteiro chama, no mesmo estilo dos golpes, dos portais e das orbes. SÓ VISUAL: roda em cada máquina.
##   estouro(raiz, pos, cor, qtd, vel, tam, vida, grav)  o que sai depende do que se pede:
##       cor viva e clara     fagulhas de quatro pontas que abrem e freiam no ar, com uma estrela no meio
##       tam >= 0,2 e leve    nuvem de tufos que recebe a luz da cena e escurece ao sumir
##       cor pálida           gotas (azulada) ou, com 14 ou mais, um sopro (alguém que some)
##       grav > -5            penas e pelos que descem balançando
##       o resto              lascas facetadas da matéria, que sobem, tombam e quicam no chão, com um pouco de pó
##   fumaca(raiz, pos, escala)      coisa ou monstro que some ou aparece: pó em anel, tufos, cinza que sobe e brasas.
##                                  Até 0,6 é só o pó do chão (rolamento, tombo)
##   faiscas(raiz, pos, de, cor, forte)   acerto sem arma: riscos para longe de quem bateu, estrela e luz curta
##   cauda(bola, cor)               projétil dos monstros: cabeça e cauda de labareda, gelo, lodo ou sombra, pela cor
##   anel(raiz, pos, cor, raio)     onda no chão que chega a `raio`: aro recortado que abre, chão tingido e pó empurrado
## Nada nasce a mais de LONGE m da câmera e, numa multidão, só LOTE efeitos por JANELA saem inteiros.
extends RefCounted

const Efeitos = preload("res://scripts/efeitos.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")

const LONGE := 58.0
const LOTE := 9
const JANELA := 160  # ms
## A fumaça dos Enfumados: roxo-cinza escuro.
const FUMO := Color(0.37, 0.33, 0.43)
const BRASA := Color(1.0, 0.45, 0.1)

static var _cache := {}
static var _lote_em := 0
static var _lote := 0


# ---------------------------------------------------------------- estouro (Fx.burst)

static func estouro(raiz: Node, pos: Vector3, cor: Color, qtd: int, vel: float, tam: float, vida: float, grav: float) -> void:
	if not vale(raiz, pos):
		return
	var cheio := _cabe()
	var viva := _viva(cor, qtd)
	var claro := maxf(cor.r, maxf(cor.g, cor.b))
	if viva and tam >= 0.2:
		fagulhas(raiz, pos, cor, qtd, vel * 0.8, clampf(tam * 0.7, 0.1, 0.24), vida, grav)
		nuvem(raiz, pos, C.paleta(cor)["fumaca"], maxi(3, qtd / 4), vel * 0.45, tam * 1.4, vida * 1.2, 0.6, 0.5)
		return
	if viva:
		fagulhas(raiz, pos, cor, qtd, vel, tam, vida, grav)
		if qtd >= 14 and cheio:
			K.estrela(raiz, Vector3.ZERO, clampf(0.35 + 0.03 * qtd + vel * 0.05, 0.6, 1.5), viva_de(cor), {"dura": 0.2, "giro": randf() * PI}).global_position = pos
		return
	if tam >= 0.2 and grav > -6.0:
		nuvem(raiz, pos, cor, qtd, vel, tam, vida, grav)
		return
	if qtd >= 14 and claro > 0.7:
		# alguém que some da cena: um sopro da cor pálida, com poucas fagulhas
		nuvem(raiz, pos, cor, 10, vel * 0.7, 0.5, vida * 1.2, 0.5, 0.6, Vector3(0.3, 0.6, 0.3))
		fagulhas(raiz, pos, cor, qtd / 2, vel, tam, vida, grav)
		return
	var chao := _chao(raiz, pos)
	if claro > 0.8 and cor.b >= cor.r and grav < -5.0:
		gotas(raiz, pos, cor, qtd, vel, tam, vida, chao)
		return
	if grav > -5.0:
		# leve: pelo e pena de bicho, que descem balançando
		load("res://scripts/vfx_mundo/bichos.gd").penas(raiz, pos, qtd, cor, maxf(0.2, pos.y - chao))
		return
	lascas(raiz, pos, cor, qtd, vel, tam, vida, chao)
	if qtd >= 7 and cheio:
		nuvem(raiz, pos, cor.lerp(Color(0.62, 0.56, 0.47), 0.5), 5, vel * 0.32, clampf(tam * 4.5, 0.32, 0.8), 0.6, 0.4, 0.5)


## Pedaços facetados da matéria de cor `cor`: sobem depressa, freiam, tombam e quicam.
static func lascas(raiz: Node, pos: Vector3, cor: Color, qtd: int, vel: float, tam: float, vida: float, chao: float) -> void:
	var pal := C.paleta(Color(cor, 1.0))
	pal["materia"] = "pedra"
	M.estilhacos(raiz, pos, 0.28 + tam, pal, {"qtd": int(qtd * 1.3) + 1, "tam": tam * 1.75, "vel": vel * 1.15, "alto": 1.05, "vida": maxf(0.55, vida * 1.4), "chao": chao,
			"forma": "lasca" if randf() < 0.6 else "caco", "cor_a": cor.darkened(0.62), "cor_b": Color(cor, 1.0).lightened(0.1), "cor_chao": Color(cor, 1.0).darkened(0.2)})


## Gotas de água que sobem em arco e caem.
static func gotas(raiz: Node, pos: Vector3, cor: Color, qtd: int, vel: float, tam: float, vida: float, chao: float) -> void:
	var agua := Color(cor.r * 0.6, cor.g * 0.78, cor.b * 0.84)
	var pal := C.paleta(agua, {"nucleo": Color(0.92, 0.98, 1.0), "borda": agua.darkened(0.55)})
	pal["materia"] = "agua"
	M.estilhacos(raiz, pos, 0.2 + tam, pal, {"forma": "gota", "qtd": int(qtd * 1.6) + 4, "tam": tam * 1.35, "vel": vel * 1.35, "alto": 1.3, "vida": maxf(0.4, vida * 1.2), "chao": chao,
			"cor_a": agua.darkened(0.12), "cor_b": Color(0.93, 0.98, 1.0)})


## Fagulhas de quatro pontas (as dos portais): saem de `pos` para cima e para os lados, freiam e se apagam. `brasa`:
## laranja fundo que vira vermelho, no lugar de `cor`.
static func fagulhas(raiz: Node, pos: Vector3, cor: Color, qtd: int, vel: float, tam: float, vida: float, grav: float, espalha: float = 78.0, brasa: bool = false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Fagulhas"
	p.mesh = _quadro_fagulha()
	p.material_override = _mat_fagulha(brasa)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.emitting = false
	p.amount = C.n(clampi(int(ceilf(qtd * (1.0 if qtd < 10 else 0.8))), 3, 26))
	p.lifetime = maxf(0.5, vida * 1.2)
	p.lifetime_randomness = 0.35
	p.explosiveness = 0.94
	p.local_coords = false
	p.particle_flag_align_y = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12 + tam
	p.direction = Vector3.UP
	p.spread = espalha
	p.initial_velocity_min = vel * 0.45
	p.initial_velocity_max = vel * 1.25
	p.damping_min = vel * 0.5
	p.damping_max = vel * 1.1
	p.gravity = Vector3(0, grav * 0.35, 0)
	var k := clampf(tam / 0.1, 0.95 if qtd >= 10 else 1.25, 1.35)  # poucas: maiores, para se ver do alto
	p.scale_amount_min = 0.38 * k
	p.scale_amount_max = 0.95 * k
	p.scale_amount_curve = C.curva(1.0, 0.12)
	p.color_ramp = _rampa_brasa() if brasa else _rampa_viva(cor)
	raiz.add_child(p)
	p.global_position = pos
	p.emitting = true
	_solta_depois(p, p.lifetime + 0.3)
	return p


## Fagulhas que não param (arma rara, brilho de um objeto): sobem devagar em volta de quem as recebe. Quem chama põe o nó
## na cena. `tam`: 1 = as grandes dos portais. `brasa`: laranja fundo que vira vermelho, no lugar de `cor`.
static func fagulhas_sempre(cor: Color, qtd: int, raio: float, tam: float, sobe: float = 0.45, vida: float = 1.3, brasa: bool = false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Fagulhas"
	p.mesh = _quadro_fagulha()
	p.material_override = _mat_fagulha(brasa)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = C.n(maxi(2, qtd))
	p.lifetime = vida
	p.lifetime_randomness = 0.5
	p.local_coords = false
	p.particle_flag_align_y = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raio
	p.direction = Vector3.UP
	p.spread = 38.0
	p.initial_velocity_min = sobe * 0.45
	p.initial_velocity_max = sobe * 1.35
	p.gravity = Vector3(0, sobe * 0.6, 0)
	p.scale_amount_min = tam * 0.45
	p.scale_amount_max = tam
	p.scale_amount_curve = _curva_pulsa()
	p.color_ramp = _rampa_brasa() if brasa else _rampa_viva(cor)
	return p


## O que um projétil do elemento `el` deixa pelo caminho: fagulhas de quatro pontas da cor dele (as do fogo e da sombra sobem,
## as outras caem) ou, na água, gotas. Filho de `no`; não para sozinho. `raio`: o do projétil (m).
static func esteira(no: Node3D, el: String, raio: float, pal: Dictionary, qtd: int) -> CPUParticles3D:
	var p: CPUParticles3D
	if el == "agua":
		p = C.emissor(no, "gota", false, raio * 0.5, C.n(qtd), 0.55)
		p.one_shot = false
		p.explosiveness = 0.0
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.scale_amount_curve = C.curva(1.0, 0.2)
		p.color_ramp = C.rampa(0.95, true)
		p.color_initial_ramp = C.sorteio([pal["energia"], pal["acento"]], [0.6, 0.4])
	else:
		p = fagulhas_sempre(pal["energia"], qtd, raio, clampf(raio * 1.2, 0.22, 1.1), 1.0, 0.55)
		no.add_child(p)
	p.name = "Fagulhas"
	p.emission_sphere_radius = raio * 0.7
	p.spread = 180.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.3
	p.gravity = Vector3(0, 0.9 if el in ["fogo", "sombra"] else -3.2, 0)
	p.emitting = true
	return p


## Tufos de fumaça ou pó com a luz da cena: abrem, escurecem e se rasgam por dentro. `alfa` 0 = o da cor; `caixa`: meia
## medida do corpo que some, de onde eles saem (zero = de um ponto).
static func nuvem(raiz: Node, pos: Vector3, cor: Color, qtd: int, vel: float, tam: float, vida: float, sobe: float, alfa: float = 0.0, caixa: Vector3 = Vector3.ZERO) -> CPUParticles3D:
	var p := nuvem_sempre(cor, qtd, vel, tam, vida, sobe, alfa, caixa)
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.9
	raiz.add_child(p)
	p.global_position = pos
	p.emitting = true
	_solta_depois(p, p.lifetime + 0.3)
	return p


## Os mesmos tufos, sem parar. Quem chama põe o nó na cena.
static func nuvem_sempre(cor: Color, qtd: int, vel: float, tam: float, vida: float, sobe: float, alfa: float = 0.0, caixa: Vector3 = Vector3.ZERO) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Nuvem"
	p.mesh = M.tufo(snappedf(clampf(tam * 2.6, 0.3, 4.0), 0.1))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = C.n(clampi(qtd, 2, 26))
	p.lifetime = maxf(0.4, vida * 1.25)
	p.lifetime_randomness = 0.35
	p.local_coords = false
	if caixa == Vector3.ZERO:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = tam * 0.7
	else:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = caixa
	p.direction = Vector3.UP
	p.spread = 75.0
	p.initial_velocity_min = vel * 0.4
	p.initial_velocity_max = vel
	p.damping_min = vel * 0.7
	p.damping_max = vel * 1.3
	p.gravity = Vector3(0, clampf(sobe, -4.0, 2.0), 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.anim_speed_min = 1.0  # o shader lê a idade daqui
	p.anim_speed_max = 1.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.35
	p.scale_amount_curve = C.curva(0.55, 1.25)
	p.color_ramp = _rampa_nuvem(cor, alfa if alfa > 0.0 else clampf(cor.a, 0.35, 0.9))
	return p


## Flocos de cinza que sobem rodando e se perdem.
static func cinzas(raiz: Node, pos: Vector3, cor: Color, qtd: int, raio: float, vida: float = 1.5) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Cinzas"
	p.mesh = _floco()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.emitting = false
	p.amount = C.n(clampi(qtd, 2, 24))
	p.lifetime = vida
	p.lifetime_randomness = 0.4
	p.explosiveness = 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raio
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.2
	p.damping_min = 0.8
	p.damping_max = 1.6
	p.tangential_accel_min = -1.2
	p.tangential_accel_max = 1.2
	p.gravity = Vector3(0, 0.35, 0)
	p.particle_flag_rotate_y = true
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -240.0
	p.angular_velocity_max = 240.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	p.scale_amount_curve = C.curva(1.0, 0.15)
	p.color = Color(cor, 1.0)
	raiz.add_child(p)
	p.global_position = pos
	p.emitting = true
	_solta_depois(p, vida + 0.3)
	return p


# ---------------------------------------------------------------- fumaça (Fx.smoke)

static func fumaca(raiz: Node, pos: Vector3, escala: float = 1.0) -> void:
	if not vale(raiz, pos):
		return
	var s := clampf(escala, 0.25, 4.5)
	var piso := Vector3(pos.x, _chao(raiz, pos), pos.z)
	var pal := C.paleta(BRASA, {"fumaca": FUMO})
	var perto := pos.y - piso.y < 2.6 + s
	if s <= 0.6:
		# tombo, rolamento, arranque: é o chão que levanta
		if perto:
			M.poeira(raiz, piso, 0.6 + 0.6 * s, pal, {"qtd": 10, "tam": 0.7 + 0.7 * s, "alfa": 0.95, "sobe": 0.55, "dura": 0.65, "calor": 0.0,
					"cor": _po(raiz, piso)})
		else:
			nuvem(raiz, pos, Color(FUMO, 0.85), 6, 1.2, 0.5 * s + 0.12, 0.9, 1.0)
		return
	var cheio := _cabe()
	if perto:
		M.poeira(raiz, piso, 1.0 * s, pal, {"qtd": int(clampf(10.0 * s, 8.0, 20.0)), "tam": 0.85 * s, "alfa": 0.85, "sobe": 0.45, "dura": 0.9, "calor": 0.08,
				"cor": _po(raiz, piso).lerp(FUMO, 0.4)})
	nuvem(raiz, pos, Color(FUMO, 0.92), int(clampf(13.0 * s, 9.0, 26.0)), 2.2 * sqrt(s), 0.6 * s if s < 1.6 else 0.32 + 0.4 * s, 1.0, 1.2, 0.0, Vector3(0.42, 0.6, 0.42) * s)
	cinzas(raiz, pos, FUMO.darkened(0.35), int(clampf(9.0 * s, 6.0, 22.0)), 0.45 * s, 1.3 + 0.15 * s)
	if cheio:
		fagulhas(raiz, pos + Vector3(0, 0.25 * s, 0), BRASA, int(clampf(6.0 * s, 5.0, 14.0)), 2.4 + 0.7 * s, 0.07 + 0.02 * s, 0.95, 2.0, 60.0, true)


# ---------------------------------------------------------------- acerto (Fx.faiscas)

static func faiscas(raiz: Node, pos: Vector3, de: Vector3, cor: Color, forte: bool = false) -> void:
	if not vale(raiz, pos):
		return
	var dir := (pos - de) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.UP * 0.6
	var pal := viva_de(cor)
	M.faiscas(raiz, pos, 0.45, pal, {"qtd": 17 if forte else 9, "dir": dir * 1.3, "alto": 0.6, "vida": 0.4})
	if not _cabe():
		return
	K.estrela(raiz, Vector3.ZERO, 1.15 if forte else 0.75, pal, {"dura": 0.17 if forte else 0.12, "giro": randf() * PI}).global_position = pos
	if forte:
		var no := C.temporario(raiz, pos + Vector3(0, 0.3, 0), "Clarao", 0.3)
		C.luz(no, Vector3.ZERO, pal["energia"], 1.6, 3.2, 0.14)


# ---------------------------------------------------------------- projétil dos monstros (Fx.rastro_cuspe)

## Cabeça e cauda presas a `bola`; olham para onde ela vai e somem com ela. O caroço liso que ela trazia sai.
static func cauda(bola: Node3D, cor: Color, raio: float = 0.24) -> void:
	if bola == null or not C.ok(bola):
		return
	if bola is MeshInstance3D:
		(bola as MeshInstance3D).mesh = null
	var el := _elemento_da_cor(cor)
	var no := Cauda.new()
	no.name = "Cauda"
	bola.add_child(no)
	var pal := viva_de(cor)
	no.dardo = load("res://scripts/vfx_tiro.gd").dardo(no, el, raio, raio * 6.0, {"pal": pal, "bola": 0.55, "ritmo": 1.3})
	no.comprida = raio * 6.0
	esteira(no, el, raio, pal, 14)


static func _elemento_da_cor(c: Color) -> String:
	if c.s < 0.22:
		return "gelo" if c.b >= c.r else "terra"
	if c.h < 0.14 or c.h > 0.94:
		return "fogo"
	if c.h < 0.46:
		return "agua"  # lodo e veneno: a bola mole
	return "gelo" if c.h < 0.66 else "sombra"


## Vira a cabeça do projétil para onde ele anda; a cauda nunca passa do caminho já feito.
class Cauda extends Node3D:
	var dardo: MeshInstance3D
	var comprida := 1.4
	var _antes := Vector3.INF
	var _andou := 0.0

	func _process(_delta: float) -> void:
		var aqui := global_position
		if _antes.is_finite():
			var v := aqui - _antes
			var d := v.length()
			if d > 0.002:
				_andou += d
				look_at(aqui + v, Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT)
				(dardo.material_override as ShaderMaterial).set_shader_parameter("cauda", minf(comprida, _andou))
		_antes = aqui


# ---------------------------------------------------------------- onda no chão (Util.ring)

static func anel(raiz: Node, pos: Vector3, cor: Color, raio: float) -> void:
	if not vale(raiz, pos, raio):
		return
	var pal := viva_de(cor)
	var some := clampf(0.28 + raio * 0.025, 0.32, 0.65)
	M.clarao(raiz, pos, raio * 0.42, pal, {"dura": 0.32, "tinge": 0.55, "luz": 0.45, "escurece": 0.4, "brilho": 0.2})
	K.aro(raiz, _no_relevo(raiz, pos, raio), raio * 0.42, raio, pal, {"pontas": "lasca", "fundo": 0.45, "dentes": 3.0, "largura": clampf(raio * 0.32, 0.35, 2.0), "some": some})
	if _cabe():
		M.poeira(raiz, pos, raio * 0.7, pal, {"qtd": int(clampf(9.0 + raio * 2.0, 12.0, 24.0)), "de": raio * 0.35, "anda": raio * 0.6, "tam": clampf(raio * 0.42, 0.85, 1.9), "alfa": 0.9,
				"sobe": 0.5, "dura": some + 0.35, "calor": 0.25, "cor": _po(raiz, pos)})


# ---------------------------------------------------------------- ajudantes

## Vale desenhar ali? (cena aberta, com tela, e a menos de LONGE m da câmera)
static func vale(raiz: Node, pos: Vector3, raio: float = 0.0) -> bool:
	if not C.ok(raiz) or not raiz is Node3D or (DisplayServer.get_name() == "headless" and not OS.has_environment("VFX_SEM_TELA")):
		return false
	var cam := raiz.get_viewport().get_camera_3d()
	return cam == null or cam.global_position.distance_to(pos) < LONGE + raio


## Ainda cabe um efeito inteiro nesta janela?
static func _cabe() -> bool:
	var agora := Time.get_ticks_msec()
	if agora - _lote_em > JANELA:
		_lote_em = agora
		_lote = 0
	_lote += 1
	return _lote <= LOTE


## Cor que acende (brasa, cristal, magia), e não a de uma matéria clara (madeira, pena, palha). Estouro de 14 para cima é
## sempre festa ou magia: basta ser clara.
static func _viva(c: Color, qtd: int = 0) -> bool:
	var claro := maxf(c.r, maxf(c.g, c.b))
	return (c.s > 0.15 and claro > 0.7) if qtd >= 14 else (c.s > 0.3 and claro > 0.9)


## Paleta de luz de uma cor qualquer, com a crista e o meio-tom dos portais.
static func viva_de(cor: Color) -> Dictionary:
	var c := Color(cor, 1.0)
	if c.s < 0.12:
		return C.paleta(c)
	var v := PortalVfx.viva(c)
	return C.paleta(v, {"nucleo": PortalVfx.clara(v), "borda": PortalVfx.media(v, 0.32), "acento": PortalVfx.clara(v).lerp(v, 0.5)})


## Cor do pó que levanta daquele chão: a dele, clareada.
static func _po(raiz: Node, pos: Vector3) -> Color:
	return M.cor_chao(raiz, pos).lerp(Color(0.84, 0.76, 0.62), 0.6)


## Um palmo acima do chão, deitado na ladeira que houver dentro de `raio`.
static func _no_relevo(raiz: Node, pos: Vector3, raio: float) -> Transform3D:
	var o := pos + Vector3(0, 0.16, 0)
	var giro := Basis(Vector3.UP, randf() * TAU)
	var t := Efeitos._terreno(raiz) if M._segue(raiz, pos) else null
	if t == null:
		return Transform3D(giro, o)
	var d := raio * 0.7
	var x := Vector3(d * 2.0, float(t.altura(pos + Vector3(d, 0, 0))) - float(t.altura(pos - Vector3(d, 0, 0))), 0)
	var z := Vector3(0, float(t.altura(pos + Vector3(0, 0, d))) - float(t.altura(pos - Vector3(0, 0, d))), d * 2.0)
	x = x.normalized()
	var y := z.normalized().cross(x).normalized()
	return Transform3D(Basis(x, y, x.cross(y)) * giro, o)


## Altura do chão embaixo de `pos`: o relevo, ou o piso de onde o efeito costuma sair (1 m abaixo).
static func _chao(raiz: Node, pos: Vector3) -> float:
	var t := Efeitos._terreno(raiz)
	if t != null:
		var h := float(t.altura(pos))
		if absf(pos.y - h) < 6.0:
			return h
	return pos.y - 0.75


static func _solta_depois(no: Node, s: float) -> void:
	no.get_tree().create_timer(s).timeout.connect(no.queue_free)


## A fagulha dos portais, menos forte: aqui saem muitas juntas e, somadas, ficariam brancas.
static func _mat_fagulha(brasa: bool = false) -> ShaderMaterial:
	var k := "mf|%s" % brasa
	if not _cache.has(k):
		var m := PortalVfx.material_fagulha().duplicate() as ShaderMaterial
		m.set_shader_parameter("forca", 1.1 if brasa else 1.35)
		m.set_shader_parameter("miolo", 0.03 if brasa else 0.12)
		_cache[k] = m
	return _cache[k]


static func _quadro_fagulha() -> QuadMesh:
	if not _cache.has("qf"):
		var q := QuadMesh.new()
		q.size = Vector2(0.42, 1.15)
		_cache["qf"] = q
	return _cache["qf"]


## Nasce pequena, abre e se apaga.
static func _curva_pulsa() -> Curve:
	if not _cache.has("pulsa"):
		var c := Curve.new()
		c.add_point(Vector2(0.0, 0.1))
		c.add_point(Vector2(0.22, 1.0))
		c.add_point(Vector2(0.65, 0.75))
		c.add_point(Vector2(1.0, 0.0))
		_cache["pulsa"] = c
	return _cache["pulsa"]


static func _floco() -> Mesh:
	if not _cache.has("floco"):
		var f := PrismMesh.new()
		f.size = Vector3(0.075, 0.06, 0.012)
		f.left_to_right = 0.3
		var m := StandardMaterial3D.new()
		m.roughness = 1.0
		m.metallic_specular = 0.1
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		f.material = m
		_cache["floco"] = f
	return _cache["floco"]


## Os shaders das partículas usam COLOR como luz (linear), sem converter: sem isto toda cor sai lavada.
static func _luz_de(c: Color, a: float) -> Color:
	return Color(c.srgb_to_linear(), a)


static func _rampa_viva(cor: Color) -> Gradient:
	var k := "rv|" + cor.to_html(false)
	if not _cache.has(k):
		var pal := viva_de(cor)
		var g := Gradient.new()
		var en: Color = pal["energia"]
		g.set_color(0, _luz_de(en.lerp(pal["nucleo"], 0.45), 1.0))
		g.set_color(1, _luz_de(pal["borda"], 0.0))
		g.add_point(0.1, _luz_de(en, 1.0))
		g.add_point(0.6, _luz_de(en.lerp(pal["borda"], 0.35), 0.95))
		_cache[k] = g
	return _cache[k]


## Brasa que se solta da fumaça: laranja fundo que vira vermelho e apaga (a fagulha viva sairia quase branca).
static func _rampa_brasa() -> Gradient:
	if not _cache.has("brasa"):
		var g := Gradient.new()
		g.set_color(0, _luz_de(Color(1.0, 0.62, 0.25), 0.0))
		g.set_color(1, _luz_de(Color(0.55, 0.14, 0.06), 0.0))
		g.add_point(0.1, _luz_de(Color(1.0, 0.6, 0.22), 1.0))
		g.add_point(0.55, _luz_de(Color(0.95, 0.38, 0.12), 0.95))
		_cache["brasa"] = g
	return _cache["brasa"]


static func _rampa_nuvem(cor: Color, a: float) -> Gradient:
	var k := "rn|%s|%.2f" % [cor.to_html(false), a]
	if not _cache.has(k):
		var g := Gradient.new()
		g.set_color(0, _luz_de(cor.lightened(0.12), 0.0))
		g.set_color(1, _luz_de(cor.darkened(0.4), 0.0))
		g.add_point(0.03, _luz_de(cor.lightened(0.12), a))
		g.add_point(0.55, _luz_de(cor.darkened(0.12), a * 0.85))
		_cache[k] = g
	return _cache[k]
