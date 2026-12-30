## Fotos da mira das habilidades de disparo, com a câmera do jogo: Corte do Sino, Orbe e Eclipse Profano, funda e
## Chuva de Pedras, de dia, de noite e na neve. Precisa de tela ou xvfb:
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/fotos_mira.tscn -- <pasta de saída>
extends Node

const Util = preload("res://scripts/util.gd")

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.9)
	print("foto: ", nome)


func mirar(nome: String, onde: Vector3, acao: String, dir: Vector3, inimigos: Array, andar: String = "") -> void:
	var p = main.player
	p.global_position = Vector3(onde.x, main.altura(onde) + 0.3, onde.z)
	p.velocity = Vector3.ZERO
	p.arma_cd = 0.0
	p.skill_cd = 0.0
	p.skill2_cd = 0.0
	p.furia = Game.SUPREMA_GOLPES
	p.suprema_cd = 0.0
	main.camera.global_position = p.global_position + main.CAMERA_OFFSET
	var lado := Vector3(dir.z, 0, -dir.x)
	var feitos: Array = []
	for i in inimigos:
		var q: Vector3 = p.global_position + dir * i.y + lado * i.x
		q.y = main.altura(q) + 0.2
		var e = main._make_enemy("bruto", q)
		e.set_physics_process(false)
		e.health = 1e6
		e.max_health = 1e6
		feitos.append(e)
	p.facing = dir
	p._mira_mouse = false
	p._mira_no_analogico = true
	await espera(1.5)
	p.facing = dir
	Input.action_press(acao)
	await espera(0.1)
	p._mira_no_analogico = true
	if andar != "":
		Input.action_press(andar)
	await espera(0.9)
	await foto(nome)
	if andar != "":
		Input.action_release(andar)
	Input.action_release(acao)
	await espera(0.25)
	if nome.begins_with("1") or nome.begins_with("4"):
		await foto(nome + "_solta")
	await espera(1.5)
	for e in feitos:
		if is_instance_valid(e):
			e.queue_free()


func args_tem(nome: String) -> bool:
	return nome in OS.get_cmdline_user_args()


var _quadro := 0
func quadros(n: int, a_cada: Callable) -> void:
	for i in n:
		a_cada.call(float(i) / n)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(pasta.path_join("v_%04d.jpg" % _quadro), 0.92)
		_quadro += 1


## Quadros para um vídeo curto: mirar girando, andar de lado mirando e disparar (rodar com --fixed-fps 30).
func video(campo: Vector3) -> void:
	var p = main.player
	main.hud.visible = false
	p.global_position = Vector3(campo.x, main.altura(campo) + 0.3, campo.z)
	for v in [Vector3(7, 0, -3), Vector3(8, 0, 2.5), Vector3(8.5, 0, 0.8)]:
		var q: Vector3 = p.global_position + v
		q.y = main.altura(q) + 0.2
		var e = main._make_enemy("bruto", q)
		e.set_physics_process(false)
		e.max_health = 1e6
		e.health = 1e6
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	var olhar := func():
		cam.global_position = p.global_position + Vector3(2.5, 8.0, 9.5)
		cam.look_at(p.global_position + Vector3(3.5, 0.6, 0), Vector3.UP)
	olhar.call()
	cam.make_current()
	p._mira_mouse = false
	for passo in [["arma_especial", "cetro_brasa_negra", 0.75, -0.3], ["arma_especial", "lamina_sino", -0.5, 0.35], ["skill", "lamina_sino", -0.5, 0.4]]:
		p.weapon_id = passo[1]
		p.apply_loadout()
		p.arma_cd = 0.0
		p.skill_cd = 0.0
		var gira := func(u: float):
			olhar.call()
			var s := lerpf(float(passo[2]), float(passo[3]), smoothstep(0.1, 0.7, u))
			p._mira_no_analogico = true
			if p.mira_acao != "":
				p.facing = Vector3(cos(s), 0, sin(s))
		p.facing = Vector3(cos(passo[2]), 0, sin(passo[2]))
		await espera(0.5)
		Input.action_press(passo[0])
		await quadros(20, gira.bind())
		Input.action_press("move_up" if float(passo[2]) > 0.0 else "move_down")
		await quadros(35, func(_u): gira.call(0.2 + _u * 0.8))
		Input.action_release("move_up")
		Input.action_release("move_down")
		await quadros(8, func(_u): gira.call(1.0))
		Input.action_release(passo[0])
		await quadros(50 if passo[1] == "cetro_brasa_negra" else 28, func(_u): olhar.call())


func _run() -> void:
	var p = main.player
	Game.settings["tremor"] = false
	await espera(0.4)
	main._choose_oficio(p, "batedor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	p.arvore = ["o1", "o2", "o3"]
	var campo := Vector3(-8, 0, 104)
	var dir := Vector3(1, 0, -0.35).normalized()
	await espera(3.0)
	p.weapon_id = "cetro_brasa_negra"
	p.apply_loadout()
	if args_tem("video"):
		await video(campo)
		get_tree().quit(0)
		return
	await mirar("1_orbe", campo, "arma_especial", dir, [Vector2(0.3, 8.0), Vector2(2.0, 9.0), Vector2(-4.5, 7.0)])
	await mirar("2_eclipse_livre", campo, "arma_suprema", dir, [])
	p.weapon_id = "lamina_sino"
	p.apply_loadout()
	await mirar("3_corte", campo, "arma_especial", dir, [Vector2(0.5, 4.0), Vector2(-1.0, 6.5), Vector2(4.0, 5.0)], "move_down")
	await mirar("4_funda", campo, "skill", dir, [Vector2(0.4, 9.0), Vector2(-4.0, 6.0)])
	await mirar("5_chuva", campo, "skill2", dir, [Vector2(0.4, 9.0), Vector2(-4.0, 6.0), Vector2(5.0, 8.0), Vector2(-7.0, 9.0)])
	# neve: procura um ponto do bioma gelado
	var neve := Vector3.ZERO
	for i in 20000:
		var q := Vector3(randf_range(-420, 420), 0, randf_range(-420, 420))
		if main.clima_em(q) == "frio" and main.relevo.inclinacao(q) < 0.05:
			neve = q
			break
	p.weapon_id = "cetro_brasa_negra"
	p.apply_loadout()
	await mirar("6_neve", neve, "arma_especial", dir, [Vector2(0.3, 8.0)])
	main._start_night()
	await espera(6.0)
	await mirar("7_noite", campo, "arma_especial", dir, [Vector2(0.3, 8.0), Vector2(2.0, 9.0)])
	get_tree().quit(0)
