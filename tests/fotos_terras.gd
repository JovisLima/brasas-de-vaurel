## Fotos das cinco terras: mapa de cima, Pilar de Brasa, peça do artefato, Portal do Guardião (fechado
## e aberto), Arena com o chefe, acampamento grande, animais e o minimapa com as pistas. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/fotos_terras.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

const Util = preload("res://scripts/util.gd")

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
	main.camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	main.camera.fov = fov
	main.camera.far = 2500.0
	main.camera.global_position = de
	main.camera.look_at(olha)


## Câmera olhando um nó de frente (do lado da vila), um pouco de cima.
func olhar(n: Node3D, dist: float, alto: float, mira_alto := 1.5, lado := 0.35) -> void:
	var f: Vector3 = -n.global_position
	f.y = 0.0
	f = f.normalized() if f.length() > 0.1 else Vector3.BACK
	var l := Vector3(-f.z, 0, f.x)
	cam(n.global_position + (f + l * lado).normalized() * dist + Vector3(0, alto, 0), n.global_position + Vector3(0, mira_alto, 0), 50.0)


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
	var ex = main.exploracao
	# 1. mapa de cima
	main.env.fog_enabled = false
	main.nevoa_parede.visible = false
	main.nevoa_tampa.visible = false
	var c: Camera3D = main.camera
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = main.MAPA_RAIO * 2.17
	c.far = 3000.0
	c.global_position = Vector3(0, 800, 0.01)
	c.look_at(Vector3.ZERO, Vector3(0, 0, -1))
	await espera(2.5)
	await foto("01_mapa_de_cima")
	# rótulos para o mapa com nomes (lidos pelo script de montagem)
	for t in main.relevo.terras:
		var soma := Vector3.ZERO
		for f in t["formas"]:
			soma += (f[0] as Vector3).lerp(f[1], 0.5)
		var q: Vector2 = c.unproject_position(soma / t["formas"].size())
		print("TERRA|%s|%d|%d" % [t["nome"], int(q.x), int(q.y)])
	for id in ex.terras:
		var d: Dictionary = ex.terras[id]
		for n in d["pilares"]:
			var q: Vector2 = c.unproject_position(n.global_position)
			print("PT|pilar|%d|%d" % [int(q.x), int(q.y)])
		for n in d["pecas"]:
			var q: Vector2 = c.unproject_position(n.global_position)
			print("PT|peca|%d|%d" % [int(q.x), int(q.y)])
		var qp: Vector2 = c.unproject_position(d["portal"].global_position)
		print("PT|portal|%d|%d" % [int(qp.x), int(qp.y)])
		for cp in d["acampamentos"]:
			var qc: Vector2 = c.unproject_position(cp["pos"])
			print("PT|acampamento|%d|%d" % [int(qc.x), int(qc.y)])
		for fa in d["fauna"]:
			var qf: Vector2 = c.unproject_position(fa["pos"])
			print("PT|animal|%d|%d" % [int(qf.x), int(qf.y)])
	main.env.fog_enabled = true
	main.nevoa_parede.visible = true
	main.nevoa_tampa.visible = true
	# 2. Pilar de Brasa apagado e aceso (Terra do Sino)
	var ds: Dictionary = ex.terras["sino"]
	var pilar: Node3D = ds["pilares"][0]
	p.global_position = pilar.global_position + (-pilar.global_position).normalized() * 3.0 + Vector3(0, 0.6, 0)
	olhar(pilar, 9.0, 3.5, 2.5)
	main.hud.visible = true
	main.hud.set_prompt(ex.texto_prompt(pilar))
	await espera(1.5)
	await foto("02_pilar_apagado")
	Game.stock["brasa"] = 50
	ex.acender("sino", 0)
	main.hud.show_message("", 0.01)
	main.hud.set_prompt(ex.texto_prompt(pilar))
	await espera(1.2)
	await foto("03_pilar_aceso")
	main.hud.visible = false
	# 3. peça do artefato
	var peca: Node3D = ds["pecas"][1]
	p.global_position = peca.global_position + (-peca.global_position).normalized() * 2.5 + Vector3(0, 0.6, 0)
	olhar(peca, 6.0, 2.5, 0.8)
	main.hud.visible = true
	main.hud.set_prompt(ex.texto_prompt(peca))
	await espera(1.2)
	await foto("04_peca_do_artefato")
	main.hud.visible = false
	# 4. acampamento grande (guarda a primeira peça)
	var grande: Vector3 = ds["acampamentos"][0]["pos"]
	var gn := Node3D.new()
	main.add_child(gn)
	gn.global_position = grande + Vector3(0, main.altura(grande), 0)
	p.global_position = Vector3(0, 1, 6)
	olhar(gn, 22.0, 12.0, 0.5)
	await espera(1.5)
	await foto("05_acampamento_grande")
	# 5. Portal do Guardião: fechado e depois aberto com as 3 peças
	var portal: Node3D = ds["portal"]
	var fr: Vector3 = portal.global_transform.basis.z
	p.global_position = portal.global_position + fr * 5.0 + Vector3(0, 0.6, 0)
	cam(portal.global_position + fr * 12.0 + Vector3(-fr.z, 0, fr.x) * 5.0 + Vector3(0, 5.0, 0), portal.global_position + Vector3(0, 2.0, 0), 50.0)
	main.hud.visible = true
	main.hud.set_prompt(ex.texto_prompt(portal))
	await espera(1.5)
	await foto("06_portal_fechado")
	for i in 3:
		ex.pegar("sino", i)
	ex.encaixar("sino")
	main.hud.show_message("", 0.01)
	main.hud.set_prompt(ex.texto_prompt(portal))
	await espera(1.5)
	await foto("07_portal_aberto")
	main.hud.visible = false
	# 6. Arena com a Sentinela do Sino Velho
	ex.entrar(p, "sino")
	await espera(1.5)
	var ch = ex.chefes.get("sino")
	var ar: Vector3 = ex.terras["sino"]["arena"]
	if ch != null:
		ch.aggro_range = 0.0
		ch.global_position = ar + Vector3(0, 0.3, -4.0)
	p.global_position = ar + Vector3(2.0, 0.5, 6.0)
	cam(ar + Vector3(9.0, 9.0, 18.0), ar + Vector3(0, 2.5, -2.0), 55.0)
	main.hud.show_message("", 0.01)
	await espera(1.0)
	await foto("08_arena_sentinela")
	ex.sair(p, "sino")
	await espera(0.5)
	if ch != null and is_instance_valid(ch):
		ch.queue_free()
	# 7. animais
	var vistos := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.bicho == "" or vistos.has(e.kind):
			continue
		vistos[e.kind] = true
		var ep: Vector3 = e.global_position
		e.set_physics_process(false)
		p.global_position = ep + Vector3(30, 0, 30)
		p.global_position.y = main.altura(p.global_position) + 0.6
		var dd: Vector3 = Vector3(1, 0, 0.6).normalized()
		cam(ep + dd * 5.5 + Vector3(0, 2.6, 0), ep + Vector3(0, 0.6, 0), 50.0)
		await espera(1.0)
		await foto("09_animal_%s" % e.kind)
	# 8. minimapa com as pistas dos pilares
	ex.acender("sino", 1)
	for i in 3:
		ex.acender("gelo", i)
	p.global_position = ex.terras["sino"]["pilares"][1].global_position + Vector3(3, 0.6, 0)
	main.camera_foto = false
	main.camera_cena = false
	main.hud.visible = true
	main.hud.show_message("", 0.01)
	await espera(2.0)
	await foto("10_minimapa_pistas")
	get_tree().quit()
