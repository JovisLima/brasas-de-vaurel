## Teste de fumaça: roda o jogo sem tela, exercita os sistemas principais e sai.
## Uso: godot --headless --path . res://tests/smoke_test.tscn
extends Node

const Combos = preload("res://scripts/combos.gd")
const Movimentos = preload("res://scripts/movimentos.gd")
const Util = preload("res://scripts/util.gd")
const Dialogos_ref = preload("res://scripts/dialogos.gd")
const PlayerScript_ref = preload("res://scripts/player.gd")

const PilotoDoma = preload("res://tests/piloto_doma.gd")
const VisualJogador = preload("res://scripts/visual_jogador.gd")
const PalcoLobby = preload("res://scripts/palco_lobby.gd")
const Adornos = preload("res://scripts/adornos.gd")
const EquipamentoTeste = preload("res://scripts/equipamento.gd")
var main
var failures: PackedStringArray = []
var _dia_visto := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 4.0
	# arquivos de salvamento próprios do teste, para não mexer nos do jogador
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	Save.delete_season()
	for k in ["progresso", "partidas", "feitos", "classes", "xp_conta", "viu_abertura", "nome", "bagagem"]:
		Save.account.erase(k)
	Save.account["melhor_noite"] = 0
	Save.account["oficio"] = "fundidor"
	Save.account["mods_ativos"] = []
	Save.account.erase("casa")
	Save.account.erase("personagem")
	Save.account.erase("bau_pessoal")
	Save.account.erase("resgatados")
	Save.account.erase("recorde_sem_fim")
	Save.account.erase("pedacos_sino")
	Save.account.erase("bestiario")
	get_tree().create_timer(570.0, true, false, true).timeout.connect(func():
		print("SMOKE FALHOU: tempo esgotado")
		get_tree().quit(2))
	_comecar.call_deferred()


func _comecar() -> void:
	await _lobby()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _run()


## A chuva sorteada ao amanhecer não entra neste teste: ela muda a vila inteira (todos em casa, torres sem fogo) e tem
## o teste dela (multidao_teste.tscn, PARTE=chuva).
func _process(_delta: float) -> void:
	if main == null or main.tempo == null or main.day == _dia_visto:
		return
	_dia_visto = main.day
	if main.tempo.atual == "chuva":
		main.tempo.definir("")


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		print("  FALHA ", what)
		failures.append(what)


## Aperta a opção do menu aberto que tem `trecho` no texto.
func _press(trecho: String) -> bool:
	for b in main.menu.list.get_children():
		if b is Button and String(b.get_meta("rotulo", "")).contains(trecho) and not b.disabled:
			b.pressed.emit()
			return true
	return false


func _count_kind(kind: String) -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.kind == kind:
			n += 1
	return n


## Toca o sino reforjado (F no Sino-Brasa) contra o Silêncio, tirando o que estiver no caminho.
func _tocar_sino(p, vezes: int) -> void:
	p.global_position = Vector3(0, 1, 4.5)
	for i in vezes:
		await wait(0.1)
		# algum aviso (votação, evento) pode ter aberto um menu no meio da luta
		if main.menu.is_open:
			main.menu.close()
			await wait(0.3)
		# uma arma caída ou um bicho perto do sino pode pegar o E antes dele
		var outro = main._nearest_station(p)
		if outro != null and outro != main.bell:
			print("  (tirando de perto do sino: ", outro.get_groups(), ")")
			outro.global_position += Vector3(40, 0, 40)
		# pode haver mais de um na frente (dois moradores conversando): o resto sai só durante o E
		await interagir(p, main.bell)


## E de verdade: o jogo ignora o E com um menu ou o inventário aberto (ou fechados há 2 quadros), e um aviso
## (votação, evento, colosso) pode abrir um menu a qualquer hora. Fecha o que estiver aberto, espera e aperta.
## Com `alvo`, o que estiver mais perto do que ele (um bicho, uma arma caída) sai do caminho só durante o E.
func interagir(p, alvo = null) -> void:
	for k in 5:
		if main.state != "playing":
			print("  (interagir: estado ", main.state, ")")
		if main.menu.is_open:
			print("  (interagir: fechando o menu \"", main.menu.title_label.text if main.menu.get("title_label") != null else "?", "\")")
			main.menu.close()
		if main.inventario.aberto:
			main.fechar_telas()
		if not (main.menu.just_closed() or main.inventario.acabou_de_fechar()) and main.state == "playing":
			break
		for f in 3:
			await get_tree().process_frame
	var tirados := []
	while alvo != null and tirados.size() < 5:
		var outro = main._nearest_station(p)
		if outro == null or outro == alvo:
			break
		print("  (interagir: tirando do caminho ", outro.name, " ", outro.get_groups(), ")")
		tirados.append([outro, outro.global_position])
		outro.global_position += Vector3(40, 0, 40)
	main.interact(p)
	for t in tirados:
		if is_instance_valid(t[0]):
			t[0].global_position = t[1]


## De que lado chegar num bicho para ele ter 3 m livres do lado oposto (null se está cercado).
func _lado_livre(bicho: CharacterBody3D):
	var de := bicho.global_transform.translated(Vector3(0, 0.6, 0))
	for i in 8:
		var lado := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0)
		if not bicho.test_move(de, -lado * 3.0) and not bicho.test_move(de, lado * 2.5):
			return lado
	return null


## Combo próprio de cada arma, ataque pesado que cancela com a esquiva, a arma da classe na primária e as outras na secundária.
func _combos_e_troca(p) -> void:
	var arma_b0: String = p.arma_b
	p.arma_b = ""
	p.weapon_id = "martelo_pedra"
	p.apply_loadout()
	var saco = p.main._make_enemy("bruto", p.global_position + p.facing * 1.9)
	await wait(0.05)
	saco.max_health = 1e6
	saco.health = 1e6
	var feitos: Array = []
	var bateu := 0
	for i in 4:
		saco.stun(5.0)
		saco.global_position = p.global_position + p.facing * 1.9
		var h: float = saco.health
		p.attack_cd = 0.0
		p.golpear()
		feitos.append(p.corpo.golpe)
		while p._golpe_pendente:
			await wait(0.02)
		bateu += 1 if saco.health < h else 0
	check(feitos == ["marreta_dir", "marreta_esq", "marretada", "marreta_dir"] and bateu == 4, "o combo do martelo passa pelos três golpes e recomeça (%s, %d acertos)" % [feitos, bateu])
	while p._golpe_pendente:
		await wait(0.02)
	saco.stun(5.0)
	saco.global_position = p.global_position + p.facing * 1.9
	var h1: float = saco.health
	p.attack_cd = 0.0
	p.golpear(true)
	check(p.corpo.golpe == "estaca", "o ataque pesado do martelo é a estaca")
	await get_tree().physics_frame
	p._cancelar_golpe()
	await wait(0.5)
	check(is_equal_approx(saco.health, h1) and p.corpo.golpe == "", "rolar no meio do preparo cancela o golpe e o dano")
	check(p.pesado_cd <= 0.0, "e não gasta a recarga do ataque pesado")
	# recarga do ataque pesado: 3 s depois de um toque, 6 s depois do carregado
	p.attack_cd = 0.0
	p.golpear(true)
	while p._golpe_pendente:
		await wait(0.02)
	check(p.pesado_cd > 2.0 and p.pesado_cd <= p.PESADO_RECARGA, "o ataque pesado entra em recarga (%.1f s)" % p.pesado_cd)
	p.attack_cd = 0.0
	Input.action_press("ataque_pesado")
	await wait(0.2)
	check(p.carga < 0.0 and p.pesado_cd > 0.0, "na recarga o botão não prepara outro")
	p.pesado_cd = 0.1
	await wait(p.CARGA_MIN + 0.6)
	check(p.carga >= p.CARGA_MIN, "com o botão segurado, ele começa a carregar quando a recarga acaba (%.2f)" % p.carga)
	Input.action_release("ataque_pesado")
	await wait(0.05)
	while p._golpe_pendente:
		await wait(0.02)
	check(p.pesado_cd > 5.0 and p.pesado_cd <= p.CARREGADO_RECARGA, "o carregado leva o dobro para voltar (%.1f s)" % p.pesado_cd)
	p.pesado_cd = 0.0
	saco.queue_free()
	p.furia = 7
	var classe: String = p.arma_da_classe()
	Game.unlocks.erase("arma:martelo_pedra")
	p.equipar("lanca_sal")
	check(p.weapon_id == "lanca_sal" and p.arma_b == classe and p.furia == 0 and Game.unlocks.has("arma:martelo_pedra") and is_instance_valid(p._nas_costas),
		"arma nova entra no lugar da secundária, que fica com o Ivo; a da classe continua lá, nas costas")
	p.furia = 5
	p.furia_b = 3
	p.suprema_cd = 0.0
	p.suprema_b_cd = 50.0
	p.trocar_arma()
	while p._troca_t >= 0.0:
		await wait(0.02)
	check(p.weapon_id == classe and p.arma_b == "lanca_sal" and p.furia == 3 and p.furia_b == 5, "Tab troca as duas, cada uma com a sua fúria (%s/%d, %s/%d)" % [p.weapon_id, p.furia, p.arma_b, p.furia_b])
	p.trocar_arma()
	while p._troca_t >= 0.0:
		await wait(0.02)
	check(p.weapon_id == "lanca_sal" and p.furia == 5 and p.suprema_cd <= 0.0 and p.suprema_b_cd > 30.0, "e destroca, com a recarga da Suprema de cada uma")
	p.suprema_b_cd = 0.0
	p.equipar(classe)
	check(p.weapon_id == classe and p.arma_b == "lanca_sal", "pedir a arma da classe só troca as duas")
	p.equipar("machado_madeira")
	check(p.weapon_id == classe and p.arma_b == "machado_madeira" and Game.unlocks.has("arma:lanca_sal"), "com a da classe na mão, a nova vai para as costas e a da mão não muda")
	# habilidade: cada uma com o seu movimento; o efeito sai quando a arma chega, e rolar antes não gasta a recarga
	p.weapon_id = "malho_lodo"
	p.apply_loadout()
	p.arma_cd = 0.0
	p.usar_habilidade("arma_especial")
	check(p.corpo.golpe == "afundar" and p.arma_cd <= 0.0, "Afundar tem movimento próprio e o efeito espera a pancada")
	await wait(0.05)
	p._cancelar_golpe()
	await wait(0.4)
	check(p.arma_cd <= 0.0 and p.corpo.golpe == "", "rolar antes da pancada não gasta a habilidade")
	p.attack_cd = 0.0
	p.usar_habilidade("arma_especial")
	while p._golpe_pendente:
		await wait(0.02)
	check(p.arma_cd > 0.0, "Afundar sai no fim do movimento")
	for acao in ["skill", "skill2", "arma_especial", "arma_suprema"]:
		for x in (Combos.OFICIOS if acao.begins_with("skill") else Combos.LENDARIAS):
			var mov := Combos.habilidade(acao, x, x)
			check(mov == "" or Movimentos.tem(mov), "movimento da habilidade %s de %s" % [acao, x])
	p.arma_cd = 0.0
	p.furia = 0
	p.furia_b = 0
	p.arma_b = arma_b0
	p.apply_loadout()


## Controle: toda ação tem um botão só dela, LB e RB segurados trocam o que os outros fazem, e soltos erguem torre e muro.
func _botoes_do_controle() -> void:
	var donos := {}
	var ruins := []
	for row in Game.NOMES_ACOES:
		var b: String = Game.botao_do_controle(row[0])
		# o B é a armadilha do Armadilheiro e o acorde do Bardo; o analógico anda para os quatro lados
		var dona := "B" if row[0] in ["build_trap", "acorde"] else ("andar" if String(row[0]).begins_with("move_") else String(row[0]))
		if b == "" or donos.get(b, dona) != dona:
			ruins.append(row[0])
		donos[b] = dona
	check(ruins.is_empty(), "no controle toda ação tem o seu botão, sem repetir (%s)" % ", ".join(ruins))
	await _botao(JOY_BUTTON_LEFT_SHOULDER, true)
	await _botao(JOY_BUTTON_X, true)
	check(Input.is_action_pressed("melhorar") and not Input.is_action_pressed("interact"), "LB + X melhora em vez de interagir")
	await _botao(JOY_BUTTON_LEFT_SHOULDER, false)
	check(Input.is_action_pressed("melhorar"), "o botão segurado não muda de ação no meio")
	await _botao(JOY_BUTTON_X, false)
	await _botao(JOY_BUTTON_X, true)
	check(Input.is_action_pressed("interact") and not Input.is_action_pressed("melhorar"), "solto o LB, o X volta a interagir")
	await _botao(JOY_BUTTON_X, false)
	# como no jogo de verdade, a tela aberta para o mundo (este teste continua andando mesmo parado)
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	main.menu.open("Teste", "", [main._opt("Um", true, Callable())])
	await wait(0.3)
	main.hud.toast("")
	check(get_tree().paused, "a tela aberta para o jogo de quem está sozinho")
	await _botao(JOY_BUTTON_B, true)
	await wait(0.3)
	check(not main.menu.is_open and main.hud.toast_label.text == "", "o B fecha a tela e não arma armadilha junto (%s)" % main.hud.toast_label.text)
	await _botao(JOY_BUTTON_B, false)
	main.process_mode = Node.PROCESS_MODE_INHERIT


func _botao(b: JoyButton, desce: bool) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b
	ev.pressed = desce
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## Mira das habilidades de disparo: segurar mostra, soltar dispara, Rolar cancela, e o desenho diz a verdade.
func _testar_mira(p, alvo) -> void:
	const Mira = preload("res://scripts/mira_disparo.gd")
	var de: Vector3 = p.global_position
	alvo.global_position = de + Vector3(6.0, 0, 0)
	alvo.health = 1e7
	p.weapon_id = "cetro_brasa_negra"
	p.apply_loadout()
	p.arma_cd = 0.0
	p.facing = Vector3(1, 0, 0)
	p._mira_mouse = false
	for k in 40:
		# o golpe ou a esquiva do teste anterior ainda pode estar no corpo
		if p.corpo == null or p.corpo.pode_agir():
			break
		await wait(0.05)
	check(p.corpo == null or p.gesto("reergue", de + Vector3(0.7, 0, 0)), "um gesto começa antes da mira")
	Input.action_press("arma_especial")
	await wait(0.3)
	check(p.mira_acao == "arma_especial" and is_instance_valid(p._mira_no) and p.arma_cd <= 0.0, "segurar a Especial do cetro mostra a mira sem disparar")
	check(p.corpo == null or p.corpo.mira, "o corpo entra na pose de mira")
	check(p.corpo == null or (p.corpo.acao == "" and p.weapon.visible), "mirar corta o gesto e a arma volta para a mão")
	var v: Dictionary = Mira.prever(p.inimigos(), p.global_position, p.facing, p.dados_da_mira("arma_especial"))
	check(v["parou"] and alvo in v["alvos"] and v["comp"] < 6.0, "a mira prevê a explosão no primeiro inimigo da linha")
	Input.action_press("move_down")
	await wait(0.2)
	check(p.facing.x > 0.9, "andar para o lado não tira a mira do alvo")
	Input.action_release("move_down")
	Input.action_press("dash")
	await wait(0.1)
	Input.action_release("dash")
	check(p.mira_acao == "" and p.arma_cd <= 0.0, "Rolar cancela a mira sem gastar a recarga")
	Input.action_release("arma_especial")
	await wait(0.8)
	check(p.arma_cd <= 0.0, "soltar depois de cancelar não dispara")
	p.global_position = de
	p.facing = Vector3(1, 0, 0)
	var vida: float = alvo.health
	Input.action_press("arma_especial")
	await wait(0.2)
	Input.action_release("arma_especial")
	await wait(0.1)
	check(p.arma_cd > 0.0 and p.mira_acao == "", "soltar dispara")
	Input.action_press("move_left")
	await wait(0.3)
	check(p.facing.x > 0.9, "o corpo fica virado para o disparo durante o acúmulo")
	Input.action_release("move_left")
	await wait(1.2)
	check(alvo.health < vida, "o disparo mirado acerta o alvo previsto")
	# faixa que atravessa: a mira marca os mesmos que o Corte do Sino fere
	p.global_position = de
	p.weapon_id = "lamina_sino"
	p.apply_loadout()
	p.arma_cd = 0.0
	p.facing = Vector3(1, 0, 0)
	var grupo: Array = [alvo]
	for x in [Vector3(3, 0.3, 1.6), Vector3(4, 0.3, 4.5), Vector3(-4, 0.3, 0)]:
		var e = main._make_enemy("bruto", de + x)
		e.set_physics_process(false)
		e.max_health = 1e7
		e.health = 1e7
		grupo.append(e)
	await wait(0.1)
	p.global_position = de
	var previstos: Array = Mira.prever(p.inimigos(), de, p.facing, p.dados_da_mira("arma_especial"))["alvos"]
	var antes: Array = grupo.map(func(e): return e.health)
	p.usar_arma(false)
	var certo := previstos.size() >= 2
	for i in grupo.size():
		certo = certo and ((grupo[i].health < antes[i]) == (grupo[i] in previstos))
	check(certo, "Corte do Sino fere exatamente quem a mira marcou (%d)" % previstos.size())
	# funda: escolhe quem está alinhado com a mira, não só o mais perto
	var funda: Array = Mira.no_leque([grupo[2], grupo[0]], de, Vector3(1, 0, 0), 15.0, 0.6, 1)
	check(funda == [grupo[0]], "a funda escolhe o alvo alinhado com a mira")
	for i in range(1, grupo.size()):
		grupo[i].queue_free()


## Todo o texto que está dentro de `n`, para conferir o que uma tela mostra.
## Visuais de armadura e de armas (visuais.gd): ver antes de comprar, comprar, ganhar por conquista, e tudo com pintura.
func _visuais(cena, loja, eu) -> void:
	var V = load("res://scripts/visuais.gd")
	var veste := func(id: String) -> bool: return eu.corpo.find_child("Pele_" + id, true, false) != null
	var conta: Dictionary = Save.account.duplicate(true)
	Save.account["lascas"] = 100
	Save.account["xp_conta"] = 0
	loja.ir("conjunto")
	loja.provando = "vigilia"
	loja._mostrar_previa()
	check(veste.call("vigilia") and String(Save.account.get("conjunto", "")) == "", "dá para ver o conjunto no personagem antes de comprar")
	check(not cena.loja.comprar("vigilia") and cena.loja.motivo("vigilia").begins_with("precisa do título"), "o conjunto da loja pede renome")
	Save.account["xp_conta"] = 999999
	loja._comprar()
	check(Save.account.get("conjunto", "") == "vigilia" and cena.loja.lascas() == 0 and veste.call("vigilia"), "comprado, ele já fica vestido")
	loja.provando = "quebra_colossos"
	loja._refazer()
	check(not cena.loja.tem("quebra_colossos") and not cena.loja.comprar("quebra_colossos") and textos_em(loja._pe).contains("Quebra-Colossos") and textos_em(loja._pe).contains("3 colossos"), "o visual de conquista não se vende e diz como ganhar")
	cena.conquistas.ganhar("colossos3")
	check(cena.loja.tem("quebra_colossos"), "a conquista libera o visual dela")
	# os trajes de classe: um por classe, e cada um volta quando ela é jogada
	var minha: String = Save.account["oficio"]
	var outra: String = Save.Classes.ordem().filter(func(c): return c != minha and Save.is_unlocked(c))[0]
	loja.ir("traje")
	loja.provando = "roupa_" + outra
	loja._mostrar_previa()
	check(veste.call("roupa_" + outra) and loja._corpo.find_children("*", "Button", true, false).size() == Game.OFICIOS.size() + 1, "a loja tem um traje para cada classe e mostra qualquer um no personagem")
	Save.account["lascas"] = 180
	loja._comprar()
	check(not veste.call("roupa_" + outra) and veste.call("vigilia") and V.da_conta(outra) == "roupa_" + outra, "o traje de outra classe fica guardado para ela")
	loja.provando = "roupa_" + minha
	loja._comprar()
	check(veste.call("roupa_" + minha) and Save.account.get("conjunto", "") == "vigilia" and cena.loja.lascas() == 0, "o da classe de agora entra por cima do conjunto")
	Save.account["oficio"] = outra
	cena._apply_cosmetic()
	check(veste.call("roupa_" + outra) and String(Rede.sala.cartao_da_conta()["conjunto"]) == "roupa_" + outra, "e troca junto com a classe, na sala também")
	Save.account["oficio"] = minha
	loja._vestir("traje", "")
	check(veste.call("vigilia") and V.da_conta(outra) == "roupa_" + outra, "sem o traje, volta o conjunto; o da outra classe não se mexe")
	loja._vestir("pintura", "arma_vigilia")
	var arma: Node3D = eu.corpo.find_child("ArmaGuardada", true, false)
	check(eu.pintura == "arma_vigilia" and arma != null, "o visual das armas vai para o personagem")
	loja._vestir("pintura", "")
	loja._vestir("conjunto", "")
	check(not veste.call("vigilia"), "dá para voltar à armadura de verdade")
	Save.account.clear()
	Save.account.merge(conta)
	var faltam: PackedStringArray = []
	for id in V.CONJUNTOS:
		var classe := String(V.CONJUNTOS[id].get("classe", ""))
		if classe != "" and (id != "roupa_" + classe or not Game.OFICIOS.has(classe)):
			faltam.append(id)
		var pecas: Array = V.CONJUNTOS[id]["pecas"].values() + ["enfeites"]
		for k in pecas:
			if not ResourceLoader.exists(V.PASTA + "%s__%s.jpg" % [id, k]):
				faltam.append("%s__%s" % [id, k])
		for corpo in ["jog_base_masculino", "jog_base_feminino"]:
			for arq in ["pele/%s__%s.res", "roupas/%s__%s.webp"]:
				if not ResourceLoader.exists("res://assets/modelos/tripo/" + arq % [corpo, id]):
					faltam.append(arq % [corpo, id])
	for id in V.ARMAS:
		for w in Game.WEAPONS.keys() + ["escudo_vigia", "escudo_ambar"]:
			var modelo: String = "funda" if w == "funda_batedor" else w  # as tiras e a bolsa dela usam a textura do arm_funda
			var forma: Array = V.FORMAS.get("arm_" + modelo, []) if V.ARMAS[id].get("formas", false) else []
			var arq: String = V.PASTA + "%s__arm_%s.jpg" % [V.ARMAS[id]["de"], modelo] if forma.is_empty() else V.RAIZ_FORMAS % forma[0]
			if w != "maos" and not ResourceLoader.exists(arq):
				faltam.append("%s em %s" % [id, w])
	for id in V.CONJUNTOS.keys() + V.ARMAS.keys():
		var c := String(V.item(id).get("conquista", ""))
		if V.miniatura(id) == null or (c == "") == (int(V.item(id).get("preco", 0)) == 0) or (c != "" and not cena.conquistas.LISTA.has(c)):
			faltam.append(id)
	check(faltam.is_empty(), "todo visual tem malha, pintura para cada arma, miniatura e um jeito de ganhar %s" % ", ".join(faltam))


func textos_em(n: Node) -> String:
	var t := ""
	for c in n.find_children("*", "", true, false):
		if c is Label or c is Button:
			t += String(c.get_meta("rotulo", c.text)) + "\n"
	return t


## O jogo abre no lobby: a criação do personagem, as abas, a sala com gente, o convite e a partida escolhida. O botão
## JOGAR de verdade, com a troca de cena, é conferido em lobby_teste.tscn e no teste do coop.
func _lobby() -> void:
	var cena = load("res://scenes/lobby.tscn").instantiate()
	add_child(cena)
	await wait(0.3)
	var tela = cena.tela
	check(cena.no_lobby() and Musica.faixa == "vila", "o jogo abre no lobby, com a música da vila")
	var CS = Rede.CodigoSala
	var cod_casa: String = CS.codificar("192.168.0.12")
	check(cod_casa.length() == 9 and cod_casa[4] == "-" and CS.decodificar(cod_casa) == "192.168.0.12" and CS.decodificar(cod_casa.to_lower().replace("-", " ")) == "192.168.0.12", "código da sala ida e volta (%s)" % cod_casa)
	var recusados := 0
	var variantes := 0
	for pos_c in [0, 1, 2, 3, 5, 6, 7, 8]:
		for ch in CS.ALFABETO:
			if ch == cod_casa[pos_c]:
				continue
			variantes += 1
			if CS.decodificar(cod_casa.substr(0, pos_c) + ch + cod_casa.substr(pos_c + 1)) == "":
				recusados += 1
	check(recusados >= variantes - 2, "letra errada no código é recusada (%d de %d)" % [recusados, variantes])
	check(Rede.endereco_de(CS.codificar("187.12.34.56").to_lower()) == "187.12.34.56" and Rede.endereco_de("10.0.0.5") == "10.0.0.5" and Rede.endereco_de("oi") == "", "entrar aceita código ou IP")
	check(CS.privado("100.70.1.2") and CS.privado("192.168.1.1") and not CS.privado("187.12.34.56"), "reconhece IP de casa e CGNAT")
	# conta sem personagem: a criação vem antes das outras abas
	var ap = tela.paginas.get("personagem")
	check(tela.criando and tela.aba == "personagem" and Save.account.get("viu_abertura", false), "sem personagem, a criação abre no início, depois da história")
	tela.ir_para("classes")
	check(tela.aba == "personagem", "as outras abas esperam o personagem")
	ap._mudar("sexo", "f")
	ap._mudar("cabelo", "cabelo_08")
	ap._mudar("cor", "ruivo")
	ap._mudar("pele", "pele4")
	var eu = cena.palco.bonecos[1]
	check(String(eu.personagem).begins_with("f;cabelo_08;ruivo") and eu.find_child("Cabelo", true, false) != null, "o personagem do palco muda com sexo, cabelo e cor")
	_adornos(cena, ap)
	ap.ir("nome")
	ap._nome.text = "Testadora"
	ap._nome.text_changed.emit("Testadora")
	ap._criar_personagem()
	await wait(0.1)
	var pers: Dictionary = Save.account.get("personagem", {})
	check(String(pers.get("sexo", "")) == "f" and String(pers.get("cor", "")) == "ruivo" and String(pers.get("pele", "")) == "pele4" and cena.lobby.nome_da_conta() == "Testadora", "criar personagem salva na conta")
	check(not tela.criando and tela.aba == "classes", "depois de criar, vai escolher a classe")
	# classes: três livres, as outras com objetivo
	var ac = tela.paginas["classes"]
	var presas: Array = Save.Classes.ordem().filter(func(c): return not Save.is_unlocked(c))
	check(presas.size() == Game.OFICIOS.size() - 3, "3 classes liberadas no início")
	ac.focar(presas[0])
	ac._confirmar()
	check(cena.meu_cartao()["oficio"] != presas[0] and ac._escolher.disabled, "classe trancada aparece, mas não dá para escolher")
	ac.focar("batedor")
	ac._confirmar()
	check(cena.meu_cartao()["oficio"] == "batedor" and eu.oficio == "batedor", "escolher a classe muda o personagem do palco")
	# as abas, e o Esc
	for id in tela.ABAS:
		tela.ir_para(id)
		await wait(0.05)
		check(tela.aba == id and tela.paginas[id].visible and textos_em(tela.paginas[id]).length() > 20, "aba %s" % tela.ABAS[id][0])
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	tela._unhandled_input(esc)
	check(tela.aba == "lobby" and not cena.menu.is_open, "Esc volta para a aba Lobby")
	tela._unhandled_input(esc)
	check(cena.menu.is_open and cena.menu.title_label.text == "Sair do jogo?", "Esc na aba Lobby pergunta antes de sair")
	cena.menu.close()
	# loja: experimentar e comprar uma capa
	Save.account["lascas"] = 25
	Save.account["compras"] = []
	tela.ir_para("loja")
	var al = tela.paginas["loja"]
	al.ir("capa")
	al.provando = "capa_la"
	al._mostrar_previa()
	check(eu.capa == "capa_la" and String(Save.account.get("capa", "")) == "", "dá para ver a capa no personagem antes de comprar")
	al._comprar()
	check(cena.loja.tem("capa_la") and Save.account["capa"] == "capa_la" and cena.loja.lascas() == 5, "comprar na Loja já veste e desconta as Lascas")
	_visuais(cena, al, eu)
	# mascotes e título
	Save.account["mascotes"] = ["tecelao"]
	tela.ir_para("personagem")
	ap.ir("mascote")
	var txt_mc := textos_em(ap._corpo)
	check(txt_mc.contains("Tecelãozinho") and txt_mc.contains("muito raramente"), "a aba Personagem mostra os mascotes ganhos e de onde vêm os que faltam")
	cena.mascotes.escolher("tecelao")
	cena.publicar()
	await wait(0.2)
	var no_lb: Node3D = cena.mascotes.nos.get(-1)
	check(no_lb != null and no_lb.visible and absf(no_lb.global_position.y) < 0.01 and PalcoLobby.LUGARES.all(func(l): return PalcoLobby.MASCOTES.all(func(m): return Util.flat_dist(l, m) > 1.25)), "no lobby o mascote fica de pé no terraço, sem entrar em nenhum pedestal")
	Save.account["conquistas"] = ["intocavel"]
	cena.conquistas.escolher_titulo("intocavel")
	cena.publicar()
	tela.ir_para("lobby")
	check(textos_em(tela._placas[1]).contains("Testadora") and textos_em(tela._placas[1]).contains("Intocável"), "o nome e o título aparecem em cima do personagem")
	tela.ir_para("carreira")
	tela.paginas["carreira"]._abrir_desafio()
	check(cena.menu.is_open and cena.menu.title_label.text == "Desafio da Semana" and cena.menu.info.text.contains("Regras"), "a Carreira mostra o Desafio da Semana")
	cena.menu.close()
	# a história de abertura, revista pela Carreira
	cena.rever_abertura()
	var cine = cena.cenas.cinematica
	check(cena.cenas.ativo and not tela.visible and cena.cenas.em_historia() and get_viewport().disable_3d, "a Carreira passa a história de novo, sem a tela e sem desenhar o 3D")
	var falta_arte: PackedStringArray = []
	for n in cine.CENAS.size():
		for arte_cine in cine._artes(n):
			for parte in ["_fundo", "_frente"]:
				if not ResourceLoader.exists(cine.PASTA + arte_cine + parte + ".webp"):
					falta_arte.append(arte_cine + parte)
	check(falta_arte.is_empty(), "pinturas da cinemática %s" % str(falta_arte))
	check(absf(load(cine.TRILHA).get_length() - cine.duracao()) < 3.0, "trilha da cinemática no tempo das cenas (%.1f s de som, %.1f s de cenas)" % [load(cine.TRILHA).get_length(), cine.duracao()])
	for n in cine.CENAS.size():
		check(cine.ativo and cine._i == n, "cinemática na cena %d" % (n + 1))
		var ev_prox := InputEventAction.new()
		ev_prox.action = "ui_accept"
		ev_prox.pressed = true
		Input.parse_input_event(ev_prox)
		var limite := Time.get_ticks_msec() + 20000
		while cine.ativo and cine._i == n and Time.get_ticks_msec() < limite:
			await get_tree().process_frame
	check(not cine.ativo and not cena.cenas.ativo and tela.visible and tela.aba == "carreira" and not get_viewport().disable_3d, "no fim da história, volta para o lobby")
	# a partida: tipo, dificuldade e bagagem
	tela.ir_para("lobby")
	check(cena.tipos() == ["nova", "desafio"], "sem temporada salva não há Continuar")
	var dif_antes: String = cena.dificuldade
	cena.escolher_dificuldade("brasa_fraca")
	cena.escolher_dificuldade("noite_sem_fim")
	cena.itens = []
	for it in ["lenha", "machado", "pedras"]:
		cena.trocar_item(it)
	var esc_p: Dictionary = cena.escolha()
	check(esc_p["tipo"] == "nova" and esc_p["dificuldade"] == "brasa_fraca" and Array(esc_p["itens"]).size() == cena.itens_permitidos(), "a partida escolhida leva a dificuldade e a bagagem, com o limite de itens")
	check(eu.weapon_id == String(Game.OFICIOS[eu.oficio]["arma"]), "o machado da bagagem não tira a arma da classe (%s)" % eu.weapon_id)
	cena.escolher_dificuldade(dif_antes)
	# o convite: a mensagem copiada leva aos dois endereços do anfitrião, nas duas línguas
	Rede.codigo_internet = CS.codificar("187.12.34.56")
	Rede.codigo_rede = CS.codificar("10.9.8.7")
	var lingua := TranslationServer.get_locale()
	for l in ["pt_BR", "en"]:
		TranslationServer.set_locale(l)
		check(cena.enderecos_de(cena.texto_do_convite()) == ["187.12.34.56", "10.9.8.7"], "a mensagem do convite leva ao anfitrião (%s)" % l)
	TranslationServer.set_locale(lingua)
	check(cena.enderecos_de("uma conversa qualquer copiada, sem convite") == [] and cena.enderecos_de("10.0.0.5", true) == ["10.0.0.5"], "texto qualquer não vira convite, e digitar o IP funciona")
	Rede.codigo_internet = ""
	Rede.codigo_rede = ""
	# sala cheia: seis personagens no palco, cada um com o nome e o "pronto" dele
	Rede.modo = "host"
	for i in range(2, 7):
		Rede.sala.membros[i] = Rede.sala.limpar({"nome": "Gente %d" % i, "oficio": Game.OFICIOS.keys()[i], "pronto": i > 2, "arma": "machado_pedra"})
	Rede.sala.mudou.emit()
	await wait(0.2)
	check(cena.palco.bonecos.size() == 6 and tela._placas.size() == 6 and cena.palco.vagas().is_empty(), "seis na sala: seis personagens no palco")
	check(textos_em(tela._placas[2]).contains("SE PREPARANDO") and textos_em(tela._placas[6]).contains("PRONTO") and Rede.sala.faltam() == [2], "o palco mostra quem está pronto")
	Rede.sala.membros.erase(4)
	Rede.sala.mudou.emit()
	await wait(0.1)
	check(cena.palco.bonecos.size() == 5 and cena.palco.vagas().size() == 1, "quem sai libera o lugar")
	for i in range(2, 7):
		Rede.sala.membros.erase(i)
	Rede.modo = "solo"
	Rede.sala.mudou.emit()
	# a conta volta ao que o resto do teste espera
	for k in ["compras", "capa", "mascotes", "mascote", "conquistas", "titulo", "bagagem"]:
		Save.account.erase(k)
	Save.account["lascas"] = 0
	Save.account["oficio"] = "fundidor"
	cena.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame


## Bigodes e adornos: tudo o que se pode escolher existe nos dois corpos, veste no personagem e cabe no código do coop.
func _adornos(cena, ap) -> void:
	var antes: Dictionary = ap.escolha.duplicate()
	var faltam := []
	for campo in Adornos.PECAS + ["marca", "rosto"]:
		var tabela: Dictionary = VisualJogador.BARBAS if campo == "barba" else Adornos.CAMPOS[campo]
		for id in tabela:
			for sexo in VisualJogador.SEXOS:
				var corpo := String(VisualJogador.SEXOS[sexo]["arquivo"])
				var arq: String = Adornos.PASTA + (id if campo in ["marca", "rosto"] else "%s__%s" % [corpo, id]) + ".res"
				var leve_falta: bool = campo in Adornos.PECAS and id != "" and Adornos._malha(corpo, id, true) == null
				if Adornos.miniatura(sexo, campo, id) == null or (id != "" and not ResourceLoader.exists(arq)) or leve_falta:
					faltam.append("%s %s" % [sexo, id])
	check(faltam.is_empty(), "cada bigode e adorno tem a peça e a miniatura nos dois corpos" + ("" if faltam.is_empty() else ": falta " + ", ".join(faltam)))
	ap._mudar("barba", "barba_02")
	check(ap.escolha["bigode"] == "bigode_02", "a barba traz o bigode dela")
	ap._mudar("bigode", "bigode_07")
	ap._mudar("barba", "barba_01")
	check(ap.escolha["bigode"] == "bigode_07", "trocar a barba não troca o bigode escolhido")
	var corpo_eu: Node = cena.palco.bonecos[1].corpo
	for p in [["marca", "marca_02"], ["rosto", "rosto_03"], ["cabeca", "cabeca_06"], ["olhos", "olhos_01"], ["orelhas", "orelhas_02"], ["pescoco", "pescoco_01"], ["tinta", "ocre"], ["metal", "prata"]]:
		ap._mudar(p[0], p[1])
	check(cena.palco.bonecos[1].corpo == corpo_eu, "trocar um adorno não monta o personagem de novo")
	var postas := corpo_eu.find_children("Adorno_*", "MeshInstance3D", true, false)
	check(postas.size() == 8 and postas.all(func(m): return m.visible and m.mesh != null and m.skin != null), "as 8 peças aparecem no personagem do palco (%d)" % postas.size())
	var cod := VisualJogador.codigo(ap.escolha)
	check(VisualJogador.codigo(VisualJogador.de_codigo(cod)) == cod and Rede.sala.limpar({"personagem": cod})["personagem"] == cod, "os adornos vão e voltam no código do coop")
	check(VisualJogador.codigo(VisualJogador.de_codigo("m;cabelo_03;castanho;pele2;barba_04")) == "m;cabelo_03;castanho;pele2;;bigode_03", "o bigode das contas antigas continua sendo um bigode")
	check(VisualJogador.normalizar({"barba": "barba_01"})["bigode"] == "bigode_02" and VisualJogador.normalizar({"barba": "barba_01", "bigode": ""})["bigode"] == "", "a barba das contas antigas mantém o bigode, e dá para tirar")
	var eu = cena.palco.bonecos[1]
	var no_corpo := func(nome: String) -> MeshInstance3D: return eu.corpo.find_child(nome, true, false)
	var a_vista := func(campo: String) -> bool: return no_corpo.call("Adorno_" + campo).visible
	var feitas := EquipamentoTeste.armadura(corpo_eu, "couraca_ferro")
	check(not a_vista.call("cabeca") and not a_vista.call("orelhas") and not a_vista.call("pescoco") and a_vista.call("barba") and a_vista.call("olhos"), "o elmo e o peitoral escondem a tiara, os brincos e o colar")
	for f in feitas:
		f.free()
	EquipamentoTeste.armadura(corpo_eu, "nenhuma")
	check(a_vista.call("cabeca") and a_vista.call("orelhas") and a_vista.call("pescoco"), "sem a armadura, eles voltam")
	var solto := func() -> bool: return no_corpo.call("Cabelo").mesh == no_corpo.call("Cabelo").get_meta("solto")
	check(not solto.call(), "a tiara e a tira do tapa-olho apertam o cabelo")
	ap._mudar("cabeca", "")
	ap._mudar("olhos", "")
	check(solto.call(), "sem elas o cabelo volta ao normal")
	# a barba comprida cai por cima do peitoral (no homem: no pescoço da mulher ela fica solta, longe da gola)
	ap._mudar("sexo", "m")
	ap._mudar("barba", "barba_05")
	ap._mudar("cabeca", "cabeca_01")
	var dobra := func() -> float: return no_corpo.call("Adorno_barba").get_blend_shape_value(0)
	check(dobra.call() == 0.0, "sem armadura a barba trançada cai reta")
	feitas = EquipamentoTeste.armadura(eu.corpo, "gibao_la")
	check(dobra.call() > 0.2, "por cima do peitoral ela dobra para a frente")
	check(a_vista.call("orelhas") and not a_vista.call("cabeca"), "o chapéu do gibão deixa os brincos à mostra")
	for f in feitas:
		f.free()
	# com o elmo escondido, o cabelo e os adornos da cabeça aparecem
	ap._mudar("elmo", "escondido")
	feitas = EquipamentoTeste.armadura(eu.corpo, "couraca_ferro")
	var malha_armadura: Mesh = no_corpo.call("Pele_couraca_ferro").mesh
	var com_elmo := range(malha_armadura.get_surface_count()).any(func(i): return malha_armadura.surface_get_name(i).begins_with("elmo"))
	check(not com_elmo and a_vista.call("cabeca") and a_vista.call("orelhas") and no_corpo.call("Cabelo").visible and not a_vista.call("pescoco"), "com o elmo escondido, o cabelo, a tiara e os brincos ficam à mostra")
	for f in feitas:
		f.free()
	for campo in antes:
		ap._mudar(campo, antes[campo])


