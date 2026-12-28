## Desenho dos projéteis de tiro.gd: de onde saem, o voo, o toque, o estouro e o fim. SÓ VISUAL, roda em cada máquina.
## A cor e a forma vêm do elemento do golpe (t.g["el"]; sem ele, o da arma). Arma com desenho próprio entra no `match` de
## cada função pelo tipo dela (corpo.TIPO_ARMA); quem não tem fica com o dardo do elemento. A arma com arquivo próprio e a
## constante ATIRA (scripts/armas/, o arco) desenha a flecha dela: saida(p), voo(t, pal), chegou(t, alvo, pal) e fim(t, pal).
extends RefCounted

const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Elementos = preload("res://scripts/elementos.gd")
const VfxGolpes = preload("res://scripts/vfx_golpes.gd")
const Fichas = preload("res://scripts/armas/fichas.gd")
const SH_DARDO := preload("res://scripts/vfx/dardo.gdshader")

## Tamanho da cabeça do dardo (m) por força do golpe, e a cauda em cabeças. A lasca de gelo é mais fina e o raio, mais comprido.
const CABECA := [0.17, 0.42, 0.55]
const CAUDA := {"fogo": 8.0, "gelo": 9.0, "agua": 7.0, "raio": 11.0, "terra": 5.0, "sombra": 8.0}
## O que toca quando o dardo chega: som, volume e afinação.
const SOM := {"fogo": ["el_fogo", -13.0, 1.25], "gelo": ["el_gelo", -13.0, 1.3], "agua": ["el_agua", -13.0, 1.2], "raio": ["el_raio", -14.0, 1.35],
	"terra": ["el_terra", -12.0, 1.2], "sombra": ["el_sombra", -13.0, 1.2]}
const SOM_JUNTO := 70  # ms: três dardos no mesmo golpe tocam uma vez
## Até onde vai a ponta da arma, à frente do corpo, com o braço esticado (m).
const ESTICADA := 0.95

static var _som_ms := 0


# ---------------------------------------------------------------- de onde sai

## Ponto da arma por onde o projétil sai, no mundo.
static func saida(quem, id_arma: String) -> Vector3:
	var frente: Vector3 = quem.facing
	var corpo = quem.get("corpo")
	if corpo != null and _ficha(id_arma) != null:
		return _ficha(id_arma).call("saida", quem)
	if corpo != null and corpo.punho != null and is_instance_valid(corpo.punho) and corpo.punho.is_inside_tree():
		var q: Vector3 = (corpo.punho as Node3D).global_transform * ponta(corpo)
		# corpo sem o movimento do golpe (longe, prévia): a ponta pode estar para trás
		var d: float = (q - quem.global_position).dot(frente)
		if d > 0.15:
			# a pose é a do último quadro, com a arma ainda a caminho da frente
			return q + frente * maxf(0.0, ESTICADA - d)
	return quem.global_position + Vector3(0, 1.35, 0) + frente * 0.7


## A ponta da arma no espaço do punho: o orbe do cajado (vfx_mago.gd), ou o fim da arma.
static func ponta(corpo) -> Vector3:
	var orbe = corpo.punho.get_node_or_null("Orbe")
	return orbe.position if orbe != null else Vector3(0, float(corpo.comprimento) * 0.94, 0)


## O arquivo da arma que desenha o próprio projétil, ou null.
static func _ficha(arma: String) -> GDScript:
	return Fichas.de(arma) if Fichas.dado(arma, "ATIRA", false) else null


## A paleta da flecha: a da arma, ou a do elemento de quem a segura (Mago).
static func _pal(t) -> Dictionary:
	return VfxGolpes.com_chao(VfxGolpes.paleta(t.arma, elemento(t)), t.main, t.global_position)


static func elemento(t) -> String:
	var el := String(t.g.get("el", ""))
	return el if el != "" else Elementos.da_arma(t.arma)


# ---------------------------------------------------------------- voo

