## Bichos da ilha: a terra que o bicho levanta ao fugir ou cavar, folhas e penas que caem balançando, a montaria que nasce de
## um redemoinho de luz e vai embora em fagulhas, a doma (o laço de luz que fecha) e a festa do mascote ganho. SÓ VISUAL: roda
## em cada máquina, sem luz de verdade e sem fumaça cinza. A mais de Agua.ALCANCE m da câmera nada nasce.
##
##   terra(raiz, pos, forca, dir)       torrões e pó rente ao chão, da cor do chão do lugar
##   cava(raiz, pos, dir)               o bicho desenterrou alguma coisa: terra jogada para trás e um brilho
##   folhas(raiz, pos, qtd, op) · penas(raiz, pos, qtd, cor)
##   montaria_chega(raiz, pos, especie) · montaria_vai(raiz, pos, especie)
##   nevoa_leva(raiz, pos)              a Névoa engoliu um bicho solto
##   acalma(raiz, pos) · tranco(raiz, pos) · domou(raiz, pos, especie)   a doma, passo a passo
##   fiapo(raiz, pos, raio)             o campo que deixa os inimigos lentos
##   mascote(raiz, pos, cor)            mascote novo: a orbe da cor dele cresce e estoura em festa
##   rastro(tipo, cor)                  o que se solta dele o tempo todo: geada, fio, luzes, brasas ou sombra
extends RefCounted

const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")
const Elementos = preload("res://scripts/elementos.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")
const FOLHA = preload("res://scripts/vfx/folha.gdshader")

## A luz de cada montaria (montarias.ESPECIES).
const CORES := {"brasalisco": Color(1.0, 0.45, 0.1), "corcel": Color(0.55, 0.85, 0.3), "tartaruga": Color(0.35, 0.75, 0.7),
	"draco": Color(0.95, 0.3, 0.25), "cogumelo": Color(0.45, 0.95, 0.7), "eremita": Color(1.0, 0.72, 0.4), "fiapo": Color(0.62, 0.86, 1.0),
	"silencinho": Color(0.62, 0.42, 1.0)}
const OURO := Color(1.0, 0.72, 0.28)

const MOSTRA := ["terra", "cava", "folhas", "penas", "montaria", "montaria_vai", "nevoa_leva", "acalma", "tranco", "domou", "fiapo", "mascote",
	"rastro_geada", "rastro_fio", "rastro_luzes", "rastro_brasas", "rastro_sombra", "chamine_ruina", "passo_neve", "passo_sal", "passo_cinza", "passo_terra",
	"passo_colosso"]

static var _cache := {}


# ---------------------------------------------------------------- terra

## `dir`: para onde a terra é jogada (o lado de trás de quem corre). forca: 0,5 coelho · 1 cavalo.
static func terra(raiz: Node, pos: Vector3, forca: float = 1.0, dir: Vector3 = Vector3.ZERO) -> void:
	if not Agua.perto(raiz, pos, 38.0):
		return
	var pal := _da_terra(raiz, pos)
	var f := clampf(forca, 0.25, 2.5)
	M.poeira(raiz, pos + dir * 0.2 * f, 0.6 * f, pal, {"qtd": int(5 + 4 * f), "tam": 0.72 * sqrt(f), "de": 0.16 * f, "anda": 0.75 * f, "sobe": 0.42 * f, "dura": 0.6 + 0.14 * f, "alfa": 0.72, "calor": 0.0})
	M.estilhacos(raiz, pos, 0.18 * f, pal, {"forma": "caco", "qtd": int(5 + 5 * f), "tam": 0.13 * sqrt(f), "vel": 3.0 * sqrt(f), "dir": dir * 0.9, "vida": 1.1, "g_sobe": 15.0, "g_cai": 13.0})


static func cava(raiz: Node, pos: Vector3, dir: Vector3 = Vector3.ZERO) -> void:
	if not Agua.perto(raiz, pos):
		return
	var pal := _da_terra(raiz, pos)
	M.jato(raiz, pos, 0.55, 0.85, pal, {"curva": 1.5, "petalas": 1.0, "dura": 0.45, "calor": 0.0, "duplo": false, "pende": dir * 0.45})
	terra(raiz, pos, 1.35, dir)
	var no := C.temporario(raiz, pos + Vector3(0, 0.5, 0), "Achado", 1.4)
	K.estrela(no, Vector3.ZERO, 0.62, C.paleta(OURO), {"dura": 0.34, "abre": 0.07, "atraso": 0.2})
	C.depois(no, 0.2, func() -> void: no.add_child(OrbeVfx._centelhas(OURO, C.n(5), Vector3.UP)))


