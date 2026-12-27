## Efeitos dos colossos no nível da magia profana (camadas de scripts/vfx_camadas.gd), cada um na cor do seu
## elemento (sem roxo: o roxo é da magia profana). SÓ VISUAL: roda em cada máquina, não mexe em vida, dano,
## IA nem tempo de ataque.
## - `aviso`: camada extra do círculo de preparo (impactos._marca "golpe" com o kind do colosso).
## - `golpe`, `rugido`, `badalo`, `concha`: impactos no instante do dano. O anfitrião chama por
##   impactos.efeito("colosso", pos, [acao, raio, kind]) (canal Rede.efeito), que chega a `rede()` nos convidados.
## - `fase`: troca de fase (enfurecer) + aura leve presa ao visual. Anfitrião: boss._enfurecer; convidado:
##   boss.aplicar_rede quando a fase vira 2.
## - `morte`: desintegração na cor do colosso + explosão final. Anfitrião: enemy._remove; convidado:
##   main._aplicar_inimigos.
## Orçamento (Qualidade alta/média; "baixa" = metade das partículas e sem luz): golpe ≤ 80 partículas,
## fase ≤ 150 (aura ≤ 24 incluída), morte ≤ 150, ≤ 2 luzes curtas sem sombra por efeito.
extends RefCounted