func _run() -> void:
	# o nome do jogo mudou, mas a conta e os saves continuam na pasta de sempre
	check(OS.get_user_data_dir().ends_with("app_userdata/Brasas de Vaurel"), "a pasta dos saves continua a mesma com o nome novo")
	await wait(0.2)
	var p = main.player
	check(Fx.sounds.size() >= 14, "sons sintetizados")
	check(p.personagem == VisualJogador.codigo_da_conta() and String(p.personagem).begins_with("f;"), "a partida começa com o personagem criado no lobby")
	# barba e adornos: as malhas leves na partida, as cheias no modo foto
	var do_lobby: String = p.personagem
	p.personagem = VisualJogador.codigo(VisualJogador.de_codigo(do_lobby).merged({"barba": "barba_05", "orelhas": "orelhas_01"}, true))
	p.adornos_de_perto(false)
	var malhas := func() -> Array: return ["barba", "orelhas"].map(func(c): return (p.modelo.find_child("Adorno_" + c, true, false) as MeshInstance3D).mesh.resource_path.ends_with("_leve.res"))
	var na_partida: Array = malhas.call()
	p.adornos_de_perto(true)
	check(na_partida == [true, true] and malhas.call() == [false, false], "barba e brincos com a malha leve na partida e a cheia no modo foto")
	p.personagem = do_lobby
	p.adornos_de_perto(false)
	check(main.carregando == null and not main.montando and main.hud.visible, "sem tela de carregamento quando a cena não é a principal")
	# cabelo comprido: a mola roda depois dos outros modificadores
	var dc := VisualJogador.dados_da_conta()
	var antes_cabelo: String = p.personagem
	dc["cabelo"] = "cabelo_10"
	p.personagem = VisualJogador.codigo(dc)
	await get_tree().process_frame
	await get_tree().process_frame
	var mola: Node = p.modelo.find_child("CabeloVivo", true, false)
	var ponta := -1
	var sk_cab: Skeleton3D = mola.get_parent() if mola != null else null
	if sk_cab != null:
		ponta = sk_cab.find_bone("cabelo_0_2")
	var depois := []
	if sk_cab != null:
		depois = sk_cab.get_children().slice(mola.get_index() + 1).filter(func(c): return c is SkeletonModifier3D)
	check(ponta >= 0 and depois.is_empty(), "cabelo comprido tem ossos com mola, por último no esqueleto")
	p.personagem = antes_cabelo
	await get_tree().process_frame
	var gan = main.hud.ganhos
	gan.zerar({"escama": 2})
	gan.observar({"arma:x": {"tipo": "Arma nova", "nome": "X", "icone": "machado"}}, 0.1)
	check(gan.coluna.get_child_count() == 0, "o que já se tinha ao carregar não vira cartão de item")
	gan.observar({}, 2.0)
	gan.observar({"arma:x": {}, "material:escama": {}, "arma:y": {"tipo": "Arma rara", "nome": "Y", "icone": "espada", "raridade": "raro"}}, 0.1)
	check(gan.coluna.get_child_count() == 1, "item novo mostra um cartão, uma vez só")
	gan.zerar({})
	var vol := int(Game.settings["volume"])
	main._change_setting("volume", main._open_pause)
	check(int(Game.settings["volume"]) != vol, "opção de volume muda")
	for i in 5:
		main._change_setting("volume", main._open_pause)
	check(int(Game.settings["volume"]) == vol, "volume dá a volta")
	main.menu.close()
	main._open_pause()
	check(main.menu.is_open and get_tree().paused, "pausa abre e para o jogo")
	main.menu.close()
	check(not get_tree().paused, "fechar a pausa volta ao jogo")
	main._choose_oficio(p, "fundidor", true)
	check(p.oficio == "fundidor" and p.max_health == 125.0, "Fundidor aplica +25% de vida")

	# o mundo pronto e o sino ainda calado: o tempo espera e a bagagem do lobby vai para o estoque e para a mão
	main._enter_preparo()
	var fase0: float = main.phase_left
	await wait(0.3)
	check(main.preparo and main.phase_left == fase0, "antes de o sino tocar o tempo não corre")
	check(Game.START_STOCK.values().all(func(x): return int(x) == 0) and p.weapon_id == "marreta_fornalha" and p.arma_b == "", "começa sem recursos, só com a arma da classe (%s)" % p.weapon_id)
	main._talk(main.pipa)
	check(main.menu.title_label.text == "Pipa Faísca", "falar com a Pipa")
	main.menu.close()
	# mãos nuas: 3 socos numa árvore = 1 madeira; galhos e pedrinhas do chão
	var arv_m = null
	for r in get_tree().get_nodes_in_group("hittable"):
		if r.is_in_group("recursos") and r.kind == "madeira" and r.hits_left > 0:
			arv_m = r
			break
	var mad_s := Game.total("madeira")
	arv_m.take_hit(1.0, p)
	check(Game.total("madeira") == mad_s + 1, "a arma da classe tira 1 madeira por golpe")
	mad_s += 1
	p.weapon_id = "maos"
	p.vestir_arma()
	arv_m.take_hit(1.0, p)
	arv_m.take_hit(1.0, p)
	check(Game.total("madeira") == mad_s, "mãos nuas: 2 socos ainda não dão madeira")
	arv_m.take_hit(1.0, p)
	check(Game.total("madeira") == mad_s + 1, "mãos nuas: o 3º soco dá 1 madeira")
	check(p.firmar_arma_da_classe() and p.weapon_id == "marreta_fornalha" and p.arma_b == "", "quem estiver sem arma recebe a da classe")
	p.vestir_arma()
	var galho = null
	var pedrinha = null
	for it in main.coleta_chao.itens:
		if it["tipo"] == "galho" and galho == null:
			galho = it["no"]
		elif it["tipo"] == "pedrinha" and pedrinha == null:
			pedrinha = it["no"]
	check(galho != null and pedrinha != null and main.coleta_chao.itens.size() >= 30, "galhos e pedrinhas no chão")
	var ped_s := Game.total("pedra")
	main.coleta_chao.interagir(p, galho)
	main.coleta_chao.interagir(p, pedrinha)
	check(Game.total("madeira") == mad_s + 2 and Game.total("pedra") == ped_s + 1 and not galho.visible and not main.coleta_chao.estacoes().has(galho), "pegar galho e pedrinha do chão")
	check(main.coleta_chao.foto().size() == 2, "galhos pegos vão na foto do coop")
	var mad0 := Game.total("madeira")
	main.escolher_item("lenha")
	main.escolher_item("machado")
	main.escolher_item("pedras")
	check(Game.total("madeira") == mad0 + 12 and p.weapon_id == "marreta_fornalha" and p.arma_b == "machado_pedra", "a bagagem dá os itens iniciais, e o machado vai para a secundária")
	check(main.escolhidos.size() == main.itens_permitidos(), "a bagagem respeita o limite de itens")
	Save.account["pele"] = "cyborg-feminine"
	main._apply_cosmetic()
	var mat := p.body_mesh.material_override as StandardMaterial3D
	if p.modelo_tripo():
		check(p.pele == "cyborg-feminine" and mat.albedo_texture != null, "a aparência da conta vai para o personagem (o Tripo mantém a pintura do ofício)")
	else:
		check(mat.albedo_texture.resource_path.contains("cyborg"), "a aparência da conta vai para o personagem")
	Save.account["pele"] = "adventurer"
	main._apply_cosmetic()
	main.begin_season()
	await wait(0.2)
	check(not main.preparo and main.phase_left < main.DAY_LENGTH, "a badalada começa a temporada")
	# aula dos controles com a Pipa, já no Dia 1
	Save.account["tutorial"] = false
	main._oferecer_tutorial()
	check(main.menu.is_open and main.menu.title_label.text == "Pipa Faísca", "Pipa oferece a aula na primeira vez")
	main.menu.close()
	var tut = main.tutorial
	tut.comecar()
	var fase_t: float = main.phase_left
	check(tut.passo == 0 and main.hud.objetivo.visible and tut.alvo() != null, "aula mostra o objetivo e o alvo")
	Game.coletar(p, "madeira", 1)
	await wait(0.1)
	check(tut.passo == 1 and tut.alvo() != null, "aula: pegar do chão")
	Game.coletar(p, "pedra", 1)
	await wait(0.1)
	check(tut.passo == 2, "aula: golpear")
	check(main.phase_left == fase_t, "o Dia 1 espera a aula")
	p.pesado_cd = 0.0
	Input.action_press("ataque_pesado")
	await wait(p.CARGA_MIN + 0.4)
	check(p.carga >= p.CARGA_MIN, "segurar o ataque pesado carrega o golpe")
	Input.action_release("ataque_pesado")
	check(tut.passo == 3, "aula: ataque pesado")
	await wait(0.5)
	p.rolar(Vector3.FORWARD)
	await wait(0.1)
	check(tut.passo == 4, "aula: rolar")
	Input.action_press("skill")
	await wait(0.1)
	Input.action_release("skill")
	check(not tut.ativo() and bool(Save.account.get("tutorial", false)) and not main.hud.objetivo.visible, "a aula termina e fica na conta")
	# a troca de arma tem a sua vez: quando chega a primeira secundária
	var arma_tr: String = p.weapon_id
	var cinto_tr: String = p.arma_b
	p.weapon_id = p.arma_da_classe()
	p.arma_b = "lanca_sal"
	Save.account["aula_troca"] = false
	tut._troca = 0.0
	tut._troca_vista = false
	await wait(0.1)
	check(main.hud.objetivo.visible and main.hud.objetivo.text.contains(Game.tecla("trocar_arma")), "duas armas pela primeira vez: a dica ensina a trocar (%s)" % main.hud.objetivo.text)
	p.trocar_arma()
	while p._troca_t >= 0.0:
		await wait(0.02)
	await wait(0.1)
	check(p.weapon_id == "lanca_sal" and bool(Save.account.get("aula_troca", false)) and not main.hud.objetivo.visible, "trocou: a dica sai e fica na conta")
	p.weapon_id = arma_tr
	p.arma_b = cinto_tr
	p.apply_loadout()
	p.skill_cd = 0.0
	await wait(0.1)
	check(Musica.faixa == "dia", "música do dia")
	# eventos aleatórios
	var dia0: int = main.day
	# o Tobias só vem depois da primeira barca consertada: nem em dia par, nem no sorteio do evento dele
	var barcas_antes: Array = Game.unlocks.keys().filter(func(k): return String(k).begins_with("balsa:"))
	main.day = 6
	main.caravana.dia_iniciado = -1
	main._update_caravan()
	var veio_antes: bool = main.caravana.aqui()
	for i in 60:
		main._sortear_evento("dia")
		veio_antes = veio_antes or main.evento == "caravana"
	main.definir_evento("")
	check(barcas_antes.is_empty() and not veio_antes, "sem barca consertada, o Tobias não vem")
	Game.unlocks["balsa:bosque"] = true
	main._update_caravan()
	check(not main.caravana.aqui(), "consertada no meio do dia, ele só vem no próximo dia de caravana")
	main.day = 5
	var vistos := {}
	var anterior := ""
	var repetiu := false
	for i in 60:
		main._sortear_evento("dia")
		if main.evento != "":
			vistos[main.evento] = true
			repetiu = repetiu or main.evento == anterior
			anterior = main.evento
	check(vistos.size() == 3 and not repetiu and vistos.keys().all(func(x): return Game.EVENTOS[x]["fase"] == "dia"), "sorteio de eventos do dia")
	main.day = dia0
	main.definir_evento("caravana")
	check(main.caravana.aqui() and main.day % 2 == 1, "Caravana Fora de Hora traz o Tobias em dia ímpar")
	main.caravana.parar()
	main.definir_evento("colheita")
	var arv = null
	for r in get_tree().get_nodes_in_group("hittable"):
		if r.is_in_group("recursos") and r.kind == "madeira" and r.hits_left > 0:
			arv = r
			break
	var m0 := Game.total("madeira")
	arv.take_hit(1.0, p)
	check(Game.total("madeira") == m0 + int(p.gather) * 2, "Colheita Farta dobra a coleta")
	main.is_night = true
	main.definir_evento("lua_cinza")
	var forte = main._make_enemy("enfumado", Vector3(0, 0.3, -24))
	main.definir_evento("")
	var normal = main._make_enemy("enfumado", Vector3(2, 0.3, -24))
	check(is_equal_approx(forte.max_health, normal.max_health * 1.3), "Lua de Cinza fortalece os Enfumados")
	forte.queue_free()
	normal.queue_free()
	main.is_night = false
	main.caravana.dia_iniciado = -1
	main._update_caravan()
	check(not main.caravana.aqui(), "sem evento, Tobias só vem em dia par")
	# Caravana do Sal com escolta (o caminho inteiro, com portão e obstáculos, é de tests/caravana_teste.tscn)
	var dia_c: int = main.day
	main.day = 6
	main.caravana.dia_iniciado = -1
	main._update_caravan()
	var car = main.caravana
	check(car.estado == "chegando" and car.modo == "vem" and main.relevo.no_mar(car.barca.global_position), "a Caravana vem de barca pelo mar")
	var passos_c := 0
	while not car.a_caminho() and passos_c < 200:
		car._process(0.5)
		passos_c += 1
	check(car.a_caminho() and main.tobias.visible and Util.flat_dist(main.tobias.global_position, Vector3.ZERO) > 60.0, "Tobias desembarca no Cais do Sal (%d passos)" % passos_c)
	# esperam terra adentro, no começo da trilha: ao passar por elas, vão nele
	var embosc: Array = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.emboscada and Util.flat_dist(e.global_position, main.tobias.global_position) < 40.0)
	if not embosc.is_empty():
		embosc[0].global_position = main.tobias.global_position - car.traco.para_agua * 8.0
	check(embosc.size() >= 2 and embosc[0]._pick_target() == main.tobias, "emboscada mira o Tobias")
	passos_c = 0
	while car.estado == "caminho" and passos_c < 800:
		for e in get_tree().get_nodes_in_group("enemies"):
			if not e.is_colossus and Util.flat_dist(e.global_position, main.tobias.global_position) < 20.0:
				e.take_hit(1e6, null)
		car._process(0.25)
		passos_c += 1
	check(car.estado == "chegou" and car.ofertas.filter(func(o_c): return o_c["tipo"] != "receita").size() == 2 and car.ofertas.any(func(o_c): return o_c["tipo"] == "receita") and Util.flat_dist(main.tobias.global_position, car.destino()) < 1.0, "escolta leva o Tobias até a vila (%d passos)" % passos_c)
	Game.add("brasa", 100)
	Game.add("sal", 100)
	var oferta: Dictionary = car.ofertas[0]
	var antes_compra := [p.weapon_id, p.armor_id, Game.unlocks.duplicate(), p.arma_b]
	var n_ofertas: int = car.ofertas.size()
	car.comprar(p, 0)
	main.menu.close()
	var comprou: bool = (oferta["tipo"] == "arma" and p.secundaria() == oferta["id"] and p.arma_da_classe() in [p.weapon_id, p.arma_b]) or (oferta["tipo"] == "armadura" and p.armor_id == oferta["id"]) or oferta["tipo"] == "sino"
	check(comprou and car.ofertas.size() == n_ofertas - 1, "comprar raro da Caravana (%s)" % car.nome_oferta(oferta))
	p.weapon_id = antes_compra[0]
	p.armor_id = antes_compra[1]
	Game.unlocks = antes_compra[2]
	p.arma_b = antes_compra[3]
	p.apply_loadout(true)
	# as pistas da história: o pedaço de bronze, a conversa do barqueiro e o sino do fundo da névoa
	var pst = main.pistas
	Game.add("pedra", 20)
	var fala_antes: String = pst.do_barqueiro()
	check(pst.opcao()["enabled"] and not pst.na_conta(), "o Tobias vende o pedaço de bronze")
	pst.opcao()["action"].call()
	main.menu.close()
	await wait(0.1)
	check(Game.unlocks.has(pst.CHAVE) and pst.na_conta() and not pst.opcao()["enabled"], "o pedaço de bronze fica com o grupo e na conta, e só se compra uma vez")
	pst.prosa += 1
	check(pst.do_barqueiro() != fala_antes and pst.do_barqueiro() == main.Dialogos.BARQUEIRO_BRONZE, "o barqueiro reconhece o bronze na viagem seguinte")
	pst.prosa = 0
	var noites_s: Array = range(1, 21).filter(pst.noite_de_sino)
	check(noites_s.size() >= 6 and not noites_s.any(func(n_s): return main.BOSS_NIGHTS.has(n_s)), "o sino do fundo toca em noites sem colosso (%s)" % [noites_s])
	main.day = 8
	car.parar()
	car.dia_iniciado = -1
	main._update_caravan()
	while not car.a_caminho() and car.tempo_mar < 100.0:
		car._process(0.5)
	car.ferir(1000.0)
	check(car.estado == "fugiu" and not main.tobias.visible, "Tobias foge se cair na escolta")
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_colossus:
			e.take_hit(1e6, null)
	main.day = dia_c
	main._update_caravan()
	Game.unlocks.erase("balsa:bosque")
	main._open_forge(p, "armadura")
	check(main.menu.title_label.text.contains("Nena"), "Nena Couraça vende armaduras")
	main.menu.close()

	for k in Game.stock.keys():
		Game.add(k, 200)
	p.equipar(p.arma_da_classe())
	main._craft(p, "arma", "martelo_pedra")
	main.menu.close()
	check(p.weapon_id == p.arma_da_classe() and p.arma_b == "martelo_pedra" and p.gather == 1, "a arma forjada vai para a secundária")
	var pago := Game.total("madeira")
	main._craft(p, "arma", "martelo_pedra")
	main.menu.close()
	check(p.weapon_id == "martelo_pedra" and p.arma_b == p.arma_da_classe() and p.gather == 3 and Game.total("madeira") == pago, "e o Ivo a põe na mão sem cobrar de novo")
	main._craft(p, "armadura", "couraca_pedra")
	main.menu.close()
	check(p.defense > 0.0, "forja troca a armadura")

	Game.stock["cinza"] = 0
	main._upgrade_bell()
	main.menu.close()
	check(main.bell.level == 1, "sem cinza-viva da Fenda o sino não sobe")
	Game.add("cinza", 5)
	main._upgrade_bell()
	main.menu.close()
	main._upgrade_bell()
	main.menu.close()
	check(main.bell.level == 3 and Game.total("cinza") == 0, "sino sobe até o nível 3 com cinza-viva")

	check(main.try_build("muro", Vector3(10, 0, 10), Vector3.FORWARD, p), "constrói muro")
	check(main.try_build("torre", Vector3(-10, 0, 10), Vector3.FORWARD, p), "constrói torre")
	check(not main.try_build("torre", Vector3(-10, 0, 10), Vector3.FORWARD, p), "não constrói em cima de outra")
	main._choose_oficio(p, "armadilheiro", false)
	# com personagem criado, o corpo é o da criação (o ofício fica no lenço, na arma e na armadura)
	check(p.oficio == "armadilheiro" and String(p.modelo.get_meta("arquivo")) == "jog_base_feminino" and p.weapon.get_child_count() > 0 and p.modelo.get_parent() == p.visual,
		"trocar de ofício mantém o personagem criado e a arma")
	check(main.build_cost("torre", p)["pedra"] == 3, "Armadilheiro paga metade na torre")
	check(main.try_build("armadilha", Vector3(0, 0, 12), Vector3.FORWARD, p), "constrói armadilha")

	# muralha, portões com bases de torre e vigias
	var trechos := get_tree().get_nodes_in_group("muralha")
	check(trechos.size() > 30, "muralha cerca a vila (%d trechos)" % trechos.size())
	check(get_tree().get_nodes_in_group("bases_torre").size() == 8 and get_tree().get_nodes_in_group("vigias").size() == 4, "8 bases de torre e 4 vigias nos portões")
	main._upgrade_muralha()
	check(main.muralha_nivel == 2 and trechos[0].max_health > 300.0, "reforçar a muralha (nível 2)")
	trechos[0].take_damage(99999.0)
	check(trechos[0].caido(), "trecho da muralha cai")
	main._repair_muralha()
	check(not trechos[0].caido() and trechos[0].health == trechos[0].max_health, "conserto reergue a muralha")
	var base0 = get_tree().get_nodes_in_group("bases_torre")[0]
	main._build_on_base(p, base0)
	main._refresh_bases()
	check(not base0.visible, "torre construída na base do portão")
	var vig = get_tree().get_nodes_in_group("vigias")[0]
	var alvo_v = main._make_enemy("enfumado", vig.post + Vector3(2.0, 0.3, 0))
	alvo_v.stun(3.0)
	await wait(2.0)
	check(not is_instance_valid(alvo_v) or alvo_v.health < alvo_v.max_health, "vigia defende o portão")
	# sons: arquivos gravados carregados e som de fundo conforme o lugar
	check(Fx.gravados.size() == Fx.ARQUIVOS.size(), "efeitos sonoros gravados carregados (%d de %d)" % [Fx.gravados.size(), Fx.ARQUIVOS.size()])
	var amb0: Dictionary = main.ambiente.alvos()
	check(main.is_night or float(amb0["amb_vila"]) > 0.5 if Util_dist(p.global_position, Vector3.ZERO) < 15.0 else true, "som da vila perto do Sino")
	check(float(amb0["amb_vento"]) > 0.0, "vento no fundo")
	# mundo vivo: moradores andam de dia, falam com quem passa e somem à noite; luz muda com a hora
	check(main.moradores.gente.size() == 6 and main.moradores.pontos.size() >= 3, "6 moradores com pontos pela vila")
	var mor0: Dictionary = main.moradores.gente[0]
	var lugares_mor := []
	for t_mor in range(0, 200, 5):
		var a_mor: Array = main.moradores.onde(mor0, float(t_mor))
		if lugares_mor.all(func(q): return Util_dist(q, a_mor[0]) > 0.5):
			lugares_mor.append(a_mor[0])
	check(lugares_mor.size() >= 3, "morador segue uma rotina pela vila (%d lugares)" % lugares_mor.size())
	var dentro_mor := 0
	for g_mor in main.moradores.gente:
		for t_mor in range(0, 240, 1):
			var a_m: Array = main.moradores.onde(g_mor, float(t_mor))
			if Util_dist(a_m[0], main.bell.global_position) < main.bell.PATAMAR_RAIO - 0.1:
				dentro_mor += 1
	check(dentro_mor == 0, "moradores desviam do Sino e da base dele (%d vezes dentro)" % dentro_mor)
	check(main.moradores.fala(0.1) != "" and main.moradores.fala(0.9) != "", "moradores têm falas de manhã e no fim do dia")
	var fase_luz: float = main.phase_left
	main.phase_left = main.duracao_dia() * 0.98
	var manha: Dictionary = main.luz_da_hora()
	main.phase_left = main.duracao_dia() * 0.03
	var tarde: Dictionary = main.luz_da_hora()
	main.phase_left = fase_luz
	check(Color(tarde["cor_sol"]).g < Color(manha["cor_sol"]).g and float(manha["nevoa"]) > 1.3, "manhã com névoa, entardecer dourado")
	# portões: os monstros só batem neles (e nas torres), nunca no muro; quando um cai, os mercadores lutam
	var portoes := get_tree().get_nodes_in_group("portoes")
	check(portoes.size() == 4 and portoes.all(func(g): return g.is_in_group("muralha")), "4 portões na muralha")
	check(main.is_night or main.vila_sob_ataque() or portoes.any(func(g): return g.aberto or g.caido()), "de dia os portões se abrem sozinhos")
	for g in portoes:
		g.definir_aberto(false)  # daqui em diante, fechados
	var fora = main._make_enemy("enfumado", Vector3(28.0, 0.3, 0.0))
	fora.set_physics_process(false)
	var alvo_fora = fora._pick_target()
	check(alvo_fora != null and alvo_fora.is_in_group("portoes"), "Enfumado fora da muralha vai atrás do portão, não do muro")
	var rota_f: Vector3 = fora._rota(main.bell.global_position)
	check(Vector2(rota_f.x, rota_f.z).length() > main.MURO_RAIO, "Enfumado contorna até a frente do portão")
	var muro_j = null
	if main.try_build("muro", Vector3(27.0, 0, 3.0), Vector3.RIGHT, null, true):
		for st in get_tree().get_nodes_in_group("structures"):
			if st.kind == "muro":
				muro_j = st
	fora.global_position = Vector3(27.0, 0.3, 4.2)
	var alvo_m = fora._pick_target()
	check(muro_j == null or alvo_m != muro_j, "Enfumado não bate no muro dos jogadores")
	if muro_j != null:
		muro_j.remove_from_group("structures")
		muro_j.remove_from_group("village")
		muro_j.queue_free()
	fora.take_hit(99999.0, null)
	var g0 = portoes[0]
	# casa do Ivo é a banca (pode estar fora dela, lutando com algo de um teste anterior)
	var casa_ivo: Vector3 = main.defesa._estado[main.ivo]["casa"] if main.defesa._estado.has(main.ivo) else main.ivo.global_position
	g0.take_damage(99999.0, fora)
	check(g0.caido() and g0.desabado and not g0.portaria.visible, "sem vida, a portaria inteira desaba também com monstro comum")
	var invasor = main._make_enemy("enfumado", casa_ivo + Vector3(4.0, 0.3, 0.0))
	invasor.stun(60.0)
	var saiu := false
	for _i in 25:
		await wait(0.1)
		saiu = saiu or main.defesa.em_combate()
	check(main.defesa.ativa or saiu, "Enfumado dentro da vila: mercadores em guarda")
	check(not is_instance_valid(invasor) or invasor.health < invasor.max_health, "Ivo pega o malho e bate no Enfumado")
	check(saiu, "Ivo sai da banca para lutar")
	if is_instance_valid(invasor):
		invasor.take_hit(99999.0, null)
	# os mercadores lutam com qualquer Enfumado dentro da vila: limpa a vila para eles voltarem
	for e_v in get_tree().get_nodes_in_group("enemies"):
		if Util_dist(e_v.global_position, Vector3.ZERO) < main.MURO_RAIO + 2.0 and not e_v.is_guard:
			e_v._remove()
	g0.reerguer()
	await wait(0.2)
	main.defesa._guarda_left = 0.0
	await wait(0.5)
	for _w in 20:
		if Util_dist(main.ivo.global_position, casa_ivo) < 0.3:
			break
		await wait(0.5)
	check(not g0.caido() and not main.defesa.ativa and Util_dist(main.ivo.global_position, casa_ivo) < 0.3, "portão consertado: Ivo volta para a forja")
	# o colosso derruba a portaria inteira (e o muro do lado); o conserto põe tudo de volta
	main._spawn_boss("eco", 0)
	var col_p = main.colossus
	main.colossus = null
	col_p.set_physics_process(false)
	for _g in 7:
		g0.take_damage(1.0, col_p)
	check(g0.caido() and g0.desabado and not g0.portaria.visible and g0.vida_rede() == -1.0, "colosso derruba a portaria inteira em 7 golpes")
	check(trechos.any(func(m): return m.tombado), "o muro dos dois lados tomba junto")
	g0.reerguer()
	check(not g0.desabado and g0.portaria.visible and trechos.all(func(m): return not m.tombado and not m.caido()), "conserto reergue a portaria e o muro do lado")
	col_p.queue_free()

	# equipamento visível, oficinas, armas raras/lendárias e treino dos vigias
	check(p.weapon.get_parent().get_parent() is BoneAttachment3D and p.weapon.get_child_count() > 0, "arma presa na mão do personagem")
	var pecas_couraca: int = p.armor_parts.size()
	var filhos := 0
	for n in p.armor_parts:
		# peças presas nos ossos (nós com malhas dentro) ou vestidas na pele (a própria malha, ver armadura_pele.gd)
		filhos += n.get_child_count() + (1 if n is MeshInstance3D and (n as MeshInstance3D).mesh != null else 0)
	check(pecas_couraca > 0 and filhos > 0, "armadura visível no corpo")
	main._open_forge(p, "arma")
	var rara_bloqueada := false
	for b in main.menu.list.get_children():
		if String(b.get_meta("rotulo", b.text)).contains("Racha-Névoa") and b.disabled and String(b.get_meta("rotulo", b.text)).contains("forja nível 2"):
			rara_bloqueada = true
	main.menu.close()
	check(rara_bloqueada, "arma rara pede a forja nível 2")
	var frag_of := Game.fragments
	Game.fragments = 0
	Game.add("madeira", 40)
	Game.add("pedra", 40)
	Game.add("brasa", 40)
	main._melhorar_oficina(p, "ivo")
	main.menu.close()
	check(main.oficinas["ivo"] == 1, "a forja nível 2 só sobe depois do 1º colosso")
	main._open_forge(p, "arma")
	var txt_of := ""
	for b_of in main.menu.list.get_children():
		txt_of += String(b_of.get_meta("rotulo", b_of.text)) + "\n"
	main.menu.close()
	check(txt_of.contains("fragmento"), "Ivo avisa que a forja espera o 1º fragmento do Sino")
	Game.fragments = 3
	main._melhorar_oficina(p, "ivo")
	main.menu.close()
	check(main.oficinas["ivo"] == 2 and main.ivo.placa.text.contains("nível 2"), "melhorar a forja do Ivo")
	const DeClasse = preload("res://scripts/armas_de_classe.gd")
	var da_classe: String = p.arma_da_classe()
	check(DeClasse.dano(da_classe) > float(Game.WEAPONS[da_classe]["dano"]) * 1.5 and DeClasse.coleta(da_classe) == int(Game.WEAPONS[da_classe]["coleta"]) + 1 and DeClasse.dano("martelo_pedra") == 38.0,
		"a arma da classe melhora com a forja (dano %d), e as outras não" % int(DeClasse.dano(da_classe)))
	main._open_forge(p, "arma")
	var txt_rc := ""
	for b_rc in main.menu.list.get_children():
		txt_rc += String(b_rc.get_meta("rotulo", b_rc.text)) + "\n"
	main.menu.close()
	check(txt_rc.contains("precisa da receita"), "arma rara pede a receita da Caravana")
	main.caravana.ofertas = [{"tipo": "receita", "id": "racha_nevoa", "custo": {}}]
	main.caravana.comprar(p, 0)
	main.menu.close()
	check(main.tem_receita("racha_nevoa"), "comprar a receita na Caravana libera a rara no Ivo")
	Game.unlocks["receita:couraca_brasa"] = true
	main._craft(p, "arma", "racha_nevoa")
	main.menu.close()
	check(p.weapon_id == "racha_nevoa" and Game.unlocks.has("arma:martelo_pedra"), "comprar arma rara (a antiga fica guardada)")
	var est_madeira := Game.total("madeira")
	main._craft(p, "arma", "martelo_pedra")
	main.menu.close()
	check(p.weapon_id == "martelo_pedra" and Game.total("madeira") == est_madeira, "pegar arma guardada de volta, de graça")
	main._melhorar_oficina(p, "nena")
	main._melhorar_oficina(p, "nena")
	main.menu.close()
	Game.add("obsidiana", 6)
	Game.add("enxofre", 4)
	main._craft(p, "armadura", "couraca_brasa")
	main.menu.close()
	check(p.armor_id == "couraca_brasa" and main.oficinas["nena"] == 3, "curtume nível 3 e Couraça Brasa-Viva")
	Game.fragments = frag_of
	check(Game.WEAPONS["martelo_pedra"]["dano"] < Game.WEAPONS["lanca_mare"]["dano"] and Game.WEAPONS["racha_nevoa"]["dano"] < Game.WEAPONS["tenaz_carapacu"]["dano"], "comuns < raras < lendárias")
	# habilidades
	p.global_position = Vector3(0, 1, 10)
	p.facing = Vector3(0, 0, 1)
	p.visual.rotation.y = Util.yaw_for(p.facing)
	await wait(0.1)
	var testes := {"tenaz_carapacu": "marca", "fuso_cinza": "cura", "malho_lodo": "respingo", "lanca_mare": "onda", "badalo_arauto": "badalada"}
	for arma in testes:
		Game.unlocks["arma:" + arma] = true
		main._craft(p, "arma", arma)
		main.menu.close()
		var e1 = main._make_enemy("bruto", p.global_position + Vector3(0, -0.7, 1.6))
		var e2 = main._make_enemy("bruto", p.global_position + Vector3(0.9, -0.7, 2.6 if arma == "malho_lodo" else 5.5))
		for en in [e1, e2]:
			en.set_physics_process(false)
		await wait(0.05)
		p.health = p.max_health * 0.5
		var hp_p: float = p.health
		var hp2: float = e2.health
		var golpes := 5 if arma == "badalo_arauto" else 1
		for i in golpes:
			p._attack()
			e1.health = e1.max_health
		var ok := false
		match arma:
			"tenaz_carapacu":
				ok = e1.mark_left > 0.0
			"fuso_cinza":
				ok = p.health > hp_p
			"malho_lodo", "lanca_mare":
				ok = e2.health < hp2
			"badalo_arauto":
				ok = e1.stun_left > 0.0 and p.hit_count >= 5
		check(ok, "habilidade lendária/rara: %s (%s)" % [testes[arma], arma])
		e1._remove()
		e2._remove()
		await wait(0.05)
	# arma lendária caída
	var arma_rel: String = p.weapon_id
	var caida0 = main._soltar_arma("tenaz_carapacu", Vector3(0, 0, 12))
	main._pegar_arma(p, caida0)
	check(p.weapon_id == arma_rel and Game.unlocks.has("arma:tenaz_carapacu"), "antes da forja nível 3 a lendária vira relíquia guardada")
	main._open_forge(p, "arma")
	var txt_rel := ""
	for b_rel in main.menu.list.get_children():
		txt_rel += String(b_rel.get_meta("rotulo", b_rel.text)) + "\n"
	main.menu.close()
	check(txt_rel.contains("relíquia guardada"), "Ivo guarda a relíquia até a forja nível 3")
	main.set_oficina("ivo", 3)
	var caida = main._soltar_arma("lamina_sino", Vector3(0, 0, 12))
	main._pegar_arma(p, caida)
	check(p.weapon_id == "lamina_sino" and Game.unlocks.has("arma:lamina_sino"), "pegar arma lendária caída (forja nível 3)")
	# a do chefe chega sozinha: só toma o lugar de uma secundária mais fraca, e a da mão continua
	var cinto_antes: String = p.arma_b
	p.weapon_id = p.arma_da_classe()
	p.arma_b = "machado_pedra"
	Game.unlocks.erase("arma:machado_pedra")
	var linha: String = main.entregar_do_chefe("tenaz_carapacu", p.global_position)
	await wait(0.1)
	check(p.weapon_id == p.arma_da_classe() and p.arma_b == "tenaz_carapacu" and linha.begins_with("Você ficou com a arma lendária") and Game.unlocks.has("arma:machado_pedra"), "a arma do chefe vira a secundária no lugar da mais fraca (%s)" % linha)
	p.arma_b = "malho_lodo"
	var cabe: bool = p.cabe_arma("tenaz_carapacu")
	linha = main.entregar_do_chefe("tenaz_carapacu", p.global_position)
	await wait(0.1)
	check(not cabe and p.weapon_id == p.arma_da_classe() and p.arma_b == "malho_lodo" and linha.contains("guardada com o Ivo"), "secundária melhor que a do chefe fica, e o Ivo guarda a nova (%s)" % linha)
	main.oficinas["ivo"] = 2
	linha = main.entregar_do_chefe("tenaz_carapacu", p.global_position)
	main.oficinas["ivo"] = 3
	check(linha.contains("relíquia"), "antes da forja nível 3 o aviso diz com quem ficou a relíquia")
	p.weapon_id = "lamina_sino"
	p.arma_b = cinto_antes
	p.vestir_arma()
	# vigias
	for v_t in get_tree().get_nodes_in_group("vigias"):
		main._treinar_vigia(v_t)
		main._treinar_vigia(v_t)
	main.vigias_nivel = 3
	var v0 = get_tree().get_nodes_in_group("vigias")[0]
	check(v0.nivel == 3 and v0.max_health == 320.0 and v0.dano == 32.0 and String(v0.modelo.get_meta("arquivo", "")) == "npc_vigia_guarda_sino", "treinar os vigias até a Guarda do Sino (troca para o modelo da Guarda)")
	Save.save_season(main)
	var salvo = JSON.parse_string(FileAccess.get_file_as_string(Save.season_path))
	check(salvo != null and int(salvo["vigias"]) == 3 and int(salvo["oficinas"]["nena"]) == 3, "salvamento guarda oficinas e treino")
	# os outros ofícios
	p.global_position = Vector3(0, 1, 15)
	p.facing = Vector3(0, 0, 1)
	await wait(0.2)
	main._choose_oficio(p, "batedor", false)
	var alvo = main._make_enemy("bruto", Vector3(0, 0.3, 22))
	await wait(0.2)
	var hp0: float = alvo.health
	p._use_skill()
	await wait(0.4)
	check(alvo.mark_left > 0.0 and alvo.health < hp0, "Batedor marca e fere com a funda")
	main._choose_oficio(p, "curandeira", false)
	p.health = 20.0
	p._use_skill()
	await wait(1.0)
	check(p.health > 30.0, "círculo de sal cura")
	main._choose_oficio(p, "andarilho", false)
	p._use_skill()
	check(p.mist_left > 0.0 and p.speed_mult > 1.0, "Andarilho corre sobre a névoa")
	main._choose_oficio(p, "sineiro", false)
	p._use_skill()
	check(p.damage_mult() > 1.0, "Sineiro aumenta o dano")
	# Baluarte: escudo no braço e Investida de Escudo (o resto da classe está em tests/classes_teste.tscn)
	main._choose_oficio(p, "baluarte", false)
	check(p.escudo_no != null and Game.OFICIOS["baluarte"]["arma"] == "espada_vigia", "Baluarte carrega o escudo")
	p.skill_cd = 0.0
	p.facing = Vector3(0, 0, 1)
	var alvo_bal = main._make_enemy("bruto", p.global_position + Vector3(0, 0.3, 3))
	alvo_bal.set_physics_process(false)
	alvo_bal.max_health = 900.0
	alvo_bal.health = 900.0
	p._use_skill()
	await wait(0.6)
	check(alvo_bal.health < 900.0 and alvo_bal.stun_left > 0.0 and p.skill_cd > 0.0, "Investida de Escudo fere e atordoa")
	alvo_bal.take_hit(9999.0, p)
	# Mago: o dardo do cajado voa até o alvo e a Roda dos Elementos vira a cada poder (o resto está em tests/mago_teste.tscn)
	main._choose_oficio(p, "mago", false)
	var arma_do_teste: String = p.weapon_id
	var lugar_do_teste: Vector3 = p.global_position
	p.weapon_id = Game.OFICIOS["mago"]["arma"]
	p.apply_loadout()
	p.global_position = Vector3(-30, 1, 30)  # longe do Bruto da funda, que levaria o dardo
	p.skill_cd = 0.0
	p.attack_cd = 0.0
	p.facing = Vector3(0, 0, 1)
	var alvo_mago = main._make_enemy("bruto", p.global_position + Vector3(0, 0.3, 6))
	alvo_mago.set_physics_process(false)
	alvo_mago.max_health = 900.0
	alvo_mago.health = 900.0
	p._attack()
	await wait(0.8)
	var vida_dardo: float = alvo_mago.health
	check(vida_dardo < 900.0, "o cajado do Mago fere de longe")
	p.facing = Vector3(0, 0, 1)
	p._use_skill()
	await wait(0.9)
	check(alvo_mago.health < vida_dardo and p.mago.elemento() == "gelo" and p.skill_cd > 0.0, "a Bola de Fogo fere e a Roda dos Elementos vira para o gelo")
	alvo_mago.take_hit(9999.0, p)
	p.weapon_id = arma_do_teste
	p.apply_loadout()
	p.global_position = lugar_do_teste
	# Bardo: canção para o grupo
	main._choose_oficio(p, "bardo", false)
	var dm_bardo: float = p.damage_mult()
	p.oficio = "batedor"
	var dm_sem: float = p.damage_mult()
	p.oficio = "bardo"
	check(p.perto_de_bardo() and is_equal_approx(dm_bardo / dm_sem, p.TOADA_DANO), "Bardo: quem está perto bate 10% mais forte")
	p._use_skill()
	await wait(0.3)
	check(p.cantando_left > 0.0 and p.cancao_left > 0.0, "Bardo canta e embala o grupo")
	p.health = 60.0
	var def_b: float = p.defense
	p.take_damage(20.0)
	check(is_equal_approx(p.health, 60.0 - 20.0 * (1.0 - def_b - p.CANCAO_DEFESA)) or p.health > 60.0 - 20.0 * (1.0 - def_b), "canção: leva menos dano")
	p.cantando_left = 0.0
	# Caçador: laços que prendem e marcam
	main._choose_oficio(p, "cacador", false)
	p.global_position = Vector3(-30, 1, 30)
	p.facing = Vector3(0, 0, 1)
	for k_l in 4:
		p.skill_cd = 0.0
		p.global_position = Vector3(-30 + k_l * 3.0, 1, 30)
		p._use_skill()
		await wait(0.05)
	var lacos := get_tree().get_nodes_in_group("traps").filter(func(t): return t.kind == "laco")
	check(lacos.size() == p.LACOS_MAX, "Caçador arma até 3 laços (o mais velho se solta) (%d)" % lacos.size())
	var laco0 = lacos[0]
	var presa = main._make_enemy("enfumado", laco0.global_position + Vector3(0, 0.3, 0))
	await wait(0.3)
	check(presa.stun_left > 0.0 and presa.mark_left > 0.0 and not is_instance_valid(laco0) or (is_instance_valid(laco0) and laco0.health <= 0.0), "laço prende e marca quem pisa")
	var hp_presa: float = presa.health
	presa.take_hit(10.0, p)
	check(absf((hp_presa - presa.health) - 10.0 * 1.5 * 1.3) < 0.6 or hp_presa - presa.health > 10.0 * 1.5 * 1.29, "Caçador fere mais a presa presa (%.1f)" % (hp_presa - presa.health))
	presa.take_hit(9999.0, p)
	for t in get_tree().get_nodes_in_group("traps"):
		if t.kind == "laco":
			t.queue_free()
	check(Game.COMBOS["contraponto"]["quem"] == "bardo" and main.ProgressaoScript.OFICIO.has("bardo") and main.ProgressaoScript.OFICIO.has("cacador"), "combos e árvores dos ofícios novos")
	if is_instance_valid(alvo):
		alvo.take_hit(9999.0, p)
	main._choose_oficio(p, "fundidor", false)
	p.global_position = Vector3(0, 1, 6)
	await wait(0.2)

	main.interact(p)
	main.menu.close()

	# mundo: terra contínua com biomas, trilhas, lagos, baús, acampamentos
	check(main.plateaus.size() == 9, "9 regiões (vila, 4 de fora e 4 ninhos)")
	var biomas_vistos := {}
	for pl_b in main.plateaus:
		biomas_vistos[pl_b["bioma"]] = true
	check(biomas_vistos.size() == 9, "cada região com seu bioma (%d)" % biomas_vistos.size())
	check(main.pontes.size() == 8 and main.lagos.size() >= 5, "8 trilhas e lagos (%d)" % main.lagos.size())
	check(main.chests.size() == 8 + main.relevo.ilhotas.filter(func(i): return i["tipo"] != "segredo").size() + main.marcos.marcos.size(), "8 baús (mais os das ilhotas e um por marco)")
	check(main.guards.size() >= 10, "acampamentos com guardas")
	var a := deg_to_rad(45.0)
	var dir := Vector3(cos(a), 0, sin(a))
	p.global_position = dir * 70.0 + Vector3(0, main.altura(dir * 70.0) + 1.0, 0)
	await wait(0.5)
	check(p.global_position.y > main.altura(p.global_position) - 1.0, "a Terra do Sino é contínua da vila até a beira do mar")
	check(main.plateau_at(dir * (main.OUTER_DIST - 40.0)) != null and main.plateau_at(dir * (main.OUTER_DIST - 40.0))["nome"] == "Bosque Alto", "a trilha do nordeste, depois do mar, chega ao Bosque Alto")
	check(main.plateau_at(Vector3(main.MAPA_RAIO + 5.0, 0, 0)) == null and main.plateau_at(main.lagos[0][0]) == null, "fora do mapa e dentro do lago não é chão")
	check(not main.try_build("muro", main.lagos[0][0], Vector3.FORWARD, p, true), "não dá para construir na água")
	for fx_n in 30:
		main._spawn_enemy(false)
	var ondas_ok := true
	for e_o in get_tree().get_nodes_in_group("enemies"):
		if not e_o.is_guard and not e_o.is_colossus and (main.em_lago(e_o.global_position) or Util.flat_dist(e_o.global_position, Vector3.ZERO) < main.PLATEAU_RADIUS):
			ondas_ok = false
	check(ondas_ok, "ondas sobem em volta da vila, fora dos lagos")
	for e_o in get_tree().get_nodes_in_group("enemies"):
		if not e_o.is_guard and not e_o.is_colossus:
			e_o.queue_free()
	await wait(0.1)
	var before := Game.total("madeira")
	p.global_position = main.chests[0].global_position + Vector3(0, 0.5, 1.4)
	await wait(0.2)
	# um bicho solto ou uma arma caída perto do baú, ou um menu aberto por um aviso, pegaria o E antes dele
	await interagir(p, main.chests[0])
	check(main.chests[0].opened and Game.total("madeira") > before, "baú abre e dá material (aberto %s, madeira %d para %d)" % [main.chests[0].opened, before, Game.total("madeira")])
	# enfeites do mapa: toda árvore dá madeira, toda pedra dá pedra, todo sal dá sal
	var col_cen = main.coleta
	var gather_antes: int = p.gather
	p.gather = 3
	for tipo_c in ["madeira", "pedra", "sal"]:
		for fixo_c in [false, true]:
			var id_c := -1
			for i_c in col_cen.itens.size():
				var it_c: Dictionary = col_cen.itens[i_c]
				if it_c["tipo"] != tipo_c or bool(it_c["fixo"]) != fixo_c or it_c["refs"].is_empty() or int(it_c["golpes"]) <= 0:
					continue
				var livre_c := true
				for h_c in get_tree().get_nodes_in_group("hittable"):
					if Util_dist(h_c.global_position, it_c["pos"]) < 7.0:
						livre_c = false
						break
				if livre_c:
					id_c = i_c
					break
			if id_c < 0:
				if not fixo_c:
					check(false, "achou enfeite de %s para colher" % tipo_c)
				continue
			var it_s: Dictionary = col_cen.itens[id_c]
			var pos_c: Vector3 = it_s["pos"]
			var lado_c := Vector3(1, 0, 0)
			p.global_position = pos_c + lado_c * (float(it_s["raio"]) + 0.6) + Vector3(0, main.altura(pos_c) + 0.5, 0)
			p.facing = -lado_c
			var antes_c := Game.total(tipo_c)
			for g_c in col_cen.GOLPES[tipo_c]:
				p.attack_cd = 0.0
				p._attack()
			check(Game.total(tipo_c) > antes_c, "enfeite de %s%s dá %s" % [tipo_c, " (paredão)" if fixo_c else "", tipo_c])
			# (sem tela, o MultiMesh não guarda as cópias: confere pela colisão e pela foto da rede)
			await wait(0.05)
			var col_s = it_s["col"]
			if fixo_c:
				check(not col_cen.foto().has(id_c) and (col_s == null or not col_s.disabled), "paredão de pedra esgotado continua no lugar")
			else:
				check(col_cen.foto().has(id_c) and (col_s == null or col_s.disabled), "enfeite de %s esgotado some (e vai para o convidado)" % tipo_c)
				it_s["volta"] = 0.0
				await wait(0.1)
				check(int(it_s["golpes"]) > 0 and not col_cen.foto().has(id_c) and (col_s == null or not col_s.disabled), "enfeite de %s volta a crescer" % tipo_c)
	p.gather = gather_antes
	# primeira temporada guiada e objetivo da vez
	var gui = main.guiada
	gui.ativa = true
	gui.etapa = 0
	check(String(main._objetivo_da_vez()[0]).contains("(1/"), "temporada guiada mostra a etapa no objetivo")
	Game.mochila(p).clear()  # o teste confere o baú: a mochila fica vazia
	var est_m := Game.total("madeira")
	var est_p := Game.total("pedra")
	Game.stock["madeira"] = 25
	Game.stock["pedra"] = 15
	await wait(0.7)
	check(gui.etapa >= 1, "etapa da coleta cumprida avança a guiada")
	# ordem que dá para cumprir, texto de cada etapa e o que ainda não estreou
	var ids: Array = gui.ETAPAS.map(func(e): return e[0])
	check(ids.find("noite") < ids.find("sino"), "guiada só pede o Sino nível 2 depois da primeira noite (a cinza-viva vem da Fenda)")
	for i_g in gui.ETAPAS.size():
		gui.etapa = i_g
		check(String(gui.objetivo()[1]) != "" and not String(gui.objetivo()[1]).contains("%"), "guiada, etapa %s: %s" % [ids[i_g], gui.objetivo()[1]])
	var dia_g: int = main.day
	main.day = 2
	check(["fenda", "pedido", "clima", "caravana", "resgate", "evento"].all(func(n): return gui.adiar(n)), "dia 2 da guiada sem novidades diárias")
	main.day = 3
	check(not gui.adiar("fenda") and gui.adiar("caravana"), "dia 3 da guiada: estreia a Fenda, a Caravana ainda não")
	main.day = 5
	check(not gui.adiar("evento") and not gui.adiar("resgate"), "dia 5 da guiada: tudo estreou")
	main.day = dia_g
	gui.etapa = 3
	var etapa_salva: int = gui.foto()
	gui.ativa = false
	check(gui.foto() == -1 and not gui.adiar("evento"), "fora da guiada nada é adiado")
	Save.account["guiada_feita"] = false
	gui.retomar(etapa_salva)
	check(gui.ativa and gui.etapa == 3, "a guiada continua na temporada salva")
	gui.retomar(-1)
	check(not gui.ativa, "salvamento sem guiada continua sem ela")
	# HUD aos poucos e fila de mensagens
	var hud = main.hud
	hud._ja_vistos.clear()
	hud.limpa.fora.clear()  # sem a tela limpa, que guarda o espaço da roupa
	hud.mostrar_aos_poucos(true, {hud.slot_r: false, hud.slot_traje: false})
	check(not hud.slot_r.visible and not hud.slot_traje.visible, "quem começa não vê espaços que ainda não servem")
	hud.mostrar_aos_poucos(true, {hud.slot_r: true, hud.slot_traje: false})
	hud.mostrar_aos_poucos(true, {hud.slot_r: false, hud.slot_traje: false})
	check(hud.slot_r.visible and not hud.slot_traje.visible, "o espaço aparece quando passa a servir e fica")
	hud.mostrar_aos_poucos(false, {hud.slot_r: false, hud.slot_traje: false})
	check(hud.slot_r.visible and hud.slot_traje.visible, "fora da guiada a HUD aparece inteira")
	hud.show_message("", 0.01)
	hud.show_message("Fenda", 6.0)
	hud.show_message("Caravana", 6.0)
	hud.show_message("Dia", 4.0, true)
	var vistas := [hud.message.text]
	for i_m in 60:
		await wait(0.1)
		if hud.message.text != "" and hud.message.text != vistas[-1]:
			vistas.append(hud.message.text)
	check(vistas == ["Dia", "Fenda", "Caravana"], "avisos que chegam juntos aparecem um de cada vez: %s" % str(vistas))
	hud.show_message("", 0.01)
	check(hud.message.text == "" and hud._fila.is_empty(), "limpar a mensagem limpa a fila")
	gui.ativa = false
	Game.stock["madeira"] = est_m
	Game.stock["pedra"] = est_p
	var obj_n: Array = main._objetivo_da_vez()
	check(obj_n.size() == 2 and String(obj_n[1]) != "", "objetivo da vez fora da guiada: %s" % String(obj_n[0]))
	p.global_position = Vector3(0, 1, 6)
	await wait(5.0)
	var leashed := true
	for g in main.guards:
		if is_instance_valid(g["no"]) and Util.flat_dist(g["no"].global_position, g["no"].home) > 20.0:
			leashed = false
	check(leashed, "guardas ficam perto do acampamento")
	main._craft(p, "arma", "lanca_sal")
	main.menu.close()
	check(p.gather == 4, "lança de sal-cristal")
	for kind in ["enfumado", "rastejante", "cuspidor", "bruto"]:
		var e = main._make_enemy(kind, Vector3(0, 0.3, -20))
		await wait(0.1)
		check(is_instance_valid(e) and e.kind == kind, "inimigo do tipo " + kind)
	await wait(4.0)

	# pets e montarias
	var bichos: Array = get_tree().get_nodes_in_group("bichos")
	check(bichos.filter(func(x): return x.especie == "brasalisco").size() == 4 and bichos.filter(func(x): return x.especie == "cogumelo").size() == 4, "Brasaliscos e Cogumelos-Lanterna nas 4 chapadas de fora")
	check(bichos.all(func(x): return Util.flat_dist(x.global_position, x.casa) < 8.0), "bichos selvagens passeiam perto de casa")
	for esp in ["corcel", "tartaruga", "draco", "eremita", "fiapo"]:
		check(bichos.any(func(x): return x.especie == esp and x.modelo != null and not main.relevo.no_mar(x.casa, 1.0)), "%s vive numa região de fora" % esp)
	# o main soma o relevo a quem nasce em y = 0; nascer já na altura do chão contava duas vezes
	check(bichos.all(func(b): return is_zero_approx(b.casa.y) and absf(b.global_position.y - main.altura(b.global_position)) < 1.5), "montarias e bichos nascem em cima do chão")
	await _montarias_dos_kits(p, bichos)
	var bra = bichos.filter(func(x): return x.especie == "brasalisco")[0]
	var cog = bichos.filter(func(x): return x.especie == "cogumelo")[0]
	Game.add("sal", 20)
	Game.add("brasa", 10)
	Game.add("madeira", 10)
	p.global_position = bra.global_position + Vector3(1.2, 0.5, 0)
	await wait(0.1)
	main.interact(p)
	check(main.menu.is_open and main.menu.title_label.text == "Brasalisco selvagem", "falar com um Brasalisco selvagem")
	main.menu.close()
	for e in get_tree().get_nodes_in_group("enemies"):
		if Util.flat_dist(e.global_position, bra.global_position) < 40.0:
			e.queue_free()
	var lobo = main._make_enemy("lobo_musgo", bra.global_position + Vector3(4.0, 0.3, 0))
	main.montarias.domar(p, bra)
	check(bra.domando == 0 and not p.montado, "com monstro por perto a doma não começa")
	lobo.free()
	main.montarias.domar(p, bra)
	check(bra.domando == 1 and bra.selvagem() and p.montado and main.doma.ativa(), "o petisco põe o jogador na sela para domar")
	var sal_doma: int = Game.total("sal")
	check(not await PilotoDoma.jogar(main, bra, false) and bra.selvagem() and not p.montado and bra.domando == 0, "sem se equilibrar, o Brasalisco derruba")
	check(is_zero_approx(bra.visual.rotation.z) and is_zero_approx(p.visual.rotation.z), "bicho e cavaleiro ficam retos depois da queda")
	# o nível vem do XP da partida: aqui ele volta ao começo, para a sela ainda estar fechada
	var progresso: Dictionary = main.progressao._dados(p.oficio)
	var xp_real := int(progresso.get("xp", 0))
	progresso["xp"] = 0
	var domou := false
	for tentativa in 4:
		p.global_position = bra.global_position + Vector3(1.2, 0.5, 0)
		main.montarias.domar(p, bra)
		domou = await PilotoDoma.jogar(main, bra)
		if domou:
			break
	check(domou and bra.dono == 1 and main.montarias.de(1, true) == bra, "equilibrar e acalmar doma o Brasalisco")
	check(Game.total("sal") == sal_doma, "tentar de novo não gasta outro petisco")
	check(main.montarias.da_conta().has("brasalisco") and main.montarias.ativa_da_conta() == "brasalisco" and main.montarias.para_salvar().is_empty(), "a montaria domada fica na conta, e não na temporada")
	check(not p.montado and not bra.montado and Game.espacos_alforje(p) == 0, "abaixo do nível, quem doma ainda não monta nem usa a bolsa")
	main.montarias.alternar(p)
	check(not p.montado, "F não monta abaixo do nível")
	p.nivel = main.montarias.nivel_de("brasalisco")
	main.montarias._cuidar(0.0)
	check(Game.espacos_alforje(p) == main.montarias.espacos_de("brasalisco"), "no nível certo a bolsa do Brasalisco se abre")
	_bolsa_e_peso(p)
	main.montarias.livres[1] = ["brasalisco"]
	main.montarias.alternar(p)
	check(p.montado and bra.montado and p.visual.position.y < 0.2, "F monta no Brasalisco, subindo do chão")
	check(await _na_sela(p) and p.visual.position.y > 0.2, "o cavaleiro chega na sela do Brasalisco")
	p.global_position += Vector3(0, 0, 3)
	await wait(0.2)
	check(Util.flat_dist(bra.global_position, p.global_position) < 0.5, "montaria acompanha o cavaleiro")
	main.montarias.alternar(p)
	check(not p.montado and not bra.montado, "F desmonta")
	p.global_position = cog.global_position + Vector3(1.2, 0.5, 0)
	await wait(0.1)
	main.montarias.domar(p, cog)
	p.health = p.max_health * 0.5
	var hp_cog: float = p.health
	await wait(1.0)
	check(cog.dono == 1 and p.health > hp_cog + 1.0, "Cogumelo-Lanterna segue e cura o dono")
	p.global_position = Vector3(0, 1, 30)
	await wait(1.0)
	check(Util.flat_dist(cog.global_position, p.global_position) < 4.0 and Util.flat_dist(bra.global_position, p.global_position) < 4.0, "bichos domados seguem o dono (até de longe)")
	main.montarias.alternar(p)
	p.take_damage(9999.0)
	await wait(0.2)
	check(not p.montado and not bra.montado, "cair derruba da montaria")
	p.dead = false
	p._respawn()
	await _estabulo(p)
	progresso["xp"] = xp_real
	p.global_position = Vector3(0, 1, 6)

	# masmorras na névoa
	var mas = main.masmorra
	mas.abrir()
	check(mas.estado == "aberta" and mas.entrada.visible and main.plateau_at(mas.entrada_pos) != null, "Fenda na Névoa abre numa chapada de fora (%s)" % mas.regiao)
	var chefe_f: String = mas.chefe_da_terra(mas.entrada_pos)
	check(mas.inimigos.size() == 5 and mas.inimigos.any(func(x): return x.kind == chefe_f), "chefe da Fenda da terra (%s) e quatro servos" % chefe_f)
	p.global_position = mas.entrada_pos + Vector3(0, 0.5, 0)
	await wait(0.1)
	while main.menu.just_closed():  # o menu do estábulo fechou agora há pouco, e isso conta em quadros
		await get_tree().process_frame
	main.interact(p)
	check(main.menu.is_open and main.menu.title_label.text == "Fenda na Névoa", "menu da Fenda")
	main.menu.close()
	mas.entrar(p)
	await wait(0.3)
	check(mas.dentro(p.global_position) and p.global_position.y > mas.CENTRO.y - 1.0, "descer na Fenda leva para a caverna")
	var rn0: float = main.raio_nevoa
	main.raio_nevoa = 50.0
	var hp_f: float = p.health
	await wait(1.5)
	check(p.health >= hp_f, "névoa não sufoca dentro da Fenda")
	main.raio_nevoa = rn0
	var of_f: String = p.oficio
	p.oficio = "curandeira"
	p.skill_cd = 0.0
	p.health = p.max_health * 0.3
	p._use_skill()
	hp_f = p.health
	await wait(1.0)
	check(p.health > hp_f + 8.0, "o Círculo de Sal também cura no chão da Fenda (%.0f)" % (p.health - hp_f))
	p.oficio = of_f
	p.skill_cd = 0.0
	p.escalando = true
	p.mist_left = 0.5
	await wait(0.1)
	check(not p.escalando, "correr na névoa solta a parede que se escalava")
	p.mist_left = 0.0
	for e in mas.inimigos:
		if is_instance_valid(e):
			e.take_hit(99999.0, p)
	await wait(0.3)
	check(mas.estado == "vencida" and mas.bau.visible, "derrotar o Guardião revela o baú raro")
	var br0 := Game.total("brasa")
	var cz0 := Game.total("cinza")
	var armas0 := get_tree().get_nodes_in_group("armas_caidas").size()
	var unl0: Dictionary = Game.unlocks.duplicate()
	Game.unlocks.erase("arma:racha_nevoa")
	p.global_position = mas.bau.global_position + Vector3(0, 0.5, 1.5)
	await wait(0.1)
	main.interact(p)
	if not mas.bau_aberto:
		var st_dbg = main._nearest_station(p)
		print("  (baú fechado: estação=", st_dbg, " menu=", main.menu.is_open, " '", main.menu.title_label.text, "' estado=", main.state, "/", mas.estado, " pos=", p.global_position, ")")
	# a Fenda abre numa terra sorteada, e o baú rende conforme o perigo dela (perigo.gd)
	var pr_f: Dictionary = main.Perigo.achados(mas.RECOMPENSA, main.Perigo.grau(main.Perigo.bioma_em(main, mas.entrada_pos)))
	check(mas.bau_aberto and int(pr_f["cinza"]) >= 3 and Game.total("brasa") >= br0 + int(pr_f["brasa"]) and Game.total("cinza") == cz0 + int(pr_f["cinza"]),
		"baú raro dá material e cinza-viva (%d, esperadas %d)" % [Game.total("cinza") - cz0, int(pr_f["cinza"])])
	check(get_tree().get_nodes_in_group("armas_caidas").size() == armas0 + 1, "baú raro solta uma arma rara ou lendária")
	Game.unlocks = unl0
	mas.resta = 0.01
	p._saltar()  # no meio do Salto do Andarilho: ele o devolvia para dentro da Fenda fechada
	await wait(1.0)
	check(mas.estado == "fechada" and not mas.dentro(p.global_position) and main.plateau_at(p.global_position) != null, "Fenda fecha no fim do tempo e cospe quem está dentro")
	check(get_tree().get_nodes_in_group("armas_caidas").size() == armas0, "fechar a Fenda leva o que ficou lá dentro")
	p.global_position = Vector3(0, 1, 6)

	# pesca e culinária
	var pes = main.pesca
	check(pes.pontos.size() == 5 and pes.pontos.all(func(n): return main.plateau_at(n.global_position) != null), "5 pontos de pesca na beira dos lagos")
	p.global_position = pes.pontos[0].global_position + Vector3(0, 0.5, 0)
	await wait(0.1)
	var peixe0 := Game.total("peixe") + Game.total("enguia")
	p._interagir()
	check(pes.estado == "esperando" and pes.boia.visible, "lançar a linha no ponto de pesca")
	check(p.corpo.acao == "pesca_lanca" and not p.weapon.visible, "o corpo arremessa com a vara na mão")
	var secos := []
	for i in pes.pontos.size():
		for lado_p in 12:
			for dist_p in [0.0, 1.0, 2.15]:
				var de: Vector3 = pes.pontos[i].global_position + Vector3(cos(TAU * lado_p / 12.0), 0, sin(TAU * lado_p / 12.0)) * dist_p
				var onde: Vector3 = pes.alvo_de(de)
				var lago: Array = main.lagos[pes.pontos[i].get_meta("lago")]
				if Util.flat_dist(onde, lago[0]) > float(lago[1]) * 0.8 or main.altura(onde) > onde.y or Util.flat_dist(onde, de) > 12.0:
					secos.append([i, lado_p, dist_p, onde])
	check(secos.is_empty(), "de qualquer lado dos 5 pontos a boia cai na água %s" % [secos.slice(0, 4)])
	# o teste corre a 4x: sem isto o peixe morde e foge durante a espera
	pes._t = 100.0
	await wait(0.6)
	check(Util.flat_dist(pes.boia.global_position, p.corpo.acao_ponto) < 0.3 and pes.estado == "esperando", "a boia pousa onde foi mirada (estado '%s', gesto '%s', andando %.2f s, no chão %s, vida %d)" % [pes.estado, p.corpo.acao, pes._anda, p.is_on_floor(), p.health])
	p._interagir()
	check(pes.estado == "" and Game.total("peixe") + Game.total("enguia") == peixe0, "puxar cedo demais espanta o peixe")
	p._interagir()
	pes._t = 0.01
	await wait(0.1)
	check(pes.estado == "fisgou" and pes.texto_prompt().contains("FISGOU"), "boia afunda: fisgou")
	p._interagir()
	check(pes.estado == "" and Game.total("peixe") + Game.total("enguia") == peixe0 + 1, "pescar na hora certa põe o peixe no estoque")
	p._interagir()
	pes._t = 0.01
	await wait(0.1)
	pes._t = 0.01
	await wait(0.1)
	check(pes.estado == "", "demorar deixa o peixe escapar")
	Game.add("peixe", 5)
	Game.add("enguia", 1)
	Game.add("sal", 4)
	Game.add("brasa", 4)
	p.global_position = pes.fogueira.global_position + Vector3(0, 0.5, 1.4)
	await wait(0.1)
	main.interact(p)
	check(main.menu.is_open and main.menu.title_label.text == "Fogueira da Vila", "menu da Fogueira da Vila")
	main.menu.close()
	var dm_esp: float = p.damage_mult()
	pes.cozinhar("espeto")
	check(p.refeicao == "espeto" and is_equal_approx(p.damage_mult(), dm_esp * 1.2), "Espeto Salgado: +20% de dano")
	var vmax0: float = p.max_health
	pes.cozinhar("torta")
	check(p.refeicao == "torta" and is_equal_approx(p.max_health, vmax0 * 1.25), "Torta de Enguia-Brasa: +25% de vida máxima (substitui a anterior)")
	p.refeicao_left = 0.05
	await wait(0.2)
	check(p.refeicao == "" and is_equal_approx(p.max_health, vmax0), "refeição acaba com o tempo")
	pes.cozinhar("caldo")
	p.health = p.max_health * 0.5
	var hp_cal: float = p.health
	await wait(1.0)
	check(p.health > hp_cal + 2.0, "Caldo de Névoa cura com o tempo")
	p.comer("", 0.0)
	p.global_position = Vector3(0, 1, 6)

	# desafio da semana
	var DS = main.DesafioScript
	check(DS.semana_de(int(Time.get_unix_time_from_datetime_string("2026-12-04T12:00:00"))) == "2026-S49" and DS.semana_de(int(Time.get_unix_time_from_datetime_string("2021-01-03T12:00:00"))) == "2020-S53" and DS.semana_de(int(Time.get_unix_time_from_datetime_string("2024-12-30T12:00:00"))) == "2025-S01", "semana ISO do desafio")
	check(DS.regras_de("2026-S49") == DS.regras_de("2026-S49") and DS.regras_de("2026-S49").size() == 2 and DS.semente_de("2026-S49") == DS.semente_de("2026-S49") and DS.semente_de("2026-S49") != DS.semente_de("2026-S50"), "mesma semana, mesmas regras e mesmo mapa")
	var des = main.desafio
	des.ativar("2026-S49")
	des.regras = ["sem_muros", "enfumados_duros", "dias_curtos", "nevoa_apressada", "colheita_magra"]
	check(not main.try_build("muro", Vector3(-5, 0, 13), Vector3.FORWARD, p, true), "Sem Muros bloqueia muros")
	var ed = main._make_enemy("enfumado", Vector3(0, 0.3, -26))
	check(is_equal_approx(ed.max_health, 60.0 * 1.4 * float(main.dif()["vida"])), "Enfumados Duros: +40% de vida")
	ed.queue_free()
	check(is_equal_approx(main.duracao_dia(), main.DAY_LENGTH * 0.7) and main.raio_nevoa_no_dia(3) == main.NEVOA_INICIO - main.NEVOA_PASSO * 4.0, "Dias Curtos e Névoa Apressada")
	var arv2 = null
	for r in get_tree().get_nodes_in_group("hittable"):
		if r.is_in_group("recursos") and r.kind == "madeira" and r.hits_left > 0:
			arv2 = r
			break
	var mad_m := Game.total("madeira")
	arv2.take_hit(1.0, p)
	check(Game.total("madeira") == mad_m + maxi(1, int(p.gather) / 2), "Colheita Magra: metade da coleta")
	var r1: Array = des.registrar(false, 5, 1, 0.0, 1)
	var r2: Array = des.registrar(true, 20, 5, 1.0, 3)
	check(r1[0] == 900 and r2[0] == 20 * 100 + 5 * 400 + 1500 + 500 and r2[1] == 1 and DS.placar("2026-S49")[0]["pontos"] == r2[0], "pontuação e placar local do desafio")
	check(DS.texto_placar("2026-S49").contains("grupo de 3"), "placar mostra solo e grupos")
	des.ativar("")
	check(not des.tem("sem_muros") and main.duracao_dia() == main.DAY_LENGTH, "temporada normal sem regras de desafio")

	# emotes e ping no mapa
	var com = main.comunicacao
	com._espera = 0.0
	com.pedir_emote(1)
	check(com.balao_de(p) != null and com.balao_de(p).text == "Socorro!", "emote mostra um balão sobre o jogador")
	com.pedir_emote(2)
	check(com.balao_de(p).text == "Socorro!", "emotes têm uma espera curta")
	com._espera = 0.0
	com.pedir_ping(p.global_position + Vector3(5, 0, 0))
	check(com.pings.size() == 1 and com.pings[0]["tipo"] == "aqui", "marcar um ponto no mapa")
	var alvo_pg = main._make_enemy("enfumado", Vector3(30, 0.3, 0))
	alvo_pg.set_physics_process(false)
	com._espera = 0.0
	com.pedir_ping(Vector3(31, 0, 0))
	check(com.pings.size() == 2 and com.pings[1]["tipo"] == "perigo", "marca perto de Enfumado vira Perigo!")
	alvo_pg.queue_free()
	var cur: Vector3 = com.ponto_do_cursor()
	check(Util.flat_dist(cur, p.global_position) <= com.ALCANCE_PING + 0.1, "marca fica ao alcance do jogador")
	for pg in com.pings:
		pg["t"] = 0.05
	await wait(0.2)
	check(com.pings.is_empty(), "marcas somem depois de alguns segundos")
	await wait(2.6)
	check(com.balao_de(p) == null, "balão some sozinho")

	# casas com móveis e baú pessoal
	if main.casas.ATIVO:
		var cs = main.casas
		p.global_position = cs.prancheta.global_position + Vector3(0, 0.5, 1.2)
		await wait(0.1)
		p._interagir()
		check(main.menu.is_open and main.menu.title_label.text == "Prancheta de Obras", "Prancheta de Obras abre")
		main.menu.close()
		check(cs.motivo_casa(Vector3(0, 0, 12), 1) != "" and cs.motivo_casa(Vector3(0, 0, 27), 1) == "", "casas só no Terreno das Casas")
		Game.add("madeira", 40)
		Game.add("pedra", 20)
		var mad_c := Game.total("madeira")
		cs.executar(1, "casa", ["cabana", Vector3(0, 0, 27), 0.0])
		check(cs.casa_de(1) != null and Game.total("madeira") == mad_c - 20 and Save.account.get("casa", {}).get("modelo", "") == "cabana", "erguer a casa (cabana) e guardar na conta")
		var vida_c: float = p.max_health
		cs.executar(1, "movel", ["cama", Vector3(3, 0, 27), 0.0])
		check(cs.casa_de(1)["moveis"].size() == 1 and p.spawn_point.distance_to(Vector3(3, 1, 27)) < 0.1, "a cama vira o ponto de volta")
		check(is_equal_approx(p.max_health, vida_c * 1.02), "cada móvel dá +2% de vida máxima")
		check(cs.motivo_movel(Vector3(0, 0, 12), 1) != "", "móveis só perto da casa")
		p.global_position = Vector3(-3, 1, 25)
		p.facing = Vector3(-1, 0, 0)
		await wait(0.1)
		cs.comecar("movel:barril")
		await wait(0.1)
		check(cs.fantasma != null and cs._fantasma_ok, "fantasma do móvel na frente do jogador")
		p._interagir()
		check(cs.posicionando == "" and cs.casa_de(1)["moveis"].size() == 2, "E confirma o móvel")
		cs.executar(1, "recolher_movel", [])
		check(cs.casa_de(1)["moveis"].size() == 1, "recolher o último móvel")
		cs.executar(1, "casa", ["cabana", Vector3(-10, 0, 25), 0.5])
		check(cs.casa_de(1)["pos"] == Vector3(-10, 0, 25) and cs.casa_de(1)["moveis"][0][1].distance_to(Vector3(-7, 0, 25)) < 0.1, "mudar a casa de lugar leva os móveis junto")
		var mad_b := Game.total("madeira")
		cs.mover_bau("madeira", 5)
		main.menu.close()
		check(int(cs.bau().get("madeira", 0)) == 5 and Game.total("madeira") == mad_b - 5, "guardar no baú pessoal")
		cs.mover_bau("madeira", -5)
		main.menu.close()
		check(cs.bau_total() == 0 and Game.total("madeira") == mad_b, "retirar do baú pessoal")
		p.global_position = Vector3(0, 1, 6)
	else:
		var cs = main.casas
		p.global_position = cs.PRANCHETA_POS + Vector3(0, 0.5, 1.2)
		await wait(0.1)
		check(cs.prancheta == null and cs.texto_prompt(p) == "", "casas desligadas: sem Prancheta de Obras")
		var mad_off := Game.total("madeira")
		cs.executar(1, "casa", ["cabana", Vector3(0, 0, 27), 0.0])
		check(cs.casa_de(1) == null and Game.total("madeira") == mad_off, "casas desligadas: não dá para erguer casa")
		p.global_position = Vector3(0, 1, 6)
		
	# nível do personagem e árvore de habilidades (progressao.gd)
	var P = main.ProgressaoScript
	var pg = main.progressao
	check(P.OFICIO.size() == Game.OFICIOS.size(), "cada ofício tem galho próprio na árvore")
	# árvores salvas antes da expansão (5 nós por galho, 27 pontos) continuam inteiras
	var antiga := ["c1", "c2", "c3", "c4", "c5", "o1", "o2", "o3", "o4", "o5", "v1", "v2", "v3", "v4", "v5"]
	check(P.gastos(antiga) == 27 and P.limpar("fundidor", antiga, 28).size() == 15, "árvore antiga completa não perde nada")
	check(P.gastos(["c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8", "c9", "c10"]) == 23, "galho de 10 nós custa 23 pontos")
	check(P.reqs_ok(["c5", "c8", "c9"], "c10") and not P.reqs_ok(["c5", "c8"], "c10"), "o nó final pede os três caminhos do galho")
	var of_tx: String = p.oficio
	P._dados(of_tx)["xp"] = 0
	P._dados(of_tx)["arvore"] = []
	pg.carregar(p)
	check(p.nivel == 1 and p.arvore.is_empty(), "sem XP na partida, nível 1")
	pg.dar_xp(p, P.xp_total(4))
	check(P.nivel(of_tx) == 4 and p.nivel == 4, "XP sobe o nível da classe (%d)" % P.nivel(of_tx))
	var dm_tx: float = p.damage_mult()
	var vida_tal: float = p.max_health
	pg.abrir_arvore()
	check(main.menu.is_open and main.menu.title_label.text == "Árvore de habilidades", "árvore de habilidades abre")
	pg._aprender("c2", Callable())
	check(not p.arvore.has("c2"), "nós se aprendem em ordem")
	pg._aprender("c1", Callable())
	pg._aprender("c2", Callable())
	check(p.arvore == ["c1", "c2"] and is_equal_approx(p.damage_mult(), dm_tx * 1.06), "aprender Braço Firme e Couro Grosso (dano %.3f)" % p.damage_mult())
	check(is_equal_approx(p.max_health, vida_tal * 1.08), "Couro Grosso dá vida")
	pg._aprender("c3", Callable())
	check(not p.arvore.has("c3"), "sem pontos, não aprende (3 pontos no nível 4)")
	pg.dar_xp(p, P.xp_total(8) - P.xp_de(of_tx))
	pg._aprender("o1", Callable())
	pg._aprender("o2", Callable())
	pg._aprender("o3", Callable())
	check(p.tem_q2(), "3º nó do galho da Classe libera a segunda habilidade")
	var lista_q2 := []
	for e0 in get_tree().get_nodes_in_group("enemies"):
		lista_q2.append(e0)
	p.skill2_cd = 0.0
	p._use_skill2()
	check(p.skill2_cd > 0.0, "segunda habilidade (R) funciona e entra em recarga")
	check(Save.renome() >= 6 and P.barra_renome().y > P.barra_renome().x, "o renome da conta sobe com o mesmo XP (%d)" % Save.renome())
	pg._refazer(Callable())
	check(p.arvore.is_empty() and not p.tem_q2(), "refazer a árvore devolve os pontos")
	main.menu.close()
	# Frasco de Brasa
	p.frasco = p.frasco_max()
	check(p.frasco == 2 + main.bell.level, "frasco tem 2 + nível do Sino cargas")
	p.global_position = Vector3(40, 1, 40)
	p.health = p.max_health * 0.3
	p.frasco_cd = 0.0
	p.usar_frasco()
	check(p.frasco == p.frasco_max() - 1 and p.health > p.max_health * 0.65, "frasco cura 40%")
	p.global_position = Vector3(0, 1, 6)
	await wait(0.2)
	check(p.frasco == p.frasco_max(), "frasco enche perto do Sino")
	# drops no chão: brasa e orbe de XP até alguém pegar
	main.drops.limpar()
	var e_dr = main._make_enemy("bruto", Vector3(12, 0.3, 12))
	await wait(0.1)
	var br_dr := Game.total("brasa")
	var drop_brasa: int = e_dr.ember_drop
	p.global_position = Vector3(-12, 1, -6)
	e_dr.take_hit(99999.0, null)
	await wait(0.1)
	var tipos_dr: Array = main.drops.drops.values().map(func(d): return d["tipo"])
	check(tipos_dr.has("brasa") and tipos_dr.has("xp") and Game.total("brasa") == br_dr, "abate de torre ou NPC deixa brasa e orbe de XP no chão")
	var xp_dr: int = main.ProgressaoScript.xp_de(p.oficio)
	var alvo_dr: Vector3 = main.drops.drops.values()[0]["no"].global_position
	p.global_position = alvo_dr + Vector3(2.0, 0.3, 0)
	await wait(1.0)
	check(main.drops.drops.is_empty() and Game.total("brasa") == br_dr + drop_brasa, "ímã curto: passar perto pega a brasa (vai para o estoque) [sobra %d, brasa %d de %d, alvo %s, p %s]" % [main.drops.drops.size(), Game.total("brasa"), br_dr + drop_brasa, alvo_dr, p.global_position])
	check(main.ProgressaoScript.xp_de(p.oficio) > xp_dr, "orbe de XP dá XP a quem está perto")
	main.drops.largar("brasa", 5, Vector3(3, 0, -10))
	main.drops.largar("brasa", 4, Vector3(3.5, 0, -10))
	check(main.drops.drops.size() == 1 and int(main.drops.drops.values()[0]["qtd"]) == 9, "pilhas perto se juntam")
	p.global_position = Vector3(0, 1, 6)
	main.drops.amanhecer()
	check(main.drops.drops.is_empty() and Game.total("brasa") == br_dr + drop_brasa + 9, "ao amanhecer a brasa dentro da muralha vai para o estoque")
	# a carne e o couro dizem de que bicho são, e a pilha de um não se mistura com a de outro
	main.drops.limpar()
	for bicho_dr in ["lobo_gelo", "cervo_gelo"]:
		main._make_enemy(bicho_dr, Vector3(12, 0.3, 12)).take_hit(99999.0, null)
	await wait(0.1)
	var couros: Array = main.drops.drops.values().filter(func(d): return d["tipo"] == "couro").map(func(d): return main.drops._nome("couro", d["de"]))
	couros.sort()
	check(couros == ["couro de cervo", "couro de lobo"], "cada bicho larga o próprio couro (%s)" % str(couros))
	main.drops.limpar()
	# o tempo larga recurso: nevasca → gelo perto de quem está fora da muralha
	main.tempo.definir("nevasca")
	p.global_position = Vector3(0, 1, -45)
	main.drops._tempo_t = 0.0
	await wait(0.2)
	check(main.drops.drops.values().any(func(d): return d["tipo"] == "gelo"), "na nevasca brota gelo perto de quem está lá fora")
	# cada clima tem o seu céu, e a troca começa sozinha
	check((main.tempo.TIPOS.keys() + ["trovoada"]).all(func(c): return main.ceu_pintado.CLIMAS.has(c)), "todo clima tem um céu próprio")
	check(main.ceu_pintado._para == "nevasca", "na nevasca o céu vira o da nevasca (%s)" % main.ceu_pintado._para)
	main.drops.limpar()
	main.tempo.definir("")
	p.global_position = Vector3(0, 1, 6)

	# perdidos na névoa que se mudam para a vila
	var rg = main.resgates
	await wait(0.1)  # o baú pessoal reabre adiado depois de mover material
	main.menu.close()
	check(rg.na_vila.is_empty() and rg.pendentes().size() == 4, "quatro pessoas perdidas na névoa")
	var vel_r: float = p.speed_mult
	rg.aparecer("tito", 0)
	await wait(0.2)
	check(rg.perdido == "tito" and rg.nos["tito"].visible and rg.guardas.size() == 3, "Tito aparece numa chapada de fora com guardas")
	p.global_position = rg.perdido_pos + Vector3(0, 0.5, 1.2)
	await wait(0.1)
	check(main._nearest_station(p) == rg.nos["tito"], "o perdido é alcançável com E")
	p._interagir()
	check(rg.perdido == "tito", "com inimigos por perto, não dá para resgatar")
	for g in rg.guardas:
		if is_instance_valid(g):
			g.queue_free()
	await wait(0.4)
	p._interagir()
	check(rg.perdido == "" and rg.tem("tito") and Array(Save.account.get("resgatados", [])).has("tito"), "resgatar o Tito (fica na conta)")
	check(rg.nos["tito"].global_position.distance_to(rg.PESSOAS["tito"]["pos"]) < 0.1, "o Tito se muda para a vila")
	check(is_equal_approx(p.speed_mult, vel_r * (1.0 + rg.BONUS_VEL) / 1.0) or p.speed_mult > vel_r, "botas do Tito: mais velocidade")
	rg.aparecer("fia", 1, false)
	check(rg.perdido == "fia", "Dona Fia aparece")
	main._start_night()
	check(rg.perdido == "" and not rg.nos["fia"].visible, "a noite leva quem não foi resgatado")
	main.is_night = false
	main.phase_left = main.duracao_dia()
	# noites em levas, com o Bruto Brasa-Negra na última
	var dia_lv: int = main.day
	main.day = 5
	main.spawn_queue = 18
	main.phase_left = main.NIGHT_LENGTH
	main._montar_levas()
	var total_lv: int = main.spawn_queue
	for lv in main.levas:
		total_lv += int(lv[1])
	check(main.levas.size() == 3 and main.leva_atual == 1 and main.spawn_queue > 0 and total_lv == 18, "a noite 5 vem em 4 levas (%d inimigos)" % total_lv)
	main.phase_left = float(main.levas[0][0]) - 0.1
	main._chegar_levas()
	check(main.leva_atual == 2 and main.levas.size() == 2 and not main.levas[0][2] and main.levas[1][2], "segunda leva chega no meio da noite")
	main.phase_left = float(main.levas[0][0]) - 0.1
	main._chegar_levas()
	check(main.leva_atual == 3 and main.levas.size() == 1 and main.hud.toast_label.text.begins_with(tr("Terceira")), "a terceira leva se anuncia como terceira (%s)" % main.hud.toast_label.text)
	main.phase_left = 1.0
	main._chegar_levas()
	var elites := 0
	for e_lv in get_tree().get_nodes_in_group("enemies"):
		if e_lv.kind == "bruto_elite":
			elites += 1
			check(e_lv.max_health > main.EnemyScript.KINDS["bruto"]["vida"] * 2.0 and e_lv.ember_drop >= 10, "Bruto Brasa-Negra é forte e rende brasa")
			e_lv._remove()
	check(main.leva_atual == 4 and elites == 1 and main.levas.is_empty(), "última leva traz o Bruto Brasa-Negra")
	# comuns de cada bioma: todo tipo trocado existe, tem modelo e uma página no bestiário
	var ES = main.EnemyScript
	var IT = load("res://scripts/inimigo_tripo.gd")
	var paginas: Array = []
	for pg_b in main.bestiario.PAGINAS:
		paginas.append(pg_b[0])
	var locais_ok := true
	for terra_b in ES.LOCAIS_DA_TERRA:
		for k_b in ES.lista_do_bioma(["enfumado", "rastejante", "cuspidor", "bruto", "rastejante"], terra_b):
			if not ES.KINDS.has(k_b) or not (k_b == "enfumado" or IT.tem(k_b)) or not k_b in paginas:
				locais_ok = false
				print("  tipo do bioma sem dados: ", k_b)
	check(locais_ok, "comuns de cada bioma têm tipo, modelo e página no bestiário")
	check(ES.do_bioma("cuspidor", "gelo") == "cuspidor_geada" and ES.do_bioma("cuspidor", "") == "cuspidor", "terra troca os comuns pelos do bioma")
	var cg = main._make_enemy("sapinho", main.player.global_position + Vector3(4, 0.3, 0))
	main.player.slow_left = 0.0
	cg._spit_land(main.player.global_position, 1.0, 1.5)
	check(main.player.slow_left > 1.0, "cuspe de lodo do Sapinho deixa lento")
	main.player.slow_left = 0.0
	cg._remove()
	main.day = 4
	main.spawn_queue = 15
	main.phase_left = main.NIGHT_LENGTH
	main._montar_levas()
	check(not main.levas[-1][2], "noite de colosso não tem Bruto Brasa-Negra")
	main.spawn_queue = 0
	main.levas.clear()
	main.day = dia_lv
	main.is_night = false
	main.phase_left = main.duracao_dia()
	rg.aparecer("fia", 1, false)
	rg.resgatar()
	Game.add("madeira", 10)
	var mad_r := Game.total("madeira")
	var ped_r := Game.total("pedra")
	p.global_position = rg.PESSOAS["fia"]["pos"] + Vector3(0, 0.5, 1.2)
	# um galho bem no pé do jogador não pode roubar o E da Dona Fia
	var galho_fia: Node3D = main.coleta_chao.estacoes()[0]
	var galho_pos0: Vector3 = galho_fia.global_position
	galho_fia.global_position = p.global_position * Vector3(1, 0, 1)
	await wait(0.1)
	p._interagir()
	galho_fia.global_position = galho_pos0
	check(main.menu.is_open and main.menu.title_label.text.begins_with("Dona Fia"), "banca de trocas da Dona Fia abre")
	rg.trocar(0)
	check(Game.total("madeira") == mad_r - 6 and Game.total("pedra") == ped_r + 4, "trocar madeira por pedra")
	main.menu.close()
	check(is_equal_approx(rg.mult_torre(), 1.0), "sem o Quim, torres normais")
	rg.na_vila.append("quim")
	check(is_equal_approx(rg.mult_torre(), 1.2), "com o Quim, torres +20%")
	rg.na_vila.erase("quim")
	p.global_position = Vector3(0, 1, 6)

	# interface: nomes no mundo só por perto, HUD enxuto
	p.global_position = main.forge.global_position + Vector3(0, 0.5, 14.0)
	await wait(0.1)
	var placa_f: Label3D = main.forge.get_children().filter(func(c): return c is Label3D and c.is_in_group("placas"))[0]
	check(not placa_f.visible, "placa da Forja some de longe")
	p.global_position = main.forge.global_position + Vector3(0, 0.5, 2.0)
	await wait(0.1)
	check(placa_f.visible and placa_f.transparency < 0.01, "placa da Forja aparece de perto")
	Game.settings["placas_sempre"] = true
	p.global_position = main.forge.global_position + Vector3(0, 0.5, 14.0)
	await wait(0.1)
	check(placa_f.visible, "opção de nomes sempre visíveis")
	Game.settings["placas_sempre"] = false
	check(not main.hud.help.visible and main.hud.vida_barra.max_value == p.max_health, "controles escondidos e barra de vida no HUD")
	var ev_h := InputEventAction.new()
	ev_h.action = "ajuda"
	ev_h.pressed = true
	Input.parse_input_event(ev_h)
	await wait(0.1)
	check(main.hud.help.visible, "H mostra os controles")
	p.global_position = Vector3(0, 1, 6)

	# bestiário
	var bt = main.bestiario
	check(bt.liberadas() > 0, "inimigos derrotados até aqui já abriram páginas (%d)" % bt.liberadas())
	Save.account["bestiario"] = {}
	check(bt.liberadas() == 0, "bestiário zerado para o teste")
	var alvo_b = main._make_enemy("rastejante", Vector3(0, 0.3, 32))
	await wait(0.05)
	alvo_b.take_hit(9999.0, p)
	await wait(0.1)
	# (outro monstro pode cair no mesmo instante em algum canto do mapa: confere só a página do Rastejante)
	check(bt.derrotas("rastejante") == 1 and bt.liberadas() >= 1 and int(Save.account["bestiario"]["rastejante"]) == 1, "derrotar um Rastejante abre a página (na conta) %s" % str(Save.account["bestiario"]))
	alvo_b = main._make_enemy("rastejante", Vector3(0, 0.3, 32))
	await wait(0.05)
	alvo_b._remove()
	check(bt.derrotas("rastejante") == 1, "inimigo que some sem morrer não conta")
	bt.abrir()
	check(main.menu.is_open and main.menu.title_label.text == "Bestiário", "bestiário abre")
	bt.abrir_pagina("rastejante")
	check(main.menu.title_label.text == "Rastejante" and not main.menu.info.text.contains("Dica: Morre"), "página com lore, dica ainda escondida")
	for i in 7:
		bt.registrar("rastejante")
	bt.abrir_pagina("rastejante")
	check(main.menu.info.text.contains("Dica: Morre"), "dica liberada depois de 8 derrotas")
	main.menu.close()
	for _q in 4:  # menu.just_closed conta quadros: num quadro lento 0,1 s não basta
		await get_tree().process_frame
	var ev_l := InputEventAction.new()
	ev_l.action = "bestiario"
	ev_l.pressed = true
	Input.parse_input_event(ev_l)
	await wait(0.1)
	check(main.menu.is_open and main.menu.title_label.text == "Bestiário", "tecla L abre o bestiário")
	main.menu.close()

	# frio e calor: Geleira gela, Campo de Cinzas queima; o traje certo protege
	var geleira: Vector3 = main.regioes[main.AREAS.size() + 2]["centro"]
	var cinzas_c: Vector3 = main.regioes[main.AREAS.size() + 1]["centro"]
	check(main.clima_em(geleira) == "frio" and main.clima_em(cinzas_c) == "calor" and main.clima_em(Vector3(0, 0, 6)) == "", "Geleira é fria, Campo de Cinzas é quente, a vila não")
	p.traje = ""
	p.trajes = []
	p.global_position = geleira + Vector3(10, 1, 0)
	await wait(0.2)
	p.health = p.max_health
	var vida_cl: float = p.health
	main._clima_t = 0.0
	main._sofrer_clima(0.1)
	check(p.health < vida_cl, "sem traje, o frio tira vida (%d → %d)" % [int(vida_cl), int(p.health)])
	var pl_gel = main.plateau_at(geleira)
	var borda_gel: Vector3 = pl_gel["centro"] + (Vector3.ZERO - pl_gel["centro"]).normalized() * (float(pl_gel["raio"]) - 2.0)
	check(main.dano_clima(pl_gel["centro"]) > main.dano_clima(borda_gel) and main.dano_clima(borda_gel) >= main.CLIMA_DANO, "frio mais forte no meio da Geleira (%.1f) que na borda (%.1f)" % [main.dano_clima(pl_gel["centro"]), main.dano_clima(borda_gel)])
	p.health = p.max_health * 0.5
	var vida_nc: float = p.health
	p.refeicao = "caldo"
	p.refeicao_left = 10.0
	p._tempo_de_status(1.0)
	check(is_equal_approx(p.health, vida_nc), "sem traje ninguém se cura no frio")
	p.comer("", 0.0)
	Game.stock["escama"] = 0
	Game.stock["fio"] = 0
	main._open_forge(p, "arma")
	var txt_forja := ""
	for b_f in main.menu.list.get_children():
		if b_f is Button:
			txt_forja += String(b_f.get_meta("rotulo", b_f.text)) + "\n"
	check(txt_forja.contains("Traje de Geada") and txt_forja.contains("cai do Carapaçu"), "Ivo mostra o Traje de Geada, que pede material do Carapaçu")
	main.menu.close()
	var antes_esc := Game.total("escama")
	var aviso_mat: String = main._material_do_chefe("carapacu")
	check(Game.total("escama") == antes_esc + 6 and aviso_mat.contains("escama de geada"), "Carapaçu deixa escamas de geada (%s)" % aviso_mat.strip_edges())
	Game.add("madeira", 20)
	Game.add("sal", 10)
	Game.add("pele_neve", 3)
	main._forjar_traje(p, "traje_geada")
	main.menu.close()
	check(p.traje == "traje_geada" and p.trajes == ["traje_geada"] and Game.total("escama") == antes_esc + 4, "Ivo forja o Traje de Geada e ele já vem vestido")
	p.health = p.max_health
	main._clima_t = 0.0
	main._sofrer_clima(0.1)
	check(is_equal_approx(p.health, p.max_health), "com o Traje de Geada o frio não machuca")
	p.global_position = cinzas_c + Vector3(10, 1, 0)
	await wait(0.2)
	main._clima_t = 0.0
	main._sofrer_clima(0.1)
	check(p.health < p.max_health, "mas o calor do Campo de Cinzas ainda queima")
	main._material_do_chefe("tecelao")
	Game.add("pedra", 20)
	Game.add("sal", 10)
	Game.add("obsidiana", 3)
	main._forjar_traje(p, "traje_brasa")
	main.menu.close()
	p.health = p.max_health
	main._clima_t = 0.0
	main._sofrer_clima(0.1)
	check(p.traje == "traje_brasa" and is_equal_approx(p.health, p.max_health), "Traje de Brasa protege do calor")
	main._vestir_traje(p, "traje_geada")
	main.menu.close()
	check(p.traje == "traje_geada" and main._foto_jogador(p)[20] == "traje_geada" and main._foto_jogador(p)[21].size() == 2, "troca de traje no Ivo e vai na foto do coop")
	# ruínas no fundo da Geleira e do Campo de Cinzas
	var ru = main.ruinas
	var c_gelo: Vector3 = ru.ruinas["gelo"]["centro"]
	check(main.clima_em(c_gelo) == "frio" and main.clima_em(ru.ruinas["cinzas"]["centro"]) == "calor" and main.dano_clima(c_gelo) > main.CLIMA_DANO + 4.0, "as ruínas ficam no fundo da Geleira e do Campo de Cinzas")
	p.global_position = ru.ruinas["gelo"]["lumes"][0].global_position + Vector3(1.0, 0.5, 0)
	await wait(0.1)
	check(ru.eh_estacao(main._nearest_station(p)), "lume da ruína ao alcance do E")
	ru.acender("gelo", 0)
	var g_ru: Array = ru.ruinas["gelo"]["guardas"]
	check(ru.ruinas["gelo"]["estado"] == "acesa" and g_ru.size() == 4, "acender o primeiro lume acorda os guardiões")
	ru.ruinas["gelo"]["resta"] = 0.01
	ru._process(0.1)
	check(ru.ruinas["gelo"]["estado"] == "quieta" and not ru.ruinas["gelo"]["acesos"].has(true), "se o tempo acaba, os lumes se apagam")
	for i_ru in 3:
		ru.acender("gelo", i_ru)
	ru._process(0.1)
	check(ru.ruinas["gelo"]["estado"] == "acesa", "com guardiões de pé o relicário não abre")
	for e_ru in ru.ruinas["gelo"]["guardas"]:
		if is_instance_valid(e_ru):
			e_ru.take_hit(1e6, null)
	await wait(0.1)
	ru._process(0.1)
	check(ru.ruinas["gelo"]["estado"] == "vencida" and ru.ruinas["gelo"]["relicario"].visible, "3 lumes acesos e guardiões no chão: o relicário abre")
	var bra_ru := Game.total("brasa")
	ru.abrir_relicario("gelo")
	check(ru.ruinas["gelo"]["estado"] == "saqueada" and Game.total("brasa") >= bra_ru + 18 and not ru.estacoes().has(ru.ruinas["gelo"]["relicario"]), "o relicário paga uma vez por temporada")
	# mascotes raros dos colossos
	var mc = main.mascotes
	var mascotes_antes = Save.account.get("mascotes", []).duplicate()
	var mascote_antes := String(Save.account.get("mascote", ""))
	Save.account["mascotes"] = []
	Save.account["mascote"] = ""
	var rng_mc := RandomNumberGenerator.new()
	rng_mc.seed = 11
	var tiros_mc := 0
	while not mc.tem("tecelao") and tiros_mc < 2000:
		mc.colosso_caiu("tecelao", rng_mc)
		tiros_mc += 1
	check(mc.tem("tecelao") and tiros_mc > 3 and mc.ativo() == "tecelao", "o mascote do Tecelão é raro, mas cai (%d tentativas)" % tiros_mc)
	await wait(0.2)
	var no_mc = mc.nos.get(-1)
	check(no_mc != null and is_instance_valid(no_mc) and no_mc.global_position.distance_to(p.global_position) < 4.0, "o mascote acompanha o jogador")
	check(not mc.ganhar("tecelao"), "o mesmo mascote não cai duas vezes")
	# dono em cima de um poste e, depois, de um palanque largo, os dois a 3 m do chão
	var antes_mc: Vector3 = p.global_position
	var alto_mc := {}
	for largo_mc in [1.0, 9.0]:
		var palco_mc := StaticBody3D.new()
		palco_mc.collision_layer = 64
		var forma_mc := BoxShape3D.new()
		forma_mc.size = Vector3(largo_mc, 0.4, largo_mc)
		Util.collider(palco_mc, forma_mc)
		main.add_child(palco_mc)
		palco_mc.global_position = antes_mc + Vector3(0, 2.8, 0)
		p.global_position = antes_mc + Vector3(0, 3.02, 0)
		p.velocity = Vector3.ZERO
		await wait(1.8)
		alto_mc[largo_mc] = [p.global_position.y - antes_mc.y, no_mc.global_position.y - antes_mc.y]
		palco_mc.queue_free()
	p.global_position = antes_mc
	check(absf(alto_mc[1.0][0] - 3.0) < 0.2 and alto_mc[1.0][1] < 1.6 and absf(alto_mc[9.0][0] - 3.0) < 0.2 and absf(alto_mc[9.0][1] - 3.0) < 0.2, "o mascote só sobe com o dono onde tem lugar para pisar; senão, espera no chão %s" % [alto_mc])
	mc.escolher("")
	await wait(0.2)
	check(mc.nos.is_empty(), "dá para não levar mascote")
	var lago_antes: Array = [main.clima.estado_lago, main.clima.seca]
	var meio_lg: Vector3 = main.lagos[0][0]
	var leito_lg: float = main.relevo.altura_malha(meio_lg)
	var agua_lg: float = main.relevo.nivel_lago(0)
	var pisa_lg := {}
	for est_lg in [["agua", 0.0], ["gelo", 0.0], ["seco", 1.0]]:
		main.clima.estado_lago = est_lg[0]
		main.clima.seca = est_lg[1]
		pisa_lg[est_lg[0]] = main.natureza.pisar(meio_lg, leito_lg, 0.3)
	main.clima.estado_lago = lago_antes[0]
	main.clima.seca = lago_antes[1]
	check(leito_lg < agua_lg - 0.6 and is_equal_approx(pisa_lg["agua"], agua_lg - 0.3) and is_equal_approx(pisa_lg["gelo"], agua_lg) and is_equal_approx(pisa_lg["seco"], leito_lg), "no lago o mascote boia; congelado, anda no gelo; seco, pisa no leito")
	Save.account["mascotes"] = mascotes_antes
	Save.account["mascote"] = mascote_antes
	# Ruína Andante, a andarilha rara: atravessa o mapa, dá o presente uma vez e, com sorte, o mascote
	var ruina_a = main.ruina_andante
	var noite_ra: bool = main.is_night
	main.is_night = false
	ruina_a.partir(false)
	check(ruina_a.estacoes().is_empty() and ruina_a.surgir() and ruina_a.ativa and Util.flat_dist(ruina_a.global_position, Vector3.ZERO) > 150.0, "a Ruína Andante surge longe da vila (%s)" % ruina_a.regiao)
	var de_ra: Vector3 = ruina_a.global_position
	var perto_ra := INF
	var molhada := 0
	var passos_ra := 0
	ruina_a._caminhar(0.25)
	p.global_position = ruina_a.global_position + Vector3(1.0, 0.5, 0)
	check(main._nearest_station(p) == ruina_a, "o sino da Ruína Andante está ao alcance do E")
	var brasa_ra := Game.total("brasa", p)
	main.interact(p)
	check(ruina_a.tocaram.size() == 1 and Game.total("brasa", p) >= brasa_ra + 6 and ruina_a._pausa > 0.0, "tocar o sino rachado dá o presente e ela para um pouco")
	main.interact(p)
	check(ruina_a.tocaram.size() == 1 and Game.total("brasa", p) < brasa_ra + 12, "o presente é um por jogador em cada visita")
	while ruina_a.ativa and passos_ra < 4000:
		ruina_a._caminhar(0.25)
		perto_ra = minf(perto_ra, Util.flat_dist(ruina_a.global_position, Vector3.ZERO))
		if main.em_lago(ruina_a.global_position):
			molhada += 1
		passos_ra += 1
	check(not ruina_a.ativa and perto_ra > 85.0 and Util.flat_dist(ruina_a.global_position, de_ra) > 100.0, "ela cruza o mapa sem entrar na vila (%d s, mais perto %.0f m, %d passos na água)" % [passos_ra / 4, perto_ra, molhada])
	check(passos_ra / 4.0 < main.duracao_dia(), "a travessia cabe num dia")
	ruina_a.surgir()
	main.is_night = true
	ruina_a._process(0.1)
	check(not ruina_a.ativa, "ao anoitecer ela vai embora")
	main.is_night = noite_ra
	Save.account["mascotes"] = []
	Save.account["mascote"] = ""
	var tiros_ra := 0
	while not mc.tem("ruina") and tiros_ra < 2000:
		mc.sortear_para(p, "ruina", mc.CHANCE, rng_mc)
		tiros_ra += 1
	await wait(0.2)
	check(mc.tem("ruina") and tiros_ra > 1 and mc.nos.has(-1), "a Ruininha é rara, mas vem (%d tentativas), e acompanha o jogador" % tiros_ra)
	Save.account["mascotes"] = mascotes_antes
	Save.account["mascote"] = mascote_antes
	# diário da temporada
	var dano_di := float(p.diario["dano"])
	var e_di = main._make_enemy("enfumado", p.global_position + Vector3(0, 0.3, 3.0))
	e_di.take_hit(1e6, p)
	check(float(p.diario["dano"]) > dano_di and int(p.diario["abates"]) >= 1, "o diário anota o dano e o abate de quem bateu")
	var col_di := float(p.diario["coleta"])
	var rec_di = get_tree().get_nodes_in_group("recursos").filter(func(r_di): return r_di.hits_left > 0)[0]
	rec_di.take_hit(1.0, p)
	check(float(p.diario["coleta"]) > col_di, "o diário anota a coleta")
	main.diario.fechar(false, 7, 1)
	check(main.diario.tem_ultimo() and int(Save.account["ultimo_diario"]["noites"]) == 7, "o diário fica na conta")
	main.diario.abrir()
	var tela_fim = main.diario.tela
	check(tela_fim.aberta and tela_fim.titulo.text == "O SINO SE APAGOU" and tela_fim.sub.text.contains("Noite 7") and main.DiarioScript.texto(Save.account["ultimo_diario"]).contains("abates"), "a tela do fim da temporada abre (e o diário completo tem as contas de cada um)")
	tela_fim.pular()
	await wait(0.1)
	check(not tela_fim.animando() and tela_fim.botoes.get_child_count() >= 2, "dá para pular a animação do fim da temporada")
	tela_fim._diario_completo()
	check(main.menu.is_open and main.menu.title_label.text == "Diário da Temporada" and main.menu.info.text.contains("abates") and not tela_fim.raiz.visible, "o diário completo abre a partir da tela do fim")
	main.menu.close()
	tela_fim.fechar()
	# tela do fim: XP, níveis, conquistas e liberados calculados pela foto da conta
	var meu_fim := {"oficio": "fundidor", "xp_ini": 100, "xp_fim": main.ProgressaoScript.xp_total(3) + 50, "renome_ini": 3, "renome_fim": 5,
		"titulo_ini": 1, "titulo_fim": 2, "lascas": 22, "conquistas": ["coleta"], "mascotes": [], "classes": ["bardo"]}
	var lib_fim: Array = tela_fim.liberados(meu_fim)
	var conq_fim: Array = tela_fim.conquistas_da_temporada({"colossos": 2, "jogadores": []}, meu_fim)
	check(lib_fim.any(func(x): return String(x[1]).contains("Classe nova: Bardo")) and lib_fim.any(func(x): return String(x[1]).begins_with("Próxima classe")) and lib_fim.any(func(x): return String(x[1]).begins_with("Próximo:")), "o fim mostra a classe que liberou e os próximos desbloqueios")
	check(conq_fim.any(func(x): return String(x[1]).contains("Mão Calejada")) and conq_fim.any(func(x): return String(x[1]).contains("Carregador de Brasa")) and conq_fim.any(func(x): return String(x[1]).contains("22 Lascas")), "o fim mostra conquista nova, título de renome e Lascas")
	var fontes_fim: Array = tela_fim.fontes_do_xp({"bonus_fim": 200, "venceu": false, "jogadores": []}, {"est": {"coleta": 100, "obras": 2, "salvos": 0}}, 600)
	var soma_fim := 0
	for f in fontes_fim:
		soma_fim += int(f[1])
	check(soma_fim == 600 and fontes_fim.size() == 4, "as fontes do XP somam o XP ganho (%d de 600, %d linhas)" % [soma_fim, fontes_fim.size()])
	# som: passos por chão, sino do anoitecer e música do colosso
	var PS = load("res://scripts/paisagem_sonora.gd")
	var pisos_ok := true
	var pisos_txt: Array = []
	for pl_s in main.plateaus.slice(1):
		var pos_s: Vector3 = pl_s["centro"]
		pos_s.y = main.altura(pos_s)
		var esperado: String = PS.PISO_BIOMA.get(String(pl_s["bioma"]), "passo_terra")
		var achou: String = PS.piso(main, pos_s)
		if achou != esperado and achou != "passo_agua":
			pisos_ok = false
			pisos_txt.append("%s=%s" % [pl_s["bioma"], achou])
	check(pisos_ok and PS.piso(main, Vector3(0, 0, 3)) == "passo_terra" and PS.piso(main, Vector3(0, main.altura(Vector3(0, 0, 3)) + 3.0, 3)) == "passo_madeira", "cada chão tem o seu som de passo %s" % ", ".join(pisos_txt))
	# pegadas: só onde o chão é mole; colosso marca qualquer terra; a marca vence sozinha
	var ra = main.rastros
	var tipos_ra := {"gelo": ra.NEVE, "salinas": ra.SAL, "charco": ra.LAMA, "cinzas": ra.CINZA}
	var achou_ra := {}
	for pl_r in main.plateaus.slice(1):
		for k_r in 24:
			var pr: Vector3 = pl_r["centro"] + Vector3(cos(k_r * 2.4), 0, sin(k_r * 2.4)) * k_r * 1.5
			if tipos_ra.get(String(pl_r["bioma"]), -2) == ra.tipo_em(pr):
				achou_ra[String(pl_r["bioma"])] = pr
	check(achou_ra.size() == 4 and ra.tipo_em(Vector3(0, 0, 12)) == -1, "neve, sal, lama e cinzas guardam pegada; a vila não (%s)" % ", ".join(achou_ra.keys()))
	if achou_ra.has("gelo"):
		var pes_r = ra.Pes.new()
		pes_r.quem = p
		pes_r.vel = 7.5
		var antes_r: int = ra.total
		ra._marcar(pes_r, achou_ra["gelo"], Vector3.FORWARD, 0, ra.BOTA)
		var vaga: int = (ra._prox - 1 + ra._fim.size()) % ra._fim.size()
		var nasceu: bool = ra.total == antes_r + 1 and ra._fim[vaga] > ra._t
		pes_r.colosso = "eco"
		pes_r.s = 3.2
		var grandes_r: int = ra._grandes.size()
		ra._marcar(pes_r, achou_ra["gelo"], Vector3.FORWARD, 0, ra.PE_COLOSSO)
		check(nasceu and ra._grandes.size() == grandes_r + 1, "o passo deixa pegada na neve e o colosso deixa marca grande")
	var pac_di := {"venceu": true, "noites": 20, "colossos": 5, "jogadores": [
		{"nome": "Ana", "oficio": "fundidor", "est": {"dano": 900, "abates": 30, "coleta": 50, "obras": 2, "salvos": 0, "quedas": 1}},
		{"nome": "Beto", "oficio": "batedor", "est": {"dano": 400, "abates": 40, "coleta": 300, "obras": 9, "salvos": 3, "quedas": 0}}]}
	var tx_di: String = main.DiarioScript.texto(pac_di)
	# armas: passiva em todas; lendárias com Especial e Suprema
	var arma_antes: String = p.weapon_id
	for id_w in Game.WEAPONS:
		check(Game.WEAPONS[id_w].has("habilidade") and String(Game.WEAPONS[id_w]["habilidade"]).begins_with("Passiva"), "%s tem passiva" % id_w)
		if Game.WEAPONS[id_w].get("raridade", "") == "lendario":
			check(Game.WEAPONS[id_w].has("especial") and Game.WEAPONS[id_w].has("suprema") and Game.WEAPONS[id_w]["tipo"] in ["dano", "suporte"], "%s tem Especial e Suprema" % id_w)
	p.global_position = Vector3(30, 1, 30)
	p.facing = Vector3(0, 0, -1)
	await wait(0.2)
	var alvo_w = main._make_enemy("bruto", p.global_position + Vector3(0, 0.3, -1.8))
	alvo_w.set_physics_process(false)
	alvo_w.max_health = 1e7
	alvo_w.health = 1e7
	p.weapon_id = "lanca_sal"
	p.apply_loadout()
	p.attack_cd = 0.0
	p._attack()
	check(alvo_w.lento_left > 0.0, "Lança de Sal-Cristal deixa o alvo lento")
	var sons_ok := true
	for t in p.HabArma.SONS:
		if not Fx.gravados.has(String(p.HabArma.SONS[t][0])):
			sons_ok = false
			print("  som da magia sem arquivo: ", t)
	check(sons_ok, "cada magia/passiva das armas tem seu som (assets/sons/mg_*.ogg)")
	p.weapon_id = "lamina_sino"
	p.apply_loadout()
	p.arma_cd = 0.0
	var v_w: float = alvo_w.health
	check(p.HabArma.usar(p, false) and alvo_w.health < v_w and p.arma_cd > 10.0, "Corte do Sino fere na linha e entra em recarga")
	check(not p.HabArma.usar(p, false), "a Especial espera a recarga")
	check(not p.HabArma.usar(p, true), "a Suprema precisa dos golpes")
	for i_w in Game.SUPREMA_GOLPES:
		p.attack_cd = 0.0
		p._attack()
	check(p.furia == Game.SUPREMA_GOLPES, "os golpes enchem a Suprema")
	v_w = alvo_w.health
	check(p.HabArma.usar(p, true) and p.furia == 0 and alvo_w.health < v_w, "Sino Rachado explode e esvazia a Suprema")
	p.furia = Game.SUPREMA_GOLPES
	check(p.suprema_cd > 25.0 and not p._disparo_pronto("arma_suprema") and not p.HabArma.usar(p, true) and p.furia == Game.SUPREMA_GOLPES, "a Suprema também tem recarga, e os golpes juntados esperam por ela")
	check(Game.WEAPONS.values().all(func(w_s): return not w_s.has("suprema") or float(w_s["suprema"]["recarga"]) > float(w_s["especial"]["recarga"])), "toda Suprema demora mais que a Especial da mesma arma")
	p.suprema_cd = 0.0
	p.furia = 0
	p.arma_cd = -1.0
	main._update_hud()
	check(main.hud.slot_arma.acao == "arma_especial" and main.hud.slot_suprema.visible and main.hud.slot_suprema.acao == "arma_suprema", "com a lendária na mão, a HUD mostra as duas teclas, também com tudo pronto")
	p.weapon_id = "tenaz_carapacu"
	p.apply_loadout()
	p.arma_cd = 0.0
	p.HabArma.usar(p, false)
	var vida_w: float = p.health
	p.esquiva_left = 0.0
	p.take_damage(100.0)
	check(p.protecao_left > 0.0 and vida_w - p.health < 100.0 * (1.0 - p.defense) * 0.61, "Casco Partilhado tira 40% do dano")
	p.weapon_id = "fuso_cinza"
	p.apply_loadout()
	p.arma_cd = 0.0
	p.health = p.max_health * 0.3
	p.HabArma.usar(p, false)
	check(p.health > p.max_health * 0.5, "Fio Curador cura")
	p.weapon_id = "maca_fonte"
	p.apply_loadout()
	p.golpes_fonte = 0
	for i_f in 4:
		p.attack_cd = 0.0
		p._attack()
	check(get_tree().get_nodes_in_group("fontes").size() >= 1, "a Maça da Fonte Morna faz brotar uma fonte a cada 4 golpes")
	p.health = p.max_health * 0.4
	var vida_f: float = p.health
	await wait(0.6)
	check(p.health > vida_f, "a fonte cura quem está nela")
	p.furia = Game.SUPREMA_GOLPES
	p.suprema_cd = 0.0
	p.HabArma.usar(p, true)
	await wait(0.2)
	check(p.protecao > 0.0 and get_tree().get_nodes_in_group("fontes").any(func(f_w): return f_w.raio > 6.0), "Nascente: fonte grande que protege")
	# Cetro de Brasa Negra: magia profana (acúmulo, orbe que voa e explode; quem morre nela se desintegra)
	# tempos de jogo de verdade (acúmulo, voo, desintegração): sem o tempo acelerado do teste
	var escala_c: float = Engine.time_scale
	Engine.time_scale = 1.0
	# longe das torres da vila (elas ferem os alvos e estragariam a conta do dano)
	var pos_c0: Vector3 = p.global_position
	var campo_c := Vector3(0, 0, 100)
	p.global_position = Vector3(campo_c.x, main.altura(campo_c) + 1.0, campo_c.z)
	p.facing = Vector3(0, 0, -1)
	await wait(0.2)
	var alvo_c0 = alvo_w
	alvo_w = main._make_enemy("bruto", p.global_position + Vector3(0, 0.3, -1.8))
	alvo_w.set_physics_process(false)
	alvo_w.max_health = 1e7
	alvo_w.health = 1e7
	p.weapon_id = "cetro_brasa_negra"
	p.apply_loadout()
	p.arma_cd = 0.0
	var fraco_c = main._make_enemy("bruto", p.global_position + Vector3(0.8, 0.3, -4.5))
	fraco_c.set_physics_process(false)
	fraco_c.health = 80.0
	var vis_c: Node3D = fraco_c.visual
	v_w = alvo_w.health
	p.usar_arma(false)
	check(p.arma_cd > 9.0 and v_w - alvo_w.health < 50.0, "Orbe Profano: recarga e o dano só sai depois do acúmulo")
	await wait(1.0)
	check(alvo_w.health < v_w and (not is_instance_valid(fraco_c) or fraco_c.health <= 0.0), "Orbe Profano voa, explode no primeiro inimigo e fere em volta")
	check(is_instance_valid(vis_c) and vis_c.has_meta("desintegrando") and vis_c.get_parent() == get_tree().current_scene, "quem morre na magia profana se desintegra (sem cadáver)")
	check(get_tree().get_nodes_in_group("orbe_profano").size() <= 1, "o orbe se apaga ao explodir")
	await wait(2.0)
	check(not is_instance_valid(vis_c), "a desintegração termina e solta o corpo")
	p.furia = Game.SUPREMA_GOLPES
	p.suprema_cd = 0.0
	v_w = alvo_w.health
	p.usar_arma(true)
	await wait(0.5)
	check(p.furia == 0 and v_w - alvo_w.health < 50.0, "Eclipse Profano: acúmulo de 1 s antes do dano")
	await wait(1.0)
	check(alvo_w.health < v_w - float(Game.WEAPONS["cetro_brasa_negra"]["dano"]) * 4.0, "Eclipse Profano explode com dano ×4,5")
	alvo_w.health = 1e7
	p.attack_cd = 0.0
	p._attack()
	check(alvo_w.has_meta("fx_chama_profana") or alvo_w.health < 1e7, "Brasa Negra: o golpe do cetro acerta e queima em roxo")
	await _testar_mira(p, alvo_w)
	alvo_w.queue_free()
	alvo_w = alvo_c0
	p.global_position = pos_c0
	Engine.time_scale = escala_c
	main._open_forge(p)
	var txt_w := ""
	for b_w in main.menu.list.get_children():
		txt_w += String(b_w.get_meta("rotulo", b_w.text)) + "\n"
	main.menu.close()
	check(txt_w.contains("Maça da Fonte Morna") and txt_w.contains("Nascente"), "o Ivo mostra a lendária nova com as habilidades")
	check(txt_w.contains("Cetro de Brasa Negra") and txt_w.contains("Orbe Profano"), "o Ivo forja o Cetro de Brasa Negra (forja nível 3)")
	alvo_w.queue_free()
	p.weapon_id = arma_antes
	p.apply_loadout()
	p.global_position = Vector3(0, 1, 6)
	# as seis armas elementais: passivas, Especiais, Supremas e a flecha do arco
	await load("res://tests/armas_elementais_teste.gd").conferir(main, p, check)
	# as armas de classe: a primária que ninguém tira e a passiva de cada uma
	await load("res://tests/armas_de_classe_teste.gd").conferir(main, p, check)
	# acessibilidade: teclas, controle e tamanho do texto
	Game.restaurar_teclas()
	Game.remapear("interact", KEY_K, false)
	var ev_k := InputEventKey.new()
	ev_k.physical_keycode = KEY_K
	check(Game.tecla("interact") == "K" and InputMap.action_has_event("interact", ev_k), "trocar a tecla de interagir para K")
	main.hud.set_prompt("F: falar com Ivo")
	check(main.hud.prompt_label.text.begins_with("K:"), "os avisos mostram a tecla nova")
	Game.remapear("skill", KEY_K, false)
	check(Game.tecla("skill") == "K" and Game.tecla("interact") == "E", "tecla repetida: as duas ações trocam")
	var cb_ok := [false]
	Game.capturar("dash", func(): cb_ok[0] = true)
	var ev_c := InputEventKey.new()
	ev_c.physical_keycode = KEY_C
	ev_c.pressed = true
	Input.parse_input_event(ev_c)
	await wait(0.2)
	check(Game.tecla("dash") == "C" and cb_ok[0], "o menu Controles pega a próxima tecla apertada")
	Game.capturar("ataque_pesado", func(): cb_ok[0] = true)
	var ev_m := InputEventMouseButton.new()
	ev_m.button_index = MOUSE_BUTTON_XBUTTON1
	ev_m.pressed = true
	Input.parse_input_event(ev_m)
	await wait(0.2)
	check(Game.tecla("ataque_pesado") == "Botão lateral 1", "o menu Controles pega um botão do mouse")
	ev_m = ev_m.duplicate()
	ev_m.pressed = false
	Input.parse_input_event(ev_m)
	Game.restaurar_teclas()
	check(Game.tecla("interact") == "F" and Game.tecla("skill") == "E" and Game.tecla("skill2") == "R" and Game.tecla("dash") == "Shift" and Game.settings["teclas"].is_empty(), "voltar às teclas padrão")
	check(Game.tecla("attack") == "Botão esquerdo" and Game.tecla("ataque_pesado") == "Botão direito" and Game.tecla("trocar_arma") == "Tab", "combo no botão esquerdo, pesado no direito, Tab troca a arma")
	check(Game.tecla("arma_especial") == "1" and Game.tecla("arma_suprema") == "2" and Game.teclas_dos_emotes() == "5/6/7/8", "a arma lendária no 1 e no 2, os emotes do 5 ao 8")
	# quem já tinha trocado teclas recebe os lugares novos e guarda o resto
	for v_t in [1, 2]:
		Game.settings["controles_versao"] = v_t
		Game.settings["teclas"] = {"attack": -MOUSE_BUTTON_RIGHT, "ataque_pesado": -MOUSE_BUTTON_LEFT, "arma_especial": KEY_Q, "emote_2": KEY_2, "ping": KEY_1, "dash": KEY_C, "trocar_arma": KEY_O}
		Game._migrar_teclas()
		var fica_t: Dictionary = {"dash": KEY_C} if v_t == 1 else {"dash": KEY_C, "trocar_arma": KEY_O}
		check(Game.settings["teclas"] == fica_t and int(Game.settings["controles_versao"]) == Game.VERSAO_CONTROLES, "teclas salvas na versão %d: as que mudaram de lugar vêm novas, as outras ficam (%s)" % [v_t, Game.settings["teclas"]])
	Game.restaurar_teclas()
	Game.usando_controle = true
	check(Game.tecla("interact") == "X" and Game.tecla("dash") == "RT" and Game.tecla("skill2") == "Select" and Game.tecla("frasco") == "↓", "no controle os avisos mostram os botões")
	main.hud.set_prompt("F: falar com Ivo\nV: melhorar a forja")
	check(main.hud.prompt_label.text == "X: falar com Ivo\nLB + X: melhorar a forja", "avisos de interagir e de melhorar com os botões do controle")
	await _botoes_do_controle()
	Game.usando_controle = false
	main.hud.set_prompt("")
	Game.settings["texto"] = 130
	Game.apply_settings()
	check(is_equal_approx(get_tree().root.content_scale_factor, 1.3), "tamanho do texto e da interface em 130%")
	Game.settings["texto"] = 100
	Game.apply_settings()
	main._open_options(main._open_title)
	main._open_controles(main._open_title)
	check(main.menu.title_label.text == "Controles e teclas" and main.menu.list.get_child_count() == Game.NOMES_ACOES.size() + 2, "menu Controles lista as ações")
	main.menu.close()
	# loja de cosméticos
	var lj = main.loja
	var lj_antes := {"lascas": Save.account.get("lascas", 0), "compras": Save.account.get("compras", []).duplicate(), "capa": Save.account.get("capa", ""), "pintura": Save.account.get("pintura", ""), "xp_conta": Save.account.get("xp_conta", 0)}
	Save.account["lascas"] = 0
	Save.account["compras"] = []
	Save.account["xp_conta"] = 0
	var ganho_lj: int = lj.ganhar_da_temporada({"venceu": false, "noites": 6, "colossos": 1})
	check(ganho_lj == 16 and lj.lascas() == 16, "a temporada rende Lascas de Sino")
	check(not lj.comprar("capa_musgo"), "sem Lascas suficientes não compra")
	Save.account["lascas"] = 300
	check(not lj.comprar("capa_lenda") and lj.motivo("capa_lenda").contains("título"), "as peças melhores pedem título de renome")
	check(lj.comprar("capa_la") and p.capa == "capa_la" and not p.capa_parts.is_empty() and lj.lascas() == 280, "comprar a capa já veste")
	check(lj.comprar("pintura_carvao") and p.pintura == "pintura_carvao", "comprar a pintura pinta a arma")
	var pintada := false
	for mi_lj in p.weapon.find_children("*", "MeshInstance3D", true, false):
		if mi_lj.get_surface_override_material_count() > 0 and mi_lj.get_surface_override_material(0) != null or mi_lj.material_override != null:
			pintada = true
	check(pintada, "a arma ganha o material pintado")
	for k_lj in lj_antes:
		Save.account[k_lj] = lj_antes[k_lj]
	main._apply_cosmetic()
	# conquistas e títulos
	var cq = main.conquistas
	var cq_antes = Save.account.get("conquistas", []).duplicate()
	var tit_antes := String(Save.account.get("titulo", ""))
	Save.account["conquistas"] = []
	Save.account["titulo"] = ""
	var novas_cq: Array = cq.conferir_temporada({"venceu": true, "noites": 20, "colossos": 5, "jogadores": [{"nome": "Eu", "oficio": "fundidor", "peer": 1, "est": {"dano": 100, "abates": 3, "coleta": 10, "obras": 1, "salvos": 0, "quedas": 0}}]}, 1)
	check(novas_cq.has("vitoria") and novas_cq.has("intocavel") and novas_cq.has("noite10") and not novas_cq.has("abates"), "vencer sem cair dá as conquistas certas")
	check(cq.titulo_ativo() != "", "a primeira conquista já vira o título em uso")
	cq.escolher_titulo("intocavel")
	await wait(0.1)
	check(p.titulo == "Intocável", "o título escolhido vai para o personagem")
	cq.abrir(main._open_title)
	check(main.menu.title_label.text == "Conquistas e Títulos" and main.menu.info.text.contains("Intocável"), "menu de conquistas mostra o título em uso")
	main.menu.close()
	Save.account["conquistas"] = cq_antes
	Save.account["titulo"] = tit_antes
	check(tx_di.contains("Mais dano causado: Ana") and tx_di.contains("Mais material coletado: Beto") and tx_di.contains("Mais aliados levantados: Beto"), "o diário do coop mostra os destaques")
	var lb = main.lobby
	lb.definir_nome("Testador")
	check(lb.nome_da_conta() == "Testador" and p.nome_lobby == "Testador", "o nome fica na conta")
	# pedidos dos moradores (Quadro de Pedidos)
	var ms = main.missoes
	var rng_ms := RandomNumberGenerator.new()
	rng_ms.seed = 3
	var tipos_ms := {}
	for i_ms in 40:
		ms.sortear(6, rng_ms)
		tipos_ms[ms.atual["tipo"]] = true
	check(tipos_ms.has("entregar") and tipos_ms.has("cacar") and tipos_ms.has("visitar"), "o quadro sorteia entregas, caças e visitas")
	ms.sortear(1, rng_ms)
	check(not ms.ativo(), "no dia 1 não há pedido")
	ms.atual = {"tipo": "entregar", "quem": "Ivo Malho", "alvo": "madeira", "qtd": 5, "prog": 0, "feita": false, "brasa": 9, "extra": "sal", "extra_qtd": 4}
	Game.add("madeira", 10)
	var mad_ms := Game.total("madeira")
	var bra_ms := Game.total("brasa")
	p.global_position = ms.QUADRO_POS + Vector3(1.2, 0.5, 0)
	await wait(0.1)
	while main.menu.just_closed():  # conta quadros: numa máquina lenta 0,1 s são só um ou dois
		await get_tree().process_frame
	check(main._nearest_station(p) == ms.quadro, "o Quadro de Pedidos fica na vila")
	p._interagir()
	check(main.menu.is_open and main.menu.title_label.text == "Quadro de Pedidos", "abrir o Quadro de Pedidos")
	main.menu.close()
	ms.entregar()
	check(not ms.ativo() and Game.total("madeira") == mad_ms - 5 and Game.total("brasa") == bra_ms + 9, "entregar o pedido paga brasa e material")
	ms.atual = {"tipo": "cacar", "quem": "Nena Couraça", "alvo": "inimigos", "qtd": 2, "prog": 0, "feita": false, "brasa": 7, "extra": "pedra", "extra_qtd": 9}
	for i_ms2 in 2:
		var en_ms = main._make_enemy("rastejante", Vector3(0, 0.3, 30 + i_ms2))
		en_ms.take_hit(1e6, null)
	await wait(0.1)
	check(not ms.ativo() and ms.atual["feita"], "caçar os Enfumados do pedido")
	ms.atual = {"tipo": "visitar", "quem": "Mestra Ilda", "alvo": "Pedreira Rachada", "pos": main.regioes[1]["centro"], "qtd": 1, "prog": 0, "feita": false, "brasa": 7, "extra": "sal", "extra_qtd": 4}
	p.global_position = main.regioes[1]["centro"] + Vector3(2, 1, 0)
	await wait(0.2)
	check(not ms.ativo(), "levar a tocha até a região pedida")
	ms.atual = {}
	# tempo do dia: nevasca, chuva de cinzas, neblina
	var tp = main.tempo
	p.traje = ""
	tp.definir("nevasca")
	p.global_position = Vector3(0, 1, 60)
	await wait(0.1)
	p.health = p.max_health
	tp._t = 0.0
	tp._process(0.1)
	check(p.health < p.max_health and main.clima_em(p.global_position) == "", "nevasca: fora da muralha, sem traje, faz frio")
	p.global_position = Vector3(0, 1, 6)
	await wait(0.1)
	p.health = p.max_health
	tp._t = 0.0
	tp._process(0.1)
	check(is_equal_approx(p.health, p.max_health), "dentro da muralha todo mundo fica abrigado")
	check(is_equal_approx(tp.vel(), tp.VEL_NEVASCA) and tp.neblina() > 1.0, "nevasca deixa todos mais lentos e o ar mais branco")
	main._vestir_traje(p, "traje_geada")
	main.menu.close()
	p.global_position = Vector3(0, 1, 60)
	await wait(0.1)
	p.health = p.max_health
	tp._t = 0.0
	tp._process(0.1)
	check(is_equal_approx(p.health, p.max_health), "o Traje de Geada protege da nevasca")
	tp.definir("chuva_cinzas")
	var en_cz = main._make_enemy("enfumado", Vector3(0, 0.3, 45))
	check(en_cz.xp_brasa >= 2 and tp.clima_em(p.global_position) == "calor", "chuva de cinzas: calor fora da muralha e +1 brasa por Enfumado")
	en_cz.queue_free()
	tp.definir("neblina")
	check(is_equal_approx(tp.aggro(), tp.AGGRO_NEBLINA) and tp.clima_em(p.global_position) == "", "neblina: Enfumados enxergam menos")
	var rng_tp := RandomNumberGenerator.new()
	rng_tp.seed = 7
	var vistos_tp := {}
	for i_tp in 60:
		tp.sortear(10, rng_tp)
		vistos_tp[tp.atual] = true
	check(vistos_tp.has("") and vistos_tp.has("nevasca") and vistos_tp.has("chuva_cinzas") and vistos_tp.has("neblina"), "sorteio do tempo traz dias limpos e os três tempos")
	var so_neblina := true
	for i_tp2 in 30:
		tp.sortear(2, rng_tp)
		so_neblina = so_neblina and (tp.atual == "" or tp.atual == "neblina")
	check(so_neblina, "no dia 2 só pode haver neblina")
	tp.definir("")
	var dia_fn: int = main.day
	main.day = 1
	var en_n1 = main._make_enemy("bruto", Vector3(0, 0.3, 40))
	main.day = 11
	var en_n11 = main._make_enemy("bruto", Vector3(0, 0.3, 41))
	check(is_equal_approx(en_n11.max_health / en_n1.max_health, 1.0 + 9.0 * main.FORCA_POR_NOITE + main.FORCA_DEPOIS_10) and is_equal_approx(en_n11.damage / en_n1.damage, 1.0 + 9.0 * main.FORCA_POR_NOITE + main.FORCA_DEPOIS_10), "Enfumados da noite 11 ficam mais fortes conforme FORCA_POR_NOITE e FORCA_DEPOIS_10")
	en_n1.queue_free()
	en_n11.queue_free()
	main.day = dia_fn
	main._spawn_boss("carapacu")
	var cb_frio = main.colossus
	check(main.ninho_atual == 2, "o Carapaçu sobe da Geleira do Vento")
	main.colossus = null
	cb_frio._remove()
	main.ninho_atual = -1
	p.health = p.max_health
	p.global_position = Vector3(0, 1, 6)
	await wait(0.2)

	# produtoras: Serraria e Pedreira, liberadas pelo nível do Sino-Brasa
	var nivel_sino0: int = main.bell.level
	main.bell.level = 1
	Game.add("madeira", 200)
	Game.add("pedra", 200)
	var pos_s := Vector3(29, 0, -6)
	var lote_s = main.lotes["serraria"]
	p.global_position = lote_s.global_position + Vector3(0, 0.4, -2.6)
	for i_l in 4:
		await get_tree().process_frame  # o E não vale logo depois de um menu fechar
	main._update_hud()
	check(main.st_perto == lote_s and main.hud.prompt_label.text.contains("nível 2"), "o terreno da Serraria diz que falta o Sino nível 2")
	main.interact(p)
	check(main.produtora_ativa("serraria") == null, "Serraria fechada com o Sino no nível 1")
	main.bell.level = 2
	var mad_serr0 := Game.total("madeira")
	main.avisos_obras.atualizar()
	check(main.avisos_obras.lista.any(func(a): return a["no"] == lote_s), "seta no terreno quando há material para ativar")
	main.interact(p)
	var serr = main.produtora_ativa("serraria")
	check(serr != null and Game.total("madeira") == mad_serr0 - 60, "E no terreno ativa a Serraria por 60 madeira")
	check(serr.global_position.distance_to(lote_s.global_position) < 0.1 and not lote_s.visible, "a Serraria fica no terreno dela")
	check(not main.try_build("pedreira", pos_s, Vector3.FORWARD, p), "Pedreira ainda fechada no nível 2")
	await wait(0.1)
	var na_vila_s: Array = main.resgates.na_vila.duplicate()
	main.resgates.na_vila = []
	serr.prod_t = 0.05
	var mad_s0 := Game.total("madeira")
	await wait(0.3)
	check(Game.total("madeira") == mad_s0 and serr.placa.text.contains("falta um morador"), "sem morador resgatado a Serraria fica parada")
	main.resgates.na_vila = ["fia", "quim", "tito", "bia"]
	serr.prod_t = 0.05
	var mad_s1 := Game.total("madeira")
	await wait(0.3)
	check(Game.total("madeira") == mad_s1 + 3, "Serraria rende 3 madeira com um morador trabalhando")
	check(not main.try_build("serraria", pos_s, Vector3.FORWARD, p), "só uma Serraria por vila")
	check(not main.try_build("muro", main.lotes["pedreira"].global_position + Vector3(1.5, 0, 0), Vector3.FORWARD, p, true), "ninguém constrói no terreno da Pedreira")
	main.bell.level = 3
	var ped_s0 := Game.total("pedra")
	check(main.try_build("pedreira", pos_s, Vector3.FORWARD, p) and Game.total("pedra") == ped_s0 - 60, "Pedreira liberada no nível 3 e custa 60 pedra")
	var pedr = get_tree().get_nodes_in_group("structures").filter(func(s_p): return s_p.kind == "pedreira")[0]
	await wait(0.1)
	pedr.prod_t = 0.05
	var ped_s1 := Game.total("pedra")
	await wait(0.3)
	check(Game.total("pedra") == ped_s1 + 3, "Pedreira rende 3 pedra sozinha")
	check(main.motivo_produtora("pedreira") != "" and main.motivo_produtora("muro") == "", "regras das produtoras")
	# obras que evoluem: produtoras, torres e muros
	Game.add("madeira", 200)
	Game.add("pedra", 200)
	Game.add("brasa", 60)
	Game.add("sal", 20)
	main._melhorar_produtoras()
	main.menu.close()
	pedr.prod_t = 0.05
	var ped_s2 := Game.total("pedra")
	await wait(0.3)
	check(main.produtoras_nivel == 2 and Game.total("pedra") == ped_s2 + 5 and pedr.placa.text.contains("+5"), "Bancada de mestre: a Pedreira rende 5")
	main.resgates.na_vila = na_vila_s
	check(main.try_build("torre", pos_s + Vector3(6, 0, 4), Vector3.FORWARD, p), "erguer uma torre para testar os níveis")
	var tor_n = get_tree().get_nodes_in_group("structures").filter(func(s_p): return s_p.kind == "torre").back()
	var vida_t1: float = tor_n.max_health
	var frag_ob := Game.fragments
	Game.fragments = 0
	p.global_position = tor_n.global_position + Vector3(0, 0.4, 1.6)
	main.melhorar(p)
	check(tor_n.nivel() == 1, "torres de pedra só depois do 1º colosso")
	Game.fragments = 2
	for k_t in ["pedra", "madeira", "sal", "brasa", "enxofre"]:
		Game.add(k_t, 60)
	main.melhorar(p)
	main.melhorar(p)
	Game.fragments = frag_ob
	check(tor_n.nivel() == 3 and tor_n.max_health > vida_t1 * 2.0 and tor_n._nivel_visual == 3, "V sobe a torre até brasa-viva (mais vida e enfeites)")
	# munição (o resto está em municao_teste.tscn): o F abre a tela da torre, e com a comum ela não para de atirar
	check(main._nearest_station(p) == tor_n and tor_n.mun_tipo == "comum", "o F pega a torre, que nasce com a munição comum")
	Game.add("mun_gelo", 20)
	main.menu.close()
	for i in 4:  # o F não vale nos dois quadros depois de fechar um menu
		await get_tree().process_frame
	p.global_position = tor_n.global_position + Vector3(0, 0.4, 1.6)
	main.interact(p)
	check(main.menu.is_open and main.menu.title_label.text == "Torre-brasa" and _press("Carregar: Munição de gelo"), "pôr munição de gelo na torre")
	check(tor_n.mun_tipo == "gelo" and tor_n.municao == 20 and Game.total("mun_gelo") == 0, "a munição de gelo entra na torre")
	main.menu.close()
	tor_n.definir_municao("comum", 0)
	var en_seco = main._make_enemy("bruto", tor_n.global_position + Vector3(0, 0.3, 9.0))
	tor_n.fire_cd = 0.0
	tor_n._physics_process(0.1)
	check(tor_n.fire_cd > tor_n.OLHAR and tor_n.mun_tipo == "comum", "sem munição de elemento a torre atira com a comum")  # a vida dele não serve de prova: a vila também luta
	en_seco._remove()
	# conserto da torre com material, na mesma tela
	tor_n.health = tor_n.max_health * 0.5
	var custo_t: Dictionary = main.custo_conserto_torre(tor_n)
	check(int(custo_t["pedra"]) == 6 and int(custo_t["madeira"]) == 3, "metade da vida no nível 3 custa metade do conserto")
	main.avisos_obras.atualizar()
	check(main.avisos_obras.lista.any(func(a_t): return a_t["no"] == tor_n and a_t["conserto"] and a_t["pode"]), "martelo em cima da torre ferida")
	var ped_t := Game.total("pedra")
	main.menu.close()
	check(main._nearest_station(p) == tor_n, "F perto da torre ferida abre a tela dela")
	main._consertar_torre(tor_n)
	check(tor_n.health == tor_n.max_health and Game.total("pedra") == ped_t - 6, "conserto enche a vida da torre e gasta o material")
	var en_tor = main._make_enemy("bruto", tor_n.global_position + Vector3(0, 0.3, 15.5))
	await wait(1.5)
	check(not is_instance_valid(en_tor) or en_tor.health < en_tor.max_health, "torre brasa-viva alcança mais longe")
	if is_instance_valid(en_tor):
		en_tor._remove()
	tor_n.remove_from_group("structures")
	tor_n.queue_free()
	check(main.try_build("muro", pos_s + Vector3(-6, 0, 4), Vector3.FORWARD, p), "erguer um muro para testar os níveis")
	var muro_n = get_tree().get_nodes_in_group("structures").filter(func(s_p): return s_p.kind == "muro").back()
	var mur_antes: int = main.muralha_nivel
	main._set_muralha(1)
	var vida_m1: float = muro_n.max_health
	main._set_muralha(3)
	check(is_equal_approx(muro_n.max_health, vida_m1 * Game.VIDA_MURO_NIVEL[2]), "muros ficam mais fortes junto com a muralha")
	main._set_muralha(mur_antes)
	muro_n.remove_from_group("structures")
	muro_n.queue_free()
	main.set_torres(1)
	main.set_produtoras(1)
	for s_p in get_tree().get_nodes_in_group("structures"):
		if Game.PRODUTORAS.has(s_p.kind):
			s_p.remove_from_group("structures")
			s_p.queue_free()
	main.bell.level = nivel_sino0
	await wait(0.1)

	# noite com ondas
	main.phase_left = 0.01
	await wait(1.5)
	var seen := get_tree().get_nodes_in_group("enemies").size()
	check(main.is_night, "a noite começa")
	check(Musica.faixa == "noite" or Musica.faixa.begins_with("colosso_"), "música da noite")
	check(seen > 0, "Enfumados aparecem")
	p.attack_cd = 0.0
	p._attack()
	p._use_skill()
	check(p.skill_cd > 0.0, "habilidade entra em recarga")
	# esquiva e golpe carregado
	var vida0: float = p.health
	p.dash_cd = 0.0
	p.rolar(Vector3.FORWARD)
	p.take_damage(10.0)
	check(p.health == vida0 and p.dash_left > 0.0, "rolamento esquiva do dano")
	await wait(0.5)
	var arma0: String = p.weapon_id
	p.weapon_id = "machado_pedra"
	var saco = main._make_enemy("bruto", p.global_position + p.facing * 1.6)
	await wait(0.05)
	saco.max_health = 1e6
	saco.health = 1e6
	saco.stun(5.0)
	saco.global_position = p.global_position + p.facing * 1.6
	var h0: float = saco.health
	p.attack_cd = 0.0
	p._attack(false)
	var d1: float = h0 - saco.health
	h0 = saco.health
	p.attack_cd = 0.0
	p._attack(true)
	var d2: float = h0 - saco.health
	check(d1 > 0.0 and is_equal_approx(d2, d1 * p.CARGA_DANO), "golpe carregado bate %.1fx mais forte" % (d2 / maxf(d1, 0.01)))
	saco.queue_free()
	# parado, golpear não empurra o personagem para a frente
	await wait(0.3)
	var pos_g: Vector3 = p.global_position
	p._attack(false)
	await wait(0.15)
	p._attack(true)
	await wait(0.2)
	var andou := Vector2(p.global_position.x - pos_g.x, p.global_position.z - pos_g.z).length()
	check(andou < 0.05, "golpear não faz o personagem avançar (%.2f m)" % andou)
	await _combos_e_troca(p)
	p.weapon_id = arma0
	# combos entre ofícios
	var of0: String = p.oficio
	var boneco = main._make_enemy("bruto", p.global_position + p.facing * 1.6)
	await wait(0.05)
	boneco.max_health = 1e6
	boneco.health = 1e6
	p.oficio = "fundidor"
	var hb: float = boneco.health
	boneco.take_hit(10.0, p)
	var dn: float = hb - boneco.health
	boneco.stun(3.0, "armadilha")
	hb = boneco.health
	var b0 := Game.total("brasa")
	boneco.take_hit(10.0, p)
	check(is_equal_approx(hb - boneco.health, dn * 2.0) and Game.total("brasa") == b0 + Game.COMBO_BRASA, "combo Esmagar (Armadilheiro prende, Fundidor bate)")
	boneco.stun(3.0, "fundidor")
	check(boneco.combo_para("fundidor") == "" and boneco.combo_para("batedor") == "tiro_certeiro", "combo só com ofício diferente (Tiro Certeiro)")
	boneco.mark(3.0)
	check(boneco.combo_para("sineiro") == "badalada" and boneco.combo_para("armadilheiro") == "emboscada", "combos com a marca do Batedor")
	p.oficio = of0
	boneco.queue_free()
	# modos de dificuldade
	main.dificuldade = "chama_firme"
	var en1 = main._make_enemy("enfumado", Vector3(0, 0.3, -26))
	main.dificuldade = "sino_rachado"
	var en2 = main._make_enemy("enfumado", Vector3(2, 0.3, -26))
	check(is_equal_approx(en2.max_health, en1.max_health * 1.35) and en2.xp_brasa == en1.xp_brasa + 1, "Sino Rachado: Enfumados mais duros e mais brasa")
	en1.queue_free()
	en2.queue_free()
	main.dificuldade = "chama_firme"
	Save.account["dificuldade"] = "chama_firme"
	var renome_d := Save.renome()
	check(Game.DIFICULDADES.keys().all(func(d): return main.dificuldade_liberada(d) == (renome_d >= int(Game.DIFICULDADES[d]["libera"]))), "as dificuldades mais altas abrem com o renome (%d)" % renome_d)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.stun(1.0)
		e.take_hit(5.0, p)

	# salvamento ao amanhecer e retomada
	Save.save_season(main)
	check(Save.has_season(), "temporada salva em disco")
	var data = Save.load_season()
	check(data is Dictionary and int(data["dia"]) == main.day and data["oficio"] == p.oficio, "salvamento guarda dia e ofício")
	var n_struct := get_tree().get_nodes_in_group("structures").size()
	data["dia"] = 3
	main._apply_save(data)
	check(main.day == 3 and get_tree().get_nodes_in_group("structures").size() == n_struct * 2, "retomar temporada recria dia e construções")
	check(not Save.is_unlocked("bardo"), "Bardo começa bloqueado (pede 8 pedidos do Quadro)")

	# história: Mestra Ilda, Caravana do Sal, Voz do Poço e o Pavio
	check(get_tree().get_nodes_in_group("npcs").filter(func(n): return not n.is_in_group("resgatados")).size() == 7, "sete personagens na vila (com a Pipa e o Quadro de Renome)")
	check(Save.nivel_renome(0) == 1 and Save.nivel_renome(12) == 3 and Save.titulo_renome(999) == "Lenda da Névoa", "títulos de renome")
	var nos0: int = main.get_child_count()
	main._enfeitar_vila(5)
	check(main.get_child_count() > nos0 + 20, "renome alto enfeita a vila")
	main._talk(main.quadro)
	check(main.menu.is_open and main.menu.title_label.text == "Renome", "Quadro de Renome abre o renome")
	main.menu.close()
	main._talk_ilda()
	check(main.menu.is_open and main.ilda_heard == Game.fragments, "Mestra Ilda conversa")
	main.menu.close()
	Game.stock["madeira"] = 50
	Game.stock["pedra"] = 50
	Game.stock["sal"] = 50
	var c: Array = Dialogos_ref.CONTRACT
	var antes: Dictionary = Game.stock.duplicate()
	main.contract_done = false
	main._trade(c[0], c[1], true)
	check(main.contract_done and Game.stock != antes, "contrato da Caravana do Sal")
	main.menu.close()
	var dm0: float = p.damage_mult()
	main._bless()
	check(p.damage_mult() > dm0, "bênção da Voz do Poço aumenta o dano")
	var torre = null
	var longe := 0.0
	for st in get_tree().get_nodes_in_group("structures"):
		if st.kind != "torre":
			continue
		# longe dos vigias, que também enfrentam Pavios
		var perto := INF
		for v in get_tree().get_nodes_in_group("vigias"):
			perto = minf(perto, st.global_position.distance_to(v.post))
		if perto > longe:
			longe = perto
			torre = st
	for v in get_tree().get_nodes_in_group("vigias"):
		v.set_physics_process(false)  # sem vigias, para ver o Pavio chegar na torre
	# nem mercadores: se o Ivo chega antes do golpe, o Pavio larga a torre e vai atrás dele
	main.defesa.recolher()
	main.defesa.set_physics_process(false)
	var pav = main._make_enemy("pavio", torre.global_position * 0.85 + Vector3(0, 0.3, 0))
	var g2 := 0
	while torre.extinguished_left <= 0.0 and g2 < 40 and is_instance_valid(pav):
		await wait(0.2)
		g2 += 1
	if torre.extinguished_left <= 0.0:
		print("Pavio não chegou: torre em %s, Pavio %s, jogador em %s" % [torre.global_position, "em %s atrás de %s" % [pav.global_position, pav.target] if is_instance_valid(pav) else "morreu", p.global_position])
	check(torre.extinguished_left > 0.0, "Pavio apaga a torre")
	main.defesa.set_physics_process(true)
	for v in get_tree().get_nodes_in_group("vigias"):
		v.set_physics_process(true)
	if is_instance_valid(pav):
		pav.take_hit(9999.0, p)
	# quanto mais torres, mais Pavios em cada leva (no lugar de Enfumados comuns)
	var dia_pav: int = main.day
	var de_pe: int = get_tree().get_nodes_in_group("structures").filter(func(s): return s.kind == "torre" and s.health > 0.0).size()
	main.day = 5
	var no_5: int = main.pavios_da_leva(99)
	main.day = 7
	var no_7: int = main.pavios_da_leva(99)
	var pouca_gente: int = main.pavios_da_leva(0)
	main.day = 8
	check(no_5 == 0 and no_7 == de_pe / main.TORRES_POR_PAVIO and pouca_gente == 0 and main.pavios_da_leva(99) == 0, "da noite 6 em diante, sem colosso, um Pavio a cada %d torres por leva (%d torres: %d)" % [main.TORRES_POR_PAVIO, de_pe, no_7])
	main.day = 6
	main._pavios_na_fila = 1
	var antes_pav := get_tree().get_nodes_in_group("enemies")
	for i in 30:
		main._spawn_enemy(false)
		if main._pavios_na_fila == 0:
			break
	var novos_pav := get_tree().get_nodes_in_group("enemies").filter(func(e): return not e in antes_pav)
	check(main._pavios_na_fila == 0 and novos_pav.back().kind == "pavio", "o Pavio da fila sai no lugar de um Enfumado comum")
	for e in novos_pav:
		e.queue_free()
	main.day = dia_pav
	# o Cuspidor só acerta o que está ao alcance, mesmo que o alvo mude no meio do preparo (o portão abriu)
	# sem quem sobrou da primeira noite: ele vai junto no salvamento, volta na retomada e continua batendo no Sino
	for e in main.atacantes():
		e.queue_free()
	var cus = main._make_enemy("cuspidor", main.bell.global_position + Vector3(0, 0.3, 32.0))
	cus.set_physics_process(false)
	cus.max_health = 1e6  # as torres e os vigias não o derrubam no meio da conferência
	cus.health = 1e6
	cus.target = main.bell
	var sino_cus: float = main.bell.health
	cus._strike()
	await wait(1.5)
	var de_longe: float = main.bell.health
	cus.global_position = main.bell.global_position + Vector3(0, 0.3, 7.0)
	cus.target = main.bell  # a torre ou o vigia que acertou nele na espera virou o alvo
	cus._strike()
	await wait(1.5)
	check(de_longe >= sino_cus and main.bell.health < de_longe, "o cuspe não chega no Sino de fora do muro, só de perto (%.0f, %.0f, %.0f)" % [sino_cus, de_longe, main.bell.health])
	main.bell.health = sino_cus
	cus.queue_free()

	# Bênçãos do Sino (votação depois de cada colosso)
	main.votacao.abrir()
	check(main.votacao.ativa() and main.menu.is_open and main.menu.title_label.text == main.votacao.TITULO and main.votacao.opcoes.size() == 3, "votação de bênção abre com 3 opções")
	var escolha: String = main.votacao.opcoes[0]
	main.votacao.votar(1, 0)
	check(not main.votacao.ativa() and main.bencaos == [escolha], "voto único escolhe a bênção (%s)" % escolha)
	main.menu.close()
	var vida_max0: float = p.max_health
	if not main.tem_bencao("vigor"):
		main.receber_bencao("vigor")
		check(is_equal_approx(p.max_health, vida_max0 * 1.2), "Vigor do Sino dá +20% de vida")
	main.menu.close()
	# ilhas do outro lado do mar: Geleira e Campo de Cinzas; barca e Pedra-Portal (a viagem inteira: tests/barca_teste.tscn)
	var trv = main.travessia
	check(trv.ilhas.has("gelo") and trv.ilhas.has("cinzas"), "Geleira e Campo de Cinzas ficam em ilhas")
	var il_g: Dictionary = trv.ilhas["gelo"]
	var gel_c: Vector3 = main.regioes[main.AREAS.size() + 2]["centro"]
	check(main.relevo.ilha_de(gel_c) != null and main.relevo.ilha_de(Vector3(0, 0, 0)) == null, "o ninho da Geleira está na ilha, a vila não")
	# andar para dentro do mar não dá
	var cais_c: Node3D = il_g["cais_c"]
	var rumo_mar: Vector3 = -cais_c.get_meta("terra")
	p.global_position = cais_c.global_position + cais_c.get_meta("terra") * 3.0 + Vector3(0, 1, 0)
	await wait(0.2)
	for k_m in 200:
		p.velocity.x = rumo_mar.x * 8.0
		p.velocity.z = rumo_mar.z * 8.0
		p.move_and_slide()
		await get_tree().physics_frame
	check(main.relevo.ilha_de(p.global_position) == null and main.altura(p.global_position) > main.RelevoScript.MAR_NIVEL - 0.6, "ninguém entra andando no mar (semente %s, chão a %.1f, em %s do cais, %s)" % [main.semente, main.altura(p.global_position), cais_c.to_local(p.global_position).snapped(Vector3.ONE * 0.1), trv._em.get(p.get_instance_id(), {}).get("em", "solto")])
	Game.unlocks.erase("balsa:gelo")
	Game.unlocks.erase("portal:gelo")
	# sem espera entre encher o baú e pagar: a Serraria e a Pedreira da vila poderiam render no meio da conta
	Game.mochila(p).clear()  # o teste confere o baú: a mochila fica vazia
	Game.stock["madeira"] = 100
	Game.stock["pedra"] = 100
	Game.stock["brasa"] = 100
	trv.consertar("gelo")
	check(trv.balsa_pronta("gelo") and Game.stock["madeira"] == 75 and Game.stock["pedra"] == 90, "consertar a barca custa madeira e pedra")
	# a pé e sem nível nenhum: o sino, o barqueiro que avisa, a viagem e a chegada
	p.set_montado(false)
	check(trv.texto_prompt(il_g["cais_i"]).contains("sino") and trv.texto_prompt(il_g["cais_c"]).contains("barqueiro"), "do lado sem barca, o sino chama por ela")
	p.ir_para(il_g["barca"].to_global(Vector3(0.2, 0.6, 0.0)))
	await wait(0.4)
	check(trv.bordo_de(p) == "gelo", "o jogador sobe na barca a pé")
	trv._falar(p, "gelo")
	check(main.menu.is_open and main.menu.title_label.text == "Barqueiro" and not main.menu.info.text.contains("montado"), "o barqueiro leva sem pedir montaria")
	main.menu.close()
	Game.unlocks["barca:gelo"] = true
	trv.zarpar("gelo")
	il_g["acaso"] = ""
	for _i in 400:
		await wait(0.1)
		if not il_g["viaja"]:
			break
	check(trv.bordo_de(p) == "gelo" and int(il_g["lado"]) == 1, "a barca atravessa com ele a bordo")
	p.ir_para(trv.entrada(il_g["cais_i"]))
	await wait(0.3)
	check(main.relevo.ilha_de(p.global_position) != null, "a barca leva até a ilha da Geleira")
	check(main.travessia.texto_prompt(il_g["portal_vila"]).begins_with("Portal apagado"), "o portal da vila começa apagado")
	trv.acender("gelo")
	trv.teleportar_portal(p, "gelo", false)
	await wait(0.2)
	check(main.relevo.ilha_de(p.global_position) == null and Util_dist(p.global_position, Vector3.ZERO) < main.PLATEAU_RADIUS, "a Pedra-Portal acesa leva de volta à vila")
	trv.teleportar_portal(p, "gelo", true)
	await wait(0.2)
	check(main.relevo.ilha_de(p.global_position) != null, "o portal da vila leva à ilha")
	p.global_position = Vector3(0, 1, 6)
	await wait(0.1)
	# cinco terras separadas pelo mar, no máximo dois biomas cada
	check(main.relevo.terras.size() == 5 and trv.ilhas.size() == 4 + main.relevo.ilhotas.size(), "5 terras: a do Sino e 4 ilhas, cada uma com barca (e uma por ilhota)")
	# ilhotas: de 4 a 6, fora d'água, com um de cada tipo e o cais do bote dos dois lados
	var tipos_i := {}
	var ilhotas_ok := true
	for il in main.relevo.ilhotas:
		tipos_i[il["tipo"]] = true
		if main.altura(il["centro"]) < main.RelevoScript.MAR_NIVEL + 2.0 or main.relevo.no_mar(il["centro"]) or not trv.ilhas.has(il["id"]):
			ilhotas_ok = false
	check(main.relevo.ilhotas.size() >= 4 and main.relevo.ilhotas.size() <= 6 and tipos_i.size() == 3 and ilhotas_ok, "4 a 6 ilhotas acima da água, com baú, ninho e santuário, cada uma com bote")
	# o santuário dá uma bênção de graça, uma vez só
	for il in main.exploracao.ilhotas:
		if il["tipo"] == "segredo":
			var antes_b: int = main.bencaos.size()
			main.exploracao._santuario(il["id"])
			main.exploracao._santuario(il["id"])
			main.menu.close()
			check(main.bencaos.size() == antes_b + 1, "o Santuário Afogado dá uma bênção, uma vez só")
			break
	# estreito entre a vila e cada ilha: água aberta (o mar não fecha entre as terras)
	var estreitos_ok := true
	for a_e in [45.0, 135.0, 225.0]:
		var d_e := Vector3(cos(deg_to_rad(a_e)), 0, sin(deg_to_rad(a_e)))
		var agua_e := 0
		for k_e in range(110, 180):
			if main.relevo.no_mar(d_e * float(k_e)):
				agua_e += 1
		if agua_e < 20:
			estreitos_ok = false
	check(estreitos_ok, "estreitos de mar entre a Terra do Sino e as ilhas")
	var biomas_ok := true
	for t in main.relevo.terras:
		var vistos_b := {}
		for k_b in 300:
			var pb: Vector3 = (t["formas"][0][0] as Vector3).lerp(t["formas"][-1][1], randf()) + Vector3(randf_range(-40, 40), 0, randf_range(-40, 40))
			if main.relevo.dist_terra(pb, t) < -6.0 and Util.flat_dist(pb, Vector3.ZERO) > main.PLATEAU_RADIUS:
				var pl_b = main.plateau_at(pb)
				if pl_b != null:
					vistos_b[pl_b["bioma"]] = true
		if vistos_b.size() > 2:
			biomas_ok = false
	check(biomas_ok, "nenhuma terra tem mais de 2 biomas")
	var mar_no_meio := false
	for k_m in range(40, 90):
		if main.relevo.no_mar(Vector3(0, 0, 0).lerp(main.regioes[0]["centro"], k_m / 100.0) + Vector3(-main.regioes[0]["dir"].z, 0, main.regioes[0]["dir"].x) * 20.0):
			mar_no_meio = true
	check(mar_no_meio, "entre a vila e a Ilha do Bosque há mar")
	# materiais de bioma e armaduras
	check(Game.material_do_bioma("pedreira", "pedra") == "ferro" and Game.material_do_bioma("charco", "madeira") == "junco", "cada bioma tem material próprio")
	check(Game.ARMORS["couraca_ferro"]["custo"].has("ferro") and Game.ARMORS["capa_charco"]["custo"].has("junco"), "armaduras novas pedem os materiais dos biomas")
	# exploração: pilares, peças, portal com 3 encaixes e Arena
	var ex = main.exploracao
	var tudo_ok := true
	for id_t in ex.terras:
		var d_t: Dictionary = ex.terras[id_t]
		if d_t["pilares"].size() != 3 or d_t["pecas"].size() != 3 or not d_t.has("portal") or d_t["acampamentos"].size() != int(main.exploracao.N_ACAMPAMENTOS[id_t]):
			tudo_ok = false
		for n_t in d_t["pilares"] + d_t["pecas"] + [d_t.get("portal")]:
			if n_t == null or main.relevo.no_mar(n_t.global_position, 6.0) or main.dist_trilha(n_t.global_position) < 6.0:
				tudo_ok = false
	check(tudo_ok, "cada terra tem 3 pilares, 3 peças, o portal e os acampamentos dela em chão firme")
	# destaque do que abre portais e locais: aceso enquanto falta usar, apagado depois
	var dest = main.destaques
	var guarda_d: Dictionary = Game.unlocks.duplicate()
	var pil_d = ex.terras["bosque"]["pilares"][0]
	var pec_d = ex.terras["bosque"]["pecas"][0]
	var por_d = ex.terras["bosque"]["portal"]
	for k_d in guarda_d:
		if String(k_d).contains(":bosque"):
			Game.unlocks.erase(k_d)
	ex._atualizar()
	check(not pil_d.get_node("Fogo").visible and not por_d.get_node("Veu").visible, "pilar apagado não tem fogo e portal fechado não tem véu")
	check(dest.nivel_de(pil_d) == 1.0 and dest.nivel_de(pec_d) == 1.0 and dest.nivel_de(por_d) == dest.FRACO, "pilar e peça por achar ficam em destaque; o portal sem peças, fraco")
	Game.unlocks["pilar:bosque:%d" % int(pil_d.get_meta("i"))] = true
	Game.unlocks["peca:bosque:%d" % int(pec_d.get_meta("i"))] = true
	check(dest.nivel_de(pil_d) == 0.0 and dest.nivel_de(pec_d) == 0.0 and dest.nivel_de(por_d) == 1.0, "usados, o destaque apaga; com peça na mão, o portal acende")
	Game.unlocks["arena:bosque"] = true
	check(dest.nivel_de(por_d) == 0.0, "arena vencida: o portal perde o destaque")
	Game.unlocks.clear()
	Game.unlocks.merge(guarda_d)
	# marcos (um por bioma, longe das trilhas, com baú que abre) e cantos do cenário
	var marcos_ok: bool = main.marcos.marcos.size() == main.marcos.MARCOS.size()
	for b_m in main.marcos.marcos:
		var p_m: Vector3 = main.marcos.marcos[b_m]["pos"]
		if main.plateau_at(p_m) == null or main.plateau_at(p_m)["bioma"] != b_m or main.dist_trilha(p_m) < 8.0 or main.relevo.no_mar(p_m, 8.0):
			marcos_ok = false
		if not main.chests.any(func(c_m): return Util.flat_dist(c_m.global_position, p_m) < float(main.marcos.MARCOS[b_m]["raio"]) + 2.0):
			marcos_ok = false
	check(marcos_ok, "um marco por bioma, longe das trilhas e com baú no pé (%d de %d)" % [main.marcos.marcos.size(), main.marcos.MARCOS.size()])
	var por_bioma_c := {}
	var cantos_ok := true
	for c_c in main.cantos.cantos:
		por_bioma_c[c_c[2]] = int(por_bioma_c.get(c_c[2], 0)) + 1
		if main.dist_trilha(c_c[0]) < float(c_c[1]) or main.em_lago(c_c[0], float(c_c[1])):
			cantos_ok = false
	check(cantos_ok and por_bioma_c.size() == 8 and int(por_bioma_c.get("charco", 0)) >= 20, "cantos do cenário nos 8 biomas, fora das trilhas e dos lagos (%s, %d peças)" % [por_bioma_c, main.cantos.pecas])
	check(main.relevo.trilha_ponta(main.relevo._trilhas[-1], 0.0) == 0.0 and main.relevo.trilha_ponta(main.relevo._trilhas[-1], float(main.relevo._trilhas[-1]["comp"]) * 0.5) == 1.0, "as pontas das trilhas somem aos poucos")
	var tipos_camp := {}
	var n_camp := 0
	for id_t in ex.terras:
		for c_t in ex.terras[id_t]["acampamentos"]:
			tipos_camp[c_t["tipo"]] = true
			n_camp += 1
	check(n_camp >= 25 and tipos_camp.size() >= 6, "acampamentos variados pelo mapa (%d, de %d tipos)" % [n_camp, tipos_camp.size()])
	var praia_ok := false
	for k_p in 720:
		var a_p := TAU * k_p / 720.0
		for d_p in range(160, int(main.MAPA_RAIO) - 20, 6):
			var q_p := Vector3(cos(a_p), 0, sin(a_p)) * d_p
			if main.relevo.areia(q_p) > 0.5 and absf(main.altura(q_p) - main.RelevoScript.MAR_NIVEL) < 3.0:
				praia_ok = true
				break
		if praia_ok:
			break
	check(praia_ok, "há praias de areia descendo até a água")
	main._populate_camps()
	var guardas_camp := 0
	var n_bichos := 0
	for g in main.guards:
		if g["area"] is String and is_instance_valid(g["no"]):
			if String(g["area"]).begins_with("fauna:"):
				n_bichos += 1
			else:
				guardas_camp += 1
	_bandos()
	check(guardas_camp >= 50 and n_bichos >= 24, "acampamentos e animais povoados (%d guardas, %d bichos)" % [guardas_camp, n_bichos])
	var dg: Dictionary = ex.terras["gelo"]
	for k_l in ["pilar", "peca", "encaixe"]:
		for i_l in 3:
			Game.unlocks.erase("%s:gelo:%d" % [k_l, i_l])
	Game.unlocks.erase("arena:gelo")
	Game.mochila(p).clear()  # o teste confere o baú: a mochila fica vazia
	Game.stock["brasa"] = 20
	ex.acender("gelo", 0)
	check(ex.pilar_aceso("gelo", 0) and Game.stock["brasa"] == 18, "acender o Pilar de Brasa custa brasa")
	check(ex.texto_prompt(dg["portal"]).begins_with("Portal do Guardião: faltam"), "o portal começa fechado")
	ex.pegar("gelo", 0)
	ex.pegar("gelo", 1)
	ex.encaixar("gelo")
	check(ex.encaixada("gelo", 0) and ex.encaixada("gelo", 1) and not ex.portal_aberto("gelo"), "duas peças encaixadas ainda não abrem o portal")
	ex.pegar("gelo", 2)
	ex.encaixar("gelo")
	check(ex.portal_aberto("gelo"), "com as 3 peças o Portal do Guardião abre")
	ex.entrar(p, "gelo")
	await wait(0.6)
	var ch_a = ex.chefes.get("gelo")
	check(main.masmorra.dentro(p.global_position) and is_instance_valid(ch_a) and ch_a.kind == "carapacu", "a Arena da Geleira tem o Carapaçu")
	check(main.altura(p.global_position) > p.global_position.y + 50.0, "a Arena fica debaixo do mapa, sem relevo")
	main.masmorra.estado = "vencida"
	main.masmorra.fechar()
	check(main.masmorra.dentro(p.global_position), "a Fenda que se fecha não tira quem luta numa Arena")
	main._update_hud()
	check(main.colosso_da_vez() == ch_a and main.hud.boss_box.visible and main.hud.boss_nome.text.begins_with("Carapaçu") and main.faixa_desejada() == "colosso_carapacu", "o guardião da Arena tem barra de vida e música de colosso")
	check(main.zoom_cam > 1.3, "a câmera recua para o guardião caber na tela (%.2f)" % main.zoom_cam)
	check(main.hud.area_label.text == "Arena · Ilha da Geleira" and main._objetivo_da_vez()[0] == "Vença o guardião", "na Arena, o painel mostra o nome dela e o objetivo é o guardião")
	ch_a.shell_hp = 0.0
	ch_a.take_hit(ch_a.health + 10.0, p, "neutro")
	await wait(0.3)
	check(ex.arena_vencida("gelo") and ex.chefe_vencido("carapacu"), "vencer na Arena marca o chefe como vencido")
	ex.sair(p, "gelo")
	for d_a in get_tree().get_nodes_in_group("armas_caidas"):
		if main.masmorra.dentro(d_a.global_position):
			d_a.queue_free()
	await wait(0.2)
	check(not main.masmorra.dentro(p.global_position) and Util_dist(p.global_position, dg["portal"].global_position) < 6.0, "a saída da Arena volta ao portal")
	main.teste_dev._arena("sino")
	await wait(0.2)
	check(is_instance_valid(ex.chefes.get("sino")) and main.colosso_da_vez() == ex.chefes["sino"] and ex.chefes["sino"].kind == "sentinela", "o menu de teste leva até a Sentinela")
	main.teste_dev._enfurecer_colosso()
	check(ex.chefes["sino"].fase == 2 and ex.chefes["sino"].health > 1.0, "o menu de teste enfurece a Sentinela na Arena")
	ex.sair(p, "sino")
	ex.chefes["sino"].queue_free()
	ex.chefes.erase("sino")
	for i_l in 3:
		Game.unlocks.erase("encaixe:sino:%d" % i_l)
	# animais: o carneiro foge, deixa lã
	# (o mapa é sorteado: vale o primeiro com 3 m livres para correr; árvore ou pedra logo atrás segura a fuga)
	var carneiro = null
	var lado_c := Vector3.RIGHT
	for e_b in get_tree().get_nodes_in_group("enemies"):
		if e_b.kind != "carneiro":
			continue
		if carneiro == null:
			carneiro = e_b
		var livre = _lado_livre(e_b)
		if livre != null:
			carneiro = e_b
			lado_c = livre
			break
	if carneiro != null:
		var la0 := Game.total("la")
		p.global_position = carneiro.global_position + lado_c * 2.5 + Vector3(0, 0.5, 0)
		var d0: float = Util_dist(p.global_position, carneiro.global_position)
		await wait(1.0)
		check(is_instance_valid(carneiro) and Util_dist(p.global_position, carneiro.global_position) > d0 + 1.0, "o carneiro foge de quem chega perto")
		if is_instance_valid(carneiro):
			p.global_position = carneiro.global_position + Vector3(1.0, 0.5, 0)
			carneiro.take_hit(999.0, p)
		await wait(1.0)
		check(Game.total("la") == la0 + 2, "o carneiro deixa lã no chão e quem passa pega")
	else:
		check(false, "há carneiros na Terra do Sino")
	p.global_position = Vector3(0, 1, 6)
	await wait(0.1)
	# Névoa que Sobe
	check(main.raio_nevoa_no_dia(1) == main.NEVOA_INICIO and main.raio_nevoa_no_dia(30) == main.NEVOA_MIN, "raio da névoa fecha a cada noite até o mínimo")
	var raio0: float = main.raio_nevoa
	var rec_longe = null
	for r in get_tree().get_nodes_in_group("recursos"):
		if Util.flat_dist(r.global_position, Vector3.ZERO) > (main.OUTER_DIST + main.NINHO_DIST) * 0.5 + 30.0 and not r.engolido:
			rec_longe = r
			break
	var engolidas: Array = main.avancar_nevoa((main.OUTER_DIST + main.NINHO_DIST) * 0.5)
	check(engolidas.size() == 4 and rec_longe != null and rec_longe.engolido and not rec_longe.is_in_group("hittable"), "névoa engole os 4 ninhos e os recursos de lá (%s)" % ", ".join(engolidas))
	var vida_n: float = p.health
	p.global_position = Vector3(0, 1, main.raio_nevoa + 20.0)
	main._sufoco = 0.0
	main._sufocar(0.1)
	check(p.health < vida_n, "quem fica na névoa engolida perde vida")
	p.global_position = Vector3(0, 1, 6)
	p.health = p.max_health
	main.raio_nevoa = raio0
	main._ajustar_nevoa_visual()
	# fases e ponto fraco dos colossos
	main._spawn_boss("carapacu", 0)
	var cc = main.colossus
	await wait(0.1)
	cc.set_physics_process(false)
	cc.global_position = Vector3(0, 0.3, -30)
	cc.visual.rotation.y = 0.0
	cc.shell_hp = 0.0
	p.global_position = cc.global_position + Vector3(0, 0, -4)
	var hc: float = cc.health
	cc.take_hit(100.0, p)
	var dfrente: float = hc - cc.health
	p.global_position = cc.global_position + Vector3(0, 0, 4)
	hc = cc.health
	cc.take_hit(100.0, p)
	var dcostas: float = hc - cc.health
	check(dfrente > 0.0 and is_equal_approx(dcostas, dfrente * cc.MULT_PONTO_FRACO), "ponto fraco nas costas do colosso")
	cc.take_hit(cc.health - cc.max_health * 0.45, null)
	check(cc.fase == 2 and cc.shell_hp > 0.0 and cc.boss_status().contains("enfurecido"), "colosso se enfurece na fase 2 e junta nova concha")
	# elementos: toda arma tem um, a vantagem muda o dano e o tempo do dia troca o colosso (completo em elementos_teste)
	check(Game.WEAPONS.keys().all(func(w): return w == "maos" or main.Elementos.existe(main.Elementos.da_arma(w))), "toda arma tem um elemento")
	# ao lado da vida de todo chefe vai o rosto dele, também com a pele que cada tempo dá ao colosso
	var chefes: Array = main.BossScript.NAMES.keys() + main.MasmorraScript.CHEFES.keys() + load("res://scripts/bicho_fundo.gd").CHEFES.keys() + ["irma_calada", "bruto_elite", main.ExploracaoScript.ELITE_ACAMPAMENTO]
	var rostos: Array = chefes.map(func(k): return main.Elementos.icone_da_vida(k, main.Elementos.do_inimigo(k)))
	for k in main.Elementos.NOME_VARIANTE:
		rostos.append_array(main.Elementos.ORDEM.map(func(el): return main.Elementos.icone_da_vida(k, el, el)))
	var sem_rosto: Array = rostos.filter(func(r): return not String(r).begins_with("chefe_") or load("res://scripts/tema.gd").icone(r) == null)
	check(sem_rosto.is_empty(), "todo chefe tem o rosto ao lado da vida %s" % [sem_rosto])
	var lobo_el = main._make_enemy("lobo_gelo", Vector3(0, 0.3, -60))
	lobo_el.health = 1000.0
	lobo_el.take_hit(100.0, null, "fogo")
	var de_fogo: float = 1000.0 - lobo_el.health
	lobo_el.take_hit(100.0, null, "gelo")
	check(is_equal_approx(de_fogo, 140.0) and is_equal_approx(1000.0 - lobo_el.health - de_fogo, 75.0), "fogo bate mais e gelo menos no Lobo de Gelo")
	lobo_el.queue_free()
	var tempo_el: String = main.tempo.codigo()
	main.tempo.definir("chuva")
	main._spawn_boss("carapacu", 0)
	check(main.colossus.boss_name() == "Carapaçu de Água" and main.colossus.elemento == "agua", "na chuva sobe o Carapaçu de Água")
	main.colossus.queue_free()
	main.tempo.definir(tempo_el)
	main.colossus = null
	cc.queue_free()
	p.global_position = Vector3(0, 1, 6)
	await wait(0.1)
	# temporada: os cinco colossos (sino e jogador reforçados para o teste não perder no meio)
	main.bell.max_health = 1e7
	main.bell.health = 1e7
	p.max_health = 1e7
	# música do colosso: baixa com ele longe, sobe com ele perto do Sino (e os tambores entram)
	main._spawn_boss("carapacu", 0)
	var cm = main.colossus
	p.global_position = Vector3(0, 1, 6)
	var ps_m = main.paisagem_sonora
	var int_longe: float = ps_m.intensidade_alvo()
	cm.global_position = Vector3(0, main.altura(Vector3(0, 0, 32)), 32)
	var int_perto: float = ps_m.intensidade_alvo()
	await wait(2.5)
	check(int_longe < 0.35 and int_perto > 0.95 and Musica.intensidade > 0.9 and Musica.volume_alvo() > Musica.BASE_DB and Musica._tambores.playing, "a música do colosso sobe quando ele chega perto (%.2f longe, %.2f perto, tambores %s)" % [int_longe, int_perto, Musica._tambores.playing])
	main.colossus = null
	cm._remove()
	await wait(0.1)
	# o colosso não persegue ninguém: segue a rota e bate em quem estiver ao alcance sem parar
	main._spawn_boss("carapacu", 0)
	var cz = main.colossus
	main.colossus = null
	cz.speed = 6.0
	await wait(0.6)
	var de_z: Vector3 = cz.global_position
	p.global_position = cz.global_position + Vector3(1.5, 0.5, 0)
	var vida_z: float = p.health
	await wait(2.5)
	# o relevo muda a cada partida: numa encosta íngreme ele para até se soltar sozinho (_seguir_rota, em boss.gd)
	for k in 12:
		if Util.flat_dist(cz.global_position, de_z) > 4.0:
			break
		await wait(0.5)
	check(cz.target == cz.marco and Util.flat_dist(cz.global_position, de_z) > 4.0, "colosso segue a rota mesmo com o jogador do lado (andou %.1f m)" % Util.flat_dist(cz.global_position, de_z))
	# a 6 m/s ele passa pelo jogador em um segundo, às vezes entre um golpe e outro: quem continua do lado leva o próximo
	for k in 12:
		if p.health < vida_z:
			break
		p.global_position = cz.global_position + Vector3(1.5, 0.5, 0)
		await wait(0.5)
	check(p.health < vida_z, "colosso bate em quem fica no caminho")
	cz._remove()
	await wait(0.1)
	p.health = p.max_health
	# o minimapa não marca o colosso
	var src_mm := FileAccess.get_file_as_string("res://scripts/minimapa.gd")
	check(not src_mm.contains("colossus.global_position"), "minimapa não mostra onde está o colosso")
	# colosso sobe num ninho distante e vem pelas trilhas até o Sino-Brasa (testa os 4 ninhos)
	for ni in 4:
		main._spawn_boss("carapacu", ni)
		var cb = main.colossus
		check(main.faixa_desejada() == "colosso_carapacu", "tema do colosso")
		main.colossus = null
		check(Util.flat_dist(cb.global_position, Vector3.ZERO) > 150.0 and cb.rota.size() == 7, "colosso sobe no ninho %d" % ni)
		# aqui só o caminho importa: com a vida normal, as torres e os vigias às vezes o matavam na chegada
		cb.max_health = 1e7
		cb.health = 1e7
		cb.speed = 10.0
		cb.aggro_range = 0.0
		var passos := 0
		# máquina lenta (CI): a física anda menos que o relógio, então dá mais tempo (sai assim que chega)
		while not cb.rota.is_empty() and passos < 1200:
			await wait(0.25)
			passos += 1
		# o último ponto fica 4 m para dentro do muro, e ele conta como chegado a um braço de distância (4 m + folga)
		check(cb.rota.is_empty() and Util.flat_dist(cb.global_position, Vector3.ZERO) < main.MURO_RAIO + 1.5 and cb.quedas == 0, "colosso do ninho %d vem pelas trilhas até o portão (%d quedas, a %d m)" % [ni, cb.quedas, int(Util.flat_dist(cb.global_position, Vector3.ZERO))])
		cb._remove()
		await wait(0.1)
	main.ninho_atual = -1
	p.health = 1e7
	var xp_antes_fim: int = main.ProgressaoScript.xp_de(p.oficio)
	var badaladas_antes: int = main.paisagem_sonora.badaladas_tocadas
	for night in [4, 8, 10, 12, 16, 20]:
		var guard := 0
		while not (main.day == night and main.is_night) and guard < 80:
			main.phase_left = 0.01
			await wait(0.3)
			guard += 1
		await wait(0.6)
		if p.dead:
			p._respawn()
		p.health = p.max_health
		var b = main.colossus
		var kind: String = main.BOSS_NIGHTS[night]
		check(is_instance_valid(b) and b.kind == kind, "noite %d: %s aparece (dia %d, noite %s, colosso %s, estado %s, %d voltas)" % [night, kind, main.day, main.is_night, b.kind if is_instance_valid(b) else "nenhum", main.state, guard])
		if night == 4:
			check(main.paisagem_sonora.badaladas_tocadas > badaladas_antes, "o Sino-Brasa badala quando a noite chega")
		if not is_instance_valid(b):
			continue
		match kind:
			"carapacu":
				var hp_c: float = b.health
				b.take_hit(100.0, p)
				check(hp_c - b.health < 50.0, "concha do Carapaçu absorve dano")
			"mae_lodo":
				# (a Poça do Lodo, acampamento do Charco, também tem lodinhos: conta só os novos)
				var lod0 := _count_kind("lodinho")
				b.take_hit(b.max_health * 0.3, p, "neutro")
				# ela termina o golpe em curso, incha e solta as três bolhas: os Lodinhos nascem onde elas caem
				for _i in 50:
					await wait(0.2)
					if _count_kind("lodinho") - lod0 >= 3:
						break
				check(_count_kind("lodinho") - lod0 == 3, "Mãe-Lodo se divide")
				b.burn(5.0)
				b.take_hit(b.max_health * 0.3, p, "neutro")
				await wait(0.1)
				check(b.splits_done == 2 and _count_kind("lodinho") - lod0 <= 3, "fogo impede a divisão")
			"tecelao":
				var hp_tx: float = b.health
				b.take_hit(100.0, p)
				check(b.health == hp_tx and get_tree().get_nodes_in_group("anchors").size() == 3, "Tecelão protegido pelos fios-âncora")
				for an in get_tree().get_nodes_in_group("anchors"):
					an.take_hit(9999.0, p)
				await wait(0.1)
			"arauto":
				p.global_position = b.global_position + Vector3(0, 1, 6)
				await wait(0.1)
				b._toll()
				check(p.confused_left > 0.0, "sino desafinado confunde")
				p.global_position = Vector3(0, 1, 4.5)
				await wait(0.2)
				# um menu aberto ou outra coisa perto do sino pode pegar o E antes dele
				if main.menu.is_open:
					main.menu.close()
					await wait(0.3)
				# (pode haver mais de uma: armas caídas dos colossos anteriores, vigias e moradores passando)
				for i_a in 12:
					var outro_a = main._nearest_station(p)
					if outro_a == null or outro_a == main.bell:
						break
					outro_a.global_position += Vector3(40, 0, 40)
				var perto_a = main._nearest_station(p)
				main.interact(p)
				check(b.tuned_left > 0.0, "afinar no Sino-Brasa (E pega %s, jogador em %s)" % [perto_a, p.global_position])
			"eco":
				var yaw_e: float = b.visual.rotation.y
				var frente_e := Vector3(-sin(yaw_e), 0, -cos(yaw_e))
				b.luta.comecar("rugido", p, false)
				check(b.eco_carga_left > 0.0 and b.luta.golpe == "rugido", "Eco-de-Pedra carrega o Rugido-Eco")
				p.global_position = b.global_position - frente_e * 4.0 + Vector3(0, 1, 0)
				b.take_hit(20.0, p)
				check(b.eco_carga_left <= 0.0 and b.luta.golpe == "" and b.exposto_left > 0.0 and b.stun_left > 0.0, "golpe nas costas interrompe o Rugido-Eco")
				var hp_e2: float = b.health
				p.global_position = b.global_position + frente_e * 4.0 + Vector3(0, 1, 0)
				b.take_hit(20.0, p, "neutro")  # sem fraqueza nem resistência de elemento no meio da conta
				check(hp_e2 - b.health >= 39.0, "Eco-de-Pedra exposto leva dano em dobro (%d)" % int(hp_e2 - b.health))
				p.global_position = Vector3(0, 1, 4.5)
			"silencio":
				var hp_s: float = b.health
				b.take_hit(100.0, p)
				check(b.health == hp_s, "Silêncio imune antes do sino")
				await _tocar_sino(p, 4)
				check(b.shield == 0, "quatro toques rompem o Silêncio")
				check(b.boss_info().get("fases") == 3 and b.fase == 1, "Silêncio luta em três atos (ato 1)")
				# ato 2: os Sinos Mudos
				b.take_hit(b.health - b.max_health * 0.6, null)
				await wait(0.1)
				var mudos := get_tree().get_nodes_in_group("anchors").filter(func(an): return an.tipo == "mudo")
				check(b.fase == 2 and mudos.size() == 3, "ato 2: três Sinos Mudos (fase %d, %d sinos)" % [b.fase, mudos.size()])
				var hp_m: float = b.health
				b.take_hit(100.0, null)
				check(hp_m - b.health <= 25.0, "Sinos Mudos protegem o Silêncio (%d de dano)" % int(hp_m - b.health))
				for an in mudos:
					an.take_hit(9999.0, p)
				await wait(0.1)
				var hp_m2: float = b.health
				b.take_hit(100.0, null)
				check(hp_m2 - b.health >= 90.0, "sem os Sinos Mudos o dano volta (%d)" % int(hp_m2 - b.health))
				# ato 3: a Última Badalada
				b.take_hit(b.health - b.max_health * 0.25, null)
				await wait(0.1)
				check(b.fase == 3 and b.shield == 2 and b.enfurecido(), "ato 3: Silêncio enfurece e o véu volta (fase %d, %d toques)" % [b.fase, b.shield])
				await _tocar_sino(p, 2)
				check(b.shield == 0, "mais dois toques rompem o véu do ato 3")
		b.take_hit(999999.0, p)
		await wait(0.3)
		if kind != "silencio":
			check(main.votacao.ativa(), "%s caiu: votação de bênção abre" % kind)
		if main.votacao.ativa():
			main.votacao.votar(1, 0)
			main.menu.close()
			main.menu.close()
		if kind != "silencio" and main.arma_do_chefe(kind) != "":
			var drops := get_tree().get_nodes_in_group("armas_caidas").filter(func(dd): return dd.arma == main.arma_do_chefe(kind))
			var arma_ch: String = main.arma_do_chefe(kind)
			check(drops.is_empty() and Game.unlocks.has("arma:" + arma_ch) and (arma_ch in [p.weapon_id, p.arma_b] or not p.cabe_arma(arma_ch)),
					"%s entrega a arma lendária sem deixar nada no chão (na mão %s, nas costas %s)" % [kind, p.weapon_id, p.arma_b])
	check(Game.fragments == 4, "4 fragmentos do sino")
	check(main.bencaos.size() >= 5, "uma bênção por colosso (%d)" % main.bencaos.size())
	check(Game.unlocks.has("carapaca") and Game.unlocks.has("resina") and Game.unlocks.has("gancho"), "recompensas dos colossos")
	check(main.state == "won", "calar o Silêncio vence a temporada (estado: %s)" % main.state)
	check(main.ProgressaoScript.xp_de(p.oficio) > xp_antes_fim + 300 and not Save.has_season(), "vitória dá XP ao personagem e apaga o salvamento")

	# Modo Sem Fim
	await wait(0.1)
	check(main.menu.is_open and main.menu.title_label.text == "Vitória!", "vitória oferece o Modo Sem Fim")
	main.menu.close()
	main.continuar_sem_fim()
	check(main.sem_fim and main.state == "playing" and main.day == 21, "seguir no Modo Sem Fim (dia 21)")
	check(main.texto_dia().contains("Sem Fim"), "topo da tela mostra o Modo Sem Fim")
	check(main.chefe_da_noite(21) == "" and main.chefe_da_noite(23) == "carapacu" and main.chefe_da_noite(26) == "tecelao" and main.chefe_da_noite(29) == "eco" and main.chefe_da_noite(38) == "carapacu", "colossos em rodízio a cada 3 noites")
	var en_sf = main._make_enemy("enfumado", Vector3(0, 0.3, 30))
	var en_base: float = en_sf.max_health / main.escala_sem_fim()
	main.day = 25
	var en_sf2 = main._make_enemy("enfumado", Vector3(0, 0.3, 31))
	check(en_sf2.max_health > en_sf.max_health and is_equal_approx(en_sf2.max_health, en_base * (1.0 + main.SEM_FIM_VIDA * 5)), "inimigos ficam mais fortes a cada noite")
	en_sf.queue_free()
	en_sf2.queue_free()
	main.day = 22
	main.phase_left = 0.01
	await wait(0.5)
	check(main.is_night and main.colossus == null, "noite 22 sem colosso")
	# ao amanhecer, quem ataca a vila continua até cair, e ninguém novo chega
	for e_am in main.atacantes():
		e_am._remove()
	var sobra: Array = []
	for i_am in 3:
		sobra.append(main._make_enemy("enfumado", Vector3(40.0 + i_am * 2.0, 0.3, 40.0)))
	main._start_day()
	main.menu.close()
	check(main.spawn_queue == 0 and main.levas.is_empty() and main.ataque_de_dia == 3 and main.atacantes().size() == 3 and sobra.all(func(e): return e in main.atacantes()), "de dia o ataque da noite continua, sem ninguém novo (%d)" % main.ataque_de_dia)
	check(main.vila_sob_ataque() and main._objetivo_da_vez()[0] == "Defenda a vila" and main.faixa_desejada() == "noite", "objetivo e música do ataque de dia")
	var salvo_am = Save.load_season()
	check(salvo_am is Dictionary and salvo_am["inimigos"].size() == 3 and salvo_am["portoes_vida"].size() == 4, "o salvamento do amanhecer guarda quem ainda ataca e a vida dos portões")
	for e_am in sobra:
		e_am.take_hit(99999.0, null)
	# a contagem é de meio em meio segundo do jogo, que sem tela anda mais devagar que o relógio
	for _i in 30:
		await wait(0.1)
		if not main.vila_sob_ataque():
			break
	check(not main.vila_sob_ataque() and main.faixa_desejada() == "dia", "o ataque acaba quando o último cai")
	main._start_night()
	await wait(0.1)
	check(main.day == 23 and main.is_night and is_instance_valid(main.colossus) and main.colossus.kind == "carapacu", "noite 23 traz um colosso do rodízio")
	# salvar no meio da noite e continuar de onde parou
	# a Caravana do Sal parada, para a emboscada dela não somar Enfumados no meio da contagem
	main.caravana.parar()
	main._make_enemy("enfumado", Vector3(5, 0.3, 40))
	p.global_position = Vector3(7, 1, 9)
	main.phase_left = 42.0
	var vida_meio: float = main.colossus.health * 0.6
	main.colossus.health = vida_meio
	var n_meio: int = main.atacantes().size()
	check(main._salvar_meio_se_der(), "salva no meio da noite")
	var meio = Save.load_season()
	check(meio is Dictionary and bool(meio.get("meio", false)) and meio["inimigos"].size() == n_meio and not meio["colosso"].is_empty(), "salvamento do meio guarda inimigos e colosso")
	# sem novas levas nem fila enquanto troca (senão um Enfumado novo entra na contagem)
	main.spawn_queue = 0
	main.levas = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_guard:
			e.queue_free()
	main.colossus = null
	await wait(0.1)
	p.global_position = Vector3(0, 1, 0)
	main.phase_left = 10.0
	main.is_night = false
	main._aplicar_meio(meio)
	main._voltar_atacantes(meio["inimigos"])
	check(main.is_night and absf(main.phase_left - 42.0) < 0.5 and Util_dist(p.global_position, Vector3(7, 0, 9)) < 0.5, "continuar volta à mesma hora da noite e ao mesmo lugar")
	check(is_instance_valid(main.colossus) and main.colossus.kind == "carapacu" and absf(main.colossus.health - vida_meio) < 1.0, "colosso volta com a vida que tinha")
	check(main.atacantes().size() == n_meio, "Enfumados vivos voltam (%d → %d)" % [n_meio, main.atacantes().size()])
	check(var_to_str(main.missoes.foto()) == String(meio["missao"]), "pedido do dia volta igual (com posições)")
	# salvamento de quando a noite tinha 90 s e o dia 240 s: continua na mesma altura da noite ou do dia
	var velho: Dictionary = meio.duplicate(true)
	velho.erase("dura")
	velho["colosso"] = {}
	velho["fase"] = 45.0
	velho["levas"] = [[34.2, 7, true]]
	main._aplicar_meio(velho)
	check(is_equal_approx(main.phase_left, main.NIGHT_LENGTH * 0.5) and is_equal_approx(float(main.levas[0][0]), main.NIGHT_LENGTH * 0.38) and int(main.levas[0][1]) == 7 and bool(main.levas[0][2]), "noite salva com a duração antiga continua na metade, com a leva que faltava")
	main.levas = []
	velho["noite"] = false
	velho["fase"] = 60.0
	main._aplicar_meio(velho)
	check(is_equal_approx(main.phase_left, main.duracao_dia() * 0.25), "dia salvo com a duração antiga continua na mesma hora")
	main.is_night = true
	main.phase_left = 42.0
	# minimapa com névoa de guerra
	var mm = main.hud.minimapa
	var nevoa_salva: String = mm.salvar_nevoa()
	mm.explorado = PackedByteArray()
	check(mm.visto(Vector3.ZERO) and not mm.visto(Vector3(200, 0, 0)) and mm.fracao_explorada() < 0.1, "névoa de guerra: só a vila começa conhecida")
	var p_antes: Vector3 = p.global_position
	p.global_position = Vector3(0, 1, -120)
	mm._revelar_grupo()
	p.global_position = p_antes
	check(mm.visto(Vector3(10, 0, -125)) and not mm.visto(Vector3(0, 0, -170)), "andar revela o mapa em volta")
	mm.revelar(Vector3(200, 0, 0), 34.0)
	var nevoa_t: String = mm.salvar_nevoa()
	mm.explorado = PackedByteArray()
	mm.revelar(Vector3(-200, 0, 0), 34.0)
	mm.carregar_nevoa(nevoa_t, true)
	check(mm.visto(Vector3(200, 0, 0)) and mm.visto(Vector3(-200, 0, 0)) and mm.visto(Vector3(0, 0, -120)), "coop junta o mapa explorado do grupo")
	mm.carregar_nevoa(nevoa_t)
	check(not mm.visto(Vector3(-200, 0, 0)) and mm.visto(Vector3(200, 0, 0)), "carregar a temporada traz o mapa explorado")
	Save.save_season(main)
	var salvo_n = Save.load_season()
	check(salvo_n is Dictionary and String(salvo_n.get("explorado", "")) == mm.salvar_nevoa(), "salvamento guarda o mapa explorado")
	mm.carregar_nevoa(nevoa_salva)
	for n in mm.ICONES:
		check(mm.textura(n) != null, "ícone do minimapa: %s" % n)
	mm.mudar_vista(1)
	check(mm.inteiro() and mm.escala() < 0.2, "M mostra o mapa inteiro")
	# mapa pintado: medalhas por tipo, desenho de cada marco, nada em cima de nada e os nomes das terras dentro do disco
	for tipo_m in mm.TIPOS:
		check(mm.textura("medalha_" + tipo_m) != null, "medalha do mapa: %s" % tipo_m)
	for bio_m in main.marcos.MARCOS:
		check(mm.textura("marco_" + String(bio_m)) != null, "desenho do marco no mapa: %s" % bio_m)
	check(not main.relevo.cache_costa.is_empty(), "o mapa sabe onde fica a costa")
	mm.explorado.fill(1)
	for volta_m in 4:
		mm._raio = mm._raio_alvo()
		mm._topo.queue_redraw()
		await get_tree().process_frame
	var tapadas := 0
	for i in mm._lista.size():
		for j in range(i + 1, mm._lista.size()):
			var f1: Dictionary = mm._lista[i]
			var f2: Dictionary = mm._lista[j]
			if (f1["q"] as Vector2).distance_to(f2["q"]) < (float(f1["lado"]) + float(f2["lado"])) * 0.5 * 0.45:
				tapadas += 1
	check(mm._lista.size() > 30 and tapadas <= 3, "mapa inteiro: %d ícones, %d tapados por outro" % [mm._lista.size(), tapadas])
	var nomes_fora: Array = mm._nomes_em.filter(func(q): return q.distance_to(Vector2.ONE * mm.TAMANHO / 2.0) > mm.TAMANHO / 2.0)
	check(mm._nomes_em.size() == main.regioes.size() and nomes_fora.is_empty(), "nomes das terras no mapa inteiro, dentro do disco")
	mm.carregar_nevoa(nevoa_salva)
	mm.mudar_vista(0)
	# avisos nas construções: seta com material para melhorar, martelo com obra estragada
	var av = main.avisos_obras
	var aviso_de := func(no) -> Dictionary:
		av.atualizar()
		for it_av in av.lista:
			if it_av["no"] == no:
				return it_av
		return {}
	var est_av: Dictionary = Game.stock.duplicate()
	var moch_av: Dictionary = Game.mochila(null).duplicate()
	var g_av = get_tree().get_nodes_in_group("portoes")[0]
	var nivel_av: int = g_av.level
	var vida_av: float = g_av.health
	g_av.level = 1
	Game.mochila(null).clear()
	for k in Game.stock:
		Game.stock[k] = 0
	g_av.health = g_av.max_health
	check(aviso_de.call(g_av).is_empty(), "sem material e inteiro: portão sem aviso")
	g_av.health = g_av.max_health * 0.5
	var av1: Dictionary = aviso_de.call(g_av)
	check(av1.get("conserto", false) and not av1["pode"] and not av1["melhoria"], "portão ferido sem material: martelo apagado")
	for k in Game.stock:
		Game.stock[k] = 999
	av1 = aviso_de.call(g_av)
	check(av1.get("conserto", false) and av1["pode"] and av1["melhoria"], "com material: martelo aceso e seta de melhoria")
	g_av.health = vida_av
	g_av.level = nivel_av
	Game.mochila(null).merge(moch_av, true)
	Game.stock.assign(est_av)
	# modo foto
	main.menu.close()
	check(main.modo_foto.pode_abrir(), "modo foto pode abrir no meio da partida")
	main.modo_foto.abrir()
	check(main.modo_foto.ativo and main.camera_foto and not main.hud.visible and get_tree().paused == Rede.solo(), "modo foto: HUD some e o mundo congela no solo")
	var cam_f0: Vector3 = main.camera.global_position
	main.modo_foto.giro += 1.2
	main.modo_foto.posicionar()
	check(main.camera.global_position.distance_to(cam_f0) > 2.0 and absf(main.camera.global_position.distance_to(p.global_position + Vector3(0, 1, 0)) - main.modo_foto.dist) < 0.1, "câmera do modo foto gira em volta do personagem")
	var sat_f0: float = main.env.adjustment_saturation
	main.modo_foto.trocar_filtro()
	main.modo_foto.trocar_filtro()
	check(main.modo_foto.filtro == 2 and main.env.adjustment_saturation == 0.0 and main.env.adjustment_color_correction != null, "filtro sépia")
	var ev_f := InputEventKey.new()
	ev_f.physical_keycode = KEY_U
	ev_f.pressed = true
	Input.parse_input_event(ev_f)
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.modo_foto.esconder and not p.visual.visible, "esconder o personagem para a foto")
	var ev_sair := InputEventAction.new()
	ev_sair.action = "modo_foto"
	ev_sair.pressed = true
	Input.parse_input_event(ev_sair)
	await get_tree().process_frame
	await get_tree().process_frame
	check(not main.modo_foto.ativo and not main.camera_foto and main.hud.visible and not get_tree().paused and p.visual.visible and absf(main.env.adjustment_saturation - sat_f0) < 0.02 and not main.menu.is_open, "sair do modo foto devolve tudo (e não abre outro menu) %s" % str([main.modo_foto.ativo, main.camera_foto, main.hud.visible, get_tree().paused, p.visual.visible, main.env.adjustment_saturation, main.menu.is_open]))
	main.modo_foto.abrir()
	await main.modo_foto.tirar_foto()
	check(DisplayServer.get_name() == "headless" or FileAccess.file_exists(main.modo_foto.ultima), "modo foto salva a imagem")
	main.modo_foto.fechar()
	# cenas: a badalada que abre a partida e o final
	check(not main.cenas.deve_tocar(), "cenas pulam sozinhas nas cenas de teste")
	main.cenas.forcar = true
	var fim_cena := [false]
	var dia_antes: float = main.phase_left
	main.cenas.tocar("badalada", func(): fim_cena[0] = true)
	check(main.cenas.ativo and main.camera_cena and not main.hud.visible and not get_viewport().disable_3d, "a badalada leva a câmera para o sino, sem HUD")
	await wait(0.6)
	check(main.camera.global_position.distance_to(main.bell.global_position + Vector3(0, 3.7, 0)) < 12.0 and not fim_cena[0], "a câmera olha o sino de perto")
	check(main.phase_left >= dia_antes, "a badalada não gasta o tempo de ninguém")
	var ev_pular := InputEventAction.new()
	ev_pular.action = "pause"
	ev_pular.pressed = true
	Input.parse_input_event(ev_pular)
	await wait(0.2)
	check(not main.cenas.ativo and not main.camera_cena and main.hud.visible and fim_cena[0] and not main.menu.is_open, "Esc pula a cena sem abrir a pausa")
	check(main.cenas._sino_tocou, "o sino toca mesmo se a cena for pulada")
	main.cenas.tocar("final")
	check(main.cenas._tomadas.size() == 3 and main.cenas._legenda.text.contains("Silêncio"), "cena final")
	await wait(1.0)
	main.cenas.pular()
	main.cenas.forcar = false
	var mem_sf: int = main.ProgressaoScript.xp_de(p.oficio)
	var col_sf = main.colossus
	main.bencaos.pop_back()  # sobra sempre uma bênção: a votação da queda dele não pode abrir com o Sino já no chão
	col_sf.health = 0.0
	main._on_enemy_died(col_sf)
	check(main.sem_fim_chefes == 1 and main.state == "playing", "colosso do Sem Fim cai e a noite segue")
	main.menu.close()
	main._on_bell_destroyed()
	check(main.state == "lost" and int(Save.account.get("recorde_sem_fim", 0)) == 22 and main.ProgressaoScript.xp_de(p.oficio) > mem_sf, "fim do Sem Fim guarda o recorde e dá XP")
	# acabada a temporada, a pausa traz a tela do fim (é nela que se joga de novo ou se vai ao lobby), e o Enter é dela
	await wait(0.2)
	check(not main.votacao.ativa() and not main.menu.is_open, "Sino e colosso caem juntos: a votação de bênção não cobre o fim da temporada")
	for i in 3:  # a tecla que fechou um menu não abre outro nos dois quadros seguintes (menu.just_closed), e aqui um quadro pode ser longo
		await get_tree().process_frame
	Input.parse_input_event(ev_pular)
	await wait(0.2)
	check(tela_fim.aberta and tela_fim.botoes.get_children().any(func(b): return b.text == "Voltar ao lobby"), "com a temporada acabada, Esc traz a tela do fim")
	Input.action_press("restart")
	await wait(0.2)
	Input.action_release("restart")
	check(is_inside_tree() and main.is_inside_tree() and tela_fim.aberta and Game.partida.is_empty(), "Enter na tela do fim não começa outra partida por trás dela")
	check(main._objetivo_da_vez()[0] == "Fim da temporada" and main.hud.objetivo_titulo.text == "Fim da temporada", "o painel diz que a temporada acabou")
	tela_fim.fechar()

	# menu de teste do desenvolvedor (F1)
	main.state = "playing"
	var td = main.teste_dev
	check(td.liberado(), "menu de teste liberado na build de depuração")
	td.abrir()
	check(main.menu.is_open and main.menu.title_label.text.contains("Menu de teste"), "F1 abre o menu de teste")
	main.menu.close()
	td.alvo = 8
	td._ir_para_noite()
	check(main.day == 8 and main.is_night and is_instance_valid(main.colossus) and main.colossus.kind == "tecelao", "pular para a noite 8 traz o Tecelão")
	var frag_td: int = Game.fragments + main.sem_fim_chefes
	td._derrotar_colosso()
	await wait(0.1)
	check(Game.fragments + main.sem_fim_chefes == frag_td + 1 and not (is_instance_valid(main.colossus) and main.colossus.health > 0.0), "derrotar o colosso pelo menu dá a recompensa")
	main.menu.close()
	td._pular_fase()
	main.menu.close()
	check(not main.is_night and main.day == 9, "pular a noite leva ao dia seguinte")
	td._chamar("carapacu")
	check(main.is_night and is_instance_valid(main.colossus) and main.colossus.kind == "carapacu", "chamar colosso de dia já faz anoitecer")
	td._enfurecer_colosso()
	check(main.colossus.fase == 2, "enfurecer pelo menu leva o colosso à segunda fase")
	td._limpar_noite()
	check(not is_instance_valid(main.colossus) or main.colossus.is_queued_for_deletion(), "limpar a noite tira o colosso")
	var mad_td := Game.total("madeira")
	td._materiais()
	main.menu.close()
	check(Game.total("madeira") == mad_td + 200 and Game.total("escama") >= 20, "menu de teste dá material")
	td._liberar_oficinas()
	main.menu.close()
	check(main.oficinas["ivo"] == 3 and main.oficinas["nena"] == 3 and Game.unlocks.get("carapaca", false), "menu de teste libera forja e curtume")
	td._pegar_arma("lamina_sino" if Game.WEAPONS.has("lamina_sino") else Game.WEAPONS.keys()[-1])
	check(p.weapon_id == "lamina_sino" and p.arma_b == p.arma_da_classe(), "menu de teste põe a arma na mão, e a da classe continua com ele")
	# o jogador pode estar caído de um teste anterior (o colosso derrotado bate antes de cair)
	if p.dead:
		p._respawn()
	p.health = p.max_health
	td.imortal = true
	p.take_damage(9999.0)
	await get_tree().process_frame
	check(not p.dead and p.health > 0.0, "imortal não deixa cair")
	td.imortal = false
	if p.dead:
		p._respawn()
	td._mudar_vel()
	main.menu.close()
	check(Engine.time_scale == 2.0, "acelerar o tempo")
	td._vel = 3
	td._mudar_vel()
	main.menu.close()
	check(Engine.time_scale == 1.0, "tempo volta ao normal")
	td._ir(Vector3(0, 0, -120))
	check(Util_dist(p.global_position, Vector3(0, 0, -120)) < 0.5, "teleportar")
	var nevoa_td: float = main.raio_nevoa
	main.raio_nevoa = main.MAPA_RAIO
	td._ruina_andante()
	check(main.ruina_andante.ativa and Util.flat_dist(p.global_position, main.ruina_andante.global_position) < 8.0 and not main.is_night, "menu de teste chama a Ruína Andante e leva você até ela")
	main.ruina_andante.partir(false)
	main.raio_nevoa = nevoa_td
	td._ir(Vector3(0, 0, 6))
	td._revelar_mapa()
	main.menu.close()
	check(main.hud.minimapa.fracao_explorada() > 0.99, "revelar o mapa inteiro")

	# monstros novos, colosso novo e a Chuva de Brasas
	td.imortal = true
	td._limpar_noite()
	main.is_night = true
	main.phase_left = 80.0
	var asa = main._make_enemy("asa", Vector3(0, 2.0, -34.0))
	await wait(0.1)
	asa.target = main.bell
	asa.retarget_cd = 99.0
	asa.max_health = 99999.0
	asa.health = 99999.0
	p.global_position = Vector3(30, 1, 30)
	for k_asa0 in 18:
		await wait(0.25)
		if is_instance_valid(asa):
			asa.target = main.bell
			asa.retarget_cd = 99.0
	# máquina lenta (CI): espera mais um pouco se ainda não passou da muralha
	for k_asa in 40:
		if not is_instance_valid(asa) or Util_dist(asa.global_position, Vector3.ZERO) < main.MURO_RAIO - 2.0:
			break
		# uma flecha de torre ou de vigia faz a Asa ir atrás de quem atirou (CI do PR 102): o teste é do voo até o Sino
		asa.target = main.bell
		asa.retarget_cd = 99.0
		await wait(0.25)
	var asa_pos: Vector3 = asa.global_position if is_instance_valid(asa) else Vector3(999, 0, 0)
	check(Util_dist(asa_pos, Vector3.ZERO) < main.MURO_RAIO - 2.0 and asa_pos.y > 1.2, "Asa-Fuligem voa por cima da muralha até o Sino (a %d m, altura %.1f)" % [int(Util_dist(asa_pos, Vector3.ZERO)), asa_pos.y])
	if is_instance_valid(asa):
		asa.take_hit(999.0, null)
	p.global_position = Vector3(22, 1, 60)
	p.facing = Vector3(0, 0, 1)
	var vul = main._make_enemy("vulto", Vector3(22, 0.5, 70))
	await wait(0.1)
	vul.target = p
	vul.retarget_cd = 99.0
	vul.piscar_cd = 0.0
	await wait(0.2)
	var vul_pos: Vector3 = vul.global_position if is_instance_valid(vul) else Vector3(999, 0, 0)
	check(Util_dist(vul_pos, p.global_position - p.facing * 1.9) < 1.5, "Vulto some e reaparece atrás do jogador")
	if is_instance_valid(vul):
		vul.take_hit(999.0, null)
	check(main.chefe_da_noite(10) == "eco" and main.BOSS_REWARDS.has("eco") and main.bestiario.PAGINAS.any(func(pg): return pg[0] == "eco") and main.mascotes.MASCOTES.has("eco"), "Eco-de-Pedra na noite 10, com recompensa, bestiário e mascote")
	check(ResourceLoader.exists("res://assets/musica/colosso_eco.ogg"), "tema do Eco-de-Pedra")
	var frag_e: int = Game.fragments
	var sf_e: int = main.sem_fim_chefes
	var sem_fim_e: bool = main.sem_fim
	main.sem_fim = false
	main._spawn_boss("eco", -1, "")  # o de sempre: no tempo ruim ele troca o pedregulho pelos ataques do elemento
	await wait(0.1)
	var b_e = main.colossus
	p.global_position = b_e.global_position + Vector3(0, 1, 12)
	# só o arremesso liberado: se ele já começou outro golpe, termina antes
	for n_e in b_e.luta.kit:
		b_e.luta.cds[n_e] = 0.0 if n_e == "pedregulho" else 99.0
	for k in 60:
		await wait(0.05)
		if b_e.luta.golpe == "pedregulho":
			break
	check(b_e.luta.golpe == "pedregulho", "Eco-de-Pedra arranca o pedregulho para quem está longe (golpe %.1f, tonto %.1f, jogador caído %s)" % [b_e.windup_left, b_e.stun_left, p.dead])
	b_e.health = 0.0
	main._on_enemy_died(b_e)
	check(Game.fragments == frag_e and Game.unlocks.get("pedra_eco", false), "Eco-de-Pedra não dá fragmento, dá a Pedra-Eco")
	await wait(0.1)
	if main.votacao.ativa():
		main.votacao.votar(1, 0)
	main.menu.close()
	main.menu.close()
	main.sem_fim = sem_fim_e
	main.sem_fim_chefes = sf_e
	if is_instance_valid(b_e):
		b_e.queue_free()
	main.colossus = null
	main.hud.set_boss("")
	# Chuva de Brasas
	var chance_raro := 0
	for i in 400:
		main.day = 6
		main._ultimo_evento = ""
		main._sortear_evento("noite")
		if main.evento == "chuva_brasa":
			chance_raro += 1
	check(chance_raro > 8 and chance_raro < 60, "Chuva de Brasas é rara (%d em 400 noites)" % chance_raro)
	main.definir_evento("chuva_brasa")
	main.is_night = true
	p.global_position = Vector3(0, 1, 8)
	var br_c := Game.total("brasa")
	var hp_c := 0
	main.impactos._chuva_t = 0.0
	await wait(2.4)
	check(main.impactos.estrelas > 0, "estrelas de brasa caem na Chuva de Brasas")
	main.definir_evento("")
	main.impactos.cristais.clear()
	p.global_position = Vector3(7, 1, 8)
	main.impactos.cair(Vector3(0, 0, 8), 3.0, 0.3, "estrela", 10.0, 50.0)
	await wait(0.5)
	check(not main.impactos.cristais.is_empty(), "a estrela deixa um cristal de brasa %s" % str([main.state, get_tree().paused, main.menu.is_open, main.votacao.ativa(), main.impactos._caindo]))
	var cid = main.impactos.cristais.keys()[0]
	p.global_position = main.impactos.cristais[cid]["pos"] + Vector3(0, 1, 0)
	await wait(0.2)
	check(Game.total("brasa") > br_c and not main.impactos.cristais.has(cid), "passar no cristal dá brasa")
	main.definir_evento("")
	td.imortal = false

	# --- níveis visíveis no sino e no portão
	var sino = main.bell
	var nv_sino: int = sino.level
	sino.level = 3
	sino.mostrar_nivel()
	check(String(sino.modelo.get_meta("arquivo", "")) == "vil_sino_n3", "o sino nível 3 usa o modelo do nível 3")
	sino.level = 1
	sino.mostrar_nivel()
	await wait(0.05)
	check(String(sino.modelo.get_meta("arquivo", "")) == "vil_sino_n1", "o sino volta ao modelo do nível 1")
	sino.level = nv_sino
	sino.mostrar_nivel()
	var um_portao = main.get_tree().get_nodes_in_group("portoes")[0]
	um_portao.set_level(1, true)
	await wait(0.05)
	# vila no estilo da arte: casas em volta da praça, sem cobrir ninguém (mercadores de volta às bancas)
	main.defesa.recolher()
	var va = main.vila_arte
	var n_casas := 0
	var casa_em_cima := false
	for cv in va.casas:
		if cv["tipo"] != "banca":
			n_casas += 1
		for st in [main.forge, main.altar, main.ivo, main.nena, main.ilda, main.pipa, main.quadro, main.missoes.quadro, main.pesca.fogueira]:
			if Util.flat_dist(cv["pos"], st.global_position) < 3.0:
				casa_em_cima = true
	check(n_casas >= 5, "a vila tem casas em volta da praça (%d)" % n_casas)
	check(not casa_em_cima, "nenhuma casa da vila fica em cima de uma estação ou NPC")
	check(main.bell.hit_radius >= main.bell.PATAMAR_RAIO - 0.2, "o sino no patamar ainda se alcança do chão")
	# a base do sino (Tripo) dá para subir: anda em direção ao sino e chega no alto da base
	var subiu := false
	for lado_b in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		p.global_position = main.bell.global_position + lado_b * 6.5 + Vector3(0, 0.3, 0)
		p.velocity = Vector3.ZERO
		await wait(0.2)
		var acao_b := "move_down" if lado_b.z < 0 else "move_up" if lado_b.z > 0 else ("move_left" if lado_b.x > 0 else "move_right")
		Input.action_press(acao_b)
		await wait(2.5)
		Input.action_release(acao_b)
		if p.global_position.y > main.bell.global_position.y + main.bell.BASE_ALTURA * 0.7 and Util_dist(p.global_position, main.bell.global_position) < 3.4:
			subiu = true
			break
	check(subiu, "personagem sobe na base do sino e chega perto dele (y %.2f, a %.1f m)" % [p.global_position.y, Util_dist(p.global_position, main.bell.global_position)])
	var filhos_n1: int = um_portao.visual.get_child_count()
	um_portao.set_level(3, true)
	await wait(0.05)
	check(um_portao.visual.get_child_count() > filhos_n1, "o portão nível 3 tem mais peças que o nível 1")
	um_portao.set_level(main.muralha_nivel, true)
	check(main.casas.MODELOS.has("casa_dupla"), "a Casa Dupla aparece na Prancheta de Obras")
	check(main.BIOMAS["canion"]["grandes"].has(main.ROCHA_BIOMA["canion"]) and main.BIOMAS["pedreira"]["grandes"].has(main.ROCHA), "as rochas de penhasco estão no cânion (agulha) e na pedreira")

	await _testes_vila_defesa(p)

	print("")
	if failures.is_empty():
		print("SMOKE OK")
		get_tree().quit(0)
	else:
		print("SMOKE FALHOU: ", ", ".join(failures))
		get_tree().quit(1)