static func _da_terra(raiz: Node, pos: Vector3) -> Dictionary:
	var chao := M.cor_chao(raiz, pos)
	return {"nucleo": chao.lightened(0.4), "energia": chao.lightened(0.1), "borda": chao.darkened(0.6), "fumaca": chao.lerp(Color(0.72, 0.64, 0.52), 0.5),
		"acento": chao.lightened(0.3), "materia": "pedra"}


# ---------------------------------------------------------------- folhas e penas

## op: "cor_a"/"cor_b" (escura e clara, sorteadas entre as duas), "tam" (0,25 m), "alto" (m do chão até `pos`; 1,2), "espalha" (m/s, 2,2),
## "vida" (2,4 s), "forma" (0 folha, 1 pena, 2 pétala), "cai" (m/s, 0,9), "dir".
static func folhas(raiz: Node, pos: Vector3, qtd: int = 5, op: Dictionary = {}) -> void:
	if not Agua.perto(raiz, pos, 34.0):
		return
	var n := C.n(qtd)
	if n <= 0:
		return
	var vida := float(op.get("vida", 2.6))
	var tam := float(op.get("tam", 0.25))
	var alto := float(op.get("alto", 1.2))
	var forma := int(op.get("forma", 0))
	var solta := float(op.get("espalha", 2.2))
	var puxa: Vector3 = op.get("dir", Vector3.ZERO)
	var m := Agua._mat(FOLHA)
	m.set_shader_parameter("forma", forma)
	m.set_shader_parameter("cai", float(op.get("cai", 0.9)))
	m.set_shader_parameter("chao", alto)
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("cor_a", op.get("cor_a", Color(0.27, 0.34, 0.11)))
	m.set_shader_parameter("cor_b", op.get("cor_b", Color(0.66, 0.64, 0.24)))
	var mm := M._multi(_folha(), n)
	for i in n:
		var a := TAU * (i + randf()) / n
		var v := Vector3(cos(a), 0, sin(a)) * solta * randf_range(0.4, 1.1) + puxa
		v.y = solta * randf_range(0.5, 1.3)
		var e := tam * randf_range(0.7, 1.35)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), Vector3(cos(a), randf_range(-0.6, 0.6), sin(a)) * 0.22))
		mm.set_instance_custom_data(i, Color(v.x, v.y, v.z, randf()))
	var no := M._peca(raiz, "Folhas", null, m, pos, 0.0)
	M._no_multi(no, mm, m, AABB(Vector3(-2.5, -alto - 0.5, -2.5), Vector3(5.0, alto + 3.0, 5.0)))
	M._relogio(no, m, vida + 0.15, {})


static func penas(raiz: Node, pos: Vector3, qtd: int = 6, cor: Color = Color(0.86, 0.8, 0.7), alto: float = 0.9) -> void:
	folhas(raiz, pos, qtd, {"forma": 1, "cor_a": cor.darkened(0.3), "cor_b": cor.lightened(0.25), "tam": 0.32, "cai": 0.62, "espalha": 2.6, "vida": 2.8, "alto": alto})


## Grade de 1 m deitada, com gomos para a folha entortar.
static func _folha() -> Mesh:
	if not _cache.has("folha"):
		var p := PlaneMesh.new()
		p.size = Vector2(1, 1)
		p.subdivide_width = 1
		p.subdivide_depth = 3
		_cache["folha"] = p
	return _cache["folha"]


# ---------------------------------------------------------------- montarias

static func cor_de(especie: String) -> Color:
	return CORES.get(especie, Color(0.62, 0.82, 1.0))


