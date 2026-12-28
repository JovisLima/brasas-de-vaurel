## Recompensas e exploração no estilo dos portais, das orbes e dos golpes: subir de nível, abrir baú, pegar artefato,
## fechar missão, resgatar, acender, curar, cair e levantar. SÓ VISUAL: roda em cada máquina, onde o jogo já mostrava
## alguma coisa; não mexe em vida, em prêmio nem na rede. Todas começam por `raiz` (o main ou um nó dentro dele); quem
## recebe `quem` anda junto com ele.
## Cada momento tem a sua peça principal e nenhum outro a repete: é assim que se reconhece de longe o que aconteceu.
##   nível fitas em espiral e letras no chão · habilidade fios que entram no peito · baú leque de luz e orbes que saltam ·
##   artefato a peça sobe na bolha e estoura · missão selo que se fecha · resgate névoa empurrada e sol no chão ·
##   pira chama que sobe e onda morna · cura três fios em hélice · levantar roda do chão ao peito · lendária facho com fio
extends RefCounted

const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const G = preload("res://scripts/vfx_golpes.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")
const Tripo = preload("res://scripts/tripo.gd")

const CIMA := Vector3.UP
const OURO := {"nucleo": Color(1.0, 0.96, 0.84), "energia": Color(1.0, 0.64, 0.18), "borda": Color(0.34, 0.15, 0.04), "fumaca": Color(0.5, 0.42, 0.32),
	"acento": Color(1.0, 0.86, 0.5), "queimado": Color(0.09, 0.05, 0.02), "materia": "bronze"}
const LODO := {"nucleo": Color(0.56, 0.6, 0.34), "energia": Color(0.25, 0.26, 0.13), "borda": Color(0.1, 0.1, 0.055), "cor_a": Color(0.18, 0.18, 0.125),
	"cor_b": Color(0.39, 0.39, 0.255), "cor_c": Color(0.63, 0.66, 0.42)}
const BRASA := {"nucleo": Color(1.0, 0.93, 0.7), "energia": Color(1.0, 0.46, 0.1), "borda": Color(0.36, 0.09, 0.03), "fumaca": Color(0.4, 0.33, 0.29),
	"acento": Color(1.0, 0.78, 0.32), "queimado": Color(0.08, 0.04, 0.02), "materia": "magma"}
const VIDA := {"nucleo": Color(1.0, 1.0, 0.88), "energia": Color(0.3, 0.86, 0.68), "borda": Color(0.03, 0.24, 0.2), "fumaca": Color(0.66, 0.82, 0.76),
	"acento": Color(1.0, 0.82, 0.42), "queimado": Color(0.03, 0.1, 0.08), "materia": "agua"}
## A névoa do mapa: o que ela leva e o que se tira dela.
const NEVOA := {"nucleo": Color(0.9, 0.92, 1.0), "energia": Color(0.56, 0.52, 0.78), "borda": Color(0.13, 0.11, 0.22), "fumaca": Color(0.55, 0.54, 0.62),
	"acento": Color(0.78, 0.7, 1.0), "queimado": Color(0.05, 0.04, 0.08), "materia": "sombra"}
const SAL := {"nucleo": Color(1.0, 1.0, 1.0), "energia": Color(0.78, 0.86, 0.95), "borda": Color(0.24, 0.29, 0.4), "fumaca": Color(0.8, 0.82, 0.84),
	"acento": Color(1.0, 0.95, 0.84), "queimado": Color(0.12, 0.13, 0.17), "materia": "gelo"}
## A matéria de cada artefato (as lascas que voam quando ele estoura).
const MATERIA := {"sino": "bronze", "bosque": "sombra", "cinzas": "magma", "gelo": "gelo", "charco": "lodo"}
const LISO := {"liso": 1.0, "pontas": "onda"}
static var _mats := {}


static func _pode(raiz) -> bool:
	return C.ok(raiz) and G.visivel()


## Paleta de uma cor do jogo: as cores das terras e das raridades são claras demais para luz pintada.
static func pal(cor: Color, materia: String = "pedra") -> Dictionary:
	var v := PortalVfx.viva(cor)
	var clara := PortalVfx.clara(v)
	return {"nucleo": clara.lerp(Color.WHITE, 0.4), "energia": v, "borda": PortalVfx.media(v, 0.27), "fumaca": v.lerp(Color(0.5, 0.48, 0.46), 0.72),
			"acento": clara, "queimado": PortalVfx.media(v, 0.08), "materia": materia}


static func _deitado(pos: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos)


## Plano de frente para a câmera: Y olha para ela e -Z é para cima (os desenhos em XZ ficam em pé na tela).
static func _de_frente(raiz: Node, pos: Vector3) -> Transform3D:
	var cam := raiz.get_viewport().get_camera_3d()
	if cam == null:
		return Transform3D(Basis(Vector3.RIGHT, PI / 2.0), pos)
	var b := cam.global_basis
	return Transform3D(Basis(b.x, b.z, -b.y), pos)


## Giro em Y que vira um plano em pé de frente para a câmera, sem o deitar.
static func _para_camera(raiz: Node, pos: Vector3) -> float:
	var cam := raiz.get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	var d := cam.global_position - pos
	return atan2(d.x, d.z)


static func _roda(r: float, y: float = 0.0, de: float = 0.0, ate: float = TAU) -> Array:
	var p: Array = []
	var n := maxi(6, int(ceilf(absf(ate - de) / TAU * 40.0)))
	for i in n + 1:
		var a := lerpf(de, ate, float(i) / n)
		p.append(Vector3(sin(a) * r, y, cos(a) * r))
	return p


## Sino riscado no plano XZ, com `t` m de altura.
static func _sino(t: float) -> Array:
	var meio := [Vector2(0.5, 0.36), Vector2(0.41, 0.25), Vector2(0.34, 0.06), Vector2(0.31, -0.13), Vector2(0.24, -0.31), Vector2(0.12, -0.42), Vector2(0.0, -0.45)]
	var casco: Array = []
	for v in meio:
		casco.append(Vector3(-v.x, 0, v.y) * t)
	for j in range(meio.size() - 2, -1, -1):
		casco.append(Vector3(meio[j].x, 0, meio[j].y) * t)
	var badalo: Array = []
	for j in 9:
		var a := TAU * j / 8.0
		badalo.append(Vector3(sin(a) * 0.075, 0, 0.47 + cos(a) * 0.075) * t)
	return [casco, [Vector3(-0.58, 0, 0.37) * t, Vector3(0.58, 0, 0.37) * t], badalo]


## O pó do lugar: a cor do chão puxada para a terra seca, para se ler em cima dele.
static func _terra(raiz: Node, pos: Vector3) -> Color:
	return M.cor_chao(raiz, pos).lerp(Color(0.95, 0.85, 0.68), 0.7)


## Luz no corpo de quem recebeu, que entra depressa e sai devagar.
static func _aura(quem: Node, nome: String, p: Dictionary, dura: float, forca: float) -> void:
	var no: Node = quem.get("visual") if quem.get("visual") is Node else quem
	if not C.ok(no) or C.baixa():
		return
	var velha := no.get_node_or_null("Aura_" + nome)
	if velha is K.Luz:
		velha.name = "Aura_%s_fim" % nome
		(velha as K.Luz).apagar()
	var l := K.acesa(no, p, {"junto": true, "veios": 0.35, "beira": 2.4, "brilho": 1.2})
	if l == null:
		return
	l.name = "Aura_" + nome
	l.forca(0.0)
	var tw := l.create_tween()
	tw.tween_method(l.forca, 0.0, 1.0, 0.12)
	tw.tween_method(l.forca, 1.0, forca, 0.45)
	tw.tween_interval(maxf(0.05, dura - 1.0))
	tw.tween_method(l.forca, forca, 0.0, 0.43)
	tw.tween_callback(l.apagar)


