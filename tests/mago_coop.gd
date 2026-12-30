## O Mago nos dois lados do coop: dardo, Roda dos Elementos e Conjunção de um convidado ferem no anfitrião, e cada um vê
## os tiros do outro uma vez só. Os dois lados são esta cena; ver tests/mago_coop.sh.
extends Node

const PORTA := 24694
const LUGAR := Vector3(-30, 0, 30)

var main
var falhas := 0
var convidado := OS.get_environment("PAPEL") == "convidado"
var _tiros := {}       # nome do golpe -> quantos projéteis passaram por esta tela
var _efeitos := {}     # nome do nó -> visto
var _conta := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_mago_temporada.json"
	Save.account_path = "user://teste_mago_conta_%s.json" % ("c" if convidado else "h")
	Save.delete_season()
	Save.account["personagem"] = {"sexo": "f" if convidado else "m", "cabelo": "cabelo_03", "cor": "preto", "pele": "pele2"}
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	Save.account["classes"] = ["mago"]
	Save.account["oficio"] = "mago"
	get_tree().create_timer(300.0, true, false, true).timeout.connect(func():
		print("MAGO COOP FALHOU: tempo esgotado")
		get_tree().quit(2))
	if convidado and Rede.semente == 0:
		while is_inside_tree() and Rede.semente == 0:
			if Rede.modo != "cliente":
				Rede.entrar("127.0.0.1", PORTA)
			await get_tree().create_timer(3.0, true, false, true).timeout
		return  # a semente chegou: o jogo recarrega esta cena
	if convidado:
		var P = load("res://scripts/progressao.gd")
		Save.account["partidas"] = {Rede.partida: {"oficio": "mago", "progresso": {"mago": {"xp": P.xp_total(30), "arvore": ["o1", "o2", "o3"]}}}}
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.child_entered_tree.connect(func(n):
		if _conta and n.get_script() != null and String(n.get_script().resource_path).ends_with("/tiro.gd"):
			_tiros[n.nome] = int(_tiros.get(n.nome, 0)) + 1)
	if convidado:
		_convidado.call_deferred()
	else:
		_anfitriao.call_deferred()


