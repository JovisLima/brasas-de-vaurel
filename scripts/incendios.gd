## Queimadas da chuva de cinzas (enxofre): focos no mato, espalhados pelo mapa, e focos na vila, em casas,
## torres e portões. Encostar no fogo tira vida (o Traje de Brasa protege). Na vila, a torre ou o portão que
## pega fogo perde vida aos poucos até alguém apagar (E, algumas vezes); os moradores ajudam só um pouco
## (brigada.gd). O fogo sozinho nunca derruba nada: para em VIDA_MINIMA.
## Coop: os focos do mato saem da semente e do dia (iguais para todos, nada na rede); os da vila são do
## anfitrião e vão na fotografia lenta (clima_mapa.foto). Dano só no anfitrião.
extends Node3D

const Util = preload("res://scripts/util.gd")
const FogoNoMapa = preload("res://scripts/fogo_no_mapa.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")

## Focos no mato e distância (m) em que as chamas de cada um existem de verdade.
const NO_MATO := 70
const PERTO := 62.0
const MAX_ACESOS := 5
## Vida por segundo que o fogo tira de quem encosta.
const DANO := 4.0
## Fração da vida máxima por segundo que o fogo tira da torre ou do portão, e onde ele para.
const DANO_OBRA := 0.005
const VIDA_MINIMA := 0.25
## Quantas vezes apertar F para apagar um foco.
const BALDES := 4.0
## Vila: quantos focos começam, quantos no máximo e de quanto em quanto tempo surge outro (só de dia).
const VILA_INICIO := 3
const VILA_MAX := 4
const VILA_INTERVALO := 55.0

var main
## Focos do mato: {pos, raio, no (FogoNoMapa ou null)}
var mato: Array = []
var _mato_dia := -1
## Focos da vila: {id, tipo ("casa", "torre", "portao"), pos, giro, casa, vida, raio, no (Foco), alvo}
var vila: Array = []
var _prox_id := 1
var _nova_t := 0.0
var _dano_t := 0.0
var _perto_t := 0.0
var _comecou := false
var _telhados := {}


## Estação do foco: o que o E encontra (main._nearest_station).
class Foco extends Node3D:
	var hit_radius := 1.0
	var id := 0


func _ready() -> void:
	name = "Incendios"
	set_meta("relevo", true)


func _process(delta: float) -> void:
	if main == null or main.clima == null:
		return
	atualizar(delta)


func forca() -> float:
	return smoothstep(0.35, 0.8, main.clima.calor)


func atualizar(delta: float) -> void:
	var f := forca()
	if main.clima.calor > 0.3 and main.tempo.atual == "chuva_cinzas" and _mato_dia != main.day:
		_sortear_mato()
	_perto_t -= delta
	if _perto_t <= 0.0:
		_perto_t = 0.5
		_acender_perto(f)
	for q in mato:
		if q["no"] != null:
			q["no"].definir(f)
	for q in vila:
		q["fogo"].definir(clampf(float(q["vida"]) / BALDES, 0.25, 1.0) * minf(1.0, float(q["idade"]) / 5.0) * maxf(f, 0.05))
		q["idade"] = float(q["idade"]) + delta
	if Rede.cliente():
		return
	if f <= 0.02 or main.state != "playing" or main.preparo:
		if f <= 0.02:
			_comecou = false
			while not vila.is_empty():
				_tirar(vila[0])
		return
	_cuidar_da_vila(delta, f)
	_queimar_gente(delta, f)


# ---------------------------------------------------------------- mato

