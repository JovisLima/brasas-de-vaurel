## Camadas de VFX reutilizáveis (Brasas VFX Studio). SÓ VISUAL: roda em cada máquina, não mexe em vida nem em dano.
## Extraído de scripts/magia_profana.gd: flash, núcleo, energia externa, onda no chão, faíscas rasantes, fumaça,
## residuais, marca no chão e luz curta, tudo com material/malha/rampa em cache e corte por Qualidade.
## Cor por PALETA (Dictionary): "nucleo" (claro, só no centro/aditivo), "energia" (principal), "borda" (escura,
## alfa normal), "fumaca" (alfa) e "acento" (centelhas, ~10%). `paleta(cor)` monta uma a partir da cor da arma.
## `escala` 1 = Especial, 2 = Suprema (tempos ×1,75 e mais partículas). Qualidade "baixa": metade das partículas,
## nenhuma luz. Use `n()` em toda contagem para respeitar isso.
extends RefCounted

const Efeitos = preload("res://scripts/efeitos.gd")
const Qualidade = preload("res://scripts/qualidade.gd")

static var _cache := {}


# ---------------------------------------------------------------- paleta

## Paleta a partir da cor da arma. `extra` sobrescreve chaves (ex.: {"acento": Color(...)}).
static func paleta(cor: Color, extra: Dictionary = {}) -> Dictionary:
	var c := Color(cor, 1.0)
	var p := {
		"nucleo": c.lerp(Color(1.0, 0.97, 0.9), 0.65),
		"energia": c,
		"borda": c.darkened(0.5),
		"fumaca": c.darkened(0.7).lerp(Color(0.2, 0.19, 0.18), 0.5),
		"acento": c.lightened(0.25),
	}
	p.merge(extra, true)
	return p


# ---------------------------------------------------------------- composições

