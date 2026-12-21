## Magia profana do Cetro de Brasa Negra (Especial C "Orbe Profano" / Suprema Tab "Eclipse Profano").
## SÓ VISUAL: roda em cada máquina, não mexe em vida nem em dano (a lógica fica no anfitrião).
## Conceito, paleta e tempos: docs/vfx/magia-profana/conceito.md.
## Componentes reutilizáveis: scripts/vfx_energia.gdshader (orbe/energia) e scripts/vfx_dissolver.gdshader (erosão).
## `escala` 1 = Especial; 2 = Suprema (tempos ×1,75, mais partículas, 2 luzes). Em qualidade "baixa": metade das
## partículas e nenhuma luz.
extends RefCounted

const Efeitos = preload("res://scripts/efeitos.gd")
const Qualidade = preload("res://scripts/qualidade.gd")
const SH_ENERGIA = preload("res://scripts/vfx_energia.gdshader")
const SH_DISSOLVER = preload("res://scripts/vfx_dissolver.gdshader")

const NUCLEO := Color(0.922, 0.867, 1.0) # #EBDDFF núcleo/flash (aditivo, só no centro)
const ENERGIA := Color(0.604, 0.294, 0.878) # #9A4BE0 energia principal
const BORDA := Color(0.29, 0.11, 0.478) # #4A1C7A borda/onda (alfa normal)
const NEGRO := Color(0.078, 0.047, 0.11) # #140C1C fumaça/miolo/marca (alfa)
const AMBAR := Color(0.878, 0.541, 0.18) # #E08A2E centelhas corrompidas (~10%)

static var _cache := {}


# ---------------------------------------------------------------- API

