## Teste do coop, lado do convidado. Conecta no anfitrião de tests/coop_host.tscn (ver tests/coop.sh).
## Começa no lobby; quando o anfitrião aperta JOGAR, a semente chega e o jogo recarrega esta cena já dentro do mundo.
## No fim, a partida volta para o lobby e a cena recarrega de novo.
extends Node

const PORTA := 24690
## Emote que avisa o anfitrião que o convidado já conferiu tudo.
const FIM_DA_PARTE := 3

const PilotoDoma = preload("res://tests/piloto_doma.gd")
var main
static var failures: PackedStringArray = []
static var jogou := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.account_path = "user://teste_coop_conta_cliente.json"
	Save.account["pele"] = "skater-feminine"
	Save.account["personagem"] = {"sexo": "f", "cabelo": "cabelo_09", "cor": "loiro", "pele": "pele4", "barba": "barba_06", "bigode": "bigode_08", "marca": "marca_06",
		"rosto": "rosto_08", "cabeca": "cabeca_07", "olhos": "olhos_05", "orelhas": "orelhas_06", "pescoco": "pescoco_04", "tinta": "ametista", "metal": "bronze"}
	if Rede.semente == 0:
		Save.account.erase("casa")
		Save.account.erase("bestiario")
		Save.account.erase("pedacos_sino")
	Save.account["conquistas"] = ["veterano"]
	Save.account["compras"] = ["capa_vinho", "pintura_cobre"]
	Save.account["capa"] = "capa_vinho"
	Save.account["pintura"] = "pintura_cobre"
	Save.account["conjunto"] = "rastreador"
	Save.account["lascas"] = 0
	Save.account["titulo"] = "veterano"
	# o personagem do convidado vem da conta dele: Batedor. O nível é o desta partida, em que ele já esteve
	# (nível 5); a partida só é conhecida na segunda vez, quando o anfitrião já mandou o id
	Save.account["oficio"] = "batedor"
	var P0 = load("res://scripts/progressao.gd")
	Save.account["partidas"] = {} if Rede.partida == "" else {Rede.partida: {"oficio": "batedor", "progresso": {"batedor": {"xp": P0.xp_total(5), "arvore": []}}}}
	get_tree().create_timer(560.0, true, false, true).timeout.connect(func():
		print("COOP CLIENTE FALHOU: tempo esgotado")
		get_tree().quit(2))
	if Rede.semente == 0:
		if not jogou:
			Save.account["capa"] = ""
			Save.account["nome"] = "Convidado Teste"
		var lobby = load("res://scenes/lobby.tscn").instantiate()
		add_child(lobby)
		if jogou:
			_de_volta.call_deferred(lobby)
		else:
			_sala.call_deferred(lobby)
		return
	jogou = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


## No lobby: aceita o convite, vê o anfitrião no palco, troca de capa, acena, fala e fica pronto. O anfitrião começa.
func _sala(lobby) -> void:
	lobby.porta = PORTA
	await wait(1.0)
	# o convite chega como mensagem; o código vira o endereço do anfitrião
	var onde: Array = lobby.enderecos_de("Vem jogar Vaurel: The Last Bell comigo!\nSala: %s" % Rede.CodigoSala.codificar("127.0.0.1").to_lower())
	check(onde == ["127.0.0.1"], "o código do convite vira o endereço do anfitrião")
	for i in 8:
		lobby.aceitar(onde)
		if await ate(func(): return Rede.sala.membros.size() == 2, 15.0):
			break
	var eu := Rede.meu_id()
	check(Rede.sala.membros.size() == 2 and eu != 1, "entrar na sala pelo convite")
	if eu == 1:
		_fim()
		return
	await wait(0.3)
	var palco = lobby.palco
	check(palco.bonecos.size() == 2 and palco.bonecos[1].personagem == "m;cabelo_04;preto;pele3" and palco.bonecos[1].oficio == "fundidor", "o convidado vê o anfitrião no palco")
	check(palco.bonecos[eu].position.x == 0.0 and not lobby.menu.is_open, "cada um se vê no meio do próprio palco")
	check(not lobby.mando() and String(lobby.escolha().get("tipo", "")) == "nova", "quem escolhe a partida é o anfitrião")
	Save.account["capa"] = "capa_vinho"
	lobby._apply_cosmetic()
	Rede.sala.pedir_aceno(1)
	Rede.sala.pedir_fala("vamos!")
	check(await ate(func(): return Rede.sala.membros[eu]["capa"] == "capa_vinho", 10.0), "a sala inteira recebe a capa nova")
	check(await ate(func(): return String(lobby.escolha().get("dificuldade", "")) == "chama_firme", 10.0), "a dificuldade escolhida aparece para o convidado")
	lobby.jogar()
	check(lobby.pronto and not lobby.comecando, "no convidado, o botão grande avisa que ele está pronto")


