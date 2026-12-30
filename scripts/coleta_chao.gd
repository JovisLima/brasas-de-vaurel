## Galhos e pedrinhas soltos no chão, para o começo da partida (que começa sem nenhum recurso).
## Ficam espalhados dentro da vila e logo fora da muralha. Com F: galho dá 1 madeira, pedrinha dá 1 pedra.
## O que foi pego volta a aparecer depois de VOLTA s, no mesmo lugar.
## Coop: as posições saem da semente do mundo (iguais para todos); quem decide o que foi pego é o anfitrião,
## que manda a lista dos pegos na foto lenta ("chao").
extends Node

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const VfxColeta = preload("res://scripts/vfx_mundo/coleta.gd")

const GALHOS := 26
const PEDRINHAS := 20
const VOLTA := 245.0
## [raio mínimo, raio máximo] onde nascem: um pouco dentro da vila, a maior parte logo fora da muralha.
const DENTRO := Vector2(10.8, 17.5)
## A chapada da vila acaba perto dos 39 m e cai 14 m: nada nasce na encosta nem lá embaixo.
const FORA := Vector2(23.0, 37.0)
const NO_DENTRO := 0.3
const TIPOS := {
	"galho": {"nome": "galho", "recurso": "madeira", "cor": Color(0.55, 0.38, 0.2)},
	"pedrinha": {"nome": "pedrinha", "recurso": "pedra", "cor": Color(0.55, 0.55, 0.58)},
}

## Nó de cada galho/pedrinha (o _nearest_station do main mede até a borda pelo hit_radius).
class Item extends Node3D:
	var hit_radius := 0.25


var main
## [{"no": Node3D, "tipo": "galho"/"pedrinha", "volta": float}]
var itens: Array = []


func montar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 7331
	var lista: Array = []
	for i in GALHOS:
		lista.append("galho")
	for i in PEDRINHAS:
		lista.append("pedrinha")
	for tipo in lista:
		for tentativa in 30:
			var dentro: bool = rng.randf() < NO_DENTRO
			var faixa: Vector2 = DENTRO if dentro else FORA
			var a := rng.randf() * TAU
			var d := rng.randf_range(faixa.x, faixa.y)
			var pos := Vector3(cos(a) * d, 0, sin(a) * d)
			if main.em_lago(pos, 1.0) or main.dist_trilha(pos) < 1.6 or not main._livre(pos, 1.4):
				continue
			if main.altura(pos) < -0.5 or main.relevo.inclinacao(pos) > 0.1 or absf(d - main.MURO_RAIO) < 1.2:
				continue
			if dentro and main.vila_arte != null and main.vila_arte.na_rua(pos, 1.6):
				continue
			if not _longe_dos_outros(pos, 2.5):
				continue
			_criar(tipo, pos, rng.randf() * TAU)
			break


func _longe_dos_outros(pos: Vector3, folga: float) -> bool:
	for it in itens:
		if Util.flat_dist(it["no"].global_position, pos) < folga:
			return false
	return true