static func voo(t) -> void:
	if not VfxGolpes.visivel():
		return
	if _ficha(t.arma) != null:
		_ficha(t.arma).call("voo", t, _pal(t))
		return
	var el := elemento(t)
	var r := float(t.g.get("cabeca", CABECA[clampi(_nivel(t), 0, 2)]))
	var no := dardo(t, el, r, r * float(CAUDA.get(el, 7.0)), {"bola": smoothstep(0.35, 0.6, r)})
	no.name = "Dardo"
	# nasce pequeno na ponta da arma e abre
	no.scale = Vector3.ONE * 0.35
	no.create_tween().tween_property(no, "scale", Vector3.ONE, 0.07)
	# a cauda é o caminho andado: não pode começar atrás de quem atirou
	var mat := no.material_override as ShaderMaterial
	var cauda := r * float(CAUDA.get(el, 7.0))
	var de: Vector3 = t.global_position
	no.create_tween().tween_method(func(_k: float) -> void: mat.set_shader_parameter("cauda", minf(cauda, no.global_position.distance_to(de))),
			0.0, 1.0, (cauda + 2.0) / maxf(4.0, float(t.g.get("vel", 24.0))))
	var pal := Elementos.paleta(el)
	K.estrela(t.main, Vector3.ZERO, 0.55 + r, pal, {"dura": 0.13, "giro": randf() * PI}).global_position = t.global_position
	if r > 0.3:
		som(el, t.global_position, 3.0)
	if r > 0.3 and not C.baixa():
		fagulhas(t, el, r)


## Um dardo pendurado em `pai`, com a cabeça na origem e a cauda para o +Z dele.
static func dardo(pai: Node, el: String, raio: float, cauda: float, op: Dictionary = {}) -> MeshInstance3D:
	var pal: Dictionary = op.get("pal", Elementos.paleta(el))
	var m := ShaderMaterial.new()
	m.shader = SH_DARDO
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
	m.set_shader_parameter("elemento", Elementos.ORDEM.find(el))
	m.set_shader_parameter("cor_miolo", pal["nucleo"])
	m.set_shader_parameter("cor_luz", pal["energia"])
	m.set_shader_parameter("cor_borda", pal["borda"])
	m.set_shader_parameter("cor_acento", pal["acento"])
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("cauda", cauda)
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("ritmo", float(op.get("ritmo", 1.0)))
	m.set_shader_parameter("brilho", float(op.get("brilho", 1.0)))
	m.set_shader_parameter("bola", float(op.get("bola", 0.0)))
	var mi := MeshInstance3D.new()
	mi.mesh = M._quadro()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := cauda + raio * 3.0
	mi.custom_aabb = AABB(Vector3.ONE * -g, Vector3.ONE * g * 2.0)
	mi.sorting_offset = 1.0
	pai.add_child(mi)
	return mi


## Brasas, pó de gelo ou faíscas que o projétil grande deixa pelo caminho. Param sozinhas em fim().
static func fagulhas(t, el: String, r: float) -> void:
	var pal := Elementos.paleta(el)
	var p := C.emissor(t, {"gelo": "cristal_sal", "raio": "faisca", "agua": "gota"}.get(el, "brasa"), el in ["fogo", "raio"], r * 0.5, C.n(22), 0.55)
	p.name = "Fagulhas"
	p.one_shot = false
	p.explosiveness = 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = r * 0.7
	p.spread = 180.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, 1.0 if el in ["fogo", "sombra"] else -3.0, 0)
	p.scale_amount_curve = C.curva(1.0, 0.2)
	p.color_ramp = C.rampa(0.95, true)
	p.color_initial_ramp = C.sorteio([pal["energia"], pal["acento"]], [0.6, 0.4])
	p.emitting = true


# ---------------------------------------------------------------- chegou

## Encostou em `alvo` (ou acabou o alcance: null).
static func impacto(t, alvo) -> void:
	if not VfxGolpes.visivel():
		return
	if _ficha(t.arma) != null:
		_ficha(t.arma).call("chegou", t, alvo, _pal(t))
		return
	if alvo == null:
		# apaga no ar
		M.faiscas(t.main, t.global_position, 0.4, Elementos.paleta(elemento(t)), {"qtd": 6, "dir": t.dir * 0.8, "vida": 0.3})
		return
	toque(t.main, elemento(t), t.global_position, t.dir)


