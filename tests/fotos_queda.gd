## A quebra do Sino-Brasa no mapa de verdade: as rachaduras vistas pela câmera do jogo e a cena final inteira, em fotos.
##   export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json
##   xvfb-run -a godot --path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 20 --resolution 1280x720 \
##     res://tests/fotos_queda.tscn -- <pasta> [dia|noite] [nivel=1] [em=0.5,2.4,3.5,4.4,5.4,6.6,8.4,8.8]
## Uns 4 min e 9 GB (antes: tools/texturas_do_build.py e importar de novo). Não grava nada na conta do jogador.
extends Node

var main
var pasta := "/tmp/queda"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().disable_3d = true
	seed(7)
	Save.season_path = "user://fotos_queda_temporada.json"
	Save.account_path = "user://fotos_queda_conta.json"
	Save.account["tutorial"] = true
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": "barba_01"}
	Game.settings["qualidade"] = "alta"
	var pedidos := Array(OS.get_cmdline_user_args())
	if not pedidos.is_empty():
		pasta = pedidos.pop_front()
	DirAccess.make_dir_recursive_absolute(pasta)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_rodar.call_deferred(pedidos)


func _rodar(pedidos: Array) -> void:
	var em := [0.5, 2.4, 3.5, 4.4, 5.4, 6.6, 8.4, 8.8]
	var noite := false
	var nivel := 1
	for a: String in pedidos:
		if a == "noite":
			noite = true
		elif a.begins_with("nivel="):
			nivel = int(a.substr(6))
		elif a.begins_with("em="):
			em = Array(a.substr(3).split(",")).map(func(x): return float(x))
	await _segundos(0.4)
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _segundos(0.4)
	main.cenas.pular()
	main.menu.close()
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	main.is_night = noite
	main.phase_left = main.duracao_dia() * 0.6
	main.bell.level = nivel
	main.bell.mostrar_nivel()
	var sino: Vector3 = main.bell.global_position
	main.player.global_position = sino + Vector3(3.0, 0.6, -4.5)
	for i in 8:  # monstros já dentro da vila, como na noite em que o sino cai
		var q := sino + Vector3(cos(i * 0.8), 0, sin(i * 0.8)) * (6.0 + i)
		var e = main._make_enemy("bruto" if i % 3 == 0 else "enfumado", Vector3(q.x, main.altura(q), q.z))
		e.set_physics_process(false)
	await _segundos(3.0)
	main.bell.health = main.bell.max_health * 0.3
	await _segundos(2.0)
	await _foto("1_rachado")
	main.queda.forcar = true
	main.queda.ao_fim = func(): pass
	var t0 := Time.get_ticks_msec()
	while main.queda._desmonte != null and not main.queda._desmonte.andar():
		await get_tree().process_frame
	print("repartir a vila: %d ms" % (Time.get_ticks_msec() - t0))
	main.bell.take_damage(1e9)
	await _segundos(0.1)
	print("peças: ", main.queda._pecas.size(), "  somem: ", main.queda._somem.size())
	for t in em:
		while main.queda._t < t:
			await get_tree().process_frame
		await _foto("queda_%04.1f" % t)
	OS.delay_msec(1500)
	get_tree().quit()


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	get_viewport().disable_3d = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.92)
	get_viewport().disable_3d = true
	print("foto ", nome)
