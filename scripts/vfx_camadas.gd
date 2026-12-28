## Base comum dos efeitos (Brasas VFX Studio). SÓ VISUAL: roda em cada máquina, não mexe em vida nem em dano.
## Paleta, corte por Qualidade, atraso, nó temporário, luz curta e emissor de partículas com material, malha e rampa em cache.
## As formas (estouro, corte, anel, coluna, poça) estão em vfx_malhas.gd e vfx_cortes.gd; os efeitos do mundo, em vfx_mundo/.
## Cor por PALETA (Dictionary): "nucleo" (claro, só no centro/aditivo), "energia" (principal), "borda" (escura,
## alfa normal), "fumaca" (alfa) e "acento" (centelhas, ~10%). `paleta(cor)` monta uma a partir da cor da arma.
## Qualidade "baixa": metade das partículas, nenhuma luz. Use `n()` em toda contagem para respeitar isso.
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


# ---------------------------------------------------------------- partículas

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
