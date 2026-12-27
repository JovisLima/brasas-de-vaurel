## Os mercadores da vila (Ivo, Nena e quem foi resgatado) pegam as armas quando veem um Enfumado dentro
## da vila (ou quando um portão cai): saem da banca, batem nele e voltam para o lugar quando a vila fica limpa.
## Eles têm vida (npc.gd): os Enfumados revidam, e quem cai levanta sozinho depois de um tempo.
## Na chuva ninguém deles luta: estão em casa (abrigo.gd) e quem defende são os vigias.
## Só o anfitrião decide; o convidado recebe a posição, a vida e quem está caído pela foto rápida.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")

const VELOCIDADE := 4.4
const ALCANCE := 1.5
const RECARGA := 1.1
## Até onde cada um se afasta da própria banca atrás de um monstro.
const RAIO_CACA := 22.0
## Quanto tempo depois do último portão de pé eles continuam em guarda.
const GUARDA_DEPOIS := 6.0
## Metros para dentro da muralha que o Enfumado precisa ter passado para eles lutarem.
const DENTRO := 1.5

var main
## Algum portão está caído (ou caiu há pouco): os mercadores estão de guarda.
var ativa := false
var _guarda_left := 0.0
## npc -> {casa, giro, alvo, cd, anim}
var _estado := {}


## Os mercadores, numa ordem fixa (a mesma no anfitrião e no convidado).
func lutadores() -> Array:
	var l: Array = []
	if main == null:
		return l
	for n in [main.ivo, main.nena]:
		if n != null and is_instance_valid(n):
			l.append(n)
	if main.resgates != null:
		var ids: Array = main.resgates.nos.keys()
		ids.sort()
		for id in ids:
			var n = main.resgates.nos[id]
			if is_instance_valid(n) and main.resgates.na_vila.has(String(id)):
				l.append(n)
	return l


func dano_de(n) -> float:
	# dano baixo (pedido de 10/12): eles seguram os Enfumados, quem limpa a vila são os jogadores
	match String(n.kind):
		"ivo":
			return 5.0 + 2.0 * float(main.oficinas["ivo"])
		"nena":
			return 4.0 + 1.5 * float(main.oficinas["nena"])
	return 3.5


func portao_caido() -> bool:
	for g in get_tree().get_nodes_in_group("portoes"):
		if g.caido():
			return true
	return false


## Algum Enfumado (não guarda, não boneco) dentro da muralha.
func inimigo_na_vila() -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_guard or e.kind == "boneco" or float(e.health) <= 0.0:
			continue
		if _dentro(e):
			return true
	return false


## Já passou pelo portão: está do lado de dentro da muralha.
func _dentro(e) -> bool:
	return Util.flat_dist(e.global_position, Vector3.ZERO) < main.MURO_RAIO - DENTRO


func _dados(n) -> Dictionary:
	if not _estado.has(n):
		_estado[n] = {"casa": n.global_position, "giro": n.rotation.y, "alvo": null, "cd": 0.0, "anim": "", "fora": false}
	return _estado[n]


func _modelo(n) -> Node3D:
	if n.visual == null or n.visual.get_child_count() == 0:
		return null
	return n.visual.get_child(0)


func _tocar(n, d: Dictionary, anim: String) -> void:
	if d["anim"] == anim and anim != "attack":
		return
	d["anim"] = anim
	if anim == "attack":
		d["golpes"] = int(d.get("golpes", 0)) + 1
	Modelos.tocar(_modelo(n), anim, 0.05 if anim == "attack" else 0.15)


## Tem Enfumado dentro da muralha? Conferido umas 7 vezes por segundo: passa por todos os monstros do mapa.
var _invadida := false
var _olhar_left := 0.0


func _physics_process(delta: float) -> void:
	if main == null or main.abrigo == null or Rede.cliente():
		return
	# só lutam quando o Enfumado já passou do portão para dentro (pedido de 10/12); portão caído sozinho não basta
	_olhar_left -= delta
	if _olhar_left <= 0.0:
		_olhar_left = 0.15
		_invadida = inimigo_na_vila()
	var caido: bool = _invadida and main.state == "playing" and not main.preparo and not main.fogos.chove()
	if caido:
		_guarda_left = GUARDA_DEPOIS
	else:
		_guarda_left = maxf(0.0, _guarda_left - delta) if not main.fogos.chove() else 0.0
	ativa = caido or _guarda_left > 0.0
	for n in lutadores():
		if main.abrigo.cuida(n):
			continue  # indo para casa, dentro dela ou voltando
		var d := _dados(n)
		if n.get("caido") == true:
			# caído: fica onde caiu até levantar (npc.gd)
			d["alvo"] = null
			d["anim"] = "death"
			continue
		if d["anim"] == "death":
			d["anim"] = ""  # já está de pé: o convidado não pode derrubá-lo de novo
		if float(n.get("levantando_left")) > 0.0:
			continue  # ainda se levantando do chão
		if not d["fora"]:
			# na banca: guarda onde ela está (o jogo pode ter mudado o lugar dele)
			d["casa"] = n.global_position
			d["giro"] = n.rotation.y
			if not ativa:
				continue
		_mover(n, d, delta)


