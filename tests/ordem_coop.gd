## A Ordem do Pavio Apagado pelos olhos do convidado: o Sabotador (escondido, no muro, na tranca), o círculo do Abafador, o
## duelo com a Irmã Calada, o voto dele na proposta e a cena do final. Os dois lados são esta cena; ver tests/ordem_coop.sh.
extends Node

const PORTA := 24698

var main
var falhas := 0
var convidado := OS.get_environment("PAPEL") == "convidado"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_ordem_temporada_%s.json" % ("c" if convidado else "h")
	Save.account_path = "user://teste_ordem_conta_%s.json" % ("c" if convidado else "h")
	Save.delete_season()
	Save.account["personagem"] = {"sexo": "f" if convidado else "m", "nome": "Teste"}
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	get_tree().create_timer(300.0, true, false, true).timeout.connect(func():
		print("ORDEM COOP FALHOU: tempo esgotado")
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


## Espera `cond` por até `limite` s. Devolve quanto esperou, ou -1.
func ate(cond: Callable, limite: float) -> float:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > limite * 1000.0:
			return -1.0
		await get_tree().process_frame
	return (Time.get_ticks_msec() - t0) / 1000.0


func _fim() -> void:
	print("ORDEM COOP OK" if falhas == 0 else "ORDEM COOP FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


## No convidado: o inimigo `kind` que chegou pela rede (nulo se não há).
func _da_rede(kind: String):
	for e in main.inimigos_rede.values():
		if is_instance_valid(e) and e.kind == kind and not e.is_queued_for_deletion():
			return e
	return null


func _some_com_todos() -> void:
	main.levas.clear()
	main.spawn_queue = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.kind != "irma_calada" and not (e.is_colossus):
			e._remove()


func _duro(e) -> void:
	e.max_health = 9000.0
	e.health = 9000.0


func _anfitriao() -> void:
	check(Rede.hospedar(PORTA) == OK, "abre a porta")
	await wait(0.3)
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	check(await ate(func(): return main.remotos.size() == 1, 200.0) >= 0.0, "convidado entrou")
	await wait(6.0)
	main.tempo.definir("")
	main.day = 6
	main.is_night = true
	for v in get_tree().get_nodes_in_group("vigias"):
		v.process_mode = Node.PROCESS_MODE_DISABLED
	for g in get_tree().get_nodes_in_group("portoes"):
		g.definir_aberto(false)
	var portao = get_tree().get_nodes_in_group("portoes")[0]
	# já no alto, perto do portão
	var s = main._make_enemy("sabotador", portao.dir * 32.0 + Vector3(0, main.altura(portao.dir * 32.0) + 0.2, 0))
	_duro(s)
	check(await ate(func(): return s.feito, 60.0) >= 0.0, "o Sabotador abre o portão")
	await wait(1.5)
	s._remove()
	var amigo = main.remotos.values()[0]
	var ab = main._make_enemy("abafador", amigo.global_position + Vector3(4, 0.2, 0))
	_duro(ab)
	ab.speed = 0.0
	ab.damage = 0.0
	await wait(3.0)
	amigo.skill_cd = 10.0
	await wait(2.0)
	check(amigo.skill_cd > 8.7 and amigo.skill_cd < 9.6, "a recarga do convidado anda devagar no círculo (%.2f em 2 s)" % (10.0 - amigo.skill_cd))
	await wait(1.0)
	ab._remove()
	# a noite 19, com ela já ao lado do convidado
	main.is_night = false
	main.day = 19
	main.cenas.forcar = true
	main._anoitecer()
	main.cenas.forcar = false
	var m = main.cenas.mosaico
	check(m.ativo and m._filme.get_child_count() == 6, "o mosaico abre com os dois jogadores no último quadro")
	await wait(1.0)
	m.pular()
	await wait(1.5)
	check(m.ativo and get_tree().paused and not main.is_night, "quem pula espera o amigo, com o mundo parado")
	check(await ate(func(): return main.is_night, 15.0) >= 0.0, "o amigo terminou: a página queima e anoitece")
	check(not m.ativo and not get_tree().paused, "o mundo volta a andar")
	main.phase_left = 9999.0
	_some_com_todos()
	var e = main.ordem.na_luta()
	check(e != null and e.max_health > 1600.0, "a Irmã Calada vem, com vida de dois jogadores (%.0f)" % (e.max_health if e != null else 0.0))
	e.global_position = amigo.global_position + Vector3(6, 0.2, 0)
	e._cala_cd = 1.0
	e._passo_cd = 4.0
	await wait(16.0)
	e.take_hit(e.health - e.max_health * 0.4, main.player)
	await wait(8.0)
	await ate(func(): return e.modo == e.LUTA, 5.0)
	e.take_hit(99999.0, main.player)
	check(await ate(func(): return main.ordem.aberta, 10.0) >= 0.0, "a proposta abre")
	main.ordem.votar(1, true)
	check(await ate(func(): return main.ordem.calar(), 25.0) >= 0.0, "com os dois votos, o grupo cala o sino")
	await wait(3.0)
	# a Noite Final
	Game.fragments = 4
	main.is_night = false
	main.day = 20
	main._start_night()
	main.levas.clear()
	main.spawn_queue = 0
	await wait(2.0)
	for i in 5:
		if main.state != "won" and is_instance_valid(main.colossus):
			main.colossus.shield = 0
			main.colossus._soltar_sinos_mudos()
			main.colossus.take_hit(9999999.0, main.player)
		await wait(0.2)
	check(main.state == "won", "vitória")
	await ate(func(): return Rede.convidados().is_empty(), 60.0)
	_fim()


func _convidado() -> void:
	main.menu.close()
	main.cenas.forcar = true
	check(await ate(func(): return not main.preparo and not main.ultima_foto_lenta.is_empty(), 60.0) >= 0.0, "entra na partida")
	var p = main.player
	check(await ate(func(): return _da_rede("sabotador") != null, 60.0) >= 0.0, "o Sabotador chega ao convidado")
	var s = _da_rede("sabotador")
	var malha: GeometryInstance3D = s.visual.find_children("*", "GeometryInstance3D", true, false)[0]
	check(s.modo == 0 and malha.transparency > 0.5, "escondido (transparência %.2f)" % malha.transparency)
	check(await ate(func(): return is_instance_valid(s) and s.modo == 2, 40.0) >= 0.0 and malha.transparency == 0.0, "aparece quando sobe o muro")
	check(await ate(func(): return is_instance_valid(s) and s.modo == 3, 30.0) >= 0.0, "arranca a tranca")
	check(await ate(func(): return get_tree().get_nodes_in_group("portoes")[0].aberto, 15.0) >= 0.0, "e o portão se abre")
	check(await ate(func(): return main.ordem.silencio_em(p.global_position), 20.0) >= 0.0, "está no círculo do Abafador")
	var m = main.cenas.mosaico
	check(await ate(func(): return m.ativo, 30.0) >= 0.0, "o mosaico abre no convidado")
	check(m.espera_grupo and m._filme.get_child_count() == 6 and get_tree().paused, "com os dois jogadores e o mundo parado")
	await wait(5.0)
	check(m.ativo and m._t < m.QUEIMA_EM, "a página dele não acaba porque o anfitrião pulou")
	main.ordem.cena._resta = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	check(m._solta, "no limite de tempo o convidado segue sem esperar a ordem do anfitrião")
	check(await ate(func(): return not m.ativo, 6.0) >= 0.0 and not get_tree().paused, "os dois viram: ela queima e o jogo volta")
	check(await ate(func(): return main.ordem.na_luta() != null, 30.0) >= 0.0, "a Irmã Calada chega")
	var irma = main.ordem.na_luta()
	check(main.colosso_da_vez() == irma, "com a barra de vida dela")
	var viu := {}
	await ate(func():
		if irma.modo == 1:
			viu["sumida"] = true
		if p.calado_left > 0.0:
			viu["calado"] = true
		if main.ordem._mudo > 0.0:
			viu["mudo"] = true
		return viu.size() == 3, 25.0)
	check(viu.size() == 3, "vê o passo dela, fica calado e o mundo emudece %s" % [viu.keys()])
	check(await ate(func(): return irma.modo == 2, 30.0) >= 0.0, "ela se ajoelha")
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text == main.ordem.TITULO, 12.0) >= 0.0, "a proposta chega ao convidado")
	check(main.conquistas.tem("irma_calada"), "e a conquista do duelo")
	var texto: String = main.menu.info.text
	await wait(2.2)
	check(main.menu.info.text != texto, "a contagem da votação anda no menu dele")
	for b in main.menu.list.find_children("*", "Button", true, false):
		if b.text.begins_with("Calar") or b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with("Calar")):
			b.pressed.emit()
			break
	check(await ate(func(): return main.ordem.calar(), 10.0) >= 0.0, "a escolha do grupo chega")
	check(is_instance_valid(irma) and not irma.is_queued_for_deletion(), "ela fica com o grupo")
	check(await ate(func(): return main.cenas.ativo and main.cenas.tipo == "final_calar", 30.0) >= 0.0, "o convidado vê a cena de calar o sino")
	check("calar" in Array(Save.account.get("finais", [])) and main.conquistas.tem("calar"), "e o final fica na conta dele")
	_fim()
