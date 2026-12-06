## Fotos dos modelos do Tripo no jogo (por enquanto só o Ivo). Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_tripo.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")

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


func cam(de: Vector3, olha: Vector3) -> void:
	main.camera.global_position = de
	main.camera.look_at(olha)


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
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.35
	var ivo: Node3D = main.ivo
	var frente: Vector3 = -ivo.global_basis.z
	frente.y = 0
	frente = frente.normalized() if frente.length() > 0.1 else Vector3.FORWARD
	var lado := Vector3(-frente.z, 0, frente.x)
	var c: Vector3 = ivo.global_position
	# 1. câmera do jogo, jogador ao lado do Ivo
	p.global_position = c + frente * 3.0 + lado * 1.5 + Vector3(0, 1, 0)
	await espera(1.5)
	await foto("ivo_01_camera_do_jogo")
	main.hud.visible = false
	main.camera_foto = true
	p.global_position = c + frente * 30.0 + Vector3(0, 1, 0)
	# 2. de perto, de frente e de costas
	cam(c + frente * 3.6 + lado * 1.2 + Vector3(0, 2.2, 0), c + Vector3(0, 1.1, 0))
	await espera(0.6)
	await foto("ivo_02_de_perto")
	cam(c - frente * 3.6 - lado * 1.2 + Vector3(0, 2.2, 0), c + Vector3(0, 1.1, 0))
	await espera(0.4)
	await foto("ivo_03_de_costas")
	# 3. o Ivo antigo ao lado do novo
	var raiz := Node3D.new()
	main.add_child(raiz)
	raiz.global_position = c + lado * 2.2
	raiz.look_at(raiz.global_position + frente, Vector3.UP)
	Modelos.personagem(raiz, "character-medium", "criminal-masculine", 1.95, Color(0.85, 0.7, 0.6))
	cam(c + frente * 5.0 + lado * 1.1 + Vector3(0, 2.4, 0), c + lado * 1.1 + Vector3(0, 1.0, 0))
	await espera(0.5)
	await foto("ivo_04_antigo_e_novo")
	raiz.queue_free()
	# 4. as animações reaproveitadas no modelo novo
	var base: Vector3 = c + frente * 8.0
	var nos := []
	var anims := ["idle", "walk", "run", "attack", "punch", "death"]
	for i in anims.size():
		var r := Node3D.new()
		main.add_child(r)
		r.global_position = base + lado * (float(i) - 2.5) * 1.9
		r.look_at(r.global_position + frente, Vector3.UP)
		var n := Tripo.personagem(r, "npc_ivo", 1.95)
		nos.append(n)
	var marcas := [0.25, 0.5, 0.75]
	for k in marcas.size():
		for i in anims.size():
			var ap: AnimationPlayer = nos[i].get_node("Anim")
			ap.play(anims[i])
			ap.seek(ap.current_animation_length * marcas[k], true)
			ap.pause()
		cam(base + frente * 7.5 + Vector3(0, 3.2, 0), base + Vector3(0, 1.0, 0))
		await espera(0.3)
		await foto("ivo_05_animacoes_%d" % (k + 1))
	get_tree().quit()