## Todos voltam para a banca na hora (fim da temporada, testes).
func recolher() -> void:
	for n in lutadores():
		var d := _dados(n)
		d["alvo"] = null
		if d["fora"]:
			_na_banca(n, d)


func _na_banca(n, d: Dictionary) -> void:
	n.global_position = d["casa"]
	n.rotation.y = float(d["giro"])
	d["fora"] = false
	n.soltar_banca()
	_tocar(n, d, "idle")


func _vivo(e) -> bool:
	return e != null and is_instance_valid(e) and e.is_in_group("enemies") and float(e.health) > 0.0


func _procurar(casa: Vector3) -> Node3D:
	var melhor: Node3D = null
	var melhor_d := RAIO_CACA
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_guard or e.kind == "boneco":
			continue
		# só quem já entrou na vila: nunca saem pelo portão atrás de monstro
		if not _dentro(e):
			continue
		var dd := Util.flat_dist(e.global_position, casa)
		if dd < melhor_d:
			melhor_d = dd
			melhor = e
	return melhor


func _mover(n, d: Dictionary, delta: float) -> void:
	d["cd"] = float(d["cd"]) - delta
	if ativa and not _vivo(d["alvo"]):
		d["alvo"] = _procurar(d["casa"])
	elif not ativa:
		d["alvo"] = null
	var destino: Vector3 = d["casa"]
	var alvo = d["alvo"]
	if _vivo(alvo) and _dentro(alvo):
		destino = alvo.global_position
	else:
		d["alvo"] = null
		alvo = null
	var to: Vector3 = destino - n.global_position
	to.y = 0.0
	var dist: float = to.length()
	if alvo != null:
		dist -= float(alvo.hit_radius)
	var parado: bool = alvo != null and dist <= ALCANCE
	var corpo = main.multidao.entrar(n)
	corpo.firme = parado or (alvo == null and not d["fora"])
	if not parado and dist > 0.15:
		# nunca passam da muralha
		destino.y = float(d["casa"].y)
		var lim: float = main.MURO_RAIO - 2.5
		if Vector2(destino.x, destino.z).length() > lim:
			destino = destino.normalized() * lim
		n.prender_banca()
		d["fora"] = true
		# em volta das casas e uns dos outros (multidao.gd); quem não acha lugar em volta do monstro espera olhando
		main.multidao.andar(corpo, destino, VELOCIDADE, delta)
		var v: Vector2 = corpo.vel
		var anda := v.length() > 0.6
		var olha: Vector3 = Vector3(v.x, 0, v.y) if anda else to
		n.rotation.y = lerp_angle(n.rotation.y, Util.yaw_for(olha.normalized()), minf(10.0 * delta, 1.0))
		_tocar(n, d, "run" if anda else "idle")
	elif alvo != null:
		if to.length() > 0.05:
			n.prender_banca()
			n.rotation.y = lerp_angle(n.rotation.y, Util.yaw_for(to.normalized()), 10.0 * delta)
		if float(d["cd"]) <= 0.0:
			d["cd"] = RECARGA
			_tocar(n, d, "attack")
			alvo.take_hit(dano_de(n), n)
			Inimigos.golpe_amigo(main, alvo.global_position + Vector3(0, 1.0, 0), n.global_position)
	else:
		# chegou de volta na banca
		if d["fora"]:
			_na_banca(n, d)


## Algum mercador está fora da banca, lutando ou voltando.
func em_combate() -> bool:
	for n in _estado:
		if is_instance_valid(n) and not main.abrigo.cuida(n) and (_estado[n]["alvo"] != null or _estado[n]["fora"]):
			return true
	return false


## Coop: posição e animação de cada mercador para a foto rápida.
func foto() -> Array:
	var l: Array = []
	for n in lutadores():
		var d := _dados(n)
		l.append([n.global_position, n.rotation.y, d["anim"], n.health, n.max_health, n.get("caido") == true, int(d.get("golpes", 0))])
	return l


func aplicar_rede(dados: Array) -> void:
	var l := lutadores()
	for i in mini(l.size(), dados.size()):
		var n = l[i]
		var d := _dados(n)
		var r: Array = dados[i]
		# indo para casa ou dentro dela: a posição vem da foto do abrigo
		var na_rua: bool = not main.abrigo.cuida(n)
		if na_rua:
			if Util.flat_dist(r[0], d["casa"]) > 0.3:
				n.prender_banca()
			else:
				n.soltar_banca()
			n.global_position = r[0]
			n.rotation.y = float(r[1])
		if r.size() >= 6:
			n.max_health = float(r[4])
			n.health = float(r[3])
			if bool(r[5]) != bool(n.caido):
				if bool(r[5]):
					n.cair()
				else:
					n.levantar()
				d["anim"] = ""
			if bool(r[5]):
				continue
		# batendo sem parar o nome da animação não muda: quem avisa cada golpe é a conta deles
		var bateu: bool = r.size() > 6 and String(r[2]) == "attack" and int(r[6]) != int(d.get("golpes", 0))
		if na_rua and String(r[2]) != "" and float(n.get("levantando_left")) <= 0.0 and (String(r[2]) != d["anim"] or bateu):
			_tocar(n, d, String(r[2]))
			if r.size() > 6:
				d["golpes"] = int(r[6])
