## Teste do idioma inglês: confere a tradução de frases montadas e varre as telas
## procurando texto que ficou em português.
## Uso: godot --headless --path . res://tests/idioma.tscn
## Com prints: godot --path . --rendering-driver opengl3 res://tests/idioma.tscn -- <pasta>
## Sai com "IDIOMA OK" quando as frases conferem; a lista "ainda em português" é só
## um relatório para completar o assets/idiomas/en.po.
extends Node

const IdiomaScript = preload("res://scripts/idioma.gd")
const BotaoJogar = preload("res://scripts/botao_jogar.gd")

var main
var falhas: PackedStringArray = []
var sobras := {}
## Nomes próprios que levam acento e ficam iguais em inglês.
const NOMES_PROPRIOS := ["Carapaçu", "Faísca", "Couraça", "Balança", "Português", "Vaurel: The Last Bell"]
const PALAVRAS_PT := [" de ", " do ", " da ", " para ", " com ", " não ", "você", " uma ", " ao ", " os ", " na ", " em ", " que "]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(300.0 if DisplayServer.get_name() == "headless" else 2400.0, true, false, true).timeout.connect(func():
		print("IDIOMA FALHOU: tempo esgotado")
		get_tree().quit(2))
	_frases()
	await _telas()
	print("--- ainda em português (%d):" % sobras.size())
	var lista := sobras.keys()
	lista.sort()
	for s in lista:
		print("  · ", String(s).replace("\n", " ⏎ "), "   [", sobras[s], "]")
	if falhas.is_empty():
		print("IDIOMA OK")
		IdiomaScript.aplicar("en")  # fecha em inglês: a saída já travou assim (o código deixa de ser 0)
		get_tree().quit(0)
	else:
		print("IDIOMA FALHOU: ", ", ".join(falhas))
		get_tree().quit(1)


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		print("  FALHA ", what)
		falhas.append(what)


func igual(pt: String, en: String) -> void:
	var r := IdiomaScript.t(pt)
	check(r == en, "%s → %s%s" % [pt.replace("\n", "⏎"), en.replace("\n", "⏎"), "" if r == en else "  (veio: %s)" % r.replace("\n", "⏎")])