## Energia convergindo para a mão/ponta do cetro. Fica presa em `alvo` (posição local `altura_ou_offset`)
## e o segue. Some sozinha ao fim de `dur` (o orbe "passa" para `orbe()`). Devolve o nó (pode ser destruído antes).
static func acumulo(raiz: Node, alvo: Node3D, altura_ou_offset: Vector3, dur: float = 0.6, escala: float = 1.0) -> Node3D:
	if not _ok(alvo):
		return null
	var f := _f(escala)
	var no := Node3D.new()
	no.name = "AcumuloProfano"
	alvo.add_child(no)
	no.position = altura_ou_offset
	# orbe que cresce de 0 até o tamanho do projétil (disco escuro + aro lilás + halo roxo, num só quad)
	var orb := _disco(no, 0.5 * escala * 1.8, "acumulo")
	orb.scale = Vector3.ONE * 0.05
	orb.set_instance_shader_parameter("opacidade", 0.0)
	orb.set_instance_shader_parameter("semente", randf())
	var tw := no.create_tween().set_parallel(true)
	tw.tween_property(orb, "scale", Vector3.ONE, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(orb, "instance_shader_parameters/opacidade", 1.0, dur * 0.4)
	# fagulhas sugadas para dentro (16 vivas; Suprema 28)
	var r := 0.9 * escala
	var p := _emissor(no, "faisca", true, 0.13 * escala, _n(int(lerpf(16, 28, f))), 0.45)
	p.local_coords = true
	p.one_shot = false
	p.explosiveness = 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = r
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.2
	# chega ao centro no fim da vida: r = a·t²/2
	p.radial_accel_min = -2.0 * r / (0.45 * 0.45)
	p.radial_accel_max = -2.0 * r / (0.45 * 0.45) * 0.85
	p.tangential_accel_min = 1.0
	p.tangential_accel_max = 2.5
	p.color_ramp = _rampa(0.6, true)
	p.color_initial_ramp = _sorteio([ENERGIA, AMBAR], [0.9, 0.1])
	p.scale_amount_curve = _curva(1.0, 0.3)
	p.emitting = true
	tw.tween_callback(p.set.bind("emitting", false)).set_delay(dur * 0.85)
	# luz roxa fraca (sem sombra) que acompanha o acúmulo
	var luz := _luz(no, Vector3.ZERO, ENERGIA, 0.0, 2.2 * escala, 0.0)
	if luz != null:
		tw.tween_property(luz, "light_energy", 0.5 + 0.4 * f, dur)
	# Suprema: anel de runas/rachadura no chão sob o conjurador
	if f > 0.5 and raiz != null:
		Efeitos.chao(raiz, alvo.global_position, "rachadura", 1.6 * escala, dur + 0.4, Color(BORDA, 0.6), false, 0.3, 0.0, 0.8)
		Efeitos.chao(raiz, alvo.global_position, "anel_choque", 1.2 * escala, dur + 0.3, Color(ENERGIA, 0.4), true, 1.0, 0.0, 0.1)
	var fim := no.create_tween()
	fim.tween_interval(dur)
	fim.tween_property(orb, "instance_shader_parameters/opacidade", 0.0, 0.06)
	if luz != null:
		fim.parallel().tween_property(luz, "light_energy", 0.0, 0.06)
	fim.tween_interval(0.5)
	fim.tween_callback(no.queue_free)
	return no


## Projétil: esfera escura com aro lilás + rastro curto + fagulhas. Voa reto de `de` até `ate` a `vel` m/s e se
## apaga ao chegar (quem chama dispara `explosao`). Devolve o nó; para cortar antes, use `apagar_orbe(no)`
## (fim suave) ou `queue_free()`.
static func orbe(raiz: Node, de: Vector3, ate: Vector3, vel: float = 18.0, escala: float = 1.0) -> Node3D:
	if not _ok(raiz):
		return null
	var f := _f(escala)
	var no := Node3D.new()
	no.name = "OrbeProfano"
	raiz.add_child(no)
	no.global_position = de
	var dir := ate - de
	var dist := dir.length()
	if dist > 0.01:
		no.basis = _base_para(dir / dist)
	var diam := 0.5 * escala
	var orb := _disco(no, diam * 1.8, "orbe")
	orb.set_instance_shader_parameter("semente", randf())
	orb.name = "Disco"
	# rastro (cometa): dois planos cruzados atrás do orbe, no material em cache
	var compr := 2.0 * escala
	var mr := _mat_rastro()
	for vertical in [false, true]:
		var q := QuadMesh.new()
		q.size = Vector2(compr, diam * 0.95)
		var t := MeshInstance3D.new()
		t.mesh = q
		t.material_override = mr
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(t)
		# eixo X do quad (comprimento da textura) ao longo de Z local (para trás do voo)
		t.basis = Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)) if vertical \
				else Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
		t.position = Vector3(0, 0, compr * 0.5 - diam * 0.2)
	# fagulhas soltas que ficam para trás (mundo)
	var p := _emissor(no, "faisca", true, 0.11 * escala, _n(int(lerpf(20, 36, f))), 0.4)
	p.one_shot = false
	p.explosiveness = 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = diam * 0.4
	p.spread = 180.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, 0.6, 0)
	p.color_ramp = _rampa(0.55)
	p.color_initial_ramp = _sorteio([ENERGIA, AMBAR], [0.9, 0.1])
	p.scale_amount_curve = _curva(1.0, 0.2)
	p.emitting = true
	var tw := no.create_tween()
	tw.tween_property(no, "global_position", ate, dist / maxf(0.1, vel))
	tw.tween_callback(apagar_orbe.bind(no))
	no.set_meta("voo", tw)
	return no


## Fim suave do orbe (para quando ele acerta algo antes de chegar): para, apaga e se solta em ~0,45 s.
static func apagar_orbe(no: Node3D) -> void:
	if no == null or not is_instance_valid(no) or no.has_meta("apagando"):
		return
	no.set_meta("apagando", true)
	var voo = no.get_meta("voo", null)
	if voo is Tween and (voo as Tween).is_valid():
		(voo as Tween).kill()
	var tw := no.create_tween().set_parallel(true)
	for c in no.get_children():
		if c is CPUParticles3D:
			c.emitting = false
		elif c is MeshInstance3D and c.material_override == _mat_rastro():
			c.visible = false
		elif c is GeometryInstance3D:
			tw.tween_property(c, "instance_shader_parameters/opacidade", 0.0, 0.08)
	tw.chain().tween_interval(0.4)
	tw.chain().tween_callback(no.queue_free)