## Fagulhas de quatro pontas, as mesmas dos portais e das orbes. op: "vida" (0,9 s), "vel" (2,4 m/s), "sobe" (m/s²: positivo sobe),
## "raio" (0,3 m de onde saem), "alto" (m: espalha também para cima), "leque" (graus em volta de `dir`), "dir", "tam" (0,6),
## "aos_poucos" (true: saem ao longo da vida), "freio", "atraso", "para" (m/s² na direção de um ponto: Vector3).
static func fagulhas(raiz: Node, pos: Vector3, cor: Color, qtd: int, op: Dictionary = {}) -> void:
	if not _pode(raiz):
		return
	var atraso := float(op.get("atraso", 0.0))
	if atraso > 0.0:
		var solto := raiz as Node3D
		var fora := pos - solto.global_position if solto != null else pos
		var depois := op.duplicate()
		depois.erase("atraso")
		C.depois(raiz, atraso, func(): fagulhas(raiz, (solto.global_position if solto != null else Vector3.ZERO) + fora, cor, qtd, depois))
		return
	var n: int = C.n(qtd)
	var viva := PortalVfx.viva(cor) if cor.s > 0.25 else cor
	var clara := PortalVfx.clara(viva) if cor.s > 0.25 else cor.lerp(Color.WHITE, 0.6)
	var vida := float(op.get("vida", 0.9))
	var vel := float(op.get("vel", 2.4))
	var raio := float(op.get("raio", 0.3))
	var alto := float(op.get("alto", raio))
	var tam := float(op.get("tam", 0.6))
	var f := CPUParticles3D.new()
	f.name = "FagulhasFesta"
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 1.3)
	f.mesh = q
	f.material_override = PortalVfx.material_fagulha()
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.amount = n
	f.lifetime = vida
	f.one_shot = true
	f.explosiveness = 0.25 if op.get("aos_poucos", false) else 0.92
	f.lifetime_randomness = 0.35
	f.local_coords = false
	f.particle_flag_align_y = true
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	f.emission_box_extents = Vector3(raio, alto, raio)
	f.direction = op.get("dir", CIMA)
	f.spread = float(op.get("leque", 65.0))
	f.gravity = Vector3(0, float(op.get("sobe", -5.0)), 0) + (op.get("para", Vector3.ZERO) as Vector3)
	f.initial_velocity_min = vel * 0.45
	f.initial_velocity_max = vel
	f.damping_min = float(op.get("freio", 1.0))
	f.damping_max = f.damping_min * 2.0
	f.scale_amount_min = tam * 0.45
	f.scale_amount_max = tam
	var cv := Curve.new()
	cv.add_point(Vector2(0.0, 0.3))
	cv.add_point(Vector2(0.12, 1.0))
	cv.add_point(Vector2(1.0, 0.0))
	f.scale_amount_curve = cv
	var g := Gradient.new()
	g.set_color(0, clara)
	g.set_color(1, Color(viva, 0.0))
	g.add_point(0.45, viva)
	f.color_ramp = g
	raiz.add_child(f)
	f.global_position = pos
	f.emitting = true
	var tw := f.create_tween()
	tw.tween_interval(vida * 2.0 + 0.2)
	tw.tween_callback(f.queue_free)


# ---------------------------------------------------------------- quem sobe, quem aprende

## Subiu de nível: a luz se junta no peito, as letras do sino acendem em roda no chão e duas fitas de âmbar sobem em
## espiral em volta dele.
static func nivel(raiz: Node, quem: Node3D) -> void:
	if not _pode(quem):
		return
	var o := quem.global_position
	K.junta(quem, CIMA * 1.2, 1.7, 0.32, OURO, {"qtd": 14, "largo": 0.04})
	var fatias := 1 if C.baixa() else 6
	for i in fatias:
		var a := TAU * i / fatias
		M.friso(raiz, o, 3.3, OURO, {"vel": 9.0, "dura": 1.15, "meio_ang": PI / fatias, "rumo": Vector3(sin(a), 0, cos(a)), "atraso": 0.07 * i,
				"letra": 0.5, "faixas": Vector3(0.62, 0.9, 1.2), "frente": 0.0})
	K.circulo(raiz, o, 1.75, "sino", OURO, {"partes": 8, "abre": 0.4, "segura": 0.65, "some": 0.55, "gira": 0.08, "enche": 0.1, "traco": 0.035})
	M.clarao(raiz, o, 3.4, OURO, {"dura": 1.4, "tinge": 0.85, "escurece": 0.3, "brilho": 0.3, "luz": 1.8, "atraso": 0.26})
	M.coluna(quem, o, 0.8, 4.4, OURO, {"dura": 1.1, "corpo": 0.2, "afina": 0.3, "brilho": 0.3, "atraso": 0.28})
	var fita := {"fita": 1.0, "largo": 0.26, "risca": 1.25, "rabo": 0.75, "segura": 0.0, "some": 0.3, "gira": 0.22, "afina": 0.5, "corpo": 1.0}
	K.linhas(quem, o, [K.helice(1.3, 0.3, 3.6, 1.75), K.helice(1.3, 0.3, 3.6, 1.75, PI)], OURO, M._com(fita, {"atraso": 0.2}))
	K.linhas(quem, o, [K.helice(0.8, 0.95, 3.0, 2.3, PI * 0.5)], OURO, {"largo": 0.035, "risca": 1.1, "rabo": 0.8, "segura": 0.0, "some": 0.4, "gira": 0.35, "atraso": 0.3})
	K.aro(raiz, _deitado(o + CIMA * 0.15), 0.5, 3.1, OURO, {"pontas": "agulha", "dentes": 2.0, "largura": 0.7, "fundo": 0.45, "some": 0.45, "atraso": 0.28})
	K.estrela(quem, CIMA * 1.25, 1.35, OURO, {"dura": 0.4, "atraso": 0.27})
	K.estrela(quem, CIMA * 3.6, 0.8, OURO, {"dura": 0.5, "atraso": 0.92})
	fagulhas(quem, o + CIMA * 0.5, OURO["energia"], 26, {"vida": 1.7, "vel": 1.0, "sobe": 0.9, "raio": 0.9, "alto": 0.4, "leque": 25.0, "aos_poucos": true,
			"freio": 0.2, "tam": 0.55, "atraso": 0.25})
	_aura(quem, "nivel", OURO, 1.7, 0.4)


## Aprendeu uma habilidade: fios da cor do galho saem do chão, entram no peito e lá acende uma estrela.
static func aprende(raiz: Node, quem: Node3D, cor: Color) -> void:
	if not _pode(quem):
		return
	var o := quem.global_position
	var p := pal(cor)
	var fios: Array = []
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var fio: Array = []
		for j in 17:
			var k := j / 16.0
			var r := lerpf(2.1, 0.1, pow(k, 0.85))
			var b := a + k * 2.4
			fio.append(Vector3(sin(b) * r, 0.08 + 1.15 * k * k * (3.0 - 2.0 * k) + sin(k * PI) * 0.45, cos(b) * r))
		fios.append(fio)
	K.linhas(quem, o, fios, p, {"largo": 0.075, "risca": 0.8, "rabo": 0.8, "segura": 0.0, "some": 0.15, "intervalo": 0.03, "afina": 0.45})
	M.clarao(raiz, o, 2.4, p, {"dura": 1.2, "tinge": 0.85, "escurece": 0.3, "brilho": 0.35, "luz": 1.6, "atraso": 0.1})
	K.estrela(quem, CIMA * 1.25, 1.2, p, {"dura": 0.45, "atraso": 0.6})
	K.linhas(quem, o + CIMA * 1.25, [_roda(0.5)], p, {"largo": 0.06, "risca": 0.12, "segura": 0.1, "some": 0.45, "fecha": -1.1, "afina": 0.0, "atraso": 0.6})
	fagulhas(quem, o + CIMA * 1.2, cor, 14, {"vida": 1.1, "vel": 2.2, "sobe": 0.8, "tam": 0.55, "leque": 180.0, "atraso": 0.6})
	_aura(quem, "aprende", p, 1.4, 0.35)


## Alguém da vila ficou melhor (vigia que subiu de posto): três divisas de luz que sobem uma atrás da outra.
static func treino(raiz: Node, quem: Node3D, cor: Color = Color(1.0, 0.76, 0.36)) -> void:
	if not _pode(quem):
		return
	var o := quem.global_position
	var p := pal(cor, "bronze")
	var divisas: Array = []
	for i in 3:
		var z := 0.42 - 0.3 * i
		divisas.append([Vector3(-0.5, 0, z + 0.24), Vector3(-0.25, 0, z + 0.1), Vector3(0, 0, z - 0.06), Vector3(0.25, 0, z + 0.1), Vector3(0.5, 0, z + 0.24)])
	var onde := _de_frente(raiz, o + CIMA * 2.35)
	K.linhas(quem, onde, divisas, p, {"largo": 0.07, "risca": 0.16, "segura": 0.55, "some": 0.4, "intervalo": 0.13, "afina": 0.12})
	K.linhas(quem, o, [_roda(0.75, 0.08)], p, {"largo": 0.05, "risca": 0.2, "segura": 0.05, "some": 0.5, "sobe": 1.6, "fecha": 0.25, "afina": 0.0})
	K.estrela(quem, CIMA * 1.2, 0.95, p, {"dura": 0.35, "atraso": 0.3})
	fagulhas(quem, o + CIMA * 0.6, cor, 12, {"vida": 1.1, "vel": 1.3, "sobe": 1.4, "raio": 0.5, "leque": 30.0, "tam": 0.5, "atraso": 0.1})


# ---------------------------------------------------------------- baús e achados

