extends RefCounted
## Impacto dos golpes das armas comuns e raras (Brasas VFX Studio, nível MÉDIO).
## Camadas curtas, por tipo de arma (corpo.TIPO_ARMA) e pelo couro do alvo:
##   faíscas (lâmina/machado/lança, mais em alvo couraçado) · lascas (machado) · poeira (maça/martelo/soco)
##   · marca no chão que segue o relevo (golpe forte de maça/martelo) · lampejo da raridade (raras tingem
##   tudo com a cor da arma, comuns ficam no branco-quente do metal).
## Roda em toda máquina que desenha a reação (enemy.reagir: anfitrião e convidado), então é só visual.
## Custo: ≤ 3 emissores CPU curtos + 1 decalque; marcas no chão limitadas a uma a cada MARCA_MS.

const Efeitos = preload("res://scripts/efeitos.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Combate = preload("res://scripts/combate.gd")

const METAL := Color(1.0, 0.82, 0.5)
const LASCA := Color(0.42, 0.33, 0.24)
## poeira na textura "brilho" (borda macia); "fumaca" enche o quadrado e mostra a borda
const POEIRA := Color(0.5, 0.45, 0.38, 0.5)
const MARCA_MS := 180
static var _ultima_marca := 0


## Tipo da arma: machado, lamina, maca, martelo, lanca ou soco.
static func tipo(arma: String) -> String:
	return String(Corpo.TIPO_ARMA.get(arma, "machado"))


## Cor das faíscas: comuns no metal quente; raras e lendárias puxam para a cor da arma.
static func cor(arma: String) -> Color:
	var w: Dictionary = Game.WEAPONS.get(arma, {})
	var r := String(w.get("raridade", "comum"))
	if r == "comum" or not w.has("cor"):
		return METAL
	return METAL.lerp(Color(w["cor"]).lightened(0.25), 0.6 if r == "raro" else 0.45)


## Impacto completo. alvo_pos = centro do golpe (altura do peito), de = posição de quem bateu,
## chao_pos = pé do alvo, duro = alvo couraçado (mais faísca, menos poeira).
static func golpe(raiz: Node, alvo_pos: Vector3, de: Vector3, chao_pos: Vector3, arma: String, forte: bool, duro: bool, escala: float = 1.0) -> void:
	if raiz == null or not raiz.is_inside_tree():
		return
	var t := tipo(arma)
	var c := cor(arma)
	var raro := String(Game.WEAPONS.get(arma, {}).get("raridade", "comum")) != "comum"
	var dir := alvo_pos - de
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var corte := t in ["machado", "lamina", "lanca"]
	var pesado := t in ["maca", "martelo"]
	# 1) faíscas: o metal da arma no couro; lança estreita e comprida, lâmina larga
	if corte or duro:
		var n := (14 if forte else 8) + (6 if duro else 0)
		var esp := 18.0 if t == "lanca" else (45.0 if t == "lamina" else 32.0)
		_faiscas(raiz, alvo_pos, dir, c, n, esp, 1.25 if forte else 1.0)
	# 2) lampejo do impacto (folha 4×4 pintada, alfa: no chão claro de dia o aditivo some), maior nas raras
	var tam := (1.3 if forte else 0.9) * (1.15 if raro else 1.0) * escala
	if pesado:
		tam *= 1.2
	Efeitos.folha(raiz, alvo_pos - dir * 0.2, "impacto_4x4", tam, 0.24, Color(c, 0.95), false)
	# 3) lascas do machado: pedaços escuros que caem pesados
	if t == "machado":
		Efeitos.particulas(raiz, alvo_pos, "brasa", LASCA, 6 if forte else 4, 4.5, 0.09, 0.55, -16.0, false, 0.1, 50.0)
	# 4) poeira: maça, martelo e soco levantam poeira do chão; golpe forte de qualquer arma também
	if pesado or t == "soco" or forte:
		var np := (10 if pesado else 6) + (4 if forte else 0)
		Efeitos.particulas(raiz, chao_pos + Vector3(0, 0.25, 0), "brilho", POEIRA, np, 2.2 if pesado else 1.4,
				0.9 * escala, 0.7, 0.4, false, 0.5 * escala, 85.0)
	# 5) marca no chão: só golpe forte de arma pesada, segue o relevo, e não empilha
	if pesado and forte:
		var agora := Time.get_ticks_msec()
		if agora - _ultima_marca >= MARCA_MS:
			_ultima_marca = agora
			Efeitos.chao(raiz, chao_pos, "rachadura", 1.1 * escala, 2.2, Color(0.2, 0.17, 0.14, 0.7), false, 0.1, 0.0, 0.08)
	# 6) arma rara: anel fino da cor dela, para o jogador sentir a diferença sem poluir
	if raro and forte:
		Efeitos.imagem(raiz, alvo_pos, "anel_choque", 1.6 * escala, 0.25, Color(c, 0.5), true, 0.3)


## Faíscas direcionais alongadas (mesmo jeito do Fx.faiscas, mas com cor, abertura e força por arma).
static func _faiscas(raiz: Node, pos: Vector3, dir: Vector3, c: Color, n: int, espalha: float, forca: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = n
	p.lifetime = 0.3
	p.explosiveness = 1.0
	p.direction = dir + Vector3(0, 0.35, 0)
	p.spread = espalha
	p.initial_velocity_min = 6.0 * forca
	p.initial_velocity_max = 10.0 * forca
	p.gravity = Vector3(0, -16, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.2
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.035, 0.24)
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 3.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.mesh = mesh
	p.particle_flag_align_y = true
	raiz.add_child(p)
	p.global_position = pos
	p.emitting = true
	raiz.get_tree().create_timer(0.9).timeout.connect(p.queue_free)
