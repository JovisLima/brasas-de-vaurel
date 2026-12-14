## Drops no chão: quando um Enfumado cai (por golpe, torre, armadilha, vigia ou mercador), a brasa dele
## fica no chão junto com um orbe de XP, até alguém passar e pegar.
##  - Ímã curto: chegando perto (ÍMÃ m), o drop voa até quem está mais perto.
##  - Brasa: vai para o estoque da vila; quem pegou leva o crédito no diário (coleta).
##  - Orbe de XP: o XP vai para todos os jogadores a até RAIO_XP m do orbe, não só para quem pegou.
##  - Pilhas perto uma da outra se juntam; o que ninguém pega some em VIDA s.
##  - Ao amanhecer, a brasa que sobrou dentro da muralha vai para o estoque (os orbes se apagam).
##  - O tempo também larga coisas: na nevasca brota gelo e na chuva de cinzas cai enxofre, fora da muralha,
##    perto de quem está lá fora. Enfumados da Geleira às vezes largam gelo; os do Campo de Cinzas, enxofre.
## Quem decide é o anfitrião (ou o jogo solo); o convidado só vê os drops pela fotografia rápida.
extends Node

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Modelos = preload("res://scripts/modelos.gd")
## Materiais que caem como punhado de minério (pr_drop_minerio) ou lasca de cristal tingida (pr_drop_cristal).
const MINERIO := ["pedra", "ferro", "obsidiana"]
const CRISTAL := ["gelo", "sal", "brasa", "enxofre", "cristal_eco", "cristal_sal", "cinza", "ambar"]

const IMA := 3.2
const PEGAR := 0.9
const VEL_IMA := 11.0
const RAIO_XP := 18.0
const JUNTAR := 1.6
const VIDA := 150.0
const PISCAR := 20.0
## Cor de cada coisa no chão.
const CORES := {"brasa": Color(1.0, 0.38, 0.05), "gelo": Color(0.35, 0.75, 1.0), "enxofre": Color(0.95, 0.8, 0.05), "xp": Color(0.15, 0.85, 1.0),
	"carne": Color(0.75, 0.3, 0.25), "la": Color(0.92, 0.9, 0.8), "couro": Color(0.55, 0.35, 0.2),
	"pele_neve": Color(0.85, 0.9, 0.95)}
## O que o tempo do dia larga no chão e a cada quantos segundos.
const DO_TEMPO := {"nevasca": "gelo", "chuva_cinzas": "enxofre"}
const TEMPO_INTERVALO := 12.0
const TEMPO_MAX := 24
## O que os Enfumados de cada clima de bioma às vezes largam.
const DO_BIOMA := {"frio": "gelo", "calor": "enxofre"}
const CHANCE_BIOMA := 0.3

var main
## id -> {"no": Node3D, "tipo": "brasa"/"xp", "qtd": int, "vida": float, "alvo": jogador ou null}
var drops := {}
var _proximo := 1
var _tempo_t := 0.0


class Drop extends Node3D:
	var tipo := "brasa"
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var corpo := get_child(0) as Node3D
		if corpo != null:
			corpo.position.y = 0.45 + sin(_t * 3.0) * 0.12
			corpo.rotation.y += delta * 2.0


## Anfitrião: um Enfumado caiu aqui. Larga a brasa e o orbe de XP.
func inimigo_caiu(pos: Vector3, brasa: int, xp: int) -> void:
	if Rede.cliente():
		return
	if brasa > 0:
		largar("brasa", brasa, pos + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)))
	if xp > 0:
		largar("xp", xp, pos + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)))
	var cl: String = main.clima_em(pos)
	if DO_BIOMA.has(cl) and main.rng.randf() < CHANCE_BIOMA:
		largar(DO_BIOMA[cl], 1, pos + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)))


func largar(tipo: String, qtd: int, pos: Vector3) -> void:
	# junta com uma pilha do mesmo tipo que estiver perto
	for id in drops:
		var d: Dictionary = drops[id]
		if d["tipo"] == tipo and d["alvo"] == null and Util.flat_dist(d["no"].global_position, pos) < JUNTAR:
			d["qtd"] = int(d["qtd"]) + qtd
			d["vida"] = VIDA
			_tamanho(d)
			return
	var id := _proximo
	_proximo += 1
	var n := _criar(tipo, pos)
	drops[id] = {"no": n, "tipo": tipo, "qtd": qtd, "vida": VIDA, "alvo": null}
	_tamanho(drops[id])