static func montaria_chega(raiz: Node, pos: Vector3, especie: String, raio: float = 1.5) -> void:
	if not Agua.perto(raiz, pos):
		return
	var cor := cor_de(especie)
	var pal := C.paleta(cor)
	giro(raiz, pos, raio * 1.25, pal, {"abre": 0.2, "segura": 0.36, "some": 0.42})
	# as fitas de luz sobem em volta dele, fecham em cima da garupa e soltam
	var h: Array = []
	for i in 3:
		h.append(_helice(raio * 1.05, raio * 0.34, raio * 1.45, 1.15, TAU * i / 3.0, 0.08))
	K.linhas(raiz, pos, h, pal, {"largo": 0.085, "risca": 0.46, "segura": 0.05, "some": 0.34, "rabo": 0.66, "gira": 0.35, "intervalo": 0.05})
	M.clarao(raiz, pos, raio * 0.6, pal, {"luz": 0.0, "tinge": 0.7, "dura": 0.4, "atraso": 0.36})
	M.poeira(raiz, pos, raio * 0.8, _da_terra(raiz, pos), {"qtd": 9, "sobe": 0.35, "dura": 0.7, "alfa": 0.5, "calor": 0.0, "atraso": 0.3})
	var no := C.temporario(raiz, pos, "MontariaChega", 1.9)
	fagulhas(no, cor, raio * 0.75, 12, 1.7, 0.1)
	K.estrela(no, Vector3(0, raio * 1.1, 0), raio * 0.62, pal, {"dura": 0.26, "abre": 0.05, "atraso": 0.42})
	K.aro(raiz, Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.12, 0)), raio * 0.5, raio * 1.45, pal, {"largura": raio * 0.24, "some": 0.36, "pontas": "agulha", "atraso": 0.4})


## Vai embora: o contorno dele sobe em fagulhas e o anel no chão fecha.
static func montaria_vai(raiz: Node, pos: Vector3, especie: String, raio: float = 1.3) -> void:
	if not Agua.perto(raiz, pos):
		return
	var cor := cor_de(especie)
	var pal := C.paleta(cor)
	var no := C.temporario(raiz, pos, "MontariaVai", 2.2)
	fagulhas(no, cor, raio * 0.62, 20, 2.1, 0.0)
	var h: Array = []
	for i in 2:
		h.append(_helice(raio * 0.85, raio * 0.18, raio * 1.7, 0.9, PI * i, 0.15))
	K.linhas(raiz, pos, h, pal, {"largo": 0.055, "risca": 0.5, "segura": 0.0, "some": 0.3, "rabo": 0.55})
	giro(raiz, pos, raio, pal, {"abre": 0.08, "segura": 0.12, "some": 0.46, "voltas": 1.1})
	K.estrela(no, Vector3(0, raio * 0.8, 0), raio * 0.5, pal, {"dura": 0.2, "abre": 0.03})


## O redemoinho de luz no chão. op: "abre" (0,18 s), "segura" (0,35), "some" (0,4), "bracos" (6, par), "voltas" (0,7 por s), "atraso".
static func giro(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := M._mat("giro_luz", pal, op)
	m.set_shader_parameter("raio", raio)
	for k in ["abre", "segura", "some", "bracos", "voltas", "torce"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	var mi := M._peca(raiz, "GiroDeLuz", M._grade(Vector2(raio, raio)), m, pos, 0.0)
	var r := raio * 1.2
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0, r * 2.0))
	mi.sorting_offset = -1.4
	M._relogio(mi, m, float(op.get("abre", 0.18)) + float(op.get("segura", 0.35)) + float(op.get("some", 0.4)), op)
	return mi


## Fagulhas alongadas que saem do corpo e sobem. `raio`: meio do bicho; `alto`: m/s para cima.
static func fagulhas(no: Node3D, cor: Color, raio: float, qtd: int, alto: float, atraso: float = 0.0) -> void:
	if no == null:
		return
	var f: CPUParticles3D = OrbeVfx._centelhas(cor, C.n(qtd), Vector3.UP)
	f.lifetime = 1.0
	f.explosiveness = 0.72
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(raio, raio * 0.6, raio)
	f.position = Vector3(0, raio * 0.95, 0)
	f.direction = Vector3.UP
	f.spread = 38.0
	f.gravity = Vector3(0, alto * 0.7, 0)
	f.initial_velocity_min = alto * 0.45
	f.initial_velocity_max = alto * 1.25
	f.damping_min = 0.4
	f.damping_max = 1.4
	f.scale_amount_min = 0.3
	f.scale_amount_max = 0.72
	f.emitting = atraso <= 0.0
	no.add_child(f)
	if atraso > 0.0:
		C.depois(f, atraso, f.set.bind("emitting", true))