func Util_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Mochila, Baú da Vila, portões que abrem e fecham, melhoria com V de cada um, NPCs que caem e levantam,
## dano do colosso nas estruturas e retorno de emergência.
func _testes_vila_defesa(p) -> void:
	main.state = "playing"
	main.preparo = false
	main.menu.close()
	var moch: Dictionary = Game.mochila(p)
	moch.clear()
	# mochila e baú
	var est_mad := int(Game.stock.get("madeira", 0))
	Game.coletar(p, "madeira", 10)
	check(int(moch.get("madeira", 0)) == 10 and int(Game.stock.get("madeira", 0)) == est_mad, "colher vai para a mochila, não para o baú")
	check(Game.guardar(p, "madeira", 4) == 4 and int(moch["madeira"]) == 6 and int(Game.stock["madeira"]) == est_mad + 4, "guardar no Baú da Vila")
	check(Game.retirar(p, "madeira", 2) == 2 and int(moch["madeira"]) == 8, "pegar do Baú da Vila")
	Game.stock["pedra"] = 5
	moch["pedra"] = 3
	check(Game.pay_cost({"madeira": 10, "pedra": 4}, p) and not moch.has("madeira") and not moch.has("pedra") and int(Game.stock["madeira"]) == est_mad + 2 - 2 + 0 and int(Game.stock["pedra"]) == 4, "construir gasta da mochila e o que falta sai do baú")
	moch.clear()
	var i_k := 0
	for k in Game.NOMES_ESTOQUE.keys() + ["madeira", "pedra", "sal", "brasa", "peixe"]:
		if i_k >= Game.MOCHILA_ESPACOS:
			break
		if not moch.has(k):
			moch[k] = 1
			i_k += 1
	var drops_antes: int = main.drops.drops.size()
	check(Game.coletar(p, "enguia", 3) == 0 and main.drops.drops.size() > drops_antes, "mochila cheia: o que não cabe fica no chão")
	moch.clear()
	moch["madeira"] = Game.MOCHILA_PILHA
	check(Game.cabe(p, "madeira") == 0, "cada quadradinho guarda até %d" % Game.MOCHILA_PILHA)
	moch.clear()
	main.abrir_inventario()
	check(main.inventario.aberto and main.inventario.grade_mochila.get_child_count() == Game.MOCHILA_ESPACOS, "inventário (I) com os quadradinhos da mochila")
	main.fechar_telas()
	await wait(0.1)
	p.global_position = main.bau_vila.global_position + Vector3(0, 0.4, 1.6)
	await interagir(p, main.bau_vila)
	check(main.inventario.aberto and main.inventario.modo == "bau" and main.inventario.grade_bau.get_child_count() == Game.BAU_ESPACOS, "E no Baú da Vila abre os quadradinhos do baú")
	main.fechar_telas()
	await wait(0.1)
	check(main._visual_de(p)["oficio"] == p.oficio, "a prévia da forja mostra o personagem do ofício")
	# portões: fechados seguram, E abre e fecha
	var gs := get_tree().get_nodes_in_group("portoes")
	var g = gs[0]
	g.reerguer()
	g.definir_aberto(false)
	await get_tree().physics_frame
	check(not g.tranca_forma.disabled and not g.shape_node.disabled, "portão fechado segura jogadores e monstros")
	# um vigia pode ter saído atrás de um monstro e parado em frente ao portão: aí o E e o V seriam dele
	for vg in get_tree().get_nodes_in_group("vigias"):
		vg.global_position = vg.post
	p.global_position = g.global_position - g.dir * 2.5 + Vector3(0, 0.4, 0)
	# com um quadro lento, o baú acabou de fechar e o jogo ignora o E: interagir() espera passar
	await interagir(p, g)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(g.aberto and g.tranca_forma.disabled, "E abre o portão")
	await interagir(p, g)
	await get_tree().physics_frame
	await get_tree().physics_frame
	check(not g.aberto and not g.tranca_forma.disabled, "F de novo fecha o portão")
	# colosso: 15% no portão, 20% no Sino; nos jogadores, dano normal
	var col = main._make_enemy("enfumado", g.global_position + g.dir * 3.0)
	col.is_colossus = true
	var gv: float = g.health
	g.take_damage(3.0, col)
	check(is_equal_approx(gv - g.health, g.max_health * 0.15), "golpe de colosso tira 15% da vida do portão")
	main.bell.health = main.bell.max_health
	main.bell.take_damage(3.0, col)
	check(is_equal_approx(main.bell.max_health - main.bell.health, main.bell.max_health * 0.2), "golpe de colosso tira 20% da vida do Sino")
	main.bell.health = main.bell.max_health
	col._remove()
	g.reerguer()
	# V: só o portão perto sobe
	var outro = gs[1]
	g.set_level(1, true)
	outro.set_level(1, true)
	var nv_outro: int = outro.level
	var nv_g: int = g.level
	for k in ["madeira", "pedra", "brasa", "sal"]:
		Game.add(k, 80)
	for vg in get_tree().get_nodes_in_group("vigias"):
		vg.global_position = vg.post
	p.global_position = g.global_position - g.dir * 2.5 + Vector3(0, 0.4, 0)
	main.melhorar(p)
	check(g.level == nv_g + 1 and outro.level == nv_outro, "V melhora só este portão")
	check(main.texto_melhoria(p).begins_with("V: melhorar"), "aviso do V perto do portão")
	# V num vigia: só ele treina
	var vs := get_tree().get_nodes_in_group("vigias")
	var v0 = vs[0]
	var v1 = vs[1]
	v0.set_nivel(1)
	v1.set_nivel(1)
	p.global_position = v0.global_position + Vector3(0.8, 0, 0)
	v0.post = v0.global_position
	main.melhorar(p)
	check(v0.nivel == 2 and v1.nivel == 1, "V treina só este vigia")
	# vigia caído levanta sozinho
	v1.take_damage(99999.0)
	check(v1.dead and v1.levantar_left > 0.0, "vigia caído com tempo para levantar")
	v1.levantar_left = 0.05
	await wait(0.3)
	check(not v1.dead, "vigia levanta sozinho depois do tempo")
	# NPC com vida: cai e levanta
	var ivo = main.ivo
	ivo.levantar()
	check(ivo.max_health > 100.0 and ivo.health == ivo.max_health, "Ivo tem vida")
	ivo.take_damage(99999.0, null)
	check(ivo.caido and ivo.levantar_left > 0.0, "Ivo cai quando a vida acaba")
	main.menu.close()
	await wait(0.1)
	p.global_position = ivo.global_position + Vector3(1.0, 0.4, 0)
	var aberto_antes: bool = main.menu.is_open
	main.interact(p)
	if main.menu.is_open:
		print("  (menu aberto: '%s', já estava aberto: %s)" % [main.menu.title_label.text, aberto_antes])
	check(not main.menu.is_open or not ("Ivo" in String(main.menu.title_label.text) or "forja" in String(main.menu.title_label.text).to_lower()), "Ivo caído não atende")
	ivo.levantar_left = 0.05
	# num quadro lento a espera acaba antes de o Ivo contar o tempo dele: espera até 3 s
	for _i in 30:
		await wait(0.1)
		if not ivo.caido:
			break
	check(not ivo.caido and ivo.health == ivo.max_health, "Ivo levanta sozinho")
	# mercadores saem para lutar quando um Enfumado entra na vila (sem portão caído)
	for gg in gs:
		gg.reerguer()
	var dentro = main._make_enemy("enfumado", main.ivo.global_position + Vector3(3.0, 0.3, 0.0))
	dentro.is_guard = false
	await wait(0.4)
	check(main.defesa.ativa, "mercadores pegam as armas com um Enfumado dentro da vila")
	if is_instance_valid(dentro):
		dentro._remove()
	# Pira de Oferenda: ofertas enchem a barra; cheia, dá uma bênção nova à equipe por 2 amanheceres
	var pr = main.pira
	pr.pontos = 0
	pr.acesas = 0
	pr.ativas.clear()
	var meta0: int = pr.meta()
	Game.add("madeira", meta0)
	p.global_position = pr.no.global_position + Vector3(1.6, 1.0, 0)
	await wait(0.2)
	check(main._nearest_station(p) == pr.no, "E perto da Pira de Oferenda abre a pira")
	var mad_pr: int = Game.total("madeira")
	pr.oferecer("madeira", 50)
	check(Game.total("madeira") == mad_pr - 50 and pr.pontos == 50, "oferecer 50 madeira enche 50 pontos da pira")
	var bencaos_guardadas: Array = main.bencaos.duplicate()
	main.bencaos = ["vigor", "lamina_benta"]
	var bencaos_pr: Array = main.bencaos.duplicate()
	while pr.ativas.is_empty() and Game.total("madeira") >= 50:
		pr.oferecer("madeira", 50)
	main.fechar_telas()
	var id_pr: String = String(pr.ativas[0][0]) if not pr.ativas.is_empty() else ""
	check(id_pr != "" and not bencaos_pr.has(id_pr) and main.tem_bencao(id_pr), "pira cheia acende uma bênção que a equipe não tinha")
	check(pr.meta() > meta0, "o próximo acendimento da pira pede mais")
	pr.amanhecer()
	check(main.tem_bencao(id_pr), "a bênção da pira passa do primeiro amanhecer")
	pr.amanhecer()
	check(id_pr != "" and not main.tem_bencao(id_pr), "a bênção da pira se apaga no segundo amanhecer")
	pr.pontos = 0
	main.bencaos = bencaos_guardadas
	main._aplicar_bencaos()
	# Caravana: bicho do mapa por perto não assusta Tobias
	check(main.caravana.ESPERA_MAX > 0.0, "Tobias tem tempo máximo de espera com medo")
	# retorno de emergência (o lugar de teste pode cair numa encosta ou rocha que empurra o personagem e
	# cancela o retorno, como no jogo: tenta um segundo lugar)
	# (guardas de acampamento por perto, a névoa que sobe ou o clima podem tirar vida e cancelar, como no
	# jogo: o teste é do retorno, não do dano, então tira os monstros num raio de 35 m e liga o imortal)
	var imortal_antes: bool = main.teste_dev.imortal
	main.teste_dev.imortal = true
	for lugar in [Vector3(120, 0, 60), Vector3(-90, 0, -110)]:
		for e_r in get_tree().get_nodes_in_group("enemies"):
			if Util_dist(e_r.global_position, lugar) < 35.0:
				e_r._remove()
		p.health = p.max_health
		p.retorno_cd = 0.0
		p.retorno_left = 0.0
		p.global_position = Vector3(lugar.x, main.altura(lugar) + 0.5, lugar.z)
		p.velocity = Vector3.ZERO
		await get_tree().physics_frame
		await get_tree().physics_frame
		p.pedir_retorno()
		if lugar.x > 100.0:
			check(p.retorno_left > 0.0, "Y começa o retorno à vila")
		for _r in 8:
			await wait(0.5)
		if Util_dist(p.global_position, Vector3.ZERO) < main.MURO_RAIO:
			break
		print("  (retorno interrompido em ", lugar, ": ", p.global_position, ", vida ", p.health, "/", p.max_health, ", tentando outro lugar)")
	main.teste_dev.imortal = imortal_antes
	check(Util_dist(p.global_position, Vector3.ZERO) < main.MURO_RAIO and p.retorno_cd > 100.0, "retorno leva para a vila e entra em recarga")
	p.pedir_retorno()
	check(p.retorno_left <= 0.0, "retorno em recarga não começa de novo")


