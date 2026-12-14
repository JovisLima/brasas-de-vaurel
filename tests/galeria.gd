## Foto de dia com todos os inimigos e colossos lado a lado, para conferir os modelos.
## Uso: godot --path . --rendering-driver opengl3 res://tests/galeria.tscn -- <pasta de saída>
extends Node

var main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _shot(out_dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("foto: ", name)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://"
	await get_tree().create_timer(0.3).timeout
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.begin_season()
	main.menu.close()
	main.phase_left = 999.0
	for en in get_tree().get_nodes_in_group("enemies"):
		en.queue_free()
	var p = main.player
	p.global_position = Vector3(0, 1, 22)
	p.set_physics_process(false)
	var x := -7.0
	for kind in ["enfumado", "rastejante", "cuspidor", "bruto", "pavio", "lodinho"]:
		var e = main._make_enemy(kind, Vector3(x, 0.3, 24.5))
		e.set_physics_process(false)
		e.visual.rotation.y = PI  # de frente para a câmera
		x += 2.8
	await get_tree().create_timer(6.0).timeout
	await _shot(out_dir, "galeria_inimigos")
	for en in get_tree().get_nodes_in_group("enemies"):
		en.queue_free()
	for kind in ["carapacu", "mae_lodo", "tecelao", "arauto", "silencio"]:
		main.day = main.BOSS_NIGHTS.find_key(kind)
		main._spawn_boss(kind)
		var b = main.colossus
		b.global_position = p.global_position + Vector3(7, 0.3, 3)
		b.set_physics_process(false)
		b.visual.rotation.y = PI * 0.75
		await get_tree().create_timer(0.6).timeout
		main.is_night = false
		await _shot(out_dir, "galeria_" + kind)
		b._remove()
		main.colossus = null
	get_tree().quit()