## A partida acabou: a sala está de pé e o convidado vai embora dela.
func _de_volta(lobby) -> void:
	check(await ate(func(): return Rede.cliente() and Rede.sala.membros.size() == 2, 30.0) and not lobby.pronto, "o convidado volta ao lobby na mesma sala")
	lobby.jogar()
	# só vai embora depois de o anfitrião responder: se ele ainda está montando o lobby, o "pronto" e a saída chegavam juntos
	await ate(func(): return bool(Rede.sala.membros.get(Rede.meu_id(), {}).get("pronto", false)), 30.0)
	await wait(2.0)
	lobby.sair_da_sala()
	check(Rede.solo() and lobby.palco.bonecos.size() == 1, "sair da sala deixa o convidado sozinho no próprio lobby")
	_fim()


func check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + "[convidado] " + what)
	if not cond:
		failures.append(what)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func ate(cond: Callable, limite: float) -> bool:
	var t := 0.0
	while not cond.call() and t < limite:
		await wait(0.1)
		t += 0.1
	return cond.call()


func _foto(nome: String) -> void:
	var pasta := OS.get_environment("FOTO_DIR")
	if pasta == "":
		return
	await wait(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


## Id do Enfumado mais perto do convidado (0 se nenhum a menos de 8 m).
func _perto() -> int:
	var melhor := 0
	var d := 8.0
	for id in main.inimigos_rede:
		var e = main.inimigos_rede[id]
		if is_instance_valid(e) and e.global_position.distance_to(main.player.global_position) < d:
			d = e.global_position.distance_to(main.player.global_position)
			melhor = id
	return melhor


## Aperta o botão do menu aberto cujo texto contém `trecho`.
func apertar(trecho: String) -> bool:
	# a árvore desenhada guarda os botões dentro das colunas: procura em tudo
	for b in main.menu.list.find_children("*", "Button", true, false):
		if b is Button and String(b.get_meta("rotulo", b.text)).contains(trecho) and not b.disabled:
			b.pressed.emit()
			return true
	return false


## O convidado embarca montado, fala com o barqueiro e atravessa até a Geleira em cima da barca, que é o anfitrião quem leva.
func _barca(p) -> void:
	var trv = main.travessia
	check(await ate(func(): return trv.balsa_pronta("gelo"), 15.0), "a barca consertada pelo anfitrião aparece no convidado")
	var c: Dictionary = trv.ilhas["gelo"]
	var b: Node3D = c["barca"]
	var montado: bool = p.montado
	p.ir_para(trv.entrada(c["cais_c"]))
	await wait(1.0)
	p.global_position = b.to_global(Vector3(0.9, 0.6, -2.7))
	p.velocity = Vector3.ZERO
	check(await ate(func(): return trv.bordo_de(p) == "gelo", 5.0), "o convidado sobe na barca")
	await wait(1.0)
	p._interagir()
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text == "Barqueiro", 10.0), "o barqueiro atende o convidado")
	check(apertar("Zarpar"), "o convidado manda zarpar")
	main.menu.close()
	check(await ate(func(): return c["viaja"], 25.0), "a barca parte também na tela do convidado")
	var no_conves: Vector3 = b.to_local(p.global_position)
	check(await ate(func(): return not c["viaja"] and int(c["lado"]) == 1, 60.0), "a barca chega à Geleira na tela do convidado")
	check(trv.bordo_de(p) == "gelo" and b.to_local(p.global_position).distance_to(no_conves) < 1.0 and p.montado == montado, "ele fez a viagem no lugar dele do convés, com o bicho (%s)" % b.to_local(p.global_position))
	await wait(1.0)
	p.ir_para(trv.entrada(c["cais_i"]))
	await wait(1.0)
	check(main.relevo.ilha_de(p.global_position) != null and trv.bordo_de(p) == "", "o convidado desembarca na Geleira")
	check(await ate(func(): return main.inimigos_rede.values().any(func(e): return is_instance_valid(e) and e.veterano == "gelo"), 10.0), "o veterano da Geleira chega ao convidado com a marca dele")