## A Névoa leva um bicho solto: fiapos escuros que fecham nele e sobem.
static func nevoa_leva(raiz: Node, pos: Vector3, raio: float = 1.2) -> void:
	if not Agua.perto(raiz, pos):
		return
	var pal := Elementos.paleta("sombra")
	var cor := Color(0.3, 0.29, 0.38)
	M.poeira(raiz, pos, raio, pal, {"qtd": 10, "cor": cor, "de": raio * 0.95, "anda": -raio * 0.6, "sobe": 0.9, "dura": 0.9, "alfa": 0.7, "calor": 0.0})
	Agua.vapor(raiz, pos + Vector3(0, 0.5, 0), raio * 0.7, raio * 1.6, {"qtd": 9, "vida": 1.5, "alfa": 0.72, "cor": cor, "sobe": 0.2})
	var h: Array = []
	for i in 3:
		h.append(_helice(raio * 1.1, raio * 0.2, raio * 1.6, 0.9, TAU * i / 3.0, 0.1))
	K.linhas(raiz, pos, h, pal, {"largo": 0.08, "risca": 0.5, "segura": 0.05, "some": 0.4, "rabo": 0.7, "corpo": 0.7, "brilho": 0.4})


# ---------------------------------------------------------------- doma

## O bicho acalmou um pouco: um laço de luz fecha em volta do pescoço dele.
static func acalma(raiz: Node, pos: Vector3, raio: float = 0.9) -> void:
	if not Agua.perto(raiz, pos):
		return
	var pal := C.paleta(OURO)
	K.linhas(raiz, Transform3D(Basis(Vector3(1, 0, 0.4).normalized(), 0.22), pos), [_volta(raio), _volta(raio * 0.92, PI)], pal,
			{"largo": 0.06, "risca": 0.42, "segura": 0.1, "some": 0.3, "rabo": 0.85, "fecha": raio * 0.6, "gira": 0.5})
	var no := C.temporario(raiz, pos, "Acalma", 1.0)
	K.estrela(no, Vector3(0, 0.15, 0), 0.5, pal, {"dura": 0.28, "abre": 0.06, "atraso": 0.4})


## O bicho deu um tranco: terra debaixo das patas.
static func tranco(raiz: Node, pos: Vector3, forca: float = 1.4) -> void:
	terra(raiz, pos, forca)


## Domado: o laço fecha, o chão acende e a estrela sobe na cor dele.
static func domou(raiz: Node, pos: Vector3, especie: String, raio: float = 1.3) -> void:
	if not Agua.perto(raiz, pos):
		return
	var cor := cor_de(especie)
	var pal := C.paleta(cor)
	var ouro := C.paleta(OURO)
	var v: Array = []
	for i in 3:
		v.append(_volta(raio * (1.25 - 0.12 * i), TAU * i / 3.0, 0.45 + 0.4 * i))
	K.linhas(raiz, pos, v, ouro, {"largo": 0.075, "risca": 0.42, "segura": 0.08, "some": 0.32, "rabo": 0.9, "fecha": raio * 0.75, "gira": 0.6, "intervalo": 0.06})
	M.clarao(raiz, pos, raio * 0.65, pal, {"luz": 0.0, "tinge": 0.7, "dura": 0.45, "atraso": 0.42})
	K.aro(raiz, Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.14, 0)), raio * 0.4, raio * 1.7, pal, {"largura": raio * 0.3, "some": 0.42, "pontas": "agulha", "atraso": 0.44})
	var no := C.temporario(raiz, pos, "Domou", 2.6)
	K.estrela(no, Vector3(0, raio * 1.1, 0), raio * 0.8, pal, {"dura": 0.3, "abre": 0.05, "atraso": 0.44})
	fagulhas(no, cor, raio * 0.6, 20, 2.1, 0.44)


## Como K.helice, com o dobro de pontos: estas fitas são largas e passam perto da câmera, e a dobra aparecia.
static func _helice(r0: float, r1: float, altura: float, voltas: float, a0: float = 0.0, y0: float = 0.05) -> Array:
	var r: Array = []
	var n := int(ceilf(absf(voltas) * 34.0)) + 2
	for i in n + 1:
		var k := float(i) / n
		var a := a0 + voltas * TAU * k
		r.append(Vector3(sin(a) * lerpf(r0, r1, k), y0 + altura * k, cos(a) * lerpf(r0, r1, k)))
	return r


## Um laço em roda (pontos para K.linhas), na altura `y`.
static func _volta(raio: float, a0: float = 0.0, y: float = 0.0) -> Array:
	var r: Array = []
	for i in 41:
		var a := a0 + TAU * i / 40.0
		r.append(Vector3(cos(a) * raio, y + 0.05 * raio * sin(a * 2.0), sin(a) * raio))
	return r


