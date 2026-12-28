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
## O visual é uma orbe de luz com o símbolo da coisa girando dentro (orbe_vfx.gd).
extends Node

const Util = preload("res://scripts/util.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")

const IMA := 3.2
const PEGAR := 0.9
const VEL_IMA := 11.0
const RAIO_XP := 18.0
const JUNTAR := 1.6
const VIDA := 150.0
const PISCAR := 20.0
## No convidado: a orbe que sumiu a até isto de um jogador foi pega por ele (o resto se apagou sozinho).
const PEGOU_PERTO := 2.4
## Som de cada coisa ao ser pega; o que não está aqui usa o das coisas comuns.
const SOM := {"xp": "orbe_xp", "brasa": "orbe_brasa", "enxofre": "orbe_brasa", "fio": "orbe_brasa", "ambar": "orbe_brasa", "gelo": "orbe_cristal", "sal": "orbe_cristal",
	"cristal_sal": "orbe_cristal", "cristal_eco": "orbe_cristal", "obsidiana": "orbe_cristal", "cinza": "orbe_cristal", "escama": "orbe_cristal"}
## Pegando uma atrás da outra o som sobe por esta escala; volta ao começo depois de NOTA_PAUSA s sem pegar nada.
const NOTAS := [1.0, 1.122, 1.26, 1.498, 1.682, 2.0]
const NOTA_PAUSA := 1.1
## O que o tempo do dia larga no chão e a cada quantos segundos.
const DO_TEMPO := {"nevasca": "gelo", "chuva_cinzas": "enxofre"}
const TEMPO_INTERVALO := 12.0
const TEMPO_MAX := 24
## O que os Enfumados de cada clima de bioma às vezes largam.
const DO_BIOMA := {"frio": "gelo", "calor": "enxofre"}
const CHANCE_BIOMA := 0.3

var main
## id -> {"no": Node3D, "tipo": "brasa"/"xp", "qtd": int, "vida": float, "alvo": jogador ou null, "de": bicho que largou}
var drops := {}
var _proximo := 1
var _tempo_t := 0.0
var _nota := 0
var _nota_ms := 0


class Drop extends Node3D:
	var tipo := "brasa"
	var orbe: Node3D
	## Convidado: para onde a fotografia diz que ela foi (INF = quem move é o anfitrião, direto).
	var destino := Vector3.INF

	func _process(delta: float) -> void:
		if destino != Vector3.INF:
			global_position = global_position.lerp(destino, 1.0 - exp(-14.0 * delta))
		orbe.andou(delta)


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


## `de`: o bicho que largou ("lobo"), para o aviso dizer de quem é a carne ou o couro.
func largar(tipo: String, qtd: int, pos: Vector3, de: String = "") -> void:
	if not Game.DO_BICHO.has(tipo):
		de = ""
	# junta com uma pilha do mesmo tipo que estiver perto
	for id in drops:
		var d: Dictionary = drops[id]
		if d["tipo"] == tipo and d["de"] == de and d["alvo"] == null and Util.flat_dist(d["no"].global_position, pos) < JUNTAR:
			d["qtd"] = int(d["qtd"]) + qtd
			d["vida"] = VIDA
			_tamanho(d)
			d["no"].orbe.crescer()
			return
	var id := _proximo
	_proximo += 1
	var n := _criar(tipo, pos)
	drops[id] = {"no": n, "tipo": tipo, "qtd": qtd, "vida": VIDA, "alvo": null, "de": de}
	_tamanho(drops[id])


func _criar(tipo: String, pos: Vector3) -> Node3D:
	var n := Drop.new()
	n.tipo = tipo
	main.add_child(n)
	pos.y = main.altura(pos) if pos.y > -50.0 else pos.y
	n.global_position = pos
	n.orbe = OrbeVfx.criar(n, tipo)
	n.orbe.nascer()
	return n


func _tamanho(d: Dictionary) -> void:
	var s := clampf(0.8 + 0.02 * float(d["qtd"]), 0.8, 1.6) if d["tipo"] == "xp" else clampf(0.8 + 0.06 * float(d["qtd"]), 0.8, 1.8)
	d["no"].scale = Vector3.ONE * s


## A bolha estoura em quem pegou, em todas as máquinas. Quem pega ouve o som inteiro, subindo de nota quando pega
## várias seguidas; o dos outros vem de onde eles estão.
func _mostrar_pega(tipo: String, pos: Vector3, escala: float, quem) -> void:
	OrbeVfx.estourar(main, pos + Vector3(0, OrbeVfx.ALTO * escala, 0), tipo, escala, quem)
	var som: String = SOM.get(tipo, "orbe_coisa")
	if quem != main.player:
		Fx.play_em(som, pos, -10.0, 0.06)
		return
	var agora := Time.get_ticks_msec()
	_nota = _nota + 1 if agora - _nota_ms < int(NOTA_PAUSA * 1000.0) else 0
	_nota_ms = agora
	Fx.play(som, -8.0, 0.0, NOTAS[mini(_nota, NOTAS.size() - 1)])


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
			if _pegar(d, alvo):
				_mostrar_pega(d["tipo"], n.global_position, n.scale.x, alvo)
				d["pega"] = true
			apagar.append(id)
			continue
		n.global_position += para.normalized() * minf(para.length(), VEL_IMA * delta)
	for id in apagar:
		_tirar(id)


## Devolve se alguma coisa entrou (mochila cheia não leva nada).
func _pegar(d: Dictionary, quem) -> bool:
	var qtd := int(d["qtd"])
	if d["tipo"] != "xp":
		var tipo: String = d["tipo"]
		var entrou := Game.coletar(quem, tipo, qtd)
		qtd = entrou
		if qtd <= 0:
			return false
		main.diario.anotar(quem, "coleta", qtd)
		Fx.float_text(quem.global_position + Vector3(0, 2.2, 0), "+%d %s" % [qtd, _nome(tipo, String(d["de"]))], OrbeVfx.cor_de(tipo).lightened(0.2))
	else:
		var pos: Vector3 = d["no"].global_position
		for p in main.get_tree().get_nodes_in_group("players"):
			if Util.flat_dist(p.global_position, pos) <= RAIO_XP:
				main.progressao.dar_xp(p, qtd)
		Fx.float_text(quem.global_position + Vector3(0, 2.5, 0), "+%d XP" % qtd, Color(0.55, 0.95, 1.0))
	return true


static func _nome(tipo: String, de: String) -> String:
	return "%s de %s" % [Game.DO_BICHO[tipo], de] if de != "" else String(Game.NOMES_ESTOQUE.get(tipo, tipo))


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
	if d.is_empty() or not is_instance_valid(d["no"]):
		return
	if d.get("pega", false):
		d["no"].queue_free()
	else:
		d["no"].orbe.murchar(d["no"])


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
			d = {"no": n, "tipo": String(it[1]), "qtd": int(it[3]), "vida": VIDA, "alvo": null, "de": ""}
			drops[id] = d
		elif int(it[3]) > int(d["qtd"]):
			d["no"].orbe.crescer()
		d["no"].destino = it[2]
		d["qtd"] = int(it[3])
		_tamanho(d)
	for id in drops.keys():
		if vistos.has(id):
			continue
		var d: Dictionary = drops[id]
		if is_instance_valid(d["no"]):
			# sumiu colada em alguém: foi pega
			var onde: Vector3 = d["no"].destino
			for p in _jogadores():
				if onde.distance_to(p.global_position + Vector3(0, 0.6, 0)) < PEGOU_PERTO:
					_mostrar_pega(d["tipo"], onde, d["no"].scale.x, p)
					d["pega"] = true
					break
		_tirar(id)
