## Mede o desempenho em pontos do mapa (vila, regiões, ninho, noite cheia, colosso).
## Uso (precisa de tela ou xvfb): godot --path . res://tests/desempenho.tscn -- [saida.txt] [fotos/] [alta|media|baixa]
## Imprime, para cada ponto: ms por quadro, ms de processo e de física, chamadas de desenho,
## objetos e triângulos desenhados, e quantos nós existem.
extends Node

var main
var linhas: PackedStringArray = []
var pasta_fotos := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _medir(nome: String, quadros: int = 30) -> void:
	await get_tree().create_timer(1.5).timeout
	var soma_q := 0.0
	var pior := 0.0
	var soma_p := 0.0
	var soma_f := 0.0
	var dc := 0.0
	var obj := 0.0
	var tri := 0.0
	var t0 := Time.get_ticks_usec()
	for i in quadros:
		await get_tree().process_frame
		var t1 := Time.get_ticks_usec()
		var q := (t1 - t0) / 1000.0
		t0 = t1
		soma_q += q
		pior = maxf(pior, q)
		soma_p += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		soma_f += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		obj += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		tri += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var n := float(quadros)
	var l := "%-22s quadro %6.1f ms (pior %6.1f) | processo %5.1f ms | física %5.1f ms | desenho %5d | objetos %5d | triângulos %8d | nós %6d | inimigos %3d" % [
		nome, soma_q / n, pior, soma_p / n, soma_f / n, int(dc / n), int(obj / n), int(tri / n),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), get_tree().get_nodes_in_group("enemies").size()]
	print("DESEMPENHO ", l)
	linhas.append(l)
	if pasta_fotos != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta_fotos.path_join(nome + ".png"))


func _ir(pos: Vector3) -> void:
	pos.y = main.altura(pos) + 1.0
	main.player.global_position = pos
	main.player.velocity = Vector3.ZERO


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "user://desempenho.txt"
	pasta_fotos = args[1] if args.size() > 1 else ""
	if args.size() > 2:
		Game.settings["qualidade"] = args[2]
		main.Qualidade.aplicar(main)
	await get_tree().create_timer(0.5).timeout
	main.menu.close()
	main.menu.close()
	if main.has_method("_choose_oficio"):
		main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await get_tree().create_timer(1.0).timeout
	if main.has_node("Cenas") or main.get("cenas") != null:
		if main.cenas.has_method("pular"):
			main.cenas.pular()
	main.menu.close()
	await _medir("1_vila")
	for r in main.regioes.slice(0, 4):
		_ir(r["centro"])
		await _medir("2_regiao_" + String(r["bioma"]))
	var pn: Array = main.rota_do_ninho(0)
	_ir(pn[0])
	await _medir("3_ninho")
	# noite cheia: 40 Enfumados em volta da vila e um colosso a caminho
	_ir(Vector3(0, 0, 12))
	main._start_night()
	main.spawn_queue = 0
	for i in 40:
		main._spawn_enemy(false)
	await _medir("4_noite_40_inimigos")
	if main.colossus == null or not is_instance_valid(main.colossus):
		main._spawn_boss("carapacu")
	_ir(main.colossus.global_position + Vector3(0, 0, 10))
	await _medir("5_perto_do_colosso")
	var f := FileAccess.open(saida, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(linhas) + "\n")
	print("DESEMPENHO FIM")
	get_tree().quit()
