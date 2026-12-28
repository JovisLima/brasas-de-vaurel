## Água de verdade que se mexe: isca, peixe que pula, golfinho e baleia, quem entra no lago, balde no fogo e o vapor dele, gelo
## que quebra. SÓ VISUAL: roda em cada máquina, sem luz de verdade. É a água dos lagos (agua.gdshader), e não a de magia
## (Elementos.paleta("agua")): corpo verde-azulado, espuma clara no lábio e a sombra da crista por baixo, que recebem a luz
## da cena. Tudo é passageiro e se apaga sozinho; a mais de ALCANCE m da câmera nada nasce.
##
##   respingo(raiz, pos, forca, op)   coroa + gotas + anéis; `pos` na superfície. forca: 0,35 isca · 1 peixe · 2,2 mergulho
##   passo(raiz, pos)                 as gotas de quem anda na água (muito barato)
##   banquete(raiz, pos)              a panela da Fogueira: o bafo da comida e as brasas
##   fisgou(raiz, pos)                o peixe mordeu: respingo com brilho, para ler de longe que é a hora de puxar
##   pinga(no, dura)                  o que saiu da água pinga por `dura` s
##   baleia(raiz, pos)                o sopro
##   jogar(raiz, de, ate) -> float    água de um balde, em arco; devolve os segundos até bater
##   apaga(raiz, pos, raio, fim)      água no fogo: respingo, chiado e vapor (`fim`: o fogo morreu)
##   vapor(raiz, pos, raio, alto, op) baforada; vapor_fixo(pai, meio, tam, qtd) o que não para (mar fervendo)
##   gelo_quebra(raiz, pos, raio)     o gelo do lago se abre em placas
extends RefCounted

const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const Elementos = preload("res://scripts/elementos.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")
const COROA = preload("res://scripts/vfx/respingo.gdshader")
const LAMINA = preload("res://scripts/vfx/lamina_agua.gdshader")
const ANEL = preload("res://scripts/vfx/ondinha.gdshader")

const PAL := {"nucleo": Color(0.92, 0.97, 0.97), "energia": Color(0.42, 0.64, 0.7), "borda": Color(0.07, 0.17, 0.21),
	"fumaca": Color(0.74, 0.8, 0.82), "acento": Color(0.8, 0.95, 0.95), "materia": "agua",
	"materia_a": Color(0.18, 0.37, 0.39), "materia_b": Color(0.54, 0.74, 0.75), "materia_c": Color(0.94, 0.98, 0.98)}
## As gotas soltas são mais claras que a folha: contra a água escura, a gota na sombra virava pedrinha.
const PINGOS := {"nucleo": Color(0.92, 0.97, 0.97), "energia": Color(0.42, 0.64, 0.7), "borda": Color(0.3, 0.45, 0.48),
	"fumaca": Color(0.74, 0.8, 0.82), "acento": Color(0.8, 0.95, 0.95), "materia": "agua",
	"materia_a": Color(0.42, 0.6, 0.63), "materia_b": Color(0.76, 0.89, 0.9), "materia_c": Color(0.97, 1.0, 1.0)}
const VAPOR := Color(0.74, 0.79, 0.81)
const ALCANCE := 45.0
## Respingos inteiros por JANELA (ms); os que passam disso ficam só com gotas e anel (cardume pulando no mar que ferve).
const LOTE := 3
const JANELA := 160

const MOSTRA := ["isca", "peixe", "mergulho", "passo", "fisgou", "baleia", "balde", "apaga", "vapor", "banquete", "gelo"]

static var _cache := {}
static var _lote_em := 0
static var _lote := 0


# ---------------------------------------------------------------- respingos

