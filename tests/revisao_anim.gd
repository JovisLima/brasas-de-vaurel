## Revisão de animações: cada criatura andando (de lado e de frente, na câmera do jogo) e golpeando,
## e os moradores da vila andando. Grava quadros seguidos para montar GIFs. Precisa de xvfb e --fixed-fps 30:
## godot --path . --fixed-fps 30 res://tests/revisao_anim.tscn -- <pasta> [tipos separados por vírgula]
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

var main
var pasta := "user://"
var tipos: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://revisao_temporada.json"
	Save.account_path = "user://revisao_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	if args.size() > 1:
		tipos = args[1].split(",")
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func quadros(nome: String, n: int, cada: int, a_cada_quadro: Callable) -> void:
	for i in n:
		for j in cada:
			a_cada_quadro.call()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("%s_%02d.png" % [nome, i]))
	print("quadros: ", nome)


func _sem_xray(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var o = (mi as MeshInstance3D).material_overlay
		if o is StandardMaterial3D:
			(mi as MeshInstance3D).material_overlay = o.next_pass


func _criar(kind: String, pos: Vector3):
	var chefe: bool = bool(main.EnemyScript.KINDS[kind].get("chefe", false))
	var e = (main.BossScript if chefe else main.EnemyScript).new()
	e.main = main
	e.kind = kind
	if chefe:
		e.rota = [pos, pos + Vector3(0, 0, -50)]
	main.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	e.remove_from_group("enemies")
	e.remove_from_group("hittable")
	return e


func _bicho(kind: String, centro: Vector3) -> void:
	var v: Vector2 = main.EnemyScript.KINDS[kind]["vel"]
	var vel := (v.x + v.y) * 0.5
	var esc: float = float(main.EnemyScript.KINDS[kind].get("escala", 1.0))
	var chefe: bool = bool(main.EnemyScript.KINDS[kind].get("chefe", false))
	var dist := 13.0 if chefe else 6.5
	# 1) de lado: anda da esquerda para a direita da tela
	var ini := centro + Vector3(-vel * 1.0, 0, 0)
	ini.y = main.altura(ini)
	var e = _criar(kind, ini)
	_sem_xray(e)
	await espera(0.3)
	var dir := Vector3(1, 0, 0)
	e.visual.rotation.y = Util.yaw_for(dir)
	Modelos.tocar_monstro(e.modelo, "andar")
	var cam_alvo := centro + Vector3(0, 1.0 * esc, 0)
	main.camera.global_position = cam_alvo + Vector3(0, dist * 0.5, dist)
	main.camera.look_at(cam_alvo)
	var mover := func():
		var p: Vector3 = e.global_position + dir * vel / 30.0
		p.y = main.altura(p) + (e.ASA_ALTURA if kind == "asa" else 0.0)
		e.global_position = p
	await quadros("%s_lado" % kind, 14, 2, mover)
	# 2) de frente para a câmera, golpeando
	Modelos.tocar_monstro(e.modelo, "parado")
	dir = Vector3(0, 0, 1)
	e.visual.rotation.y = Util.yaw_for(dir)
	await espera(0.4)
	Modelos.tocar_monstro(e.modelo, "atacar")
	await quadros("%s_golpe" % kind, 10, 2, func(): pass)
	e.queue_free()
	await espera(0.2)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	await espera(0.5)
	main.menu.close()
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	main.hud.visible = false
	main.env.fog_enabled = false
	main.camera_foto = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	# chão aberto na campina, fora da vila
	var t0: Dictionary = main.relevo._trilhas[0]
	var f0: Vector3 = (t0["ate"] - t0["de"])
	f0.y = 0.0
	var centro: Vector3 = f0.normalized() * 80.0
	centro.y = main.altura(centro)
	main.player.global_position = centro + Vector3(0, 1, 30)
	main.player.set_physics_process(false)
	await espera(2.0)
	var lista: Array = tipos if not tipos.is_empty() else main.EnemyScript.KINDS.keys()
	for k in lista:
		if k == "boneco" or k == "moradores":
			continue
		await _bicho(k, centro)
	if tipos.is_empty() or "moradores" in tipos:
		await _moradores()
	print("REVISAO OK")
	get_tree().quit()


func _moradores() -> void:
	if main.moradores == null or main.moradores.gente.is_empty():
		return
	main.phase_left = main.duracao_dia() * 0.5
	for i in mini(3, main.moradores.gente.size()):
		var no: Node3D = main.moradores.gente[i]["no"]
		var seguir := func():
			var a := no.global_position + Vector3(0, 0.9, 0)
			main.camera.global_position = a + Vector3(0, 5.0, 7.0)
			main.camera.look_at(a)
		_sem_xray(no)
		await quadros("morador_%d" % i, 20, 2, seguir)
