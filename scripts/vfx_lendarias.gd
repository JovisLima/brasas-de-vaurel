## Especiais e Supremas das 6 lendárias antigas, no nível da magia profana (camadas de scripts/vfx_camadas.gd).
## SÓ VISUAL: chamado por HabArma.visual (anfitrião e convidado, com os mesmos arrays de sempre) e pela
## fonte_cura.gd (Nascente). Não mexe em vida, dano, alvo nem rede.
## Orçamento (Qualidade alta/média; "baixa" = metade das partículas e sem luz): Especial ≤ 64 partículas,
## Suprema ≤ 150, ≤ 4 emissores no efeito (+ até 2 por aliado nas curas/buffs), ≤ 2 luzes curtas sem sombra.
extends RefCounted

const Efeitos = preload("res://scripts/efeitos.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Util = preload("res://scripts/util.gd")


# ---------------------------------------------------------------- paletas (a partir da cor da arma)

static func paleta(arma: String, cor: Color) -> Dictionary:
	match arma:
		"lamina_sino": # brasa âmbar/laranja
			return C.paleta(cor, {"nucleo": Color(1.0, 0.86, 0.6), "borda": Color(0.42, 0.15, 0.05),
					"fumaca": Color(0.2, 0.16, 0.14), "acento": Color(1.0, 0.78, 0.35)})
		"tenaz_carapacu": # verde-água/casco
			return C.paleta(cor, {"nucleo": Color(0.8, 1.0, 0.94), "borda": Color(0.11, 0.3, 0.27),
					"fumaca": Color(0.33, 0.36, 0.33), "acento": Color(0.85, 0.95, 0.72)})
		"malho_lodo": # lodo seco com brasa por dentro
			return C.paleta(cor, {"nucleo": Color(1.0, 0.82, 0.55), "energia": Color(0.62, 0.45, 0.26),
					"borda": Color(0.27, 0.18, 0.1), "fumaca": Color(0.45, 0.39, 0.31), "acento": Color(1.0, 0.55, 0.18)})
		"fuso_cinza": # lilás claro, fios de luz (nada do roxo profano)
			return C.paleta(cor, {"nucleo": Color(0.96, 0.92, 1.0), "energia": Color(0.84, 0.72, 1.0),
					"borda": Color(0.46, 0.38, 0.56), "fumaca": Color(0.62, 0.58, 0.66), "acento": Color(1.0, 0.9, 0.75)})
		"badalo_arauto": # dourado
			return C.paleta(cor, {"nucleo": Color(1.0, 0.95, 0.75), "energia": Color(0.98, 0.76, 0.3),
					"borda": Color(0.48, 0.32, 0.1), "fumaca": Color(0.42, 0.37, 0.3), "acento": Color(1.0, 0.6, 0.2)})
		"maca_fonte": # verde-água claro, água morna
			return C.paleta(cor, {"nucleo": Color(0.86, 1.0, 0.95), "energia": Color(0.45, 0.95, 0.8),
					"borda": Color(0.14, 0.4, 0.36), "fumaca": Color(0.72, 0.86, 0.83), "acento": Color(1.0, 0.9, 0.62)})
	return C.paleta(cor)


# ---------------------------------------------------------------- Lâmina do Primeiro Sino

## Especial "Corte do Sino": arco de brasa em 3 camadas que voa `dist` m em `d`, cabeça de faíscas com luz,
## brasas e fumaça deixadas na linha, marcas queimadas no chão. 52 partículas, 3 emissores, 1 luz.
static func corte(main: Node, pos: Vector3, d: Vector3, dist: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta("lamina_sino", cor)
	d.y = 0.0
	d = d.normalized() if d.length() > 0.01 else Vector3.FORWARD
	var t := 0.35
	Efeitos.imagem(main, pos + d * 0.9 + Vector3(0, 1.1, 0), "brilho", 2.0, 0.1, Color(pal["nucleo"], 0.5), true, 0.6)
	Efeitos.chao(main, pos + d * 0.8, "anel_choque", 1.6, 0.4, Color(pal["energia"], 0.45), true, 0.2)
	# energia externa (alfa, escura) atrás, energia e núcleo (aditivos) na frente, rastro
	Efeitos.faixa(main, pos - d * 0.4, d, dist, "corte_arco", 3.6, 2.5, t + 0.05, Color(pal["borda"], 0.7), false, 0.95)
	Efeitos.faixa(main, pos, d, dist, "corte_arco", 2.8, 2.0, t, Color(pal["energia"], 0.9), true)
	Efeitos.faixa(main, pos + d * 0.15, d, dist, "corte_arco", 1.8, 1.3, t, Color(pal["nucleo"], 0.55), true, 1.02)
	Efeitos.faixa(main, pos - d * 1.2, d, dist, "rastro", 1.2, 3.4, t + 0.03, Color(pal["energia"], 0.6), true)
	var no := C.temporario(main, pos, "CorteDoSino", 2.6)
	no.basis = Basis.looking_at(d, Vector3.UP)
	# cabeça: faíscas soltas que ficam para trás + luz que anda com o corte
	var ca := C.emissor(no, "faisca", true, 0.14, C.n(22), 0.5)
	ca.one_shot = false
	ca.explosiveness = 0.0
	ca.local_coords = false
	ca.spread = 180.0
	ca.initial_velocity_min = 1.0
	ca.initial_velocity_max = 3.0
	ca.gravity = Vector3(0, -4.0, 0)
	ca.color_ramp = C.rampa(0.7)
	ca.color_initial_ramp = C.sorteio([pal["energia"], pal["nucleo"], pal["acento"]], [0.6, 0.15, 0.25])
	ca.scale_amount_curve = C.curva(1.0, 0.2)
	ca.position = Vector3(0, 1.0, 0)
	ca.emitting = true
	C.luz(ca, Vector3.ZERO, pal["energia"], 1.8, 4.5, t + 0.05)
	var tw := ca.create_tween()
	tw.tween_property(ca, "position", Vector3(0, 1.0, -dist), t)
	tw.tween_callback(ca.set.bind("emitting", false))
	# brasas e fumaça que ficam na linha (caixa ao longo do corte)
	C.depois(no, 0.12, func() -> void:
		var br := C.residuos(no, Vector3(0, 0.9, -dist * 0.5), 0.5, 0.14, C.n(20), 1.4,
				[pal["energia"], pal["fumaca"], pal["acento"]], [0.5, 0.35, 0.15], "brasa", 0.6, 1.4)
		br.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		br.emission_box_extents = Vector3(0.5, 0.2, dist * 0.5)
		var fu := C.fumaca(no, Vector3(0, 0.6, -dist * 0.5), 1.4, C.n(10), 1.6,
				[Color(pal["fumaca"], 0.3), Color(pal["borda"], 0.28)], [0.6, 0.4])
		fu.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fu.emission_box_extents = Vector3(0.4, 0.1, dist * 0.5))
	# marcas queimadas no chão e o fim do corte se desfazendo
	for i in 3:
		var p := pos + d * dist * (0.3 + i * 0.3)
		C.depois(main, t * (0.3 + i * 0.3), func() -> void:
			Efeitos.chao(main, p, "brilho", 1.0, 1.8, Color(pal["fumaca"], 0.55), false, 0.5, 0.0, 0.1))
	C.depois(main, t, func() -> void:
		Efeitos.chao(main, pos + d * dist, "anel_choque", 1.8, 0.45, Color(pal["energia"], 0.45), true, 0.2)
		Efeitos.imagem(main, pos + d * dist + Vector3(0, 1.0, 0), "brilho", 1.6, 0.15, Color(pal["nucleo"], 0.4), true, 0.5))


## Suprema "Sino Rachado": explosão de brasa em camadas, sino rachado no chão, ondas sonoras no chão e no ar,
## chafariz de brasas. 130 partículas, 4 emissores, 2 luzes.
static func sino_rachado(main: Node, pos: Vector3, raio: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta("lamina_sino", cor)
	var rc := raio * 0.7
	var no := C.explosao_camadas(main, pos, rc, pal, 2.0, {
		"nucleo_tex": "explosao_brasa_4x4", "nucleo_cor": Color(1, 1, 1, 0.95), "nucleo_aditivo": false,
		"externa_tex": "impacto_4x4", "externa_cor": Color(pal["borda"], 0.4), "altura": 1.7,
		"marca_cor": Color(1.0, 0.72, 0.5, 0.9), "faiscas": 24, "fumaca": 20, "residuos": 36,
		# fumaça de brasa clara e rala: a escura cobria a cena por 3 s de dia
		"fumaca_cores": [Color(0.42, 0.36, 0.32, 0.3), Color(pal["borda"], 0.22)], "fumaca_pesos": [0.7, 0.3],
	})
	if no == null:
		return
	no.name = "SinoRachado"
	# brasa viva nas rachaduras
	Efeitos.chao(main, pos, "rachadura", raio * 0.55, 1.4, Color(pal["energia"], 0.45), true, 0.6, 0.0, 0.1)
	# ondas sonoras do sino: no chão (3 anéis) e no ar (2 ondas em pé)
	C.aneis(main, pos, raio, [Color(pal["nucleo"], 0.5), Color(pal["energia"], 0.45)], 3, 0.12, "onda_sino", 0.7, true, 0.4)
	C.onda_ar(main, pos + Vector3(0, 1.6, 0), raio * 1.1, Color(pal["nucleo"], 0.45), 0.45)
	C.depois(main, 0.15, func() -> void:
		C.onda_ar(main, pos + Vector3(0, 1.6, 0), raio * 1.7, Color(pal["energia"], 0.35), 0.55))
	# chafariz de brasas que sobem e caem
	var up := C.emissor(no, "brasa", true, 0.2, C.n(40), 1.3)
	up.position = Vector3(0, 0.8, 0)
	up.spread = 35.0
	up.initial_velocity_min = 6.0
	up.initial_velocity_max = 10.0
	up.gravity = Vector3(0, -7.0, 0)
	up.color_ramp = C.rampa(0.6)
	up.color_initial_ramp = C.sorteio([pal["energia"], pal["acento"], pal["nucleo"]], [0.55, 0.3, 0.15])
	up.scale_amount_curve = C.curva(1.0, 0.3)
	up.emitting = true


# ---------------------------------------------------------------- Tenaz do Carapaçu

## Especial "Casco Partilhado": onda verde-água, placas de casco no chão, e em cada aliado a bolha de casco com
## placas hexagonais que se fecham nela. 14 + 20 por aliado, 1 luz.
static func escudo(main: Node, pos: Vector3, raio: float, cor: Color, dur: float) -> void:
	if not C.ok(main):
		return
	var pal := paleta("tenaz_carapacu", cor)
	var no := C.temporario(main, pos, "CascoPartilhado", 2.4)
	Efeitos.imagem(main, pos + Vector3(0, 1.1, 0), "brilho", 2.4, 0.1, Color(pal["nucleo"], 0.45), true, 0.6)
	C.luz(no, Vector3(0, 1.2, 0), pal["energia"], 1.6, 6.0, 0.3)
	Efeitos.chao(main, pos, "anel_choque", raio, 0.5, Color(pal["energia"], 0.5), true, 0.15, 0.0, 0.75)
	C.depois(main, 0.08, func() -> void:
		Efeitos.chao(main, pos, "anel_choque", raio, 0.5, Color(pal["borda"], 0.6), false, 0.15, 0.0, 0.75))
	Efeitos.chao(main, pos, "brilho", 2.2, 1.4, Color(pal["energia"], 0.4), true, 0.3, 0.0, 0.2)
	C.residuos(no, Vector3(0, 0.3, 0), 1.2, 0.12, C.n(14), 1.2, [pal["energia"], pal["nucleo"]], [0.7, 0.3], "faisca", 0.8, 1.5)
	for q in _jogadores(main, pos, raio, true):
		Efeitos.bolha_casco(q, cor, maxf(1.5, dur), 1.15)
		_placas(q, pal, 1.6, 10)
		C.aura(q, pal, 0.8, 10, {"cores": [pal["energia"], pal["acento"]], "alfa": 0.55})


## Suprema "Muralha de Carapaça": cúpula de casco que brota do chão em volta de quem usa, placas voando, poeira,
## faíscas e bolha em cada aliado. 102 partículas, 4 emissores, 2 luzes.
static func muralha(main: Node, pos: Vector3, raio: float, cor: Color, dur: float) -> void:
	if not C.ok(main):
		return
	var pal := paleta("tenaz_carapacu", cor)
	dur = maxf(1.0, dur)
	var rd := 2.6
	var no := C.temporario(main, pos, "MuralhaCarapaca", dur + 1.6)
	Efeitos.imagem(main, pos + Vector3(0, 1.4, 0), "brilho", 3.5, 0.1, Color(pal["nucleo"], 0.45), true, 0.6)
	C.luz(no, Vector3(0, 1.6, 0), pal["energia"], 2.5, 10.0, 0.3)
	C.luz(no, Vector3(0, 0.4, 0), pal["acento"], 0.8, 5.0, 0.25)
	# chão: casco, rachadura onde a cúpula rompe, anéis
	Efeitos.chao(main, pos, "brilho", rd * 1.3, dur + 0.5, Color(pal["energia"], 0.4), true, 0.3, 0.0, 0.15)
	Efeitos.chao(main, pos, "rachadura", rd * 1.5, 2.4, Color(pal["borda"], 0.75), false, 0.5, 0.0, 0.1)
	Efeitos.chao(main, pos, "anel_choque", raio, 0.55, Color(pal["energia"], 0.5), true, 0.15, 0.0, 0.75)
	C.depois(main, 0.1, func() -> void:
		Efeitos.chao(main, pos, "anel_choque", raio, 0.55, Color(pal["borda"], 0.6), false, 0.15, 0.0, 0.75))
	_cupula(no, rd, cor, dur)
	# placas de casco arrancadas do chão (caem de volta)
	var pl := C.emissor(no, "casco", false, 0.38, C.n(28), 1.2)
	pl.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	pl.emission_ring_axis = Vector3.UP
	pl.emission_ring_radius = rd
	pl.emission_ring_inner_radius = rd * 0.8
	pl.emission_ring_height = 0.1
	pl.spread = 25.0
	pl.initial_velocity_min = 4.0
	pl.initial_velocity_max = 7.0
	pl.gravity = Vector3(0, -14.0, 0)
	pl.color_ramp = C.rampa(0.9)
	pl.color_initial_ramp = C.sorteio([pal["energia"], pal["acento"]], [0.7, 0.3])
	pl.emitting = true
	C.fumaca(no, Vector3(0, 0.3, 0), rd, C.n(20), 1.8, [Color(pal["fumaca"], 0.35), Color(pal["borda"], 0.3)], [0.65, 0.35])
	C.faiscas_rasantes(no, Vector3(0, 0.3, 0), 3.0, 0.16, C.n(30), 0.8, [pal["energia"], pal["acento"]], [0.85, 0.15])
	# brilho subindo pela cúpula enquanto ela dura
	var su := C.emissor(no, "faisca", true, 0.12, C.n(24), 1.0)
	su.one_shot = false
	su.explosiveness = 0.0
	su.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	su.emission_ring_axis = Vector3.UP
	su.emission_ring_radius = rd * 0.95
	su.emission_ring_inner_radius = rd * 0.85
	su.emission_ring_height = 0.1
	su.spread = 10.0
	su.initial_velocity_min = 1.2
	su.initial_velocity_max = 2.0
	su.radial_accel_min = -1.5
	su.radial_accel_max = -1.0
	su.gravity = Vector3.ZERO
	su.color_ramp = C.rampa(0.5, true)
	su.color_initial_ramp = C.sorteio([pal["energia"], pal["nucleo"]], [0.7, 0.3])
	su.emitting = true
	C.depois(no, dur - 0.3, su.set.bind("emitting", false))
	for q in _jogadores(main, pos, raio, true):
		Efeitos.bolha_casco(q, cor, dur, 1.35)
		Efeitos.feixe(main, q.global_position, Color(pal["nucleo"], 0.5), 4.0, 1.0)


# ---------------------------------------------------------------- Malho de Lodo Seco

## Especial "Afundar": pancada que afunda o chão (miolo escuro + rachadura + lodo), torrões e respingos,
## poeira rasante e brasas do lodo seco. 56 partículas, 4 emissores, 1 luz.
static func afundar(main: Node, pos: Vector3, raio: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta("malho_lodo", cor)
	var no := C.temporario(main, pos, "Afundar", 2.6)
	Efeitos.imagem(main, pos + Vector3(0, 0.6, 0), "brilho", 2.5, 0.08, Color(pal["nucleo"], 0.4), true, 0.7)
	C.luz(no, Vector3(0, 0.6, 0), pal["acento"], 1.6, 6.0, 0.2)
	# núcleo (respingo pintado) e energia externa (nuvem de poeira em alfa)
	Efeitos.folha(main, pos + Vector3(0, 1.0, 0), "respingo_lodo_4x4", raio * 1.0, 0.55)
	Efeitos.folha(main, pos + Vector3(0, 0.9, 0), "fumaca_4x4", raio * 1.4, 0.9, Color(pal["fumaca"], 0.55), false)
	# chão: afundamento escuro, rachadura, lodo e as ondas de poeira
	Efeitos.chao(main, pos, "rachadura", raio, 1.8, Color(0.85, 0.7, 0.55), false, 0.3, 0.0, 0.12)
	Efeitos.chao(main, pos, "brilho", raio * 0.55, 2.2, Color(pal["borda"], 0.75), false, 0.6, 0.0, 0.08)
	Efeitos.chao(main, pos, "lodo", raio * 0.6, 1.8, Color(1, 1, 1, 0.85), false, 0.3, 0.0, 0.1)
	Efeitos.chao(main, pos, "anel_choque", raio * 0.6, 0.35, Color(pal["acento"], 0.35), true, 0.2, 0.0, 0.7)
	Efeitos.chao(main, pos, "anel_choque", raio, 0.5, Color(pal["borda"], 0.6), false, 0.15, 0.0, 0.75)
	# torrões que saltam e caem
	var to := C.emissor(no, "lodo", false, 0.35, C.n(18), 0.9)
	to.position = Vector3(0, 0.3, 0)
	to.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	to.emission_sphere_radius = 0.6
	to.spread = 50.0
	to.initial_velocity_min = 3.5
	to.initial_velocity_max = 6.0
	to.gravity = Vector3(0, -14.0, 0)
	to.color_ramp = C.rampa(1.0)
	to.color_initial_ramp = C.sorteio([Color.WHITE, Color(0.8, 0.7, 0.6)], [0.6, 0.4])
	to.emitting = true
	# respingos rasantes e poeira que corre pelo chão
	C.faiscas_rasantes(no, Vector3(0, 0.25, 0), raio * 0.7, 0.2, C.n(16), 0.6, [Color.WHITE, Color(0.85, 0.75, 0.62)], [0.5, 0.5], "lodo", false)
	var po := C.fumaca(no, Vector3(0, 0.25, 0), 1.6, C.n(12), 1.4, [Color(pal["fumaca"], 0.4), Color(pal["energia"], 0.3)], [0.6, 0.4])
	po.direction = Vector3.RIGHT
	po.spread = 180.0
	po.flatness = 1.0
	po.initial_velocity_min = raio * 0.8
	po.initial_velocity_max = raio * 1.2
	po.damping_min = raio * 0.6
	po.damping_max = raio * 0.9
	# brasas do lodo seco
	C.residuos(no, Vector3(0, 0.3, 0), raio * 0.3, 0.13, C.n(10), 1.2, [pal["acento"], pal["fumaca"]], [0.7, 0.3], "brasa", 0.5, 1.8)


## Suprema "Maré de Lodo": lodo que se espalha em ondas (3 frentes no chão), duas coroas de respingos e de
## torrões, poeira grossa e brasas. 126 partículas, 4 emissores, 2 luzes.
static func mare_lodo(main: Node, pos: Vector3, raio: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta("malho_lodo", cor)
	var no := C.temporario(main, pos, "MareDeLodo", 3.4)
	Efeitos.imagem(main, pos + Vector3(0, 0.8, 0), "brilho", 3.0, 0.08, Color(pal["nucleo"], 0.4), true, 0.7)
	C.luz(no, Vector3(0, 0.8, 0), pal["acento"], 2.0, 10.0, 0.3)
	C.luz(no, Vector3(0, 2.0, 0), pal["energia"], 1.0, 8.0, 0.25)
	Efeitos.folha(main, pos + Vector3(0, 1.1, 0), "respingo_lodo_4x4", 4.0, 0.55)
	Efeitos.chao(main, pos, "lodo", raio * 0.85, 2.4, Color(1, 1, 1, 0.9), false, 0.15, 0.0, 0.5)
	Efeitos.chao(main, pos, "rachadura", raio * 0.6, 2.6, Color(0.85, 0.7, 0.55), false, 0.3, 0.0, 0.12)
	Efeitos.chao(main, pos, "brilho", raio * 0.35, 2.6, Color(pal["borda"], 0.7), false, 0.6, 0.0, 0.08)
	C.aneis(main, pos, raio, [Color(pal["energia"], 0.75), Color(pal["borda"], 0.7)], 3, 0.15, "anel_choque", 0.7, false)
	Efeitos.chao(main, pos, "anel_choque", raio * 0.5, 0.4, Color(pal["acento"], 0.35), true, 0.2, 0.0, 0.7)
	# coroas de respingos acompanhando a onda
	for volta in 2:
		var rr := raio * (0.45 if volta == 0 else 0.8)
		var k := 6 if volta == 0 else 8
		C.depois(main, 0.05 + volta * 0.22, func() -> void:
			for i in k:
				var ang := TAU * (i + 0.5 * volta) / k
				Efeitos.folha(main, pos + Vector3(cos(ang), 0, sin(ang)) * rr + Vector3(0, 0.9, 0), "respingo_lodo_4x4", 2.4 + volta * 0.4, 0.55))
	# torrões em duas coroas (anel de emissão), na mesma marcha da onda
	for volta in 2:
		var rr2 := raio * (0.45 if volta == 0 else 0.8)
		var qtd := 30 if volta == 0 else 36
		C.depois(no, 0.05 + volta * 0.22, func() -> void:
			var to := C.emissor(no, "lodo", false, 0.35, C.n(qtd), 0.9)
			to.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
			to.emission_ring_axis = Vector3.UP
			to.emission_ring_radius = rr2
			to.emission_ring_inner_radius = rr2 * 0.85
			to.emission_ring_height = 0.1
			to.position = Vector3(0, 0.3, 0)
			to.spread = 30.0
			to.initial_velocity_min = 3.0
			to.initial_velocity_max = 5.5
			to.radial_accel_min = 2.0
			to.radial_accel_max = 4.0
			to.gravity = Vector3(0, -13.0, 0)
			to.color_ramp = C.rampa(1.0)
			to.color_initial_ramp = C.sorteio([Color.WHITE, Color(0.8, 0.7, 0.6)], [0.6, 0.4])
			to.emitting = true)
	C.depois(no, 0.15, func() -> void:
		C.fumaca(no, Vector3(0, 0.3, 0), 4.0, C.n(30), 2.2, [Color(pal["fumaca"], 0.4), Color(pal["energia"], 0.3)], [0.6, 0.4]))
	# (os 4 emissores: 2 coroas de torrões, poeira e brasas)
	C.residuos(no, Vector3(0, 0.3, 0), raio * 0.35, 0.15, C.n(30), 1.6, [pal["acento"], pal["fumaca"], pal["nucleo"]], [0.6, 0.3, 0.1], "brasa", 0.6, 2.5)


# ---------------------------------------------------------------- Fuso de Cinza

## Especial "Fio Curador": círculo de cura lilás, fios de luz que saem de quem usa (e vão até cada aliado),
## fios subindo em espiral e brilhos de cura em quem foi curado. 16 + 22 por aliado, 1 luz.
static func fio_curador(main: Node, pos: Vector3, raio: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta("fuso_cinza", cor)
	var no := C.temporario(main, pos, "FioCurador", 2.4)
	Efeitos.imagem(main, pos + Vector3(0, 1.2, 0), "brilho", 1.8, 0.12, Color(pal["nucleo"], 0.45), true, 0.6)
	C.luz(no, Vector3(0, 1.2, 0), pal["energia"], 1.2, 6.0, 0.3)
	Efeitos.chao(main, pos, "circulo_cura", raio, 1.4, Color(pal["energia"], 0.55), false, 0.3, 0.1)
	Efeitos.chao(main, pos, "ondinhas", raio * 0.7, 1.0, Color(pal["nucleo"], 0.35), true, 0.2)
	_teia(main, pos, raio * 0.55, 6, Color(pal["nucleo"], 0.5), 0.7)
	C.residuos(no, Vector3(0, 0.4, 0), 1.6, 0.12, C.n(16), 1.4, [pal["energia"], pal["nucleo"], pal["acento"]], [0.6, 0.3, 0.1], "faisca", 0.9, 1.0)
	var qs := _jogadores(main, pos, raio, true)
	var k := 1.0 if qs.size() <= 2 else 0.5
	for q in qs:
		var qp: Vector3 = q.global_position
		if Util.flat_dist(qp, pos) > 1.0:
			Efeitos.fio(main, pos, qp, Color(pal["nucleo"], 0.55), 0.7)
		C.aura(q, pal, 0.9, int(14 * k), {"giro": 3.0, "raio": 0.6, "alfa": 0.5})
		_brilhos(main, qp, pal, int(8 * k))
		Efeitos.feixe(main, qp, Color(pal["nucleo"], 0.4), 2.8, 0.8)


## Suprema "Tear da Vida": tear de fios subindo em coluna em quem usa, teia larga no chão, e em cada jogador
## (caídos também) um feixe, um fio até o centro e brilhos. 64 + 20 por jogador, 2 luzes.
static func tear(main: Node, pos: Vector3, raio: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta("fuso_cinza", cor)
	var no := C.temporario(main, pos, "TearDaVida", 3.2)
	Efeitos.imagem(main, pos + Vector3(0, 1.4, 0), "brilho", 3.0, 0.12, Color(pal["nucleo"], 0.4), true, 0.6)
	C.luz(no, Vector3(0, 1.5, 0), pal["energia"], 2.0, 9.0, 0.3)
	C.luz(no, Vector3(0, 4.0, 0), pal["nucleo"], 0.8, 6.0, 0.3)
	C.coluna(main, pos, 7.0, 0.9, pal, 1.4, 40, {"giro": 3.0, "feixe_alfa": 0.3, "cores": [pal["energia"], pal["nucleo"]], "pesos": [0.7, 0.3]})
	Efeitos.feixe(main, pos, Color(pal["energia"], 0.22), 8.0, 1.6)
	Efeitos.chao(main, pos, "circulo_cura", raio, 1.8, Color(pal["energia"], 0.55), false, 0.3, 0.1)
	Efeitos.chao(main, pos, "ondinhas", raio * 0.7, 1.2, Color(pal["energia"], 0.2), true, 0.2)
	Efeitos.chao(main, pos, "anel_choque", raio, 0.6, Color(pal["energia"], 0.45), true, 0.15, 0.0, 0.75)
	_teia(main, pos, raio * 0.75, 10, Color(pal["nucleo"], 0.5), 0.9)
	# fios soltos que descem devagar em volta (alfa)
	var fs := C.residuos(no, Vector3(0, 3.5, 0), 2.5, 0.12, C.n(24), 2.0, [pal["energia"], pal["nucleo"]], [0.6, 0.4], "faisca", -0.4, 0.6)
	fs.spread = 180.0
	var qs := _jogadores(main, pos, raio, false)
	var k := 1.0 if qs.size() <= 2 else 0.5
	for q in qs:
		var qp: Vector3 = q.global_position
		if Util.flat_dist(qp, pos) > 1.0:
			Efeitos.fio(main, pos, qp, Color(pal["nucleo"], 0.55), 0.9)
		Efeitos.feixe(main, qp, Color(pal["nucleo"], 0.5), 5.0, 1.4)
		C.aura(q, pal, 1.2, int(12 * k), {"giro": 3.0, "raio": 0.6, "alfa": 0.5, "subida": 2.4})
		_brilhos(main, qp, pal, int(8 * k))


# ---------------------------------------------------------------- Badalo do Arauto

## Especial "Toque de Coragem": badalada (ondas no chão e no ar), faíscas douradas e, em cada aliado, feixe,
## brilho no chão e brasas subindo. 18 + 12 por aliado, 1 luz.
static func coragem(main: Node, pos: Vector3, raio: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta("badalo_arauto", cor)
	var no := C.temporario(main, pos, "ToqueDeCoragem", 2.0)
	Efeitos.imagem(main, pos + Vector3(0, 1.3, 0), "brilho", 2.0, 0.1, Color(pal["nucleo"], 0.45), true, 0.6)
	C.luz(no, Vector3(0, 1.4, 0), pal["energia"], 1.6, 8.0, 0.3)
	C.aneis(main, pos, raio, [Color(pal["nucleo"], 0.5), Color(pal["energia"], 0.45)], 2, 0.15, "onda_sino", 0.8, true, 0.4)
	C.depois(main, 0.1, func() -> void:
		Efeitos.chao(main, pos, "anel_choque", raio, 0.55, Color(pal["borda"], 0.5), false, 0.15, 0.0, 0.75))
	C.onda_ar(main, pos + Vector3(0, 1.4, 0), 3.5, Color(pal["energia"], 0.45), 0.4)
	C.depois(main, 0.12, func() -> void:
		C.onda_ar(main, pos + Vector3(0, 1.4, 0), 5.5, Color(pal["nucleo"], 0.35), 0.5))
	C.faiscas_rasantes(no, Vector3(0, 0.8, 0), 1.6, 0.13, C.n(18), 0.6, [pal["energia"], pal["nucleo"], pal["acento"]], [0.6, 0.25, 0.15])
	var qs := _jogadores(main, pos, raio, true)
	var k := 1.0 if qs.size() <= 2 else 0.5
	for q in qs:
		var qp: Vector3 = q.global_position
		Efeitos.feixe(main, qp, Color(pal["nucleo"], 0.5), 3.2, 0.9)
		Efeitos.chao(main, qp, "brilho", 1.1, 1.0, Color(pal["energia"], 0.4), true, 0.4)
		C.aura(q, pal, 1.2, int(12 * k), {"tex": "brasa", "cores": [pal["nucleo"], pal["energia"], pal["acento"]], "pesos": [0.3, 0.5, 0.2], "alfa": 0.6, "subida": 2.0})


## Suprema "Dobre do Arauto": golpe de sino com 4 anéis concêntricos no chão, 3 ondas no ar, coluna curta de
## luz, rachadura, faíscas, poeira levantada pela onda e brasas douradas. 90 partículas, 3 emissores, 2 luzes.
static func dobre(main: Node, pos: Vector3, raio: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta("badalo_arauto", cor)
	var no := C.temporario(main, pos, "DobreDoArauto", 3.0)
	Efeitos.imagem(main, pos + Vector3(0, 1.5, 0), "brilho", 4.0, 0.1, Color(pal["nucleo"], 0.45), true, 0.6)
	C.luz(no, Vector3(0, 1.5, 0), pal["energia"], 3.0, 14.0, 0.3)
	C.luz(no, Vector3(0, 0.4, 0), pal["acento"], 1.0, 6.0, 0.25)
	Efeitos.feixe(main, pos, Color(pal["nucleo"], 0.45), 5.0, 0.6)
	Efeitos.chao(main, pos, "rachadura", raio * 0.35, 2.4, Color(pal["borda"], 0.6), false, 0.5, 0.0, 0.1)
	C.aneis(main, pos, raio, [Color(pal["nucleo"], 0.5), Color(pal["energia"], 0.5)], 4, 0.12, "onda_sino", 0.8, true, 0.4)
	C.aneis(main, pos, raio, [Color(pal["borda"], 0.6)], 2, 0.2, "anel_choque", 0.6, false)
	for i in 3:
		var tam := 4.0 + i * 3.0
		var c: Color = Color(pal["nucleo"] if i % 2 == 0 else pal["energia"], 0.4)
		C.depois(main, 0.12 * i, func() -> void:
			C.onda_ar(main, pos + Vector3(0, 1.5, 0), tam, c, 0.5))
	C.faiscas_rasantes(no, Vector3(0, 0.4, 0), 4.0, 0.16, C.n(36), 0.9, [pal["energia"], pal["nucleo"], pal["acento"]], [0.6, 0.2, 0.2])
	C.depois(no, 0.25, func() -> void:
		var po := C.fumaca(no, Vector3(0, 0.2, 0), 2.0, C.n(24), 1.6, [Color(pal["fumaca"], 0.35), Color(pal["borda"], 0.3)], [0.6, 0.4])
		po.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		po.emission_ring_axis = Vector3.UP
		po.emission_ring_radius = raio * 0.75
		po.emission_ring_inner_radius = raio * 0.55
		po.emission_ring_height = 0.1
		po.initial_velocity_min = 0.6
		po.initial_velocity_max = 1.2)
	C.residuos(no, Vector3(0, 0.6, 0), 2.0, 0.15, C.n(30), 1.8, [pal["energia"], pal["acento"], pal["fumaca"]], [0.55, 0.3, 0.15], "brasa", 0.7, 2.5)


# ---------------------------------------------------------------- Maça da Fonte Morna

## Especial "Chuva Morna": névoa clara no alto, gotas brilhantes caindo sobre a área, respingos de água no chão,
## círculo de cura e brilhos nos aliados. 48 + 8 por aliado, 1 luz.
static func chuva(main: Node, pos: Vector3, raio: float, cor: Color, dur: float) -> void:
	if not C.ok(main):
		return
	var pal := paleta("maca_fonte", cor)
	dur = maxf(0.6, dur)
	var no := C.temporario(main, pos, "ChuvaMorna", dur + 2.2)
	var alto := 5.0
	Efeitos.imagem(main, pos + Vector3(0, alto - 0.5, 0), "brilho", 5.0, 0.8, Color(pal["nucleo"], 0.3), true, 0.5)
	C.luz(no, Vector3(0, 3.0, 0), pal["energia"], 1.0, 9.0, 0.3)
	Efeitos.chao(main, pos, "circulo_cura", raio, dur + 0.4, Color(pal["energia"], 0.55), false, 0.3, 0.1)
	Efeitos.chao(main, pos, "ondinhas", raio * 0.7, dur, Color(pal["nucleo"], 0.4), true, 0.2)
	var area := raio * 0.45
	# névoa morna no alto (alfa, pouca)
	var ne := C.emissor(no, "fumaca_4x4", false, 2.4, C.n(8), 2.0, true)
	ne.position = Vector3(0, alto, 0)
	ne.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ne.emission_box_extents = Vector3(area, 0.3, area)
	ne.spread = 180.0
	ne.initial_velocity_min = 0.1
	ne.initial_velocity_max = 0.4
	ne.gravity = Vector3.ZERO
	ne.scale_amount_curve = C.curva(0.6, 1.3)
	ne.color_ramp = C.rampa(1.0, true)
	ne.color_initial_ramp = C.sorteio([Color(pal["fumaca"], 0.3), Color(pal["nucleo"], 0.25)], [0.6, 0.4])
	ne.anim_speed_min = 1.0
	ne.anim_speed_max = 1.0
	ne.emitting = true
	# gotas caindo durante `dur`
	var go := C.emissor(no, "gota", false, 0.32, C.n(40), 0.6)
	go.one_shot = false
	go.explosiveness = 0.0
	go.position = Vector3(0, alto - 0.3, 0)
	go.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	go.emission_box_extents = Vector3(area, 0.2, area)
	go.direction = Vector3.DOWN
	go.spread = 4.0
	go.initial_velocity_min = 6.0
	go.initial_velocity_max = 8.0
	go.gravity = Vector3(0, -10.0, 0)
	go.angle_min = 0.0
	go.angle_max = 0.0
	go.color_ramp = C.rampa(0.9, true)
	go.color_initial_ramp = C.sorteio([pal["nucleo"], pal["energia"]], [0.5, 0.5])
	go.emitting = true
	C.depois(no, dur, go.set.bind("emitting", false))
	# respingos (círculos de água) pelo chão, espalhados no tempo
	for i in 6:
		var p := pos + Vector3(randf_range(-area, area), 0, randf_range(-area, area))
		C.depois(main, 0.4 + dur * i / 6.0, func() -> void:
			Efeitos.chao(main, p, "ondinhas", 0.9, 0.6, Color(pal["nucleo"], 0.45), true, 0.2, 0.0, 0.6))
	var qs := _jogadores(main, pos, raio, true)
	var k := 1.0 if qs.size() <= 2 else 0.5
	for q in qs:
		var qp: Vector3 = q.global_position
		Efeitos.chao(main, qp, "brilho", 1.1, 1.2, Color(pal["energia"], 0.4), true, 0.4)
		_brilhos(main, qp, pal, int(8 * k))


## Suprema "Nascente" (fonte grande, raio ≥ 6): abertura com flash, feixe, jorro de gotas, dois anéis e luz
## curta, por cima da fonte_cura (que já tem disco, jorro pintado, gotas e luz própria). 36 partículas a mais.
static func nascente(fonte: Node3D, raio: float, cor: Color) -> void:
	if not C.ok(fonte):
		return
	var pal := paleta("maca_fonte", cor)
	var pos := fonte.global_position
	var raiz: Node = fonte.get_parent()
	Efeitos.imagem(raiz, pos + Vector3(0, 1.5, 0), "brilho", 3.5, 0.12, Color(pal["nucleo"], 0.35), true, 0.6)
	# o jorro pintado da fonte já é claro no centro: feixe em energia (não em núcleo) para não estourar
	Efeitos.feixe(raiz, pos, Color(pal["energia"], 0.3), 6.0, 1.2)
	C.aneis(raiz, pos, raio, [Color(pal["energia"], 0.5), Color(pal["nucleo"], 0.4)], 2, 0.12, "anel_choque", 0.6)
	Efeitos.chao(raiz, pos, "ondinhas", raio * 0.9, 1.4, Color(pal["energia"], 0.22), true, 0.15)
	var no := C.temporario(fonte, pos, "Nascente", 2.6)
	C.luz(no, Vector3(0, 1.5, 0), pal["energia"], 2.0, raio + 3.0, 0.3)
	var go := C.emissor(no, "gota", false, 0.26, C.n(36), 1.4)
	go.position = Vector3(0, 0.5, 0)
	go.spread = 20.0
	go.initial_velocity_min = 7.0
	go.initial_velocity_max = 10.0
	go.gravity = Vector3(0, -12.0, 0)
	go.color_ramp = C.rampa(0.75)
	go.color_initial_ramp = C.sorteio([pal["nucleo"], pal["energia"]], [0.5, 0.5])
	go.emitting = true


## Jorro curto periódico da Nascente (fonte_cura chama a cada ~2,6 s): só um flipbook, sem partícula.
static func nascente_pulso(fonte: Node3D, raio: float, cor: Color) -> void:
	if not C.ok(fonte):
		return
	var pal := paleta("maca_fonte", cor)
	Efeitos.folha(fonte, fonte.global_position + Vector3(0, raio * 0.3, 0), "jorro_agua_4x4", raio * 0.6, 0.8, Color(pal["nucleo"], 0.75), true)


# ---------------------------------------------------------------- partes

## Jogadores a até `raio` de `pos` (`vivos` = só os de pé; false = também os caídos).
static func _jogadores(main: Node, pos: Vector3, raio: float, vivos: bool) -> Array:
	var r: Array = []
	for q in main.get_tree().get_nodes_in_group("players"):
		if vivos and q.dead:
			continue
		if Util.flat_dist(q.global_position, pos) < raio:
			r.append(q)
	return r


## Teia: `qtd` fios de luz saindo de `pos` em leque, um depois do outro.
static func _teia(main: Node, pos: Vector3, comp: float, qtd: int, cor: Color, dur: float) -> void:
	var a0 := randf() * TAU
	for i in qtd:
		var ang := a0 + TAU * i / qtd
		var ate := pos + Vector3(cos(ang), 0, sin(ang)) * comp
		C.depois(main, 0.035 * i, func() -> void:
			Efeitos.fio(main, pos, ate, cor, dur))


## Brilhos de cura (estrelas aditivas, alfa contido) subindo de quem foi curado.
static func _brilhos(main: Node, pos: Vector3, pal: Dictionary, qtd: int) -> void:
	if qtd <= 0:
		return
	var no := C.temporario(main, pos, "Brilhos", 1.6)
	var b := C.emissor(no, "estrela", true, 0.3, C.n(qtd), 0.9)
	b.position = Vector3(0, 1.0, 0)
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	b.emission_sphere_radius = 0.5
	b.initial_velocity_min = 0.8
	b.initial_velocity_max = 2.0
	b.gravity = Vector3(0, 1.2, 0)
	b.color_ramp = C.rampa(0.5)
	b.color_initial_ramp = C.sorteio([pal["nucleo"], pal["energia"]], [0.5, 0.5])
	b.scale_amount_curve = C.curva(1.0, 0.3)
	b.emitting = true


## Placas de casco que se fecham num aliado (preso nele, coordenadas locais).
static func _placas(alvo: Node3D, pal: Dictionary, r: float, qtd: int) -> void:
	var p := C.emissor(alvo, "casco", false, 0.4, C.n(qtd), 0.4)
	p.local_coords = true
	p.position = Vector3(0, 1.0, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = r
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.2
	p.gravity = Vector3.ZERO
	p.radial_accel_min = -2.0 * (r - 1.0) / (0.4 * 0.4)
	p.radial_accel_max = -2.0 * (r - 1.0) / (0.4 * 0.4) * 0.85
	p.color_ramp = C.rampa(0.75, true)
	p.color_initial_ramp = C.sorteio([pal["energia"], pal["acento"]], [0.7, 0.3])
	p.scale_amount_curve = C.curva(1.0, 0.5)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(p.queue_free)


## Cúpula de casco (meia esfera) que brota do chão, segura `dur` e afunda. Material próprio (alfa animado).
static func _cupula(pai: Node3D, r: float, cor: Color, dur: float) -> void:
	var m := Efeitos.material("casco", Color(cor.r * 0.5, cor.g * 0.5, cor.b * 0.5, 0.5), true, BaseMaterial3D.BILLBOARD_DISABLED)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.45, 0.45, 0.45)
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.is_hemisphere = true
	s.radial_segments = 32
	s.rings = 12
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	mi.position = Vector3(0, -0.05, 0)
	mi.scale = Vector3(0.6, 0.05, 0.6)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.2, dur - 0.65))
	tw.tween_property(mi, "scale", Vector3(1.05, 0.05, 1.05), 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(mi.queue_free)
