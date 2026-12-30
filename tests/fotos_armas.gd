## Fotos das armas: passivas, Especial e Suprema das lendárias. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_armas.tscn -- <pasta de saída>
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


func ir(pos: Vector3, s: float = 1.2) -> void:
	main.player.global_position = pos + Vector3(0, 1, 0)
	main.player.velocity = Vector3.ZERO
	await espera(s)


func _inimigos(centro: Vector3, n: int) -> Array:
	var r: Array = []
	for i in n:
		var a := TAU * i / n
		var e = main._make_enemy("enfumado", centro + Vector3(cos(a), 0, sin(a)) * 3.5 + Vector3(0, 0.3, 0))
		e.set_physics_process(false)
		e.max_health = 1e6
		e.health = 1e6
		r.append(e)
	return r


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
	var fov0: float = main.camera.fov
	main.camera.fov = 30.0
	var centro := Vector3(30, 0, 34)
	await ir(centro, 1.0)
	var es := _inimigos(centro, 6)
	# Maça da Fonte Morna: passiva (fonte a cada 4 golpes)
	p.weapon_id = "maca_fonte"
	p.apply_loadout()
	for i in 4:
		p.attack_cd = 0.0
		p._attack()
		await espera(0.15)
	p.health = p.max_health * 0.5
	await espera(0.8)
	await foto("armas_01_maca_fonte_passiva")
	p.furia = Game.SUPREMA_GOLPES
	p.suprema_cd = 0.0
	p.usar_arma(true)
	await espera(1.0)
	await foto("armas_02_maca_nascente_suprema")
	# Lâmina do Primeiro Sino: Suprema
	p.weapon_id = "lamina_sino"
	p.apply_loadout()
	await espera(0.3)
	p.furia = Game.SUPREMA_GOLPES
	p.suprema_cd = 0.0
	p.usar_arma(true)
	await espera(0.15)
	await foto("armas_03_lamina_sino_rachado")
	await espera(0.8)
	# Tenaz: Muralha de Carapaça
	p.weapon_id = "tenaz_carapacu"
	p.apply_loadout()
	p.furia = Game.SUPREMA_GOLPES
	p.suprema_cd = 0.0
	p.usar_arma(true)
	await espera(0.4)
	await foto("armas_04_tenaz_muralha_de_carapaca")
	# Badalo: Especial (HUD com C e Tab)
	p.weapon_id = "badalo_arauto"
	p.apply_loadout()
	p.arma_cd = 0.0
	p.furia = 10
	p.usar_arma(false)
	await espera(0.3)
	await foto("armas_05_badalo_toque_e_hud")
	for e in es:
		if is_instance_valid(e):
			e.queue_free()
	main.camera.fov = fov0
	# forja do Ivo com a lendária nova
	main.oficinas["ivo"] = 3
	main._open_forge(p)
	await espera(0.5)
	for b in main.menu.list.get_children():
		if b is Button and String(b.get_meta("rotulo", b.text)).contains("Fonte Morna"):
			b.grab_focus()
	await espera(0.4)
	await foto("armas_06_forja_lendarias")
	get_tree().quit()
