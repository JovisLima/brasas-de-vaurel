## Fotos dos ofícios novos: Sala dos Ofícios com o Bardo e o Caçador, a Canção de Vaurel e o laço prendendo um Enfumado. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_oficios.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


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
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


## Câmera mais perto do que a do jogo, para o print mostrar o efeito.
func perto(alvo: Vector3, longe: float = 7.0) -> void:
	main.camera_cena = true
	main.camera.global_position = alvo + Vector3(0, longe * 0.85, longe)
	main.camera.look_at(alvo + Vector3(0, 0.8, 0))


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.hud.show_message("", 0.01)
	# Sala dos Ofícios: os dois manequins novos
	var mans: Array = main.lobby.manequins.filter(func(n): return String(n.get_meta("oficio")) in ["bardo", "cacador"])
	var meio: Vector3 = (mans[0].global_position + mans[1].global_position) / 2.0
	p.global_position = meio + Vector3(8.0, 1, 4.0)
	await espera(1.0)
	main.camera_cena = true
	main.moradores.set_process(false)
	for g in main.moradores.gente:
		g["no"].visible = false
	main.camera.global_position = meio + Vector3(7.5, 3.0, 0.3)
	main.camera.look_at(meio + Vector3(0, 1.2, 0))
	await espera(0.3)
	await foto("oficios_1_sala")
	main.camera_cena = false
	main.moradores.set_process(true)
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	main.phase_left = main.duracao_dia() * 0.6
	# Bardo cantando no meio do grupo
	main._choose_oficio(p, "bardo", false)
	main.menu.close()
	var lugar := Vector3(-14, 0, 22)
	p.global_position = lugar + Vector3(0, 1, 0)
	p.facing = Vector3(0, 0, 1)
	await espera(0.6)
	p._use_skill()
	await espera(1.5)
	perto(p.global_position, 10.0)
	await foto("oficios_2_cancao")
	main.camera_cena = false
	# Caçador: três laços e um Enfumado preso
	p.cantando_left = 0.0
	main._choose_oficio(p, "cacador", false)
	main.menu.close()
	for k in 3:
		p.skill_cd = 0.0
		p.global_position = lugar + Vector3(-3.0 + k * 3.0, 1, 0)
		p._use_skill()
		await espera(0.1)
	p.global_position = lugar + Vector3(0, 1, -2.5)
	var lacos := get_tree().get_nodes_in_group("traps").filter(func(t): return t.kind == "laco")
	await espera(0.6)
	perto(lugar, 6.0)
	await foto("oficios_3_lacos")
	var e = main._make_enemy("enfumado", lacos[0].global_position + Vector3(0, 0.3, 0))
	await espera(0.5)
	perto(lugar, 6.0)
	await foto("oficios_4_preso")
	get_tree().quit()
