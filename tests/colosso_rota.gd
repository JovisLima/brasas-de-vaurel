## Solta um colosso em cada ninho e mostra onde cada um empaca, em mapas sorteados.
## godot --headless --path . res://tests/colosso_rota.tscn -- <semente> [semente...]
extends Node

const Util = preload("res://scripts/util.gd")
const TEMPO := 130.0  # segundos de jogo para ir do ninho ao portão


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 4.0
	Save.season_path = "user://rota_temporada_%d.json" % OS.get_process_id()
	Save.account_path = "user://rota_conta_%d.json" % OS.get_process_id()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	_rodar.call_deferred()


func _rodar() -> void:
	var ruins := 0
	for s in OS.get_cmdline_user_args():
		seed(int(s))
		var main = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		await get_tree().create_timer(1.0).timeout
		main.state = "playing"
		main.bell.max_health = 1e9
		main.bell.health = 1e9
		var cs := []
		for n in 4:
			main._spawn_boss("carapacu", n)
			var c = main.colossus
			main.colossus = null
			c.speed = 10.0
			c.aggro_range = 0.0
			cs.append({"c": c, "onde": c.global_position, "t": 0.0, "pior": 0.0, "lugar": Vector3.ZERO, "rota": 7})
		var t := 0.0
		while t < TEMPO and cs.any(func(x): return is_instance_valid(x.c) and not x.c.rota.is_empty()):
			await get_tree().create_timer(1.0).timeout
			t += 1.0
			for x in cs:
				if not is_instance_valid(x.c) or x.c.rota.is_empty():
					continue
				if Util.flat_dist(x.c.global_position, x.onde) > 3.0:
					x.onde = x.c.global_position
					x.t = 0.0
				else:
					x.t += 1.0
					if x.t > x.pior:
						x.pior = x.t
						x.lugar = x.onde
						x.rota = x.c.rota.size()
		for n in 4:
			var x: Dictionary = cs[n]
			var chegou: bool = is_instance_valid(x.c) and x.c.rota.is_empty()
			if not chegou:
				ruins += 1
			print("semente %s ninho %d: %s em %d s, parado no máximo %d s em %s (faltavam %d pontos)" % [s, n, "chegou" if chegou else "EMPACOU", t, x.pior, x.lugar.round(), x.rota])
		main.queue_free()
		await get_tree().create_timer(0.5).timeout
	print("ROTA ", "OK" if ruins == 0 else "FALHOU (%d)" % ruins)
	get_tree().quit(0 if ruins == 0 else 1)
