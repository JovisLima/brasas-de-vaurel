## Fotos para conferir a cor do personagem e se os inimigos aparecem no chão escuro, na câmera do jogo.
## Precisa de tela ou xvfb: godot --path . res://tests/fotos_legibilidade.tscn -- <pasta de saída>
extends Node

const Modelos = preload("res://scripts/modelos.gd")
const Util = preload("res://scripts/util.gd")

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.92)
	print("foto: ", nome)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _limpar_inimigos() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()
		e.queue_free()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	await _esperar(0.5)
	main.menu.close()
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _esperar(0.5)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.player.set_physics_process(false)
	main.hud.show_message("", 0.01)
	for i in main.regioes.size():
		var r: Dictionary = main.regioes[i]
		if String(r.get("bioma", "")) in ["bosque", "pedreira", "charco"] and r.has("guardas"):
			await _no_bioma(String(r["bioma"]), r)
	print("FOTOS LEGIBILIDADE OK")
	get_tree().quit()


func _no_bioma(nome: String, r: Dictionary) -> void:
	_limpar_inimigos()
	var c: Vector3 = r["centro"] + Vector3(6.0, 0, 6.0)
	c.y = main.altura(c)
	main.player.global_position = c + Vector3(0, 0.3, 3.0)
	main.player.visual.rotation.y = PI * 0.8
	var lista := ["bruto", "vulto", "rastejante", "cuspidor", "guardiao"]
	for j in lista.size():
		var p := c + Vector3((j - 2) * 2.4, 0, -1.5)
		p.y = main.altura(p) + 0.2
		var e = main._make_enemy(lista[j], p)
		e.is_guard = true
		e.set_physics_process(false)
		e.global_position = p
		e.visual.rotation.y = PI
		Modelos.tocar_monstro(e.modelo, "andar")
	main.camera_foto = true
	main.camera.global_position = c + Vector3(0, 6.0, 9.0)
	main.camera.look_at(c + Vector3(0, 0.8, 0.5))
	await _esperar(1.5)
	await _foto(nome)
	# de perto, para a pele e a roupa
	if nome == "bosque":
		main.camera.global_position = main.player.global_position + Vector3(0.6, 1.6, 2.6)
		main.camera.look_at(main.player.global_position + Vector3(0, 1.1, 0))
		await _esperar(1.0)
		await _foto("personagem_perto")
	# atrás de uma parede a 2 m: a silhueta tem de aparecer
	if nome == "pedreira":
		var parede: MeshInstance3D = Util.mesh(main, BoxMesh.new(), Color(0.4, 0.38, 0.36), main.player.global_position + Vector3(0, 0.6, 2.0))
		parede.scale = Vector3(1.0, 1.4, 0.3)
		main.camera.global_position = main.player.global_position + Vector3(0, 2.2, 6.0)
		main.camera.look_at(main.player.global_position + Vector3(0, 0.9, 0))
		await _esperar(1.0)
		await _foto("silhueta")
		parede.queue_free()
