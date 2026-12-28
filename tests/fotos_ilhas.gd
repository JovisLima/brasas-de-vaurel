## Fotos das ilhas do outro lado do mar (Geleira e Campo de Cinzas), da barca, da Pedra-Portal e
## de um colosso atravessando o vau. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/fotos_ilhas.tscn -- <pasta>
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


func cam(de: Vector3, olha: Vector3, fov := 50.0) -> void:
	main.camera.fov = fov
	main.camera.far = 2500.0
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
	await espera(1.0)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	var trv = main.travessia
	for id in ["gelo", "cinzas"]:
		var il = null
		for x in main.relevo.ilhas:
			if x["bioma"] == id:
				il = x
		var c: Vector3 = il["centro"]
		var para_vila := (Vector3.ZERO - c).normalized()
		var lado := Vector3(-para_vila.z, 0, para_vila.x)
		var alvo := c + Vector3(0, main.altura(c), 0)
		cam(alvo + para_vila * 150.0 + lado * 50.0 + Vector3(0, 85, 0), alvo + para_vila * 30.0, 55.0)
		await espera(1.5)
		await foto("ilha_%s_01_vista" % id)
	# cais com a barca furada e depois consertada
	var cais: Node3D = trv.ilhas["gelo"]["cais_c"]
	var terra: Vector3 = cais.get_meta("terra")
	var ld := Vector3(-terra.z, 0, terra.x)
	p.global_position = cais.global_position + terra * 2.5 + Vector3(0, 0.6, 0)
	cam(cais.global_position - terra * 3.0 + ld * 16.0 + Vector3(0, 7, 0), cais.global_position - terra * 3.0 + Vector3(0, -1.5, 0), 50.0)
	main.hud.visible = true
	main.hud.set_prompt(trv.texto_prompt(cais))
	await espera(1.2)
	await foto("ilha_02_cais_barca_furada")
	Game.stock["madeira"] = 100
	Game.stock["pedra"] = 100
	Game.stock["brasa"] = 100
	trv.consertar("gelo")
	main.hud.set_prompt(trv.texto_prompt(cais))
	await espera(1.2)
	await foto("ilha_03_cais_barca_pronta")
	# do outro lado
	p.ir_para(trv.entrada(trv.ilhas["gelo"]["cais_i"]))
	await espera(0.6)
	var ci: Node3D = trv.ilhas["gelo"]["cais_i"]
	var ti: Vector3 = ci.get_meta("terra")
	var li := Vector3(-ti.z, 0, ti.x)
	cam(ci.global_position + ti * 10.0 + li * 8.0 + Vector3(0, 9, 0), ci.global_position - ti * 10.0, 55.0)
	main.hud.visible = false
	await espera(1.2)
	await foto("ilha_04_chegada_na_ilha")
	# Pedra-Portal: apagada e acesa
	var pi: Node3D = trv.ilhas["gelo"]["portal_ilha"]
	var fr: Vector3 = (Vector3.ZERO - pi.global_position)
	fr.y = 0.0
	fr = fr.normalized()
	p.global_position = pi.global_position + fr * 3.0 + Vector3(0, 0.6, 0)
	cam(pi.global_position + fr * 8.0 + Vector3(-fr.z, 0, fr.x) * 3.0 + Vector3(0, 4, 0), pi.global_position + Vector3(0, 1.5, 0), 50.0)
	await espera(1.2)
	await foto("ilha_05_pedra_portal_apagada")
	trv.acender("gelo")
	await espera(1.2)
	await foto("ilha_06_pedra_portal_acesa")
	var pv: Node3D = trv.ilhas["gelo"]["portal_vila"]
	var fv: Vector3 = -pv.global_position.normalized()
	cam(pv.global_position + fv * 7.0 + Vector3(-fv.z, 0, fv.x) * 4.0 + Vector3(0, 5, 0), pv.global_position + Vector3(0, 1.5, 0), 55.0)
	await espera(1.2)
	await foto("ilha_07_portal_na_vila")
	# colosso atravessando o vau
	main._spawn_boss("carapacu")
	var b = main.colossus
	var tr: Array = main.relevo.ilhas[0]["trilha"] if main.relevo.ilhas[0]["bioma"] == "gelo" else main.relevo.ilhas[1]["trilha"]
	var de: Vector3 = tr[0]
	var ate: Vector3 = tr[1]
	var meio := de
	for k in 200:
		var q: Vector3 = de.lerp(ate, k / 200.0)
		if main.relevo.no_mar(q, -6.0):
			meio = q
			break
	b.global_position = meio + Vector3(0, main.altura(meio) + 0.5, 0)
	while b.rota.size() > 1 and Util_dist(b.rota[0], Vector3.ZERO) > Util_dist(meio, Vector3.ZERO):
		b.rota.pop_front()
	main.is_night = false
	await espera(2.5)
	var bp: Vector3 = b.global_position
	var dir := (de - ate).normalized()
	var l2 := Vector3(-dir.z, 0, dir.x)
	cam(bp + dir * 22.0 + l2 * 18.0 + Vector3(0, 12, 0), bp + Vector3(0, 2, 0), 55.0)
	await espera(0.3)
	await foto("ilha_08_colosso_no_vau")
	get_tree().quit()


func Util_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