func _sortear_mato() -> void:
	_mato_dia = main.day
	for q in mato:
		if q["no"] != null:
			q["no"].queue_free()
	mato.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(main.semente), int(main.day), "queimada"])
	var tenta := 0
	while mato.size() < NO_MATO and tenta < NO_MATO * 14:
		tenta += 1
		var raio := rng.randf_range(3.0, 6.0)
		var c := Vector3.ZERO
		if tenta % 5 < 2 or main.regioes.is_empty():
			# em volta da vila, para lá do vão da chapada, e pelo resto do mapa
			var a := rng.randf() * TAU
			var d: float = sqrt(rng.randf_range(0.01, 1.0)) * (main.MAPA_RAIO - 30.0)
			c = Vector3(cos(a), 0, sin(a)) * d
		else:
			# perto de onde se joga: as regiões e os ninhos
			var r: Dictionary = main.regioes[rng.randi() % main.regioes.size()]
			var a := rng.randf() * TAU
			c = r["centro"] + Vector3(cos(a), 0, sin(a)) * rng.randf_range(12.0, 48.0)
		if Util.flat_dist(c, Vector3.ZERO) < main.PLATEAU_RADIUS + 14.0 or main.em_lago(c, raio + 2.0):
			continue
		var pl = main.plateau_at(c)
		if pl == null or String(pl["bioma"]) == "gelo" or main.dist_trilha(c) < raio + 1.5 or main.relevo.inclinacao(c) > 0.35:
			continue
		var livre := true
		for q in mato:
			if Util.flat_dist(q["pos"], c) < 14.0:
				livre = false
				break
		if livre:
			c.y = main.altura(c)
			mato.append({"pos": c, "raio": raio, "no": null})
	_marcar()


## Manda para o chão (clima_mapa) onde ficou queimado: o mato e em volta de cada casa atingida.
func _marcar() -> void:
	var l: Array = []
	for q in mato:
		l.append([q["pos"], q["raio"]])
	for q in vila:
		l.append([q["pos"], float(q["raio"]) + 1.6])
	main.clima.marcar_queimadas(l)


## Só os focos perto do jogador têm chamas; os outros são só a marca no chão.
func _acender_perto(f: float) -> void:
	if main.player == null or not is_instance_valid(main.player):
		return
	var eu: Vector3 = main.player.global_position
	var lista: Array = []
	for q in mato:
		var d := Util.flat_dist(q["pos"], eu)
		if f > 0.01 and d < PERTO:
			lista.append([d, q])
	lista.sort_custom(func(a, b): return a[0] < b[0])
	lista.resize(mini(lista.size(), MAX_ACESOS))
	var acesos: Array = lista.map(func(x): return x[1])
	for q in mato:
		if q["no"] != null and not acesos.has(q):
			q["no"].queue_free()
			q["no"] = null
	for i in acesos.size():
		var q: Dictionary = acesos[i]
		if q["no"] == null:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([q["pos"].x, q["pos"].z])
			var pts: Array = []
			for k in 14:
				var a := rng.randf() * TAU
				var p: Vector3 = q["pos"] + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * float(q["raio"]) * 0.8
				p.y = main.altura(p)
				pts.append([p - q["pos"], rng.randf_range(1.0, 2.6)])
			var n := FogoNoMapa.new()
			add_child(n)
			n.global_position = q["pos"]
			n.montar(pts, float(q["raio"]), i < 2)
			q["no"] = n


# ---------------------------------------------------------------- vila (anfitrião)

func _cuidar_da_vila(delta: float, f: float) -> void:
	if f < 0.25:
		return
	if not _comecou:
		_comecou = true
		_nova_t = VILA_INTERVALO
		# a primeira leva já pega uma torre ou portão e o resto em casas
		_novo_foco("obra")
		while vila.size() < VILA_INICIO and _novo_foco("casa"):
			pass
		if not vila.is_empty():
			main.aviso_para_todos("O enxofre pegou fogo na vila! Chegue perto e aperte {interact} para apagar.", false)
	if not main.is_night:
		_nova_t -= delta
		if _nova_t <= 0.0:
			_nova_t = VILA_INTERVALO
			if vila.size() < VILA_MAX:
				_novo_foco("obra" if main.rng.randf() < 0.5 else "casa")
	for q in vila.duplicate():
		if q["tipo"] == "casa":
			continue
		var a = q["alvo"]
		if not is_instance_valid(a) or a.health <= 0.0:
			_tirar(q)
			continue
		var piso: float = a.max_health * VIDA_MINIMA
		if a.health > piso:
			a.health = maxf(piso, a.health - a.max_health * DANO_OBRA * delta * f)