## Explosão em camadas (a mesma da magia profana): flash 0,08 s, núcleo (aditivo), energia externa (alfa),
## 2 anéis no chão, faíscas rasantes, fumaça subindo, residuais, marca no chão e até 2 luzes curtas. Tudo some
## em ≤ 3,5 s. Opções (todas opcionais):
##   "flash" bool, "flash_alfa" (0,45), "nucleo_tex" ("impacto_4x4"), "nucleo_cor" (energia a 0,55),
##   "externa" bool, "externa_tex", "externa_cor" (borda a 0,75), "anel_tex" ("anel_choque"),
##   "marca" ("rachadura"; "" sem marca), "marca_cor", "miolo" bool (mancha escura no centro),
##   "faiscas"/"fumaca"/"residuos": contagem (int; 0 desliga), "faisca_tex", "residuo_tex" ("brasa"),
##   "residuo_grav" (0,5), "fumaca_cores"/"fumaca_pesos", "residuo_cores"/"residuo_pesos",
##   "faisca_cores"/"faisca_pesos", "luz" bool, "altura" (do núcleo; raio·0,4).
static func explosao_camadas(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, escala: float = 1.0, op: Dictionary = {}) -> Node3D:
	if not ok(raiz):
		return null
	var fs := f(escala)
	var tm := 1.0 + 0.75 * fs
	var no := Node3D.new()
	no.name = "ExplosaoCamadas"
	raiz.add_child(no)
	no.global_position = pos
	var meio := pos + Vector3(0, float(op.get("altura", raio * 0.4)), 0)
	var nuc_tex: String = op.get("nucleo_tex", "impacto_4x4")
	# flash (único branco aditivo, alfa contido) + luz principal curta
	if op.get("flash", true):
		Efeitos.imagem(raiz, pos + Vector3(0, raio * 0.5, 0), "brilho", raio * 1.5, 0.08, Color(pal["nucleo"], float(op.get("flash_alfa", 0.45))), true, 0.7)
	if op.get("luz", true):
		luz(no, Vector3(0, raio * 0.5, 0), pal["energia"], 2.5 + 1.5 * fs, raio * 3.0, 0.25)
		if fs > 0.5:
			luz(no, Vector3(0, 0.4, 0), pal["acento"], 0.8, raio * 1.6, 0.2)
	# núcleo
	Efeitos.folha(raiz, meio, nuc_tex, raio * 1.6, 0.35 * tm, op.get("nucleo_cor", Color(pal["energia"], 0.55)), op.get("nucleo_aditivo", true))
	# onda no chão (segue o relevo)
	var anel: String = op.get("anel_tex", "anel_choque")
	Efeitos.chao(raiz, pos, anel, raio, 0.5 * tm, Color(pal["energia"], 0.5), true, 0.15, 0.0, 0.75)
	# faíscas rasantes
	var nf := int(op.get("faiscas", int(lerpf(10, 24, fs))))
	if nf > 0:
		faiscas_rasantes(no, Vector3(0, 0.35, 0), raio, 0.16 * escala, n(nf), 0.6 * tm,
				op.get("faisca_cores", [pal["energia"], pal["acento"]]), op.get("faisca_pesos", [0.9, 0.1]), op.get("faisca_tex", "faisca"))
	var tw := no.create_tween()
	# energia externa (alfa normal), 0,05 s depois
	tw.tween_interval(0.05 * tm)
	if op.get("externa", true):
		var ext_tex: String = op.get("externa_tex", nuc_tex)
		var ext_cor: Color = op.get("externa_cor", Color(pal["borda"], 0.75))
		tw.tween_callback(func() -> void:
			Efeitos.folha(raiz, meio, ext_tex, raio * 2.1, 0.45 * tm, ext_cor, false))
	tw.tween_interval(0.05 * tm)
	var marca: String = op.get("marca", "rachadura")
	var marca_cor: Color = op.get("marca_cor", Color(pal["borda"], 0.7))
	var miolo: bool = op.get("miolo", true)
	var nfu := int(op.get("fumaca", int(lerpf(12, 30, fs))))
	var nre := int(op.get("residuos", int(lerpf(14, 36, fs))))
	tw.tween_callback(func() -> void:
		# segundo anel, atrasado
		Efeitos.chao(raiz, pos, anel, raio, 0.5 * tm, Color(pal["borda"], 0.7), false, 0.15, 0.0, 0.75)
		# marca no chão: some até 2,5 s (Suprema 3,5 s)
		var dm := minf(2.4 * tm, 3.4)
		if marca != "":
			Efeitos.chao(raiz, pos, marca, raio * 0.85, dm, marca_cor, false, 0.7, 0.0, 0.08)
		if miolo:
			Efeitos.chao(raiz, pos, "brilho", raio * 0.55, dm, Color(pal["fumaca"], 0.7), false, 0.7, 0.0, 0.08)
		if not is_instance_valid(no):
			return
		if nfu > 0:
			fumaca(no, Vector3(0, 0.3, 0), raio, n(nfu), 1.9 * tm,
					op.get("fumaca_cores", [Color(pal["fumaca"], 0.35), Color(pal["borda"], 0.35)]), op.get("fumaca_pesos", [0.6, 0.4]))
		if nre > 0:
			residuos(no, Vector3(0, 0.3, 0), raio * 0.6, 0.16 * escala, n(nre), 1.7 * tm,
					op.get("residuo_cores", [pal["energia"], pal["fumaca"], pal["acento"]]), op.get("residuo_pesos", [0.55, 0.35, 0.1]),
					op.get("residuo_tex", "brasa"), float(op.get("residuo_grav", 0.5))))
	tw.tween_interval(minf(2.0 * tm + 0.05, 3.5) - 0.1 * tm)
	tw.tween_callback(no.queue_free)
	return no


## Anéis concêntricos no chão, um a cada `intervalo` s, de raio·0,35 até `raio`. `cores` alterna entre eles.
## `abre`: fração de `dur` para o anel abrir (menor = mais seco, bom para som/choque).
static func aneis(raiz: Node, pos: Vector3, raio: float, cores: Array, qtd: int, intervalo: float, tex: String = "anel_choque", dur: float = 0.5, aditivo: bool = true, abre: float = 0.75) -> void:
	for i in qtd:
		var r := raio * lerpf(0.35, 1.0, float(i) / maxf(1.0, qtd - 1.0)) if qtd > 1 else raio
		var c: Color = cores[i % cores.size()]
		depois(raiz, intervalo * i, func() -> void:
			Efeitos.chao(raiz, pos, tex, r, dur, c, aditivo, 0.15, 0.0, abre))


