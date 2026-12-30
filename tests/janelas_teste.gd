## Teste das janelas do HUD: melhorias (embaixo do objetivo) e eventos (embaixo do relógio). Com tela, também tira fotos.
## godot --headless --path . res://tests/janelas_teste.tscn            ("JANELAS OK")
## godot --path . --rendering-driver opengl3 res://tests/janelas_teste.tscn -- <pasta das fotos>
extends Node

const Melhorias = preload("res://scripts/melhorias_prontas.gd")
const Eventos = preload("res://scripts/eventos_ativos.gd")
const Tema = preload("res://scripts/tema.gd")
const Idioma = preload("res://scripts/idioma.gd")

var main
var pasta := ""
var falhas: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://janelas_temporada.json"
	Save.account_path = "user://janelas_conta.json"
	Save.account["tutorial"] = true
	Save.account["classes"] = ["fundidor"]
	Save.account["oficio"] = "fundidor"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func check(cond: bool, oque: String) -> void:
	print("  ok   " if cond else "  FALHA ", oque)
	if not cond:
		falhas.append(oque)


func _acha(l: Array, id: String) -> Dictionary:
	for e in l:
		if Tema.tex(String(e["icone"])) == null:
			check(false, "ícone existe: " + String(e["icone"]))
	for e in l:
		if e["id"] == id:
			return e
	return {}


func melhoria(id: String) -> Dictionary:
	main.avisos_obras.atualizar()
	return _acha(Melhorias.lista(main, main.player), id)


func evento(id: String) -> Dictionary:
	return _acha(Eventos.lista(main), id)


