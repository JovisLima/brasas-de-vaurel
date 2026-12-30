## As Fendas Profundas jogadas do começo ao fim, sem tela: a porta só abre depois do 1º colosso; cada andar se povoa; o golpe de
## cada bicho funciona; o sino só surge com o chefe morto; a bolsa cai com quem morre; quem sai recomeça do primeiro andar; e o
## tempo da vila corre pela metade. Com a chave desligada nada disso existe (parte "desligada", a única sem forçar).
## Uso: godot --headless --path . --fixed-fps 60 res://tests/fendas_profundas_teste.tscn [-- <partes>]
## Partes: porta andar bichos chefes morte saida | desligada (sozinha)
extends "res://tests/barca_teste.gd"

const Profundas = preload("res://scripts/fendas_profundas.gd")
const Planta = preload("res://scripts/fundo_planta.gd")

var f


func _ready() -> void:
	Profundas.forcar = not "desligada" in OS.get_cmdline_user_args()
	super()


func _run() -> void:
	await get_tree().create_timer(2.0).timeout
	p = main.player
	f = main.masmorra.profundas
	if main.menu.is_open:
		main.menu.close()
	if main.preparo:
		main.begin_season()
	main.menu.close()
	main.phase_left = 9999.0
	main.day = 5
	main.teste_dev.imortal = true
	var partes := Array(OS.get_cmdline_user_args()).filter(func(a): return not a.contains("="))
	if "desligada" in partes:
		_desligada()
	else:
		for parte in ["porta", "andar", "bichos", "chefes", "morte", "saida"]:
			if partes.is_empty() or parte in partes or parte == "porta":
				print("== ", parte)
				await call("_" + parte)
	print("FENDAS_PROFUNDAS OK" if falhas.is_empty() else "FENDAS_PROFUNDAS FALHOU: %d\n  %s" % [falhas.size(), "\n  ".join(falhas)])
	get_tree().quit(0 if falhas.is_empty() else 1)


func espera(s: float) -> void:
	await ate(func(): return false, s)


func _desligada() -> void:
	ver(not Profundas.ATIVO, "a chave da DLC está desligada")
	ver(f == null and main.masmorra.get_children().is_empty(), "sem a chave, o nó das Fendas Profundas nem existe")
	Game.fragments = 3
	main.masmorra.abrir()
	main.masmorra.estado = "vencida"
	ver(main.masmorra.estacoes().size() == 2 and main.masmorra.foto().size() == 5, "a Fenda de sempre não mudou")
	ver(main.masmorra.ritmo() == 1.0, "o tempo corre como sempre")


func _porta() -> void:
	Game.fragments = 0
	main.masmorra.abrir()
	for e in main.masmorra.inimigos:
		e.queue_free()
	main.masmorra.inimigos = []
	await espera(0.3)
	ver(main.masmorra.estado == "vencida" and not f.porta.visible, "antes do 1º colosso a porta não abre")
	Game.fragments = 1
	f.abrir_porta()
	ver(f.porta.visible and f.porta in main.masmorra.estacoes(), "com um colosso vencido, vencer a Fenda abre a porta")
	main.masmorra.entrar(p)
	f.interagir(p, f.porta)
	ver(main.menu.is_open and main.menu.title_label.text == "Fendas Profundas", "a porta explica as regras antes de descer")
	main.menu.close()
	var t0 := Time.get_ticks_msec()
	f.entrar(p)
	await ate(func(): return f.dentro(p.global_position), 3.0)
	print("     descida em %d ms de relógio" % (Time.get_ticks_msec() - t0))
	await espera(0.5)
	ver(f.dentro(p.global_position) and f.andar == 1 and absf(p.global_position.y - f.CENTRO.y) < 0.6, "desceu ao andar 1 e está de pé no chão (%s)" % [(p.global_position - f.CENTRO).snapped(Vector3.ONE * 0.1)])