## Baú aberto: a luz sai pela fresta, abre em leque e as orbes do que havia dentro saltam e vão para quem abriu.
## op: "cor" (dourada), "tipos" (materiais, até 5), "quem" (Node3D), "alto" (0,55 m: a fresta).
static func bau(raiz: Node, pos: Vector3, op: Dictionary = {}) -> void:
	if not _pode(raiz):
		return
	var cor: Color = op.get("cor", Color(1.0, 0.72, 0.3))
	var p := pal(cor, "bronze")
	var fresta := pos + CIMA * float(op.get("alto", 0.55))
	# a fresta: um risco deitado de luz, que vira leque
	K.estrela(raiz, Vector3.ZERO, 1.35, p, {"dura": 0.3, "comprida": 1.9}).global_position = fresta
	var luz := M._com(p, {"borda": p["energia"]})  # luz pura: sem o contorno escuro, que viraria cabelo
	M.petalas(raiz, fresta, 1.05, 2.3, luz, {"pontas": "onda", "petalas": 1.0, "boca": 0.4, "curva": 1.15, "sobe": 1.0, "dura": 0.8, "corpo": 0.16,
			"brilho": 0.75, "liso": 1.0, "riscos": Vector2(4.0, 0.12), "corre": 0.5, "dupla": false, "atraso": 0.06})
	var raios: Array = []
	for i in 7:
		var a := lerpf(-1.05, 1.05, (i + randf_range(-0.25, 0.25)) / 6.0)
		var ate := Vector3(sin(a), cos(a), 0.0) * randf_range(1.5, 2.5) * (1.0 - 0.25 * absf(a))
		raios.append([ate * 0.16, ate * 0.6, ate])
	K.linhas(raiz, Transform3D(Basis(CIMA, _para_camera(raiz, fresta)), fresta), raios, luz, {"largo": 0.075, "risca": 0.16, "segura": 0.12, "some": 0.4, "afina": 0.8, "intervalo": 0.018, "atraso": 0.07})
	M.clarao(raiz, pos, 2.3, p, {"dura": 0.8, "tinge": 0.8, "escurece": 0.2, "brilho": 0.6, "luz": 1.8, "atraso": 0.06})
	M.poeira(raiz, pos, 0.9, G.com_chao(p, raiz, pos), {"qtd": 9, "tam": 0.55, "anda": 0.9, "sobe": 0.35, "dura": 0.8, "alfa": 0.45, "calor": 0.25})
	fagulhas(raiz, fresta, cor, 20, {"vida": 0.95, "vel": 4.6, "sobe": -6.5, "leque": 48.0, "tam": 0.6, "atraso": 0.07})
	var tipos: Array = op.get("tipos", [])
	var quem: Node3D = op.get("quem") if op.get("quem") is Node3D else null
	for i in mini(tipos.size(), 3 if C.baixa() else 5):
		_salta(raiz, fresta, String(tipos[i]), TAU * i / maxi(tipos.size(), 1) + 0.6, 0.1 + 0.07 * i, quem)


## Uma orbe pula de `de`, quica no chão, espera um instante e corre para `quem` (sem ninguém, estoura ali).
static func _salta(raiz: Node, de: Vector3, tipo: String, rumo: float, atraso: float, quem: Node3D) -> void:
	C.depois(raiz, atraso, func():
		var o := OrbeVfx.criar(raiz, tipo, {"escala": 0.62, "chao": false})
		var cai := de + Vector3(sin(rumo) * 1.15, 0.0, absf(cos(rumo)) * 0.95 + 0.15)
		cai.y = de.y - 0.55
		cai.y = M._no_chao(Efeitos._terreno(raiz), cai).y + 0.28
		o.global_position = de
		var antes := [0.0]
		var tw := o.create_tween()
		tw.tween_method(func(k: float):
			var q := de.lerp(cai, k)
			q.y += (1.25 * 4.0 * k * (1.0 - k)) if k < 0.72 else (1.25 * 4.0 * 0.72 * 0.28 * (1.0 - (k - 0.72) / 0.28))
			o.global_position = q
			o.andou(maxf((k - antes[0]) * 0.5, 0.001))
			antes[0] = k, 0.0, 1.0, 0.5)
		tw.tween_interval(0.1)
		tw.tween_callback(func(): antes[0] = 0.0)
		tw.tween_method(func(k: float):
			var fim: Vector3 = quem.global_position + CIMA * 1.0 if is_instance_valid(quem) and quem.is_inside_tree() else cai + CIMA * 0.6
			o.global_position = cai.lerp(fim, k * k)
			o.andou(maxf((k - antes[0]) * 0.26, 0.001))
			antes[0] = k, 0.0, 1.0, 0.26)
		tw.tween_callback(func():
			OrbeVfx.estourar(raiz, o.global_position, tipo, 0.62, quem if is_instance_valid(quem) else null)
			o.queue_free()))