func foto(nome: String) -> void:
	if pasta == "":
		return
	main.hud.show_message("", 0.01)
	await espera(0.3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


## Leva o mouse até o ícone e espera os detalhes.
func passar_mouse(j, id: String) -> void:
	await espera(0.6)
	var ponto: Vector2 = j.lugar_na_tela(j._indice(id)).get_center()
	Input.warp_mouse(get_viewport().get_screen_transform() * ponto)
	var ev := InputEventMouseMotion.new()
	ev.position = ponto
	ev.global_position = ponto
	get_viewport().push_input(ev, true)
	await espera(0.3)


func dentro(c: Control) -> bool:
	return get_viewport().get_visible_rect().encloses(c.get_global_rect())


func botao(b: int, sim: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b as JoyButton
	ev.pressed = sim
	Input.parse_input_event(ev)
	await espera(0.1)


func alt(sim: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_ALT
	ev.pressed = sim
	Input.parse_input_event(ev)
	await espera(0.5)


func ids(j) -> Array:
	return j.itens.map(func(e): return e["id"])


func clicar(id: String) -> void:
	var j = main.hud.janela_melhorias
	await get_tree().process_frame
	var ponto: Vector2 = j.lugar_na_tela(j._indice(id)).get_center()
	# mover primeiro: a janela lê o lugar do mouse, e não o do clique
	var ev := InputEventMouseMotion.new()
	ev.position = get_viewport().get_screen_transform() * ponto
	ev.global_position = ev.position
	Input.parse_input_event(ev)
	Input.warp_mouse(ev.position)
	for aperta in [true, false]:
		var c := InputEventMouseButton.new()
		c.button_index = MOUSE_BUTTON_LEFT
		c.button_mask = MOUSE_BUTTON_MASK_LEFT if aperta else 0
		c.pressed = aperta
		c.position = ev.position
		c.global_position = ev.position
		Input.parse_input_event(c)
		await espera(0.08)


func tecla(k: int, sim: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = k as Key
	ev.pressed = sim
	Input.parse_input_event(ev)
	await espera(0.08)


func longe_do(ponto: Vector3) -> float:
	return Vector2(main.foco_da_camera().x - ponto.x, main.foco_da_camera().z - ponto.z).length()


## Clique no ícone: a câmera vai até a obra e volta (scripts/espiada.gd).
func _espiada(p, jm) -> void:
	var es = main.espiada
	p.velocity = Vector3.ZERO
	await espera(0.6)
	check(jm.itens.all(func(e): return e["id"] == "arvore" or not e["onde"].is_empty() and e["onde"].all(es._existe)), "toda melhoria tem um lugar: %s" % str(ids(jm)))
	var antes: Vector3 = p.global_position
	await clicar("sino")
	check(es.ativa and p.carga < 0.0 and not p._golpe_pendente, "o clique no Sino-Brasa leva a câmera e não vira golpe")
	await espera(2.0)
	check(longe_do(main.bell.global_position) < 0.5, "a câmera chega ao Sino-Brasa (%.1f m)" % longe_do(main.bell.global_position))
	await foto("10_clique_sino")
	await espera(3.0)
	check(not es.ativa and longe_do(p.global_position) < 0.5 and p.global_position.distance_to(antes) < 0.5, "e volta sozinha")
	# quatro portões: cada clique mostra outro
	var vistos := {}
	for i in 4:
		await clicar("portao")
		await espera(1.6)
		for g in get_tree().get_nodes_in_group("portoes"):
			if longe_do(g.global_position) < 0.5:
				vistos[g] = true
		if i == 1:
			await foto("11_clique_portao")
	check(vistos.size() == 4, "quatro cliques mostram os quatro portões (%d)" % vistos.size())
	# andar devolve depressa
	await tecla(KEY_D, true)
	await espera(0.6)
	check(not es.ativa, "andar traz a câmera de volta")
	await tecla(KEY_D, false)
	# atacar devolve na hora
	await clicar("barcos")
	await espera(2.0)
	check(longe_do(p.global_position) > 40.0, "o cais, longe da vila (%.0f m)" % longe_do(p.global_position))
	await foto("12_clique_cais")
	await tecla(KEY_SPACE, true)
	check(not es.ativa and longe_do(p.global_position) < 1.5, "atacar traz a câmera na hora")
	await tecla(KEY_SPACE, false)
	await espera(1.0)
	# levar dano também
	await clicar("sino")
	await espera(0.8)
	p.health -= 5.0
	await espera(0.1)
	check(not es.ativa, "levar dano traz a câmera na hora")
	main.progressao._dados(p.oficio)["xp"] = 5000  # o nível é refeito da experiência a cada quadro
	await espera(0.8)
	await clicar("arvore")
	await espera(0.3)
	check(main.menu.is_open, "o clique nos pontos abre a árvore")
	main.menu.close()
	main.progressao._dados(p.oficio)["xp"] = 0
	await espera(0.8)
	# controle: segurar LB + R3
	Game.usando_controle = true
	await botao(JOY_BUTTON_LEFT_SHOULDER, true)
	await botao(JOY_BUTTON_RIGHT_STICK, true)
	await botao(JOY_BUTTON_RIGHT_STICK, false)
	await espera(0.2)
	check(not es.ativa, "no controle, o toque só mostra os detalhes")
	await botao(JOY_BUTTON_RIGHT_STICK, true)
	await espera(0.6)
	check(es.ativa and es.id == jm.itens[1]["id"], "segurar leva a câmera")
	await botao(JOY_BUTTON_RIGHT_STICK, false)
	await botao(JOY_BUTTON_LEFT_SHOULDER, false)
	await foto("13_controle")
	es.cortar()
	jm.largar()
	Game.usando_controle = false
	await espera(0.3)


## O que não é urgente sai da tela na hora da luta (scripts/tela_limpa.gd).
func _tela_limpa(p, jm, je) -> void:
	var hud = main.hud
	var vila: Vector3 = p.global_position
	hud.limpa._ate.clear()
	await espera(0.6)
	check(jm.visible and hud.stock_box.visible and "pedido" in ids(je), "de dia, na vila: melhorias, estoque e pedido")
	check(not hud.slot_armadura.visible and not hud.slot_comida.visible, "roupa e comida só aparecem ao trocar")
	check(hud.objetivo_box.visible and not hud.objetivo_padrao.visible, "do objetivo já lido fica o título")
	await foto("7_dia_vila")
	# de noite
	main.is_night = true
	main.phase_left = 67.0
	main.evento = "lua_cinza"
	hud.set_prompt("")
	p.global_position = main.altura(Vector3(40, 0, 40)) * Vector3.UP + Vector3(40, 0.5, 40)
	await espera(0.6)
	check(hud.objetivo_padrao.visible, "objetivo novo: a explicação volta")
	hud.limpa._ate.clear()
	await espera(0.6)
	check(not jm.visible and not hud.stock_box.visible, "de noite as melhorias e o estoque saem")
	check("evento" in ids(je) and "caravana" in ids(je) and not "pedido" in ids(je) and not "tempo" in ids(je), "de noite ficam só os eventos da luta: %s" % str(ids(je)))
	hud.show_message("Noite 3\n%s" % main.texto_evento(), 6.0, true)
	await espera(0.3)
	check(hud.message_titulo.text == "Noite 3" and hud.message_box.size.y < 100.0, "o aviso da noite é baixo (%d px)" % int(hud.message_box.size.y))
	if pasta != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("8_noite.png"))
	Game.stock["madeira"] = 0
	Game.mochila(null)["madeira"] = 7
	Game.stock_changed.emit()
	await espera(0.5)
	check(hud.stock_box.visible, "pegar material mostra o estoque")
	hud.limpa._ate.clear()
	await espera(0.5)
	await alt(true)
	check(jm.visible and hud.stock_box.visible and hud.objetivo_padrao.visible and "pedido" in ids(je) and hud.slot_comida.visible, "segurar Alt mostra tudo")
	await foto("9_noite_alt")
	await alt(false)
	check(not jm.visible and not hud.stock_box.visible and not hud.slot_comida.visible, "soltar Alt limpa de novo")
	Game.settings["hud_completa"] = true
	await espera(0.5)
	check(jm.visible and hud.slot_traje.visible, "a opção deixa tudo na tela")
	Game.settings["hud_completa"] = false
	Game.usando_controle = true
	await espera(0.5)
	await botao(JOY_BUTTON_LEFT_SHOULDER, true)
	await botao(JOY_BUTTON_RIGHT_STICK, true)
	await botao(JOY_BUTTON_RIGHT_STICK, false)
	await botao(JOY_BUTTON_LEFT_SHOULDER, false)
	check(jm.visible and jm.caixa.visible, "no controle, LB + R3 traz as melhorias de noite")
	await espera(0.3)
	await botao(JOY_BUTTON_RIGHT_SHOULDER, true)
	await botao(JOY_BUTTON_BACK, true)
	check(hud.limpa.tudo(), "no controle, RB + Select mostra tudo")
	await botao(JOY_BUTTON_BACK, false)
	await botao(JOY_BUTTON_RIGHT_SHOULDER, false)
	check(not hud.limpa.tudo(), "e soltar limpa")
	Game.usando_controle = false
	main.is_night = false
	main.phase_left = 200.0
	p.global_position = vila
	await espera(0.6)


func _run() -> void:
	var p = main.player
	await espera(1.0)
	main.hud.visible = true
	main._new_season()
	main.menu.close()
	await espera(0.5)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(4.0)
	main.hud.show_message("", 0.01)
	main.guiada.ativa = false
	main.phase_left = 200.0
	main.evento = ""
	main.tempo.definir("")
	main.day = 1
	for k in Game.stock:
		Game.stock[k] = 0
	Game.mochila(null).clear()
	p.global_position = Vector3(3.0, main.altura(Vector3(3, 0, 14)) + 0.5, 14.0)
	var jm = main.hud.janela_melhorias
	var je = main.hud.janela_eventos

	# nada para mostrar: as duas somem
	p.nivel = 1
	await espera(0.8)
	check(Melhorias.lista(main, p).is_empty() and not jm.visible, "sem material nenhum a janela de melhorias some")
	check(Eventos.lista(main).is_empty() and not je.visible, "sem evento nenhum a janela de eventos some")
	await foto("0_vazias")

	# cada melhoria aparece quando o material chega
	Game.stock.merge({"madeira": 10, "pedra": 20}, true)
	check(not melhoria("muralha").is_empty(), "a muralha aparece com o material dela")
	check(melhoria("portao").is_empty() and melhoria("sino").is_empty(), "o que ainda falta material não aparece")
	check(melhoria("forja").is_empty(), "a oficina que espera um colosso não aparece")
	for k in ["madeira", "pedra", "sal", "brasa", "cinza"]:
		Game.stock[k] = 60
	check(not melhoria("sino").is_empty(), "Sino-Brasa")
	check(String(melhoria("portao").get("canto", "")) == "×4", "os quatro portões num ícone só")
	check(not melhoria("vigias").is_empty(), "treino dos vigias")
	check(melhoria("serraria").is_empty(), "a Serraria espera o Sino nível 2")
	check(not melhoria("armas").is_empty() and not melhoria("armaduras").is_empty(), "armas e armaduras melhores que as de agora")
	check(not melhoria("bases").is_empty() and not melhoria("barcos").is_empty(), "base de torre livre e balsa para consertar")
	Game.fragments = 1
	check(not melhoria("forja").is_empty() and not melhoria("curtume").is_empty(), "com o primeiro fragmento, as oficinas")
	main.bell.level = 2
	check(not melhoria("serraria").is_empty(), "com o Sino nível 2, a Serraria")
	main.bell.level = 1
	Game.fragments = 0
	p.nivel = 3
	check(String(melhoria("arvore").get("canto", "")).begins_with("+"), "pontos da árvore")
	var terra: String = main.exploracao.terras.keys()[0]
	for i in 3:
		Game.unlocks["peca:%s:%d" % [terra, i]] = true
	check(not melhoria("guardiao_" + terra).is_empty(), "as três peças juntas pedem o portal")

	# eventos
	main.day = 4
	check(not evento("colosso").is_empty(), "dia de colosso")
	main.evento = "colheita"
	main.tempo.definir("trovoada")
	check(not evento("evento").is_empty() and String(evento("tempo")["nome"]) == "Trovoada", "evento do dia e tempo")
	for id in Game.EVENTOS:
		check(id == "caravana" or Eventos.ICONE_EVENTO.has(id), "ícone do evento " + id)
	for id in main.tempo.TIPOS:
		check(Eventos.ICONE_TEMPO.has(id), "ícone do tempo " + id)
	main.missoes.atual = {"tipo": "cacar", "alvo": "Enfumados", "qtd": 8, "prog": 3, "brasa": 6, "extra": "madeira", "extra_qtd": 8}
	check(String(evento("pedido").get("canto", "")) == "3/8", "pedido do dia com o andamento")
	main.masmorra.estado = "aberta"
	main.masmorra.resta = 95.0
	main.masmorra.regiao = "Bosque Alto"
	check(String(evento("fenda").get("canto", "")) == "1:35", "Fenda com o tempo que falta")
	main.caravana.estado = "chegou"
	check(not evento("caravana").is_empty(), "Caravana na vila")
	for i in 3:
		Game.unlocks["encaixe:%s:%d" % [terra, i]] = true
	check(not evento("arena_" + terra).is_empty() and melhoria("guardiao_" + terra).is_empty(), "portal aberto sai das melhorias e entra nos eventos")

	# na tela
	await espera(1.0)
	check(jm.visible and je.visible and jm.itens.size() >= 8 and je.itens.size() >= 6, "as duas janelas na tela")
	check(jm.get_global_rect().position.y >= main.hud.objetivo_box.get_global_rect().end.y, "melhorias embaixo do objetivo")
	check(je.get_global_rect().position.y >= main.hud.mostrador.get_global_rect().end.y and dentro(je), "eventos embaixo do relógio")
	Game.usando_controle = false
	await foto("1_as_duas")
	for par in [[jm, "portao", "2_melhoria"], [jm, "armas", "2_melhoria_armas"], [je, "tempo", "3_evento"]]:
		if pasta != "":
			await passar_mouse(par[0], par[1])
			check(par[0].caixa.visible and par[0].caixa.titulo.text == String(par[0].itens[par[0]._indice(par[1])]["nome"]), "o mouse abre os detalhes de " + par[1])
			await foto(par[2])
	Input.warp_mouse(Vector2(800, 500))
	for j in [jm, je]:
		for i in j.itens.size():
			j.mostrar(i)
			if not dentro(j.caixa):
				check(false, "os detalhes de %s cabem na tela" % j.itens[i]["id"])
		j.mostrar(-1)

	await _espiada(p, jm)

	# controle: LB + R3 e RB + R3
	for par in [[JOY_BUTTON_LEFT_SHOULDER, jm], [JOY_BUTTON_RIGHT_SHOULDER, je]]:
		var j = par[1]
		await botao(par[0], true)
		await botao(JOY_BUTTON_RIGHT_STICK, true)
		await botao(JOY_BUTTON_RIGHT_STICK, false)
		check(j.caixa.visible and j.caixa.titulo.text == String(j.itens[0]["nome"]), "o controle abre o primeiro de " + j.nome)
		await botao(JOY_BUTTON_RIGHT_STICK, true)
		await botao(JOY_BUTTON_RIGHT_STICK, false)
		check(j.caixa.visible and j.caixa.titulo.text == String(j.itens[1]["nome"]), "e passa para o próximo")
		await botao(par[0], false)
	check(not jm.caixa.visible, "abrir uma janela fecha os detalhes da outra")
	await foto("4_controle")
	Game.usando_controle = false

	# texto no maior tamanho e em inglês
	get_tree().root.content_scale_factor = 1.5
	Idioma.aplicar("en")
	await espera(0.6)
	for j in [jm, je]:
		check(dentro(j), "%s cabe com o texto em 150%%" % j.nome)
		for i in j.itens.size():
			j.mostrar(i)
			var c = j.caixa
			print("    en: ", " | ".join([tr(c.titulo.text), c.texto.text.replace("\n", " / "), tr(c.tempo.text)]))
			if not dentro(c):
				check(false, "em 150%% os detalhes de %s cabem na tela" % j.itens[i]["id"])
	if pasta != "":
		await passar_mouse(jm, "vigias")
	await foto("5_ingles_150")
	Idioma.aplicar("pt")
	get_tree().root.content_scale_factor = 1.0

	await _tela_limpa(p, jm, je)

	# o que o mapa aberto e o fim da partida fazem com elas
	main.hud.minimapa.mudar_vista(1)
	await espera(0.4)
	check(not jm.is_visible_in_tree(), "o mapa aberto fica no lugar das melhorias")
	await foto("6_mapa")
	main.hud.minimapa.mudar_vista(0)
	main.state = "lost"
	check(Melhorias.lista(main, p).is_empty() and Eventos.lista(main).is_empty(), "no fim da partida não há janela")
	print("JANELAS OK" if falhas.is_empty() else "JANELAS FALHOU: " + ", ".join(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)