## O personagem sobe na sela aos poucos: espera ele chegar (até 4 s, a montaria pode empinar antes).
func _na_sela(p) -> bool:
	for i in 240:
		if p.levado and absf(p.alto_sela - p.altura_montado()) < 0.01 and absf(p.visual.position.y - p.altura_montado()) < 0.25:
			return true
		await get_tree().process_frame
	return false


## A bolsa da montaria recebe o que pesaria na mochila; mochila pesada deixa lento, e o rolamento mais demorado.
func _bolsa_e_peso(p) -> void:
	var guardada: Dictionary = Game.mochila(p).duplicate()
	var bau: Dictionary = Game.stock.duplicate()
	var m: Dictionary = Game.mochila(p)
	var a: Dictionary = Game.alforje(p)
	m.clear()
	a.clear()
	m["pedra"] = 60
	check(is_equal_approx(Game.peso(p), 90.0) and Game.fator_peso(p) == 0.0, "até o limite, a mochila não atrapalha")
	Game.coletar(p, "ferro", 20)
	check(int(m.get("ferro", 0)) == 5 and int(a.get("ferro", 0)) == 15 and Game.fator_peso(p) == 0.0, "o que pesaria vai para a montaria")
	check(Game.total("ferro") == int(bau.get("ferro", 0)) + 20 and Game.pay_cost({"ferro": 18}) and int(a.get("ferro", 0)) == 2, "construir gasta também o que a montaria leva")
	check(Game.passar(p, "mochila", "ferro") == 2 and Game.passar(p, "montaria", "pedra", 10) == 10 and int(a["pedra"]) == 10, "passar entre a mochila e a montaria")
	a.clear()
	for k in ["madeira", "pedra", "ferro", "obsidiana"]:
		m[k] = 60
	check(Game.fator_peso(p) == 1.0, "mochila lotada de material pesado chega ao limite")
	p.dash_cd = 0.0
	p.rolar(Vector3.FORWARD)
	check(is_equal_approx(p.dash_left, p.ROLL_TIME * 1.5) and p.dash_cd > p.ROLL_CD * 0.6 * 1.9 and p.esquiva_left <= p.ROLL_TIME + 0.051, "com peso o rolamento demora mais, sem proteger por mais tempo")
	p.dash_left = 0.0
	p.dash_cd = 0.0
	for k in ["la", "couro", "junco", "ambar", "gelo", "enxofre", "cinza"]:
		a[k] = 3
	check(Game.espacos_alforje(p) == 6 and Game.tirar_sobra_do_alforje(p, 6).size() == 1 and Game.guardar_tudo(p) > 0 and m.is_empty() and a.is_empty(), "guardar tudo esvazia a mochila e a montaria")
	Game.stock = bau
	m.merge(guardada, true)
	Game.stock_changed.emit()


