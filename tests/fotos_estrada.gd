## Prints das estradas nas trilhas (estrada.gd): um ponto de cada bioma por onde passa uma trilha,
## na câmera do jogo (alta) e de perto (baixa, olhando ao longo da estrada).
## Uso (precisa de tela ou xvfb): godot --path . res://tests/fotos_estrada.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://fotos_estrada_temporada.json"
	Save.account_path = "user://fotos_estrada_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func foto(nome: String) -> void:
	main.hud.show_message("", 0.01)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func bioma(p: Vector3) -> String:
	var ds: Array = main.relevo.dists_biomas(p)
	var melhor := 0
	for i in ds.size():
		if ds[i] < ds[melhor]:
			melhor = i
	return main.plateaus[melhor + 1]["bioma"]


## Põe o jogador num ponto da estrada e a câmera olhando para ele.
func ir(p: Vector3, frente: Vector3, perto: bool) -> void:
	var pe := p
	pe.y = main.altura(pe) + 1.0
	var lado := Vector3(-frente.z, 0, frente.x)
	main.player.global_position = pe + lado * 3.2
	main.player.velocity = Vector3.ZERO
	await espera(2.0)
	if perto:
		main.camera.global_position = pe - frente * 7.0 + lado * 1.2 + Vector3(0, 2.6, 0)
		main.camera.look_at(pe + frente * 8.0 + Vector3(0, -0.4, 0))
	else:
		main.camera.global_position = pe - frente * 10.0 + Vector3(0, 17.0, 0)
		main.camera.look_at(pe + frente * 3.0)
	await espera(0.6)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	DirAccess.make_dir_recursive_absolute(pasta)
	await espera(3.0)
	main.menu.close()
	if main.tela_principal:
		main.tela_principal.esconder()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 9999.0
	main.player.set_physics_process(false)
	main.camera_foto = true
	main.env.fog_enabled = false
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	# um ponto por bioma: anda por cada trilha e guarda o primeiro trecho plano e em terra de cada um
	var vistos := {}
	var pontos: Array = []
	for t in main.relevo._trilhas:
		var de: Vector3 = t["de"]
		var ate: Vector3 = t["ate"]
		var frente := (ate - de)
		frente.y = 0.0
		var comp := frente.length()
		frente /= comp
		var k := 0.35
		while k < 0.8:
			var p := de + frente * comp * k
			p.y = main.altura(p)
			var b := bioma(p)
			if Vector2(p.x, p.z).length() > 70.0 and not vistos.has(b) and p.y > main.relevo.MAR_NIVEL + 1.0 and main.relevo.inclinacao(p) < 0.12:
				vistos[b] = true
				pontos.append([b, p, frente])
				break
			k += 0.05
	if main.get("estradas") != null:
		print("estradas: %.0f m, %d triângulos, %d peças do Tripo" % [main.estradas.metros, main.estradas.triangulos, main.estradas.contagem])
	# a saída da vila: onde a ponte de pedra acaba e a estrada começa
	var t0: Dictionary = main.relevo._trilhas[0]
	var f0: Vector3 = (t0["ate"] - t0["de"])
	f0.y = 0.0
	f0 = f0.normalized()
	pontos.push_front(["saida_vila", f0 * 62.0, f0])
	var i := 0
	for pt in pontos:
		print("estrada %d: %s em %s" % [i, pt[0], pt[1]])
		await ir(pt[1], pt[2], false)
		await foto("%02d_%s_jogo" % [i, pt[0]])
		await ir(pt[1], pt[2], true)
		await foto("%02d_%s_perto" % [i, pt[0]])
		i += 1
	print("triângulos na tela: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