## Um dardo de `el` que vinha em `dir` bateu em `o`.
static func toque(main: Node, el: String, o: Vector3, dir: Vector3) -> void:
	var pal := Elementos.paleta(el)
	som(el, o)
	K.estrela(main, Vector3.ZERO, 0.75, pal, {"dura": 0.14, "giro": randf() * PI}).global_position = o
	match el:
		"fogo", "sombra":
			K.aro(main, K.de_frente(o, dir), 0.1, 0.75, pal, {"pontas": "chama", "largura": 0.42, "some": 0.24, "abaula": 0.3, "lambe": 0.8})
		"gelo":
			M.estilhacos(main, o, 0.3, pal, {"qtd": 7, "tam": 0.1, "vel": 3.6, "dir": dir * 0.6, "vida": 0.7})
			K.aro(main, K.de_frente(o, dir), 0.1, 0.7, pal, {"pontas": "agulha", "largura": 0.3, "some": 0.22})
		"raio":
			var l: Array = []
			for i in 4:
				l.append([o, o + (dir * randf_range(-0.2, 0.9) + Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1))).normalized() * randf_range(0.6, 1.1)])
			K.raios(main, l, pal, {"largo": 0.05, "torto": 0.22, "dura": 0.2})
		_:
			K.aro(main, K.de_frente(o, dir), 0.1, 0.7, pal, {"pontas": "onda", "largura": 0.36, "some": 0.24})
	M.faiscas(main, o, 0.4, pal, {"qtd": 8, "dir": dir * 0.9, "vida": 0.35})


## Estourou em `centro` (no chão), com `r` metros.
static func estouro(t, centro: Vector3, r: float) -> void:
	estoura(t.main, elemento(t), centro, r)


## Estouro de `el` no chão, com ou sem projétil.
static func estoura(main: Node, el: String, centro: Vector3, r: float) -> void:
	if not VfxGolpes.visivel() or not C.ok(main):
		return
	var pal := VfxGolpes.com_chao(Elementos.paleta(el), main, centro)
	som(el, centro, 3.0)
	var alto := centro + Vector3(0, 0.75, 0)
	var peso := 0.45 if r < 2.5 else 0.8
	match el:
		"gelo":
			M.impacto(main, centro, r, pal, {"peso": peso, "clarao": VfxGolpes.CHAO, "lajes": false, "petalas": {"pontas": "agulha"}, "cratera": {"vida": 1.4}})
			M.flor(main, centro, r * 0.7, pal, {"qtd": 10 if r < 2.5 else 16, "altura": r * 0.42, "vazio": 0.35, "vida": 0.9})
		"raio":
			K.aro(main, Transform3D(Basis.IDENTITY, centro + Vector3(0, 0.2, 0)), 0.3, r, pal, {"pontas": "agulha", "dentes": 1.6, "largura": r * 0.4, "some": 0.3})
			var l: Array = []
			for i in (6 if r < 2.5 else 9):
				var a := TAU * i / (6.0 if r < 2.5 else 9.0) + randf() * 0.5
				l.append([alto, centro + Vector3(cos(a) * r, 0.15, sin(a) * r) * randf_range(0.75, 1.0)])
			K.raios(main, l, pal, {"largo": 0.09, "torto": 0.2, "dura": 0.3, "galhos": 1})
			M.clarao(main, centro, r, pal, M._com(VfxGolpes.CHAO, {"dura": 0.35}))
			M.cratera(main, centro, r * 0.8, pal, {"vida": 1.2})
		_:
			M.impacto(main, centro, r, pal, {"peso": peso, "clarao": VfxGolpes.CHAO, "lajes": false, "petalas": {"pontas": "chama" if el in ["fogo", "sombra"] else "lasca", "corpo": 0.95},
				"cratera": {"vida": 1.6}, "poeira": {"cor": pal["fumaca"]}})
	K.estrela(main, Vector3.ZERO, r * 0.7, pal, {"dura": 0.2, "giro": randf() * PI}).global_position = alto


## O projétil acabou: o que ele deixou no ar termina sozinho.
static func fim(t) -> void:
	if _ficha(t.arma) != null and VfxGolpes.visivel() and C.ok(t.main):
		_ficha(t.arma).call("fim", t, _pal(t))
	var p = t.get_node_or_null("Fagulhas")
	if p != null and C.ok(t.main):
		p.reparent(t.main)
		p.emitting = false
		C.depois(p, 0.7, p.queue_free)


static func som(el: String, onde: Vector3, mais: float = 0.0) -> void:
	var agora := Time.get_ticks_msec()
	if not SOM.has(el) or (agora - _som_ms < SOM_JUNTO and mais <= 0.0):
		return
	_som_ms = agora
	var s: Array = SOM[el]
	if mais > 0.0:  # o dardo forte que sai e o estouro
		Fx.play_perto(s[0], onde, float(s[1]) + mais + 6.0, 0.08, float(s[2]) * 0.85)
	else:
		Fx.play_em(s[0], onde, float(s[1]) + 6.0, 0.08, float(s[2]))


static func _nivel(t) -> int:
	return load("res://scripts/combos.gd").nivel(t.nome)