## Acende um foco novo ("casa" ou "obra" = torre/portão). false se não há onde.
func _novo_foco(onde: String) -> bool:
	var ops: Array = []
	if onde == "obra":
		for s in get_tree().get_nodes_in_group("structures"):
			if s.kind == "torre" and s.health > 0.0:
				ops.append({"tipo": "torre", "pos": s.global_position, "giro": 0.0, "casa": -1, "raio": 1.3, "alvo": s})
		for g in get_tree().get_nodes_in_group("portoes"):
			if g.health > 0.0:
				ops.append({"tipo": "portao", "pos": g.global_position, "giro": g.global_rotation.y, "casa": -1, "raio": 2.4, "alvo": g})
	elif main.vila_arte != null:
		var casas: Array = main.vila_arte.casas
		for i in casas.size():
			if String(casas[i]["tipo"]) == "banca":
				continue
			var t: Dictionary = main.vila_arte.TIPOS[casas[i]["tipo"]]
			ops.append({"tipo": "casa", "pos": casas[i]["pos"], "giro": float(casas[i]["giro"]), "casa": i,
				"raio": maxf(float(t["largura"]), float(t["fundo"])) * 0.5 + 0.2, "alvo": null})
	ops = ops.filter(func(o): return not vila.any(func(q): return Util.flat_dist(q["pos"], o["pos"]) < 1.0))
	if ops.is_empty():
		return false
	var o: Dictionary = ops[main.rng.randi() % ops.size()]
	o["id"] = _prox_id
	_prox_id += 1
	o["vida"] = BALDES
	_por(o)
	return true


## Monta o foco (anfitrião e convidado).
func _por(o: Dictionary) -> void:
	var n := Foco.new()
	n.id = int(o["id"])
	n.hit_radius = float(o["raio"]) + 0.8
	n.add_to_group("fogos")
	add_child(n)
	n.global_position = o["pos"]
	var fogo := FogoNoMapa.new()
	n.add_child(fogo)
	fogo.montar(_pontos_do_foco(o), float(o["raio"]), true)
	fogo.definir(0.0)
	o["no"] = n
	o["fogo"] = fogo
	o["idade"] = 0.0
	vila.append(o)
	_marcar()


func _tirar(q: Dictionary) -> void:
	vila.erase(q)
	if is_instance_valid(q["no"]):
		q["no"].queue_free()


func _pontos_do_foco(o: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(o["id"]), o["tipo"]])
	var pts: Array = []
	var r: float = o["raio"]
	match String(o["tipo"]):
		"casa":
			for p in _telhado(int(o["casa"]), rng, 9):
				pts.append([p - o["pos"], rng.randf_range(1.1, 2.2)])
			for k in 3:
				var a := rng.randf() * TAU
				pts.append([Vector3(cos(a), 0, sin(a)) * r * 1.02, rng.randf_range(0.6, 1.1)])
		"portao":
			var lado := Vector3(1, 0, 0).rotated(Vector3.UP, float(o["giro"]))
			var frente := Vector3(0, 0, 1).rotated(Vector3.UP, float(o["giro"]))
			for k in 9:
				var s := -1.0 if k % 2 == 0 else 1.0
				pts.append([lado * s * rng.randf_range(1.4, 3.6) + frente * rng.randf_range(0.6, 1.1) * (1.0 if k % 3 else -1.0)
					+ Vector3(0, rng.randf_range(0.0, 2.6), 0), rng.randf_range(0.9, 1.8)])
		_:
			for k in 8:
				var a := TAU * k / 8.0 + rng.randf() * 0.5
				pts.append([Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.8, 1.2) + Vector3(0, rng.randf_range(0.0, 2.8), 0), rng.randf_range(0.6, 1.3)])
	return pts


## Pontos sorteados no telhado de uma casa (faces viradas para cima na metade de cima do modelo).
func _telhado(i: int, rng: RandomNumberGenerator, quantos: int) -> Array:
	if not _telhados.has(i):
		var bons := PackedVector3Array()
		var casa: Node = main.vila_arte.get_node_or_null("CasaVila%d" % i)
		if casa != null:
			for m in casa.find_children("*", "MeshInstance3D", true, false):
				var mi := m as MeshInstance3D
				var faces := mi.mesh.get_faces()
				var tg := mi.global_transform
				var topo := (tg * mi.get_aabb()).end.y
				if topo < 2.0:
					continue  # barril, caixote
				for k in range(0, faces.size() - 2, 3):
					var a := tg * faces[k]
					var b := tg * faces[k + 1]
					var c := tg * faces[k + 2]
					var nm := (c - a).cross(b - a)
					if a.y > casa.global_position.y + (topo - casa.global_position.y) * 0.5 and absf(nm.y) > nm.length() * 0.45:
						bons.append((a + b + c) / 3.0)
				break
		_telhados[i] = bons
	var l: PackedVector3Array = _telhados[i]
	var saida: Array = []
	if l.is_empty():
		return saida
	for k in quantos:
		saida.append(l[rng.randi() % l.size()])
	return saida


