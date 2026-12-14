## Fotos do chão de cada bioma (antes/depois das texturas). Prefixo do nome no 2º argumento. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_chao.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"
var prefixo := "chao"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	if args.size() > 1:
		prefixo = args[1]
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func ir(pos: Vector3, s: float = 1.2) -> void:
	main.player.global_position = pos + Vector3(0, 1, 0)
	main.player.velocity = Vector3.ZERO
	await espera(s)


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	main.phase_left = 999.0
	main.camera.fov = 55.0
	for v in get_tree().get_nodes_in_group("enemies"):
		v.set_physics_process(false)
	await ir(Vector3(0, 0, 12), 1.5)
	await foto("%s_01_vila" % prefixo)
	var n := 2
	for bioma in ["bosque", "campina", "pedreira", "salinas", "canion", "cinzas", "gelo", "charco"]:
		for pl in main.plateaus:
			if pl["bioma"] == bioma:
				var c: Vector3 = pl["centro"]
				# um pouco antes do centro, vindo da vila, para pegar a borda com o vizinho
				await ir(c - c.normalized() * float(pl["raio"]) * 0.55, 1.5)
				p.health = p.max_health
				await foto("%s_%02d_%s" % [prefixo, n, bioma])
				n += 1
				break
	get_tree().quit(0)