static func respingo(raiz: Node, pos: Vector3, forca: float = 1.0, op: Dictionary = {}) -> void:
	if not perto(raiz, pos):
		return
	var f := clampf(forca, 0.2, 3.0)
	var pende: Vector3 = op.get("dir", Vector3.ZERO)
	var inteiro := _cabe()
	if bool(op.get("aneis", true)):
		aneis(raiz, pos, 0.75 + 0.75 * f, 1 if f < 0.6 or not inteiro else 2 if f < 1.6 else 3)
	M.estilhacos(raiz, pos, 0.1 + 0.14 * f, PINGOS, {"forma": "gota", "plano": true, "qtd": int(5 + 8 * f), "tam": 0.05 + 0.016 * f, "vel": 2.1 + 1.5 * sqrt(f),
			"alto": 1.15, "dir": pende * 0.5, "g_sobe": 13.0, "g_cai": 11.0, "vida": 0.95, "sombra": false})
	if not inteiro:
		return
	coroa(raiz, pos, {"de": 0.05 + 0.1 * f, "ate": 0.12 + 0.24 * f, "alto": 0.24 + 0.42 * f, "abre": 0.08 + 0.17 * f, "dura": 0.36 + 0.13 * f,
			"linguas": 8.0 + roundf(2.5 * f), "pende": Vector2(pende.x, pende.z) * 0.25 * f})
	if f >= 1.6:
		# mergulho: o miolo volta mais alto e mais tarde, e sobra o borrifo no ar
		coroa(raiz, pos, {"de": 0.1, "ate": 0.08 * f, "alto": 0.72 * f, "abre": 0.1 * f, "dura": 0.62, "linguas": 5.0, "atraso": 0.12, "sobe": 0.17})
		_borrifo(raiz, pos + Vector3(0, 0.2 * f, 0), 0.32 * f, 0.5 * f, 6)


static func passo(raiz: Node, pos: Vector3) -> void:
	if perto(raiz, pos, 30.0):
		M.estilhacos(raiz, pos, 0.14, PINGOS, {"forma": "gota", "plano": true, "qtd": 4, "tam": 0.055, "vel": 2.0, "g_sobe": 13.0, "g_cai": 11.0, "vida": 0.6})


## Anéis que abrem na superfície, um depois do outro. `raio`: m do maior quando some.
static func aneis(raiz: Node, pos: Vector3, raio: float, qtd: int = 2, atraso: float = 0.0) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat(ANEL)
	m.render_priority = 3
	if not _cache.has("plano"):
		var q := PlaneMesh.new()
		q.size = Vector2(2, 2)
		_cache["plano"] = q
	var mm := M._multi(_cache["plano"], qtd)
	var fim := 0.0
	for i in qtd:
		var k := 1.0 - 0.24 * i
		var espera := 0.14 * i
		var dura := 0.75 + raio * 0.26 * k
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(raio * k, 1.0, raio * k)), Vector3(0, 0.05 + 0.006 * i, 0)))
		mm.set_instance_custom_data(i, Color(espera, randf(), dura, 1.0 - 0.22 * i))
		fim = maxf(fim, espera + dura)
	var no := M._peca(raiz, "Ondinhas", null, m, pos, 0.0)
	M._no_multi(no, mm, m, AABB(Vector3(-raio, -0.3, -raio), Vector3(raio * 2.0, 0.6, raio * 2.0)))
	M._relogio(no, m, fim, {"atraso": atraso})
	return no


## A folha de água em roda. op: "de", "ate" (raio do pé, m), "alto", "abre" (m), "sobe", "dura" (s), "linguas", "pende" (Vector2),
## "pal" (paleta), "luz" (Color: água acesa), "atraso".
static func coroa(raiz: Node, pos: Vector3, op: Dictionary) -> Node3D:
	if not C.ok(raiz):
		return null
	var pal: Dictionary = op.get("pal", PAL)
	var m := _mat(COROA)
	for k in ["de", "ate", "alto", "abre", "sobe", "dura", "linguas", "opaco"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("pende", op.get("pende", Vector2.ZERO))
	m.set_shader_parameter("semente", randf())
	_cores(m, pal)
	if op.has("luz"):
		m.set_shader_parameter("cor_luz", op["luz"])
	var mi := M._peca(raiz, "CoroaDeAgua", M._roda(40 if C.baixa() else 64, 9), m, pos, randf() * TAU)
	var r := float(op.get("ate", 0.5)) + float(op.get("abre", 0.4)) * 1.4 + 0.3
	mi.custom_aabb = AABB(Vector3(-r, -0.3, -r), Vector3(r * 2.0, float(op.get("alto", 0.6)) * 1.4 + 0.6, r * 2.0))
	M._relogio(mi, m, float(op.get("dura", 0.55)), op)
	return mi


static func _mat(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
	m.set_shader_parameter("t", 0.0)
	return m


static func _cores(m: ShaderMaterial, pal: Dictionary) -> void:
	m.set_shader_parameter("cor_a", pal.get("materia_a", pal["borda"]))
	m.set_shader_parameter("cor_b", pal.get("materia_b", pal["energia"]))
	m.set_shader_parameter("cor_c", pal.get("materia_c", pal["nucleo"]))


static func _borrifo(raiz: Node, pos: Vector3, raio: float, alto: float, qtd: int) -> void:
	vapor(raiz, pos, raio, alto, {"qtd": qtd, "vida": 0.75, "alfa": 0.4, "junto": 0.9, "cor": Color(0.8, 0.87, 0.88), "sobe": -0.6})


## O que saiu da água pinga.
static func pinga(no: Node3D, dura: float = 0.7, qtd: int = 10) -> void:
	if no == null or not C.ok(no):
		return
	var p := C.emissor(no, "gota", false, 0.1, C.n(qtd), 0.5)
	if not _cache.has("pingo"):
		var e := SphereMesh.new()
		e.radius = 0.028
		e.height = 0.075
		e.radial_segments = 8
		e.rings = 4
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.76, 0.89, 0.9)
		m.roughness = 0.7
		e.material = m
		_cache["pingo"] = e
	p.mesh = _cache["pingo"]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = false
	p.explosiveness = 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.14
	p.angle_min = 0.0
	p.angle_max = 0.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.9
	p.gravity = Vector3(0, -9.8, 0)
	p.emitting = true
	C.depois(p, dura, p.set.bind("emitting", false))
	C.depois(p, dura + 0.6, p.queue_free)


## A hora de puxar: o respingo com brilho quente, para ler de longe.
static func fisgou(raiz: Node, pos: Vector3) -> void:
	respingo(raiz, pos, 0.9)
	if not perto(raiz, pos):
		return
	var pal := C.paleta(Color(1.0, 0.74, 0.3))
	var no := C.temporario(raiz, pos, "Fisgou", 1.3)
	K.estrela(no, Vector3(0, 0.45, 0), 0.78, pal, {"dura": 0.3, "abre": 0.06})
	K.aro(raiz, Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.1, 0)), 0.18, 0.95, pal, {"largura": 0.26, "some": 0.4, "segura": 0.06, "pontas": "agulha"})
	no.add_child(OrbeVfx._centelhas(Color(1.0, 0.72, 0.25), C.n(9), Vector3.UP))