## Onda "no ar": anel em pé (olha para a câmera) que abre e some. Para som/choque visível de lado.
static func onda_ar(raiz: Node, pos: Vector3, tam: float, cor: Color, dur: float = 0.5, tex: String = "onda_sino") -> MeshInstance3D:
	return Efeitos.imagem(raiz, pos, tex, tam, dur, cor, true, 0.15)


## Coluna que sobe: feixe de luz + partículas em espiral (fios, gotas, faíscas). Devolve o nó (some sozinho).
## Opções: "tex" ("faisca"), "aditivo" (true), "tam" (0,14), "cores"/"pesos", "feixe_alfa" (0,5), "giro" (2,5).
static func coluna(raiz: Node, pos: Vector3, alt: float, raio: float, pal: Dictionary, dur: float, qtd: int, op: Dictionary = {}) -> Node3D:
	if not ok(raiz):
		return null
	var no := temporario(raiz, pos, "Coluna", dur + 1.2)
	Efeitos.feixe(raiz, pos, Color(pal["nucleo"], float(op.get("feixe_alfa", 0.5))), alt, dur)
	var vida := clampf(dur * 0.8, 0.6, 1.6)
	var p := emissor(no, op.get("tex", "faisca"), op.get("aditivo", true), float(op.get("tam", 0.14)), n(qtd), vida)
	p.one_shot = false
	p.explosiveness = 0.0
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = raio
	p.emission_ring_inner_radius = raio * 0.6
	p.emission_ring_height = 0.1
	p.position = Vector3(0, 0.2, 0)
	p.spread = 8.0
	p.initial_velocity_min = alt / vida * 0.7
	p.initial_velocity_max = alt / vida
	p.gravity = Vector3.ZERO
	p.tangential_accel_min = float(op.get("giro", 2.5))
	p.tangential_accel_max = float(op.get("giro", 2.5)) * 1.4
	p.radial_accel_min = -raio * 0.8
	p.radial_accel_max = -raio * 0.4
	p.color_ramp = rampa(0.6, true)
	p.color_initial_ramp = sorteio(op.get("cores", [pal["nucleo"], pal["energia"]]), op.get("pesos", [0.5, 0.5]))
	p.scale_amount_curve = curva(1.0, 0.4)
	p.emitting = true
	depois(no, dur, p.set.bind("emitting", false))
	return no


## Aura presa num personagem por `dur`: partículas subindo em volta dos pés (segue quem anda). Devolve o emissor.
## Opções: "tex" ("faisca"), "aditivo" (true), "tam" (0,14), "raio" (0,55), "subida" (1,6), "cores"/"pesos", "giro".
static func aura(alvo: Node3D, pal: Dictionary, dur: float, qtd: int, op: Dictionary = {}) -> CPUParticles3D:
	if not ok(alvo):
		return null
	var vida := 0.9
	var p := emissor(alvo, op.get("tex", "faisca"), op.get("aditivo", true), float(op.get("tam", 0.14)), n(qtd), vida)
	p.one_shot = false
	p.explosiveness = 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	var r := float(op.get("raio", 0.55))
	p.emission_ring_radius = r
	p.emission_ring_inner_radius = r * 0.7
	p.emission_ring_height = 0.1
	p.position = Vector3(0, 0.15, 0)
	p.spread = 10.0
	var sub := float(op.get("subida", 1.6))
	p.initial_velocity_min = sub * 0.7
	p.initial_velocity_max = sub * 1.2
	p.gravity = Vector3.ZERO
	p.tangential_accel_min = float(op.get("giro", 1.5))
	p.tangential_accel_max = float(op.get("giro", 1.5)) * 1.5
	p.color_ramp = rampa(float(op.get("alfa", 0.6)), true)
	p.color_initial_ramp = sorteio(op.get("cores", [pal["nucleo"], pal["energia"]]), op.get("pesos", [0.4, 0.6]))
	p.scale_amount_curve = curva(1.0, 0.3)
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(maxf(0.1, dur))
	tw.tween_callback(p.set.bind("emitting", false))
	tw.tween_interval(vida + 0.2)
	tw.tween_callback(p.queue_free)
	return p