func _run() -> void:
	var p = main.player
	check(Rede.cliente() and main.semente == Rede.semente, "convidado monta o mundo com a semente do anfitrião")
	check(await ate(func(): return p.oficio == "batedor" and p.nivel == 5, 15.0), "o convidado entra com o personagem da conta dele (Batedor nível 5)")
	main.menu.close()
	check(await ate(func(): return not main.ultima_foto_lenta.is_empty(), 20.0), "fotografia lenta chega")
	var f: Dictionary = main.ultima_foto_lenta
	check(f["rec"].size() == get_tree().get_nodes_in_group("recursos").size() and f["baus"].size() == main.chests.size(), "mesmo mundo: %d recursos e %d baús" % [f["rec"].size(), f["baus"].size()])
	check(String(f["mundo"]) == main.assinatura_mundo(), "posições de recursos, baús, pilares, peças e portais iguais às do anfitrião (%s)" % f["mundo"])
	check(main.remotos.has(1), "convidado vê o personagem do anfitrião")
	check(await ate(func(): return main.remotos.has(1) and String(main.remotos[1].personagem) == "m;cabelo_04;preto;pele3", 15.0), "convidado vê o corpo e o cabelo do anfitrião")
	check(await ate(func():
		var pes_h = main.rastros._pes.get(main.remotos[1].get_instance_id())
		return pes_h != null and pes_h.sk != null and pes_h.ossos.size() == 2, 5.0), "as pegadas do anfitrião saem também na tela do convidado")
	check(p.personagem == "f;cabelo_09;loiro;pele4;barba_06;bigode_08;marca_06;rosto_08;cabeca_07;olhos_05;orelhas_06;pescoco_04;ametista;bronze", "o convidado continua com o próprio personagem")
	# anda um pouco para o anfitrião ver
	p.global_position += Vector3(3, 0, 0)
	p.facing = Vector3(1, 0, 0)
	p.visual.rotation.y = -PI / 2.0
	# o anfitrião prepara um bocado de coisas antes de pôr o Enfumado: numa máquina lenta passa de 20 s, e o convidado
	# seguia adiantado até o fim (o Enfumado nascia na frente dele já na prova da funda e levava o tiro)
	check(await ate(func(): return _perto() != 0, 90.0), "Enfumado do anfitrião aparece no convidado")
	var alvo_id: int = _perto()
	var tentativas := 0
	while main.inimigos_rede.has(alvo_id) and tentativas < 40:
		var e = main.inimigos_rede[alvo_id]
		if is_instance_valid(e):
			var to: Vector3 = e.global_position - p.global_position
			to.y = 0.0
			if to.length() > 0.1:
				p.facing = to.normalized()
			if to.length() > 1.6:
				p.global_position = e.global_position - p.facing * 1.4 + Vector3(0, 0.3, 0)
				await wait(0.3)
		p.attack_cd = 0.0
		p._attack(tentativas % 2 == 1)  # alterna golpe normal e carregado
		await wait(0.5)
		tentativas += 1
	check(not main.inimigos_rede.has(alvo_id), "atacar derruba o Enfumado (%d golpes)" % tentativas)
	# funda mirada (segurar e soltar Q) no Bruto parado que o anfitrião pôs longe da vila e das torres,
	# começando virado de lado: a direção da mira vai junto do pedido ao anfitrião
	p.global_position = Vector3(0, main.altura(Vector3(0, 0, 100)) + 0.5, 100)
	p.velocity = Vector3.ZERO
	# é o de vida enorme: outro monstro da Ruína pode estar mais perto
	var brutos := func(): return main.inimigos_rede.values().filter(func(e): return is_instance_valid(e) and e.health > 9000.0)
	check(await ate(func(): return not brutos.call().is_empty(), 20.0), "o alvo da funda aparece no convidado")
	if not brutos.call().is_empty():
		var alvo_m = brutos.call()[0]
		var vida_m: float = alvo_m.health
		p.facing = ((alvo_m.global_position - p.global_position) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, 0.7)
		p._mira_mouse = false
		Input.action_press("skill")
		check(await ate(func(): return p.mira_acao == "skill" and is_instance_valid(p._mira_no) and p.anim_atual() == "mira", 5.0), "convidado segura Q e vê a mira da funda")
		await wait(0.5)
		Input.action_release("skill")
		check(await ate(func(): return is_instance_valid(alvo_m) and alvo_m.health < vida_m, 10.0), "soltar dispara: a funda do convidado acerta no anfitrião")
	p.dash_cd = 0.0
	p.rolar(Vector3.FORWARD)
	check(p.dash_left > 0.0, "convidado rola")
	# compra com o Ivo, na forja (espera a cambalhota acabar: em máquina lenta ela seguia depois do teleporte
	# e levava o convidado para perto do sino, que ganhava da forja)
	await ate(func(): return p.dash_left <= 0.0, 5.0)
	p.velocity = Vector3.ZERO
	p.global_position = main.forge.global_position + Vector3(0, 0.5, 2.0)
	await wait(0.8)
	if Vector2(p.global_position.x - main.forge.global_position.x, p.global_position.z - main.forge.global_position.z).length() > 2.6:
		p.global_position = main.forge.global_position + Vector3(0, 0.5, 2.0)
		await wait(0.3)
	p._interagir()
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text.contains("Ivo"), 30.0), "menu do Ivo chega do anfitrião")
	var quadros: Array = main.menu.list.get_children().filter(func(b): return String(b.get_meta("forma", "")) == "quadro")
	check(quadros.size() > 10 and quadros.all(func(b): return b.get_meta("opt").has("ficha") and b.get_meta("opt").has("imagem")) and main.menu.conversa.ficha.visible, "a loja chega em vitrine, com a foto e a ficha de cada arma")
	check(apertar("Machado de Pedra"), "comprar Machado de Pedra")
	check(await ate(func(): return p.arma_b == "machado_pedra", 20.0) and p.weapon_id == "funda_batedor" and is_instance_valid(p._nas_costas), "arma nova aparece nas costas do convidado, e a da classe segue na mão")
	main.menu.close()
	# constrói um muro
	p.global_position = Vector3(10, 0.5, 8)
	await wait(0.8)
	p._construir("muro", p.global_position + Vector3(0, 0, 2.5))
	check(await ate(func(): return not main.estruturas_rede.is_empty(), 10.0), "muro construído aparece no convidado")
	# pesca: o convidado pesca na beira da vila; o anfitrião cozinha um banquete
	var pes = main.pesca
	p.global_position = pes.pontos[0].global_position + Vector3(0, 0.5, 0)
	await wait(0.5)
	p._interagir()
	pes._t = 0.01
	check(await ate(func(): return pes.estado == "fisgou", 5.0), "convidado lança a linha e fisga")
	p._interagir()
	check(await ate(func(): return Game.total("peixe") + Game.total("enguia") >= 1, 10.0), "peixe do convidado aparece na mochila dele")
	# portão: E abre (o anfitrião decide e a foto traz de volta)
	var g_c = main.get_tree().get_nodes_in_group("portoes")[0]
	p.global_position = g_c.global_position - g_c.dir * 2.5 + Vector3(0, 0.5, 0)
	await wait(0.6)
	p._interagir()
	check(await ate(func(): return g_c.aberto, 10.0), "convidado abre o portão com E")
	# mundo mais vivo: o acampamento abandonado e o viajante estão no mesmo lugar nas duas máquinas, e o
	# bilhete lido pelo convidado vale para o grupo
	var enc = main.encontros
	p.global_position = enc.acampamentos[0]["ponto"].global_position + Vector3(0, 0.5, 0.6)
	await wait(1.0)
	p._interagir()
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text.contains("(1/5)"), 20.0), "o convidado lê o bilhete do acampamento abandonado")
	main.menu.close()
	check(await ate(func(): return Game.unlocks.has("companhia:0"), 15.0), "o achado do acampamento chega ao convidado")
	var na_estrada: Array = enc.viajantes.filter(func(v): return v["no"].visible)
	if not na_estrada.is_empty():
		p.global_position = na_estrada[0]["no"].global_position + Vector3(0, 0.5, 1.2)
		await wait(1.0)
		p._interagir()
		check(await ate(func(): return main.menu.is_open and not main.menu.title_label.text.contains("(1/5)"), 20.0), "o convidado conversa com o viajante da estrada")
		main.menu.close()
	check(await ate(func(): return p.refeicao == "caldo", 15.0), "banquete do anfitrião chega ao convidado")
	check(await ate(func():
		var ids: Array = main.hud.faixa_efeitos.efeitos.map(func(e): return e["id"])
		return ids.has("escudo") and ids.has("refeicao"), 15.0), "os efeitos que o anfitrião calcula aparecem no HUD do convidado")
	# pets e montarias: doma um Brasalisco e monta
	var bra = null
	for id in main.montarias.rede:
		var b = main.montarias.rede[id]
		# num lugar sem frio nem calor: sem traje, o convidado morria no meio da doma
		if is_instance_valid(b) and b.especie == "brasalisco" and b.selvagem() and (bra == null or main.clima_em(bra.global_position) != ""):
			bra = b
	check(bra != null, "Brasaliscos do anfitrião aparecem no convidado")
	if bra != null:
		# o Brasalisco selvagem anda: tenta algumas vezes, sempre colado nele
		var abriu := false
		for tentativa in 4:
			p.global_position = bra.global_position + Vector3(1.2, 0.5, 0)
			await wait(1.0)
			p.global_position = bra.global_position + Vector3(1.2, 0.5, 0)
			await wait(0.5)
			p._interagir()
			abriu = await ate(func(): return main.menu.is_open and main.menu.title_label.text.contains("Brasalisco"), 3.0)
			if abriu:
				break
		check(abriu, "menu do Brasalisco chega do anfitrião")
		check(apertar("Domar"), "domar o Brasalisco")
		main.menu.close()
		check(await ate(func(): return main.doma.bicho == bra and p.montado, 10.0), "a doma do convidado começa na tela dele")
		var domou := false
		for tentativa in 5:
			if main.doma.bicho == null:
				# caiu: o bicho já comeu, é só pedir de novo
				await wait(1.0)
				p.global_position = bra.global_position + Vector3(1.2, 0.5, 0)
				await wait(0.5)
				p._interagir()
				if not await ate(func(): return main.menu.is_open and main.menu.title_label.text.contains("Brasalisco"), 3.0):
					continue
				apertar("Domar")
				main.menu.close()
				if not await ate(func(): return main.doma.bicho == bra, 5.0):
					continue
			domou = await PilotoDoma.jogar(main, bra)
			if domou:
				break
		print("DOMA clima no lugar: '", main.clima_em(p.global_position), "'")
		check(domou, "o convidado doma o Brasalisco se equilibrando")
		check(await ate(func(): return bra.dono == Rede.meu_id() and bra.domando == 0, 10.0), "Brasalisco domado aparece como do convidado")
		check(p.montado, "o convidado já sai montado")
		check(main.montarias.de(p.peer_id, true) == bra, "o convidado usa a velocidade e a sela da própria montaria")
		check(await ate(func(): return main.montarias.da_conta().has("brasalisco") and main.montarias.ativa_da_conta() == "brasalisco", 10.0), "o Brasalisco fica guardado na conta do convidado")
		check(await ate(func(): return Game.espacos_alforje(p) == 6, 10.0), "a bolsa do Brasalisco chega à tela do convidado")
		var leva: Array = Game.mochila(p).keys()
		if not leva.is_empty():
			var k: String = leva[0]
			var tinha := int(Game.mochila(p)[k]) + int(Game.alforje(p).get(k, 0))
			main.inventario.abrir("inventario")
			main.inventario._pedir("montaria", k, -1)
			check(await ate(func(): return int(Game.alforje(p).get(k, 0)) == tinha and not Game.mochila(p).has(k), 10.0), "o convidado passa material da mochila para a montaria")
			main.inventario.fechar()
		# troca no meio da partida, montado: a carga vai junto
		var antes := str(Game.carregado(p))
		Save.account["montarias"] = ["brasalisco", "tartaruga"]
		await wait(1.5)
		for troca in [["Cascudo", "tartaruga", 12], ["Brasalisco", "brasalisco", 6]]:
			p._pedir_montaria("trocar_montaria")
			check(await ate(func(): return main.menu.is_open and main.menu.title_label.text == "Suas montarias", 10.0), "o convidado abre a troca de montaria")
			check(apertar(troca[0]), "e escolhe %s" % troca[0])
			main.menu.close()
			check(await ate(func():
				var minha = main.montarias.de(p.peer_id, true)
				return minha != null and minha.especie == troca[1] and p.montado and Game.espacos_alforje(p) == troca[2] and main.montarias.ativa_da_conta() == troca[1], 10.0), "o convidado troca para %s sem descer" % troca[0])
		check(str(Game.carregado(p)) == antes, "e a carga dele continua inteira")
	# emotes e ping
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_emote(2)
	check(await ate(func(): return main.comunicacao.balao_de(p) != null, 10.0), "emote do convidado volta do anfitrião para ele mesmo")
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_ping(p.global_position + Vector3(3, 0, 0))
	check(await ate(func(): return main.comunicacao.pings.any(func(pg): return pg["quem"] == 1), 15.0), "marca do anfitrião aparece no convidado")
	await _barca(p)
	# casa do convidado
	if main.casas.ATIVO:
		main.casas.pedir("casa", ["barraca", Vector3(0, 0, 28), 0.0])
		check(await ate(func(): return main.casas.casa_de(Rede.meu_id()) != null, 10.0), "casa do convidado volta do anfitrião")
		check(String(Save.account.get("casa", {}).get("modelo", "")) == "barraca", "casa fica na conta do convidado")
		main.casas.pedir("movel", ["barril", Vector3(3, 0, 28), 0.0])
		check(await ate(func(): return main.casas.casa_de(Rede.meu_id())["moveis"].size() == 1, 10.0), "móvel do convidado")
	# XP chega do anfitrião e a árvore abre pelo Altar, na tela do convidado
	var P = main.ProgressaoScript
	check(await ate(func(): return P.xp_de("batedor") > P.xp_total(5), 15.0), "XP do anfitrião chega à conta do convidado")
	p.global_position = main.altar.global_position + Vector3(0, 0.5, 1.2)
	await wait(0.5)
	p._interagir()
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text == "Árvore de habilidades", 10.0), "Altar abre a árvore do convidado")
	check(apertar("aprender Braço Firme"), "aprender o primeiro nó")
	check(await ate(func(): return p.arvore == ["c1"] and Array(Save.account["partidas"][Rede.partida]["progresso"]["batedor"]["arvore"]) == ["c1"], 10.0), "a árvore fica na conta do convidado, na partida")
	main.menu.close()
	p.skill2_cd = 1000.0  # conferido no fim: vale a recarga que o anfitrião conta
	# Serraria do anfitrião aparece aqui e rende para o estoque de todos
	check(await ate(func(): return get_tree().get_nodes_in_group("structures").any(func(s_c): return s_c.kind == "serraria"), 15.0), "Serraria do anfitrião aparece no convidado")
	check(await ate(func(): return main.tempo.atual == "nevasca", 10.0), "a nevasca do anfitrião chega no convidado")
	check(await ate(func(): return main.clima.neve > 0.1, 20.0), "a neve se acumula no mapa do convidado")
	check(await ate(func(): return main.mascotes.tem("arauto") and main.mascotes.nos.has(-1), 10.0), "o convidado ganha o mascote que o anfitrião sorteou")
	check(await ate(func(): return main.mascotes.essencias("arauto") == 3 and main.mascotes.nos[-1].fase == 1, 10.0), "as essências ficam na conta do convidado e o mascote cresce")
	Save.account["mascotes"].append("silencio")
	# a Ruína Andante, tocada adiante, dá a Ruininha em 3% das vezes, e ela tomaria o lugar do Badalinho: esta conta já a tem
	Save.account["mascotes"].append("ruina")
	Save.account["essencias"]["silencio"] = 10
	main.lobby.definir_nome("Convidado Teste")
	check(await ate(func(): return main.player.nome_lobby == "Convidado Teste", 10.0), "o nome do convidado vai ao anfitrião e volta")
	check(await ate(func(): return get_tree().get_nodes_in_group("structures").any(func(s_t): return s_t.kind == "torre" and s_t.nivel_torre == 2), 10.0), "o nível da torre chega no convidado")
	# munição: o convidado vê o que há na torre e põe outra pela tela dela
	var tor_c = get_tree().get_nodes_in_group("structures").filter(func(s_t): return s_t.kind == "torre")[0]
	check(await ate(func(): return tor_c.mun_tipo == "raio" and tor_c.municao == 7, 10.0), "a munição da torre chega no convidado")
	p.global_position = tor_c.global_position + Vector3(-1.0, 0.5, -1.0)  # do outro lado há uma pedra que também atende ao F
	await wait(0.8)
	check(main._nearest_station(p) == tor_c, "a torre é o que está mais perto do convidado")
	p._interagir()
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text == "Torre-brasa", 10.0), "a tela da torre abre no convidado")
	check(apertar("Carregar: Munição de gelo"), "o convidado põe munição de gelo")
	check(await ate(func(): return tor_c.mun_tipo == "gelo" and tor_c.municao == 12 and int(Game.stock.get("mun_raio", 0)) == 7, 10.0), "a torre troca de munição e a de raio volta para o baú")
	main.menu.close()
	# o anfitrião pôs 5 de sal na mochila do convidado (parte pode já ter sido gasta em compras dele, ou ido para a montaria)
	check(await ate(func(): return int(Game.carregado(null).get("sal", 0)) >= 1, 10.0), "a mochila do convidado chega na tela dele")
	# Buscar: o mascote do convidado leva a carga dele ao Baú; quem decide é o anfitrião, e a viagem volta na fotografia
	var kg_pet: float = Game.peso(null)
	main.pets.pedir_buscar()
	check(await ate(func(): return Game.peso(null) < kg_pet and main.pets.estado(p.peer_id, "mascote") == "fora" and not main.mascotes.nos[-1].visible, 10.0), "o mascote do convidado leva a carga e some (%.1f kg)" % kg_pet)
	check(main.pets.volta_em(p) > 20.0 and not main.pets.tem(p, "arauto"), "o convidado sabe quanto falta para ele voltar")
	check(await ate(func(): return main.ruinas.ruinas["cinzas"]["acesos"][1] and main.ruinas.ruinas["cinzas"]["lumes"][1].get_node("Chama").visible, 10.0), "o lume aceso pelo anfitrião aparece no convidado")
	check(await ate(func(): return main.missoes.ativo() and main.missoes.texto().contains("/50") and main.missoes.atual["quem"] == "Ivo Malho", 10.0), "o pedido do Quadro chega no convidado")
	# frio e calor: a Geleira tira vida do convidado (o anfitrião calcula); o Ivo forja o traje
	var geleira_c: Vector3 = main.regioes[main.AREAS.size() + 2]["centro"]
	p.global_position = geleira_c + Vector3(10, 0.5, 0)
	var vida_g: float = p.health
	check(await ate(func(): return p.health < vida_g, 10.0), "o frio da Geleira tira vida do convidado")
	check(await ate(func(): return Game.total("escama") >= 2, 10.0), "escamas de geada chegam ao estoque do convidado")
	p.global_position = main.forge.global_position + Vector3(0, 0.5, 2.0)
	await wait(1.0)
	p._interagir()
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text.contains("Ivo"), 10.0), "Ivo abre de novo no convidado")
	check(apertar("Traje de Geada"), "forjar o Traje de Geada")
	check(await ate(func(): return p.traje == "traje_geada", 10.0), "Traje de Geada do convidado volta do anfitrião")
	main.menu.close()
	# bestiário: o Enfumado que o grupo derrubou conta também na conta do convidado
	check(await ate(func(): return main.bestiario.derrotas("enfumado") >= 1, 10.0), "Enfumado derrotado entra no bestiário do convidado")
	# perdida na névoa: o convidado resgata
	check(await ate(func(): return main.resgates.perdido == "bia" and main.resgates.nos["bia"].visible, 10.0), "Bia perdida aparece no convidado")
	p.global_position = main.resgates.perdido_pos + Vector3(0, 0.5, 1.2)
	# numa máquina lenta o anfitrião pode ainda ver o convidado longe no primeiro E
	for i in 4:
		await wait(1.0)
		p._interagir()
		if await ate(func(): return main.resgates.tem("bia"), 2.5):
			break
	check(await ate(func(): return main.resgates.tem("bia") and main.resgates.nos["bia"].global_position.distance_to(main.resgates.PESSOAS["bia"]["pos"]) < 0.1, 10.0), "Bia resgatada se muda para a vila no convidado")
	main.menu.close()
	# a andarilha rara: aparece, anda e atende o E do convidado
	var ra = main.ruina_andante
	check(await ate(func(): return ra.ativa and ra.visible, 10.0), "a Ruína Andante aparece no convidado")
	var de_ra: Vector3 = ra.global_position
	check(await ate(func(): return ra.global_position.distance_to(de_ra) > 1.0, 10.0), "a Ruína Andante anda no convidado")
	var tocou := false
	for tentativa in 5:
		p.global_position = ra.global_position + Vector3(0.8, 0.5, 0)
		await wait(0.6)
		p._interagir()
		tocou = await ate(func(): return ra.tocaram.has(Rede.meu_id()), 2.0)
		if tocou:
			break
	check(tocou and ra.texto_prompt() == "O sino rachado ainda vibra", "o convidado toca o sino rachado")
	# masmorra: desce na Fenda que o anfitrião abriu
	check(await ate(func(): return main.masmorra.aberta() and main.masmorra.entrada.visible, 15.0), "Fenda na Névoa aparece no convidado")
	p.global_position = main.masmorra.entrada_pos + Vector3(0, 0.5, 0)
	await wait(1.0)
	p._interagir()
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text == "Fenda na Névoa", 10.0), "menu da Fenda chega do anfitrião")
	check(apertar("Descer"), "descer na Fenda")
	check(await ate(func(): return main.masmorra.dentro(p.global_position), 10.0), "anfitrião leva o convidado para a caverna")
	check(await ate(func(): return main.inimigos_rede.values().any(func(e): return is_instance_valid(e) and e.kind in ["guardiao", "besouro_raiz", "escoria", "escorpiao_sal", "sapo_badalo"]), 10.0), "chefe da Fenda aparece no convidado")
	await _foto("coop_convidado")
	check(await ate(func(): return main.is_night, 20.0), "noite chega do anfitrião")
	var voltou: bool = await ate(func(): return not main.pets.leva.is_empty() and main.mascotes.nos[-1].visible, 10.0)
	if not voltou:
		print("  (leva %s, viagens %s, mascote %s, some %s, noite a %.1f s do fim)" % [main.pets.leva, main.pets.viagens, p.mascote, not main.mascotes.nos[-1].visible, main.phase_left])
	check(voltou, "o Badalinho do convidado volta e diz a ele de que lado vem a leva")
	check(await ate(func(): return p.skill2_cd > 100.0 and p.skill2_cd < 510.0, 10.0), "a recarga da R, adiantada por um abate, chega do anfitrião")
	check(await ate(func(): return not main.masmorra.dentro(p.global_position) and not main.masmorra.aberta(), 10.0), "anoitecer fecha a Fenda e tira o convidado")
	check(await ate(func(): return not ra.ativa and not ra.visible, 10.0), "a Ruína Andante vai embora no convidado ao anoitecer")
	check(await ate(func(): return main.evento == "calmaria", 10.0), "evento aleatório chega do anfitrião")
	check(await ate(func(): return is_equal_approx(main.raio_nevoa, main.OUTER_DIST + 60.0), 10.0), "névoa que sobe chega ao convidado")
	check(await ate(func(): return main.dificuldade == "sino_rachado", 10.0), "dificuldade chega ao convidado")
	check(await ate(func(): return main.desafio.ativo and main.desafio.semana == "2026-S49" and main.desafio.regras == main.DesafioScript.regras_de("2026-S49"), 10.0), "Desafio da Semana do anfitrião chega ao convidado")
	check(await ate(func(): return main.caravana.estado == "chegando" and main.tobias.visible and Vector2(main.tobias.global_position.x, main.tobias.global_position.z).length() > 60.0, 10.0), "a barca do Tobias aparece no mar para o convidado")
	check(await ate(func(): return main.pistas.na_conta(), 15.0), "o pedaço de bronze que o anfitrião comprou fica também na conta do convidado")
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text == "Bênção do Sino", 15.0), "votação de bênção chega ao convidado")
	var botoes: Array = main.menu.list.get_children().filter(func(b): return b is Button)
	if botoes.size() > 1:
		botoes[1].pressed.emit()
	check(await ate(func(): return main.bencaos.size() == 1, 15.0), "bênção escolhida chega ao convidado")
	check(await ate(func(): return main.sem_fim and main.day == 21 and main.state == "playing", 15.0), "Modo Sem Fim chega ao convidado")
	check(main.texto_dia().contains("Sem Fim"), "convidado vê o Modo Sem Fim no topo")
	check(await ate(func(): return main.vila_sob_ataque() and get_tree().get_nodes_in_group("portoes")[1].desabado, 10.0), "o ataque de dia e o portão desabado chegam ao convidado (%d)" % main.ataque_de_dia)
	check(await ate(func(): return main.hud.boss_box.visible and main.hud.boss_nome.text == "Carapaçu de Fogo" and main.hud.boss_barra.max_value > 1.0, 10.0), "barra do colosso (nome e vida) aparece no convidado")
	check(main.inimigos_rede.values().any(func(e): return is_instance_valid(e) and e.is_colossus and e.variante == "fogo" and e.modelo.has_node("PeleElemental")), "o Carapaçu de Fogo chega ao convidado com a pele do elemento")
	check(await ate(func(): return p.males.has("fogo") and p.has_node("Estado_fogo"), 12.0), "o ataque dele deixa o convidado em chamas também na tela dele")
	check(await ate(func(): return main.inimigos_rede.values().any(func(e): return is_instance_valid(e) and e.is_colossus and e.fase == 2 and e.visual.has_node("AuraFase2")), 20.0), "a fúria do Carapaçu chega ao convidado")
	check(await ate(func(): return main.has_node("ColossoCaido"), 15.0), "o convidado vê o Carapaçu morrer do jeito dele")
	check(await ate(func(): return not main.vila_sob_ataque(), 15.0), "o fim do ataque chega ao convidado")
	check(await ate(func(): return "tenaz_carapacu" in [p.weapon_id, p.arma_b], 15.0), "a arma do chefe sorteada para o convidado aparece com ele")
	check(await ate(func(): return main.colosso_da_vez() != null and main.colosso_da_vez().kind == "sentinela" and main.hud.boss_box.visible and main.hud.boss_nome.text.begins_with("Sentinela"), 15.0), "na Arena, a barra de vida da Sentinela aparece no convidado")
	check(await ate(func():
		var s = main.colosso_da_vez()
		return s != null and s.kind == "sentinela" and s.fase == 2 and s.visual.has_node("AuraFase2"), 15.0), "a fúria da Sentinela chega ao convidado")
	check(await ate(func(): return main.hud.boss_nome.text == "O Silêncio" and main.hud.boss_fase.text == "ATO 2/3" and get_tree().get_nodes_in_group("anchors").filter(func(an): return an.tipo == "mudo").size() == 3, 20.0), "Silêncio no ato 2 e os três Sinos Mudos aparecem no convidado")
	check(await ate(func(): return get_tree().get_nodes_in_group("players").any(func(j): return j != p and j.corpo != null and j.corpo.acao.begins_with("reergue")), 35.0), "o convidado vê o anfitrião ajoelhado reerguendo")
	check(await ate(func(): return p.revivido_n == 1 and not p.dead, 35.0), "o anfitrião levanta o convidado e ele volta onde caiu")
	check(await ate(func(): return not main.diario.ultimo.is_empty() and main.diario.ultimo["jogadores"].size() == 2, 20.0), "o diário da temporada chega ao convidado")
	if not main.diario.ultimo.is_empty():
		var meu_di: Array = main.diario.ultimo["jogadores"].filter(func(j): return j["nome"] == "Convidado Teste")
		check(meu_di.size() == 1 and int(meu_di[0]["est"]["dano"]) > 0, "o convidado vê o próprio dano no diário")
		var tela_c = main.diario.tela
		tela_c.abrir(main.diario.ultimo)
		tela_c.pular()
		await wait(0.2)
		var ganho_c := int(tela_c._meu.get("xp_fim", 0)) - int(tela_c._meu.get("xp_ini", 0))
		check(tela_c.aberta and tela_c.oficio_l.text == "Batedor" and ganho_c > 0 and tela_c.xp_l.text == "+%d XP" % ganho_c and tela_c.grupo_caixa.visible, "a tela do fim abre no convidado com o XP dele (+%d) e o grupo" % ganho_c)
		await _foto_cli("fim_temporada_convidado")
		tela_c.fechar()
	check(await ate(func(): return get_tree().get_nodes_in_group("fontes").size() > 0 or p.weapon_id == "maca_fonte", 15.0), "a fonte da Nascente (ou a Maça) aparece no convidado")
	check(int(Save.account.get("lascas", 0)) >= main.loja.lascas_da_temporada(main.diario.ultimo), "o convidado ganha Lascas de Sino no fim da temporada")
	check(main.conquistas.tem("vitoria") and main.conquistas.tem("colossos3") and not main.conquistas.tem("intocavel"), "o convidado ganha as conquistas da vitória (e não a de nunca cair)")
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_emote(FIM_DA_PARTE)


func _fim() -> void:
	print("")
	Rede.sair()
	if failures.is_empty():
		print("COOP CLIENTE OK")
		get_tree().quit(0)
	else:
		print("COOP CLIENTE FALHOU: ", ", ".join(failures))
		get_tree().quit(1)


func _foto_cli(nome: String) -> void:
	var pasta := OS.get_environment("FOTO_DIR")
	if pasta == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