func _andar() -> void:
	ver(await ate(func(): return f._sino_andar == 1, 12.0) >= 0.0, "o sino de baixo se ouve logo no primeiro andar")
	ver(f.inimigos.size() > 8 and f.chefe.kind == "sineiro_mor", "o andar tem %d inimigos e o Sineiro-Mor" % f.inimigos.size())
	ver(main.nome_do_lugar(p.global_position) == "Fendas Profundas · Andar 1 de 5", "o painel diz o andar")
	ver(main.masmorra.ritmo() == 0.5, "sozinho lá embaixo, o tempo da vila cai pela metade")
	var antes: float = main.phase_left
	var resta: float = main.masmorra.resta
	await espera(2.0)
	var andou: float = antes - main.phase_left
	ver(andou > 0.9 and andou < 1.15, "em 2 s o dia andou %.2f s" % andou)
	ver(main.masmorra.resta == resta, "a Fenda de cima espera")
	ver(not f.sino.visible and not f.sino in f.estacoes() and not f.baus[-1].visible, "sem vencer o chefe não há sino de saída nem baú dele")
	# anda pela primeira ponte e cai no abismo
	var t: Dictionary = f.planta["pontes"][0]
	ver(await andar(f.CENTRO + t["de"].lerp(t["ate"], 0.5), 14.0, 1.2), "atravessa a ponte andando")
	main.teste_dev.imortal = false
	var vida: float = p.health
	p.global_position = f.CENTRO + t["de"].lerp(t["ate"], 0.5) + t["d"].cross(Vector3.UP) * 6.0
	await espera(2.5)
	ver(p.global_position.y > f.CENTRO.y - 1.0 and p.health < vida, "quem cai no abismo volta machucado para a plataforma")
	main.teste_dev.imortal = true
	# o desenho a giz, na plataforma antes da do chefe
	p.global_position = f.desenho.global_position + Vector3(0, 0.2, 0.8)
	await espera(0.3)
	ver(f.sala_de(f.desenho.global_position) == f.planta["desenho"]["sala"] and f.desenho in f.estacoes(), "há um desenho a giz antes do chefe")
	f.interagir(p, f.desenho)
	ver(main.menu.is_open and main.menu.title_label.text == "Desenho a giz", "e dá para olhar de perto")
	main.menu.close()
	# baú
	var mochila := Game.mochila(p).duplicate()
	p.global_position = f.baus[0].global_position + Vector3(0, 0.2, 1.5)
	f.interagir(p, f.baus[0])
	ver(int(Game.mochila(p).get("brasa", 0)) > int(mochila.get("brasa", 0)) and not f.baus[0].visible, "o baú enche a bolsa de quem está lá: %s" % [Game.mochila(p)])


## Um bicho só, na plataforma da entrada, a `longe` metros do jogador.
func _so(kind: String, longe: float):
	for e in f.inimigos:
		if is_instance_valid(e) and e != f.chefe:
			e.free()
	f.inimigos = f.inimigos.filter(func(e): return is_instance_valid(e))
	var o: Vector3 = f.CENTRO
	p.global_position = o + Vector3(-longe / 2.0, 0.1, 0)
	p.velocity = Vector3.ZERO
	p.slow_left = 0.0
	p.males.clear()
	p.health = p.max_health
	var e = f.nascer(kind, o + Vector3(longe / 2.0, 0, 0), 0)
	e._especial_cd = 0.3
	await espera(0.2)
	return e