## O sopro da baleia: a água sai em leque para cima, vira névoa no alto e volta em gotas.
static func baleia(raiz: Node, pos: Vector3) -> void:
	if not perto(raiz, pos):
		return
	var n := 5 if C.baixa() else 9
	var rumos: Array = []
	for i in n:
		rumos.append(Basis(Vector3(cos(TAU * i / n), 0, sin(TAU * i / n)), randf_range(0.05, 0.3)))
	_laminas(raiz, pos, Vector3(0, 8.2, 0), 1.35, 0.4, rumos, Vector2(0.3, 0.6), 7.0, 1.0)
	M.estilhacos(raiz, pos + Vector3(0, 0.4, 0), 0.25, PINGOS, {"forma": "gota", "plano": true, "qtd": 16, "tam": 0.09, "vel": 6.4, "alto": 1.3, "g_sobe": 10.0, "g_cai": 9.0, "vida": 1.8})
	vapor(raiz, pos + Vector3(0, 2.4, 0), 0.9, 1.6, {"qtd": 11, "vida": 1.8, "alfa": 0.4, "junto": 0.55, "cor": Color(0.82, 0.88, 0.89), "sobe": -0.3})
	aneis(raiz, pos, 1.9, 2)


## Folhas de água jogadas, uma por giro em `rumos`, que saem com `v0` (m/s) durante `jorra` s e voam `voo` s.
static func _laminas(raiz: Node, pos: Vector3, v0: Vector3, voo: float, jorra: float, rumos: Array, larga: Vector2, cai: float = 9.8, rasga: float = 0.0) -> void:
	var m := _mat(LAMINA)
	m.set_shader_parameter("sai_com", v0)
	m.set_shader_parameter("voo", voo)
	m.set_shader_parameter("jorra", jorra)
	m.set_shader_parameter("cai", cai)
	m.set_shader_parameter("rasga", rasga)
	m.set_shader_parameter("semente", randf())
	_cores(m, PINGOS if rasga > 0.5 else PAL)
	var n := rumos.size()
	var mm := M._multi(K._fita_reta(), n)
	for i in n:
		mm.set_instance_transform(i, Transform3D(rumos[i], Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(PI * i / n + randf_range(-0.2, 0.2), randf(), randf_range(-0.14, 0.14), randf_range(larga.x, larga.y)))
	var no := M._peca(raiz, "AguaJogada", null, m, pos, 0.0)
	var ate := v0 * voo - Vector3(0, 0.5 * cai * voo * voo, 0)
	var topo := v0 * minf(voo, maxf(v0.y / cai, 0.0)) * 0.6
	M._no_multi(no, mm, m, AABB(Vector3.ZERO, Vector3.ZERO).expand(ate).expand(topo).grow(2.2))
	M._relogio(no, m, voo + jorra + 0.1, {})


# ---------------------------------------------------------------- balde, fogo apagado e vapor

## A água sai da boca do balde em `de` e bate em `ate`.
static func jogar(raiz: Node, de: Vector3, ate: Vector3) -> float:
	var dist := Vector2(ate.x - de.x, ate.z - de.z).length()
	var voo := clampf(0.34 + dist * 0.09, 0.34, 0.8)
	if not perto(raiz, de):
		return voo
	var v0 := (ate - de) / voo + Vector3(0, 0.5 * 9.8 * voo, 0)
	var folhas: Array = []
	for i in 3 if C.baixa() else 5:
		folhas.append(Basis.IDENTITY)
	_laminas(raiz, de, v0, voo, 0.24, folhas, Vector2(0.17, 0.3))
	M.estilhacos(raiz, de, 0.12, PINGOS, {"forma": "gota", "plano": true, "qtd": 12, "tam": 0.09, "vel": 2.0, "alto": 1.5, "dir": v0 * Vector3(0.62, 0, 0.62), "g_sobe": 10.0, "g_cai": 10.0,
			"vida": 1.0})
	return voo


## Água no fogo: espirra, chia e vira vapor.
static func apaga(raiz: Node, pos: Vector3, raio: float = 1.0, fim: bool = false) -> void:
	if not perto(raiz, pos):
		return
	coroa(raiz, pos, {"de": raio * 0.2, "ate": raio * 0.5, "alto": raio * 0.55, "abre": raio * 0.5, "dura": 0.42, "linguas": 8.0})
	M.estilhacos(raiz, pos + Vector3(0, 0.15, 0), raio * 0.35, PINGOS, {"forma": "gota", "qtd": 12, "tam": 0.1, "vel": 3.2, "g_sobe": 13.0, "g_cai": 11.0, "vida": 0.8})
	# o chiado: vapor fino que corre rente ao chão para todos os lados, e as brasas que saltam e morrem
	M.poeira(raiz, pos, raio * 0.8, PAL, {"cor": VAPOR, "qtd": 9, "alfa": 0.5, "sobe": 0.5, "dura": 0.6, "calor": 0.0, "atraso": 0.05})
	M.faiscas(raiz, pos + Vector3(0, 0.3, 0), raio * 0.6, Elementos.paleta("fogo"), {"qtd": 7, "vel": 3.4, "alto": 1.0, "vida": 0.45, "brilho": 0.8})
	vapor(raiz, pos + Vector3(0, 0.4, 0), raio * (0.75 if fim else 0.55), raio * (2.6 if fim else 1.7), {"qtd": 14 if fim else 8, "vida": 2.2 if fim else 1.4})


## O banquete saiu da panela: o bafo quente sobe, as brasas pulam e um aro de ouro abre em volta.
static func banquete(raiz: Node, pos: Vector3) -> void:
	if not perto(raiz, pos):
		return
	var pal := C.paleta(Color(1.0, 0.66, 0.24))
	vapor(raiz, pos, 0.6, 1.9, {"qtd": 10, "vida": 1.9, "alfa": 0.42, "cor": Color(0.88, 0.84, 0.77)})
	M.faiscas(raiz, pos, 0.8, Elementos.paleta("fogo"), {"qtd": 16, "vel": 3.6, "alto": 1.6, "vida": 0.75, "gravidade": 5.0})
	K.aro(raiz, Transform3D(Basis.IDENTITY, pos), 0.4, 1.7, pal, {"largura": 0.34, "some": 0.45, "pontas": "agulha"})
	var no := C.temporario(raiz, pos, "Banquete", 1.6)
	K.estrela(no, Vector3(0, 0.35, 0), 0.8, pal, {"dura": 0.28, "abre": 0.05})
	no.add_child(OrbeVfx._centelhas(Color(1.0, 0.72, 0.25), C.n(14), Vector3.UP))


## Baforada que recebe a luz da cena, sobe, incha e se desfaz. op: "qtd" (9), "vida" (1,5 s), "alfa" (0,36), "junto" (0,7: 1 sai toda de
## uma vez), "cor", "sobe" (m/s² que a leva para cima, 0,4).
static func vapor(raiz: Node, pos: Vector3, raio: float, alto: float, op: Dictionary = {}) -> CPUParticles3D:
	if not perto(raiz, pos):
		return null
	var vida := float(op.get("vida", 1.5))
	var p := C.emissor(raiz, "brilho", false, 1.0, C.n(int(op.get("qtd", 9))), vida)
	_de_vapor(p, raio * 1.7, float(op.get("alfa", 0.36)), op.get("cor", VAPOR))
	p.explosiveness = float(op.get("junto", 0.7))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raio * 0.5
	p.spread = 24.0
	p.initial_velocity_min = alto / vida * 0.7
	p.initial_velocity_max = alto / vida * 1.5
	p.damping_min = 0.2
	p.damping_max = 0.6
	p.gravity = Vector3(0.3, float(op.get("sobe", 0.4)), 0.12)
	p.global_position = pos
	p.emitting = true
	C.depois(p, vida * 2.0 + 0.1, p.queue_free)
	return p


## Vapor que não para, numa caixa de meio-tamanho `meio` (quem chama liga, desliga e muda de lugar).
static func vapor_fixo(pai: Node, meio: Vector3, tam: float, qtd: int) -> CPUParticles3D:
	var p := C.emissor(pai, "brilho", false, 1.0, qtd, 4.0)
	_de_vapor(p, tam * 1.35, 0.27, VAPOR)
	p.one_shot = false
	p.explosiveness = 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = meio
	p.spread = 18.0
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.5
	p.gravity = Vector3(0.25, 0.15, 0.1)
	return p


static func _de_vapor(p: CPUParticles3D, tam: float, alfa: float, cor: Color) -> void:
	p.mesh = M.tufo(tam)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.scale_amount_curve = C.curva(0.45, 1.45)
	p.color = Color(cor.srgb_to_linear(), 1.0)  # o shader lê a cor da partícula como luz
	p.color_ramp = C.rampa(alfa, true)
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0


# ---------------------------------------------------------------- gelo

## O gelo do lago se abre: placas que saltam e afundam, lascas e a água que sobe pelo buraco.
static func gelo_quebra(raiz: Node, pos: Vector3, raio: float = 1.2) -> void:
	if not perto(raiz, pos):
		return
	var pal := Elementos.paleta("gelo")
	M.lajes(raiz, pos, raio, pal, {"ergue": raio * 0.24, "vida": 0.9, "some": 0.7, "brilho": 0.4, "esfria": 0.3})
	M.estilhacos(raiz, pos + Vector3(0, 0.1, 0), raio * 0.5, pal, {"forma": "cristal", "plano": true, "qtd": 10, "tam": 0.12 * raio, "vel": 3.4, "vida": 0.9, "brilho": 0.4})
	M.poeira(raiz, pos, raio * 0.8, pal, {"cor": Color(0.86, 0.92, 0.96), "qtd": 7, "alfa": 0.5, "sobe": 0.4, "calor": 0.0})
	C.depois(raiz, 0.08, func() -> void: respingo(raiz, pos, 1.5 * raio))


# ---------------------------------------------------------------- ajudantes

## A câmera está perto o bastante para valer a pena desenhar?
static func perto(raiz: Node, pos: Vector3, alcance: float = ALCANCE) -> bool:
	if not C.ok(raiz):
		return false
	var cam := raiz.get_viewport().get_camera_3d()
	return cam == null or cam.global_position.distance_to(pos) < alcance


static func _cabe() -> bool:
	var agora := Time.get_ticks_msec()
	if agora - _lote_em > JANELA:
		_lote_em = agora
		_lote = 0
	_lote += 1
	return _lote <= LOTE


## Para o mostruário (tests/palco_mundo.tscn).
static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	_lote = 0
	match nome:
		"isca":
			respingo(raiz, pos, 0.35)
		"peixe":
			respingo(raiz, pos, 1.0)
		"mergulho":
			respingo(raiz, pos, 2.2)
		"passo":
			passo(raiz, pos)
			aneis(raiz, pos, 1.2, 1)
		"fisgou":
			fisgou(raiz, pos)
		"baleia":
			baleia(raiz, pos)
		"balde":
			var t := jogar(raiz, pos + Vector3(-2.2, 1.15, 0.4), pos + Vector3(0, 0.5, 0))
			C.depois(raiz, t, func() -> void: apaga(raiz, pos, 1.0))
		"apaga":
			apaga(raiz, pos, 1.2, true)
		"vapor":
			vapor(raiz, pos, 0.8, 2.0)
		"banquete":
			banquete(raiz, pos + Vector3(0, 1.0, 0))
		"gelo":
			gelo_quebra(raiz, pos, 1.3)