func _frases() -> void:
	IdiomaScript.aplicar("pt")
	check(IdiomaScript.t("Opções") == "Opções", "português: nada muda")
	check(tr("Opções") == "Opções", "português: tr() da Godot não muda nada")
	IdiomaScript.aplicar("en")
	check(IdiomaScript.atual() == "en", "inglês ligado")
	check(tr("Opções") == "Options", "tr() da Godot passa pela tradução")
	igual("Opções", "Options")
	igual("Volume: 80%", "Volume: 80%")
	igual("Música: 60%", "Music: 60%")
	igual("Tela cheia: sim", "Fullscreen: yes")
	igual("Nomes no mundo: só por perto", "Names in the world: only nearby")
	igual("Retorno à vila pronto em 3:05.", "Return to village ready in 3:05.")
	igual("Noite 7\nCarapaçu emergiu da névoa em Geleira do Vento, a norte!\nVá ao encontro dele antes que chegue ao Sino-Brasa.",
		"Night 7\nCarapaçu emerged from the mist in Wind Glacier, to the north!\nGo meet it before it reaches the Emberbell.")
	igual("Dia 6\n12 Enfumados da noite ainda atacam a vila. Eles só param quando caírem.",
		"Day 6\n12 Smokeborn from the night are still attacking the village. They only stop when they fall.")
	igual("O Sabotador arrancou a tranca do Portão do Bosque! Ele só volta a fechar em 40 s.", "The Saboteur tore off the bolt of Grove Gate! It can't close again for 40 s.")
	igual("A Irmã Calada  910 / 1300  ·  ecos de cinza", "The Hushed Sister  910 / 1300  ·  echoes of ash")
	igual("O Silêncio foi calado. O Sino-Brasa toca sobre Vaurel.\nFim da temporada. O anfitrião pode seguir no Modo Sem Fim.", "The Silence has been silenced. The Emberbell rings over Vaurel.\nEnd of the season. The host can continue in Endless Mode.")
	igual("Essência para Silencinho: 3 de 10.\nSilencinho cresceu!", "Essence for Little Silence: 3 of 10.\nLittle Silence has grown!")
	igual("A prova final de Silencinho começou: esta noite O Silêncio sobe na forma mais forte. Não deixem o Sino quebrar!", "Little Silence's final trial has begun: tonight The Silence rises in its strongest form. Don't let the Bell break!")
	igual("Prova vencida! Silencinho agora também é sua montaria, para sempre.\nNo estábulo você escolhe: levar o pequeno ou montar o grande.", "Trial won! Little Silence is now also your mount, forever.\nAt the stable you choose: take the small one or ride the big one.")
	igual("Portão do Bosque desabou! Ivo pega as armas.", "Grove Gate collapsed! Ivo takes up arms.")
	igual("Portão das Salinas desabou! Ivo, Nena e Tito pegam as armas.", "Salt Flats Gate collapsed! Ivo, Nena and Tito take up arms.")
	igual("Há monstros nos escombros: Portão da Ruína. Derrube-os antes de reerguer.", "There are monsters on the rubble: Ruin Gate. Bring them down before rebuilding.")
	igual("Noite 4\nCarapaçu de Água emergiu da névoa em Geleira do Vento, a norte!\nVá ao encontro dele antes que chegue ao Sino-Brasa.",
		"Night 4\nWater Carapaçu emerged from the mist in Wind Glacier, to the north!\nGo meet it before it reaches the Emberbell.")
	igual("Esta noite vem algo grande. Carapaçu de Água vem aí: use Gelo ou Raio.", "Something big is coming tonight. Water Carapaçu is coming: use Ice or Lightning.")
	igual("+40% de dano em alvos de Gelo e Sombra. −25% em alvos de Fogo, Água e Terra.", "+40% damage to Ice and Shadow targets. −25% to Fire, Water and Earth targets.")
	igual("O Tecelão de Cinza", "The Ash Weaver")
	igual("O Tecelão de Fogo", "Fire Weaver")
	igual("Bestiário (3/12)  ·  L", "Bestiary (3/12)  ·  L")
	igual("Bruto  ·  5 derrotados  ·  dica liberada", "Brute  ·  5 defeated  ·  tip unlocked")
	# avisos com tecla: a de fábrica, a que o jogador escolheu e o botão do controle
	igual("F: comprar armas com Ivo Malho", "F: buy weapons from Ivo Malho")
	igual("Botão lateral 1: comprar armas com Ivo Malho", "Side button 1: buy weapons from Ivo Malho")
	igual("X: comprar armas com Ivo Malho\nLB + X: melhorar a oficina do Ivo → Forja de pedra (nível 1)", "X: buy weapons from Ivo Malho\nLB + X: upgrade Ivo's workshop → Stone forge (level 1)")
	igual("Segurar A", "Hold A")
	igual("Direcional para escolher  ·  A confirma  ·  B ou X fecha", "D-pad to choose  ·  A confirms  ·  B or X closes")
	igual("O Brasalisco é seu para sempre! Aperte X para montar e desmontar; segure para trocar de montaria. A bolsa dele leva 6 tipos de material.", "The Embersaur is yours forever! Press X to mount and dismount; hold it to change mounts. Its bag carries 6 kinds of material.")
	igual("Libera Machado de Pedra", "Unlocks Stone Axe")
	igual("Fundidor chegou ao nível 4!\n2 pontos para a árvore de habilidades (K).", "Smelter reached level 4!\n2 points for the skill tree (K).")
	igual("  ·  reforjado", "  ·  reforged")
	igual("Madeira  ·  Pedra", "Wood  ·  Stone")
	igual("[b]Bestiário[/b]", "[b]Bestiary[/b]")
	igual("Pipa: Isso! Tudo o que você coleta vai para o estoque da vila.", "Pipa: That's it! Everything you gather goes to the village stockpile.")
	igual("K7PA-4XQM", "K7PA-4XQM")
	# frases montadas com pedaços: nome e frase inteira, parênteses, duas linhas, duas frases, contas e vida
	igual("Esmagar: Armadilheiro ou Caçador prende, Fundidor esmaga: dano x2.", "Crush: Trapper or Hunter snares, Smelter crushes: x2 damage.")
	igual("Nilo (Baluarte): dano 14320  ·  abates 187  ·  levantou 0", "Nilo (Bulwark): damage 14320  ·  kills 187  ·  revived 0")
	igual("★ Receita: Manto de Sal (para a Nena)", "★ Recipe: Salt Mantle (for Nena)")
	igual("Arma rara  ·  suporte  ·  Gelo", "Rare weapon  ·  support  ·  Ice")
	igual("+40% de dano em alvos de Água e Terra. −25% em alvos de Fogo, Gelo e Raio.\nGolpes seguidos congelam o alvo (o colosso fica mais lento).",
		"+40% damage to Water and Earth targets. −25% to Fire, Ice and Lightning targets.\nRepeated hits freeze the target (a colossus gets slower).")
	igual("[color=#ffc773][b]Libera[/b][/color]  as armas raras", "[color=#ffc773][b]Unlocks[/b][/color]  rare weapons")
	igual("Fundidor está no nível 12 (193/1080 XP). Novo recorde!", "Smelter is at level 12 (193/1080 XP). New record!")
	igual("Deixou escama de geada ×6: serve para o Ivo forjar o Traje de Geada e para domar o Corcel-Raiz.", "It left frost scale ×6: Ivo can forge the Frost Suit with it, and it tames the Rootsteed.")
	igual("Mãe-Lodo de Gelo  910 / 1300", "Ice Mudmother  910 / 1300")
	igual("Mochila  6 / 16", "Backpack  6 / 16")
	igual("3 fios-âncora  ·  vem do noroeste", "3 anchor threads  ·  comes from northwest")
	igual("Corte do Sino!", "Bell Cleave!")
	igual("Primária: Marreta da Fornalha\nSecundária: Machado de Pedra (Tab troca)", "Primary: Furnace Sledge\nSecondary: Stone Axe (Tab swaps)")
	igual("Você comprou: Machado de Pedra. É a sua secundária: Tab troca de arma.", "You bought: Stone Axe. It is your secondary: Tab switches weapons.")
	igual("Sua arma primária melhorou com a forja: Harpa de Vaurel, dano 27.", "Your primary weapon improved with the forge: Harp of Vaurel, damage 27.")
	igual("Funda do Batedor · na mão", "Scout's Sling · in hand")
	igual("2,6 m", "2.6 m")
	igual("(−0,38 s)", "(−0.38 s)")
	IdiomaScript.aplicar("pt")
	check(tr("Opções") == "Opções", "volta ao português")
	_teclas_fixas()