# ---------------------------------------------------------------- queimar e apagar

func _queimar_gente(delta: float, f: float) -> void:
	_dano_t -= delta
	if _dano_t > 0.0 or f < 0.5:
		return
	_dano_t = 1.0
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or p.mist_left > 0.0 or p.global_position.y < -60.0 or main.protegido(p, "calor"):
			continue
		if no_fogo(p.global_position):
			p.take_damage(DANO)


## Está encostado em alguma chama?
func no_fogo(pos: Vector3) -> bool:
	for q in vila:
		if Util.flat_dist(pos, q["pos"]) < float(q["raio"]) + 0.3:
			return true
	for q in mato:
		if Util.flat_dist(pos, q["pos"]) < float(q["raio"]) * 0.85 and absf(pos.y - q["pos"].y) < 4.0:
			return true
	return false


func estacoes() -> Array:
	return vila.map(func(q): return q["no"])


func eh_estacao(n) -> bool:
	return n is Foco


func texto_prompt(n) -> String:
	for q in vila:
		if q["no"] == n:
			return "F: apagar o fogo (%d%%)" % int(100.0 * (1.0 - float(q["vida"]) / BALDES))
	return ""


## Anfitrião: E de um jogador joga água no foco.
func interagir(_quem, n) -> void:
	for q in vila:
		if q["no"] == n:
			jogar_agua(q, 1.0, true)
			return


## Tira `quanto` da vida do foco. A ajuda dos moradores passa por aqui também, bem fraca.
func jogar_agua(q: Dictionary, quanto: float, com_efeito := false) -> void:
	q["vida"] = float(q["vida"]) - quanto
	var acabou := float(q["vida"]) <= 0.001
	if com_efeito or acabou:
		_chiar(q, acabou)
	if acabou:
		_tirar(q)
		if vila.is_empty():
			main.aviso_para_todos("O fogo da vila foi apagado.", false)


func _chiar(q: Dictionary, acabou: bool = false) -> void:
	Fx.play_em("agua", q["pos"] + Vector3(0, 1.0, 0), -4.0, 0.15)
	Agua.apaga(main, q["pos"], clampf(float(q["raio"]) * 0.8, 0.9, 2.2), acabou)


# ---------------------------------------------------------------- coop

## Convidado: a vida que o fogo pode ter tirado desta torre ou deste portão entre duas fotos lentas (0 = não está em chamas).
## O que passar disso é golpe de monstro (main.aplicar_foto_lenta, muralha.aplicar_vida).
func perda_por_foto(alvo: Node3D) -> float:
	for q in vila:
		if q["tipo"] != "casa" and Util.flat_dist(q["pos"], alvo.global_position) < 1.0:
			return alvo.max_health * DANO_OBRA * 2.0 / Rede.FOTOS_LENTAS_POR_SEG
	return 0.0


func foto() -> Array:
	return vila.map(func(q): return [q["id"], q["tipo"], q["pos"], q["giro"], q["casa"], q["raio"], snappedf(float(q["vida"]), 0.01)])


func aplicar_rede(l: Array) -> void:
	var ids := {}
	for d in l:
		ids[int(d[0])] = d
	for q in vila.duplicate():
		if not ids.has(int(q["id"])):
			_chiar(q, true)
			_tirar(q)
	for id in ids:
		var d: Array = ids[id]
		var achou := false
		for q in vila:
			if int(q["id"]) == id:
				achou = true
				if float(q["vida"]) - float(d[6]) > 0.5:
					_chiar(q)
				q["vida"] = float(d[6])
		if not achou:
			_por({"id": id, "tipo": String(d[1]), "pos": d[2], "giro": float(d[3]), "casa": int(d[4]), "raio": float(d[5]), "vida": float(d[6]), "alvo": null})