## O Fiapo assusta a Névoa: um anel claro e fino varre o campo em que os inimigos ficam lentos.
static func fiapo(raiz: Node, pos: Vector3, raio: float = 6.0) -> void:
	if not Agua.perto(raiz, pos):
		return
	var pal := C.paleta(CORES["fiapo"])
	K.aro(raiz, Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.25, 0)), 0.6, raio, pal, {"largura": 0.8, "some": 0.5, "segura": 0.12, "pontas": "onda"})
	M.poeira(raiz, pos, 1.6, pal, {"qtd": 18, "tam": 2.6, "de": 1.0, "anda": raio * 0.5, "sobe": 0.35, "dura": 1.0, "alfa": 0.17, "cor": Color(0.7, 0.82, 0.9), "calor": 0.25})
	var no := C.temporario(raiz, pos, "Fiapo", 1.4)
	fagulhas(no, CORES["fiapo"], 0.5, 9, 1.4)


# ---------------------------------------------------------------- mascote ganho

static func mascote(raiz: Node, pos: Vector3, cor: Color) -> void:
	if not C.ok(raiz):
		return
	var pal := C.paleta(cor)
	var no := C.temporario(raiz, pos, "MascoteGanho", 2.6)
	var orbe: Node3D = OrbeVfx.criar(no, "lume", {"cor": cor, "chao": false, "miolo": false, "escala": 1.3})
	orbe.nascer()
	K.junta(no, Vector3(0, 0.4, 0), 1.5, 0.42, pal, {"qtd": 14, "bola": false})
	C.depois(no, 0.46, func() -> void:
		if is_instance_valid(orbe):
			orbe.queue_free()
		K.estrela(no, Vector3(0, 0.4, 0), 1.15, pal, {"dura": 0.3, "abre": 0.05})
		K.aro(raiz, Transform3D(Basis(Vector3.RIGHT, 0.3), pos + Vector3(0, 0.4, 0)), 0.4, 1.9, pal, {"largura": 0.42, "some": 0.45, "pontas": "agulha"})
		var chuva: CPUParticles3D = OrbeVfx._centelhas(cor, C.n(22), Vector3.UP)
		chuva.position = Vector3(0, 0.4, 0)
		chuva.lifetime = 0.95
		chuva.initial_velocity_max = 5.2
		chuva.gravity = Vector3(0, -3.5, 0)
		no.add_child(chuva)
		var outra: CPUParticles3D = OrbeVfx._centelhas(OURO, C.n(9), Vector3.UP)
		outra.position = Vector3(0, 0.4, 0)
		outra.initial_velocity_max = 4.2
		no.add_child(outra))


## O que se solta de um mascote (0,4 a 1 m de corpo) e fica no ar por onde ele passa: miúdo e ralo. tipo: "geada", "fio",
## "luzes", "brasas" ou "sombra". Quem chama põe na cena, na altura do meio do corpo.
static func rastro(tipo: String, cor: Color) -> CPUParticles3D:
	var p: CPUParticles3D
	if tipo == "sombra":
		p = Inimigos.nevoa_do_corpo(Color(0.1, 0.08, 0.16), 0.22, 0.5, C.n(12), 0.5, 0.1)
		p.add_to_group("particulas_fixas")
		return p
	p = CPUParticles3D.new()
	p.name = "Rastro"
	p.lifetime_randomness = 0.3
	p.randomness = 0.5
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.42
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.22
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	p.color = cor.srgb_to_linear()  # os shaders de partícula leem a cor como luz
	p.color_ramp = C.rampa(1.0, true)
	match tipo:
		"geada":
			p.amount = C.n(9)
			p.lifetime = 2.2
			p.gravity = Vector3(0, -0.12, 0)
			p.mesh = _quadro("geada", Vector2(0.11, 0.11), "res://scripts/floco_ar.gdshader", {"cor": Color(0.8, 0.93, 1.0)})
		"fio":
			p.amount = C.n(6)
			p.lifetime = 2.2
			p.gravity = Vector3(0, 0.05, 0)
			p.mesh = _quadro("fio", Vector2(1.0, 1.0), "res://scripts/vfx/seda.gdshader", {}, 10)
		"luzes":
			p.amount = C.n(8)
			p.lifetime = 2.6
			p.gravity = Vector3(0, 0.05, 0)
			p.mesh = _quadro("luzes", Vector2(0.24, 0.24), "res://scripts/vagalume_ar.gdshader", {"passeio": 0.16, "varia": 0.0})
		_:
			p.amount = C.n(8)
			p.lifetime = 1.5
			p.gravity = Vector3(0, 0.4, 0)
			p.tangential_accel_min = -0.5
			p.tangential_accel_max = 0.7
			p.particle_flag_align_y = true
			p.mesh = Fx.malha_brasa()
			p.scale_amount_min = 0.35
			p.scale_amount_max = 0.7
			p.scale_amount_curve = Fx._curva_brasa
			p.color = Color.WHITE  # branca = fogo
			p.color_ramp = Fx._rampa_brasa
	p.preprocess = p.lifetime
	p.add_to_group("particulas_fixas")
	p.emitting = false  # liga no fim do quadro, com quem o carrega já no lugar
	p.ready.connect(func() -> void: p.set_deferred("emitting", true), CONNECT_ONE_SHOT)
	return p


