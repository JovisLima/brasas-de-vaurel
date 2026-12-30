## Uma noite de ataque de verdade (levas, torres, vigias, golpes), quadro a quadro: a média esconde a engasgada que o jogador
## sente. Diz, por trecho, o quadro do meio e o pior, quanto foi física e quanto foi script, e o que mudou nos piores quadros.
##   godot --headless --fixed-fps 60 --path . res://tests/noite_ritmo.tscn
## VFX_SEM_TELA=1 monta também os efeitos (sem tela eles ficam de fora). SINO=2: nível do sino (o 3 solta o pulso).
## Variáveis: DIA=9 (noite), SEGUNDOS=95 (de jogo), TRECHO=5 (segundos por linha), PIORES=25, DUROS=sim (monstros que não
## morrem: o aperto maior no portão), BATE=nao (o jogador fica parado),
## DENTRO=sim (portões no chão e a luta em volta do sino, como no print de 29/12), TORRES=8, CLASSE=batedor, ARMA=ancora_mare, RODIZIO=nao (todo monstro anda em todo passo).
## PERFIL=45,55 (com -d no lugar certo: godot --headless -d ...): soma das funções mais caras entre esses segundos.
## Sem --fixed-fps e com PLACA=20 o jogo roda no relógio de verdade, com um desenho de mentira de 20 ms por quadro: mostra a
## bola de neve (quadro atrasado repete os passos da física, que atrasam o quadro). A conta do FPS sai no fim.
extends Node

const Qualidade = preload("res://scripts/qualidade.gd")

## Marca a hora em que chega a vez dele: um no começo e outro no fim da fila de cada etapa.
class Relogio extends Node:
	var fis := 0
	var pro := 0
	var passos := 0
	func _init(ordem: int) -> void:
		process_priority = ordem
		process_physics_priority = ordem
	func _physics_process(_d: float) -> void:
		if passos == 0 or process_priority > 0:
			fis = Time.get_ticks_usec()
		passos += 1
	func _process(_d: float) -> void:
		pro = Time.get_ticks_usec()

var main
var ini := Relogio.new(-1000000)
var fim := Relogio.new(1000000)


func _env(nome: String, padrao: String) -> String:
	return OS.get_environment(nome) if OS.has_environment(nome) else padrao


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	seed(8)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	add_child(ini)
	add_child(fim)
	_run.call_deferred()


func quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	get_viewport().disable_3d = true
	await quadros(2)
	main.menu.close()
	main._choose_oficio(main.player, _env("CLASSE", "armadilheiro"), true)
	main.menu.close()
	await quadros(2)
	main.begin_season()
	if main.cenas.has_method("pular"):
		main.cenas.pular()
	main.menu.close()
	Game.settings["qualidade"] = _env("QUALIDADE", "alta")
	Qualidade.aplicar(main)
	main.teste_dev.imortal = true
	main.teste_dev.sino_imortal = true
	main.bell.level = int(_env("SINO", "3"))
	for g in get_tree().get_nodes_in_group("portoes"):
		g.set_level(2, true)
	for b in get_tree().get_nodes_in_group("bases_torre").slice(0, int(_env("TORRES", "4"))):
		var s = main.StructureScript.new()
		s.kind = "torre"
		s.main = main
		main.add_child(s)
		s.global_position = b.global_position
	await quadros(60)
	main.day = int(_env("DIA", "9"))
	main.rng.seed = 9
	var portao = get_tree().get_nodes_in_group("portoes")[0]
	var lugar: Vector3 = portao.global_position - portao.dir * 3.0
	if _env("DENTRO", "nao") == "sim":
		lugar = Vector3(4.5, 0, 4.5)
		for g in get_tree().get_nodes_in_group("portoes"):
			g.take_damage(1e9, null)
	if _env("RODIZIO", "sim") != "sim":
		load("res://scripts/enemy.gd").rodizio = false
	var placa := int(float(_env("PLACA", "0")) * 1000.0)
	lugar.y = main.altura(lugar) + 0.3
	main.player.global_position = lugar
	if _env("ARMA", "") != "":
		main.player.equipar(_env("ARMA", ""))
		if main.player.weapon_id != _env("ARMA", ""):
			main.player.trocar_arma()
		print("RITMO na mão: ", main.player.weapon_id)
	# como no F1 "Pular para o dia seguinte": quem sobrou das noites anteriores continua atacando
	for n in int(_env("ACUMULA", "0")):
		main.day = int(_env("DIA", "9")) - int(_env("ACUMULA", "0")) + n
		main._start_night()
		await quadros(35 * 60)
		main.teste_dev._tirar_colosso()
		main._start_day()
		await quadros(120)
		print("RITMO noite pulada: ", main.atacantes().size(), " atacantes vivos")
	main._start_night()
	main.spawn_timer = 0.0
	if DisplayServer.get_name() != "headless":
		get_viewport().disable_3d = false
	var duros := _env("DUROS", "nao") == "sim"
	var bate := _env("BATE", "sim") == "sim"
	var total := int(float(_env("SEGUNDOS", "95")) * 60.0)
	var trecho := int(float(_env("TRECHO", "5")) * 60.0)
	var lote: Array = []
	var todos: Array = []
	var novos := {}
	get_tree().node_added.connect(func(n: Node):
		var sc = n.get_script()
		var k: String = sc.resource_path.get_file() if sc != null and sc.resource_path != "" else n.scene_file_path.get_file() if n.scene_file_path != "" else n.get_class()
		novos[k] = int(novos.get(k, 0)) + 1)
	var antes := _conta()
	await get_tree().process_frame
	var t0 := ini.pro
	var inicio := Time.get_ticks_msec()
	var perfil := _env("PERFIL", "").split_floats(",", false)  # com -d: de quando a quando (s) ligar o perfil dos scripts
	for i in total:
		if placa > 0:
			if Time.get_ticks_msec() - inicio > total * 1000 / 60:
				break
			OS.delay_usec(placa)
		if perfil.size() == 2 and EngineDebugger.is_active() and (i == int(perfil[0] * 60.0) or i == int(perfil[1] * 60.0)):
			print("PERFIL ", i)
			EngineDebugger.profiler_enable("scripts", i == int(perfil[0] * 60.0))
		if bate:
			if i % 40 == 0:
				Input.action_press("attack")
			elif i % 40 == 6:
				Input.action_release("attack")
			main.player.global_position = lugar
		if duros and i % 30 == 0:
			for e in get_tree().get_nodes_in_group("enemies"):
				if not e.is_guard and e.bicho == "":
					e.health = e.max_health
		ini.passos = 0
		await get_tree().process_frame
		# process_frame vem antes do _process: aqui os relógios ainda têm as marcas do quadro anterior
		var agora := Time.get_ticks_usec()
		var c := _conta()
		var q := {"i": i, "ms": (agora - t0) / 1000.0, "fis": (agora - ini.fis) / 1000.0 if ini.passos > 0 else 0.0, "passos": ini.passos,
			"scr": (fim.pro - ini.pro) / 1000.0, "nos": c[0] - antes[0], "inimigos": c[1] - antes[1], "obj": c[2] - antes[2], "malhas": c[3] - antes[3], "novos": novos.duplicate()}
		novos.clear()
		q["resto"] = q["ms"] - q["fis"] - q["scr"]
		antes = c
		t0 = agora
		lote.append(q)
		todos.append(q)
		if lote.size() >= trecho:
			_diz(lote, i)
			lote.clear()
	print("RITMO média de %.1f quadros por segundo, %.1f passos de física por quadro" % [todos.size() * 1000.0 / todos.reduce(func(a, q): return a + q["ms"], 0.0),
		todos.reduce(func(a, q): return a + q["passos"], 0.0) / todos.size()])
	todos.sort_custom(func(a, b): return a["ms"] > b["ms"])
	print("RITMO quadro do meio %.1f ms, 1 em 100 passa de %.1f ms, pior %.1f ms" % [todos[todos.size() / 2]["ms"], todos[todos.size() / 100]["ms"], todos[0]["ms"]])
	for q in todos.slice(0, int(_env("PIORES", "25"))):
		print("PIOR %5.1f s: %6.1f ms (física %5.1f em %d passos, scripts %5.1f, resto %5.1f) nós %+d, inimigos %+d, objetos %+d, shaders %+d, entraram %s" % [q["i"] / 60.0, q["ms"],
			q["fis"], q["passos"], q["scr"], q["resto"], q["nos"], q["inimigos"], q["obj"], q["malhas"], q["novos"]])
	print("RITMO FIM")
	get_tree().quit()


func _conta() -> Array:
	return [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), get_tree().get_node_count_in_group("enemies"), int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))]


func _diz(lote: Array, i: int) -> void:
	var o := lote.duplicate()
	o.sort_custom(func(a, b): return a["ms"] < b["ms"])
	var meio := func(k: String) -> float:
		var v := lote.map(func(q): return q[k])
		v.sort()
		return v[v.size() / 2]
	var bravos := get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.is_guard and e.bicho == "")
	print("RITMO até %5.1f s: meio %5.1f ms (física %5.1f, scripts %5.1f, resto %4.1f) | 1 em 20: %5.1f | pior %6.1f | atacantes %d (%d perto da muralha, %d dentro), nós %d" % [(i + 1) / 60.0, meio.call("ms"), meio.call("fis"),
		meio.call("scr"), meio.call("resto"), o[o.size() * 19 / 20]["ms"], o[-1]["ms"], bravos.size(), bravos.filter(func(e): return Vector2(e.global_position.x, e.global_position.z).length() < main.MURO_RAIO + 12.0).size(),
		bravos.filter(func(e): return Vector2(e.global_position.x, e.global_position.z).length() < main.MURO_RAIO - 2.0).size(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
