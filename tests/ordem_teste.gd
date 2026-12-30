## A Ordem do Pavio Apagado no mapa de verdade (ordem.gd): quem vem em cada noite, o Sabotador por cima do muro e na tranca,
## o círculo do Abafador, a bênção do Portador, o duelo com a Irmã Calada, a proposta e o fim que ela muda.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/ordem_teste.tscn [-- <partes> semente=<n>]
## Partes: noites cena sabotador abafador portador irma fim
extends "res://tests/barca_teste.gd"

var o


func _run() -> void:
	await get_tree().create_timer(2.0).timeout
	p = main.player
	o = main.ordem
	if main.menu.is_open:
		main.menu.close()
	if main.preparo:
		main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	var partes := Array(OS.get_cmdline_user_args()).filter(func(a): return not a.contains("="))
	for parte in ["noites", "cena", "sabotador", "abafador", "portador", "irma", "fim"]:
		if partes.is_empty() or parte in partes:
			print("== ", parte)
			limpar()
			await get_tree().physics_frame
			await call("_" + parte)
	print("ORDEM OK" if falhas.is_empty() else "ORDEM FALHOU: %d\n  %s" % [falhas.size(), "\n  ".join(falhas)])
	get_tree().quit(0 if falhas.is_empty() else 1)


func _fechar_portoes() -> void:
	for g in get_tree().get_nodes_in_group("portoes"):
		g.sem_tranca = 0.0
		g.definir_aberto(false)


## Aguenta os vigias e o Sino enquanto o teste olha para ele.
func _duro(e) -> void:
	e.max_health = 9000.0
	e.health = 9000.0


func _longe() -> void:
	p.global_position = Vector3(0, main.altura(Vector3(0, 0, 3)) + 0.2, 3)