static func _quadro(nome: String, lado: Vector2, shader: String, usa: Dictionary, partes: int = 0) -> QuadMesh:
	var k := "rastro|" + nome
	if not _cache.has(k):
		var m := ShaderMaterial.new()
		m.shader = load(shader)
		m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
		for u in usa:
			m.set_shader_parameter(u, usa[u])
		var q := QuadMesh.new()
		q.size = lado
		q.subdivide_depth = partes
		q.material = m
		_cache[k] = q
	return _cache[k]


## Para o mostruário (tests/palco_mundo.tscn).
static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	match nome:
		"terra":
			terra(raiz, pos, 1.0, Vector3(1, 0, 0))
		"cava":
			cava(raiz, pos, Vector3(1, 0, 0.3))
		"folhas":
			folhas(raiz, pos + Vector3(0, 1.1, 0), 8)
		"penas":
			penas(raiz, pos + Vector3(0, 0.7, 0), 9)
		"montaria":
			montaria_chega(raiz, pos, "draco")
		"montaria_vai":
			montaria_vai(raiz, pos, "corcel")
		"nevoa_leva":
			nevoa_leva(raiz, pos)
		"acalma":
			acalma(raiz, pos + Vector3(0, 1.3, 0))
		"tranco":
			tranco(raiz, pos)
		"domou":
			domou(raiz, pos, "brasalisco")
		"fiapo":
			fiapo(raiz, pos)
		"mascote":
			mascote(raiz, pos + Vector3(0, 1.2, 0), Color(0.55, 0.4, 1.0))
		"passo_neve", "passo_sal", "passo_cinza", "passo_terra", "passo_colosso":
			var R = load("res://scripts/rastros.gd")
			var chao := {"neve": 0, "sal": 1, "cinza": 3, "terra": 5, "colosso": 3}
			var no := C.temporario(raiz, pos, "Passos", 2.6)
			var par := [R.emissor(false), R.emissor(true)]
			for p in par:
				no.add_child(p)
			var tw := no.create_tween()
			for i in (1 if nome == "passo_colosso" else 3):
				tw.tween_callback(func(): R.dispara(par[0], par[1], chao[nome.trim_prefix("passo_")], pos + Vector3(0.6 * i - 0.6, 0, 0), Vector3(1, 0, 0),
						5.0 if nome == "passo_colosso" else 1.0, 1.0))
				tw.tween_interval(0.42)
		"rastro_geada", "rastro_fio", "rastro_luzes", "rastro_brasas", "rastro_sombra":
			var tipo := nome.trim_prefix("rastro_")
			var dono: String = {"geada": "carapacu", "fio": "tecelao", "luzes": "arauto", "brasas": "eco", "sombra": "silencio"}[tipo]
			var no := Node3D.new()
			no.set_meta("cenario", true)
			raiz.add_child(no)
			no.global_position = pos
			load("res://scripts/inimigo_tripo.gd").criar(no, "masc_" + dono, 1.0, 0.3)
			var p := rastro(tipo, load("res://scripts/mascotes.gd").MASCOTES[dono]["brilho"])
			p.position = Vector3(0, 0.45, 0)
			no.add_child(p)
		"chamine_ruina":
			var casa := Node3D.new()
			casa.set_meta("cenario", true)
			raiz.add_child(casa)
			casa.global_position = pos
			load("res://scripts/inimigo_tripo.gd").criar(casa, "masc_ruina", 1.0, 0.3)
