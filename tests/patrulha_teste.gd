## Teste dos portões e da ronda dos vigias no mapa de verdade (patrulha.gd): abrem de manhã, nível 2 vai até a ponte e volta,
## nível 3 dá a volta nos muros, voltam correndo ao anoitecer e fecham, saem atrás dos que sobraram da leva, desviam de
## árvores e só escalam rochas.
## Uso: godot --headless --path . --fixed-fps 30 res://tests/patrulha_teste.tscn [-- <partes> semente=<n>]
## Partes: manha ponte muro noite cuspidores sobras rocha
extends Node

const Util = preload("res://scripts/util.gd")
const CaminhoFora = preload("res://scripts/caminho_fora.gd")
const ResourceScript = preload("res://scripts/resource_node.gd")

var main
var portoes: Array
var vigias: Array
var falhas: PackedStringArray = []


func _ready() -> void:
	Save.season_path = "user://teste_patrulha_temporada.json"
	Save.account_path = "user://teste_patrulha_conta.json"
	Save.delete_season()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("semente="):
			Game.partida = {"tipo": "nova", "semente": int(a.trim_prefix("semente="))}  # outro mapa sorteado
	Save.account["personagem"] = {"nome": "Teste", "sexo": "f"}
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func():
		print("PATRULHA FALHOU: tempo esgotado")
		get_tree().quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	Game.partida = {}  # daqui em diante, cena de teste: quem toca o sino é ela
	_run.call_deferred()