## Estábulo: a montaria vai e volta, e a de um salvamento antigo entra na conta sem o dono perder nada.
func _estabulo(p) -> void:
	main.montarias.trocar(p, "")
	check(main.montarias.de(1, true) == null and main.montarias.ativa_da_conta() == "" and main.montarias.da_conta().has("brasalisco"), "a montaria vai para o estábulo e continua na conta")
	main.montarias.alternar(p)
	check(main.menu.is_open and main.menu.title_label.text == "Suas montarias", "sem montaria por perto, a tecla abre o estábulo")
	var nas_caixas: Array = main.menu.list.get_children().filter(func(x): return x is Button).map(func(x): return String(x.get_meta("rotulo", "")))
	check(nas_caixas.any(func(x): return x.begins_with("Brasalisco")) and nas_caixas.any(func(x): return x.begins_with("Draco")), "o estábulo mostra as da conta e as que faltam domar")
	main.menu.close()
	await _troca_de_montaria(p)
	main.montarias.livres.clear()
	p.nivel = 1
	main.montarias.carregar_salvos(["tartaruga"], p)
	var casco = main.montarias.de(1, true)
	check(casco != null and casco.especie == "tartaruga" and main.montarias.da_conta() == ["brasalisco", "tartaruga"], "a montaria de um salvamento antigo entra na conta")
	check(main.montarias.pode_usar(p, "tartaruga") and Game.espacos_alforje(p) == 12, "e segue liberada naquela temporada")
	main.montarias.trocar(p, "brasalisco")
	check(main.montarias.de(1, true).especie == "brasalisco" and Game.espacos_alforje(p) == 0, "trocar de montaria vale na hora, e a bolsa segue o nível da nova")
	main.montarias.trocar(p, "")
	main.montarias.livres.clear()
	Save.account["montarias"] = []
	await wait(0.1)


