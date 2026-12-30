## O caminho inteiro do lobby, como quem joga sozinho: conta nova, história, criar o personagem, escolher a classe e a
## partida, JOGAR, a badalada, voltar ao lobby, continuar a temporada e começar outra com outra classe. No lobby, confere
## também que dá para usar tudo só com o teclado, com o controle ou com o mouse.
## Uso: godot --headless --path . res://tests/lobby_teste.tscn   (uns 4 min: monta o mundo 3 vezes)
## Com tela e uma pasta depois de "--", tira fotos do caminho. Com PARTE=lobby para antes da primeira partida (15 s).
extends Node

const VJ = preload("res://scripts/visual_jogador.gd")
const Tema = preload("res://scripts/tema.gd")
const Progressao = preload("res://scripts/progressao.gd")
const PreparoMapa = preload("res://scripts/preparo_mapa.gd")
const PosturaLobby = preload("res://scripts/postura_lobby.gd")

var falhas: PackedStringArray = []
var pasta := ""
var _piloto := false
var _vistos := 0


## A cena de teste só solta o piloto na raiz e abre o jogo como ele abre: daí em diante quem troca de cena é o jogo.
func _ready() -> void:
	if _piloto:
		return
	var p: Node = load("res://tests/lobby_teste.gd").new()
	p._piloto = true
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(p)
	p._rodar.call_deferred()


func check(cond: bool, oque: String) -> void:
	print("  ok   " if cond else "  FALHA ", oque)
	if not cond:
		falhas.append(oque)


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func ate(cond: Callable, limite: float) -> bool:
	var fim := Time.get_ticks_msec() + int(limite * 1000.0)
	while not cond.call() and Time.get_ticks_msec() < fim:
		await get_tree().process_frame
	return cond.call()


func foto(nome: String) -> void:
	if pasta == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


func no_lobby() -> bool:
	return Rede.no_lobby() and Rede.main.tela != null and Rede.main.tela.aba != ""