func _bichos() -> void:
	main.teste_dev.imortal = false
	p.max_health = 5000.0
	var o: Vector3 = f.CENTRO
	# Arrasta-Corrente
	var e = await _so("arrasta_corrente", 7.0)
	await ate(func(): return p.empurrao.length() > 1.0, 4.0)
	await espera(0.9)
	ver(Util.flat_dist(p.global_position, e.global_position) < 3.4 and p.health < p.max_health, "o gancho puxa e machuca (ficou a %.1f m)" % Util.flat_dist(p.global_position, e.global_position))
	# Isca-Pálida
	e = await _so("isca_palida", 9.0)
	ver(e.modo == 1 and not e.visual.visible, "a Isca começa escondida")
	p.global_position = e.global_position + Vector3(-3.5, 0, 0)
	ver(await ate(func(): return e.modo == 0 and e.visual.visible, 1.0) >= 0.0, "de perto, ela aparece")
	ver(await ate(func(): return p.health < p.max_health, 5.0) >= 0.0, "e ataca")
	# Porteiro
	e = await _so("porteiro_bronze", 5.0)
	e._especial_cd = 99.0
	e.parado_left = 99.0
	e.attack_cd = 99.0
	e.visual.rotation.y = Util.yaw_for(Vector3(-1, 0, 0))
	var h: float = e.health
	e.take_hit(40.0, p)
	var frente: float = h - e.health
	e.visual.rotation.y = Util.yaw_for(Vector3(1, 0, 0))
	h = e.health
	e.take_hit(40.0, p)
	ver((h - e.health) > frente * 4.0, "a porta do Porteiro segura (%.0f de frente, %.0f nas costas)" % [frente, h - e.health])
	# Cicatriz
	e = await _so("cicatriz", 5.0)
	e.take_hit(9999.0, p)
	await espera(0.2)
	ver(f.inimigos.filter(func(x): return is_instance_valid(x) and x.kind == "cicatriz_filhote").size() == 2, "a Cicatriz cai e vira duas")
	# Coro
	e = await _so("coro_fundo", 6.0)
	var amigo = f.nascer("sineiro_afundado", o + Vector3(4, 0, 3), 0)
	amigo.health = 20.0
	amigo.set_physics_process(false)
	var bate: float = amigo.damage
	ver(await ate(func(): return amigo.damage > bate * 1.1, 6.0) >= 0.0 and amigo.health > 20.0, "o canto do Coro cura e fortalece o bando")
	# Vidreiro
	e = await _so("vidreiro", 7.0)
	amigo = f.nascer("sineiro_afundado", o + Vector3(4, 0, 3), 0)
	amigo.set_physics_process(false)
	await ate(func(): return amigo.vidro > 0.0, 6.0)
	h = amigo.health
	amigo.take_hit(20.0, p)
	ver(amigo.health == h and amigo.vidro > 0.0, "o vidro segura o golpe no lugar dele")
	# Vaza-Bronze
	e = await _so("vaza_bronze", 7.0)
	ver(await ate(func(): return not f._pocas.is_empty(), 6.0) >= 0.0, "o Vaza-Bronze deixa metal no chão")
	h = p.health
	if not f._pocas.is_empty():
		p.global_position = f._pocas[0]["pos"] + Vector3(0, 0.1, 0)
	await espera(1.3)
	ver(p.health < h, "e o metal queima quem pisa")
	# Carcereiro
	e = await _so("carcereiro", 6.0)
	ver(await ate(func(): return p.slow_left > 1.0, 6.0) >= 0.0, "a algema do Carcereiro deixa lento")
	# Sineta
	e = await _so("sineta", 6.0)
	var longe_dele = f.nascer("arrasta_corrente", f.CENTRO + f.planta["salas"][1]["meio"], 1)
	ver(await ate(func(): return longe_dele.alerta_left > 5.0, 9.0) >= 0.0, "a Sineta foge, toca e acorda quem está na outra plataforma")
	ver(await ate(func(): return is_instance_valid(longe_dele) and Util.flat_dist(longe_dele.global_position, p.global_position) < 7.5, 25.0) >= 0.0, "que vem pelas pontes até o jogador")
	# Enguia
	e = await _so("enguia", 6.0)
	ver(await ate(func(): return e.modo == 0, 4.0) >= 0.0 and Util.flat_dist(e.global_position, o) > 5.0, "a Enguia sobe pela beira")
	ver(await ate(func(): return e.modo == 1, 14.0) >= 0.0, "e mergulha de novo")
	# Revoada e Sineiro
	e = await _so("revoada", 7.0)
	ver(await ate(func(): return p.health < p.max_health, 7.0) >= 0.0, "a Revoada alcança e bica")
	e = await _so("sineiro_afundado", 7.0)
	ver(await ate(func(): return p.health < p.max_health, 8.0) >= 0.0, "o Sineiro alcança e bate")
	main.teste_dev.imortal = true


func _vencer() -> void:
	p.global_position = f.CENTRO + f.planta["salas"][f.planta["chefe"]]["meio"] + Vector3(0, 0.2, 7)
	await espera(0.4)
	if f.chefe.modo == 1:
		await ate(func(): return f.chefe.modo == 0, 4.0)
	f.chefe._fechado = 0.0
	f.chefe.vidro = 0.0
	while is_instance_valid(f.chefe) and f.chefe.health > 0.0:
		f.chefe.take_hit(99999.0, null)
		await get_tree().physics_frame
	await espera(0.3)


func _chefes() -> void:
	main.teste_dev.imortal = false
	p.max_health = 50000.0
	p.health = p.max_health
	for n in range(1, 6):
		ver(f.andar == n, "andar %d: %s" % [n, f.chefe.kind])
		for e in f.inimigos:
			if is_instance_valid(e) and e != f.chefe:
				e.queue_free()
		p.global_position = f.CENTRO + f.planta["salas"][f.planta["chefe"]]["meio"] + Vector3(0, 0.2, 6)
		p.max_health = 50000.0  # subir de nível refaz a vida
		p.health = p.max_health
		var c = f.chefe
		await espera(0.5)
		ver(main.colosso_da_vez() == c and c.boss_info()["nome"] != "", "a barra do alto mostra %s" % c.boss_info()["nome"])
		var levou := await ate(func(): return p.health < p.max_health, 12.0)
		ver(levou >= 0.0, "ele acerta quem fica parado")
		c.health = c.max_health * 0.3
		c._especial_cd = 0.0
		await espera(6.0)
		ver(is_instance_valid(c) and f.sala_de(c.global_position) == f.planta["chefe"] and absf(c.global_position.y - f.CENTRO.y) < 10.0, "continua na arena dele")
		ver((f.fim != null) == (n == 5) and (n < 5 or not f.fim.barqueiro.visible), "a porta que não abre só existe no quinto andar, e o barqueiro ainda não está lá" if n == 5 else "sem porta neste andar")
		if n == 5:
			main.cenas.forcar = true
			Save.account["pedacos_sino"] = []
			Save.account["viu_porta_funda"] = false
			f.nascer("sineta", c.global_position + Vector3(3, 0, 0), f.planta["chefe"])
		await _vencer()
		ver(f.estado == "vencido" and f.sino.visible and f.baus[-1].visible, "vencido: o sino e o baú aparecem")
		if n == 5:
			await _porta_do_fundo()
		f.interagir(p, f.baus[-1])
		f.interagir(p, f.sino)
		ver(main.menu.is_open, "o sino pergunta se desce ou sai")
		main.menu.close()
		if n < 5:
			f._descer()
			await ate(func(): return f.andar == n + 1 and f._mudando <= 0.0, 3.0)
			await espera(0.4)
	f.sair_todos()
	await espera(0.4)
	ver(not f.dentro(p.global_position) and f.estado == "fechada" and f.cenario == null, "no fim do quinto, volta para a saída da Fenda e tudo se fecha")
	main.teste_dev.imortal = true