## Tecla escrita à mão num texto ("Aperte K", "(F)") engana quem trocou a tecla ou joga no controle: use a marca da
## ação ("{arvore}", "{interact}"), que Game.com_teclas preenche. As placas do mundo ("Forja  (F)") a partida acerta.
func _teclas_fixas() -> void:
	var re := RegEx.create_from_string("\"[^\"]*([Aa]perte [B-Z]\\b|[^ ] \\((F|E|R|X|K|L|V|G|M|I|Y|Shift|Tab)\\)|\\bcom F\\b)[^\"]*\"")
	var achados: PackedStringArray = []
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var n := 0
			for l in FileAccess.get_file_as_string("res://scripts/" + f).split("\n"):
				n += 1
				if not l.strip_edges().begins_with("#") and re.search(l) != null:
					achados.append("%s:%d" % [f, n])
	check(achados.is_empty(), "nenhum texto traz a tecla escrita à mão %s" % ", ".join(achados))


## Abre o jogo em inglês, passa por algumas telas e anota o texto que ficou em português.
func _telas() -> void:
	Save.season_path = "user://teste_idioma_temporada.json"
	Save.account_path = "user://teste_idioma_conta.json"
	Save.delete_season()
	Game.settings["idioma"] = "en"
	Game.apply_settings()
	await _lobby()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _quadros(20)
	_varre("início")
	var p = main.player
	for d in main.CarregandoScript.DICAS:
		if tr(d) == d:
			print("FALTA TRADUZIR (carregando): ", d)
	main._choose_oficio(p, "fundidor", true)
	await _quadros(5)
	_varre("vila")
	main.menu.close()
	for npc in ["ivo", "pipa", "nena", "ilda"]:
		if main.get(npc) != null:
			main._talk(main.get(npc))
			await _quadros(3)
			await _varre_conversa("conversa " + npc)
			if npc == "ivo":
				await _foto("conversa_ivo")
			main.menu.close()
			await _quadros(2)
	main._open_forge(p, "arma")
	await _quadros(3)
	await _varre_conversa("forja arma")
	await _foto("forja")
	main.menu.close()
	main._open_forge(p, "armadura")
	await _quadros(3)
	await _varre_conversa("forja armadura")
	main.menu.close()
	# os outros que vendem, melhoram ou pedem alguma coisa
	main.caravana.ofertas = main.caravana.RAROS.slice(0, 3)
	main.missoes.atual = {"tipo": "entregar", "quem": "Ivo Malho", "alvo": "madeira", "qtd": 32, "prog": 0, "feita": false, "brasa": 9, "extra": "sal", "extra_qtd": 4}
	main.pira.ativas = [["vigor", 2]]
	for tela in [["Tobias", main._open_caravan], ["Fia", main.resgates._falar.bind("fia")], ["Quim", main.resgates._falar.bind("quim")],
			["Tito", main.resgates._falar.bind("tito")], ["Bia", main.resgates._falar.bind("bia")], ["Voz", main._talk_voz], ["combos", main._combos_pipa],
			["vigias", main._open_vigias], ["Sino", main._open_bell], ["muralha", main._open_muralha], ["Fogueira", main.pesca.abrir_cozinha.bind(p)],
			["Pira", main.pira.abrir], ["Pedidos", main.missoes.abrir.bind(p)]]:
		tela[1].call()
		await _quadros(3)
		await _varre_conversa(tela[0])
		main.menu.close()
	main.pira.ativas = []
	main.missoes.atual = {}
	main.begin_season()
	await _quadros(20)
	_varre("dia 1")
	await _foto("hud_dia")
	main.abrir_inventario()
	await _quadros(3)
	_varre("inventário")
	await _foto("inventario")
	main.fechar_telas()
	await _quadros(2)
	main.abrir_arvore_de(p)
	await _quadros(3)
	_varre("árvore")
	await _foto("arvore")
	main.fechar_telas()
	await _quadros(2)
	main.bestiario.abrir()
	await _quadros(3)
	_varre("bestiário")
	main.menu.close()
	main._start_night()
	await _quadros(30)
	_varre("noite")
	main._spawn_boss("carapacu", 0)
	await _quadros(30)
	_varre("colosso")
	await _foto("colosso")
	if main.menu.is_open:
		main.menu.close()
	for f in ["_open_title", "_open_pause"]:
		if main.has_method(f):
			main.call(f)
			await _quadros(3)
			_varre(f)
	if main.has_method("_open_options"):
		main._open_options(Callable())
		await _quadros(3)
		_varre("opções")
		await _foto("opcoes")
		check(_tem_texto("Options"), "título das Opções em inglês na tela")
	if main.menu.is_open:
		main.menu.close()
	await _quadros(3)
	if main.get("hud") != null:
		main.hud.toast("Você já está na vila.")
	await _quadros(3)
	_varre("hud")
	# troca de idioma com a tela aberta: os textos voltam ao português na hora
	Game.settings["idioma"] = "pt"
	Game.apply_settings()
	await _quadros(2)
	check(not _tem_texto("Options"), "voltando ao português a tela se refaz")
	Game.settings["idioma"] = "pt"
	Game.save_settings()


