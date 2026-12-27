## Visual das habilidades do Baluarte (espada e escudo). SÓ VISUAL: chamado pelos tipos de HabArma.visual, no
## anfitrião e nos convidados; quem decide dano, atordoar e proteção é o baluarte.gd.
## Leitura: o escudo tem um sino no meio. Aparar solta faísca de metal; a Investida leva um meio sino de luz na frente;
## a Muralha Viva põe sete deles em roda, que tocam uma vez por segundo (a onda no chão mostra até onde protegem) e no
## fim tombam para fora e racham o chão. Peças de vfx_malhas.gd (M) e vfx_cortes.gd (K).
extends RefCounted

const Util = preload("res://scripts/util.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const G = preload("res://scripts/vfx_golpes.gd")
const Efeitos = preload("res://scripts/efeitos.gd")

const CIMA := Vector3.UP
## Bronze batido: faíscas e a batida do escudo, iguais para qualquer cor de classe.
const METAL := {"nucleo": Color(1.0, 0.96, 0.84), "energia": Color(1.0, 0.68, 0.3), "borda": Color(0.3, 0.15, 0.06), "fumaca": Color(0.5, 0.42, 0.32),
	"acento": Color(1.0, 0.82, 0.5)}
## A roda da Muralha Viva: quantos escudos, a que distância e de que altura.
const ESCUDOS := 7
const RODA := 2.3
const ALTO := 1.75


static func paleta(cor: Color) -> Dictionary:
	return {"nucleo": Color(0.92, 0.98, 1.0), "energia": Color.from_hsv(cor.h, minf(1.0, cor.s * 1.25), minf(1.0, cor.v * 1.25)),
		"borda": Color(0.07, 0.13, 0.2), "fumaca": Color(0.5, 0.47, 0.42), "acento": METAL["energia"]}


## O escudo segurou um golpe vindo de `dir`.
static func aparo(main: Node, pos: Vector3, dir: Vector3) -> void:
	if not C.ok(main):
		return
	var onde := pos + dir * 0.7 + CIMA * 1.15
	_estrela(main, onde, 0.9, METAL, 0.16)
	K.aro(main, K.de_frente(onde, dir), 0.15, 0.8, METAL, {"pontas": "onda", "largura": 0.17, "fundo": 0.05, "some": 0.2})
	M.faiscas(main, onde, 0.6, METAL, {"qtd": 9, "dir": dir * 0.7, "vida": 0.32, "vel": 4.5})


## Investida: um meio sino de luz corre na frente do escudo e corta o ar; atrás ficam dois riscos de vento e a terra revirada.
static func investida(main: Node, pos: Vector3, dir: Vector3, dist: float, cor: Color, dur: float) -> void:
	if not C.ok(main):
		return
	var pal := paleta(cor)
	var chao := G.com_chao(pal, main, pos)
	M.poeira(main, pos - dir * 0.4, 1.0, pal, {"qtd": 7, "rumo": -dir, "arco": 1.0, "anda": 1.5, "tam": 0.8, "alfa": 0.5, "calor": 0.1})
	M.estilhacos(main, pos, 0.7, chao, {"qtd": 7, "dir": -dir * 0.5, "vida": 0.9})
	var revira := func(q: Vector3, k: float) -> void:
		if k > 0.1:
			M.poeira(main, q, 0.6, pal, {"qtd": 4, "anda": 0.9, "tam": 0.75, "alfa": 0.42, "calor": 0.1})
	var corre: Node3D = K._corredor(main, pos + dir * 0.9, dir, dist, dur, {"altura": 0.02, "passo": 1.3, "solta": revira})
	corre.name = "InvestidaDeEscudo"
	var m: ShaderMaterial = K.material_escudo(pal, {"nasce": 0.05, "segura": dur, "some": 0.28, "corpo": 0.75})
	K.escudo(corre, Transform3D.IDENTITY, 2.1, pal, {"material": m, "sobe": 0.07})
	M._relogio(corre, m, dur + 0.38, {})
	K.voa(main, pos + dir * 1.2, dir, dist, dur, 1.5, pal, {"arco": 1.0, "altura": 0.4, "corpo": 0.7})
	var lado := Vector3(-dir.z, 0, dir.x)
	var ventos: Array = []
	for s in [-1.0, 1.0]:
		for y in [0.45, 1.25]:
			var l: Array = []
			for i in 9:
				l.append(dir * (dist + 0.6) * i / 8.0 + lado * s * (0.55 + 0.25 * sin(i * 0.8 + y)) + CIMA * y)
			ventos.append(l)
	K.linhas(main, pos, ventos, pal, {"fita": 1.0, "largo": 0.1, "risca": dur, "rabo": 0.55, "segura": 0.0, "some": 0.25, "afina": 0.5, "corpo": 0.7, "brilho": 0.6})


## A investida acertou alguém: o escudo bate como sino.
static func escudada(main: Node, pos: Vector3, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta(cor)
	var o := pos + CIMA * 1.05
	_estrela(main, o, 1.7, METAL, 0.2)
	for i in 2:
		K.aro(main, Transform3D(Basis.IDENTITY, o + CIMA * 0.12 * i), 0.3, 1.5 + 0.55 * i, METAL if i == 0 else pal, {"pontas": "onda", "fundo": 0.15, "largura": 0.32, "dupla": 1.0,
				"some": 0.32, "atraso": 0.06 * i})
	M.faiscas(main, o, 1.0, METAL, {"qtd": 14, "vida": 0.42})
	M.clarao(main, pos, 1.4, pal, M._com(G.CHAO, {"dura": 0.3, "luz": 0.0}))
	var perto: Node3D = null
	for e: Node3D in Util.inimigos_a_vista(main):
		if e.global_position.distance_to(pos) < 1.0 and (perto == null or e.global_position.distance_to(pos) < perto.global_position.distance_to(pos)):
			perto = e
	if perto != null:
		K.contorno(perto, pal, 0.22)


## Muralha Viva: `q` ergue o escudo e sete iguais, de luz, sobem do chão em roda e andam com ele.
static func muralha(main: Node, q: Node3D, raio: float, cor: Color, dur: float) -> void:
	if not C.ok(main) or q == null or not is_instance_valid(q) or not q.is_inside_tree():
		return
	soltar(q)
	var pal := paleta(cor)
	var r := Roda.new()
	r.name = "MuralhaViva"
	r.main = main
	r.dono = q
	r.pal = pal
	r.raio = raio
	r.dur = maxf(1.0, dur)
	q.add_child(r)
	M.clarao(main, q.global_position, RODA * 1.3, pal, M._com(G.CHAO, {"dura": 0.6}))
	M.poeira(main, q.global_position, RODA, pal, {"qtd": 12, "de": RODA, "anda": 0.9, "tam": 0.9, "alfa": 0.5, "calor": 0.1})
	_estrela(main, q.global_position + CIMA * 2.0, 1.5, METAL, 0.3)


## Apaga a Muralha Viva de `q` antes da hora (caiu, trocou de classe).
static func soltar(q: Node) -> void:
	for n in q.get_children():
		if String(n.name).begins_with("MuralhaViva"):
			n.queue_free()


## Fim da Muralha Viva: os escudos tombam para fora e o chão racha onde cada um cai.
static func pancada(main: Node, pos: Vector3, raio: float, cor: Color) -> void:
	if not C.ok(main):
		return
	var pal := paleta(cor)
	var chao := G.com_chao(pal, main, pos)
	var terreno := Efeitos._terreno(main)
	var l: Array = []
	for i in ESCUDOS:
		for j in 2:
			var d := Vector3.FORWARD.rotated(CIMA, TAU * (i + randf_range(-0.12, 0.12)) / ESCUDOS + (0.2 if j == 0 else -0.2))
			var h := randf_range(0.55, 0.95) * (1.25 if j == 0 else 0.8)
			l.append({"pos": M._no_chao(terreno, pos + d * raio * (0.62 + 0.28 * j)), "altura": h, "largura": h * 1.3, "pende": d * 0.95, "atraso": 0.05 * j + randf() * 0.03})
	M.espinhos(main, l, chao, {"vida": 0.7, "some": 0.4, "brilho": 0.4})
	M.clarao(main, pos, raio, chao, G.CHAO)
	M.impacto(main, pos, raio * 0.75, chao, {"peso": 1.1, "clarao": false, "petalas": {"pontas": "lasca", "petalas": 0.8}, "lajes": {"brilho": 0.4}, "cratera": {"vida": 1.8},
			"faiscas": false, "estilhacos": {"qtd": 16}, "poeira": {"alfa": 0.5}})
	M.faiscas(main, pos + CIMA * 0.4, raio * 0.6, METAL, {"qtd": 20, "vida": 0.55})
	for i in 2:
		K.aro(main, Transform3D(Basis.IDENTITY, pos + CIMA * (0.25 + 0.45 * i)), 0.8, raio * (1.1 - 0.25 * i), METAL if i == 1 else pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.8, "dupla": 1.0,
				"some": 0.45, "atraso": 0.05 * i})


static func _estrela(main: Node, onde: Vector3, tam: float, pal: Dictionary, dura: float) -> void:
	var e := K.estrela(main, Vector3.ZERO, tam, pal, {"dura": dura})
	if e != null:
		e.global_position = onde


## A roda de escudos de luz: segue quem a ergueu, gira devagar, toca uma vez por segundo e tomba no fim.
class Roda extends Node3D:
	const TOMBA := 0.26  # s caindo para fora
	var main: Node
	var dono: Node3D
	var pal := {}
	var raio := 6.0
	var dur := 5.0
	var _m: ShaderMaterial
	var _pes: Array[Node3D] = []
	var _terreno: Node
	var _t := 0.0
	var _toques := 0
	var _ultimo := -9.0

	func _ready() -> void:
		_terreno = Efeitos._terreno(main)
		_m = K.material_escudo(pal, {"nasce": 0.14, "segura": dur, "some": 0.3, "corpo": 0.75, "brilho": 0.8})
		_m.set_shader_parameter("t", 0.0)
		for i in ESCUDOS:
			var pe := Node3D.new()
			pe.top_level = true
			add_child(pe)
			K.escudo(pe, Transform3D.IDENTITY, ALTO, pal, {"material": _m, "atraso": 0.03 * i, "sobe": 0.2})
			_pes.append(pe)
		_poe(0.0)

	func _process(delta: float) -> void:
		_t += delta
		if _t >= dur + 0.05 or not is_instance_valid(dono):
			queue_free()
			return
		if _t >= 0.2 + float(_toques) and _t < dur - 0.4:
			_toques += 1
			_ultimo = _t
			_toca()
		_m.set_shader_parameter("t", _t)
		_m.set_shader_parameter("bate", 0.4 * exp((_ultimo - _t) / 0.25))
		var k := clampf((_t - dur + TOMBA) / TOMBA, 0.0, 1.0)
		_poe(k * k)

	func _poe(tomba: float) -> void:
		var o := dono.global_position
		for i in _pes.size():
			var a := TAU * i / _pes.size() + _t * 0.4
			var p := o + Vector3(sin(a), 0, cos(a)) * RODA
			if _terreno != null:
				p.y = float(_terreno.altura(p))
			# tomba pela barriga do escudo, não pelo pé: deitado, ele fica por cima da grama
			var frente := Vector3(0, 0, ALTO * 0.45)
			var vira := Transform3D(Basis(Vector3.RIGHT, tomba * 1.35), frente).translated_local(-frente)
			_pes[i].global_transform = Transform3D(Basis(CIMA, a), p) * vira

	func _toca() -> void:
		var o := dono.global_position
		K.aro(main, Transform3D(Basis.IDENTITY, o + CIMA * 0.25), RODA, raio, pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.7, "dupla": 1.0, "some": 0.5, "abaula": 0.2, "forca": 0.85})
		for x: Node3D in get_tree().get_nodes_in_group("players"):
			if x.global_position.distance_to(o) <= raio:
				K.contorno(x.get("visual") if x.get("visual") is Node else x, pal, 0.3, 0.55)