## A cena da porta, a conversa e o pedaço do sino antigo da terra em que a Fenda abriu.
func _porta_do_fundo() -> void:
	ver(f.fim.barqueiro.visible and f.vivos().size() == 1 and get_tree().get_nodes_in_group("enemies").all(func(e): return not f.dentro(e.global_position)), "o barqueiro aparece e o resto do andar some")
	ver(await ate(func(): return main.cenas.ativo and main.cenas.tipo == "fundo", 5.0) >= 0.0 and main.cenas._tomadas.size() == 6, "a cena da porta começa sozinha, inteira na primeira vez")
	var longe: float = main.camera.far
	ver(await ate(func(): return not main.cenas.ativo, 40.0) >= 0.0 and main.camera.far > longe and not main.camera_cena, "ela acaba e devolve a câmera")
	f.interagir(p, f._do_fim[0])
	ver(main.menu.is_open and main.menu.title_label.text == "Barqueiro", "o barqueiro responde")
	main.menu.close()
	f.interagir(p, f._do_fim[1])
	ver(await ate(func(): return main.menu.is_open and main.menu.title_label.text == "A porta do fundo", 6.0) >= 0.0, "olhar a porta mostra o arco e diz o que falta")
	main.menu.close()
	var id: String = main.pistas.PEDACOS[String(main.relevo.terra_de(main.masmorra.entrada_pos)["id"])]
	f.interagir(p, f.baus[-1])
	ver(await ate(func(): return main.cenas.ativo, 3.0) >= 0.0 and main.pistas.meus_pedacos() == [id], "o último baú guarda o pedaço desta terra: %s" % id)
	await ate(func(): return not main.cenas.ativo, 8.0)
	ver(f.fim._vagas.filter(func(v): return v["pedaco"].visible).map(func(v): return v["id"]) == [id], "e a vaga dele no arco se acende")
	f.fim.cena()
	ver(main.cenas._tomadas.size() == 2, "da segunda vez a cena é curta")
	main.cenas.pular()
	main.cenas.forcar = false


func _entrar_de_novo() -> void:
	f.estado = "fechada"
	f.abrir_porta()
	main.masmorra.entrar(p)
	f.entrar(p)
	await ate(func(): return f.dentro(p.global_position), 3.0)
	await espera(0.3)


func _saida() -> void:
	await _entrar_de_novo()
	ver(f.andar == 1, "quem volta recomeça do primeiro andar")
	await _vencer()
	Game.mochila(p)["sal"] = 7
	f.sair_todos()
	await espera(0.5)
	ver(int(Game.mochila(p).get("sal", 0)) == 7 and main.masmorra.ritmo() == 1.0, "saiu com a bolsa, e o tempo da vila voltou ao normal")
	ver(get_tree().get_nodes_in_group("enemies").all(func(e): return not f.dentro(e.global_position)), "não sobrou inimigo lá embaixo")


func _morte() -> void:
	if not f.em_uso():
		await _entrar_de_novo()
	main.teste_dev.imortal = false
	p.max_health = 100.0
	p.health = 100.0
	Game.mochila(p)["pedra"] = 12
	var arma: String = p.weapon_id
	p.esquiva_left = 0.0
	p.take_damage(99999.0, null)
	await espera(0.4)
	ver(p.dead and Game.mochila(p).is_empty() and f.bolsas.size() == 1, "morreu e a bolsa inteira caiu no chão")
	ver(await ate(func(): return not p.dead, 40.0) >= 0.0, "renasce")
	await espera(0.5)
	ver(f.estado == "fechada" and Game.mochila(p).is_empty() and p.weapon_id == arma, "sozinho, a bolsa se perde e a arma fica")
	main.teste_dev.imortal = true