func _criar(tipo: String, pos: Vector3) -> Node3D:
	var n := Drop.new()
	n.tipo = tipo
	main.add_child(n)
	pos.y = main.altura(pos) if pos.y > -50.0 else pos.y
	n.global_position = pos
	var corpo := Node3D.new()
	n.add_child(corpo)
	var cor: Color = CORES.get(tipo, Color.WHITE)
	if tipo in MINERIO:
		Tripo.objeto(corpo, "pr_drop_minerio", Vector3(0, 0.38, 0), randf() * TAU, 400)
	elif tipo in CRISTAL:
		var lasca := Tripo.objeto(corpo, "pr_drop_cristal", Vector3(0, 0.42, 0), randf() * TAU, 400)
		var mi := Modelos.malha(lasca)
		if mi != null and mi.material_override is StandardMaterial3D:
			var m := mi.material_override as StandardMaterial3D
			m.albedo_color = cor.lightened(0.25)
			m.emission_enabled = true
			m.emission = cor
			m.emission_energy_multiplier = 0.6 if tipo == "brasa" else 0.25
	elif tipo == "gelo":
		for i in 3:
			var a := TAU * i / 3.0
			var cristal := Util.mesh(corpo, Util.box(Vector3(0.12, 0.4, 0.12)), cor, Vector3(cos(a) * 0.1, 0.0, sin(a) * 0.1), 0.3)
			cristal.rotation = Vector3(0.35 * cos(a), 0, 0.35 * sin(a))
	elif tipo != "xp":
		for i in 3:
			var a := TAU * i / 3.0
			Util.mesh(corpo, Util.box(Vector3(0.2, 0.2, 0.2)), cor, Vector3(cos(a) * 0.14, 0.0, sin(a) * 0.14), 0.6 if tipo == "brasa" else 0.25)
	else:
		Util.mesh(corpo, Util.sphere(0.2), cor, Vector3.ZERO, 0.7)
	var luz := OmniLight3D.new()
	luz.light_color = CORES.get(tipo, Color.WHITE)
	luz.omni_range = 2.2
	luz.light_energy = 0.7
	luz.position = Vector3(0, 0.5, 0)
	n.add_child(luz)
	return n


func _tamanho(d: Dictionary) -> void:
	var s := clampf(0.8 + 0.02 * float(d["qtd"]), 0.8, 1.6) if d["tipo"] == "xp" else clampf(0.8 + 0.06 * float(d["qtd"]), 0.8, 1.8)
	d["no"].scale = Vector3.ONE * s


func _jogadores() -> Array:
	return main.get_tree().get_nodes_in_group("players").filter(func(p): return not p.dead)


func _process(delta: float) -> void:
	if main == null or Rede.cliente():
		return
	_largar_do_tempo(delta)
	var apagar: Array = []
	var jog := _jogadores()
	for id in drops:
		var d: Dictionary = drops[id]
		var n: Node3D = d["no"]
		if not is_instance_valid(n):
			apagar.append(id)
			continue
		d["vida"] = float(d["vida"]) - delta
		if float(d["vida"]) <= 0.0:
			apagar.append(id)
			continue
		n.visible = float(d["vida"]) > PISCAR or fmod(float(d["vida"]), 0.5) > 0.2
		var alvo = d["alvo"]
		if alvo == null or not is_instance_valid(alvo) or alvo.dead:
			alvo = null
			var melhor := IMA
			for p in jog:
				# mochila cheia daquele material: o drop fica no chão esperando espaço
				if d["tipo"] != "xp" and Game.cabe(p, String(d["tipo"])) <= 0:
					continue
				var dist := n.global_position.distance_to(p.global_position)
				if dist < melhor:
					melhor = dist
					alvo = p
			d["alvo"] = alvo
		if alvo == null:
			continue
		var para: Vector3 = alvo.global_position + Vector3(0, 0.6, 0) - n.global_position
		if para.length() < PEGAR:
			_pegar(d, alvo)
			apagar.append(id)
			continue
		n.global_position += para.normalized() * minf(para.length(), VEL_IMA * delta)
	for id in apagar:
		_tirar(id)


