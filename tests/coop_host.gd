## Teste do coop, lado do anfitrião. Roda junto com tests/coop_cliente.tscn (ver tests/coop.sh).
## Como no jogo: a sala abre no lobby, a partida começa dali e no fim os dois voltam para ele. A cada troca de cena esta
## cena recarrega (Rede.ir_para), e `_ready` vê em que parte está.
extends Node

const PORTA := 24690

var main
static var failures: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(560.0, true, false, true).timeout.connect(func():
		print("COOP HOST FALHOU: tempo esgotado")
		get_tree().quit(2))
	if not Game.partida.is_empty():
		main = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		_run.call_deferred()
		return
	var de_volta := Rede.host()
	if not de_volta:
		_conta()
	var lobby = load("res://scenes/lobby.tscn").instantiate()
	add_child(lobby)
	if de_volta:
		_de_volta.call_deferred(lobby)
	else:
		_sala.call_deferred(lobby)


func _conta() -> void:
	Save.season_path = "user://teste_coop_temporada.json"
	Save.account_path = "user://teste_coop_conta_host.json"
	Save.delete_season()
	for k in ["progresso", "partidas", "feitos", "xp_conta", "bagagem"]:
		Save.account.erase(k)
	Save.account["classes"] = ["fundidor"]
	Save.account["oficio"] = "fundidor"
	Save.account["mods_ativos"] = []
	Save.account.erase("casa")
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_04", "cor": "preto", "pele": "pele3"}
	Save.account.erase("resgatados")
	Save.account.erase("bestiario")


## No lobby: abre a sala, o convidado aparece no palco, troca de capa, acena, fala e fica pronto. Daí o JOGAR.
func _sala(lobby) -> void:
	lobby.porta = PORTA
	check(lobby.abrir_sala(), "anfitrião abre a sala")
	print("HOST pronto")
	var gestos: Array = []
	var falas: Array = []
	Rede.sala.acenou.connect(func(id, qual): gestos.append([id, qual]))
	Rede.sala.recado.connect(func(texto, tipo): falas.append(tipo + "|" + texto))
	check(await ate(func(): return Rede.sala.quantos() == 2, 120.0), "o convidado entra na sala")
	if Rede.sala.quantos() < 2:
		_fim()
		return
	var id: int = Rede.sala.membros.keys().filter(func(i): return i != 1)[0]
	check(lobby.palco.bonecos.has(id) and lobby.palco.bonecos[id].personagem == "f;cabelo_09;loiro;pele4;barba_06;bigode_08;marca_06;rosto_08;cabeca_07;olhos_05;orelhas_06;pescoco_04;ametista;bronze" and lobby.palco.bonecos[id].oficio == "batedor", "o personagem dele aparece no palco, com os adornos e a classe")
	check(Rede.sala.faltam() == [id], "a sala espera o convidado se preparar")
	check(await ate(func(): return lobby.palco.bonecos[id].capa == "capa_vinho", 20.0), "a capa que o convidado veste aparece ao vivo")
	check(await ate(func(): return [id, 1] in gestos and falas.has("fala|Convidado Teste: vamos!"), 20.0), "o gesto e a fala do convidado chegam")
	lobby.escolher_dificuldade("chama_firme")
	check(await ate(func(): return Rede.sala.faltam().is_empty(), 20.0), "o convidado avisa que está pronto")
	lobby.jogar()
	check(lobby.comecando, "com todos prontos, JOGAR começa sem perguntar")


## A partida acabou para os dois: a sala continua inteira no lobby.
func _de_volta(lobby) -> void:
	check(lobby.no_lobby() and Rede.sala.quantos() == 2 and Rede.sala.faltam().size() == 1, "de volta ao lobby, a sala continua com os dois, e ninguém está pronto")
	var id: int = Rede.sala.membros.keys().filter(func(i): return i != 1)[0]
	check(await ate(func(): return bool(Rede.sala.membros.get(id, {}).get("pronto", false)), 60.0), "o convidado também voltou e responde")
	check(await ate(func(): return Rede.sala.quantos() == 1 and lobby.palco.bonecos.size() == 1, 40.0), "o convidado sai da sala e o personagem dele some do palco")
	_fim()