func _tecla(acao: String) -> void:
	for aperta in [true, false]:
		var ev := InputEventAction.new()
		ev.action = acao
		ev.pressed = aperta
		Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _botao(b: JoyButton, aperta: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b
	ev.pressed = aperta
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await get_tree().process_frame


## O mosaico que conta quem ela é, no fim do dia 19: o mundo para, Espaço adianta, Esc pula, e só então anoitece.
func _cena() -> void:
	var m = main.cenas.mosaico
	main.cenas.forcar = true
	main.is_night = false
	main.day = 18
	main.phase_left = 0.05
	await ate(func(): return main.is_night, 3.0)
	ver(main.is_night and not o.cena.correndo, "na noite 18 a cena não passa")
	limpar()
	main.is_night = false
	main.day = 19
	main.inventario.abrir("inventario")
	main.inventario.fechar()
	main.modo_foto.abrir()
	main.modo_foto.congelado = false
	main.modo_foto._aplicar_congelar()
	ver(main.modo_foto.ativo and not get_tree().paused, "com o modo foto aberto e o mundo andando")
	await _botao(JOY_BUTTON_LEFT_SHOULDER, true)
	main.phase_left = 0.05
	ver(await ate(func(): return m.ativo, 3.0) >= 0.0, "no fim do dia 19 a página abre")
	ver(not main.modo_foto.ativo, "e fecha o modo foto")
	await _tecla("ui_accept")
	ver(m._t < 1.0, "o golpe que estava em curso não passa o quadro (%.1f s)" % m._t)
	await _botao(JOY_BUTTON_LEFT_SHOULDER, false)
	ver(Game._joy_segurados.is_empty(), "o LB solto com a página aberta não fica preso")
	ver(not main.is_night and o.na_luta() == null, "a noite e ela esperam a cena")
	ver(not main.hud.visible and main.camera_cena, "sem HUD, e ninguém anda por baixo dela")
	var onde: Vector3 = p.global_position
	var falta: float = main.phase_left
	Input.action_press("move_right")
	await get_tree().create_timer(1.0).timeout
	Input.action_release("move_right")
	ver(get_tree().paused and p.global_position == onde and main.phase_left == falta, "o mundo fica parado")
	ver(m._filme != null and m._filme.get_child_count() == 5, "o personagem do jogador está no último quadro")
	await _botao(JOY_BUTTON_B, true)
	await _botao(JOY_BUTTON_B, false)
	ver(m._t < 7.0, "o B do controle não pula")
	await _tecla("ui_accept")
	ver(m._t >= 7.0 and m._t < 8.0, "Espaço vai para o segundo quadro (%.1f s)" % m._t)
	await _tecla("inventario")
	ver(not main.inventario.aberto and m.ativo, "as outras teclas não abrem janela")
	await _tecla("pause")
	ver(m._t >= m.QUEIMA_EM, "Esc pula para o fim (%.1f s)" % m._t)
	ver(await ate(func(): return main.is_night, 4.0) >= 0.0, "a página queima e anoitece")
	ver(not m.ativo and not get_tree().paused and not get_viewport().disable_3d, "o mundo volta a andar e a aparecer")
	ver(main.hud.visible and not main.camera_cena, "o HUD e a câmera voltam")
	ver(o.na_luta() != null, "e a Irmã Calada vem")
	limpar()
	main.is_night = false
	main.day = 19
	main.phase_left = 0.05
	await ate(func(): return main.is_night, 2.0)
	ver(main.is_night, "a cena não repete na mesma partida")
	limpar()
	o.cena.passou = false
	main.is_night = false
	main.phase_left = 0.05
	main.cenas.forcar = false
	await ate(func(): return main.is_night, 2.0)
	ver(main.is_night and not o.cena.correndo, "com as cenas desligadas, anoitece direto")
	# de volta ao dia de antes, sem as levas das noites que começaram aqui
	main.levas.clear()
	main.spawn_queue = 0
	main._start_day()
	main.day = 1
	main.phase_left = 9999.0


func _noites() -> void:
	for n in range(1, 20):
		print("   noite %2d: %s" % [n, o.celula(n, 1)])
	ver(o.celula(5, 1).is_empty() and "sabotador" in o.celula(6, 1), "a Ordem começa na noite 6")
	ver(range(1, 21).all(func(n): return main.chefe_da_noite(n) == "" or o.celula(n, 6).is_empty()), "não vem em noite de colosso")
	ver(o.celula(19, 1).is_empty() and o.noite_da_irma(19), "a noite 19 é da Irmã Calada")
	ver(o.celula(13, 4).count("sabotador") == 3, "com quatro jogadores vem mais um Sabotador")
	main.day = 9
	main.is_night = true
	o.na_leva()
	var vieram := get_tree().get_nodes_in_group("enemies").filter(func(e): return o.eh_da_ordem(e) and not e.is_guard).map(func(e): return e.kind)
	ver(vieram.size() == o.celula(9, 1).size(), "na noite 9 vieram %s" % [vieram])


func _sabotador() -> void:
	for v in get_tree().get_nodes_in_group("vigias"):
		v.process_mode = Node.PROCESS_MODE_DISABLED  # visto, os vigias caem em cima dele
	main.day = 6
	main.is_night = true
	_fechar_portoes()
	_longe()
	var rampa: Dictionary = main.relevo.rampas[0]
	var e = main._make_enemy("sabotador", main._no_pe_da_rampa(rampa))
	_duro(e)
	await get_tree().physics_frame
	ver(e.escondido(), "chega escondido")
	var levou := await ate(func(): return e.modo == e.SUBINDO, 40.0)
	ver(levou >= 0.0, "larga a estrada e vai para o muro (%.1f s)" % levou)
	levou = await ate(func(): return e.modo != e.SUBINDO, 14.0)
	ver(levou >= 0.0 and e._dentro_da_vila(e.global_position), "está do lado de dentro (%.1f s)" % levou)
	levou = await ate(func(): return e.modo == e.TRABALHANDO, 14.0)
	ver(levou >= 0.0, "começa a arrancar a tranca (%.1f s)" % levou)
	var g = e.portao
	e.take_hit(5.0, p)
	ver(e.modo == e.A_VISTA and not g.aberto, "um golpe interrompe")
	levou = await ate(func(): return e.modo == e.TRABALHANDO, 20.0)
	ver(levou > 2.0, "volta ao trabalho depois da raiva (%.1f s)" % levou)
	g = e.portao
	levou = await ate(func(): return g.aberto, 10.0)
	ver(levou > 5.0, "o portão abre (%.1f s)" % levou)
	var msg: String = g.alternar(p)
	ver(g.aberto and msg.contains("sem tranca"), msg)
	g.sem_tranca = 0.0
	g.alternar(p)
	ver(not g.aberto, "com a tranca refeita ele fecha")
	ver(e.feito and e.modo == e.A_VISTA, "depois disso ele luta como os outros")
	e.queue_free()
	# derrubado do muro
	_fechar_portoes()
	e = main._make_enemy("sabotador", main._no_pe_da_rampa(rampa))
	_duro(e)
	await ate(func(): return e.modo == e.SUBINDO and e._sobe_t > 0.6, 40.0)
	e.take_hit(5.0, p)
	ver(e.modo == e.A_VISTA and e.stun_left > 0.0 and not e._dentro_da_vila(e.global_position), "um golpe na subida o derruba para fora")
	# torre não vê escondido
	e.modo = e.ESCONDIDO
	ver(e.escondido(), "as torres não o veem escondido")


func _abafador() -> void:
	main.day = 2  # longe do dia de colosso, para nada chegar no meio
	main.is_night = false
	var e = main._make_enemy("abafador", p.global_position + Vector3(6, 0, 0))
	e.speed = 0.0
	e.damage = 0.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	ver(o.silencio_em(p.global_position), "a 6 m o jogador está no círculo")
	p.skill_cd = 10.0
	p.arma_cd = 10.0
	await ate(func(): return false, 2.0)
	ver(absf(10.0 - p.skill_cd - 0.8) < 0.1 and absf(10.0 - p.arma_cd - 0.8) < 0.1, "em 2 s a recarga andou %.2f e a da arma %.2f" % [10.0 - p.skill_cd, 10.0 - p.arma_cd])
	ver(main.EfeitosAtivos.lista(main, p).any(func(x): return x["id"] == "abafado"), "o ícone aparece")
	e.stun(1.0)
	ver(not o.silencio_em(p.global_position), "atordoar quebra o círculo")
	var levou := await ate(func(): return o.silencio_em(p.global_position), 15.0)
	ver(levou > 6.0 and levou < 9.0, "ele o ergue de novo depois de %.1f s" % levou)
	e.queue_free()


func _portador() -> void:
	main.day = 2
	main.is_night = false
	var onde: Vector3 = p.global_position + Vector3(9, 0, 0)
	var a = main._make_enemy("pavio", onde)
	var b = main._make_enemy("portador_cinza", onde + Vector3(2, 0, 0))
	_duro(a)
	_duro(b)
	a.speed = 0.0
	b.speed = 0.0
	a.health = a.max_health * 0.3
	var dano: float = a.damage
	var levou := await ate(func(): return a.health > a.max_health * 0.35, 9.0)
	ver(levou >= 0.0, "cura o irmão ferido (%.1f s): %.0f%%" % [levou, 100.0 * a.health / a.max_health])
	ver(is_equal_approx(a.damage, dano * o.FERVOR), "e o golpe dele fica 25% mais forte")
	b.queue_free()
	levou = await ate(func(): return is_equal_approx(a.damage, dano), 8.0)
	ver(levou > 4.0, "o fervor passa (%.1f s)" % levou)


func _irma() -> void:
	main.day = 19
	main.is_night = false
	_fechar_portoes()
	_longe()
	main._start_night()
	main.levas.clear()
	main.spawn_queue = 0
	main.phase_left = 9999.0
	await get_tree().physics_frame
	var e = o.na_luta()
	ver(e != null, "ela vem na noite 19")
	if e == null:
		return
	print("   vida ", e.max_health, "  dano ", e.damage)
	ver(main.colosso_da_vez() == e and main.faixa_desejada() == "", "tem a barra do chefe e a música para")
	for x in get_tree().get_nodes_in_group("enemies"):
		if x != e and not x.is_guard:
			x._remove()
	var usou := {}
	var olha := func() -> void:
		if e.modo == e.SUMIDA:
			usou["passo"] = true
		if p.calado_left > 0.0:
			usou["calou"] = true
		if e.windup_left > 0.0:
			usou["varrida"] = true
	var levou := await ate(func(): return e._dentro_da_vila(e.global_position), 60.0, olha)
	ver(levou >= 0.0, "atravessa o portão fechado (%.1f s)" % levou)
	await ate(func(): return usou.size() >= 3, 40.0, olha)
	ver(usou.size() >= 3, "usou %s" % [usou.keys()])
	ver(o._mudo == o.MUDO_IRMA, "perto dela o mundo fica mudo")
	p.calado_left = 2.0
	p.skill_cd = 0.0
	p.usar_habilidade("skill")
	ver(p.skill_cd <= 0.0 and not p._golpe_pendente, "calado, a habilidade não sai")
	e.take_hit(e.health - e.max_health * 0.45, p)
	levou = await ate(func(): return e._metade and e._ecos_cd > 1.0, 15.0)
	ver(levou >= 0.0, "na metade da vida vêm os ecos (%.1f s)" % levou)
	await ate(func(): return e.modo == e.LUTA, 3.0)
	e.take_hit(99999.0, p)
	ver(e.modo == e.AJOELHADA and is_instance_valid(e) and o.na_luta() == null, "vencida, ela se ajoelha em vez de morrer")
	ver(Game.unlocks.has(o.VENCIDA) and not e.is_in_group("enemies"), "e a partida se lembra")
	levou = await ate(func(): return main.menu.is_open, 8.0)
	ver(levou > 3.0 and main.menu.title_label.text == o.TITULO, "a proposta abre (%.1f s)" % levou)
	# salvou e voltou no meio da proposta
	main.menu.close()
	o.cancelar()
	e.queue_free()
	o._volta_dela = 2.0
	levou = await ate(func(): return main.menu.is_open, 6.0)
	ver(levou >= 0.0 and is_instance_valid(o.irma) and o.irma.modo == 2, "sem resposta, ela volta para junto do sino e pergunta de novo")
	o.votar(1, true)
	ver(o.calar() and not main.menu.is_open, "voto pelo calar")
	ver(is_instance_valid(o.irma), "ela fica com o grupo")
	ver(o.celula(17, 6).is_empty() and o.quem_vem("pavio") == "enfumado", "a Ordem para de atacar")


func _fim() -> void:
	Game.unlocks.erase(o.TOCAR)
	Game.unlocks[o.VENCIDA] = true
	Game.unlocks[o.CALAR] = true
	main.sem_fim = false
	Game.fragments = 4
	main.day = 20
	main.is_night = false
	main._start_night()
	main.levas.clear()
	main.spawn_queue = 0
	await get_tree().physics_frame
	var c = main.colossus
	ver(c != null and c.kind == "silencio", "o Silêncio sobe do mesmo jeito")
	ver(main.texto_chegada_silencio().contains("badalo"), "o aviso pede para segurar o badalo")
	print("   ", c.bell_action())
	c.shield = 0
	Save.account["finais"] = []
	main.cenas.forcar = true
	c.take_hit(999999.0, p)
	for i in 4:
		if main.state != "won" and is_instance_valid(c):
			c.shield = 0
			c._soltar_sinos_mudos()
			c.take_hit(999999.0, p)
		await get_tree().physics_frame
	ver(main.state == "won", "vitória")
	ver(main.cenas.ativo and main.cenas.tipo == "final_calar", "toca a cena de calar o sino")
	ver(is_instance_valid(main.cenas._fundo), "com as vilas do fundo montadas")
	ver("calar" in Array(Save.account.get("finais", [])) and main.conquistas.tem("calar"), "a conta guarda o final visto")
	main.cenas.pular()
	await get_tree().process_frame
	await get_tree().process_frame
	ver(not is_instance_valid(main.cenas._fundo), "a cena se desmonta ao acabar")
