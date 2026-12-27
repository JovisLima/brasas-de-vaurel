## Golpes dos colossos no mapa de verdade (relevo, luz, bioma, grama), em foto. O palco (palco_colossos.tscn) é o jeito
## rápido; este confere o que ele não mostra: cor do colosso na luz do jogo, efeito em ladeira e em cada terra.
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 30 \
##     --resolution 1280x720 res://tests/mapa_colossos.tscn -- <pasta> [dia|tarde|noite] [onde=-30,-60] [perto=1] [arena=1] <colosso>:<golpe>[,...] ...
## arena=1: na Arena da terra dele (fora do relevo, a -150 m). "morte" no lugar do golpe: a queda dele.
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

const Util = preload("res://scripts/util.gd")
const BossScript = preload("res://scripts/boss.gd")
const Qualidade = preload("res://scripts/qualidade.gd")

var main
var pasta := "user://"
var onde := Vector3(-30, 0, -60)
var perto := false
var arena := false
var hora := "noite"
var c


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(11)
	Save.season_path = "user://mapa_temporada.json"
	Save.account_path = "user://mapa_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	# sem desenhar nada até a hora da foto: por software, cada material do mapa leva segundos para ser compilado
	get_viewport().disable_3d = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _passar(s: float) -> void:
	var t := 0.0
	while t < s - 0.001:
		await get_tree().process_frame
		t += get_process_delta_time()


func _foto(nome: String) -> void:
	get_viewport().disable_3d = false
	# a grama e a luz precisam de um quadro para acordar
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.92)
	print("MAPA foto ", nome, " em ", Time.get_ticks_msec() / 1000, " s")
	get_viewport().disable_3d = true


func _enquadrar(p) -> void:
	main.camera_foto = true
	var de: Vector3 = p.global_position + Vector3(0, 0.8, 0)
	var longe := 1.75 if not perto else 1.05
	main.camera.global_position = de + (Vector3(0, 14.5, 11.0) * longe if not perto else Vector3(7.0, 7.0, 13.0))
	main.camera.look_at(de if not perto else c.global_position + Vector3(0, 3.6, 0))


func _run() -> void:
	var pedidos: Array = []
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var a := String(args[i])
		if i == 0:
			pasta = a
		elif a in ["dia", "tarde", "noite"]:
			hora = a
		elif a.begins_with("onde="):
			onde = Vector3(float(a.substr(5).get_slice(",", 0)), 0, float(a.substr(5).get_slice(",", 1)))
		elif a.begins_with("perto="):
			perto = a.substr(6) == "1"
		elif a == "arena=1":
			arena = true
		else:
			pedidos.append(a)
	var p = main.player
	Game.settings["tremor"] = false
	print("MAPA carregado em ", Time.get_ticks_msec() / 1000, " s")
	await _passar(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await _passar(0.2)
	main.begin_season()
	await _passar(0.4)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	Game.settings["qualidade"] = "alta"
	Qualidade.aplicar(main)
	main.is_night = hora == "noite"
	main.spawn_queue = 0
	main.levas = []
	main.phase_left = 1e6 if hora == "noite" else main.duracao_dia() * (0.55 if hora == "dia" else 0.04)
	for i in 4:
		main._update_lighting(2.0)
	onde.y = main.altura(onde) + 0.6
	p.global_position = onde
	p.velocity = Vector3.ZERO
	await _passar(1.5)
	print("MAPA pronto em ", Time.get_ticks_msec() / 1000, " s")
	for pedido in pedidos:
		var kind := String(pedido).get_slice(":", 0)
		if arena:
			for t in main.exploracao.terras.values():
				if t["chefe"] == kind:
					onde = t["arena"] + Vector3(0, 0.5, 6.0)
		for g in String(pedido).get_slice(":", 1).split(","):
			for e in get_tree().get_nodes_in_group("enemies"):
				e.queue_free()
			p.global_position = onde
			c = BossScript.new()
			c.main = main
			c.kind = kind
			main.add_child(c)
			c.anchors.clear()
			var de: Vector3 = onde + Vector3(-1.2, 0, -5.6 - (c.luta._metros(c.luta.kit[g]) if c.luta.kit.has(g) else 0.0))
			de.y = main.altura(de) + 0.2 if not arena else onde.y - 0.3
			c.global_position = de
			c.visual.rotation.y = Util.yaw_for(Vector3(0, 0, 1))
			for k in ["attack_cd", "toll_cd", "chamar_cd", "mud_cd", "summon_cd"]:
				if k in c:
					c.set(k, 1e9)
			await _passar(1.0)
			_enquadrar(p)
			if g == "morte":
				c.health = 0.0
				c._remove()
				for s in [0.8, 2.4, 4.0]:
					await _passar(s if s < 1.0 else 1.6)
					await _foto("%s_morte_%d" % [kind, int(s * 10)])
				await _passar(2.5)
				continue
			c.luta.comecar(g, p, c.luta._metros(c.luta.kit[g]) > 0.0)
			c.attack_cd = 1e9
			var ate: float = c.windup_left
			await _passar(ate * 0.85)
			await _foto("%s_%s_a" % [kind, g])
			await _passar(ate * 0.15 + 0.14)
			await _foto("%s_%s_d1" % [kind, g])
			await _passar(0.4)
			await _foto("%s_%s_d2" % [kind, g])
			print("MAPA %s_%s" % [kind, g])
			await _passar(1.2)
	print("MAPA FIM")
	get_tree().quit()