# ---------------------------------------------------------------- camadas (emissores)

## Faíscas que irradiam no plano do chão e freiam (aditivas).
static func faiscas_rasantes(pai: Node, pos_local: Vector3, raio: float, tam: float, qtd: int, vida: float, cores: Array, pesos: Array, tex: String = "faisca", aditivo: bool = true) -> CPUParticles3D:
	var fa := emissor(pai, tex, aditivo, tam, qtd, vida)
	fa.position = pos_local
	fa.direction = Vector3.RIGHT
	fa.spread = 180.0
	fa.flatness = 1.0
	fa.initial_velocity_min = raio * 2.0
	fa.initial_velocity_max = raio * 3.5
	fa.damping_min = raio * 2.0
	fa.damping_max = raio * 3.0
	fa.gravity = Vector3(0, -1.5, 0)
	fa.color_ramp = rampa(0.6)
	fa.color_initial_ramp = sorteio(cores, pesos)
	fa.emitting = true
	return fa


## Fumaça (alfa, flipbook fumaca_4x4) subindo devagar de uma esfera de raio·0,45.
static func fumaca(pai: Node, pos_local: Vector3, raio: float, qtd: int, vida: float, cores: Array, pesos: Array) -> CPUParticles3D:
	var fu := emissor(pai, "fumaca_4x4", false, raio * 0.75, qtd, vida, true)
	fu.explosiveness = 0.8
	fu.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fu.emission_sphere_radius = raio * 0.45
	fu.position = pos_local
	fu.spread = 35.0
	fu.initial_velocity_min = 1.0
	fu.initial_velocity_max = 1.7
	fu.damping_min = 0.3
	fu.damping_max = 0.5
	fu.gravity = Vector3(0, 0.15, 0)
	fu.scale_amount_curve = curva(0.5, 1.6)
	fu.color_ramp = rampa(1.0, true)
	fu.color_initial_ramp = sorteio(cores, pesos)
	fu.anim_speed_min = 1.0
	fu.anim_speed_max = 1.0
	fu.emitting = true
	return fu


## Residuais (alfa, foscos): brasas/lodo/gotas que se espalham de uma esfera de `raio` e flutuam (`grav` > 0 sobe).
static func residuos(pai: Node, pos_local: Vector3, raio: float, tam: float, qtd: int, vida: float, cores: Array, pesos: Array, tex: String = "brasa", grav: float = 0.5, vel: float = 2.0) -> CPUParticles3D:
	var br := emissor(pai, tex, false, tam, qtd, vida)
	br.explosiveness = 0.85
	br.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	br.emission_sphere_radius = raio
	br.position = pos_local
	br.spread = 60.0
	br.initial_velocity_min = vel * 0.3
	br.initial_velocity_max = vel
	br.damping_min = 0.6
	br.damping_max = 1.0
	br.gravity = Vector3(0, grav, 0)
	br.color_ramp = rampa(0.85)
	br.color_initial_ramp = sorteio(cores, pesos)
	br.emitting = true
	return br


# ---------------------------------------------------------------- ajudantes (públicos)

static func ok(raiz) -> bool:
	return raiz != null and is_instance_valid(raiz) and raiz.is_inside_tree() and Efeitos.tex("brilho") != null


## 0 na Especial (escala 1), 1 na Suprema (escala ≥ 2).
static func f(escala: float) -> float:
	return clampf(escala - 1.0, 0.0, 1.0)


static func baixa() -> bool:
	return Qualidade.atual() == "baixa"


## Contagem de partículas respeitando a qualidade (metade em "baixa").
static func n(qtd: int) -> int:
	return maxi(1, int(qtd * 0.5)) if baixa() else qtd


## Chama `c` depois de `t` s (tween preso em `dono`: se ele sumir, nada acontece).
static func depois(dono: Node, t: float, c: Callable) -> void:
	if dono == null or not is_instance_valid(dono) or not dono.is_inside_tree():
		return
	if t <= 0.0:
		c.call()
		return
	var tw := dono.create_tween()
	tw.tween_interval(t)
	tw.tween_callback(c)


