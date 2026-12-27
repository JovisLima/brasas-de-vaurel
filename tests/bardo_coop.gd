## O Bardo no coop: o convidado toca os três acordes, o dano e a cura saem no anfitrião, as Harmonias chegam aos dois e cada
## um vê o outro com a harpa na mão. Também o rugido do Capitão na tela do convidado. Ver tests/bardo_coop.sh.
extends Node

const PORTA := 24694
const LUGAR := Vector3(-30, 0, 30)

var main
var falhas := 0
var convidado := OS.get_environment("PAPEL") == "convidado"
var _viu_rugir := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_bardo_coop_temporada.json"
	Save.account_path = "user://teste_bardo_coop_conta_%s.json" % ("c" if convidado else "h")
	Save.delete_season()
	Save.account["personagem"] = {"sexo": "f" if convidado else "m", "nome": "Teste"}
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	Save.account["oficio"] = "bardo" if convidado else "fundidor"
	# a classe da partida fica na conta de cada um (progressao.gd)
	Save.account["partidas"] = {} if Rede.partida == "" else {Rede.partida: {"oficio": Save.account["oficio"], "progresso": {}}}
	get_tree().create_timer(300.0, true, false, true).timeout.connect(func():
		print("BARDO FALHOU: tempo esgotado")
		get_tree().quit(2))
	if convidado and Rede.semente == 0:
		while is_inside_tree() and Rede.semente == 0:
			if Rede.modo != "cliente":
				Rede.entrar("127.0.0.1", PORTA)
			await get_tree().create_timer(3.0, true, false, true).timeout
		return  # a semente chegou: o jogo recarrega esta cena
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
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
	print("BARDO OK" if falhas == 0 else "BARDO FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _no_lugar(x: float) -> Vector3:
	var q := LUGAR + Vector3(x, 0, 0)
	return Vector3(q.x, main.altura(q) + 0.3, q.z)


func _limpar(menos = null) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != menos:
			e.queue_free()


# ---------------------------------------------------------------- anfitrião

func _anfitriao() -> void:
	check(Rede.hospedar(PORTA) == OK, "abre a porta")
	await wait(0.3)
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.begin_season()
	main.menu.close()
	main.phase_left = 999.0
	print("HOST pronto")
	check(await ate(func(): return main.remotos.size() == 1, 200.0), "convidado entrou")
	if main.remotos.is_empty():
		_fim()
		return
	var c = main.remotos.values()[0]
	check(await ate(func(): return c.oficio == "bardo", 20.0), "e é o Bardo")
	var p = main.player
	p.global_position = _no_lugar(2.0)
	check(await ate(func(): return c.alvo_pos.distance_to(_no_lugar(0.0)) < 1.5, 30.0), "ele chega perto")
	_limpar()
	p.health = p.max_health * 0.4
	var alvo = main._make_enemy("bruto", _no_lugar(0.0) + Vector3(0, 0, 5.0))
	alvo.set_physics_process(false)
	alvo.max_health = 1e5
	alvo.health = 1e5
	check(await ate(func(): return c.anim_rede.begins_with("golpe:acorde_"), 60.0), "vejo o convidado tocar (%s)" % c.anim_rede)
	check(await ate(func(): return c.corpo.harpa.na_mao(), 5.0), "com a harpa na mão")
	check(await ate(func(): return alvo.health < 1e5, 10.0), "a nota dele acerta o alvo")
	var vida: float = p.health
	check(await ate(func(): return p.health > vida + p.max_health * 0.11, 20.0), "C C D dele me cura (%.0f para %.0f)" % [vida, p.health])
	check(await ate(func(): return p.bardo.ataque_left > 0.0, 30.0), "C C E dele me deixa mais forte")
	check(await ate(func(): return p.bardo.defesa_left > 0.0 and c.bardo.defesa_left > 0.0, 30.0), "C D E dele protege os dois")
	check(alvo.lento_left > 0.0, "a onda do E atrasa o alvo")
	# um Capitão vê os dois
	_limpar()
	await wait(0.6)
	var cap = main._make_enemy("capitao", _no_lugar(1.0) + Vector3(0, 0, 8.0))
	check(await ate(func(): return cap._desafiou, 10.0), "o Capitão ruge")
	await ate(func(): return Rede.convidados().is_empty(), 40.0)
	_fim()


# ---------------------------------------------------------------- convidado

func _process(_delta: float) -> void:
	if not convidado or main == null or main.preparo:
		return
	for e in main.inimigos_rede.values():
		if is_instance_valid(e) and e.kind == "capitao" and e.modelo != null and e.modelo._acao_rig == "rugido":
			_viu_rugir = true


func _apertar(acao: String) -> void:
	Input.action_press(acao)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(acao)


## Toca a sequência pelos botões, esperando cada acorde soar e poder soar de novo.
func _sequencia(letras: String) -> void:
	var p = main.player
	for l in letras:
		await ate(func(): return p.bardo.cd[l] <= 0.0 and not p._golpe_pendente and p.attack_cd <= 0.0, 12.0)
		var antes := [p.bardo.tocados, p.bardo.fechou_n]
		await _apertar(p.bardo.ACAO.find_key(l))
		# o E e o D podem sair junto da Canção e do Refrão, que têm a recarga deles
		check(await ate(func(): return [p.bardo.tocados, p.bardo.fechou_n] != antes, 4.0), "toca o %s" % l.to_upper())


func _convidado() -> void:
	main.menu.close()
	check(await ate(func(): return not main.preparo and not main.ultima_foto_lenta.is_empty(), 60.0), "entra na partida")
	main.menu.close()
	var p = main.player
	check(await ate(func(): return p.oficio == "bardo", 10.0), "como Bardo")
	await wait(1.0)
	p.global_position = _no_lugar(0.0)
	p.facing = Vector3(0, 0, 1)
	p._mira_mouse = false
	check(await ate(func(): return main.inimigos_rede.values().any(func(e): return is_instance_valid(e) and e.health > 9e4), 30.0), "o alvo aparece")
	await _sequencia("ccd")
	await _sequencia("cce")
	check(await ate(func(): return p.bardo.ataque_left > 0.0, 10.0), "a Harmonia de Ataque volta para mim pela fotografia")
	check(p.bardo.forca() > 1.0, "e conta no meu dano")
	await _sequencia("cde")
	check(await ate(func(): return p.bardo.defesa_left > 0.0, 10.0), "a de Defesa também")
	check(await ate(func():
		var ids: Array = main.hud.faixa_efeitos.efeitos.map(func(e): return e["id"])
		return ids.has("harmonia_ataque") and ids.has("harmonia_defesa"), 10.0), "as duas aparecem na faixa de efeitos")
	check(await ate(func(): return _viu_rugir, 20.0), "vejo o Capitão rugir")
	_fim()