func na_partida() -> bool:
	return Rede.main != null and is_instance_valid(Rede.main) and not Rede.main.no_lobby() and not Rede.main.montando and not Rede.main.preparo


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
		DirAccess.make_dir_recursive_absolute(pasta)
	Save.account_path = "user://conta_teste_lobby.json"
	Save.season_path = "user://temporada_teste_lobby.json"
	# uma conta como a de quem abre o jogo pela primeira vez
	var nova: Node = Save.get_script().new()
	Save.account = nova.account.duplicate(true)
	nova.free()
	Save.delete_season()
	Game.settings["tudo_liberado"] = false
	Game.settings["cenas"] = true
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func():
		print("LOBBY FALHOU: tempo esgotado")
		get_tree().quit(2))
	# o jogo abre pela cena principal, que manda para o lobby
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	check(await ate(no_lobby, 60.0), "o jogo abre no lobby")
	await _conta_nova()
	_posturas()
	await _so_teclado()
	await _so_mouse()
	if OS.get_environment("PARTE") != "lobby":
		await _primeira_partida()
		await _continuar()
		await _outra_classe()
	for f in [Save.account_path, Save.season_path]:
		DirAccess.remove_absolute(f)
	print("LOBBY OK" if falhas.is_empty() else "LOBBY FALHOU: %s" % ", ".join(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)


func _conta_nova() -> void:
	var cena = Rede.main
	var tela = cena.tela
	check(cena.cenas.em_historia(), "conta nova: a história de Vaurel passa antes")
	await foto("1_historia")
	cena.cenas.pular()
	check(await ate(func(): return not cena.cenas.em_historia(), 10.0) and Save.account.get("viu_abertura", false), "a história pode ser pulada e fica marcada na conta")
	await espera(0.5)
	check(tela.criando and tela.aba == "personagem", "sem personagem, abre a criação")
	tela.ir_para("lobby")
	check(tela.aba == "personagem", "as outras abas esperam o personagem")
	var ap = tela.paginas["personagem"]
	ap._mudar("sexo", "f")
	ap._mudar("cor", "ruivo")
	ap.ir("cabelo")
	ap._mudar("cabelo", "cabelo_08")
	check(String(cena.palco.bonecos[1].personagem).begins_with("f;cabelo_08;ruivo"), "o personagem do palco muda junto")
	await foto("2_criar")
	ap.ir("nome")
	ap._nome.text = "Aurora"
	ap._nome.text_changed.emit("Aurora")
	ap._criar_personagem()
	await espera(0.3)
	check(VJ.tem_personagem() and Save.account["nome"] == "Aurora" and not tela.criando and tela.aba == "classes", "criar guarda na conta e leva à escolha da classe")
	var livres: Array = Save.Classes.ordem().filter(Save.is_unlocked)
	livres.sort()
	check(livres == ["armadilheiro", "baluarte", "batedor"], "3 classes liberadas no início: %s" % ", ".join(livres))
	var sem := _sem_desenho()
	check(sem.is_empty(), "cada classe, habilidade e arma inicial tem o seu desenho" + (": falta " + ", ".join(sem) if not sem.is_empty() else ""))
	var ac = tela.paginas["classes"]
	ac.focar("sineiro")
	check(ac._escolher.disabled and cena.palco.bonecos[1].oficio == "sineiro", "classe trancada aparece no palco, mas não dá para escolher")
	ac._confirmar()
	check(cena.meu_cartao()["oficio"] != "sineiro", "confirmar uma trancada não faz nada")
	Game.settings["tudo_liberado"] = true
	ac.atualizar()
	check(ac._aviso.visible and not ac._escolher.disabled, "com o Modo de teste ligado, a aba avisa por que tudo está aberto")
	Game.settings["tudo_liberado"] = false
	ac.atualizar()
	check(not ac._aviso.visible and ac._escolher.disabled, "sem ele, os objetivos voltam a valer")
	ac.focar("baluarte")
	check(_nas_costas(cena.palco.bonecos[1], ["ArmaGuardada", "Escudo"]), "Baluarte no palco: a espada e o escudo vão nas costas, com as mãos livres")
	ac.focar("bardo")
	check(_nas_costas(cena.palco.bonecos[1], ["Harpa"]), "Bardo no palco: a harpa também")
	ac.focar("batedor")
	ac._confirmar()
	check(Save.account["oficio"] == "batedor" and cena.meu_cartao()["oficio"] == "batedor", "escolher a classe")
	await foto("3_classe")
	tela.ir_para("lobby")
	check(cena.tipos() == ["nova", "desafio"] and cena.tipo == "nova", "sem temporada salva não há Continuar")
	cena.trocar_item("lenha")
	cena.trocar_item("pedras")
	cena.trocar_item("machado")
	check(cena.itens == ["pedras", "machado"] and cena.palco.bonecos[1].weapon_id == "funda_batedor", "a bagagem respeita o limite, e o machado dela não tira a arma da classe")
	check(_nas_costas(cena.palco.bonecos[1], ["ArmaGuardada"]), "a funda também vai guardada")
	cena.escolher_dificuldade("brasa_fraca")
	await foto("4_lobby")


## Ninguém espera igual ao vizinho, nem numa sala com seis da mesma classe.
func _posturas() -> void:
	var em_uso := []
	for i in 6:
		em_uso.append(PosturaLobby.livre_para("mago", em_uso))
	check(em_uso.all(func(q): return em_uso.count(q) == 1), "seis magos na sala, seis posturas")
	for id in Game.OFICIOS:
		check(PosturaLobby.POSTURAS.has(PosturaLobby.DA_CLASSE.get(id, "")), "postura da classe " + id)
	var eu = Rede.main.palco.bonecos[Rede.main.palco.eu]
	check(eu.postura != null and eu.postura.qual == PosturaLobby.DA_CLASSE.get(eu.oficio, "solta"), "o personagem do palco espera do jeito da classe dele")


## O personagem do palco leva nas costas `pecas`, e só elas, com as duas mãos vazias e abertas?
func _nas_costas(boneco, pecas: Array) -> bool:
	var sk: Skeleton3D = boneco.pose._sk
	var costas := sk.get_node("Costas")
	var achadas := ["ArmaGuardada", "Escudo", "Harpa"].filter(func(p): return costas.find_child(p, true, false) != null)
	var maos := sk.get_node("MaoFechada")
	return achadas == pecas and boneco.pose.punho.get_child_count() == 0 and not maos.direita and not maos.esquerda


## O que ainda apareceria com um ícone provisório na árvore, no emblema da classe ou nos espaços de habilidade.
func _sem_desenho() -> PackedStringArray:
	var A := Progressao.ArvoreTela
	var r := PackedStringArray()
	for of in Game.OFICIOS:
		var gs := Progressao.galhos(of)
		for g in gs:
			for no in gs[g]:
				if A.icone_no(of, g, no, g == "combate" and Progressao.COMBATE_PROPRIO.has(of))[1]:
					r.append("%s %s" % [of, no["nome"]])
		if A.emblema(of) == null:
			r.append("emblema de " + of)
		for segunda in [false, true]:
			if A.icone_habilidade(of, segunda) == null:
				r.append("habilidade de " + of)
		var arma := String(Game.OFICIOS[of].get("arma", ""))
		if arma != "" and Tema.icone("arma_" + arma) == null:
			r.append(arma)
	return r


func _aperta(ev: InputEvent) -> void:
	for apertado in [true, false]:
		var e: InputEvent = ev.duplicate()
		e.pressed = apertado
		get_viewport().push_input(e)
	for i in 6:
		await get_tree().process_frame


func _tecla(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	await _aperta(ev)


func _foco() -> Control:
	return get_viewport().gui_get_focus_owner()


## O que está escrito no botão com o foco.
func _texto_do_foco() -> String:
	var f := _foco()
	return "nada" if f == null else String(f.get("rotulo") if f.get("rotulo") != null else f.get("text"))


## Sem mouse: refazer uma página, trocar de aba ou fechar um menu não pode deixar ninguém sem botão aceso.
func _so_teclado() -> void:
	var cena = Rede.main
	var tela = cena.tela
	var al = tela.paginas["lobby"]
	await _tecla(KEY_E)
	check(tela.aba == "classes" and _texto_do_foco() == "ESCOLHIDA", "teclado: E passa para Classes, no botão grande (%s)" % _texto_do_foco())
	await _tecla(KEY_E)
	check(tela.aba == "personagem" and _texto_do_foco() == "Corpo", "teclado: E passa para Personagem, na primeira seção (%s)" % _texto_do_foco())
	await _tecla(KEY_RIGHT)
	await _tecla(KEY_ENTER)
	check(tela.paginas["personagem"].secao == "cabelo" and _texto_do_foco() == "Cabelo", "teclado: escolher uma seção refaz a página e o foco fica nela (%s)" % _texto_do_foco())
	await _tecla(KEY_ESCAPE)
	check(tela.aba == "lobby" and _foco() == al._jogar, "teclado: Esc volta ao Lobby, no JOGAR")
	al._abrir_escolha()
	var escapou := false
	for k in [KEY_LEFT, KEY_LEFT, KEY_DOWN, KEY_RIGHT, KEY_RIGHT, KEY_RIGHT, KEY_UP, KEY_UP]:
		await _tecla(k)
		escapou = escapou or _foco() == null or not al._escolher.is_ancestor_of(_foco())
	check(not escapou, "teclado: com a escolha da partida aberta, as setas não saem dela")
	await _tecla(KEY_ESCAPE)
	check(not al._escolher.visible and _foco() == al._jogar, "teclado: Esc fecha a escolha e volta ao JOGAR")
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	await _aperta(start)
	check(cena.menu.is_open, "controle: Start abre as Opções")
	cena.menu.close()
	await espera(0.4)
	check(_foco() == al._jogar, "fechar um menu devolve o foco ao botão de antes (%s)" % _texto_do_foco())


## Leva o mouse até `onde` e, com `clica`, aperta e solta o botão esquerdo. Devolve quem está debaixo dele.
func _mouse(onde: Vector2, clica := false) -> Control:
	var vp := get_viewport()
	var mov := InputEventMouseMotion.new()
	mov.position = onde
	mov.global_position = onde
	vp.push_input(mov, true)
	await get_tree().process_frame
	var quem := vp.gui_get_hovered_control()
	if clica:
		for apertado in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = apertado
			e.position = onde
			e.global_position = onde
			vp.push_input(e, true)
			await get_tree().process_frame
	return quem


func _clicar(b: Control) -> void:
	await _mouse(b.get_global_rect().get_center(), true)
	await espera(0.5)


## Botões à vista em `raiz` cujo meio o mouse não alcança: algo invisível por cima ou fora da tela.
func _cobertos(raiz: Node, onde: String) -> PackedStringArray:
	var ruins: PackedStringArray = []
	var tela_toda := get_viewport().get_visible_rect()
	for b in raiz.find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		var meio: Vector2 = b.get_global_rect().get_center()
		# o que está rolado para fora de uma lista não conta
		var rolado := false
		var pai: Node = b.get_parent()
		while pai is Control:
			if (pai as Control).clip_contents and not (pai as Control).get_global_rect().has_point(meio):
				rolado = true
			pai = pai.get_parent()
		if rolado:
			continue
		_vistos += 1
		var quem: Control = await _mouse(meio)
		if not tela_toda.has_point(meio) or quem == null or not (quem == b or b.is_ancestor_of(quem)):
			ruins.append("%s: %s (em cima: %s)" % [onde, String(b.get("text")) if String(b.get("text")) != "" else String(b.name), "nada" if quem == null else String(quem.get_path()).right(60)])
	return ruins


## Só com o mouse: todo botão à vista recebe o clique, e o caminho até escolher outra classe funciona clicando.
func _so_mouse() -> void:
	var cena = Rede.main
	var tela = cena.tela
	var al = tela.paginas["lobby"]
	var ruins: PackedStringArray = []
	for aba in ["lobby", "classes", "personagem", "loja", "carreira"]:
		tela.ir_para(aba)
		await espera(0.7)
		ruins.append_array(await _cobertos(tela, aba))
	tela.ir_para("lobby")
	await espera(0.7)
	al._abrir_escolha()
	await espera(0.5)
	ruins.append_array(await _cobertos(al._escolher, "escolha da partida"))
	al._abrir_bagagem()
	await espera(0.5)
	ruins.append_array(await _cobertos(al._escolher, "bagagem"))
	al._escolher.visible = false
	await espera(0.3)
	check(ruins.is_empty(), "mouse: os %d botões à vista recebem o clique%s" % [_vistos, "" if ruins.is_empty() else " · " + " · ".join(ruins)])
	var ac = tela.paginas["classes"]
	for id in ["armadilheiro", "batedor"]:
		await _clicar(tela._botoes["classes"])
		await _clicar(ac._cartoes[id])
		check(tela.aba == "classes" and ac.foco == id and cena.palco.bonecos[1].oficio == id, "mouse: clicar em %s mostra a classe no palco" % id)
		await _clicar(ac._escolher)
		check(Save.account["oficio"] == id, "mouse: clicar em ESCOLHER troca de classe")
	await _clicar(tela._botoes["lobby"])
	check(tela.aba == "lobby" and al._jogar.is_visible_in_tree() and not al._jogar.disabled, "mouse: de volta ao Lobby, com o JOGAR pronto")


func _comecou(o_que: String) -> bool:
	var ok := await ate(func(): return not Rede.no_lobby(), 30.0)
	check(ok, "%s: sai do lobby" % o_que)
	ok = await ate(func(): return Rede.main != null and is_instance_valid(Rede.main) and not Rede.main.montando, 240.0)
	check(ok, "%s: o mundo monta" % o_que)
	ok = await ate(na_partida, 60.0)
	check(ok, "%s: a partida começa sozinha" % o_que)
	return ok


## O lobby adianta o mapa que o JOGAR vai montar (preparo_mapa.gd). Devolve a semente dele.
func _preparando(semente: int, oque: String) -> int:
	await ate(func(): return PreparoMapa.atual() != null and PreparoMapa.atual().semente == semente, 10.0)
	check(PreparoMapa.atual() != null and PreparoMapa.atual().semente == semente, "o lobby já prepara o mapa: " + oque)
	return semente


func _primeira_partida() -> void:
	var preparado := await _preparando(Rede.main.semente_nova, "temporada nova")
	await _clicar(Rede.main.tela.paginas["lobby"]._jogar)
	if not await _comecou("temporada nova"):
		return
	var m = Rede.main
	var semente: int = m.semente
	check(semente == preparado and PreparoMapa.atual() == null, "o mapa montado é o que o lobby preparou, e o preparo some")
	check(m.cenas.visible, "a câmera vai para o sino na badalada")
	await espera(1.6)
	await foto("5_badalada")
	check(await ate(func(): return not m.cenas.visible, 20.0), "a badalada termina sozinha")
	await foto("6_dia_1")
	check(m.day == 1 and m.state == "playing" and m.hud.visible, "Dia 1 com a tela do jogo")
	check(m.dificuldade == "brasa_fraca", "a dificuldade escolhida vale")
	check(m.player.oficio == "batedor" and m.player.nivel == 1 and m.player.arvore.is_empty(), "classe escolhida no nível 1, com a árvore vazia")
	check(m.player.weapon_id == "funda_batedor" and m.player.arma_b == "machado_pedra" and Game.total("pedra") >= 10, "a bagagem veio junto: a arma da classe na mão e o machado na secundária")
	check(m.player.personagem.begins_with("f;cabelo_08;ruivo"), "é o personagem criado")
	check(not m.menu.is_open or m.menu.title_label.text == "Pipa Faísca", "nenhum menu antigo por cima (%s)" % m.menu.title_label.text)
	m.menu.close()
	# sobe de nível e salva no amanhecer do dia 2
	m.ProgressaoScript.definir("batedor", m.ProgressaoScript.xp_total(4))
	m.player.nivel = 4
	m.day = 2
	Save.save_season(m)
	check(int(Save.load_season()["semente"]) == semente, "a temporada salva guarda o mundo")
	set_meta("semente", semente)
	Rede.voltar_ao_lobby()
	check(await ate(no_lobby, 60.0), "voltar ao lobby")


func _continuar() -> void:
	var cena = Rede.main
	await espera(0.5)
	check(cena.tela.aba == "lobby" and not cena.tela.criando and not cena.cenas.visible, "na volta, direto na aba Lobby, sem repetir a história")
	check(cena.tipo == "continuar" and cena.entrada() == {"oficio": "batedor", "nivel": 4, "volta": true}, "Continuar já vem escolhido, com a classe e o nível salvos (%s)" % cena.entrada())
	check(cena.palco.cenario == "noite", "o cenário acompanha a partida escolhida")
	await foto("7_continuar")
	await _preparando(cena.semente_nova if _troca(cena, "nova") else 0, "trocou para temporada nova")
	await _preparando(int(get_meta("semente")) if _troca(cena, "continuar") else 0, "voltou para continuar a salva")
	cena.jogar()
	if not await _comecou("continuar"):
		return
	var m = Rede.main
	check(m.day == 2 and m.semente == int(get_meta("semente")), "continua no mesmo dia e no mesmo mundo")
	check(m.player.oficio == "batedor" and m.player.nivel == 4, "continua com a classe e o nível (%s %d)" % [m.player.oficio, m.player.nivel])
	await ate(func(): return not m.cenas.visible, 20.0)
	m.menu.close()
	Rede.voltar_ao_lobby()
	check(await ate(no_lobby, 60.0), "voltar ao lobby de novo")


func _troca(cena, tipo: String) -> bool:
	cena.escolher_tipo(tipo)
	return cena.tipo == tipo


func _outra_classe() -> void:
	var cena = Rede.main
	await espera(0.5)
	cena.tela.ir_para("classes")
	var ac = cena.tela.paginas["classes"]
	check(ac._aviso.visible, "a aba Classes avisa que a temporada salva tem outra classe")
	ac.focar("baluarte")
	ac._confirmar()
	check(cena.tipo == "nova" and cena.entrada() == {"oficio": "baluarte", "nivel": 1, "volta": false}, "outra classe troca para Temporada nova, no nível 1")
	cena.jogar()
	check(cena.menu.is_open and not cena.comecando and Save.has_season(), "começar outra pergunta antes de apagar a salva")
	for b in cena.menu.list.find_children("*", "Button", true, false):
		if String(b.get_meta("rotulo", b.text)).contains("Começar do zero"):
			b.pressed.emit()
			break
	if not await _comecou("outra classe"):
		return
	var m = Rede.main
	check(m.player.oficio == "baluarte" and m.player.nivel == 1 and m.day == 1, "Baluarte no nível 1, no Dia 1")
	check(m.player.weapon_id == "espada_vigia" and m.player.arma_b == "machado_pedra" and m.player.visual.find_child("Escudo", true, false) != null, "com o escudo no braço (%s)" % m.player.weapon_id)
	check(not Save.has_season(), "a temporada antiga foi apagada")
	await ate(func(): return not m.cenas.visible, 20.0)
	await espera(0.5)
	await foto("8_baluarte")
	# o Desafio da Semana é outra partida: perder nele não leva embora a temporada salva
	Save.save_season(m)
	m.desafio.ativo = true
	m._on_bell_destroyed()
	check(m.state == "lost" and Save.has_season(), "o fim do Desafio da Semana não apaga a temporada salva")
	m.desafio.ativo = false
	m.state = "playing"
	m._on_bell_destroyed()
	check(not Save.has_season(), "o fim da própria temporada apaga")