## O lobby: a criação do personagem, as abas com a sala cheia e os menus que saem delas.
func _lobby() -> void:
	Save.account.erase("personagem")
	main = load("res://scenes/lobby.tscn").instantiate()
	add_child(main)
	await _quadros(20)
	var tela = main.tela
	var ap = tela.paginas["personagem"]
	for s in ap.secoes:
		ap.ir(s)
		await _quadros(3)
		_varre("criação: " + s)
	await _foto("criacao")
	Save.account["nome"] = "Teste"
	ap._criar_personagem()
	await _quadros(5)
	_varre("primeira classe")
	Save.account["mascotes"] = ["carapacu"]
	Save.account["conquistas"] = ["vitoria", "intocavel"]
	Save.account["titulo"] = "vitoria"
	for id in Save.Classes.ordem():
		tela.paginas["classes"].focar(id)
		await _quadros(2)
		_varre("classe " + id)
	await _foto("classes")
	for id in tela.ABAS:
		tela.ir_para(id)
		await _quadros(3)
		_varre("aba " + id)
		for s in (tela.paginas[id].secoes if id in ["personagem", "loja"] else []):
			tela.paginas[id].ir(s)
			await _quadros(2)
			_varre("aba %s: %s" % [id, s])
		await _foto("aba_" + id)
	# os menus da Carreira
	var portas := func() -> Array: return tela.paginas["carreira"]._portas.find_children("*", "Button", true, false)
	for i in portas.call().size():
		if portas.call()[i].disabled:
			continue
		portas.call()[i].pressed.emit()
		await _quadros(3)
		_varre("porta da Carreira")
		if main.menu.is_open:
			main.menu.close()
		main.cenas.pular()
		tela.ir_para("carreira")
		await _quadros(2)
	# a partida e a sala
	tela.ir_para("lobby")
	var al = tela.paginas["lobby"]
	al._abrir_escolha()
	await _quadros(3)
	_varre("escolher a partida")
	al._abrir_bagagem()
	await _quadros(3)
	_varre("bagagem")
	al._escolher.visible = false
	al._digitar_convite()
	await _quadros(3)
	_varre("entrar com um convite")
	main.menu.close()
	al._mostrar_convite("Você copiou um convite para uma sala.", ["10.9.8.7"])
	Rede.codigo_internet = "K7PA-4XQM"
	Rede.codigo_rede = "2K7P-9XQM"
	Rede.upnp_estado = "ok"
	Rede.modo = "host"
	for i in 3:
		Rede.sala.membros[i + 2] = Rede.sala.limpar({"nome": "Ana%d" % i, "oficio": "bardo", "pronto": i == 0, "titulo": "Intocável"})
		Rede.sala.recado.emit(tr("%s entrou na sala.") % "Ana", "entrou")
	Rede.sala.mudou.emit()
	await _quadros(5)
	_varre("sala")
	await _foto("sala")
	for estado in ["falhou", "cgnat", "procurando"]:
		Rede.upnp_estado = estado
		tela.atualizar()
		await _quadros(3)
		_varre("sala, porta " + estado)
	for i in 3:
		Rede.sala.membros.erase(i + 2)
	Rede.modo = "solo"
	Rede.codigo_internet = ""
	Rede.codigo_rede = ""
	Rede.sala.mudou.emit()
	tela._sair_do_jogo()
	await _quadros(3)
	_varre("sair do jogo")
	main.menu.close()
	for k in ["mascotes", "mascote", "conquistas", "titulo"]:
		Save.account.erase(k)
	main.queue_free()
	await _quadros(3)