## Trocar de montaria no meio da partida: segurando a tecla, montado e longe da vila, sem perder nada da bolsa.
func _troca_de_montaria(p) -> void:
	var mo = main.montarias
	var onde: Vector3 = p.global_position
	var m: Dictionary = Game.mochila(p)
	var a: Dictionary = Game.alforje(p)
	var guardadas := [m.duplicate(), a.duplicate()]
	m.clear()
	a.clear()
	mo.livres[1] = ["brasalisco", "corcel"]
	Save.account["montarias"] = ["brasalisco", "corcel"]
	p.global_position = main.regioes[1]["centro"] + Vector3(0, 1, 0)
	mo.trocar(p, "corcel")
	mo.alternar(p)
	check(p.montado and mo.de(1, true).especie == "corcel", "monta na que chamou")
	Input.action_press("montar")
	await wait(0.6)
	Input.action_release("montar")
	check(main.menu.is_open and main.menu.title_label.text == "Suas montarias" and p.montado, "segurar a tecla abre a troca, sem descer da montaria")
	main.menu.close()
	await wait(0.2)
	# em quadros da física: o relógio do teste corre quatro vezes mais rápido
	for aperta in [true, false]:
		if aperta:
			Input.action_press("montar")
		else:
			Input.action_release("montar")
		for i in 3:
			await get_tree().physics_frame
	check(not p.montado and not main.menu.is_open, "um toque só desmonta")
	mo.alternar(p)
	m.clear()  # enquanto esperava, ele pode ter apanhado o que estava no chão
	a.clear()
	var tipos := ["madeira", "pedra", "ferro", "la", "couro", "junco", "ambar", "gelo"]
	for k in tipos:
		a[k] = 5
	mo.trocar(p, "brasalisco")
	check(p.montado and mo.de(1, true).especie == "brasalisco" and mo.ativa_da_conta() == "brasalisco", "trocar montado: continua montado, na outra")
	check(a.size() == 6 and m.size() == 2 and tipos.all(func(k): return int(Game.carregado(p).get(k, 0)) == 5), "a carga que não cabe na bolsa nova vai para a mochila (%s, %s)" % [a, m])
	mo.trocar(p, "corcel")
	for i in Game.MOCHILA_ESPACOS:
		m["teste_%d" % i] = 1
	for i in 8:
		a["carga_%d" % i] = 1
	mo.trocar(p, "brasalisco")
	check(mo.de(1, true).especie == "corcel" and mo.ativa_da_conta() == "corcel", "sem lugar para a carga, longe da vila, a troca é recusada")
	mo.desmontar(p)
	for par in [[m, guardadas[0]], [a, guardadas[1]]]:
		par[0].clear()
		par[0].merge(par[1])
	mo.trocar(p, "", true)
	Save.account["montarias"] = ["brasalisco"]
	Game.stock_changed.emit()
	p.global_position = onde


