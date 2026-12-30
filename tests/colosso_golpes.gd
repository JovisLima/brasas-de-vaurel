## Mede a luta dos colossos: cada um anda na rota com um jogador grudado nele. Conta os golpes, confere que
## nenhum se repete em seguida, que o corpo não pula e que ele avança (com alguém grudado, ao menos 30% do que andaria
## sozinho), e soma o dano por segundo.
## godot --headless --path . res://tests/colosso_golpes.tscn -- [volta] [semente=7] [segundos] [tipos...]
## Um tipo pode levar o elemento da variante: carapacu+fogo.
## "volta": o jogador dá a volta nele e fica parado no mapa durante cada golpe, em vez de grudado na frente e girando
## junto com o corpo. É a medida justa para comparar quem vira o corpo inteiro com quem só torce o tronco.
extends Node

const Estados = preload("res://scripts/estados_elementais.gd")
const TIPOS := ["eco", "carapacu", "mae_lodo", "tecelao", "arauto", "sentinela", "silencio"]
var falhas := 0
var volta := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://golpes_temporada_%d.json" % OS.get_process_id()
	Save.account_path = "user://golpes_conta_%d.json" % OS.get_process_id()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	_rodar.call_deferred()


func _rodar() -> void:
	var args := Array(OS.get_cmdline_user_args())
	volta = "volta" in args
	args.erase("volta")
	var semente := 7
	for a: String in args.filter(func(x: String) -> bool: return x.begins_with("semente=")):
		semente = int(a.substr(8))
		args.erase(a)
	var tempo := float(args[0]) if args.size() > 0 else 60.0
	var tipos: Array = args.slice(1) if args.size() > 1 else TIPOS
	seed(semente)
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240  # mesmo passo de física de 1/60 s com o tempo acelerado
	Engine.max_physics_steps_per_frame = 32
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.state = "playing"
	main.set_process(false)  # sem noite, bichos nem relógio: só o colosso
	main.bell.max_health = 1e9
	main.bell.health = 1e9
	for tipo in tipos:
		await _medir(main, tipo, tempo)
	print("FALHAS: %d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func _medir(main, tipo: String, tempo: float) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await get_tree().physics_frame
	main._spawn_boss(tipo.get_slice("+", 0), 0, tipo.get_slice("+", 1) if "+" in tipo else "")
	var c = main.colossus
	main.colossus = null
	var p = main.player
	p.set_physics_process(false)
	p.max_health = 1e7
	p.health = 1e7
	var ini: Vector3 = c.global_position
	var sozinho: float = c.speed * tempo
	var novo: bool = "golpe" in c
	var conta := {}
	var ordem: Array = []
	var por_golpe := {}  # dano médio de cada golpe por vez usado: não depende de quantas vezes o sorteio trouxe cada um
	var vida: float = p.health
	var antes := ""
	var maior := 0.0
	var t := 0.0
	var a := 0.0
	while t < tempo and is_instance_valid(c):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if p.health < vida and novo and not c.luta.ultimos.is_empty():
			var qual: String = c.luta.ultimos[0]
			por_golpe[qual] = float(por_golpe.get(qual, 0.0)) + vida - p.health
		vida = p.health
		# grudado na frente, um pouco de lado, à distância de quem luta com espada
		if not volta:
			a = c.visual.rotation.y + 0.7 * sin(t * 0.6)
		elif not novo or c.golpe == "":
			a = t * 0.9
		var onde: Vector3 = c.global_position + Vector3(-sin(a), 0, -cos(a)) * (float(c.hit_radius) + 1.3)
		p.global_position = Vector3(onde.x, main.altura(onde) + 0.1, onde.z)
		p.velocity = Vector3.ZERO
		p.dead = false
		Estados.passo_jogador(p, get_physics_process_delta_time())  # o choque e a queimadura também passam
		maior = maxf(maior, absf(c.visual.position.y))
		if novo:
			if c.golpe != "" and antes == "":
				ordem.append(c.golpe)
				conta[c.golpe] = int(conta.get(c.golpe, 0)) + 1
			antes = c.golpe
	var repete := 0
	for i in range(1, ordem.size()):
		if ordem[i] == ordem[i - 1]:
			repete += 1
	var dps: float = (1e7 - p.health) / t
	for n in por_golpe:
		por_golpe[n] = snappedf(por_golpe[n] / maxi(1, conta.get(n, 1)), 0.1)
	print("%s: %s, repetidos %d, corpo fora do chão até %.2f m, avançou %.0f m, dano por segundo %.1f, dano de cada golpe %s" % [tipo, conta, repete, maior, c.global_position.distance_to(ini), dps, por_golpe])
	if novo and (repete > 0 or conta.size() < 3 or maior > 0.7 or c.global_position.distance_to(ini) < sozinho * 0.3):
		falhas += 1
		print("  FALHOU")
	c.queue_free()