## Explosão no ponto de impacto, camadas do conceito: flash, núcleo, energia externa, onda no chão (2 anéis),
## faíscas rasantes, fumaça escura subindo, brasas residuais, marca no chão e até 2 luzes curtas.
## `raio` 2 (Especial) / 3,5 (Suprema). Tudo some em ≤ 3,5 s.
static func explosao(raiz: Node, pos: Vector3, raio: float = 2.0, escala: float = 1.0) -> void:
	if not _ok(raiz):
		return
	var f := _f(escala)
	var tm := 1.0 + 0.75 * f
	var no := Node3D.new()
	no.name = "ExplosaoProfana"
	raiz.add_child(no)
	no.global_position = pos
	var meio := pos + Vector3(0, raio * 0.4, 0)
	# 3. flash 0,08 s (único branco aditivo, alfa contido) + luz roxa 0,25 s
	Efeitos.imagem(raiz, pos + Vector3(0, raio * 0.5, 0), "brilho", raio * 1.5, 0.08, Color(NUCLEO, 0.45), true, 0.7)
	_luz(no, Vector3(0, raio * 0.5, 0), ENERGIA, 2.5 + 1.5 * f, raio * 3.0, 0.25)
	if f > 0.5:
		_luz(no, Vector3(0, 0.4, 0), AMBAR, 0.8, raio * 1.6, 0.2)
	# 4. núcleo (aditivo, alfa ~0,55)
	Efeitos.folha(raiz, meio, "impacto_4x4", raio * 1.6, 0.35 * tm, Color(ENERGIA, 0.55), true)
	# 6. onda no chão (segue o relevo)
	Efeitos.chao(raiz, pos, "anel_choque", raio, 0.5 * tm, Color(ENERGIA, 0.5), true, 0.15, 0.0, 0.75)
	# faíscas rasantes, irradiando no plano do chão
	var fa := _emissor(no, "faisca", true, 0.16 * escala, _n(int(lerpf(10, 24, f))), 0.6 * tm)
	fa.position = Vector3(0, 0.35, 0)
	fa.direction = Vector3.RIGHT
	fa.spread = 180.0
	fa.flatness = 1.0
	fa.initial_velocity_min = raio * 2.0
	fa.initial_velocity_max = raio * 3.5
	fa.damping_min = raio * 2.0
	fa.damping_max = raio * 3.0
	fa.gravity = Vector3(0, -1.5, 0)
	fa.color_ramp = _rampa(0.6)
	fa.color_initial_ramp = _sorteio([ENERGIA, AMBAR], [0.9, 0.1])
	fa.emitting = true
	var tw := no.create_tween()
	# 5. energia externa (alfa normal), 0,05 s depois
	tw.tween_interval(0.05 * tm)
	tw.tween_callback(func() -> void:
		Efeitos.folha(raiz, meio, "impacto_4x4", raio * 2.1, 0.45 * tm, Color(BORDA, 0.75), false))
	tw.tween_interval(0.05 * tm)
	tw.tween_callback(func() -> void:
		# segundo anel, atrasado
		Efeitos.chao(raiz, pos, "anel_choque", raio, 0.5 * tm, Color(BORDA, 0.7), false, 0.15, 0.0, 0.75)
		# 9. marca no chão: rachadura + miolo escuro; some até 2,5 s (Suprema 3,5 s)
		var dm := minf(2.4 * tm, 3.4)
		Efeitos.chao(raiz, pos, "rachadura", raio * 0.85, dm, Color(BORDA, 0.7), false, 0.7, 0.0, 0.08)
		Efeitos.chao(raiz, pos, "brilho", raio * 0.55, dm, Color(NEGRO, 0.7), false, 0.7, 0.0, 0.08)
		_fumaca_e_brasas(no, raio, escala, tm))
	# fumaça acaba em 0,1·tm + 1,9·tm; teto de 3,5 s no total
	tw.tween_interval(minf(2.0 * tm + 0.05, 3.5) - 0.1 * tm)
	tw.tween_callback(no.queue_free)