## Montarias e companheiros dos kits: cada montaria com a sua sela e velocidade, o casco do Cascudo
## segura dano, a Casquinha desenterra coisas e o Fiapo deixa os monstros lentos.
func _montarias_dos_kits(p, bichos: Array) -> void:
	var onde: Vector3 = p.global_position
	var vida: float = p.health
	main.montarias.livres[1] = ["corcel", "tartaruga", "draco"]
	for esp in ["corcel", "tartaruga", "draco"]:
		var b = bichos.filter(func(x): return x.especie == esp)[0]
		var info: Dictionary = b.ESPECIES[esp]
		b.dono = 1
		if esp == "corcel":
			# empina só se montar parado: no lugar sorteado dele o jogador podia nascer dentro de uma árvore ou
			# pedra, a física o empurrava e o cavalo saía andando. Na praça o chão é livre.
			b.global_position = Vector3(-1.0, 0, 6)
			p.velocity = Vector3.ZERO
		p.global_position = b.global_position + Vector3(1.0, 0.5, 0)
		main.montarias.alternar(p)
		check(p.montado and is_equal_approx(main.montarias.dado_da_montaria(1, "vel", 0.0), info["vel"]), "F monta em %s" % info["nome"])
		if esp == "corcel":
			p.velocity = Vector3.ZERO
			var inclina := 0.0
			for i in 90:
				await get_tree().process_frame
				inclina = maxf(inclina, p.visual.rotation.x)
				if inclina > 0.3:
					break
			check(p.montado and inclina > 0.3, "Corcel-Raiz empina e o cavaleiro inclina junto (%.2f)" % inclina)
		check(await _na_sela(p), "o cavaleiro chega na sela de %s" % info["nome"])
		if esp == "tartaruga":
			p.health = p.max_health
			p.take_damage(10.0)
			var com: float = p.max_health - p.health
			p.set_montado(false)
			p.health = p.max_health
			p.take_damage(10.0)
			var sem: float = p.max_health - p.health
			p.set_montado(true)
			check(com > 0.0 and is_equal_approx(com, sem * info["casco"]), "casco do Cascudo segura dano (%.1f contra %.1f)" % [com, sem])
		main.montarias.alternar(p)
		check(not p.montado and is_zero_approx(p.visual.rotation.x), "F desmonta de %s" % info["nome"])
		main.montarias.soltar(b, false)
	var fia = bichos.filter(func(x): return x.especie == "fiapo")[0]
	fia.dono = 1
	p.global_position = fia.global_position + Vector3(1.0, 0.5, 0)
	var alvo = main._make_enemy("lobo_musgo", fia.global_position + Vector3(2.0, 0.3, 0))
	fia._poder(p, 99.0)
	check(alvo.lento_left > 0.0, "Fiapo deixa lento o monstro por perto")
	alvo.queue_free()
	main.montarias.soltar(fia, false)
	var ere = bichos.filter(func(x): return x.especie == "eremita")[0]
	ere.dono = 1
	p.global_position = ere.global_position + Vector3(1.0, 0.5, 0)
	var conta := func() -> int:
		var q := 0
		for d in main.drops.drops.values():
			q += int(d["qtd"])
		return q
	var antes: int = conta.call()
	ere._poder(p, 99.0)
	check(conta.call() > antes, "Casquinha desenterra alguma coisa")
	main.montarias.soltar(ere, false)
	p.global_position = onde
	p.health = vida
	await wait(0.1)


## Bandos dos kits espalhados pelo mapa: quantidade, variedade, lugar firme e página no bestiário.
func _bandos() -> void:
	var tipos := {}
	var n := 0
	var ruins := 0
	for g in main.guards:
		if g["area"] is String and String(g["area"]).begins_with("bando:") and is_instance_valid(g["no"]):
			n += 1
			tipos[g["tipo"]] = true
			if main.relevo.no_mar(g["no"].ronda, 0.0) or main.em_lago(g["no"].ronda, 0.0):
				ruins += 1
			if main.bestiario.pagina(g["tipo"]).is_empty():
				ruins += 1
	for esp in ["lobo_gelo", "caranguejo", "peixe_homem", "corcel", "draco", "vulcao"]:
		var m = preload("res://scripts/inimigo_tripo.gd").criar(main, esp, 1.0, 0.3)
		var anims: PackedStringArray = m._ap.get_animation_list() if m._ap != null else PackedStringArray()
		check(["parado", "andar", "atacar", "dano", "morrer"].all(func(x): return x in anims) \
			and (("correr" in anims) == (m._d["marcha"].y > 0.0)), "%s com as animações do esqueleto" % esp)
		m.free()
	# os antigos com a animação fluida: passada medida, golpes especiais no lugar e gestos de quem está em paz
	var antigos := {"lobo": ["correr", "farejar", "uivar"], "javali": ["correr", "fucar"], "potro": ["correr", "pastar"],
		"bruto": ["correr"], "escorpiao_sal": ["correr"], "asa": ["correr"], "eco": ["arremessar", "rugido"], "sentinela": ["badalada"],
		"arauto": ["badalar"], "mae_lodo": ["dividir"], "tecelao": ["invocar"], "carapacu": []}
	for esp in antigos:
		var m = preload("res://scripts/inimigo_tripo.gd").criar(main, esp, 1.0, 0.3)
		check((["parado", "andar", "atacar", "dano", "morrer"] + antigos[esp]).all(func(x): return m._ap.has_animation(x)) \
			and (m._d.has("marcha") or esp == "asa"), "%s com a animação nova" % esp)
		if esp == "lobo":
			m._gesto_t = 0.0
			m._descansar(0.1)
			var gesto: String = m._acao_rig
			m.acao("andar")
			check(gesto in ["farejar", "uivar"] and m._acao_rig == "", "lobo em paz fareja ou uiva e larga o gesto para andar")
		m.free()
	check(n >= 60 and tipos.size() >= 12 and ruins == 0, "bandos soltos pelo mapa (%d monstros de %d tipos, %d fora do lugar)" % [n, tipos.size(), ruins])
