## Teste do mundo mais vivo (moradores com ofício, vila que muda, bichos, natureza e encontros), sem tela.
## Uso: godot --headless --path . res://tests/mundo_vivo.tscn
extends Node

const Util = preload("res://scripts/util.gd")

var main
var falhas: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	Save.delete_season()
	Save.account["personagem"] = {"nome": "Teste", "sexo": "f"}
	get_tree().create_timer(280.0, true, false, true).timeout.connect(func():
		print("MUNDO VIVO FALHOU: tempo esgotado")
		get_tree().quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func ver(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", o_que)
	if not cond:
		falhas.append(o_que)


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func hora(h: float) -> void:
	main.is_night = false
	main.phase_left = main.duracao_dia() * (1.0 - h)


func por(pos: Vector3) -> void:
	pos.y = main.altura(pos) + 0.3
	main.player.global_position = pos
	main.player.velocity = Vector3.ZERO


func _run() -> void:
	var p = main.player
	await espera(0.3)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	await espera(0.3)
	var m = main.moradores
	# ---- moradores com ofício
	print("postos: ", m.postos)
	for nome in ["lenha", "bancada", "panela", "galinhas"]:
		ver(m.postos.has(nome), "posto montado: %s" % nome)
	ver(m.postos["porta"].size() >= 2 and m.postos["fogo"].size() == 6 and m.postos["conserto"].size() == 4, "portas, bancos da fogueira e portões")
	var feitas := {}
	var fora := 0
	for g in m.gente:
		for k in 60:
			var r: Array = m.onde(g, 2.6 * k)
			if r[5] != "":
				feitas[r[5]] = true
			if Vector2(r[0].x, r[0].z).length() > main.MURO_RAIO - 1.0:
				fora += 1
	print("ações do dia: ", feitas.keys())
	ver(fora == 0, "ninguém sai da muralha")
	for a in ["varrer", "martelar", "rachar", "carregar", "mexer", "milho"]:
		ver(feitas.has(a), "alguém faz: %s" % a)
	# nenhum caminho entre dois lugares da vila passa por cima da base do sino
	var no_sino := 0
	for i in m.pontos.size():
		for j in m.pontos.size():
			if i == j:
				continue
			var tr: Array = m.caminho(i, j)
			for k in range(1, tr.size()):
				for f in 21:
					var q: Vector3 = (tr[k - 1] as Vector3).lerp(tr[k], f / 20.0)
					if Vector2(q.x - main.bell.global_position.x, q.z - main.bell.global_position.z).length() < main.bell.PATAMAR_RAIO:
						no_sino += 1
	ver(no_sino == 0, "nenhum caminho atravessa a base do sino (%d lugares)" % m.pontos.size())
	hora(0.76)
	await espera(1.0)
	var sentados := 0
	for g in m.gente:
		if g["acao"] == "sentar":
			sentados += 1
	ver(sentados >= 4, "à tardinha sentam em volta da fogueira (%d)" % sentados)
	ver(m.gente.all(func(g): return g["pose"] != null) and m.gente.filter(func(g): return g["pose"]._ok).size() >= 4, "poses de ofício acham os ossos")
	hora(0.95)
	await espera(0.3)
	ver(m.gente.all(func(g): return not g["no"].visible), "no fim do dia todos estão em casa")
	# ---- vila que muda
	var v = main.vila_viva
	ver(v.casas.size() >= 3 and v.acesa(0.0) > 0.5, "janelas acendem no fim da tarde (%d casas)" % v.casas.size())
	ver(not v.festa_hoje() and not v.medo_hoje(), "dia 1 sem festa e sem medo")
	main.day = 4
	ver(v.medo_hoje(), "dia de colosso: medo")
	hora(0.85)
	await espera(2.4)
	ver(v.casas[0]["tranca"].visible and v.acesa(0.0) == 0.0, "portas trancadas e janelas apagadas em dia de colosso")
	ver(m._fim_do_dia(m.gente[1], main.duracao_dia())["medo"], "moradores vão direto para casa")
	main.is_night = true
	v.colosso_caiu()
	main.is_night = false
	var portao = get_tree().get_nodes_in_group("portoes")[2]
	portao.health = portao.max_health * 0.4
	main.day = 5
	hora(0.02)
	await espera(0.5)
	ver(v.festa_hoje() and v._enfeites.visible, "festa na manhã seguinte ao colosso")
	ver(v.conserto == 2, "Bento escolhe o portão mais estragado (%d)" % v.conserto)
	hora(0.2)
	await espera(0.6)
	var dancam := m.gente.filter(func(g): return g["acao"] in ["dancar", "palmas"]).size() as int
	ver(dancam >= 4, "moradores dançam em volta do sino (%d)" % dancam)
	var chegou := false
	for k in 30:
		hora(0.34 + k * 0.012)
		await espera(0.12)
		if m.acao_de("Bento") == "consertar":
			chegou = true
			break
	ver(chegou, "Bento vai consertar o portão")
	var antes: float = portao.health
	Engine.time_scale = 8.0
	await espera(1.2)
	Engine.time_scale = 1.0
	ver(portao.health > antes, "o portão recupera vida (%.0f -> %.0f)" % [antes, portao.health])
	v._feito = 0.01
	portao.take_damage(9999.0)
	Engine.time_scale = 10.0
	for k in 30:
		await espera(0.4)
		if not portao.caido():
			break
	Engine.time_scale = 1.0
	ver(not portao.caido() and portao.health < portao.max_health * 0.3, "portão caído volta de pé, fraco")
	# ---- bichos
	var b = main.bichos_vila
	ver(b.galinhas.size() == 7 and not b.cao.is_empty() and b.lugares_gato.size() >= 2, "galinhas, cachorro e gato (%d lugares)" % b.lugares_gato.size())
	ver(b.bandos.size() >= 5 and main.flores.size() > 50 and b.borboletas != null, "corvos (%d bandos) e borboletas (%d flores)" % [b.bandos.size(), main.flores.size()])
	hora(0.4)
	var g0: Dictionary = b.galinhas[0]
	por(g0["no"].position + Vector3(4, 0, 0))
	await espera(0.2)
	var fugiu := false
	# corre a 6 m/s, quadro a quadro (aos saltos, a velocidade medida passava do limite de teleporte)
	for k in 3000:
		if fugiu:
			break
		por(p.global_position.move_toward(g0["no"].position, 6.0 * get_process_delta_time()))
		await get_tree().process_frame
		fugiu = fugiu or b.galinhas.any(func(x): return x["estado"] == "foge")
	ver(fugiu, "galinha foge de quem corre")
	var bd: Dictionary = b.bandos[0]
	por(bd["pos"] + Vector3(4, 0, 0))
	await espera(0.4)
	ver(bd["estado"] == "voando", "corvos levantam voo")
	# ---- natureza
	var n = main.natureza
	var qtd := 0
	for c in n.arbustos.values():
		qtd += c.size()
	ver(qtd > 100, "arbustos conhecidos (%d)" % qtd)
	# passa por oito arbustos do mapa. Parede ou pedra na frente não conta; chegar no arbusto e não cair folha, sim
	var cheguei := 0
	var com_folha := 0
	var celulas: Array = n.arbustos.values()
	for m_i in 8:
		var moita: Array = celulas[m_i * celulas.size() / 8][0]
		por(moita[0] + Vector3(3, 0, 0))
		await espera(0.2)
		var folhas_antes: int = n.folhas_soltas
		for k in 600:
			if n.folhas_soltas > folhas_antes or Util.flat_dist(p.global_position, moita[0]) < 0.1:
				break
			# só no plano: a altura guardada do arbusto é a de antes de ele assentar no terreno
			var alvo_m := Vector3(moita[0].x, p.global_position.y, moita[0].z)
			por(p.global_position.move_toward(alvo_m, 4.0 * get_process_delta_time()))
			await get_tree().process_frame
		if n.folhas_soltas > folhas_antes:
			com_folha += 1
			cheguei += 1
		elif Util.flat_dist(p.global_position, moita[0]) < float(moita[1]) * 0.8:
			cheguei += 1
			print("sem folha: ", moita, " em ", p.global_position)
		else:
			print("barrado: ", moita, " em ", p.global_position)
	ver(cheguei >= 3 and com_folha == cheguei, "arbusto solta folhas quando se passa (%d de %d, 8 tentados)" % [com_folha, cheguei])
	var l: Array = main.lagos[1]
	var entrou: int = n.entradas_na_agua
	# anda para dentro por até 8 lados (pedra da margem pode estar no caminho): a colisão deixa molhar os pés
	for lado in 8:
		var dl := Vector3(cos(TAU * lado / 8.0), 0, sin(TAU * lado / 8.0))
		por(l[0] + dl * (float(l[1]) + 2.0))
		await espera(0.2)
		for k in 40:
			p.velocity = Vector3.ZERO
			p.move_and_collide(-dl * 0.12)
			p.global_position.y = main.altura(p.global_position) + 0.05
			await get_tree().physics_frame
		if n.entradas_na_agua > entrou:
			break
	var d_lago := Util.flat_dist(p.global_position, l[0])
	ver(n.entradas_na_agua > entrou, "a água abre em anéis quando se entra (a %.1f m do meio, raio %.1f)" % [d_lago, l[1]])
	ver(main.regiao_em(p.global_position) != null, "com os pés na água continua na região")
	# ---- encontros
	var e = main.encontros
	print("trilhas dos viajantes: ", e._trilhas.size(), "  pousos: ", e.acampamentos.map(func(a): return a["pos"].round()))
	ver(e.acampamentos.size() == 5, "cinco pousos da Companhia (%d)" % e.acampamentos.size())
	hora(0.3)
	await espera(0.3)
	ver(e.viajantes.size() >= 2 and e.viajantes[0]["no"].visible, "viajantes na estrada (%d)" % e.viajantes.size())
	var via: Node3D = e.viajantes[0]["no"]
	var via0 := via.position
	await espera(1.0)
	ver(Util.flat_dist(via.position, via0) > 0.4 or e._onde(e.viajantes[0], 0.3, main.duracao_dia())[1] == 0.0, "o viajante anda")
	por(via.position + Vector3(1.4, 0, 0))
	await espera(0.2)
	ver(main._nearest_station(p) == via, "E perto do viajante")
	main.interact(p)
	ver(main.menu.is_open, "conversa abre")
	main.menu.close()
	await espera(0.2)
	por(e.acampamentos[0]["ponto"].global_position + Vector3(0.6, 0, 0))
	await espera(0.1)
	var tinha: int = int(Game.mochila(p).get("madeira", 0))
	main.interact(p)
	ver(main.menu.is_open and Game.unlocks.has("companhia:0") and int(Game.mochila(p).get("madeira", 0)) == tinha + 5, "bilhete dá o achado uma vez")
	main.menu.close()
	# lobos e carneiros
	var lobos: Array = main.guards.filter(func(g): return g["area"] is String and g["area"] == "ronda")
	ver(lobos.size() == 2, "dois lobos rondam o rebanho")
	if lobos.size() == 2:
		var lobo = lobos[0]["no"]
		por(lobo.global_position + Vector3(22, 0, 0))
		var cacou := false
		var fugiram := false
		for k in 60:
			await espera(0.15)
			if is_instance_valid(lobo.target) and lobo.target != null and lobo.target.kind in ["carneiro", "lhama"]:
				cacou = true
				fugiram = fugiram or lobo.target._perigo() != Vector3.INF
		ver(cacou and fugiram, "o lobo caça e o rebanho foge")
	print("MUNDO VIVO: ", "tudo certo" if falhas.is_empty() else "%d falhas: %s" % [falhas.size(), "; ".join(falhas)])
	get_tree().quit(0 if falhas.is_empty() else 1)
