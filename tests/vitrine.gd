## Fotos de perto do equipamento visível: armaduras, armas comuns, raras e lendárias, e o treino dos vigias.
## Uso: godot --path . --rendering-driver opengl3 res://tests/vitrine.tscn -- <pasta de saída>
extends Node

const PlayerScript = preload("res://scripts/player.gd")
const VigiaScript = preload("res://scripts/vigia.gd")

var main
var cam: Camera3D
var bonecos: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _shot(out_dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("foto: ", name)


func _limpar() -> void:
	for b in bonecos:
		b.queue_free()
	bonecos.clear()


## Uma fila de personagens de frente para a câmera (ou de costas).
func _fila(itens: Array, campo: String, costas: bool = false) -> void:
	_limpar()
	var x := -1.6 * (itens.size() - 1) / 2.0
	for id in itens:
		var p = PlayerScript.new()
		p.main = main
		if campo == "arma":
			p.weapon_id = id
			p.armor_id = "couraca_pedra"
		else:
			p.armor_id = id
			p.weapon_id = "machado_pedra"
		main.add_child(p)
		p.remove_from_group("players")
		p.set_physics_process(false)
		p.global_position = Vector3(x, 0.0, 26.0)
		p.visual.rotation.y = 0.0 if costas else PI
		bonecos.append(p)
		x += 1.6


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://"
	await get_tree().create_timer(0.3).timeout
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.begin_season()
	main.menu.close()
	main.phase_left = 999.0
	main.player.global_position = Vector3(0, 1, 10)
	main.player.set_physics_process(false)
	for v in get_tree().get_nodes_in_group("vigias"):
		v.set_physics_process(false)
	cam = Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	cam.make_current()

	cam.global_position = Vector3(0, 2.1, 33.0)
	cam.look_at(Vector3(0, 1.0, 26.0))
	_fila(["nenhuma", "gibao_casca", "couraca_pedra", "manto_sal", "carapaca", "couraca_brasa"], "armadura")
	await get_tree().create_timer(1.0).timeout
	await _shot(out_dir, "vitrine_armaduras")
	_fila(["nenhuma", "gibao_casca", "couraca_pedra", "manto_sal", "carapaca", "couraca_brasa"], "armadura", true)
	await get_tree().create_timer(1.0).timeout
	await _shot(out_dir, "vitrine_armaduras_costas")
	_fila(["machado_madeira", "machado_pedra", "martelo_pedra", "lanca_sal", "racha_nevoa", "lanca_mare"], "arma")
	await get_tree().create_timer(1.0).timeout
	await _shot(out_dir, "vitrine_armas")
	_fila(["lamina_sino", "tenaz_carapacu", "malho_lodo", "fuso_cinza", "badalo_arauto"], "arma")
	await get_tree().create_timer(1.0).timeout
	await _shot(out_dir, "vitrine_lendarias")
	_fila(["montante_caldeira", "punhos_rocha", "foice_nevoa", "ancora_mare", "presas_eco", "arco_sentinela"], "arma")
	await get_tree().create_timer(1.0).timeout
	await _shot(out_dir, "vitrine_elementais")
	# golpe congelado no meio, para ver a arma em movimento
	for b in bonecos:
		var ap: AnimationPlayer = b.modelo.get_node("Anim")
		ap.play("attack", 0.0)
		ap.seek(0.35, true)
		ap.pause()
	await get_tree().create_timer(0.3).timeout
	await _shot(out_dir, "vitrine_golpe")
	_limpar()
	# vigias nos três níveis de treino
	var x := -2.0
	for n in [1, 2, 3]:
		var v = VigiaScript.new()
		v.main = main
		v.nome = "Nível %d" % n
		v.post = Vector3(x, 0, 26.0)
		main.add_child(v)
		v.set_physics_process(false)
		v.global_position = v.post
		v.visual.rotation.y = PI
		v.set_nivel(n)
		bonecos.append(v)
		x += 2.0
	await get_tree().create_timer(1.0).timeout
	await _shot(out_dir, "vitrine_vigias")
	_limpar()
	# oficinas no nível máximo e uma arma lendária caída
	main.set_oficina("ivo", 3)
	main.set_oficina("nena", 3)
	cam.global_position = Vector3(9.0, 5.0, 6.0)
	cam.look_at(Vector3(7.0, 0.8, -2.0))
	await get_tree().create_timer(1.0).timeout
	await _shot(out_dir, "vitrine_forja3")
	cam.global_position = Vector3(-3.5, 5.0, 0.0)
	cam.look_at(Vector3(-3.8, 0.8, -8.5))
	await get_tree().create_timer(0.5).timeout
	await _shot(out_dir, "vitrine_curtume3")
	main._soltar_arma("badalo_arauto", Vector3(3.0, 0, 9.0))
	cam.global_position = Vector3(3.0, 3.0, 15.0)
	cam.look_at(Vector3(3.0, 1.5, 9.0))
	await get_tree().create_timer(1.0).timeout
	await _shot(out_dir, "vitrine_arma_caida")
	# loja do Ivo com a forja no nível 3
	for k in Game.stock.keys():
		Game.add(k, 40)
	Game.unlocks["arma:tenaz_carapacu"] = true
	main._open_forge(main.player, "arma")
	await get_tree().create_timer(0.3).timeout
	await _shot(out_dir, "vitrine_loja_ivo")
	main.menu.close()
	# visão normal do jogo, com a Lâmina do Primeiro Sino e a Couraça Brasa-Viva
	cam.clear_current()
	main.player.weapon_id = "lamina_sino"
	main.player.armor_id = "couraca_brasa"
	main.player.apply_loadout()
	main.player.global_position = Vector3(2, 0.2, 8)
	await get_tree().create_timer(0.8).timeout
	await _shot(out_dir, "vitrine_jogo")
	# o mapa inteiro visto de cima
	cam.make_current()
	cam.fov = 60.0
	cam.far = 1500.0
	cam.global_position = Vector3(0, 430, 60)
	cam.look_at(Vector3(0, 0, 0))
	main.mist_node.visible = false
	main.env.fog_enabled = false
	await get_tree().create_timer(0.5).timeout
	await _shot(out_dir, "mapa_de_cima")
	main.mist_node.visible = true
	main.env.fog_enabled = true
	# um colosso subindo num ninho, visto da vila (facho, aviso e mapinha)
	cam.clear_current()
	main._spawn_boss("arauto", 0)
	main.player.global_position = main.regioes[0]["centro"] + Vector3(0, 0.5, 0)
	await get_tree().create_timer(1.0).timeout
	main._update_hud()
	await _shot(out_dir, "colosso_a_caminho")
	get_tree().quit()