## Peça de artefato na mão: ela sobe dentro da bolha, com dois fios em volta, e estoura na cor da terra.
## `id`: a terra (ARTEFATOS de exploracao.gd); `pos`: o chão onde ela estava.
static func artefato(raiz: Node, pos: Vector3, cor: Color, id: String = "") -> void:
	if not _pode(raiz):
		return
	var p := pal(cor, MATERIA.get(id, "pedra"))
	var de := pos + CIMA * 1.4
	var alto := 1.75
	var no := C.temporario(raiz, de, "ArtefatoSobe", 0.62)
	OrbeVfx.criar(no, "" if id != "" else "lume", {"cor": cor, "pos": Vector3.ZERO, "escala": 1.7, "chao": false, "miolo": id == ""})
	if id != "":
		var lasca := Tripo.peca(no, "art_peca_" + id, 0.45, Vector3(0, -0.22, 0), 0.6)
		lasca.create_tween().tween_property(lasca, "rotation:y", TAU * 1.25, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var tw := no.create_tween()
	tw.tween_property(no, "global_position:y", de.y - 0.18, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(no, "global_position:y", de.y + alto, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	K.linhas(raiz, pos, [K.helice(1.0, 0.42, 1.4 + alto, 1.25), K.helice(1.0, 0.42, 1.4 + alto, 1.25, PI)], p,
			{"largo": 0.055, "risca": 0.52, "rabo": 0.7, "segura": 0.0, "some": 0.3, "afina": 0.35, "gira": 0.25})
	M.clarao(raiz, pos, 2.6, p, {"dura": 1.2, "tinge": 0.85, "escurece": 0.25, "brilho": 0.6, "luz": 2.0})
	# estoura
	var topo := de + CIMA * alto
	K.estrela(raiz, topo, 2.0, p, {"dura": 0.42, "atraso": 0.58})
	K.aro(raiz, _deitado(topo), 0.35, 2.9, p, {"pontas": "lasca", "dentes": 2.0, "largura": 0.75, "fundo": 0.5, "some": 0.5, "atraso": 0.6})
	K.linhas(raiz, topo, [_roda(0.9)], p, {"largo": 0.04, "risca": 0.1, "segura": 0.1, "some": 0.5, "fecha": -2.4, "afina": 0.0, "atraso": 0.6})
	C.depois(raiz, 0.58, func(): M.estilhacos(raiz, topo, 0.35, p, {"qtd": 9, "tam": 0.13, "vel": 4.2, "alto": 0.5, "vida": 1.3, "forma": "cristal" if id == "gelo" else "lasca"}))
	fagulhas(raiz, topo, cor, 24, {"vida": 1.3, "vel": 3.6, "sobe": -1.6, "leque": 180.0, "freio": 1.8, "tam": 0.75, "atraso": 0.58})


## Peça encaixada no Portal do Guardião: o fio sai de quem está na frente, entra no arco e um aro corre pela pedra.
static func encaixe(raiz: Node, de: Vector3, ate: Vector3, cor: Color) -> void:
	if not _pode(raiz):
		return
	var p := pal(cor)
	var lado := (ate - de).cross(CIMA).normalized()
	var fios: Array = []
	for i in 3:
		var fio: Array = []
		for j in 13:
			var k := j / 12.0
			fio.append((ate - de) * k + lado * sin(k * PI) * (i - 1.0) * 0.85 + CIMA * sin(k * PI) * (0.45 + 0.35 * (i % 2)))
		fios.append(fio)
	K.linhas(raiz, de, fios, p, {"largo": 0.06, "risca": 0.4, "rabo": 0.6, "segura": 0.0, "some": 0.25, "intervalo": 0.08, "afina": 0.4})
	var frente := _de_frente(raiz, ate)
	K.linhas(raiz, frente, [_roda(0.5), _roda(0.62, 0.0, 0.4, 2.2), _roda(0.62, 0.0, 3.5, 5.3)], p, {"largo": 0.045, "risca": 0.18, "segura": 0.3, "some": 0.45,
			"gira": 0.35, "fecha": -0.55, "afina": 0.05, "atraso": 0.42})
	K.estrela(raiz, Vector3.ZERO, 1.5, p, {"dura": 0.4, "atraso": 0.42}).global_position = ate
	fagulhas(raiz, ate, cor, 14, {"vida": 0.9, "vel": 3.0, "sobe": -2.5, "leque": 90.0, "atraso": 0.42})


## Fogo que fica `dura` s em `pos`: línguas soltas que nascem embaixo e se desfazem no alto.
static func _labareda(raiz: Node, pos: Vector3, raio: float, alto: float, dura: float) -> void:
	var no := C.temporario(raiz, pos, "Labareda", dura + 0.7)
	M.linguas(no, raio, alto, BRASA, {"qtd": 12, "tam": alto * 0.4, "dura": dura, "ritmo": 0.5, "corpo": 0.9, "brilho": 0.6})


## Pilar aceso: o fogo sobe pela pedra e uma onda morna sai do braseiro. `alto`: altura do braseiro.
static func pilar(raiz: Node, pos: Vector3, alto: float = 3.5) -> void:
	if not _pode(raiz):
		return
	var topo := pos + CIMA * alto
	K.linhas(raiz, pos, [K.helice(1.0, 0.55, alto, 1.4), K.helice(1.0, 0.55, alto, 1.4, PI)], BRASA, {"largo": 0.07, "risca": 0.42, "rabo": 0.5, "segura": 0.0,
			"some": 0.25, "afina": 0.4})
	C.depois(raiz, 0.36, func():
		M.petalas(raiz, topo, 0.7, 2.1, BRASA, {"pontas": "chama", "petalas": 1.0, "boca": 0.35, "curva": 1.6, "sobe": 1.0, "dura": 0.4, "corpo": 0.5, "liso": 1.0,
				"riscos": Vector2(3.0, 0.2), "dupla": false, "cor_borda": Color(0.8, 0.26, 0.05)})
		_labareda(raiz, topo, 0.5, 1.9, 1.2))
	K.estrela(raiz, topo + CIMA * 0.4, 1.5, BRASA, {"dura": 0.35, "atraso": 0.36})
	K.aro(raiz, _deitado(topo), 0.5, 3.6, BRASA, {"pontas": "chama", "largura": 0.9, "fundo": 0.6, "some": 0.5, "corpo": 0.6, "atraso": 0.38})
	M.clarao(raiz, pos, 4.2, BRASA, {"dura": 1.2, "tinge": 0.7, "escurece": 0.15, "brilho": 0.5, "luz": 2.5, "altura": alto, "atraso": 0.36})
	fagulhas(raiz, topo + CIMA * 0.3, BRASA["energia"], 22, {"vida": 1.4, "vel": 3.4, "sobe": -1.2, "leque": 55.0, "tam": 0.7, "atraso": 0.36})


## Lume das ruínas: uma volta de luz desce, fecha no pavio e acende.
static func lume(raiz: Node, pos: Vector3, cor: Color) -> void:
	if not _pode(raiz):
		return
	var p := pal(cor)
	var desce: Array = K.helice(0.1, 1.1, 1.5, 1.6, randf() * TAU, 0.0)
	desce.reverse()
	K.linhas(raiz, pos, [desce], p, {"largo": 0.05, "risca": 0.32, "rabo": 0.6, "segura": 0.0, "some": 0.2, "afina": 0.4})
	K.estrela(raiz, pos + CIMA * 0.1, 1.05, p, {"dura": 0.35, "atraso": 0.3})
	K.linhas(raiz, pos, [_roda(0.35)], p, {"largo": 0.04, "risca": 0.1, "segura": 0.05, "some": 0.45, "fecha": -1.2, "afina": 0.0, "atraso": 0.3})
	fagulhas(raiz, pos, cor, 11, {"vida": 1.0, "vel": 2.4, "sobe": -0.6, "leque": 60.0, "tam": 0.5, "atraso": 0.3})


## Relicário aberto: uma flor de luz lisa se abre devagar e a orbe do tesouro sobe do meio dela.
static func relicario(raiz: Node, pos: Vector3, cor: Color) -> void:
	if not _pode(raiz):
		return
	var p := pal(cor)
	var boca := pos + CIMA * 0.75
	M.petalas(raiz, boca, 1.7, 1.1, p, M._com(LISO, {"petalas": 1.0, "boca": 0.18, "curva": 2.0, "sobe": 0.6, "dura": 0.72, "abre": 0.24, "corpo": 0.6, "dupla": false, "cor_miolo": p["nucleo"]}))
	M.petalas(raiz, boca, 1.0, 1.7, p, M._com(LISO, {"petalas": 1.0, "boca": 0.18, "curva": 1.5, "sobe": 0.8, "dura": 0.66, "abre": 0.2, "corpo": 0.65, "torce": 0.6, "dupla": false,
			"cor_miolo": p["nucleo"], "atraso": 0.1}))
	var no := C.temporario(raiz, boca, "Tesouro", 1.25)
	var orbe := OrbeVfx.criar(no, "lume", {"cor": cor, "pos": Vector3.ZERO, "escala": 1.15, "chao": false})
	orbe.scale = Vector3.ONE * 0.05
	var tw := no.create_tween().set_parallel(true)
	tw.tween_property(orbe, "scale", Vector3.ONE * 1.15, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.18)
	tw.tween_property(no, "global_position:y", boca.y + 1.7, 1.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT).set_delay(0.15)
	M.clarao(raiz, pos, 3.0, p, {"dura": 1.5, "tinge": 0.85, "escurece": 0.25, "brilho": 0.6, "luz": 2.0})
	K.estrela(raiz, boca + CIMA * 1.7, 1.7, p, {"dura": 0.4, "atraso": 1.2})
	fagulhas(raiz, boca, cor, 22, {"vida": 1.5, "vel": 1.8, "sobe": 0.7, "raio": 0.5, "leque": 40.0, "aos_poucos": true, "tam": 0.6})
	fagulhas(raiz, boca + CIMA * 1.7, cor, 12, {"vida": 0.8, "vel": 3.4, "sobe": -2.0, "leque": 180.0, "atraso": 1.2})


## Arma lendária na mão: um facho fino da cor da raridade, com um fio que o sobe e a estrela no meio.
static func lendaria(raiz: Node, pos: Vector3, cor: Color) -> void:
	if not _pode(raiz):
		return
	var p := pal(cor, "bronze")
	M.coluna(raiz, pos, 0.42, 7.5, p, {"dura": 0.9, "corpo": 0.5, "afina": 0.65, "brilho": 0.5, "cor_miolo": p["acento"]})
	K.linhas(raiz, pos, [K.helice(0.6, 0.12, 6.4, 3.2)], p, {"largo": 0.05, "risca": 0.5, "rabo": 0.45, "segura": 0.0, "some": 0.3, "afina": 0.4})
	K.estrela(raiz, pos + CIMA * 1.1, 2.4, p, {"dura": 0.45, "comprida": 1.4})
	K.aro(raiz, _deitado(pos + CIMA * 0.2), 0.3, 3.2, p, {"pontas": "agulha", "dentes": 2.5, "largura": 1.0, "fundo": 0.7, "some": 0.45})
	M.clarao(raiz, pos, 3.4, p, {"dura": 0.9, "tinge": 0.8, "escurece": 0.25, "brilho": 0.65, "luz": 2.6})
	fagulhas(raiz, pos + CIMA * 1.0, cor, 24, {"vida": 1.2, "vel": 4.4, "sobe": -3.0, "leque": 80.0, "tam": 0.75})


## Facho que fica de pé em cima de um achado até alguém pegar: coluna fina, um fio que sobe por ela, estrela que respira e
## fagulhas lentas. Filho de `pai`, no chão dele.
static func facho(pai: Node3D, cor: Color, altura: float = 6.5) -> Node3D:
	if not _pode(pai):
		return null
	var p := pal(cor, "bronze")
	var no := Node3D.new()
	no.name = "FachoAchado"
	pai.add_child(no)
	var passo := func():
		var cam := no.get_viewport().get_camera_3d()
		var o := no.global_position
		if not no.is_visible_in_tree() or (cam != null and cam.global_position.distance_to(o) > 75.0):
			return
		M.coluna(no, o, 0.32, altura, p, {"dura": 3.4, "corpo": 0.34, "afina": 0.7, "brilho": 0.25, "cor_miolo": p["acento"]})
		M.clarao(no, o, 1.5, p, {"dura": 3.0, "tinge": 0.7, "escurece": 0.2, "brilho": 0.3, "luz": 0.0})
		K.linhas(no, o, [K.helice(0.55, 0.1, altura * 0.8, 2.6, randf() * TAU)], p, {"largo": 0.035, "risca": 1.9, "rabo": 0.35, "segura": 0.0, "some": 0.5, "afina": 0.5})
		K.estrela(no, CIMA * 1.0, 1.25, p, {"dura": 1.5, "abre": 0.6, "comprida": 1.3, "brilho": 0.7})
		fagulhas(no, o + CIMA * 0.4, cor, 7, {"vida": 2.0, "vel": 0.9, "sobe": 0.5, "raio": 0.45, "leque": 20.0, "aos_poucos": true, "tam": 0.5})
	passo.call()
	var tw := no.create_tween().set_loops()
	tw.tween_interval(2.0)
	tw.tween_callback(passo)
	return no


## Sinal de luz no ar, filho de `pai`, a `alto` m dele: divisas que descem ("é aqui") ou, em `perigo`, um ponto de exclamação que
## bate. Fica até ser apagado; acende e apaga pelo parâmetro de instância "nivel" (0 a 1). `tam`: altura do desenho (m).
static func sinal(pai: Node3D, alto: float, tam: float, cor: Color, perigo: bool = false) -> MeshInstance3D:
	var p := pal(cor, "bronze")
	var chave := "sinal|%s|%s" % [cor.to_html(), perigo]
	if not _mats.has(chave):
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/vfx/sinal.gdshader")
		m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
		m.set_shader_parameter("cor_miolo", p["nucleo"])
		m.set_shader_parameter("cor_luz", p["energia"])
		m.set_shader_parameter("cor_borda", p["borda"])
		m.set_shader_parameter("perigo", 1.0 if perigo else 0.0)
		m.set_shader_parameter("ritmo", 1.15 if perigo else 0.75)
		_mats[chave] = m
	var mi := MeshInstance3D.new()
	mi.name = "Sinal"
	mi.mesh = M._quadro()
	mi.material_override = _mats[chave]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -1.0, Vector3.ONE * 2.0)
	mi.sorting_offset = 1.0
	pai.add_child(mi)
	mi.scale = Vector3.ONE * tam
	mi.position = CIMA * alto
	return mi


## Marca de um jogador no chão, filha de `pai`, no pé dele, durante `dura` s: a luz cai do alto, risca o alvo no chão e deixa um
## sinal no ar, com uma onda que abre em volta. `perigo`: a onda tem pontas e bate mais depressa.
static func marca(pai: Node3D, cor: Color, perigo: bool, dura: float) -> void:
	if not _pode(pai):
		return
	var o := pai.global_position
	var p := pal(cor, "bronze")
	M.coluna(pai, o, 0.42, 5.5, p, {"dura": 0.55, "corpo": 0.55, "afina": 0.6, "brilho": 0.5})
	M.clarao(pai, o, 2.6, p, {"dura": 0.8, "tinge": 0.8, "escurece": 0.25, "brilho": 0.5, "luz": 1.4})
	K.estrela(pai, CIMA * 0.35, 1.5, p, {"dura": 0.35, "comprida": 1.5})
	K.circulo(pai, o, 1.45, "alvo" if perigo else "sol", p, {"partes": 6.0, "traco": 0.032, "abre": 0.3, "segura": maxf(0.2, dura - 0.9), "some": 0.5, "gira": 0.07})
	fagulhas(pai, o + CIMA * 0.3, cor, 12, {"vida": 1.0, "vel": 2.6, "sobe": -1.5, "leque": 70.0, "tam": 0.55})
	var s := sinal(pai, 2.35, 1.35, cor, perigo)
	s.set_instance_shader_parameter("nivel", 0.0)
	var tw := s.create_tween()
	tw.tween_method(func(v: float): s.set_instance_shader_parameter("nivel", v), 0.0, 1.0, 0.25).set_delay(0.1)
	tw.tween_interval(maxf(0.1, dura - 0.85))
	tw.tween_method(func(v: float): s.set_instance_shader_parameter("nivel", v), 1.0, 0.0, 0.4)
	var ondas := pai.create_tween().set_loops(maxi(1, int((dura - 0.6) / (0.87 if perigo else 1.33))))
	ondas.tween_callback(func():
		K.aro(pai, _deitado(o + CIMA * 0.16), 0.35, 2.5 if perigo else 2.1, p, {"pontas": "agulha" if perigo else "onda", "dentes": 3.0, "largura": 0.6,
				"fundo": 0.75 if perigo else 0.35, "some": 0.6, "corpo": 0.6, "brilho": 0.4}))
	ondas.tween_interval(0.87 if perigo else 1.33)


## Poça que fica no chão de um acampamento, filha de `pai` (`pos` local): brasa rachada, ou lodo que borbulha.
static func poca_viva(pai: Node3D, pos: Vector3, raio: float, lodo: bool = false) -> void:
	if not _pode(pai):
		return
	var m: ShaderMaterial
	if lodo:
		# o mesmo lodo da Mãe-Lodo (vfx/poca_lodo.gdshader), puxado para o verde do charco
		m = M._mat("poca_lodo", LODO, {})
		for k in ["cor_a", "cor_b", "cor_c"]:
			m.set_shader_parameter(k, LODO[k])
		m.set_shader_parameter("viva", 1.0)
		m.set_shader_parameter("bolhas", 0.75)
		m.set_shader_parameter("calor", 0.0)
	else:
		m = M._mat("poca_viva", {"nucleo": Color(1.0, 0.86, 0.5), "energia": Color(1.0, 0.36, 0.06), "borda": Color(0.4, 0.05, 0.01)}, {})
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0)
	var mi := M._peca(pai, "PocaViva", M._grade(Vector2(raio, raio)), m, pai.global_transform * pos, 0.0)
	mi.custom_aabb = AABB(Vector3(-raio, -3.0, -raio) * 1.5, Vector3(raio * 3.0, 9.0, raio * 3.0))
	mi.visibility_range_end = 120.0
	mi.sorting_offset = -3.0


# ---------------------------------------------------------------- missões, resgates e fogos

## Missão cumprida: três arcos giram, fecham num selo com o sino no meio e o selo se desfaz subindo. `pos`: o meio do selo.
static func missao(raiz: Node, pos: Vector3) -> void:
	if not _pode(raiz):
		return
	var onde := _de_frente(raiz, pos)
	var tras := Transform3D(onde.basis, pos - onde.basis.y * 0.12)
	var arcos: Array = []
	for i in 3:
		arcos.append(_roda(2.0, 0.0, TAU * i / 3.0, TAU * i / 3.0 + 1.6))
	K.linhas(raiz, onde, arcos, OURO, {"largo": 0.1, "risca": 0.14, "segura": 0.18, "some": 0.12, "fecha": 1.05, "gira": 0.9, "afina": 0.3})
	var selo := {"risca": 0.2, "segura": 0.7, "some": 0.45, "atraso": 0.36}
	# o vidro do selo, escuro, para o sino se ler de dia
	K.aro(raiz, tras, 0.55, 0.95, {"nucleo": OURO["energia"], "energia": Color(0.5, 0.26, 0.07), "borda": Color(0.2, 0.09, 0.03)},
			{"largura": 0.95, "pontas": "onda", "fundo": 0.0, "segura": 0.75, "some": 0.45, "corpo": 0.75, "brilho": 0.2, "atraso": 0.36})
	K.linhas(raiz, onde, [_roda(0.98)], OURO, M._com(selo, {"afina": 0.0, "largo": 0.1}))
	var pontos: Array = [_roda(0.82)]
	for i in 12:
		var a := TAU * i / 12.0
		pontos.append([Vector3(sin(a) * 1.06, 0, cos(a) * 1.06), Vector3(sin(a) * 1.2, 0, cos(a) * 1.2)])
	K.linhas(raiz, onde, pontos, OURO, M._com(selo, {"largo": 0.04, "afina": 0.0, "gira": 0.05}))
	K.linhas(raiz, onde, _sino(1.05), OURO, M._com(selo, {"largo": 0.06, "atraso": 0.42, "afina": 0.06}))
	K.estrela(raiz, pos, 1.9, OURO, {"dura": 0.28, "atraso": 0.36})
	K.aro(raiz, onde, 1.0, 2.5, OURO, {"pontas": "agulha", "dentes": 2.0, "largura": 0.6, "fundo": 0.5, "some": 0.4, "atraso": 0.38})
	fagulhas(raiz, pos, OURO["energia"], 18, {"vida": 1.0, "vel": 3.6, "sobe": -2.4, "leque": 180.0, "tam": 0.65, "atraso": 0.38})
	fagulhas(raiz, pos, OURO["energia"], 16, {"vida": 1.4, "vel": 0.9, "sobe": 1.2, "raio": 0.8, "leque": 20.0, "tam": 0.55, "atraso": 1.25})


## Chegou ao lugar pedido (ou alguém chegou à vila): a rosa dos ventos se risca no chão e uma agulha de luz marca o ponto.
static func chegada(raiz: Node, pos: Vector3, cor: Color = Color(1.0, 0.74, 0.34)) -> void:
	if not _pode(raiz):
		return
	var p := pal(cor)
	var rosa: Array = []
	for i in 4:
		var a := TAU * i / 4.0
		var f := Vector3(sin(a), 0, cos(a))
		var l := Vector3(f.z, 0, -f.x)
		rosa.append([l * 0.34, f * 1.95, l * -0.34])
	K.linhas(raiz, pos + CIMA * 0.1, rosa, p, {"largo": 0.045, "risca": 0.3, "segura": 0.55, "some": 0.45, "gira": 0.06, "afina": 0.0, "segue": true})
	K.linhas(raiz, pos + CIMA * 0.1, [_roda(0.85), _roda(0.98)], p, {"largo": 0.032, "risca": 0.35, "segura": 0.5, "some": 0.45, "afina": 0.0, "segue": true})
	K.linhas(raiz, pos, [[Vector3(0, 3.2, 0), Vector3(0, 1.6, 0), Vector3(0, 0.05, 0)]], p, {"largo": 0.09, "risca": 0.16, "segura": 0.1, "some": 0.5, "afina": 0.6})
	K.estrela(raiz, pos + CIMA * 0.3, 1.2, p, {"dura": 0.35, "atraso": 0.14})
	M.clarao(raiz, pos, 2.2, p, {"dura": 0.9, "tinge": 0.8, "escurece": 0.2, "brilho": 0.55, "luz": 1.6, "atraso": 0.14})
	fagulhas(raiz, pos + CIMA * 0.3, cor, 14, {"vida": 1.0, "vel": 2.6, "sobe": -1.0, "leque": 60.0, "tam": 0.55, "atraso": 0.14})


## Entrou na sala do lobby (`novo`) ou trocou de roupa: uma roda da cor da classe sobe do pedestal à cabeça e solta fagulhas.
static func entra(quem: Node3D, cor: Color, novo: bool = true) -> void:
	if not _pode(quem):
		return
	var o := quem.global_position
	var p := pal(cor, "bronze")
	K.linhas(quem, o, [_roda(0.56, 0.06)], p, {"largo": 0.035, "risca": 0.12, "segura": 0.3, "some": 0.35, "sobe": 1.8, "afina": 0.0})
	if novo:
		K.linhas(quem, o, [K.helice(0.6, 0.42, 1.9, 1.4), K.helice(0.6, 0.42, 1.9, 1.4, PI)], p, {"largo": 0.032, "risca": 0.55, "rabo": 0.4, "segura": 0.0, "some": 0.3, "afina": 0.4})
	fagulhas(quem, o + CIMA * 0.3, cor, 16 if novo else 8, {"vida": 1.0, "vel": 1.6, "sobe": 1.2, "raio": 0.5, "leque": 25.0, "tam": 0.42, "aos_poucos": true})


## Resgatado: a névoa que o cercava é empurrada para fora e um sol se risca no chão debaixo dele.
static func resgate(raiz: Node, pos: Vector3) -> void:
	if not _pode(raiz):
		return
	K.circulo(raiz, pos, 2.1, "sol", OURO, {"partes": 12, "abre": 0.3, "segura": 0.75, "some": 0.6, "gira": 0.05, "enche": 0.24})
	M.onda(raiz, pos, Vector3.FORWARD, 0.6, 4.6, PI, NEVOA, {"vel": 7.0, "altura": 1.1, "corpo": 0.5, "fio": 0.12, "rabo": 1.5, "cor": NEVOA["fumaca"], "escura": NEVOA["borda"]})
	M.poeira(raiz, pos, 1.6, NEVOA, {"qtd": 14, "tam": 1.0, "anda": 2.6, "sobe": 0.5, "dura": 1.1, "alfa": 0.4, "calor": 0.0, "cor": NEVOA["fumaca"]})
	M.clarao(raiz, pos, 3.0, OURO, {"dura": 1.3, "tinge": 0.8, "escurece": 0.1, "brilho": 0.6, "luz": 2.2})
	K.estrela(raiz, pos + CIMA * 1.1, 1.4, OURO, {"dura": 0.45, "atraso": 0.1})
	fagulhas(raiz, pos + CIMA * 0.6, OURO["energia"], 18, {"vida": 1.4, "vel": 1.6, "sobe": 0.9, "raio": 0.6, "leque": 35.0, "aos_poucos": true, "tam": 0.6, "atraso": 0.1})


## A névoa levou: ela se fecha de todos os lados, gira e some no chão. Nada brilha.
static func levado(raiz: Node, pos: Vector3, escala: float = 1.0) -> void:
	if not _pode(raiz):
		return
	K.redemoinho(raiz, pos, 1.7 * escala, NEVOA, {"abre": 0.22, "segura": 0.3, "some": 0.45, "bracos": 4.0, "voltas": 1.3, "torce": 2.2, "brilho": 0.55})
	M.onda(raiz, pos, Vector3.FORWARD, 2.6 * escala, 0.35 * escala, PI, NEVOA, {"vel": 6.5, "altura": 1.5 * escala, "corpo": 0.7, "fio": 0.1, "cor": NEVOA["fumaca"],
			"escura": NEVOA["borda"]})
	K.linhas(raiz, pos, [K.helice(1.1 * escala, 0.15, 2.4 * escala, 1.5), K.helice(1.1 * escala, 0.15, 2.4 * escala, 1.5, PI)], NEVOA,
			{"fita": 1.0, "largo": 0.16 * escala, "risca": 0.5, "rabo": 0.7, "segura": 0.0, "some": 0.4, "gira": -0.4, "afina": 0.5, "corpo": 0.6, "atraso": 0.12})
	M.poeira(raiz, pos, 0.8 * escala, NEVOA, {"qtd": 8, "tam": 0.8 * escala, "anda": 0.5, "sobe": 1.0, "dura": 0.9, "alfa": 0.4, "calor": 0.0, "cor": NEVOA["fumaca"], "atraso": 0.3})


## Guardas que surgem da névoa: sai do chão e se abre, ao contrário de `levado`.
static func surge(raiz: Node, pos: Vector3, escala: float = 1.0) -> void:
	if not _pode(raiz):
		return
	K.redemoinho(raiz, pos, 1.3 * escala, NEVOA, {"abre": 0.15, "segura": 0.2, "some": 0.4, "bracos": 4.0, "voltas": -1.2, "torce": 1.8, "brilho": 0.7})
	M.jato(raiz, pos, 0.55 * escala, 1.9 * escala, NEVOA, {"cor": NEVOA["fumaca"], "escura": NEVOA["borda"], "dura": 0.6, "boca": 0.6, "alfa": 0.65, "calor": 0.0})
	M.poeira(raiz, pos, 0.8 * escala, NEVOA, {"qtd": 8, "tam": 0.85 * escala, "anda": 1.3, "sobe": 0.7, "dura": 0.9, "alfa": 0.45, "calor": 0.0, "cor": NEVOA["fumaca"]})


## Oferta na pira ainda apagada: o material cai no braseiro e ele responde com línguas curtas.
static func oferta(raiz: Node, pos: Vector3) -> void:
	if not _pode(raiz):
		return
	M.petalas(raiz, pos, 0.42, 1.3, BRASA, {"pontas": "chama", "petalas": 1.0, "boca": 0.5, "curva": 1.6, "sobe": 1.0, "dura": 0.34, "corpo": 0.5, "liso": 1.0,
			"riscos": Vector2(3.0, 0.2), "dupla": false, "cor_borda": Color(0.8, 0.26, 0.05)})
	_labareda(raiz, pos, 0.3, 1.25, 0.75)
	K.estrela(raiz, pos + CIMA * 0.2, 1.0, BRASA, {"dura": 0.3})
	M.clarao(raiz, pos - CIMA * 1.2, 2.0, BRASA, {"dura": 0.8, "tinge": 0.7, "escurece": 0.15, "brilho": 0.4, "luz": 1.6})
	fagulhas(raiz, pos, BRASA["energia"], 14, {"vida": 1.2, "vel": 3.4, "sobe": -0.8, "leque": 35.0, "tam": 0.6})


## Pira acesa: o fogo nasce embaixo e sobe por ela, e uma onda morna corre pelo chão. `alto`: a boca da pira.
static func pira(raiz: Node, pos: Vector3, alto: float = 1.4) -> void:
	if not _pode(raiz):
		return
	var topo := pos + CIMA * alto
	K.linhas(raiz, pos, [K.helice(1.5, 0.5, alto + 0.2, 0.9), K.helice(1.5, 0.5, alto + 0.2, 0.9, TAU / 3.0), K.helice(1.5, 0.5, alto + 0.2, 0.9, TAU / 1.5)], BRASA,
			{"largo": 0.1, "risca": 0.38, "rabo": 0.6, "segura": 0.0, "some": 0.25, "afina": 0.45})
	C.depois(raiz, 0.32, func():
		M.petalas(raiz, topo, 1.0, 3.2, BRASA, {"pontas": "chama", "petalas": 1.0, "boca": 0.4, "curva": 1.7, "sobe": 1.0, "dura": 0.46, "corpo": 0.5, "liso": 1.0,
				"riscos": Vector2(3.0, 0.2), "dupla": false, "cor_borda": Color(0.8, 0.26, 0.05)})
		_labareda(raiz, topo, 0.75, 3.2, 1.5))
	K.estrela(raiz, topo + CIMA * 0.6, 2.2, BRASA, {"dura": 0.4, "atraso": 0.32})
	M.friso(raiz, pos, 7.0, BRASA, {"vel": 9.0, "dura": 1.3, "frente": 0.0, "atraso": 0.34})
	K.aro(raiz, _deitado(pos + CIMA * 0.18), 0.8, 7.0, BRASA, {"pontas": "chama", "largura": 1.7, "fundo": 0.7, "some": 0.75, "corpo": 0.6, "atraso": 0.34})
	M.clarao(raiz, pos, 7.0, BRASA, {"dura": 1.7, "tinge": 0.75, "escurece": 0.12, "brilho": 0.5, "luz": 3.0, "altura": alto, "atraso": 0.32})
	fagulhas(raiz, topo, BRASA["energia"], 34, {"vida": 1.8, "vel": 4.6, "sobe": 0.2, "leque": 32.0, "raio": 0.4, "tam": 0.8, "atraso": 0.32})


# ---------------------------------------------------------------- quem se cura, quem cai e quem levanta

## Cura do frasco: três fios d'água-viva sobem em hélice, um deles de âmbar, e a luz fecha no peito.
static func cura(raiz: Node, quem: Node3D) -> void:
	if not _pode(quem):
		return
	var o := quem.global_position
	K.linhas(quem, o, [K.helice(1.05, 0.35, 2.2, 1.5), K.helice(1.05, 0.35, 2.2, 1.5, TAU / 3.0)], VIDA, {"fita": 1.0, "largo": 0.14, "risca": 1.0, "rabo": 0.8, "segura": 0.0,
			"some": 0.25, "gira": 0.25, "afina": 0.45, "corpo": 1.0})
	K.linhas(quem, o, [K.helice(1.05, 0.35, 2.2, 1.5, TAU / 1.5)], OURO, {"largo": 0.06, "risca": 1.0, "rabo": 0.85, "segura": 0.0, "some": 0.25, "gira": 0.25, "afina": 0.45})
	K.aro(quem, _deitado(o + CIMA * 0.1), 1.45, 0.45, VIDA, {"pontas": "onda", "fundo": 0.35, "largura": 0.4, "some": 0.7})
	M.clarao(raiz, o, 1.9, VIDA, {"dura": 1.1, "tinge": 0.8, "escurece": 0.25, "brilho": 0.35, "luz": 1.2})
	K.gotas(quem, o, 0.75, 1.6, VIDA, {"sobe": true, "qtd": 14, "dura": 0.9, "queda": 0.55, "comprida": 0.32, "largo": 0.035, "atraso": 0.1})
	K.estrela(quem, CIMA * 1.25, 0.95, VIDA, {"dura": 0.42, "atraso": 0.55})
	fagulhas(quem, o + CIMA * 0.8, VIDA["acento"], 9, {"vida": 1.2, "vel": 1.0, "sobe": 1.0, "raio": 0.45, "leque": 25.0, "tam": 0.45, "atraso": 0.5})
	_aura(quem, "cura", VIDA, 1.2, 0.4)


## Caiu: a luz sai do peito num fio que se apaga no alto, e o chão escurece em volta.
static func caiu(raiz: Node, quem: Node3D) -> void:
	if not _pode(quem):
		return
	var o := quem.global_position
	var alma := pal(Color(1.0, 0.6, 0.28))
	K.estrela(quem, CIMA * 1.05, 0.95, alma, {"dura": 0.3})
	var fio: Array = []
	for j in 19:
		var k := j / 18.0
		fio.append(Vector3(sin(k * 7.0) * 0.28 * k, 0.7 + 3.0 * k, cos(k * 6.0) * 0.2 * k))
	K.linhas(raiz, o, [fio], alma, {"largo": 0.075, "risca": 1.3, "rabo": 0.6, "segura": 0.0, "some": 0.4, "afina": 0.5, "ondula": 0.15, "atraso": 0.12})
	# o chão perde a luz em volta dele e três pedaços de roda se fecham
	M.clarao(raiz, o, 1.9, NEVOA, {"dura": 1.9, "tinge": 0.4, "escurece": 0.42, "brilho": 0.0, "luz": 0.0, "atraso": 0.15})
	var fria := M._com(NEVOA, {"nucleo": NEVOA["acento"]})
	K.linhas(raiz, o + CIMA * 0.08, [_roda(2.0, 0.0, 0.2, 1.9), _roda(2.0, 0.0, 2.3, 4.0), _roda(2.0, 0.0, 4.4, 6.1)], fria, {"brilho": 0.4, "largo": 0.07, "risca": 0.25, "segura": 0.7,
			"some": 0.7, "fecha": 1.0, "gira": -0.08, "afina": 0.3, "segue": true, "atraso": 0.3})
	M.poeira(raiz, o, 0.7, G.com_chao(alma, raiz, o), {"qtd": 11, "tam": 0.75, "anda": 1.4, "sobe": 0.4, "dura": 0.95, "alfa": 0.7, "calor": 0.0, "cor": _terra(raiz, o), "atraso": 0.5})
	fagulhas(raiz, o + CIMA * 1.0, alma["energia"], 8, {"vida": 1.7, "vel": 0.8, "sobe": 0.6, "leque": 40.0, "tam": 0.5, "aos_poucos": true, "atraso": 0.2})


## Levantado por um aliado: uma roda de luz sobe do chão ao peito dele e fecha numa estrela.
static func levanta(raiz: Node, quem: Node3D) -> void:
	if not _pode(quem):
		return
	var o := quem.global_position
	for i in 3:
		K.linhas(quem, o + CIMA * 0.06, [_roda(1.15 - 0.16 * i)], OURO, {"largo": 0.07 - 0.015 * i, "risca": 0.14, "segura": 0.16, "some": 0.24, "sobe": 1.15, "fecha": 0.55, "afina": 0.0,
				"gira": 0.5, "atraso": 0.13 * i})
	K.aro(quem, _deitado(o + CIMA * 0.12), 0.4, 1.9, OURO, {"pontas": "agulha", "largura": 0.5, "fundo": 0.45, "some": 0.4})
	M.clarao(raiz, o, 2.6, OURO, {"dura": 1.0, "tinge": 0.8, "escurece": 0.2, "brilho": 0.55, "luz": 2.0})
	K.estrela(quem, CIMA * 1.2, 1.6, OURO, {"dura": 0.45, "atraso": 0.46})
	fagulhas(quem, o + CIMA * 0.5, OURO["energia"], 18, {"vida": 1.2, "vel": 2.2, "sobe": 1.4, "raio": 0.6, "leque": 20.0, "tam": 0.6, "atraso": 0.2})
	_aura(quem, "levanta", OURO, 1.5, 0.45)


# ---------------------------------------------------------------- passos, quedas e pedras

## Rolamento: o pó sai para trás, na cor do chão. `rumo`: para onde ele rola.
static func rola(raiz: Node, pos: Vector3, rumo: Vector3) -> void:
	if not _pode(raiz):
		return
	rumo.y = 0.0
	var tras := -rumo.normalized() if rumo.length() > 0.05 else Vector3.BACK
	var p := G.com_chao(OURO, raiz, pos)
	var terra := _terra(raiz, pos)
	M.jato(raiz, pos, 0.45, 0.7, p, {"cor": terra, "escura": terra.darkened(0.25), "pende": tras * 0.9, "dura": 0.45, "boca": 0.5, "calor": 0.0, "alfa": 0.8, "arco": 0.95, "rumo": tras})
	M.poeira(raiz, pos, 0.4, p, {"qtd": 11, "tam": 0.95, "anda": 1.9, "sobe": 0.45, "dura": 0.75, "alfa": 0.85, "calor": 0.0, "cor": terra, "arco": 0.8, "rumo": tras})


## Queda ou desmontada: o pó abre em roda, baixo. `forca` 1 = pulo; 2 = tombo.
static func tombo(raiz: Node, pos: Vector3, forca: float = 1.0) -> void:
	if not _pode(raiz):
		return
	var p := G.com_chao(OURO, raiz, pos)
	var terra := _terra(raiz, pos)
	M.jato(raiz, pos, 0.5 * forca, 0.4 * forca, p, {"cor": terra, "escura": terra.darkened(0.25), "dura": 0.42, "boca": 0.8, "curva": 1.8, "calor": 0.0, "alfa": 0.75, "duplo": false})
	M.poeira(raiz, pos, 0.45 * forca, p, {"qtd": int(11 * forca), "tam": 0.8 * forca, "anda": 1.7 * forca, "sobe": 0.35, "dura": 0.8, "alfa": 0.85, "calor": 0.0, "cor": terra})
	if forca > 1.2:
		M.estilhacos(raiz, pos, 0.4, p, {"qtd": 6, "tam": 0.11, "vel": 3.0, "alto": 0.6, "vida": 0.9, "forma": "caco"})


## Passo de um gigante de pedra: laje que afunda, pó em roda e cacos.
static func pisada(raiz: Node, pos: Vector3, forca: float = 1.0) -> void:
	if not _pode(raiz):
		return
	var p := G.com_chao(OURO, raiz, pos)
	var terra := _terra(raiz, pos)
	M.jato(raiz, pos, 0.8 * forca, 0.85 * forca, p, {"cor": terra, "escura": terra.darkened(0.3), "dura": 0.5, "boca": 0.75, "curva": 1.7, "calor": 0.0, "alfa": 0.8})
	M.poeira(raiz, pos, 0.8 * forca, p, {"qtd": 12, "tam": 1.25 * forca, "anda": 2.1, "sobe": 0.45, "dura": 1.15, "alfa": 0.85, "calor": 0.0, "cor": terra})
	M.estilhacos(raiz, pos, 0.6 * forca, p, {"qtd": 6, "tam": 0.16 * forca, "vel": 3.6, "alto": 0.7, "vida": 1.1, "forma": "caco"})


## Carga de sal que apanha: lascas de sal e um sopro branco para o lado.
static func carga(raiz: Node, pos: Vector3) -> void:
	if not _pode(raiz):
		return
	K.estrela(raiz, pos, 0.8, SAL, {"dura": 0.14, "giro": randf()})
	M.estilhacos(raiz, pos, 0.4, SAL, {"qtd": 9, "tam": 0.2, "vel": 4.2, "alto": 0.6, "vida": 1.2, "forma": "cristal"})
	M.poeira(raiz, pos, 0.45, SAL, {"qtd": 8, "tam": 0.8, "anda": 1.1, "sobe": 0.2, "dura": 0.8, "alfa": 0.65, "calor": 0.0, "cor": Color(0.8, 0.8, 0.78)})
	fagulhas(raiz, pos, Color(0.92, 0.95, 1.0), 8, {"vida": 0.7, "vel": 4.2, "sobe": -7.0, "leque": 90.0, "tam": 0.5})


## Ruína que volta a si (ou que se desfaz): pedras soltas giram do chão até o corpo dela, com um fio de brasa entre elas.
static func pedras_se_juntam(raiz: Node, pos: Vector3, cor: Color, raio: float = 2.4, alto: float = 3.4) -> void:
	if not _pode(raiz):
		return
	var p := G.com_chao(pal(cor), raiz, pos)
	var terra := _terra(raiz, pos)
	M.jato(raiz, pos, raio * 0.6, alto * 0.45, p, {"cor": terra, "escura": terra.darkened(0.35), "dura": 0.8, "boca": 0.8, "calor": 0.2, "alfa": 0.75})
	M.poeira(raiz, pos, raio * 0.8, p, {"qtd": 16, "tam": 1.3, "anda": 1.9, "sobe": 0.8, "dura": 1.4, "alfa": 0.5, "calor": 0.1, "cor": terra})
	K.linhas(raiz, pos, [K.helice(raio, 0.5, alto, 1.2), K.helice(raio, 0.5, alto, 1.2, TAU / 3.0), K.helice(raio, 0.5, alto, 1.2, TAU / 1.5)], p, {"largo": 0.07, "risca": 0.8, "rabo": 0.5,
			"segura": 0.0, "some": 0.4, "afina": 0.4})
	M.estilhacos(raiz, pos, raio * 0.5, p, {"qtd": 12, "tam": 0.2, "vel": 5.0, "alto": 0.9, "vida": 1.6, "forma": "caco"})


## Badalada de sino velho: aros deitados que descem do sino, o pó do chão dança e as letras acendem tortas.
static func badalada(raiz: Node, pos: Vector3, cor: Color, raio: float = 4.0, altura: float = 2.4) -> void:
	if not _pode(raiz):
		return
	var p := pal(cor, "bronze")
	var aros: Array = []
	for i in 3:
		aros.append({"pos": pos + CIMA * altura, "eixo": CIMA, "de": 0.3, "ate": raio * (1.0 - 0.18 * i), "vida": 0.75, "atraso": 0.16 * i})
	M.aneis(raiz, aros, p, {"cinta": 0.9})
	M.vibra(raiz, pos, raio, p, {"dura": 1.3, "corpo": 0.6, "torto": 0.4})
	M.friso(raiz, pos, raio * 0.95, p, {"vel": 9.0, "dura": 1.1})
	K.estrela(raiz, pos + CIMA * altura, 1.6, p, {"dura": 0.4})
	fagulhas(raiz, pos + CIMA * altura, cor, 16, {"vida": 1.3, "vel": 2.6, "sobe": 0.4, "leque": 90.0, "tam": 0.65})


# ---------------------------------------------------------------- guardiões e Fenda

## O guardião acorda na Arena: o chão se abre em lajes, a cor dele sobe pelas frestas e uma onda corre para fora.
static func desperta(raiz: Node, pos: Vector3, p: Dictionary, raio: float = 4.5) -> void:
	if not _pode(raiz):
		return
	var q := G.com_chao(p, raiz, pos)
	M.lajes(raiz, pos, raio, q, {"vida": 2.6})
	M.jato(raiz, pos, raio * 0.55, raio * 0.75, q, {"dura": 0.9, "boca": 0.8, "calor": 0.4, "alfa": 0.75})
	# a luz que estava presa embaixo: feixes largos, sem contorno
	M.petalas(raiz, pos, raio * 0.55, raio * 0.95, q, {"pontas": "onda", "petalas": 1.0, "boca": 0.5, "curva": 1.3, "sobe": 0.95, "dura": 0.55, "corpo": 0.2, "brilho": 0.8,
			"liso": 1.0, "riscos": Vector2(4.0, 0.14), "corre": 0.6, "dupla": false, "cor_borda": q["energia"]})
	M.onda(raiz, pos, Vector3.FORWARD, raio * 0.5, raio * 2.3, PI, q, {"vel": 15.0, "altura": 1.5, "corpo": 0.6, "fio": 0.3})
	M.poeira(raiz, pos, raio * 0.8, q, {"qtd": 22, "tam": 1.7, "anda": 3.0, "sobe": 1.0, "dura": 1.5, "alfa": 0.5, "calor": 0.2})
	M.estilhacos(raiz, pos, raio * 0.4, q, {"qtd": 14, "tam": 0.26, "vel": 7.5, "alto": 0.9, "vida": 1.7})
	M.clarao(raiz, pos, raio * 1.6, q, {"dura": 0.9, "escurece": 0.4, "tinge": 0.6, "brilho": 0.6, "luz": 3.0})


## A boca da Fenda abre (ou fecha: `abre` = false): pedras soltas sobem do buraco e o ar roda em roxo.
static func fenda(raiz: Node, pos: Vector3, abre: bool = true, raio: float = 2.4) -> void:
	if not _pode(raiz):
		return
	var roxo := {"nucleo": Color(0.9, 0.82, 1.0), "energia": Color(0.52, 0.33, 0.86), "borda": Color(0.13, 0.06, 0.26), "fumaca": Color(0.36, 0.3, 0.46), "acento": Color(0.76, 0.6, 1.0),
			"queimado": Color(0.05, 0.03, 0.08), "materia": "sombra"}
	K.redemoinho(raiz, pos, raio * 1.25, roxo, {"abre": 0.35, "segura": 0.45, "some": 0.6, "bracos": 4.0, "voltas": 0.9 if abre else -1.1, "torce": 2.0})
	var q := G.com_chao(roxo, raiz, pos)
	M.estilhacos(raiz, pos, raio * 0.5, q, {"qtd": 11, "tam": 0.2, "vel": 5.0 if abre else 2.4, "alto": 1.0, "vida": 1.4, "forma": "caco"})
	M.poeira(raiz, pos, raio * 0.6, q, {"qtd": 13, "tam": 0.95, "anda": 1.6, "sobe": 0.7, "dura": 1.2, "alfa": 0.5, "calor": 0.0})
	K.linhas(raiz, pos, [K.helice(raio * 0.7, 0.25, 2.6, 1.1), K.helice(raio * 0.7, 0.25, 2.6, 1.1, PI)], roxo, {"largo": 0.06, "risca": 0.6, "rabo": 0.6, "segura": 0.0, "some": 0.4,
			"afina": 0.4, "gira": 0.3})
	fagulhas(raiz, pos + CIMA * 0.3, roxo["energia"], 16, {"vida": 1.5, "vel": 2.6, "sobe": 0.8, "raio": raio * 0.4, "leque": 30.0, "tam": 0.65, "aos_poucos": true})


# ---------------------------------------------------------------- palco de testes

const MOSTRA := ["nivel", "aprende", "treino", "bau", "artefato", "artefato_gelo", "artefato_cinzas", "encaixe", "pilar", "lume", "relicario", "lendaria", "facho", "missao",
	"chegada", "resgate", "levado", "surge", "oferta", "pira", "cura", "caiu", "levanta", "rola", "tombo", "pisada", "carga", "pedras", "badalada", "desperta", "fenda", "poca_brasa",
	"poca_lodo", "marca", "marca_perigo", "seta", "entra"]


## Mostra um efeito no palco (tests/palco_mundo.tscn). `raiz` pode ter um boneco em "player".
static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	var quem: Node3D = raiz.get("player") if raiz.get("player") is Node3D else null
	if quem == null:
		quem = C.temporario(raiz, pos, "Boneco", 4.0)
	match nome:
		"nivel":
			nivel(raiz, quem)
		"aprende":
			aprende(raiz, quem, Color(0.55, 0.8, 1.0))
		"treino":
			treino(raiz, quem)
		"bau":
			bau(raiz, pos, {"tipos": ["madeira", "pedra", "brasa"], "quem": quem})
		"artefato":
			artefato(raiz, pos, Color(1.0, 0.8, 0.4), "sino")
		"artefato_gelo":
			artefato(raiz, pos, Color(0.6, 0.85, 1.0), "gelo")
		"artefato_cinzas":
			artefato(raiz, pos, Color(1.0, 0.5, 0.2), "cinzas")
		"encaixe":
			encaixe(raiz, pos + Vector3(-2.0, 1.0, 1.2), pos + Vector3(1.0, 1.7, -0.5), Color(0.8, 0.6, 1.0))
		"pilar":
			pilar(raiz, pos)
		"lume":
			lume(raiz, pos + CIMA * 1.3, Color(1.0, 0.7, 0.35))
		"relicario":
			relicario(raiz, pos, Color(0.55, 0.85, 1.0))
		"lendaria":
			lendaria(raiz, pos, Color(1.0, 0.6, 0.15))
		"facho":
			var no := C.temporario(raiz, pos, "Achado", 4.0)
			facho(no, Color(1.0, 0.6, 0.15))
		"missao":
			missao(raiz, pos + CIMA * 1.8)
		"chegada":
			chegada(raiz, pos)
		"resgate":
			resgate(raiz, pos)
		"levado":
			levado(raiz, pos)
		"surge":
			surge(raiz, pos)
		"oferta":
			oferta(raiz, pos + CIMA * 1.2)
		"pira":
			pira(raiz, pos)
		"cura":
			cura(raiz, quem)
		"caiu":
			caiu(raiz, quem)
		"levanta":
			levanta(raiz, quem)
		"rola":
			rola(raiz, pos, Vector3(1, 0, 0))
		"tombo":
			tombo(raiz, pos, 1.6)
		"pisada":
			pisada(raiz, pos, 1.2)
		"carga":
			carga(raiz, pos + CIMA * 1.6)
		"pedras":
			pedras_se_juntam(raiz, pos, Color(1.0, 0.6, 0.25))
		"badalada":
			badalada(raiz, pos, Color(1.0, 0.72, 0.3))
		"desperta":
			desperta(raiz, pos, load("res://scripts/vfx_colossos.gd").paleta("eco"), 3.4)
		"fenda":
			fenda(raiz, pos)
		"poca_brasa", "poca_lodo":
			var no := C.temporario(raiz, pos, "Pocas", 4.0)
			poca_viva(no, Vector3.ZERO, 1.6, nome == "poca_lodo")
		"marca":
			marca(C.temporario(raiz, pos, "Marca", 5.0), Color(1.0, 0.66, 0.24), false, 5.0)
		"marca_perigo":
			marca(C.temporario(raiz, pos, "Marca", 5.0), Color(1.0, 0.27, 0.16), true, 5.0)
		"entra":
			entra(quem, Color(0.55, 0.8, 1.0))
		"seta":
			sinal(C.temporario(raiz, pos, "Seta", 4.0), 1.6, 1.3, Color(1.0, 0.5, 0.1))
