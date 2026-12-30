## Teste do ataque à vila no mapa de verdade: o portão que desaba com monstro comum e os Enfumados da noite
## que continuam atacando de dia, até o último cair, sem ninguém novo.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/ataque_vila.tscn
extends Node

const Util = preload("res://scripts/util.gd")

var main
var falhas: PackedStringArray = []
var avisos: PackedStringArray = []


func _ready() -> void:
	Save.season_path = "user://teste_ataque_temporada.json"
	Save.account_path = "user://teste_ataque_conta.json"
	Save.delete_season()
	Save.account["personagem"] = {"nome": "Teste", "sexo": "f"}
	get_tree().create_timer(240.0, true, false, true).timeout.connect(func():
		print("ATAQUE FALHOU: tempo esgotado")
		get_tree().quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func ver(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", o_que)
	if not cond:
		falhas.append(o_que)


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Espera até `limite` segundos de jogo; devolve quanto levou (-1 se não aconteceu).
func ate(cond: Callable, limite: float) -> float:
	var t := 0.0
	while t < limite:
		if cond.call():
			return t
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return -1.0


func monstros() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.is_queued_for_deletion())


func limpar() -> void:
	for e in monstros():
		e.queue_free()
	await espera(0.1)


func _run() -> void:
	var p = main.player
	await espera(0.3)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.caravana.parar()
	await espera(0.3)
	# sem guardas de acampamento nem bichos, e sem vigias e torres para matar os monstros do teste
	await limpar()
	for v in get_tree().get_nodes_in_group("vigias"):
		v.queue_free()
	main.hud.toast_label.set_meta("relevo", true)
	p.global_position = Vector3(0, main.altura(Vector3.ZERO) + 0.5, 6.0)
	var portoes := get_tree().get_nodes_in_group("portoes")

	# ---- a noite acaba com monstros vivos: ficam todos, e ninguém novo aparece
	main.day = 3
	main._start_night()
	main.menu.close()
	await ate(func(): return monstros().size() >= 12, 15.0)
	ver(main.spawn_queue > 0 or not main.levas.is_empty(), "ainda faltava chegar gente da noite (%d na fila)" % main.spawn_queue)
	for g in portoes:
		g.health = g.max_health * 0.5
	var da_noite := monstros()
	main._start_day()
	await get_tree().process_frame
	await get_tree().process_frame
	ver(not main.is_night and main.day == 4, "amanheceu")
	ver(da_noite.all(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion()), "nenhum dos %d monstros da noite sumiu com o sol" % da_noite.size())
	ver(main.spawn_queue == 0 and main.levas.is_empty(), "nada novo na fila de dia")
	ver(main.vila_sob_ataque() and main.ataque_de_dia == da_noite.size(), "vila sob ataque: %d" % main.ataque_de_dia)
	ver(main._objetivo_da_vez()[0] == "Defenda a vila" and main.faixa_desejada() == "noite", "objetivo e música do ataque")
	ver(main.vila_viva.conserto == -1, "Bento espera o ataque acabar")
	var salvo = Save.load_season()
	ver(salvo is Dictionary and not bool(salvo.get("meio", false)) and salvo["inimigos"].size() == da_noite.size(), "o salvamento do amanhecer guarda os atacantes")

	# ---- de dia continuam: derrubam o portão e chegam ao Sino
	Engine.time_scale = 3.0
	var t := await ate(func(): return portoes.any(func(g): return g.desabado), 90.0)
	ver(t >= 0.0 and not main.is_night, "de dia, monstro comum derruba a portaria inteira (aos %.0f s do dia)" % t)
	ver(main.atacantes().all(func(e): return e in da_noite), "ninguém novo atacando (restam %d de %d)" % [main.atacantes().size(), da_noite.size()])
	var sino0: float = main.bell.health
	t = await ate(func(): return main.bell.health < sino0, 60.0)
	ver(t >= 0.0 and not main.is_night, "passam pelos escombros e batem no Sino (mais %.0f s)" % t)

	Engine.time_scale = 1.0

	# ---- salvar e continuar no meio do ataque, com um portão no chão
	Save.save_season(main, true)
	salvo = Save.load_season()
	var n: int = main.atacantes().size()
	var caidos: Array = portoes.map(func(g): return g.desabado)
	var vidas: Array = portoes.map(func(g): return g.health)
	main._conta_ataque = 5.0  # senão a contagem pode cair neste instante sem ninguém: o ataque acabaria e o Bento sairia
	await limpar()
	for g in portoes:
		g.reerguer()
	main._apply_save(salvo)
	main.menu.close()
	ver(main.atacantes().size() == n and main.vila_sob_ataque() and main.ataque_de_dia == n, "continuar a temporada traz os %d atacantes de volta" % n)
	ver(portoes.map(func(g): return g.desabado) == caidos, "e os portões que estavam no chão")
	var vidas_ok := true
	for i in portoes.size():
		vidas_ok = vidas_ok and absf(portoes[i].health - vidas[i]) < 1.0
	ver(vidas_ok, "e a vida dos que estavam de pé")
	var no_chao = portoes.filter(func(g): return g.desabado)[0]
	ver(not no_chao.portaria.visible and no_chao.ruina.find_children("*", "AnimationPlayer", true, false).all(func(a): return a.is_queued_for_deletion()) \
		and get_tree().get_nodes_in_group("muralha").any(func(m): return m.tombado and m.visual.rotation.x < -1.0), "a ruína volta parada, com o muro já tombado")

	# ---- não dá para reerguer com monstro nos escombros
	for k in ["madeira", "pedra", "brasa", "sal"]:
		Game.add(k, 500)
	var um = main.atacantes()[0]
	um.global_position = no_chao.global_position + no_chao.dir * 2.0
	um.stun(5.0)
	main._repair_muralha()
	ver(no_chao.desabado and main.hud.toast_label.text.begins_with("Há monstros nos escombros"), "monstro nos escombros não deixa reerguer")

	# ---- o último cai: sino, aviso e o Bento vai consertar
	for e in main.atacantes():
		e.take_hit(99999.0, null)
	await ate(func(): return not main.vila_sob_ataque(), 3.0)
	ver(not main.vila_sob_ataque() and main.hud.toast_label.text.begins_with("O último atacante caiu"), "o último atacante cai e o aviso aparece")
	ver(main.faixa_desejada() == "dia" and main._objetivo_da_vez()[0] != "Defenda a vila", "a vila volta ao normal")
	await espera(0.1)
	var v = main.vila_viva
	ver(v.conserto >= 0 and v.conserto_desde > 0.0, "Bento escolhe o portão agora (%d, a partir dos %.0f s do dia)" % [v.conserto, v.conserto_desde])
	await limpar()
	main.tempo.definir("")  # o clima é sorteado, e na chuva de cinzas o Bento não vai ao portão
	Engine.time_scale = 4.0
	var bento = main.moradores.no_de("Bento")
	var salto := 0.0
	var antes: Vector3 = bento.global_position
	var hora0: float = main.phase_left
	while hora0 - main.phase_left < 130.0 and main.vila_viva._feito < v.CONSERTO_TEMPO and not main.is_night:
		await get_tree().process_frame
		salto = maxf(salto, Util.flat_dist(bento.global_position, antes))
		antes = bento.global_position
	Engine.time_scale = 1.0
	var alvo = portoes[v.conserto]
	ver(salto < 0.6, "Bento vai andando, sem pular de lugar (maior passo %.2f m)" % salto)
	ver(not alvo.caido() and v._feito >= v.CONSERTO_TEMPO, "Bento pôs o portão de pé (%.0f%% da vida, %.0f s depois)" % [100.0 * alvo.health / alvo.max_health, hora0 - main.phase_left])

	# ---- quem nasce de dia não vai atacar a vila
	await limpar()
	for g in portoes:
		g.reerguer()
	main.phase_left = main.duracao_dia()
	main.caravana._emboscada(Vector3(70.0, 0, 70.0), 6)
	await espera(6.0)
	var emb := monstros()
	ver(emb.size() == 6 and main.ataque_de_dia == 0 and emb.all(func(e): return e.target == null or not e.target.is_in_group("village")), "emboscada do dia não vai atacar a vila")
	main.phase_left = 0.0
	await ate(func(): return main.is_night, 3.0)
	main.levas.clear()
	main.spawn_queue = 0
	await espera(3.0)
	ver(emb.all(func(e): return not is_instance_valid(e) or not e.emboscada), "de noite a emboscada vai com os outros")

	if falhas.is_empty():
		print("ATAQUE OK")
		get_tree().quit(0)
	else:
		print("ATAQUE FALHOU: ", ", ".join(falhas))
		get_tree().quit(1)