func ver(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", o_que)
	if not cond:
		falhas.append(o_que)


## Espera até `limite` segundos de jogo, chamando `cada` a cada passo; devolve quanto levou (-1 se não aconteceu).
func ate(cond: Callable, limite: float, cada := Callable()) -> float:
	var t := 0.0
	while t < limite:
		if cond.call():
			return t
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if cada.is_valid():
			cada.call()
	return -1.0


func limpar() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame


func raio(n: Node3D) -> float:
	return Vector2(n.global_position.x, n.global_position.z).length()


func no_posto(v) -> bool:
	return Util.flat_dist(v.global_position, v.post) < 1.2


## Põe todos no posto, sem nada na cabeça, no começo de um dia inteiro ou só com `falta` segundos.
func novo_dia(nivel: int, falta := 0.0) -> void:
	await limpar()
	main.levas.clear()
	main.spawn_queue = 0
	main._start_day()
	main.menu.close()
	main.tempo.definir("")
	main.caravana.parar()
	await limpar()
	main.phase_left = falta if falta > 0.0 else main.duracao_dia()
	for i in vigias.size():
		var v = vigias[i]
		v.set_nivel(nivel)
		v.health = v.max_health
		v.global_position = v.post + Vector3(0, 0.2, 0)
		v.escala.parar()
		main.patrulha._rondas.erase(v)


func monstro(kind: String, onde: Vector3):
	onde.y = main.altura(onde) + 0.3
	return main._make_enemy(kind, onde)


func _run() -> void:
	await ate(func(): return false, 0.3)
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.player.global_position = Vector3(0, 0.5, 6.0)
	portoes = get_tree().get_nodes_in_group("portoes")
	vigias = get_tree().get_nodes_in_group("vigias")
	print("semente=%d" % main.semente)
	var partes := Array(OS.get_cmdline_user_args()).filter(func(a): return not a.begins_with("semente="))
	for p in ["manha", "ponte", "muro", "noite", "cuspidores", "sobras", "rocha"]:
		if partes.is_empty() or p in partes:
			print("--- ", p)
			await call(p)
	if falhas.is_empty():
		print("PATRULHA OK")
		get_tree().quit(0)
	else:
		print("PATRULHA FALHOU: ", ", ".join(falhas))
		get_tree().quit(1)


func manha() -> void:
	await novo_dia(1)
	var t := await ate(func(): return portoes.all(func(g): return g.aberto), 10.0)
	ver(t > 0.0, "de manhã os quatro portões se abrem (%.1f s)" % t)
	main.patrulha.anoitecer()
	ver(portoes.all(func(g): return not g.aberto), "com os vigias no posto, fecham na hora em que anoitece")
	# fechado de dia por um jogador: fica fechado; aberto para alguém passar: fecha depois do último
	await novo_dia(1)
	await ate(func(): return portoes.all(func(g): return g.aberto), 10.0)
	portoes[0].alternar()
	await ate(func(): return false, 3.0)
	ver(not portoes[0].aberto, "portão que o jogador fecha de dia fica fechado")
	portoes[0].abrir_para(main.tobias)
	portoes[0].abrir_para(main.ivo)
	portoes[0].passou(main.tobias)
	ver(portoes[0].aberto, "aberto para dois, espera o segundo")
	portoes[0].passou(main.ivo)
	ver(not portoes[0].aberto, "o último passa e ele se fecha")
	portoes[1].abrir_para(main.tobias)
	portoes[1].passou(main.tobias)
	ver(portoes[1].aberto, "o que já estava aberto continua aberto")
	# com monstro da noite ainda atacando, não abre
	await limpar()
	main._start_night()
	main.levas.clear()
	main.spawn_queue = 0
	await limpar()
	var e = monstro("enfumado", portoes[0].dir * 50.0)
	e.stun(60.0)
	main._start_day()
	main.menu.close()
	await ate(func(): return false, 6.0)
	ver(main.vila_sob_ataque() and portoes.all(func(g): return not g.aberto), "com a vila sob ataque os portões não abrem")
	e.take_hit(99999.0, null)
	t = await ate(func(): return portoes.all(func(g): return g.aberto), 8.0)
	ver(t > 0.0, "o último atacante cai e eles abrem")


## Onde cada vigia está e o que faz, para entender uma falha.
func dizer() -> void:
	for v in vigias:
		var r = main.patrulha.de(v)
		print("DBG %s em %s fase '%s' destino %s vel %.1f trilha %s alvo %s vida %.0f portão aberto %s preso %.1f escala %s" % [
			v.nome, v.global_position, r.fase, r.destino, r.vel, r.trilha.pontos, v.alvo, v.health, v._portao.aberto, v._marca_t, v.escala.ativa])


func ponte() -> void:
	await novo_dia(2)
	var longe := [0.0, 0.0, 0.0, 0.0]
	var voltou := [false, false, false, false]
	var t := await ate(func(): return voltou.all(func(x): return x), 120.0, func():
		for i in 4:
			longe[i] = maxf(longe[i], raio(vigias[i]))
			if longe[i] > 50.0 and no_posto(vigias[i]):
				voltou[i] = true)
	if t < 0.0:
		dizer()
	ver(t > 0.0, "os de nível 2 vão até o fim da ponte e voltam ao posto (%s m, %.0f s)" % [longe.map(func(x): return roundi(x)), t])
	# um monstro na ponte: ele bate
	var e = monstro("enfumado", portoes[1].dir * 46.0)
	e.is_guard = true
	e.home = e.global_position
	t = await ate(func(): return not is_instance_valid(e) or e.health <= 0.0, 120.0)
	if t < 0.0:
		print("DBG monstro em %s vida %.0f alcança %s" % [e.global_position, e.health, main.patrulha.alcanca(e.global_position)])
		dizer()
	ver(t > 0.0, "na saída seguinte encontra um inimigo na ponte e o derruba (%.0f s)" % t)


func muro() -> void:
	await novo_dia(3)
	var fora = main.patrulha.fora
	await ate(func(): return fora.pronto, 5.0)
	var us := Time.get_ticks_usec()
	var formas: int = fora._formas().size()
	var us2 := Time.get_ticks_usec()
	fora.medir(true)
	var us3 := Time.get_ticks_usec()
	var m: Vector2 = Vector2.from_angle(0.2) * (main.MURO_RAIO + 4.6)
	var d: float = fora.distancia(m, -m)
	print("  %d formas em %.1f ms; medir de uma vez %.1f ms; caminho de meia volta (%.0f m) %.1f ms" % [formas, (us2 - us) / 1000.0, (us3 - us2) / 1000.0, d, (Time.get_ticks_usec() - us3) / 1000.0])
	var setores := [{}, {}, {}, {}]
	# sem as que saíram para dar lugar a um portal: continuam no grupo, invisíveis e sem corpo
	var arvores := get_tree().get_nodes_in_group("recursos").filter(func(r): return r.kind == "madeira" and raio(r) < 60.0 and not r.engolido)
	print("  %d árvores por perto, e %d que deram lugar a um portal" % [arvores.size(), get_tree().get_nodes_in_group("recursos").filter(func(r): return raio(r) < 60.0 and r.engolido).size()])
	var pior := [INF, ""]
	var escalou := [0]
	var passo := [0]
	var voltaram := {}
	# uma árvore entre a estrada e o portão pode fechar a passagem em alguns mapas: aí cada um vai até ela e volta, e
	# juntos veem tudo
	var volta: Array = main.patrulha._pontos_da_volta()
	var fechada: bool = range(volta.size()).any(func(i):
		var a: Vector3 = volta[i]
		var b: Vector3 = volta[(i + 1) % volta.size()]
		return fora.distancia(Vector2(a.x, a.z), Vector2(b.x, b.z)) > main.patrulha.RODEIO)
	var t := await ate(func():
		var vistos := {}
		for s in setores:
			vistos.merge(s)
		return vistos.size() == 36 and (fechada or setores.all(func(s): return s.size() == 36)) and voltaram.size() == 4, 285.0, func():
		passo[0] += 1
		if OS.has_environment("RASTRO") and passo[0] % 90 == 0:
			var o = vigias[int(OS.get_environment("RASTRO"))]
			var ro = main.patrulha.de(o)
			print("DBG %.0f s %s fase '%s' andados %s alvo %s vel %s trilha %s" % [passo[0] / float(Engine.physics_ticks_per_second), o.global_position, ro.fase, ro.andados, o.alvo, o.velocity, ro.trilha.pontos.slice(0, 4)])
		for i in 4:
			var p: Vector3 = vigias[i].global_position
			if setores[i].size() > 12 and no_posto(vigias[i]):
				voltaram[i] = true
			if raio(vigias[i]) > main.MURO_RAIO:
				setores[i][posmod(floori(rad_to_deg(atan2(p.z, p.x)) / 10.0), 36)] = true
				if vigias[i].escala.ativa:
					escalou[0] += 1
				for a in arvores:
					var d_a: float = Util.flat_dist(p, a.global_position) - a.shape_node.shape.radius
					if d_a < pior[0]:
						pior[0] = d_a
						pior[1] = "%s em %s, árvore em %s, sem corpo %s, fase '%s', vel %s" % [vigias[i].nome, p, a.global_position, a.shape_node.disabled, main.patrulha.de(vigias[i]).fase, vigias[i].velocity])
	if t < 0.0:
		dizer()
	ver(t > 0.0, "os de nível 3 dão a volta por fora%s e voltam (%s de 36 setores, %.0f s)" % [" (passagem fechada num lugar)" if fechada else "", setores.map(func(s): return s.size()), t])
	ver(pior[0] > 0.3, "sem entrar em nenhuma árvore (a mais perto a %.2f m do tronco)" % pior[0])
	if pior[0] <= 0.3:
		print("DBG ", pior[1])
	print("  passos em cima de rocha: %d" % escalou[0])


func noite() -> void:
	for nivel in [2, 3]:
		await novo_dia(nivel, 100.0 if nivel == 3 else 70.0)
		await ate(func(): return main.phase_left < 39.0, 90.0)
		var fora := vigias.filter(func(v): return raio(v) > main.MURO_RAIO).size()
		var correu := {}
		var t := await ate(func(): return main.is_night, 60.0, func():
			for v in vigias:
				if raio(v) > main.MURO_RAIO and v.clipe == "run":
					correu[v] = true)
		main.levas.clear()
		main.spawn_queue = 0
		var t2 := await ate(func(): return portoes.all(func(g): return not g.aberto), 20.0)
		ver(t > 0.0 and t2 >= 0.0 and vigias.all(func(v): return raio(v) < main.MURO_RAIO), "nível %d: perto da noite %d estavam fora, %d correram; todos dentro e portões fechados %.1f s depois de escurecer" % [nivel, fora, correu.size(), t2])
		await limpar()
	# surpreendido lá fora de noite: volta correndo e o portão se fecha atrás dele
	await novo_dia(3)
	await ate(func(): return main.duracao_dia() - main.phase_left > 45.0, 60.0)
	main.phase_left = 0.0
	await ate(func(): return main.is_night, 2.0)
	main.levas.clear()
	main.spawn_queue = 0
	await limpar()
	var t := await ate(func(): return vigias.all(no_posto) and portoes.all(func(g): return not g.aberto), 60.0)
	ver(t > 0.0, "anoitece com eles longe: entram correndo e fecham (%.0f s)" % t)


func cuspidores() -> void:
	await novo_dia(3)
	vigias[2].set_nivel(2)
	main._start_night()
	main.menu.close()
	main.levas.clear()
	main.spawn_queue = 0
	await limpar()
	main.phase_left = 200.0
	for g in portoes:
		g.reerguer()
	var e1 = monstro("cuspidor", portoes[0].dir * 36.0)
	var comuns := []
	for i in main.patrulha.POUCOS:
		comuns.append(monstro("enfumado", portoes[1].dir * (60.0 + i * 2.0)))
		comuns[i].stun(100.0)
	await ate(func(): return false, 6.0)
	ver(not portoes[0].aberto and raio(vigias[0]) < main.MURO_RAIO, "com muitos ainda vivos, ninguém sai atrás do cuspidor")
	for c in comuns:
		c.take_hit(99999.0, null)
	var abriu := [false]
	var saiu := [false]
	var t := await ate(func(): return not is_instance_valid(e1) or e1.health <= 0.0, 30.0, func():
		abriu[0] = abriu[0] or portoes[0].aberto
		saiu[0] = saiu[0] or raio(vigias[0]) > main.MURO_RAIO + 1.0)
	ver(t > 0.0 and abriu[0] and saiu[0], "só o cuspidor sobrou: o de nível 3 abre o portão, sai e o derruba (%.0f s)" % t)
	t = await ate(func(): return vigias.all(no_posto) and portoes.all(func(g): return not g.aberto), 40.0)
	ver(t > 0.0, "depois volta e o portão fica fechado (%.0f s)" % t)
	# muitos, mas só dos que atiram de longe, no portão do nível 2: quem vai são os de nível 3, dos outros portões
	var bando := []
	for i in main.patrulha.POUCOS + 1:
		bando.append(monstro("cuspidor", portoes[2].dir * (36.0 + i) + portoes[2].dir.cross(Vector3.UP) * (i % 3 - 1)))
	var nivel2_saiu := [false]
	t = await ate(func(): return bando.any(func(e): return not is_instance_valid(e) or e.health <= 0.0), 60.0, func():
		nivel2_saiu[0] = nivel2_saiu[0] or raio(vigias[2]) > main.MURO_RAIO + 1.0)
	ver(t > 0.0 and not nivel2_saiu[0], "bando de cuspidores no portão de um nível 2: um de nível 3 dá a volta e bate neles (%.0f s)" % t)
	t = await ate(func(): return main.atacantes().is_empty(), 60.0)
	ver(t > 0.0, "e os vigias acabam com o bando (%.0f s)" % t)


## Poucos vivos: até os recrutas abrem o portão e vão bater neles; não com outra leva chegando, e quem se fere volta.
func sobras() -> void:
	await novo_dia(1)
	main._start_night()
	main.menu.close()
	main.levas.clear()
	main.spawn_queue = 0
	await limpar()
	main.phase_left = 200.0
	for g in portoes:
		g.reerguer()
	var sino: float = main.bell.health
	# outra leva a segundos de chegar: ficam no posto
	main.levas = [[195.0, 0]]
	var l := [monstro("enfumado", portoes[0].dir * 30.0), monstro("enfumado", portoes[0].dir * 31.5), monstro("cuspidor", portoes[2].dir * 34.0)]
	for e in l:
		e.set_physics_process(false)
	await ate(func(): return false, 3.0)
	ver(vigias.all(func(v): return raio(v) < main.MURO_RAIO) and portoes.all(func(g): return not g.aberto), "com outra leva chegando, ninguém sai")
	main.levas.clear()
	for e in l:
		e.set_physics_process(true)
	var saiu := {}
	var t := await ate(func(): return main.atacantes().is_empty(), 60.0, func():
		for v in vigias:
			if raio(v) > main.MURO_RAIO + 1.0:
				saiu[v] = true)
	ver(t > 0.0 and saiu.size() >= 1, "poucos vivos: os recrutas saem (%d) e derrubam os três (%.0f s)" % [saiu.size(), t])
	t = await ate(func(): return vigias.all(func(v): return v.dead or no_posto(v)) and portoes.all(func(g): return not g.aberto), 45.0)
	ver(t > 0.0 and main.bell.health >= sino, "voltam, os portões se fecham e o Sino não levou nada (%.0f s)" % t)
	# ferido lá fora: larga a caça e volta
	for v in vigias:
		v.levantar()
		v.health = v.max_health
	var longe = monstro("cuspidor", portoes[0].dir * 40.0)
	longe.max_health = 1e6
	longe.health = 1e6
	longe.damage = 0.0  # não morre: se o cuspe doesse, o ferido cairia no caminho por sorteio
	t = await ate(func(): return raio(vigias[0]) > main.MURO_RAIO + 3.0, 25.0)
	vigias[0].health = vigias[0].max_health * 0.2
	var t2 := await ate(func(): return no_posto(vigias[0]), 25.0)
	ver(t > 0.0 and t2 > 0.0, "ferido, volta para o posto (saiu em %.0f s, voltou em %.0f s; caído: %s, a %.0f m do sino)" % [t, t2, vigias[0].dead, raio(vigias[0])])


## Fecha a passagem do vigia 0 ao lado da estrada com rochas, e depois com árvores.
func rocha() -> void:
	for tipo in ["pedra", "madeira"]:
		await novo_dia(3)
		var v = vigias[0]
		var fora = main.patrulha.fora
		await ate(func(): return fora.pronto, 5.0)
		var ang: float = atan2(portoes[0].dir.z, portoes[0].dir.x) + 0.35
		var dir := Vector3(cos(ang), 0, sin(ang))
		var postos := []
		for k in 14:
			var n = ResourceScript.new()
			n.kind = tipo
			n.bioma = "vila"
			n.position = dir * (main.MURO_RAIO + 0.8 + k * 1.0)
			main.add_child(n)
			n.global_position.y = main.altura(n.position)
			postos.append(n)
		await get_tree().physics_frame
		fora.medir(true)
		v.global_position = dir.rotated(Vector3.UP, 0.12) * (main.MURO_RAIO + 4.6)
		v.global_position.y = main.altura(v.global_position) + 0.1
		var ate_la: Vector3 = dir.rotated(Vector3.UP, -0.16) * (main.MURO_RAIO + 4.6)
		var alto := [0.0]
		var clipes := {}
		var r = main.patrulha.de(v)
		r.fase = "muro"
		r.sentido = 1  # para o lado das rochas
		var passou := await ate(func(): return Util.flat_dist(v.global_position, ate_la) < 2.0, 40.0, func():
			alto[0] = maxf(alto[0], v.global_position.y - main.altura(v.global_position))
			clipes[v.clipe] = true)
		if tipo == "pedra":
			ver(passou > 0.0 and alto[0] > 0.5 and clipes.has("escalar"), "cercado de rochas, escala e passa (%.0f s, subiu %.1f m)" % [passou, alto[0]])
		else:
			ver(alto[0] < 0.4 and not clipes.has("escalar"), "cercado de árvores, não sobe em nenhuma (passou por outro lado: %s; subiu %.1f m)" % [passou > 0.0, alto[0]])
		for n in postos:
			n.queue_free()
		await get_tree().physics_frame
		fora.medir(true)