## Nó vazio em `pos` que se solta sozinho depois de `vida` s (pai de emissores/luzes de um efeito).
static func temporario(raiz: Node, pos: Vector3, nome: String, vida: float) -> Node3D:
	var no := Node3D.new()
	no.name = nome
	raiz.add_child(no)
	no.global_position = pos
	var tw := no.create_tween()
	tw.tween_interval(vida)
	tw.tween_callback(no.queue_free)
	return no


## Material de partícula em cache (cor vem do vértice: rampas do emissor). `folha` = flipbook 4×4.
static func mat_part(nome: String, aditivo: bool, folha: bool) -> StandardMaterial3D:
	var k := "pt|%s|%s" % [nome, aditivo]
	if not _cache.has(k):
		var m := Efeitos.material(nome, Color.WHITE, aditivo, BaseMaterial3D.BILLBOARD_PARTICLES)
		m.vertex_color_use_as_albedo = true
		if folha:
			m.particles_anim_h_frames = 4
			m.particles_anim_v_frames = 4
			m.particles_anim_loop = false
		_cache[k] = m
	return _cache[k]


## Emissor CPUParticles3D one-shot (padrão), material e malha em cache. Sem timer próprio: o pai precisa ter fim.
static func emissor(pai: Node, nome: String, aditivo: bool, tam: float, qtd: int, vida: float, folha: bool = false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(1, qtd)
	p.lifetime = vida
	p.explosiveness = 0.92
	p.direction = Vector3.UP
	p.spread = 70.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	var kq := "q|%s|%s|%.2f" % [nome, aditivo, tam]
	if not _cache.has(kq):
		var q := QuadMesh.new()
		q.size = Vector2(tam, tam)
		q.material = mat_part(nome, aditivo, folha)
		_cache[kq] = q
	p.mesh = _cache[kq]
	pai.add_child(p)
	return p


## Rampa de vida (multiplica a cor sorteada): alfa `a`, some no fim; `entra` = nasce transparente.
static func rampa(a: float, entra: bool = false) -> Gradient:
	var k := "rp|%.2f|%s" % [a, entra]
	if not _cache.has(k):
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.0 if entra else a))
		g.set_offset(0, 0.0)
		if entra:
			g.add_point(0.15, Color(1, 1, 1, a))
		g.add_point(0.6, Color(1, 1, 1, a))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
		_cache[k] = g
	return _cache[k]


## Cor inicial sorteada por pesos (ex.: 90% energia, 10% acento), sem mistura entre elas.
static func sorteio(cores: Array, pesos: Array) -> Gradient:
	var k := "so|%s|%s" % [str(cores), str(pesos)]
	if not _cache.has(k):
		var g := Gradient.new()
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var offs := PackedFloat32Array()
		var cols := PackedColorArray()
		var acc := 0.0
		var tot := 0.0
		for p in pesos:
			tot += float(p)
		for i in cores.size():
			offs.append(acc / maxf(tot, 0.001))
			cols.append(cores[i])
			acc += float(pesos[i])
		g.offsets = offs
		g.colors = cols
		_cache[k] = g
	return _cache[k]


static func curva(de: float, ate: float) -> Curve:
	var k := "cv|%.2f|%.2f" % [de, ate]
	if not _cache.has(k):
		var c := Curve.new()
		c.max_value = maxf(1.0, maxf(de, ate))
		c.add_point(Vector2(0, de))
		c.add_point(Vector2(1, ate))
		_cache[k] = c
	return _cache[k]


## Luz curta sem sombra (nenhuma em "baixa"). `dur` 0 = quem chama apaga/solta.
static func luz(pai: Node3D, pos: Vector3, cor: Color, energia: float, alcance: float, dur: float) -> OmniLight3D:
	if baixa() or pai == null or not is_instance_valid(pai):
		return null
	var l := OmniLight3D.new()
	l.light_color = cor
	l.light_energy = energia
	l.omni_range = alcance
	l.shadow_enabled = false
	l.light_specular = 0.0
	pai.add_child(l)
	l.position = pos
	if dur > 0.0:
		var tw := l.create_tween()
		tw.tween_property(l, "light_energy", 0.0, dur).set_ease(Tween.EASE_IN)
		tw.tween_callback(l.queue_free)
	return l