func check(cond: bool, what: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + "[host] " + what)
	if not cond:
		failures.append(what)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## Espera `cond` ficar verdadeira (até `limite` segundos).
func ate(cond: Callable, limite: float) -> bool:
	var t := 0.0
	while not cond.call() and t < limite:
		await wait(0.1)
		t += 0.1
	return cond.call()


func _run() -> void:
	check(await ate(func(): return not main.preparo, 300.0) and not Rede.convidados().is_empty(), "o sino toca sozinho quando os dois montaram o mundo")
	check(main.player.oficio == "fundidor" and main.player.nivel == 1 and main.day == 1, "o anfitrião começa com a classe do lobby, no nível 1")
	main.menu.close()
	main.phase_left = 999.0
	for k in ["madeira", "pedra", "brasa", "sal"]:
		Game.add(k, 30)
	check(await ate(func(): return main.remotos.size() == 1, 30.0), "convidado entra e ganha um personagem")
	if main.remotos.is_empty():
		_fim()
		return
	check(await ate(func(): return not main.remotos.is_empty() and String(main.remotos.values()[0].personagem) == "f;cabelo_09;loiro;pele4;barba_06;bigode_08;marca_06;rosto_08;cabeca_07;olhos_05;orelhas_06;pescoco_04;ametista;bronze", 20.0), "convidado aparece com o personagem criado dele (corpo, cabelo, cores, bigode e adornos)")
	var c = main.remotos.values()[0]
	check(await ate(func(): return c.oficio == "batedor" and c.nivel == 5, 20.0), "o convidado chega com o ofício e o nível da conta dele")
	check(await ate(func(): return Util_dist(c.alvo_pos, c.spawn_point) > 1.5, 20.0), "posição do convidado chega ao anfitrião")
	var xp_h: int = main.ProgressaoScript.xp_de("fundidor")
	main.progressao.dar_xp_todos(100)
	check(main.ProgressaoScript.xp_de("fundidor") >= xp_h + 100, "XP para o anfitrião (e o do convidado vai pela rede)")
	# Frasco de Brasa do convidado: o anfitrião cura
	c.health = c.max_health * 0.3
	c.frasco = 3
	main._executar_acao(c, c.peer_id, "frasco", [])
	check(c.health > c.max_health * 0.65 and c.frasco == 2, "Frasco de Brasa do convidado cura no anfitrião")
	# produtora do grupo: o convidado vê a Serraria e o estoque que ela rende
	main.bell.level = 2
	Game.add("madeira", 60)
	Game.add("pedra", 8)
	check(main.try_build("serraria", Vector3.ZERO, Vector3.FORWARD), "anfitrião ativa a Serraria")
	main.tempo.definir("nevasca")
	Game.add("pedra", 6)
	Game.add("brasa", 2)
	check(main.try_build("torre", Vector3(-29, 0, 8), Vector3.FORWARD), "anfitrião ergue uma torre")
	main.set_torres(2)
	# munição: a de raio está na torre; o convidado põe a de gelo, que o anfitrião deixou no baú
	var tor_c = get_tree().get_nodes_in_group("structures").filter(func(s): return s.kind == "torre")[0]
	tor_c.definir_municao("raio", 7)
	Game.add("mun_gelo", 12)
	# mochila do convidado: o que ele colhe fica com ele e chega na tela dele
	Game.coletar(c, "sal", 5)
	for id_mc in Rede.convidados():
		Rede.sinal.rpc_id(id_mc, "mascote", 1, ["arauto"])
		for i in 3:
			Rede.sinal.rpc_id(id_mc, "vitoria_pet", 1, ["arauto", true, false])  # repetido: uma essência cada
	main.ruinas.acender("cinzas", 1)
	main.ruinas.ruinas["cinzas"]["resta"] = 900.0  # o convidado só confere bem depois (a doma leva um tempo): o lume não pode apagar antes
	main.missoes.atual = {"tipo": "cacar", "quem": "Ivo Malho", "alvo": "inimigos", "qtd": 50, "prog": 3, "feita": false, "brasa": 9, "extra": "sal", "extra_qtd": 4}
	main._material_do_chefe("carapacu")
	# com 2 jogadores as obras da vila custam +50% (main.custo_vila): sobra para o traje do convidado
	Game.add("madeira", 40)
	Game.add("sal", 16)
	Game.add("pele_neve", 3)
	await wait(0.5)
	var brasa0 := _toda("brasa")
	var e = main._make_enemy("enfumado", c.global_position + c.facing * 1.6 + Vector3(0, 0.3, 0))
	e.set_physics_process(false)
	e.stun(60.0, "fundidor")  # o Fundidor (anfitrião) atordoa; o Batedor (convidado) aproveita
	var alvo_funda = main._make_enemy("bruto", Vector3(5, main.altura(Vector3(5, 0, 100)) + 0.3, 100))
	alvo_funda.set_physics_process(false)
	alvo_funda.max_health = 1e5
	alvo_funda.health = 1e5
	var combos0: int = main.combos_feitos
	var eid: int = e.get_instance_id()
	# os vigias e a vila também batem nele: até o convidado acertar o primeiro golpe, ele não perde vida
	# (numa máquina lenta ele caía antes de aparecer no convidado)
	var cheia: float = e.health
	check(await ate(func():
		if not is_instance_id_valid(eid):
			return true
		if float(c.diario["dano"]) <= 0.0:
			e.health = cheia
		return false, 60.0), "golpes do convidado derrubam um Enfumado no anfitrião")
	check(main.bestiario.derrotas("enfumado") >= 1, "Enfumado derrotado entra no bestiário do anfitrião")
	check(main.combos_feitos > combos0, "combo Tiro Certeiro entre anfitrião (Fundidor) e convidado (Batedor)")
	check(await ate(func(): return _toda("brasa") > brasa0, 10.0), "brasa do Enfumado cai e alguém pega")
	check(await ate(func():
		# os monstros da Ruína do Sino Velho passam por ali e roubariam a mira
		for m in get_tree().get_nodes_in_group("enemies"):
			if m != alvo_funda and Util_dist(m.global_position, alvo_funda.global_position) < 25.0:
				print("HOST tira do campo de tiro: ", m.kind, " a ", Util_dist(m.global_position, alvo_funda.global_position), " m")
				m.queue_free()
		return alvo_funda.mark_left > 0.0, 40.0), "a funda mirada do convidado marca o alvo no anfitrião")
	check(await ate(func(): return c.arma_b == "machado_pedra", 60.0) and c.weapon_id == "funda_batedor", "convidado compra arma com o Ivo: vai para a secundária, e a da classe fica na mão (%s)" % c.weapon_id)
	alvo_funda.queue_free()  # só agora: antes disso o convidado ainda pode não ter visto o dano nele
	check(await ate(func(): return get_tree().get_nodes_in_group("structures").size() > 0, 20.0), "convidado constrói um muro")
	check(await ate(func(): return _toda("peixe") + _toda("enguia") >= 1, 30.0), "peixe pescado pelo convidado vai para a mochila dele")
	check(await ate(func(): return main.get_tree().get_nodes_in_group("portoes").any(func(g): return g.aberto), 40.0), "convidado abre um portão com E")
	Game.add("peixe", 2)
	main.pesca.cozinhar("caldo")
	check(main.player.refeicao == "caldo" and c.refeicao == "caldo", "banquete vale para o anfitrião e o convidado")
	main.montarias.livres[c.peer_id] = ["brasalisco", "tartaruga"]  # o nível para montar é conferido no smoke
	c.escudo_left = 120.0  # o convidado confere o ícone no HUD dele
	check(await ate(func():
		# sem monstros em volta do convidado: eles assustam o bicho e batem em quem está na sela
		for m in get_tree().get_nodes_in_group("enemies"):
			if Util_dist(m.global_position, c.global_position) < 40.0:
				m.queue_free()
		return c.montado and main.montarias.de(c.peer_id, true) != null, 150.0), "convidado doma e monta um Brasalisco")
	check(main.montarias.conta_de(c.peer_id)["ativa"] == "brasalisco" and Game.espacos_alforje(c) == 6, "a montaria do convidado entra na conta dele e abre a bolsa")
	check(await ate(func(): return main.comunicacao.balao_de(c) != null and main.comunicacao.balao_de(c).text == "Vamos!", 20.0), "emote do convidado aparece no anfitrião")
	check(await ate(func(): return main.comunicacao.pings.any(func(pg): return pg["quem"] == c.peer_id), 10.0), "marca do convidado aparece no anfitrião")
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_ping(main.player.global_position + Vector3(4, 0, 0))
	# barca: o convidado atravessa até a Geleira; o anfitrião, da vila, vê ele a bordo e do outro lado
	Game.unlocks["balsa:gelo"] = true
	check(await ate(func(): return main.travessia.bordo_de(c) == "gelo", 40.0), "o anfitrião vê o convidado a bordo da barca")
	check(await ate(func(): return main.travessia.ilhas["gelo"]["viaja"], 30.0), "a barca parte com o convidado")
	check(await ate(func(): return main.travessia.bordo_de(c) == "" and main.relevo.ilha_de(c.global_position) != null, 60.0), "o convidado chega à Geleira de barca")
	# um veterano da Geleira ao lado do convidado, que confere a aura e o gesto na tela dele
	var vet = main._make_enemy("cuspidor_geada", c.global_position + Vector3(4, 0, 0), "gelo")
	vet.set_physics_process(false)
	await wait(1.5)
	Rede.a_todos(&"efeito", ["gesto_terra", vet.global_position, [vet.get_instance_id(), 1.2]])
	main.impactos.efeito("elemento", vet.global_position, ["lanca", 1.6, 0.9, 0.9])
	get_tree().create_timer(12.0).timeout.connect(vet.queue_free)
	if main.casas.ATIVO:
		check(await ate(func(): return main.casas.casa_de(c.peer_id) != null and main.casas.casa_de(c.peer_id)["moveis"].size() == 1, 20.0), "convidado ergue a casa e põe um móvel")
	# só agora, longe da hora de domar o Brasalisco (a Bia perto dele roubaria o E)
	main.resgates.aparecer("bia", 0, false)
	check(main.ruina_andante.surgir(), "a Ruína Andante surge no anfitrião")
	main.masmorra.abrir()
	var pet_c := {"levou": false}
	check(await ate(func():
		if main.pets.estado(c.peer_id, "mascote") == "fora" and not main.mascotes.nos[c.peer_id].visible:
			pet_c["levou"] = true
		# um guarda da região que passe perto da Bia impede o resgate: aqui ele sai de cena
		var guarda = main.resgates.inimigo_perto() if main.resgates.perdido == "bia" else null
		if guarda != null:
			print("  (tirando de perto da Bia: ", guarda.kind, ")")
			guarda.global_position += Vector3(60, 0, 60)
		return main.masmorra.dentro(c.alvo_pos), 40.0), "convidado desce na Fenda na Névoa")
	check(pet_c["levou"] and main.pets.estado(1, "mascote") == "", "o anfitrião vê o mascote do convidado sair com a carga")
	check(c.mascote_fase == 1 and main.mascotes.nos[c.peer_id].fase == 1, "e vê que ele cresceu")
	check(main.mascotes.prontos_de(c.peer_id) == ["silencio"], "o anfitrião sabe qual mascote do convidado pode fazer a prova final")
	check(c.arvore == ["c1"], "árvore do convidado chega ao anfitrião (Braço Firme)")
	# a R do convidado adiantada por um abate (Sombra da Névoa, Rei da Caçada) chega pela fotografia
	c.skill2_cd = 600.0
	c.adiantar_r(100.0)
	check(c.traje == "traje_geada" and c.trajes == ["traje_geada"], "convidado forja o Traje de Geada com o Ivo")
	check(main.resgates.tem("bia") and Array(Save.account.get("resgatados", [])).has("bia"), "convidado resgata a Bia, que fica na conta do anfitrião")
	check(main.ruina_andante.tocaram.has(c.peer_id), "o convidado toca o sino da Ruína Andante")
	await wait(3.0)  # o convidado confere o Guardião antes do anoitecer fechar a Fenda
	await _foto("coop_anfitriao")
	main.pets.encerrar(c.peer_id)  # o Badalinho do convidado já voltou, para avisar da primeira leva
	main.phase_left = 0.01
	check(await ate(func(): return main.is_night, 5.0), "anoitece")
	main.definir_evento("calmaria")
	main.avancar_nevoa(main.OUTER_DIST + 60.0)
	main.dificuldade = "sino_rachado"
	main.desafio.ativar("2026-S49")
	# Caravana do Sal: começa a escolta (mesmo à noite, só para o teste)
	main.caravana.dia_iniciado = -1
	main.caravana.iniciar()
	# o pedaço de bronze do Tobias, comprado por um, vai para a conta de todos
	Game.unlocks[main.pistas.CHAVE] = true
	# Bênção do Sino: os dois votam; com empate, sorteia entre as duas votadas
	main.votacao.abrir()
	var ops: Array = main.votacao.opcoes.duplicate()
	main.votacao.votar(1, 0)
	check(main.votacao.ativa(), "votação espera o voto do convidado")
	check(await ate(func(): return main.bencaos.size() == 1, 20.0), "votação termina com os dois votos")
	check(main.bencaos.size() == 1 and main.bencaos[0] in [ops[0], ops[1]], "bênção vencedora é uma das votadas")
	# Modo Sem Fim: o anfitrião segue depois da vitória (estado forçado só para o teste)
	# três monstros da noite sobram: de dia continuam atacando, e derrubam um portão
	var pt = get_tree().get_nodes_in_group("portoes")[1]
	for i in 3:
		main._make_enemy("enfumado", pt.global_position + pt.dir * (4.0 + i))
	main.state = "won"
	main.day = 20
	main.continuar_sem_fim()
	check(main.sem_fim and main.day == 21, "anfitrião segue no Modo Sem Fim")
	check(main.vila_sob_ataque() and main.spawn_queue == 0, "quem sobrou da noite continua atacando de dia (%d)" % main.ataque_de_dia)
	pt.take_damage(99999.0, main.atacantes()[0])
	check(pt.desabado, "portão sem vida desaba inteiro com monstro comum")
	# HUD do colosso no convidado: o anfitrião chama um colosso por uns segundos e tira
	main._spawn_boss("carapacu", 0, "fogo")
	check(await ate(func(): return is_instance_valid(main.colossus) and main.hud.boss_box.visible, 5.0), "barra do colosso no topo do anfitrião")
	# os ataques da variante elemental saem daqui, aparecem no convidado e deixam nele o efeito do elemento
	if c.dead:
		c._respawn()
	c.health = c.max_health
	main.colossus.global_position = c.global_position + Vector3(0, 0.5, -9.0)
	main.colossus.elementais.usar("erupcoes", c)
	check(await ate(func():
		# os bichos bravos daquela terra derrubavam o convidado antes do golpe, e quem está caído não pega fogo
		for m in get_tree().get_nodes_in_group("enemies"):
			if m != main.colossus and not m.is_queued_for_deletion() and Util_dist(m.global_position, c.global_position) < 40.0:
				print("HOST tira de perto do colosso: ", m.kind, " a ", Util_dist(m.global_position, c.global_position), " m")
				m.queue_free()
		return c.males.has("fogo"), 8.0), "o ataque do Carapaçu de Fogo põe o convidado em chamas")
	# conjunto próprio: um golpe, a concha que quebra, a fúria e a morte acontecem aqui e chegam ao convidado
	var car = main.colossus
	await ate(func(): return car.livre(), 8.0)
	car.luta.comecar("martelo", c, false)
	await wait(0.5)
	car.shell_hp = 1.0
	car.take_hit(20.0, null)
	check(car.shell_hp <= 0.0, "a concha do Carapaçu quebra")
	car.take_hit(car.health - car.max_health * 0.45, null)
	check(car.fase == 2 and car.shell_hp > 0.0, "com metade da vida o Carapaçu se enfurece e refaz meia concha")
	check(await ate(func(): return car.visual.has_node("AuraFase2"), 8.0), "a fúria dele estoura e fica no corpo")
	await wait(1.5)
	for lig in car.died.get_connections():
		car.died.disconnect(lig["callable"])  # sem prêmio nem votação: aqui só interessa ele cair
	car.shell_hp = 0.0
	car.health = 1.0
	car.take_hit(50.0, null)
	check(await ate(func(): return main.has_node("ColossoCaido"), 3.0), "o Carapaçu morre do jeito dele")
	await wait(1.0)
	if is_instance_valid(main.colossus):
		main.colossus.queue_free()
	main.colossus = null
	for at in main.atacantes():
		at.take_hit(99999.0, null)
	# Arena: o convidado entra sozinho na da Sentinela; a barra de vida, a fase e a fúria do guardião chegam a ele
	if c.dead:
		c._respawn()
		await wait(0.5)  # a volta dele chega primeiro ao convidado: senão ela desfaz a ida para a Arena
	c.health = c.max_health
	# a arma do chefe vai para quem está perto dele: aqui só o convidado
	var forja0: int = main.oficinas["ivo"]
	main.oficinas["ivo"] = 3
	var onde_eu: Vector3 = main.player.global_position
	main.player.global_position = c.global_position + Vector3(0, 0, 60.0)
	var linha: String = main.entregar_do_chefe("tenaz_carapacu", c.global_position)
	main.player.global_position = onde_eu
	main.oficinas["ivo"] = forja0
	main.aviso_para_todos(linha, false)
	check(await ate(func(): return "tenaz_carapacu" in [c.weapon_id, c.arma_b], 5.0) and linha.begins_with(c.nome_lobby), "a arma do chefe vai para o convidado que está perto (%s; caído: %s)" % [linha, c.dead])
	var fora_da_arena: Vector3 = c.global_position
	for i_a in 3:
		Game.unlocks["encaixe:sino:%d" % i_a] = true
	Game.unlocks.erase("arena:sino")
	main.exploracao.entrar(c, "sino")
	var sen = main.exploracao.chefes.get("sino")
	check(is_instance_valid(sen) and sen.kind == "sentinela" and main.colosso_da_vez() == null, "a Sentinela acorda para o convidado, e o anfitrião, lá fora, não a vê na barra")
	await wait(2.5)
	sen.take_hit(sen.health - sen.max_health * 0.45, null)
	check(await ate(func(): return sen.fase == 2 and sen.visual.has_node("AuraFase2"), 8.0), "a Sentinela se enfurece na Arena")
	await wait(1.5)
	main.exploracao._teleportar(c, fora_da_arena)
	main.exploracao.chefes.erase("sino")
	sen.queue_free()
	# chefe final no coop: o Silêncio ganha vida pelo convidado, e o ato 2 (Sinos Mudos) chega ao convidado
	await wait(0.5)
	main._spawn_boss("silencio", 0)
	var sil = main.colossus
	var esperado: float = float(sil.KINDS["silencio"]["vida"]) * float(main.dif()["vida"]) * main.escala_sem_fim() * (1.0 + sil.SILENCIO_COOP)
	check(is_instance_valid(sil) and absf(sil.max_health - esperado) < 1.0, "Silêncio com +35%% de vida pelo convidado (%d de %d)" % [int(sil.max_health), int(esperado)])
	sil.shield = 0
	sil.take_hit(sil.health - sil.max_health * 0.6, null)
	check(sil.fase == 2 and get_tree().get_nodes_in_group("anchors").filter(func(an): return an.tipo == "mudo").size() == 3, "ato 2 do Silêncio: três Sinos Mudos no anfitrião")
	await wait(6.0)
	if is_instance_valid(main.colossus):
		main.colossus.queue_free()
	main.colossus = null
	main._silence(false)
	# levantar aliado: o convidado cai e o anfitrião segura E perto dele
	main.menu.close()
	# os servos da Fenda e o Silêncio podem ter derrubado o convidado antes: o teste é do tempo de
	# volta de quem cai agora, então ele começa de pé
	if c.dead:
		print("  (convidado já estava caído, volta em %.1f s; levantando antes do teste)" % c.respawn_left)
		c._respawn()
		await wait(0.5)
	c.esquiva_left = 0.0
	c.take_damage(99999.0)
	check(c.dead and c.respawn_left > 10.0, "convidado cai e espera mais tempo no coop")
	var onde_caiu: Vector3 = c.global_position
	main.player.global_position = onde_caiu + Vector3(1.0, 0.5, 0)
	await wait(0.3)
	Input.action_press("interact")
	check(await ate(func(): return not c.dead, 6.0), "anfitrião segura E e levanta o convidado")
	Input.action_release("interact")
	# o caldo do banquete cura aos poucos: num quadro lento a vida já passou um pouco da metade
	check(c.health > 1.0 and c.health <= c.max_health * 0.58 and Util_dist(c.global_position, onde_caiu) < 1.0, "convidado levanta onde caiu, com metade da vida (%.0f de %.0f, a %.2f m)" % [c.health, c.max_health, Util_dist(c.global_position, onde_caiu)])
	check(int(main.player.diario["salvos"]) == 1, "levantar conta como aliado salvo")
	check(float(c.diario["dano"]) > 0.0 and float(c.diario["obras"]) >= 1.0, "o diário do anfitrião anota o dano e as obras do convidado")
	# Suprema da Maça da Fonte Morna no convidado: a fonte cura ele aqui e aparece lá
	c.weapon_id = "maca_fonte"
	c.apply_loadout()
	c.furia = Game.SUPREMA_GOLPES
	c.suprema_cd = 0.0
	c.health = c.max_health * 0.3
	var vida_fc: float = c.health
	check(main.PlayerScript.HabArma.usar(c, true), "convidado solta a Nascente")
	check(await ate(func(): return c.health > vida_fc + 5.0, 5.0), "a Nascente cura o convidado")
	main.diario.fechar(true, 21, 5)
	check(main.diario.ultimo["jogadores"].size() == 2, "diário fecha com os dois jogadores")
	check(main.diario.ultimo["jogadores"].all(func(j): return int(j.get("xp", 0)) > 0), "o fim da temporada leva o XP de cada jogador")
	check(c.capa == "capa_vinho" and c.pintura == "pintura_cobre" and not c.capa_parts.is_empty(), "a capa e a pintura do convidado aparecem no anfitrião")
	check(c.conjunto == "rastreador" and c._veste == "rastreador" and c.modelo.find_child("Pele_rastreador", true, false) != null, "e o conjunto visual dele também, por cima da armadura")
	check(c.titulo == "Veterano de Vaurel" and c.nome_placa != null and c.nome_placa.text.contains("«Veterano de Vaurel»"), "o título do convidado aparece em cima dele no anfitrião")
	# o convidado ainda confere o fim da temporada dele: avisa pelo gesto quando acabou
	check(await ate(func(): return main.comunicacao.balao_de(c) != null and main.comunicacao.balao_de(c).text == "Valeu!", 60.0), "o convidado termina a parte dele")
	Rede.voltar_ao_lobby()


func _foto(nome: String) -> void:
	var pasta := OS.get_environment("FOTO_DIR")
	if pasta == "":
		return
	await wait(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


func Util_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Baú da Vila + mochilas de todos + o que está no chão.
func _toda(k: String) -> int:
	var n := int(Game.stock.get(k, 0))
	for id in Game.mochilas:
		n += int(Game.mochilas[id].get(k, 0))
	for id in main.drops.drops:
		if main.drops.drops[id]["tipo"] == k:
			n += int(main.drops.drops[id]["qtd"])
	return n


func _fim() -> void:
	print("")
	if failures.is_empty():
		print("COOP HOST OK")
		get_tree().quit(0)
	else:
		print("COOP HOST FALHOU: ", ", ".join(failures))
		get_tree().quit(1)