const Efeitos = preload("res://scripts/efeitos.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const MagiaProfana = preload("res://scripts/magia_profana.gd")
const Elementos = preload("res://scripts/elementos.gd")

const AURA := "AuraFase2"
## Na variante elemental o detalhe do golpe é o do elemento (o do colosso que já nasce com ele).
const DETALHE_DO_ELEMENTO := {"gelo": "carapacu", "fogo": "tecelao", "raio": "arauto", "sombra": "silencio", "agua": "agua"}


# ---------------------------------------------------------------- paletas

## Paleta do colosso: chaves de vfx_camadas + "aviso" (borda do círculo de preparo), "queimado" (faixa da
## desintegração), "detrito"/"detrito_cor" (o que salta do chão), "aura_tex"/"aura_aditivo", "materia" (peças 3D).
## `kind` pode trazer a variante elemental ("carapacu:fogo", boss.kind_fx): aí a cor é a do elemento.
static func paleta(kind: String) -> Dictionary:
	if ":" in kind:
		return Elementos.paleta(kind.get_slice(":", 1))
	match kind:
		"carapacu": # gelo e casco verde-água
			return C.paleta(Color(0.34, 0.74, 0.72), {"nucleo": Color(0.86, 1.0, 0.98), "borda": Color(0.1, 0.3, 0.3),
					"fumaca": Color(0.62, 0.7, 0.72), "acento": Color(0.82, 0.95, 1.0), "aviso": Color(0.25, 0.85, 0.8),
					"queimado": Color(0.06, 0.12, 0.13), "detrito": "cristal_sal", "detrito_cor": Color(0.85, 0.97, 1.0),
					"aura_tex": "floco_gelo", "aura_aditivo": true, "materia": "gelo"})
		"mae_lodo": # lodo seco com brasa por dentro
			return C.paleta(Color(0.55, 0.42, 0.22), {"nucleo": Color(1.0, 0.8, 0.5), "borda": Color(0.22, 0.15, 0.07),
					"fumaca": Color(0.42, 0.36, 0.26), "acento": Color(1.0, 0.55, 0.18), "aviso": Color(0.9, 0.62, 0.25),
					"queimado": Color(0.1, 0.07, 0.03), "detrito": "lodo", "detrito_cor": Color(1.0, 1.0, 1.0),
					"aura_tex": "lodo", "aura_aditivo": false, "materia": "lodo", "materia_a": Color(0.15, 0.135, 0.2), "materia_b": Color(0.35, 0.335, 0.3),
					"materia_c": Color(0.68, 0.64, 0.45)})
		"tecelao": # brasa e fios sobre cinza
			return C.paleta(Color(1.0, 0.48, 0.16), {"nucleo": Color(1.0, 0.88, 0.65), "borda": Color(0.34, 0.12, 0.04),
					"fumaca": Color(0.3, 0.29, 0.31), "acento": Color(1.0, 0.8, 0.45), "aviso": Color(1.0, 0.55, 0.2),
					"queimado": Color(0.08, 0.06, 0.06), "detrito": "brasa", "detrito_cor": Color(0.5, 0.48, 0.5),
					"aura_tex": "brasa", "aura_aditivo": true, "materia": "fio"})
		"arauto": # sino dourado e ferrugem
			return C.paleta(Color(0.96, 0.74, 0.3), {"nucleo": Color(1.0, 0.95, 0.75), "borda": Color(0.4, 0.22, 0.08),
					"fumaca": Color(0.4, 0.3, 0.22), "acento": Color(0.9, 0.45, 0.2), "aviso": Color(1.0, 0.8, 0.35),
					"queimado": Color(0.12, 0.07, 0.03), "detrito": "brasa", "detrito_cor": Color(0.6, 0.38, 0.22),
					"aura_tex": "faisca", "aura_aditivo": true, "materia": "bronze"})
		"eco": # pedra e poeira do cânion com veios de brasa
			return C.paleta(Color(0.78, 0.62, 0.45), {"nucleo": Color(1.0, 0.86, 0.62), "borda": Color(0.3, 0.22, 0.15),
					"fumaca": Color(0.58, 0.5, 0.4), "acento": Color(1.0, 0.5, 0.15), "aviso": Color(1.0, 0.62, 0.3),
					"queimado": Color(0.1, 0.07, 0.05), "detrito": "brasa", "detrito_cor": Color(0.5, 0.42, 0.34),
					"aura_tex": "brasa", "aura_aditivo": false, "materia": "pedra"})
		"sentinela": # pedra do Sino Velho e badalo de bronze
			return C.paleta(Color(0.86, 0.66, 0.36), {"nucleo": Color(1.0, 0.92, 0.7), "borda": Color(0.34, 0.27, 0.19),
					"fumaca": Color(0.56, 0.52, 0.46), "acento": Color(1.0, 0.75, 0.35), "aviso": Color(1.0, 0.78, 0.4),
					"queimado": Color(0.1, 0.08, 0.06), "detrito": "brasa", "detrito_cor": Color(0.6, 0.56, 0.5),
					"aura_tex": "faisca", "aura_aditivo": true, "materia": "bronze"})
		"silencio": # escuridão fria; a única brasa é o acento
			return C.paleta(Color(0.6, 0.66, 0.74), {"nucleo": Color(0.9, 0.94, 1.0), "borda": Color(0.05, 0.05, 0.07),
					"fumaca": Color(0.05, 0.05, 0.06), "acento": Color(1.0, 0.6, 0.25), "aviso": Color(0.5, 0.4, 0.9),
					"queimado": Color(0.02, 0.02, 0.03), "detrito": "brasa", "detrito_cor": Color(0.12, 0.12, 0.14),
					"aura_tex": "fumaca", "aura_aditivo": false, "materia": "sombra",
					# tinta: o preto, o que aparece entre as cerdas, e o lodo das poças (vfx_tinta.gd, lodo.gdshaderinc)
					"tinta_a": Color(0.018, 0.014, 0.032), "tinta_b": Color(0.13, 0.1, 0.22),
					"materia_a": Color(0.02, 0.018, 0.035), "materia_b": Color(0.07, 0.055, 0.12), "materia_c": Color(0.3, 0.24, 0.5)})
	# colosso novo: brasa âmbar (assinatura do jogo)
	return C.paleta(Color(1.0, 0.5, 0.2), {"aviso": Color(1.0, 0.35, 0.2), "queimado": Color(0.08, 0.05, 0.04),
			"detrito": "brasa", "detrito_cor": Color(0.5, 0.42, 0.34), "aura_tex": "brasa", "aura_aditivo": true})


## Cor da borda do círculo de preparo (impactos._marca).
static func cor_aviso(kind: String) -> Color:
	return paleta(kind)["aviso"]


# ---------------------------------------------------------------- rede

## Visual vindo do canal Rede.efeito ("colosso": [acao, raio, kind]). Roda no anfitrião (impactos.efeito
## chama efeito_local) e nos convidados; som e tremor só no convidado (o anfitrião já toca os dele no boss).
static func rede(main: Node, pos: Vector3, args: Array) -> void:
	var acao := String(args[0])
	var raio := float(args[1]) if args.size() > 1 else 5.0
	var kind := String(args[2]) if args.size() > 2 else ""
	match acao:
		"golpe":
			golpe(main, pos, raio, kind)
		"varrida":
			varrida(main, pos, raio, kind)
		"rugido":
			rugido(main, pos, raio, kind)
		"badalo":
			badalo(main, pos, raio, kind, false)
		"badalada":
			badalo(main, pos, raio, kind, true)
	if Rede.cliente():
		var eu = main.get("player")
		var perto: bool = eu != null and is_instance_valid(eu) and (eu.global_position - pos).length() < raio + 12.0
		if acao == "badalo":
			Fx.play_em("sino", pos, 2.0, 0.05, 0.3)
		else:
			var grande := raio > 4.0  # soco, varrida e pisão curto soam e tremem menos que os golpes em área
			Fx.play_em("estrondo", pos, 4.0 if grande else -4.0)
			if perto:
				Fx.shake(0.5 if grande else 0.2)


# ---------------------------------------------------------------- preparo

## Camada extra do círculo de preparo: o chão acende na cor do colosso enquanto a poeira/energia é puxada
## para o centro até a hora do golpe (≤ 20 partículas).
static func aviso(main: Node, pos: Vector3, raio: float, tempo: float, kind: String) -> void:
	if not C.ok(main) or tempo <= 0.05:
		return
	var pal := paleta(kind)
	if kind == "silencio":
		escuridao(main, pos, raio, tempo)
		return
	Efeitos.chao(main, pos, "brilho", raio * 1.05, tempo + 0.1, Color(pal["energia"], 0.28), true, 0.25, 0.0, 0.95)
	Efeitos.chao(main, pos, "anel_choque", raio, tempo + 0.1, Color(pal["borda"], 0.55), false, 0.9, 0.0, 0.2)
	var no := C.temporario(main, pos, "AvisoColosso", tempo + 1.2)
	var vida := clampf(tempo * 0.7, 0.35, 0.9)
	var p := C.emissor(no, "faisca", true, 0.18, C.n(20), vida)
	p.one_shot = false
	p.explosiveness = 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = raio
	p.emission_ring_inner_radius = raio * 0.8
	p.emission_ring_height = 0.1
	p.position = Vector3(0, 0.25, 0)
	p.direction = Vector3.UP
	p.spread = 15.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = Vector3.ZERO
	p.radial_accel_min = -raio * 2.6
	p.radial_accel_max = -raio * 1.8
	p.color_ramp = C.rampa(0.6, true)
	p.color_initial_ramp = C.sorteio([pal["aviso"], pal["acento"]], [0.8, 0.2])
	p.emitting = true
	C.depois(no, maxf(0.05, tempo - vida * 0.5), p.set.bind("emitting", false))


## O Silêncio não acende nada: ele apaga. A escuridão se fecha no círculo, fumaça preta corre para o
## centro e um fio lilás marca a beira. ≤ 34 partículas, sem luz.
static func escuridao(main: Node, pos: Vector3, raio: float, tempo: float) -> void:
	if not C.ok(main) or tempo <= 0.05:
		return
	Efeitos.chao(main, pos, "brilho", raio * 1.7, tempo + 0.35, Color(0.01, 0.01, 0.03, 0.8), false, 0.95, 0.0, 0.2)
	Efeitos.chao(main, pos, "brilho", raio * 1.1, tempo + 0.35, Color(0.01, 0.01, 0.03, 0.9), false, 0.1, 0.0, 0.9)
	Efeitos.chao(main, pos, "onda_sino", raio, tempo + 0.1, Color(0.5, 0.4, 0.95, 0.45), true, 1.0, 0.0, 0.2)
	var no := C.temporario(main, pos, "EscuridaoSilencio", tempo + 1.4)
	var vida := clampf(tempo * 0.75, 0.4, 1.3)
	for camada in [["fumaca", false, raio * 0.42, 14, 0.75, Color(0.03, 0.03, 0.06)], ["faisca", true, 0.22, 20, 0.7, Color(0.55, 0.45, 1.0)]]:
		var p := C.emissor(no, camada[0], camada[1], camada[2], C.n(camada[3]), vida)
		p.one_shot = false
		p.explosiveness = 0.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = raio * 1.15
		p.emission_ring_inner_radius = raio * 0.9
		p.emission_ring_height = 0.3
		p.position = Vector3(0, 0.5, 0)
		p.direction = Vector3.UP
		p.spread = 20.0
		p.initial_velocity_min = 0.2
		p.initial_velocity_max = 0.7
		p.gravity = Vector3.ZERO
		p.radial_accel_min = -raio * 1.9 / (vida * vida)
		p.radial_accel_max = -raio * 1.5 / (vida * vida)
		p.color_ramp = C.rampa(camada[4], true)
		p.color = camada[5]
		p.emitting = true
		C.depois(no, maxf(0.05, tempo - vida * 0.5), p.set.bind("emitting", false))


# ---------------------------------------------------------------- golpes

## Pisão/pancada do colosso no chão (enemy._strike), no instante do dano: flash curto, poeira pintada,
## duas ondas no chão, rachadura que segue o relevo, poeira rasante, detritos e um detalhe do elemento.
## ≤ 80 partículas, 1 luz.
static func golpe(main: Node, pos: Vector3, raio: float, kind: String) -> void:
	if not C.ok(main):
		return
	var pal := paleta(kind)
	var no := C.temporario(main, pos, "GolpeColosso", 2.8)
	Efeitos.imagem(main, pos + Vector3(0, 0.7, 0), "brilho", raio * 1.0, 0.08, Color(pal["nucleo"], 0.35), true, 0.7)
	C.luz(no, Vector3(0, 1.0, 0), pal["energia"], 2.0, raio * 2.2, 0.22)
	# núcleo (estalo na cor do elemento) e nuvem de poeira em alfa
	Efeitos.folha(main, pos + Vector3(0, 0.9, 0), "impacto_4x4", raio * 0.8, 0.3, Color(pal["energia"], 0.5), true)
	Efeitos.folha(main, pos + Vector3(0, 1.0, 0), "fumaca_4x4", raio * 1.25, 0.85, Color(pal["fumaca"], 0.6), false)
	# chão: onda clara seca, onda escura atrasada, rachadura e afundamento
	Efeitos.chao(main, pos, "anel_choque", raio * 0.7, 0.3, Color(pal["acento"], 0.3), true, 0.15, 0.0, 0.6)
	Efeitos.chao(main, pos, "anel_choque", raio, 0.45, Color(pal["energia"], 0.7), false, 0.15, 0.0, 0.6)
	C.depois(no, 0.06, func() -> void:
		Efeitos.chao(main, pos, "anel_choque", raio * 1.15, 0.6, Color(pal["borda"], 0.7), false, 0.15, 0.0, 0.75))
	Efeitos.chao(main, pos, "rachadura", raio * 0.75, 2.4, Color(pal["borda"], 0.85), false, 0.5, 0.0, 0.08)
	Efeitos.chao(main, pos, "brilho", raio * 0.45, 2.0, Color(pal["fumaca"].darkened(0.4), 0.6), false, 0.6, 0.0, 0.08)
	# poeira que corre pelo chão, detritos que saltam e caem, centelhas rasantes
	_poeira_rasante(no, raio, C.n(16), [Color(pal["fumaca"], 0.45), Color(pal["borda"], 0.35)])
	_detritos(no, pal, 0.28, C.n(22), 6.5)
	C.faiscas_rasantes(no, Vector3(0, 0.3, 0), raio * 0.8, 0.16, C.n(16), 0.5, [pal["acento"], pal["nucleo"]], [0.8, 0.2])
	_detalhe(main, no, pos, raio, kind, pal, 1.0)


## Varrida: o braço passa rente e levanta poeira e centelhas, sem rachar o chão. ≤ 40 partículas, sem luz.
static func varrida(main: Node, pos: Vector3, raio: float, kind: String) -> void:
	if not C.ok(main):
		return
	var pal := paleta(kind)
	var no := C.temporario(main, pos, "VarridaColosso", 2.0)
	Efeitos.chao(main, pos, "anel_choque", raio, 0.35, Color(pal["energia"], 0.5), false, 0.3, 0.0, 0.6)
	Efeitos.folha(main, pos + Vector3(0, 0.8, 0), "fumaca_4x4", raio * 0.9, 0.7, Color(pal["fumaca"], 0.4), false)
	_poeira_rasante(no, raio, C.n(18), [Color(pal["fumaca"], 0.45), Color(pal["borda"], 0.35)])
	C.faiscas_rasantes(no, Vector3(0, 0.6, 0), raio, 0.16, C.n(16), 0.45, [pal["acento"], pal["nucleo"]], [0.8, 0.2])


## Rugido-Eco (boss._rugido_eco): onda de som em pé, três ondas de poeira até a borda, rachadura grande e
## pedras soltas. ≤ 80 partículas, 1 luz.
static func rugido(main: Node, pos: Vector3, raio: float, kind: String) -> void:
	if not C.ok(main):
		return
	var pal := paleta(kind)
	var no := C.temporario(main, pos, "RugidoColosso", 3.0)
	C.luz(no, Vector3(0, 2.0, 0), pal["acento"], 2.2, raio * 1.2, 0.3)
	C.onda_ar(main, pos + Vector3(0, 3.0, 0), raio * 0.9, Color(pal["nucleo"], 0.4), 0.55)
	C.depois(no, 0.12, func() -> void:
		C.onda_ar(main, pos + Vector3(0, 3.0, 0), raio * 1.4, Color(pal["energia"], 0.3), 0.7))
	C.aneis(main, pos, raio, [Color(pal["energia"], 0.45), Color(pal["borda"], 0.65)], 3, 0.1, "anel_choque", 0.6, false, 0.6)
	Efeitos.chao(main, pos, "rachadura", raio * 0.45, 2.6, Color(pal["borda"], 0.85), false, 0.4, 0.0, 0.1)
	_poeira_rasante(no, raio * 0.75, C.n(24), [Color(pal["fumaca"], 0.45), Color(pal["energia"], 0.3)])
	_detritos(no, pal, 0.3, C.n(20), 7.0)
	C.faiscas_rasantes(no, Vector3(0, 0.4, 0), raio * 0.6, 0.18, C.n(20), 0.6, [pal["acento"], pal["nucleo"]], [0.8, 0.2])


## Sino do Arauto (boss._toll) e badalada da Sentinela (impacto no chão: `no_chao`): ondas de som douradas
## em pé e no chão; no impacto, também o pisão (rachadura, poeira, detritos). ≤ 80 partículas, 1 luz.
static func badalo(main: Node, pos: Vector3, raio: float, kind: String, no_chao: bool) -> void:
	if not C.ok(main):
		return
	var pal := paleta(kind)
	var no := C.temporario(main, pos, "BadaloColosso", 3.0)
	var alto := Vector3(0, 3.5, 0)
	C.luz(no, alto, pal["nucleo"], 1.8, 12.0, 0.3)
	Efeitos.imagem(main, pos + alto, "brilho", 3.0, 0.1, Color(pal["nucleo"], 0.4), true, 0.6)
	for i in 3:
		C.depois(no, 0.16 * i, func() -> void:
			C.onda_ar(main, pos + alto, 4.0 + 3.5 * i, Color(pal["energia"], 0.45 - 0.1 * i), 0.6))
	C.aneis(main, pos, raio, [Color(pal["energia"], 0.45), Color(pal["acento"], 0.35)], 3, 0.16, "anel_choque", 0.7, true, 0.6)
	var notas := C.emissor(no, "faisca", true, 0.2, C.n(18), 1.0)
	notas.position = alto
	notas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	notas.emission_sphere_radius = 0.8
	notas.spread = 180.0
	notas.initial_velocity_min = 3.0
	notas.initial_velocity_max = 6.0
	notas.damping_min = 3.0
	notas.damping_max = 5.0
	notas.gravity = Vector3(0, -1.0, 0)
	notas.color_ramp = C.rampa(0.6)
	notas.color_initial_ramp = C.sorteio([pal["nucleo"], pal["energia"], pal["acento"]], [0.3, 0.6, 0.1])
	notas.emitting = true
	if no_chao:
		Efeitos.chao(main, pos, "rachadura", raio * 0.5, 2.4, Color(pal["borda"], 0.85), false, 0.5, 0.0, 0.08)
		_poeira_rasante(no, raio * 0.6, C.n(18), [Color(pal["fumaca"], 0.45), Color(pal["borda"], 0.35)])
		_detritos(no, pal, 0.28, C.n(18), 6.0)


## Concha do Carapaçu rachando (boss._crack_shell e, no convidado, aplicar_rede): estilhaços de gelo e
## pedra saltando do casco, névoa fria, flash e um estalo. ≤ 70 partículas, 1 luz.
static func concha(main: Node, pos: Vector3, kind: String = "carapacu") -> void:
	if not C.ok(main):
		return
	var pal := paleta(kind)
	var alto := pos + Vector3(0, 4.0, 0)
	var no := C.temporario(main, alto, "ConchaColosso", 2.6)
	Efeitos.imagem(main, alto, "brilho", 5.0, 0.1, Color(pal["nucleo"], 0.45), true, 0.6)
	C.luz(no, Vector3.ZERO, pal["energia"], 2.4, 10.0, 0.3)
	Efeitos.folha(main, alto, "impacto_4x4", 4.5, 0.35, Color(pal["energia"], 0.55), true)
	C.onda_ar(main, alto, 6.0, Color(pal["acento"], 0.4), 0.45)
	var gelo := C.emissor(no, String(pal["detrito"]), false, 0.4, C.n(24), 1.3)
	gelo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	gelo.emission_sphere_radius = 1.2
	gelo.spread = 80.0
	gelo.initial_velocity_min = 4.0
	gelo.initial_velocity_max = 8.0
	gelo.gravity = Vector3(0, -14.0, 0)
	gelo.angle_min = -180.0
	gelo.angle_max = 180.0
	gelo.color_ramp = C.rampa(1.0)
	gelo.color_initial_ramp = C.sorteio([pal["detrito_cor"], pal["acento"]], [0.7, 0.3])
	gelo.emitting = true
	var pedra := C.emissor(no, "brasa", false, 0.45, C.n(16), 1.2)
	pedra.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	pedra.emission_sphere_radius = 1.0
	pedra.spread = 70.0
	pedra.initial_velocity_min = 3.0
	pedra.initial_velocity_max = 6.0
	pedra.gravity = Vector3(0, -16.0, 0)
	pedra.color_ramp = C.rampa(1.0)
	pedra.color_initial_ramp = C.sorteio([Color(0.55, 0.6, 0.66), Color(0.4, 0.44, 0.5)], [0.6, 0.4])
	pedra.emitting = true
	C.fumaca(no, Vector3.ZERO, 3.0, C.n(12), 1.6, [Color(pal["fumaca"], 0.45), Color(pal["acento"], 0.3)], [0.6, 0.4])
	C.faiscas_rasantes(no, Vector3.ZERO, 3.0, 0.16, C.n(16), 0.5, [pal["nucleo"], pal["acento"]], [0.5, 0.5])


# ---------------------------------------------------------------- troca de fase

## Fase 2 (enfurecer): onda de choque grande no chão e no ar, coluna na cor do colosso e explosão em camadas
## na base; deixa uma aura leve presa ao visual (1 emissor, ≤ 24 partículas) que some na morte.
## ≤ 150 partículas no total, 2 luzes curtas.
static func fase(boss) -> void:
	if boss == null or not is_instance_valid(boss) or not C.ok(boss):
		return
	var main: Node = boss.main
	if main == null or boss.visual == null:
		return
	var kind: String = boss.kind_fx()
	var pal := paleta(kind)
	var pos: Vector3 = boss.global_position
	C.explosao_camadas(main, pos, 6.0, pal, 2.0, {"faiscas": 28, "fumaca": 22, "residuos": 24,
			"residuo_tex": String(pal["detrito"]) if kind != "carapacu" else "floco_gelo",
			"residuo_cores": [pal["energia"], pal["fumaca"], pal["acento"]], "residuo_grav": 0.8,
			"altura": 2.5, "externa_tex": "fumaca_4x4", "externa_cor": Color(pal["fumaca"], 0.6)})
	C.aneis(main, pos, 12.0, [Color(pal["energia"], 0.45), Color(pal["borda"], 0.7)], 3, 0.12, "anel_choque", 0.7, false, 0.6)
	C.onda_ar(main, pos + Vector3(0, 3.5, 0), 9.0, Color(pal["nucleo"], 0.35), 0.6)
	C.depois(main, 0.15, func() -> void:
		C.onda_ar(main, pos + Vector3(0, 3.5, 0), 15.0, Color(pal["energia"], 0.3), 0.8))
	C.coluna(main, pos, 10.0, 1.8, pal, 1.2, 30, {"cores": [pal["nucleo"], pal["energia"], pal["acento"]],
			"pesos": [0.3, 0.6, 0.1], "feixe_alfa": 0.35, "tam": 0.2})
	aura(boss)


## Aura da fase 2 (sem a explosão): também serve ao convidado que entra com o colosso já enfurecido.
static func aura(boss) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	var visual: Node3D = boss.visual
	if visual == null or not C.ok(visual) or visual.has_node(AURA):
		return
	var pal := paleta(boss.kind_fx())
	var s := float(boss.KINDS[boss.kind].get("escala", 3.0))
	var aditivo: bool = pal["aura_aditivo"]
	var sobe := 0.6 if String(pal["aura_tex"]) == "lodo" else 1.8
	var a := C.aura(visual, pal, 1.0e6, 24, {"tex": pal["aura_tex"], "aditivo": aditivo, "tam": 0.12 * s,
			"raio": 0.75 * s, "subida": sobe, "alfa": 0.55 if aditivo else 0.75, "giro": 1.0,
			"cores": [pal["energia"], pal["acento"]] if aditivo else [pal["energia"], pal["fumaca"]], "pesos": [0.75, 0.25]})
	if a != null:
		a.name = AURA


# ---------------------------------------------------------------- morte

## Morte do colosso no lugar do tombo: desintegração na cor dele (MagiaProfana.desintegrar com paleta, ~3,5 s)
## com onda e poeira no início e, perto do fim, a explosão final em camadas. Igual no anfitrião
## (enemy._remove) e no convidado (main._aplicar_inimigos). ≤ 150 partículas, ≤ 2 luzes curtas.
static func morte(visual: Node3D, kind: String, main: Node = null, dur: float = 3.5) -> void:
	if visual == null or not is_instance_valid(visual) or not visual.is_inside_tree():
		return
	if main == null or not is_instance_valid(main):
		main = visual.get_tree().current_scene
	if main == null:
		return
	var pal := paleta(kind)
	var pos := visual.global_position
	var aura_no := visual.get_node_or_null(AURA)
	if aura_no != null:
		aura_no.queue_free()
	MagiaProfana.desintegrar(visual, dur, {"nucleo": pal["nucleo"], "energia": pal["energia"], "borda": pal["borda"],
			"fumaca": pal["fumaca"], "acento": pal["acento"], "queimado": pal["queimado"]})
	# começo: o colosso afunda no chão (onda + poeira)
	if not C.ok(main):
		return
	var no := C.temporario(main, pos, "MorteColosso", dur + 3.5)
	C.luz(no, Vector3(0, 2.5, 0), pal["energia"], 2.0, 12.0, 0.5)
	C.aneis(main, pos, 9.0, [Color(pal["energia"], 0.4), Color(pal["borda"], 0.65)], 2, 0.15, "anel_choque", 0.8, false, 0.6)
	Efeitos.chao(main, pos, "rachadura", 5.0, dur + 1.5, Color(pal["borda"], 0.85), false, 0.3, 0.0, 0.3)
	_poeira_rasante(no, 5.0, C.n(16), [Color(pal["fumaca"], 0.45), Color(pal["borda"], 0.35)])
	# fim: explosão em camadas no peito, quando o corpo está quase todo desfeito
	C.depois(no, dur * 0.82, func() -> void:
		C.explosao_camadas(main, pos + Vector3(0, 0.1, 0), 6.5, pal, 1.5, {"faiscas": 26, "fumaca": 24, "residuos": 30,
				"altura": 3.0, "residuo_tex": String(pal["detrito"]) if kind != "carapacu" else "floco_gelo",
				"residuo_grav": 0.9, "externa_tex": "fumaca_4x4", "externa_cor": Color(pal["fumaca"], 0.6)})
		C.onda_ar(main, pos + Vector3(0, 3.0, 0), 12.0, Color(pal["nucleo"], 0.35), 0.6))


# ---------------------------------------------------------------- partes

## Poeira em alfa que sai do centro e corre rente ao chão até ~`raio`, freando.
static func _poeira_rasante(pai: Node, raio: float, qtd: int, cores: Array) -> CPUParticles3D:
	var po := C.emissor(pai, "fumaca_4x4", false, clampf(raio * 0.35, 0.8, 2.4), qtd, 1.3, true)
	po.position = Vector3(0, 0.4, 0)
	po.direction = Vector3.RIGHT
	po.spread = 180.0
	po.flatness = 1.0
	po.initial_velocity_min = raio * 1.6
	po.initial_velocity_max = raio * 2.4
	po.damping_min = raio * 1.6
	po.damping_max = raio * 2.2
	po.gravity = Vector3(0, 0.3, 0)
	po.scale_amount_curve = C.curva(0.5, 1.6)
	po.color_ramp = C.rampa(1.0, true)
	po.color_initial_ramp = C.sorteio(cores, [0.6, 0.4])
	po.anim_speed_min = 1.0
	po.anim_speed_max = 1.0
	po.emitting = true
	return po


## Detritos (pedra, gelo, lodo) que saltam do chão e caem.
static func _detritos(pai: Node, pal: Dictionary, tam: float, qtd: int, vel: float) -> CPUParticles3D:
	var de := C.emissor(pai, String(pal["detrito"]), false, tam, qtd, 1.1)
	de.position = Vector3(0, 0.3, 0)
	de.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	de.emission_sphere_radius = 0.9
	de.direction = Vector3.UP
	de.spread = 55.0
	de.initial_velocity_min = vel * 0.55
	de.initial_velocity_max = vel
	de.gravity = Vector3(0, -15.0, 0)
	de.angle_min = -180.0
	de.angle_max = 180.0
	de.color_ramp = C.rampa(1.0)
	de.color_initial_ramp = C.sorteio([pal["detrito_cor"], pal["borda"]], [0.7, 0.3])
	de.emitting = true
	return de


## Detalhe do elemento no golpe (≤ 10 partículas ou só imagens).
static func _detalhe(main: Node, no: Node3D, pos: Vector3, raio: float, kind: String, pal: Dictionary, _escala: float) -> void:
	if ":" in kind:
		kind = DETALHE_DO_ELEMENTO.get(kind.get_slice(":", 1), "")
	match kind:
		"carapacu":
			# geada que se espalha
			Efeitos.chao(main, pos, "brilho", raio * 0.9, 1.6, Color(pal["acento"], 0.3), true, 0.3, 0.0, 0.3)
			var fl := C.emissor(no, "floco_gelo", true, 0.2, C.n(10), 1.0)
			fl.position = Vector3(0, 0.6, 0)
			fl.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
			fl.emission_sphere_radius = raio * 0.5
			fl.initial_velocity_min = 0.5
			fl.initial_velocity_max = 1.5
			fl.gravity = Vector3(0, 0.4, 0)
			fl.color_ramp = C.rampa(0.6)
			fl.color_initial_ramp = C.sorteio([pal["nucleo"], pal["acento"]], [0.5, 0.5])
			fl.emitting = true
		"mae_lodo":
			Efeitos.folha(main, pos + Vector3(0, 1.0, 0), "respingo_lodo_4x4", raio * 0.9, 0.55)
			Efeitos.chao(main, pos, "lodo", raio * 0.55, 2.2, Color(1, 1, 1, 0.85), false, 0.3, 0.0, 0.1)
		"agua":
			Efeitos.chao(main, pos, "brilho", raio * 0.9, 1.4, Color(pal["energia"], 0.35), true, 0.3, 0.0, 0.2)
			C.onda_ar(main, pos + Vector3(0, 0.8, 0), raio * 1.2, Color(pal["acento"], 0.35), 0.5)
		"tecelao":
			# fios de brasa que estalam rente ao chão
			for i in 5:
				var a := TAU * i / 5.0 + 0.4
				Efeitos.fio(main, pos, pos + Vector3(cos(a), 0, sin(a)) * raio * 0.9, Color(pal["energia"], 0.7), 0.5)
		"arauto", "sentinela":
			C.onda_ar(main, pos + Vector3(0, 2.5, 0), raio * 1.2, Color(pal["energia"], 0.35), 0.45)
		"silencio":
			# a luz some em volta e volta aos poucos
			Efeitos.chao(main, pos, "brilho", raio * 1.7, 1.8, Color(0.01, 0.01, 0.03, 0.85), false, 0.3, 0.0, 0.12)
			C.onda_ar(main, pos + Vector3(0, 1.6, 0), raio * 1.3, Color(0.35, 0.28, 0.7, 0.45), 0.5)