## Com uma pasta depois de "--" (e tela), salva um print da tela em inglês.
func _foto(nome: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _quadros(8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0].path_join("en_%s.png" % nome))


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _textos(no: Node, out: Array) -> void:
	if no is CanvasItem and not no.is_visible_in_tree():
		return
	var t := ""
	if no is Label or no is Button or no is RichTextLabel or no is Label3D:
		t = String(no.text)
	elif no is LineEdit:
		t = String(no.placeholder_text)
	if no is Control and no.tooltip_text != "":
		out.append(no.atr(no.tooltip_text))
	if no is BotaoJogar:
		out.append_array([no.tr(no.rotulo), no.tr(no.sub)])
	if t != "":
		out.append(no.atr(t))
		if OS.has_environment("IDIOMA_DEBUG") and _parece_pt(no.atr(t)):
			print("  [debug] ", no.get_path(), " :: ", t.replace("\n", "⏎"))
	for c in no.get_children():
		_textos(c, out)


func _tem_texto(alvo: String) -> bool:
	var out: Array = []
	_textos(get_tree().root, out)
	for t in out:
		if String(t).contains(alvo):
			return true
	return false


func _varre(onde: String) -> void:
	var out: Array = []
	_textos(get_tree().root, out)
	for t in out:
		for linha in String(t).split("\n"):
			if _parece_pt(linha):
				sobras[linha] = onde


## A tela dos NPCs mostra a ficha de um item por vez: passa por todos.
func _varre_conversa(onde: String) -> void:
	_varre(onde)
	for b in main.menu.list.get_children():
		if b is Button and b.is_visible_in_tree():
			b.grab_focus()
			await _quadros(2)
			_varre(onde)


func _parece_pt(s: String) -> bool:
	var x := " " + s.to_lower() + " "
	for n in NOMES_PROPRIOS:
		x = x.replace(n.to_lower(), "")
	for c in ["ã", "õ", "ç", "á", "é", "í", "ó", "ú", "â", "ê", "ô"]:
		if x.contains(c):
			return true
	for p in PALAVRAS_PT:
		if x.contains(p):
			return true
	return false