func _criar(tipo: String, pos: Vector3, giro: float) -> void:
	var n := Item.new()
	n.name = "%s_%d" % [tipo, itens.size()]
	main.add_child(n)
	pos.y = main.altura(pos)
	n.global_position = pos
	n.set_meta("coleta_chao", itens.size())
	if tipo == "galho":
		# galho seco deitado: um pau fino, uma forquilha e duas folhinhas (feito por código, low-poly)
		var g := Node3D.new()
		n.add_child(g)
		g.rotation.y = giro
		var casca := Color(0.56, 0.38, 0.22)
		# dois paus grossos cruzados (de cima, a câmera precisa ler o galho de longe)
		for k in 2:
			var pau := Util.mesh(g, Util.cyl(0.04, 0.06, 1.15 - 0.3 * k, 6), casca.lightened(0.07 * k), Vector3(0.05 * k, 0.06 + 0.05 * k, 0.12 * k))
			pau.rotation = Vector3(0, 0.5 * k, PI * 0.5)
		var ramo := Util.mesh(g, Util.cyl(0.02, 0.035, 0.42, 5), casca, Vector3(0.28, 0.07, 0.12))
		ramo.rotation = Vector3(0, -0.6, PI * 0.5)
		for k in 3:
			var folha := Util.mesh(g, Util.sphere(0.07), Color(0.5, 0.68, 0.28), Vector3(0.45 + 0.05 * k, 0.08, 0.22 + 0.06 * k))
			folha.scale = Vector3(1.0, 0.35, 0.65)
	else:
		# cinza claro: na cor da textura (basalto) a pedrinha sumia no gramado, de longe
		Tripo.tom(Tripo.objeto(n, "nat_pedrinha", Vector3(0.55, 0, 0), giro, 600), 1.0, Color(1.55, 1.55, 1.55))
	itens.append({"no": n, "tipo": tipo, "volta": 0.0})


## Os que estão no chão agora (entram no _nearest_station do main).
func estacoes() -> Array:
	var r: Array = []
	for it in itens:
		if float(it["volta"]) <= 0.0:
			r.append(it["no"])
	return r


## O galho ou pedrinha mais perto (só do `tipo`, se vier um), ou null. Serve à seta do tutorial.
func mais_perto(pos: Vector3, tipo: String = "") -> Node3D:
	var melhor: Node3D = null
	var perto := INF
	for it in itens:
		if float(it["volta"]) > 0.0 or (tipo != "" and it["tipo"] != tipo):
			continue
		var d := Util.flat_dist(it["no"].global_position, pos)
		if d < perto:
			perto = d
			melhor = it["no"]
	return melhor


func eh_estacao(n) -> bool:
	return n != null and n.has_meta("coleta_chao")


func texto_prompt(n) -> String:
	var it: Dictionary = itens[int(n.get_meta("coleta_chao"))]
	var t: Dictionary = TIPOS[it["tipo"]]
	return "F: pegar %s (+1 %s)" % [t["nome"], t["recurso"]]


## Anfitrião (ou solo): alguém pegou.
func interagir(who, n) -> void:
	var i := int(n.get_meta("coleta_chao"))
	var it: Dictionary = itens[i]
	if float(it["volta"]) > 0.0:
		return
	var t: Dictionary = TIPOS[it["tipo"]]
	var pos: Vector3 = n.global_position
	_mostrar(i, false)
	it["volta"] = VOLTA
	Game.coletar(who, String(t["recurso"]), 1)
	Fx.play_em(String(t["recurso"]), pos, -4.0)
	VfxColeta.apanha(main, pos, it["tipo"], String(t["recurso"]), who)
	Fx.float_text(pos, "+1 %s" % t["recurso"], Color(0.9, 0.95, 0.8))
	if main.diario != null:
		main.diario.anotar(who, "coleta", 1)


func _mostrar(i: int, de_pe: bool) -> void:
	var n: Node3D = itens[i]["no"]
	n.visible = de_pe


func _process(delta: float) -> void:
	if Rede.cliente():
		return
	for i in itens.size():
		var it: Dictionary = itens[i]
		if float(it["volta"]) > 0.0:
			it["volta"] = float(it["volta"]) - delta
			if float(it["volta"]) <= 0.0:
				it["volta"] = 0.0
				_mostrar(i, true)


## Coop: índices dos que foram pegos e ainda não voltaram.
func foto() -> Array:
	var l: Array = []
	for i in itens.size():
		if float(itens[i]["volta"]) > 0.0:
			l.append(i)
	return l


func aplicar_rede(pegos: Array) -> void:
	var fora := {}
	for i in pegos:
		fora[int(i)] = true
	for i in itens.size():
		var some := fora.has(i)
		itens[i]["volta"] = 1.0 if some else 0.0
		_mostrar(i, not some)