func check(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", "[%s] " % ("convidado" if convidado else "anfitrião"), o_que)
	if not cond:
		falhas += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func ate(cond: Callable, limite: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > limite * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _fim() -> void:
	print("MAGO COOP OK" if falhas == 0 else "MAGO COOP FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _chao(q: Vector3) -> Vector3:
	q.y = main.altura(q) + 0.2
	return q


# ---------------------------------------------------------------- anfitrião

func _anfitriao() -> void:
	check(Rede.hospedar(PORTA) == OK, "abre a porta")
	await wait(0.3)
	main.menu.close()
	main._choose_oficio(main.player, "mago", true)
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 999.0
	print("HOST pronto")
	check(await ate(func(): return main.remotos.size() == 1, 120.0), "o convidado entrou")
	if main.remotos.is_empty():
		_fim()
		return
	var c = main.remotos.values()[0]
	check(await ate(func(): return c.oficio == "mago" and c.nivel == 30 and c.tem_q2(), 30.0), "ele chega de Mago, com a Conjunção aprendida")
	check(c.weapon_id == "cajado_aprendiz" and c.corpo.tem_combo(), "e de cajado na mão")
	main.player.global_position = _chao(Vector3(-40, 0, 20))
	check(await ate(func(): return Vector2(c.global_position.x - LUGAR.x, c.global_position.z - LUGAR.z).length() < 1.0, 30.0), "ele chega ao lugar do teste")
	# o alvo de tudo, parado a 7 m, e outro ao lado para o pulo do raio
	var alvo = _boneco(7.0, 0.0)
	var vizinho = _boneco(7.0, 3.0)
	_conta = true
	check(await ate(func(): return alvo.health < alvo.max_health, 40.0), "o dardo do convidado fere no anfitrião")
	check(alvo.max_health - alvo.health < 60.0, "uma vez só (%.1f)" % (alvo.max_health - alvo.health))
	await _poder(c, alvo, 1, "Bola de Fogo")
	await _poder(c, alvo, 2, "Fileira de Gelo")
	check(await ate(func(): return alvo.estados.ativos.has("gelo") and alvo.stun_left > 0.0, 3.0), "o gelo do convidado prende")
	var v0: float = vizinho.health
	await _poder(c, alvo, 0, "Relâmpago em Cadeia")
	check(await ate(func(): return vizinho.health < v0, 3.0), "o raio pula para o vizinho")
	# a Conjunção cai onde o convidado mirou: no de longe, não no de perto
	var longe = _boneco(11.0, 0.0)
	alvo.global_position = _chao(LUGAR + Vector3(0, 0, 3.0))
	vizinho.global_position = _chao(LUGAR + Vector3(20, 0, 3.0))
	await wait(0.4)
	var perto0: float = alvo.health
	check(await ate(func(): return longe.health < longe.max_health, 30.0), "a Conjunção do convidado cai a 11 m, onde ele mirou")
	await wait(2.2)
	check(alvo.health >= perto0, "e não em quem está perto dele")
	# agora é a vez do anfitrião: o convidado conta os tiros na tela dele
	var p = main.player
	p.global_position = _chao(LUGAR + Vector3(6, 0, 0))
	p.facing = Vector3(0, 0, 1)
	await wait(1.0)
	_tiros.clear()
	for i in 3:
		p.attack_cd = 0.0
		p._attack(false)
		await wait(0.7)
	p.skill_cd = 0.0
	p._use_skill()
	check(p.mago.proximo == 1, "a Roda do anfitrião vira")
	await ate(func(): return Rede.convidados().is_empty(), 60.0)
	_fim()


func _boneco(dist: float, lado: float):
	var e = main._make_enemy("bruto", _chao(LUGAR + Vector3(lado, 0, dist)))
	e.set_physics_process(false)
	e.max_health = 90000.0
	e.health = 90000.0
	return e


func _poder(c, alvo, vez: int, nome: String) -> void:
	var h0: float = alvo.health
	check(await ate(func(): return c.mago.proximo == vez, 30.0), "%s: a Roda do convidado vira aqui também" % nome)
	check(await ate(func(): return h0 - alvo.health > 20.0, 3.0), "%s fere no anfitrião (%.0f)" % [nome, h0 - alvo.health])


# ---------------------------------------------------------------- convidado

func _convidado() -> void:
	main.menu.close()
	var p = main.player
	check(await ate(func(): return not main.preparo and not main.ultima_foto_lenta.is_empty(), 60.0), "entra na partida")
	main.menu.close()
	main.cenas.pular()
	check(await ate(func(): return p.oficio == "mago" and p.nivel == 30 and p.tem_q2(), 15.0), "é o Mago da conta, com a Conjunção")
	check(await ate(func(): return p.weapon_id == "cajado_aprendiz", 20.0), "o cajado chega na mão")
	p.global_position = _chao(LUGAR)
	p.facing = Vector3(0, 0, 1)
	check(await ate(func(): return main.inimigos_rede.values().filter(func(e): return is_instance_valid(e) and e.health > 80000.0).size() >= 2, 40.0), "os alvos do anfitrião aparecem")
	check(await ate(func(): return main.remotos.has(1) and main.remotos[1].oficio == "mago" and main.remotos[1].weapon_id == "cajado_aprendiz", 20.0), "e o anfitrião aparece de cajado")
	await wait(1.0)
	_conta = true
	p.facing = Vector3(0, 0, 1)
	p.attack_cd = 0.0
	p._attack(false)
	await wait(1.5)
	check(_tiros.values() == [1], "o próprio dardo aparece uma vez só (%s)" % _tiros)
	for i in 3:
		_tiros.clear()
		p.global_position = _chao(LUGAR)
		p.facing = Vector3(0, 0, 1)
		p.skill_cd = 0.0
		p._use_skill()
		check(p.mago.proximo == (i + 1) % 3, "a Roda vira na hora")
		await wait(0.5)
		if i == 0:
			check(_tiros == {"bola_de_fogo": 1}, "a própria Bola de Fogo aparece uma vez só (%s)" % _tiros)
		check(p.mago.proximo == (i + 1) % 3, "e a foto do anfitrião não a desvira")
		await wait(8.0)  # a recarga no anfitrião é a de verdade
		check(p.mago.proximo == (i + 1) % 3, "nem depois")
	check(await ate(func(): return main.inimigos_rede.values().filter(func(e): return is_instance_valid(e) and e.health > 80000.0).size() >= 3, 20.0), "o alvo de longe aparece")
	await wait(1.0)
	p.facing = Vector3(0, 0, 1)
	p.mago.mira_dist = 11.0
	p.skill2_cd = 0.0
	p._use_skill2()
	check(p.skill2_cd > 0.0, "a Conjunção sai")
	await wait(3.0)
	_tiros.clear()
	check(await ate(func(): return _tiros.has("bola_de_fogo"), 40.0), "a Bola de Fogo do anfitrião aparece aqui")
	await wait(0.6)
	var dardos := 0
	for k in _tiros:
		if k != "bola_de_fogo":
			dardos += _tiros[k]
	check(dardos >= 3 and int(_tiros["bola_de_fogo"]) == 1, "com os dardos dele, cada um uma vez (%s)" % _tiros)
	check(await ate(func(): return main.remotos[1].mago.proximo == 1, 5.0), "e a Roda dele vira nesta tela: o orbe muda de cor")
	Rede.sair()
	_fim()
