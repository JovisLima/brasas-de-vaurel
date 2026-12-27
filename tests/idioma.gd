## Teste do idioma inglês: confere a tradução de frases montadas e varre as telas
## procurando texto que ficou em português.
## Uso: godot --headless --path . res://tests/idioma.tscn
## Com prints: godot --path . --rendering-driver opengl3 res://tests/idioma.tscn -- <pasta>
## Sai com "IDIOMA OK" quando as frases conferem; a lista "ainda em português" é só
## um relatório para completar o assets/idiomas/en.po.
extends Node

const IdiomaScript = preload("res://scripts/idioma.gd")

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
	igual("O Brasalisco agora é seu! Aperte F para montar e desmontar.", "The Embersaur is now yours! Press F to mount and dismount.")
	igual("Libera Machado de Pedra", "Unlocks Stone Axe")
	igual("Fundidor chegou ao nível 4!\n2 pontos para a árvore de habilidades (K).", "Smelter reached level 4!\n2 points for the skill tree (K).")
	igual("  ·  reforjado", "  ·  reforged")
	igual("Madeira  ·  Pedra", "Wood  ·  Stone")
	igual("[b]Bestiário[/b]", "[b]Bestiary[/b]")
	igual("Pipa: Isso! Tudo o que você coleta vai para o estoque da vila.", "Pipa: That's it! Everything you gather goes to the village stockpile.")
	igual("K7PA-4XQM", "K7PA-4XQM")
	IdiomaScript.aplicar("pt")
	check(tr("Opções") == "Opções", "volta ao português")


## Abre o jogo em inglês, passa por algumas telas e anota o texto que ficou em português.
func _telas() -> void:
	Save.season_path = "user://teste_idioma_temporada.json"
	Save.account_path = "user://teste_idioma_conta.json"
	Save.delete_season()
	Game.settings["idioma"] = "en"
	Game.apply_settings()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _quadros(20)
	_varre("início")
	var p = main.player
	var tela_p = main.tela_principal
	if tela_p.criacao.visible:
		_varre("criação de personagem")
		tela_p.criacao.nome_edit.text = "Teste"
		tela_p.criacao._confirmar()
		await _quadros(5)
	_varre("tela principal")
	await _foto("tela_principal")
	for pag in ["jogar", "personagem", "coop"]:
		tela_p.abrir_pagina(pag)
		await _quadros(3)
		_varre("página " + pag)
	for d in main.CarregandoScript.DICAS:
		if tr(d) == d:
			print("FALTA TRADUZIR (carregando): ", d)
	for aba in ["loja", "conquistas", "bestiario", "memorias", "mascote", "aparencia"]:
		tela_p._aba(aba)
		await _quadros(3)
		_varre("aba " + aba)
		if aba == "loja":
			await _foto("loja")
		main.menu.close()
		await _quadros(2)
	main._choose_oficio(p, "fundidor", true)
	await _quadros(5)
	_varre("hub")
	main.menu.close()
	for npc in ["ivo", "pipa", "nena", "ilda"]:
		if main.get(npc) != null:
			main._talk(main.get(npc))
			await _quadros(3)
			_varre("conversa " + npc)
			if npc == "ivo":
				await _foto("conversa_ivo")
			main.menu.close()
			await _quadros(2)
	main._open_bau()
	await _quadros(3)
	_varre("baú da partida")
	main.menu.close()
	main._open_forge(p, "arma")
	await _quadros(3)
	_varre("forja arma")
	await _foto("forja")
	main.menu.close()
	main._open_forge(p, "armadura")
	await _quadros(3)
	_varre("forja armadura")
	main.menu.close()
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