func _pegar(d: Dictionary, quem) -> void:
	var qtd := int(d["qtd"])
	if d["tipo"] != "xp":
		var tipo: String = d["tipo"]
		var entrou := Game.coletar(quem, tipo, qtd)
		qtd = entrou
		if qtd <= 0:
			return
		main.diario.anotar(quem, "coleta", qtd)
		Fx.float_text(quem.global_position + Vector3(0, 2.2, 0), "+%d %s" % [qtd, Game.NOMES_ESTOQUE.get(tipo, tipo)], Color(CORES.get(tipo, Color.WHITE)).lightened(0.2))
		Fx.play("sal", -12.0, 0.2)
	else:
		var pos: Vector3 = d["no"].global_position
		for p in main.get_tree().get_nodes_in_group("players"):
			if Util.flat_dist(p.global_position, pos) <= RAIO_XP:
				main.progressao.dar_xp(p, qtd)
		Fx.float_text(quem.global_position + Vector3(0, 2.5, 0), "+%d XP" % qtd, Color(0.55, 0.95, 1.0))
		Fx.play("clique", -10.0, 0.3)


## Nevasca e chuva de cinzas: de tempos em tempos brota gelo ou cai enxofre perto de quem está fora da muralha.
func _largar_do_tempo(delta: float) -> void:
	var tipo: String = DO_TEMPO.get(main.tempo.atual, "")
	if tipo == "" or main.is_night or main.state != "playing" or main.preparo:
		return
	_tempo_t -= delta
	if _tempo_t > 0.0:
		return
	_tempo_t = TEMPO_INTERVALO
	var n := 0
	for id in drops:
		if drops[id]["tipo"] == tipo:
			n += 1
	for p in _jogadores():
		if n >= TEMPO_MAX:
			return
		if Util.flat_dist(p.global_position, Vector3.ZERO) < main.MURO_RAIO + 2.0:
			continue
		for t in 6:
			var a: float = main.rng.randf() * TAU
			var pos: Vector3 = p.global_position + Vector3(cos(a), 0, sin(a)) * main.rng.randf_range(5.0, 12.0)
			if main.plateau_at(pos) == null or main.na_nevoa(pos):
				continue
			largar(tipo, 1 + main.rng.randi() % 2, pos)
			n += 1
			break


func _tirar(id) -> void:
	var d: Dictionary = drops.get(id, {})
	drops.erase(id)
	if not d.is_empty() and is_instance_valid(d["no"]):
		d["no"].queue_free()


## Anfitrião, ao amanhecer: a brasa que ficou dentro da muralha vai para o estoque; o resto continua no chão.
func amanhecer() -> void:
	if Rede.cliente():
		return
	var total := 0
	for id in drops.keys():
		var d: Dictionary = drops[id]
		if not is_instance_valid(d["no"]):
			_tirar(id)
			continue
		if Util.flat_dist(d["no"].global_position, Vector3.ZERO) > main.MURO_RAIO + 2.0:
			continue
		if d["tipo"] != "xp":
			Game.add(String(d["tipo"]), int(d["qtd"]))
			if d["tipo"] == "brasa":
				total += int(d["qtd"])
		_tirar(id)
	if total > 0:
		main.hud.toast("Os vigias recolheram %d brasa que ficou no chão da vila." % total)


func limpar() -> void:
	for id in drops.keys():
		_tirar(id)


# ---------------------------------------------------------------- rede (anfitrião → convidados)

func foto() -> Array:
	var r: Array = []
	for id in drops:
		var d: Dictionary = drops[id]
		if is_instance_valid(d["no"]):
			r.append([id, d["tipo"], d["no"].global_position, int(d["qtd"])])
	return r


func aplicar_rede(lista: Array) -> void:
	var vistos := {}
	for it in lista:
		var id := int(it[0])
		vistos[id] = true
		var d: Dictionary = drops.get(id, {})
		if d.is_empty():
			var n := _criar(String(it[1]), it[2])
			d = {"no": n, "tipo": String(it[1]), "qtd": int(it[3]), "vida": VIDA, "alvo": null}
			drops[id] = d
		else:
			d["no"].global_position = d["no"].global_position.lerp(it[2], 0.5)
		d["qtd"] = int(it[3])
		_tamanho(d)
	for id in drops.keys():
		if not vistos.has(id):
			_tirar(id)