## Desintegração (morte pela magia): troca os materiais das malhas de `visual` pelo vfx_dissolver preservando
## textura/cor, come o corpo de baixo para cima em `dur` s (Especial 1,4; Suprema 1,8), solta cinzas roxas que
## sobem e no fim faz queue_free do `visual`. Use NO LUGAR de Combate.cadaver. O `visual` é solto da lógica aqui
## (reparent para a cena), então o nó do inimigo já pode sumir.
static func desintegrar(visual: Node3D, dur: float = 1.4) -> void:
	if visual == null or not is_instance_valid(visual) or not visual.is_inside_tree():
		return
	var raiz: Node = visual.get_tree().current_scene
	if raiz == null:
		return
	if visual.has_meta("desintegrando"):
		return
	visual.set_meta("desintegrando", true)
	if visual.get_parent() != raiz:
		visual.reparent(raiz, true)
	var malhas: Array[MeshInstance3D] = []
	var extras: Array[Node] = []
	_coletar(visual, malhas, extras)
	var caixa := AABB(visual.global_position - Vector3(0.5, 0, 0.5), Vector3(1, 2, 1))
	var tem := false
	for mi in malhas:
		if mi.mesh == null:
			continue
		var b: AABB = mi.global_transform * mi.mesh.get_aabb()
		caixa = b if not tem else caixa.merge(b)
		tem = true
	var hmin := caixa.position.y - 0.02
	var hmax := caixa.end.y + 0.02
	for mi in malhas:
		if mi.mesh == null:
			continue
		if mi.material_override != null:
			# mantém material_override (scripts do corpo ainda podem escrever parâmetros nele sem erro)
			mi.material_override = _dissolver_de(mi.material_override)
		else:
			for s in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, _dissolver_de(mi.get_active_material(s)))
		mi.set_instance_shader_parameter("progresso", 0.0)
		mi.set_instance_shader_parameter("altura_min", hmin)
		mi.set_instance_shader_parameter("altura_max", hmax)
	var tw := visual.create_tween().set_parallel(true)
	for mi in malhas:
		tw.tween_property(mi, "instance_shader_parameters/progresso", 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# fumaças/luzes do próprio corpo param
	for e in extras:
		if e is CPUParticles3D or e is GPUParticles3D:
			e.set("emitting", false)
		elif e is Light3D:
			tw.tween_property(e, "light_energy", 0.0, dur * 0.5)
	tw.chain().tween_callback(visual.queue_free)
	# animação de morte, se o corpo tiver (tools/blender)
	for c in visual.get_children():
		if c.has_method("morrer"):
			c.morrer()
			break
	_cinzas(raiz, caixa, dur)


# ---------------------------------------------------------------- partes

static func _fumaca_e_brasas(no: Node3D, raio: float, escala: float, tm: float) -> void:
	if not is_instance_valid(no):
		return
	var f := _f(escala)
	# 7. fumaça escura (alfa), sobe lenta até ~3 m (Suprema ~5 m)
	var fu := _emissor(no, "fumaca_4x4", false, raio * 0.75, _n(int(lerpf(12, 30, f))), 1.9 * tm, true)
	fu.explosiveness = 0.8
	fu.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fu.emission_sphere_radius = raio * 0.45
	fu.position = Vector3(0, 0.3, 0)
	fu.spread = 35.0
	fu.initial_velocity_min = 1.0
	fu.initial_velocity_max = 1.7
	fu.damping_min = 0.3
	fu.damping_max = 0.5
	fu.gravity = Vector3(0, 0.15, 0)
	fu.scale_amount_curve = _curva(0.5, 1.6)
	fu.color_ramp = _rampa(1.0, true)
	fu.color_initial_ramp = _sorteio([Color(NEGRO, 0.35), Color(BORDA, 0.35)], [0.6, 0.4])
	fu.anim_speed_min = 1.0
	fu.anim_speed_max = 1.0
	fu.emitting = true
	# 8. brasas residuais (alfa, foscas): roxo, negro e pouco âmbar, gravidade negativa leve
	var br := _emissor(no, "brasa", false, 0.16 * escala, _n(int(lerpf(14, 36, f))), 1.7 * tm)
	br.explosiveness = 0.85
	br.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	br.emission_sphere_radius = raio * 0.6
	br.position = Vector3(0, 0.3, 0)
	br.spread = 60.0
	br.initial_velocity_min = 0.6
	br.initial_velocity_max = 2.0
	br.damping_min = 0.6
	br.damping_max = 1.0
	br.gravity = Vector3(0, 0.5, 0)
	br.color_ramp = _rampa(0.85)
	br.color_initial_ramp = _sorteio([ENERGIA, NEGRO, AMBAR], [0.55, 0.35, 0.1])
	br.emitting = true


static func _cinzas(raiz: Node, caixa: AABB, dur: float) -> void:
	var k := clampf(maxf(caixa.size.x, caixa.size.z), 0.5, 4.0)
	var centro := caixa.get_center()
	var base := Vector3(centro.x, caixa.position.y, centro.z)
	var ext := Vector3(caixa.size.x * 0.35, 0.05, caixa.size.z * 0.35)
	var emissores: Array[CPUParticles3D] = []
	# fumaça negra + faíscas roxas/âmbar nascendo na altura do corte e subindo 2–3 m (≤ 40 vivas)
	emissores.append(_emissor(raiz, "fumaca", false, 0.35 * k, _n(16), 1.3))
	emissores.append(_emissor(raiz, "faisca", true, 0.1 * k, _n(22), 1.1))
	emissores[0].color_initial_ramp = _sorteio([Color(NEGRO, 0.7), Color(BORDA, 0.55)], [0.75, 0.25])
	emissores[0].color_ramp = _rampa(1.0, true)
	emissores[0].scale_amount_curve = _curva(0.6, 1.5)
	emissores[1].color_initial_ramp = _sorteio([ENERGIA, AMBAR], [0.88, 0.12])
	emissores[1].color_ramp = _rampa(0.55)
	for e in emissores:
		e.one_shot = false
		e.explosiveness = 0.0
		e.local_coords = false
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		e.emission_box_extents = ext
		e.spread = 20.0
		e.initial_velocity_min = 1.2
		e.initial_velocity_max = 2.0
		e.gravity = Vector3(0, 0.4, 0)
		e.global_position = base
		e.emitting = true
		var tw := e.create_tween()
		tw.tween_property(e, "global_position:y", caixa.end.y, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(e.set.bind("emitting", false))
		tw.tween_interval(1.5)
		tw.tween_callback(e.queue_free)
	# sombra de cinzas no chão, some ~1 s depois do corpo
	Efeitos.chao(raiz, base, "brilho", k * 0.6, dur + 1.0, Color(NEGRO, 0.6), false, 0.5, 0.0, 0.5)


# ---------------------------------------------------------------- ajudantes

static func _ok(raiz) -> bool:
	return raiz != null and is_instance_valid(raiz) and raiz.is_inside_tree() and Efeitos.tex("brilho") != null


## 0 na Especial (escala 1), 1 na Suprema (escala ≥ 2).
static func _f(escala: float) -> float:
	return clampf(escala - 1.0, 0.0, 1.0)


static func _baixa() -> bool:
	return Qualidade.atual() == "baixa"


static func _n(n: int) -> int:
	return maxi(1, int(n * 0.5)) if _baixa() else n


## Textura de ruído (pedaços grandes, sem emenda), gerada uma vez e guardada. Sem asset novo.
static func ruido() -> Texture2D:
	if not _cache.has("ruido"):
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.seed = 7
		fn.frequency = 0.025
		fn.fractal_type = FastNoiseLite.FRACTAL_FBM
		fn.fractal_octaves = 3
		var img: Image = fn.get_seamless_image(128, 128)
		img.generate_mipmaps()
		_cache["ruido"] = ImageTexture.create_from_image(img)
	return _cache["ruido"]


## Material do vfx_energia em cache por `chave` (opacidade/erosão/semente são por instância).
static func _mat_energia(chave: String) -> ShaderMaterial:
	var k := "en|" + chave
	if not _cache.has(k):
		var m := ShaderMaterial.new()
		m.shader = SH_ENERGIA
		m.set_shader_parameter("ruido", ruido())
		m.set_shader_parameter("cor_miolo", Color(NEGRO, 0.85))
		m.set_shader_parameter("cor_aro", NUCLEO)
		m.set_shader_parameter("cor_energia", ENERGIA)
		m.set_shader_parameter("intensidade", 0.55)
		m.set_shader_parameter("brilho_centro", 0.35 if chave == "orbe" else 0.0)
		_cache[k] = m
	return _cache[k]


static func _disco(pai: Node3D, tam: float, chave: String) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _mat_energia(chave)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = tam
	# valor explícito: o tween de apagar_orbe precisa de um valor inicial (sem ele, Nil → erro de tipo)
	mi.set_instance_shader_parameter("opacidade", 1.0)
	pai.add_child(mi)
	return mi


static func _mat_rastro() -> StandardMaterial3D:
	if not _cache.has("rastro"):
		var m := Efeitos.material("rastro", Color(BORDA, 0.6), false, BaseMaterial3D.BILLBOARD_DISABLED)
		_cache["rastro"] = m
	return _cache["rastro"]


## Material de partícula em cache (cor vem do vértice: rampas do emissor). `folha` = flipbook 4×4.
static func _mat_part(nome: String, aditivo: bool, folha: bool) -> StandardMaterial3D:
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


## Emissor CPUParticles3D one-shot (padrão), material e malha em cache; some sozinho.
static func _emissor(pai: Node, nome: String, aditivo: bool, tam: float, n: int, vida: float, folha: bool = false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(1, n)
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
		q.material = _mat_part(nome, aditivo, folha)
		_cache[kq] = q
	p.mesh = _cache[kq]
	# sem timer próprio: todo emissor é filho de um nó com fim marcado (ou é solto por quem o criou)
	pai.add_child(p)
	return p


## Rampa de vida (multiplica a cor sorteada): alfa `a`, some no fim; `entra` = nasce transparente.
static func _rampa(a: float, entra: bool = false) -> Gradient:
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


## Cor inicial sorteada por pesos (ex.: 90% roxo, 10% âmbar), sem mistura entre elas.
static func _sorteio(cores: Array, pesos: Array) -> Gradient:
	var k := "so|%s|%s" % [str(cores), str(pesos)]
	if not _cache.has(k):
		var g := Gradient.new()
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		var offs := PackedFloat32Array()
		var cols := PackedColorArray()
		var acc := 0.0
		for i in cores.size():
			offs.append(acc)
			cols.append(cores[i])
			acc += float(pesos[i])
		g.offsets = offs
		g.colors = cols
		_cache[k] = g
	return _cache[k]


static func _curva(de: float, ate: float) -> Curve:
	var k := "cv|%.2f|%.2f" % [de, ate]
	if not _cache.has(k):
		var c := Curve.new()
		c.max_value = maxf(1.0, maxf(de, ate))
		c.add_point(Vector2(0, de))
		c.add_point(Vector2(1, ate))
		_cache[k] = c
	return _cache[k]


static func _luz(pai: Node3D, pos: Vector3, cor: Color, energia: float, alcance: float, dur: float) -> OmniLight3D:
	if _baixa():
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


static func _base_para(dir: Vector3) -> Basis:
	var cima := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	return Basis.looking_at(dir, cima)


static func _coletar(n: Node, malhas: Array[MeshInstance3D], extras: Array[Node]) -> void:
	if n is MeshInstance3D:
		malhas.append(n)
	elif n is CPUParticles3D or n is GPUParticles3D or n is Light3D:
		extras.append(n)
	for c in n.get_children():
		_coletar(c, malhas, extras)


## Material de dissolução que imita `src` (StandardMaterial3D ou ShaderMaterial com "textura"/"albedo...").
## Em cache por textura+cor: inimigos iguais dividem o mesmo material (progresso/alturas são por instância).
static func _dissolver_de(src: Material) -> ShaderMaterial:
	var tex: Texture2D = null
	var cor := Color.WHITE
	var vc := false
	var uvs := Vector2.ONE
	var uvo := Vector2.ZERO
	var corte := 0.0
	if src is BaseMaterial3D:
		var b := src as BaseMaterial3D
		tex = b.albedo_texture
		cor = b.albedo_color
		vc = b.vertex_color_use_as_albedo
		uvs = Vector2(b.uv1_scale.x, b.uv1_scale.y)
		uvo = Vector2(b.uv1_offset.x, b.uv1_offset.y)
		if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			corte = b.alpha_scissor_threshold if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.3
	elif src is ShaderMaterial:
		var sm := src as ShaderMaterial
		for nome in ["textura", "albedo_texture", "texture_albedo", "textura_albedo", "albedo_tex"]:
			var v = sm.get_shader_parameter(nome)
			if v is Texture2D:
				tex = v
				break
		for nome in ["cor", "albedo", "albedo_color", "cor_base"]:
			var v = sm.get_shader_parameter(nome)
			if v is Color:
				cor = v
				break
	var k := "dis|%d|%s|%s|%s|%s|%.2f" % [tex.get_instance_id() if tex != null else 0, cor.to_html(), vc, uvs, uvo, corte]
	if not _cache.has(k):
		var m := ShaderMaterial.new()
		m.shader = SH_DISSOLVER
		m.set_shader_parameter("usar_textura", tex != null)
		if tex != null:
			m.set_shader_parameter("textura", tex)
		m.set_shader_parameter("cor_original", cor)
		m.set_shader_parameter("usar_cor_vertice", vc)
		m.set_shader_parameter("uv_escala", uvs)
		m.set_shader_parameter("uv_desloc", uvo)
		m.set_shader_parameter("corte_alfa", corte)
		m.set_shader_parameter("ruido", ruido())
		m.set_shader_parameter("cor_borda", ENERGIA)
		m.set_shader_parameter("cor_miolo_borda", NUCLEO)
		m.set_shader_parameter("cor_queimado", NEGRO)
		_cache[k] = m
	return _cache[k]
