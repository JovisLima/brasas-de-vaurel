## Fotos dos modelos do Tripo no jogo (Ivo, NPCs, vigias, Enfumado e casa pequena). Precisa de tela ou xvfb:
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
	if OS.get_cmdline_user_args().has("oficios"):
		# os 8 ofícios do jogador e a capa: godot ... res://tests/fotos_tripo.tscn -- <pasta> oficios
		await espera(1.0)
		await _oficios()
		get_tree().quit()
		return
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.35
	if OS.get_cmdline_user_args().has("vila2"):
		# casas, estações, produtoras e ponte: godot ... res://tests/fotos_tripo.tscn -- <pasta> vila2
		await espera(1.0)
		await _vila2()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("vida"):
		# textos na tela, tamanhos de árvores e rochas, andar dos moradores: ... -- <pasta> vida
		await espera(1.0)
		await _vida()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("natureza"):
		# só árvores, rochas, sal e miudezas: godot ... res://tests/fotos_tripo.tscn -- <pasta> natureza
		await espera(1.0)
		await _natureza()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("vila"):
		# só as construções da vila: godot ... res://tests/fotos_tripo.tscn -- <pasta> vila
		await espera(1.0)
		await _vila()
		get_tree().quit()
		return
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
	for n in nos:
		n.get_parent().queue_free()
	await _npcs(Vector3(-6, 0, 33), Vector3(0, 0, 1), Vector3(1, 0, 0))
	await _npcs2(Vector3(-6, 0, 33), Vector3(0, 0, 1), Vector3(1, 0, 0))
	await _casa()
	await _vila()
	await _enfumado(c + frente * 16.0, frente, lado)
	get_tree().quit()


func _enfumado(centro: Vector3, frente: Vector3, lado: Vector3) -> void:
	var p = main.player
	for en in get_tree().get_nodes_in_group("enemies"):
		en.queue_free()
	# 1. parado, andando, preparando o golpe, cravando as garras e levando dano; e o antigo ao lado
	var estados := ["parado", "andar", "preparo", "golpe", "dano"]
	var es := []
	for i in estados.size():
		var e = main._make_enemy("enfumado", centro + lado * (float(i) - 2.0) * 2.2 + Vector3(0, 0.3, 0))
		e.set_physics_process(false)
		e.visual.rotation.y = Util_yaw(frente)
		es.append(e)
	var velho := Node3D.new()
	main.add_child(velho)
	velho.global_position = centro - lado * 6.6
	velho.rotation.y = Util_yaw(frente)
	Modelos.monstro(velho, "Ghost", "Ghost", 1.5, 1.4, Color(0.7, 0.7, 0.8))
	await espera(0.8)
	for i in estados.size():
		var v = es[i].modelo
		match estados[i]:
			"andar":
				v.acao("andar")
			"preparo":
				v.set("_golpe", -0.55)
			"golpe":
				v.set("_golpe", 1.0)
			"dano":
				es[i].take_hit(5.0, null)
	await espera(0.9)
	es[2].modelo.set("_golpe", -0.55)
	es[3].modelo.set("_golpe", 1.0)
	cam(centro + frente * 10.0 - lado * 1.1 + Vector3(0, 3.2, 0), centro - lado * 1.1 + Vector3(0, 0.8, 0))
	await RenderingServer.frame_post_draw
	await foto("enfumado_01_estados_e_antigo")
	# de perfil: parado, preparando e cravando as garras
	for i in [0, 2, 3]:
		es[i].visual.rotation.y = Util_yaw(lado)
	cam(centro + frente * 5.5 + lado * 0.0 + Vector3(0, 1.8, 0), centro + Vector3(0, 0.8, 0))
	await espera(0.1)
	await foto("enfumado_02_golpe_de_perfil")
	for i in [0, 2, 3]:
		es[i].visual.rotation.y = Util_yaw(frente)
	cam(centro + frente * 2.6 + Vector3(0, 1.4, 0), centro + Vector3(0, 0.8, 0))
	await espera(0.1)
	await foto("enfumado_03_de_perto")
	cam(centro - frente * 2.8 + lado * 0.8 + Vector3(0, 1.6, 0), centro + Vector3(0, 0.8, 0))
	await espera(0.1)
	await foto("enfumado_04_de_costas")
	velho.queue_free()
	for e in es:
		e.queue_free()
	# 2. à noite, um bando atacando o jogador, na câmera do jogo
	main.is_night = true
	main.camera_foto = false
	main.hud.visible = true
	p.global_position = centro + Vector3(0, 1, 0)
	for i in 7:
		var a := TAU * i / 7.0
		main._make_enemy("enfumado", centro + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 6.0) + Vector3(0, 0.3, 0))
	await espera(2.2)
	await foto("enfumado_05_bando_de_noite")
	await espera(0.7)
	await foto("enfumado_06_bando_atacando")


## Os NPCs do Tripo lado a lado, olhando para a câmera, e de perto em duplas.
func _npcs(base: Vector3, frente: Vector3, lado: Vector3) -> void:
	var NpcScript = load("res://scripts/npc.gd")
	var VigiaScript = load("res://scripts/vigia.gd")
	var fila := ["ilda", "ivo", "nena", "pipa", "vigia1", "vigia3", "tobias", "voz"]
	var nos := []
	for i in fila.size():
		var k: String = fila[i]
		var n: Node3D
		if k.begins_with("vigia"):
			n = VigiaScript.new()
			n.main = main
			n.nome = "Dora" if k == "vigia1" else "Caio"
			n.post = base
			main.add_child(n)
			n.set_physics_process(false)
			n.set_nivel(int(k.substr(5)))
		else:
			n = NpcScript.new()
			n.kind = k
			main.add_child(n)
		n.global_position = base + lado * ((float(i) - 3.5) * 2.4 + (0.8 if k == "voz" else 0.0))
		n.visual.rotation.y = Util_yaw(frente)
		nos.append(n)
	# para comparar o tamanho: um Enfumado na ponta, o jogador na outra e a casa pequena atrás
	var e = main._make_enemy("enfumado", base - lado * 10.6 + Vector3(0, 0.3, 0))
	e.set_physics_process(false)
	e.visual.rotation.y = Util_yaw(frente)
	nos.append(e)
	var casa := Modelos.add(main, "tripo/vil_casa_pequena", 5.5, base - frente * 4.5 - lado * 1.0)
	nos.append(casa)
	main.camera_foto = true
	main.hud.visible = false
	main.player.global_position = base + lado * 10.6 + Vector3(0, 1, 0)
	main.player.set_physics_process(false)
	main.player.visual.rotation.y = Util_yaw(frente)
	await espera(1.2)
	cam(base + frente * 15.0 + Vector3(0, 4.0, 0), base + Vector3(0, 1.8, 0))
	await espera(0.3)
	await foto("npcs_01_todos")
	var duplas := [[0, 1], [2, 3], [4, 5], [6, 7]]
	for d in duplas.size():
		var a: Vector3 = nos[duplas[d][0]].global_position
		var b: Vector3 = nos[duplas[d][1]].global_position
		var meio := (a + b) * 0.5
		var alto := 3.4 if d == 3 else 1.2
		cam(meio + frente * (7.5 if d == 3 else 4.6) + Vector3(0, alto + 0.8, 0), meio + Vector3(0, alto, 0))
		await espera(0.3)
		await foto("npcs_%02d_%s_e_%s" % [d + 2, fila[duplas[d][0]], fila[duplas[d][1]]])
	# de cima, como no jogo
	cam(base + frente * 10.0 + Vector3(0, 12.0, 0), base + Vector3(0, 0.5, 0))
	await espera(0.3)
	await foto("npcs_06_de_cima")
	for n in nos:
		n.queue_free()
	main.player.set_physics_process(true)


## Segundo lote: vigia veterano, resgatados e moradores, com a casa pequena atrás para comparar.
func _npcs2(base: Vector3, frente: Vector3, lado: Vector3) -> void:
	var NpcScript = load("res://scripts/npc.gd")
	var VigiaScript = load("res://scripts/vigia.gd")
	var fila := ["vigia2", "fia", "quim", "tito", "bia", "npc_odete", "npc_bento", "npc_lia", "npc_zeca", "npc_rosa", "npc_joca"]
	var alturas := {"npc_odete": 1.6, "npc_bento": 1.8, "npc_lia": 1.65, "npc_zeca": 1.85, "npc_rosa": 1.7, "npc_joca": 1.25}
	var nos := []
	for i in fila.size():
		var k: String = fila[i]
		var n: Node3D
		if k == "vigia2":
			n = VigiaScript.new()
			n.main = main
			n.nome = "Bento"
			n.post = base
			main.add_child(n)
			n.set_physics_process(false)
			n.set_nivel(2)
			n.visual.rotation.y = Util_yaw(frente)
		elif k.begins_with("npc_"):
			# moradores: o mesmo modelo que moradores.gd usa
			n = Node3D.new()
			main.add_child(n)
			var m := Tripo.personagem(n, k, float(alturas[k]))
			m.get_parent().rotation.y = Util_yaw(frente)
		else:
			n = NpcScript.new()
			n.kind = k
			main.add_child(n)
			n.visual.rotation.y = Util_yaw(frente)
		n.global_position = base + lado * (float(i) - 5.0) * 1.9
		nos.append(n)
	var casa := Modelos.add(main, "tripo/vil_casa_pequena", 5.5, base - frente * 4.5 - lado * 1.0)
	nos.append(casa)
	main.camera_foto = true
	main.hud.visible = false
	main.player.global_position = base - frente * 14.0 + Vector3(0, 1, 0)
	await espera(1.2)
	cam(base + frente * 14.0 + Vector3(0, 3.5, 0), base + Vector3(0, 1.6, 0))
	await espera(0.3)
	await foto("npcs2_01_todos")
	var grupos := [[0, 3], [3, 6], [6, 9], [8, 11]]
	for g in grupos.size():
		var a: Vector3 = nos[grupos[g][0]].global_position
		var b: Vector3 = nos[grupos[g][1] - 1].global_position
		var meio := (a + b) * 0.5
		cam(meio + frente * 6.0 + Vector3(0, 2.0, 0), meio + Vector3(0, 1.1, 0))
		await espera(0.3)
		await foto("npcs2_%02d_%s_a_%s" % [g + 2, fila[grupos[g][0]].trim_prefix("npc_"), fila[grupos[g][1] - 1].trim_prefix("npc_")])
	for n in nos:
		n.queue_free()


func _casa() -> void:
	var p = main.player
	Game.add("madeira", 100)
	Game.add("pedra", 100)
	var cp := Vector3(-9, 0, 25)
	main.casas.executar(1, "casa", ["cabana", cp, 0.4])
	# a cabana antiga ao lado, para comparar
	var velha := Node3D.new()
	main.add_child(velha)
	velha.global_position = cp + Vector3(-6.5, 0, 0)
	velha.rotation.y = 0.4
	for pc in [["sobrevivencia/structure-floor", 7.0, 0.0], ["sobrevivencia/structure", 7.0, 0.1], ["sobrevivencia/structure-roof", 7.0, 3.6]]:
		Modelos.add(velha, pc[0], float(pc[1]), Vector3(0, float(pc[2]), 0))
	main.hud.visible = false
	main.camera_foto = true
	p.global_position = cp + Vector3(2.5, 1, 5)
	cam(cp + Vector3(-1.5, 6.5, 13), cp + Vector3(-3.0, 1.8, 0))
	await espera(1.0)
	await foto("casa_01_nova_e_antiga")
	velha.queue_free()
	cam(cp + Vector3(4, 3.5, 8), cp + Vector3(0, 2.2, 0))
	await espera(0.4)
	await foto("casa_02_de_perto")
	cam(cp + Vector3(-5, 4, -7), cp + Vector3(0, 2.2, 0))
	await espera(0.4)
	await foto("casa_03_de_tras")
	# os três juntos: Ivo na porta, um Enfumado chegando
	var r := Node3D.new()
	main.add_child(r)
	r.global_position = cp + Vector3(1.0, 0, 3.6)
	r.rotation.y = Util_yaw(Vector3(1.0, 0, 3.0))
	Tripo.personagem(r, "npc_ivo", 1.95)
	var e = main._make_enemy("enfumado", cp + Vector3(-2.2, 0.3, 5.6))
	e.set_physics_process(false)
	e.visual.rotation.y = Util_yaw(Vector3(1.0, 0, -0.6))  # olhando para o Ivo
	e.modelo.set("_golpe", -0.55)
	p.global_position = cp + Vector3(-12, 1, 12)
	await espera(0.6)
	cam(cp + Vector3(0.5, 4.5, 12.5), cp + Vector3(0.0, 1.6, 3.0))
	await espera(0.3)
	await foto("tres_01_juntos")
	cam(cp + Vector3(0.0, 13.0, 14.0), cp + Vector3(0.0, 0.8, 3.0))
	await espera(0.3)
	await foto("tres_02_juntos_de_cima")
	r.queue_free()
	e.queue_free()
	p.global_position = cp + Vector3(2.5, 1, 5)
	# na câmera do jogo, com o jogador na porta
	main.camera_foto = false
	main.hud.visible = true
	await espera(1.5)
	await foto("casa_04_camera_do_jogo")
	main.hud.visible = false
	main.camera_foto = true


## Construções da vila do Tripo nos três níveis: Sino-Brasa, portão, muralha com pilar, torres-brasa
## nas bases, a base vazia e o laço do Caçador, com gente do lado para comparar o tamanho.
func _vila() -> void:
	var p = main.player
	main.hud.visible = false
	main.camera_foto = true
	var sino: Node3D = main.bell
	var sp: Vector3 = sino.global_position
	sp.y = 0.0
	var g: Vector3 = main.get_tree().get_nodes_in_group("portoes")[0].global_position
	g.y = 0.0
	var fora: Vector3 = g.normalized()
	var lado := fora.cross(Vector3.UP).normalized()
	# gente para comparar: Nena (1,75 m) ao pé do sino e no portão
	var r1 := Node3D.new()
	main.add_child(r1)
	r1.global_position = sp + Vector3(1.6, 0, 3.4)
	Tripo.personagem(r1, "npc_nena", 1.75)
	var r2 := Node3D.new()
	main.add_child(r2)
	r2.global_position = g - fora * 3.0 + lado * 0.6
	r2.rotation.y = Util_yaw(-fora)
	Tripo.personagem(r2, "npc_ivo", 2.15)
	# base vazia: a primeira foto antes das torres
	p.global_position = g - fora * 6.0 - lado * 1.5 + Vector3(0, 1, 0)
	cam(g - fora * 12.0 - lado * 7.0 + Vector3(0, 9.0, 0), g - fora * 1.5 + Vector3(0, 1.5, 0))
	await espera(1.0)
	await foto("vila_00_portao_e_bases_vazias")
	var torres := []
	for b in main.get_tree().get_nodes_in_group("bases_torre"):
		if Util_dist(b.global_position, g) < 9.0:
			main.try_build("torre", b.global_position, fora, null, true)
	main._refresh_bases()
	main.try_build("laco", g - fora * 5.0 + lado * 2.5, fora, null, true)
	for n in [1, 2, 3]:
		sino.level = n
		sino.mostrar_nivel()
		main._set_muralha(n)
		main.set_torres(n)
		for s in main.get_tree().get_nodes_in_group("structures"):
			s.aplicar_nivel()
		await espera(0.6)
		cam(sp + Vector3(5.5, 4.0, 11.0), sp + Vector3(0, 2.4, 0))
		await espera(0.3)
		await foto("vila_%d1_sino_nivel_%d" % [n, n])
		cam(g - fora * 12.0 - lado * 7.0 + Vector3(0, 9.0, 0), g - fora * 1.5 + Vector3(0, 1.5, 0))
		await espera(0.3)
		await foto("vila_%d2_portao_torres_nivel_%d" % [n, n])
		cam(g + fora * 12.0 - lado * 9.0 + Vector3(0, 6.0, 0), g - lado * 6.0 + Vector3(0, 1.5, 0))
		await espera(0.3)
		await foto("vila_%d3_muralha_de_fora_nivel_%d" % [n, n])
	# vista de cima: sino, casas e muralha juntos
	cam(sp + fora * 4.0 + Vector3(0, 34.0, 0) - lado * 22.0, sp + fora * 12.0)
	await espera(0.3)
	await foto("vila_40_de_cima")
	# na câmera do jogo, perto do portão
	p.global_position = g - fora * 5.5 + lado * 1.0 + Vector3(0, 1, 0)
	main.camera_foto = false
	main.hud.visible = true
	await espera(1.5)
	await foto("vila_41_camera_do_jogo_portao")
	p.global_position = sp + Vector3(0, 1, 5.0)
	await espera(1.5)
	await foto("vila_42_camera_do_jogo_sino")
	main.hud.visible = false
	main.camera_foto = true
	r1.queue_free()
	r2.queue_free()


## Natureza do Tripo: recursos de perto (árvore, rocha, sal) com gente do lado, os biomas na câmera
## do jogo e de cima, a trilha com as lajes e o capim da vila. Imprime os triângulos na tela.
func _natureza() -> void:
	var p = main.player
	main.hud.visible = false
	main.camera_foto = true
	var perto := {}
	for r in main.get_tree().get_nodes_in_group("recursos"):
		var d := Util_dist(r.global_position, Vector3.ZERO)
		if not perto.has(r.kind) or d < Util_dist(perto[r.kind].global_position, Vector3.ZERO):
			perto[r.kind] = r
	var i := 0
	for k in ["madeira", "pedra", "sal"]:
		if not perto.has(k):
			continue
		i += 1
		var r: Node3D = perto[k]
		var rp := r.global_position
		var gente := Node3D.new()
		main.add_child(gente)
		gente.global_position = rp + Vector3(1.8, 0, 1.6)
		Tripo.personagem(gente, "npc_nena", 1.75)
		p.global_position = rp + Vector3(-2.0, 1, 2.2)
		cam(rp + Vector3(1.5, 4.0, 9.0), rp + Vector3(0, 1.8, 0))
		await espera(1.0)
		await foto("nat_%02d_recurso_%s" % [i, k])
		gente.queue_free()
	var i2 := 10
	for reg in main.regioes:
		var c: Vector3 = reg["centro"]
		c.y = 0.0
		var fora := c.normalized()
		var lado := fora.cross(Vector3.UP)
		# na câmera do jogo, um pouco antes do acampamento, e de cima
		p.global_position = c - fora * 18.0 + lado * 6.0 + Vector3(0, 1, 0)
		main.camera_foto = false
		await espera(1.6)
		var info := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("triangulos ", reg["bioma"], ": ", info)
		await foto("nat_%02d_%s_camera_do_jogo" % [i2, reg["bioma"]])
		main.camera_foto = true
		cam(c - fora * 40.0 + lado * 12.0 + Vector3(0, 16.0, 0), c - fora * 10.0)
		await espera(0.4)
		await foto("nat_%02d_%s_paisagem" % [i2 + 1, reg["bioma"]])
		i2 += 2
	# capim e flores dentro da vila, e a trilha que sai do portão
	var g: Vector3 = main.get_tree().get_nodes_in_group("portoes")[0].global_position
	g.y = 0.0
	cam(g * 0.55 + Vector3(4, 5.5, 6), g * 0.55)
	await espera(0.4)
	await foto("nat_40_capim_da_vila")
	cam(g * 1.9 + Vector3(0, 6.0, 0) - g.normalized().cross(Vector3.UP) * 6.0, g * 2.4)
	await espera(0.4)
	await foto("nat_41_trilha")
	for reg in main.regioes:
		if reg["nome"] == "Ruína do Sino Velho":
			var rc: Vector3 = reg["centro"]
			cam(rc + Vector3(9, 7, 11), rc)
			await espera(0.4)
			await foto("nat_42_ruina_colunas")
	# peças de paisagem: beira do mapa de cada bioma e as chapadas distantes (pico nevado, vulcão)
	var n := 50
	for reg in main.regioes:
		if not reg["bioma"] in ["gelo", "cinzas", "canion"]:
			continue
		var c2: Vector3 = reg["centro"]
		c2.y = 0.0
		var f2 := c2.normalized()
		var l2 := f2.cross(Vector3.UP)
		cam(f2 * (main.MAPA_RAIO - 34.0) + l2 * 10.0 + Vector3(0, 14.0, 0), f2 * (main.MAPA_RAIO + 60.0) + Vector3(0, 6.0, 0))
		await espera(0.4)
		await foto("nat_%d_beira_%s" % [n, reg["bioma"]])
		n += 1


## Segundo lote de construções do Tripo: casas, estações, quadros, curtume, banca, barracas, moinho,
## serraria, pedreira e ponte, com gente do lado para comparar.
func _vila2() -> void:
	var p = main.player
	main.hud.visible = false
	main.camera_foto = true
	main.bau_partida.visible = true
	main.espelho.visible = true
	# 1. centro da vila: forja com o Ivo, altar, quadro de renome, baú da partida e espelho
	p.global_position = Vector3(0, 1, 7.5)
	cam(Vector3(2, 9, 19), Vector3(0, 1, 0))
	await espera(1.2)
	await foto("vila2_01_centro")
	cam(Vector3(10.5, 4.5, 4.5), Vector3(6.5, 1.2, -2.5))
	await espera(0.4)
	await foto("vila2_02_forja_e_ivo")
	cam(Vector3(-7.5, 3.6, 3.5), Vector3(-6.5, 1.2, -3.0))
	await espera(0.4)
	await foto("vila2_03_altar")
	cam(Vector3(0, 3.2, 10.5), Vector3(0, 0.8, 4.5))
	await espera(0.4)
	await foto("vila2_04_bau_e_espelho")
	var n: Node3D = main.nena
	cam(n.global_position + Vector3(-6.0, 5.0, 7.0), n.global_position + Vector3(0, 1.2, 0))
	await espera(0.4)
	await foto("vila2_05_nena_curtume")
	var q: Node3D = main.missoes.quadro
	cam(q.global_position + Vector3(4.0, 2.8, 3.0), q.global_position + Vector3(0, 1.3, 0))
	await espera(0.4)
	await foto("vila2_06_quadro_de_pedidos")
	# 2. as casas lado a lado, com a Nena (1,75 m) e a Fia na banca
	var base := Vector3(-30, 0, 50)
	var nos := []
	var x := 0.0
	for k in ["barraca", "cabana", "casa_pequena", "casa_comprida", "casa_dupla", "torreta"]:
		var r := Node3D.new()
		main.add_child(r)
		var raio: float = float(main.casas.MODELOS[k]["raio"])
		x += raio
		r.global_position = base + Vector3(x, 0, 0)
		main.casas._montar_casa(r, k)
		nos.append(r)
		x += raio + 1.5
	var gente := Node3D.new()
	main.add_child(gente)
	gente.global_position = base + Vector3(x * 0.5, 0, 5.0)
	Tripo.personagem(gente, "npc_nena", 1.75)
	nos.append(gente)
	var NpcScript = load("res://scripts/npc.gd")
	var fia = NpcScript.new()
	fia.kind = "fia"
	main.add_child(fia)
	fia.global_position = base + Vector3(x + 3.0, 0, 3.0)
	nos.append(fia)
	p.global_position = base + Vector3(x * 0.5 - 2.0, 1, 6.0)
	cam(base + Vector3(x * 0.5, 9.0, 24.0), base + Vector3(x * 0.5, 1.5, 0))
	await espera(1.0)
	await foto("vila2_10_casas")
	cam(base + Vector3(x - 6.0, 4.0, 11.0), base + Vector3(x - 2.0, 1.6, 0))
	await espera(0.4)
	await foto("vila2_11_casas_de_perto")
	cam(base + Vector3(x + 3.0, 3.0, 8.5), fia.global_position + Vector3(0, 1.2, -1.0))
	await espera(0.4)
	await foto("vila2_12_fia_banca")
	# 3. serraria e pedreira
	var SScript = load("res://scripts/structure.gd")
	var b2 := base + Vector3(0, 0, -16)
	for i in 2:
		var st = SScript.new()
		st.kind = ["serraria", "pedreira"][i]
		st.main = main
		main.add_child(st)
		st.global_position = b2 + Vector3(i * 8.0, 0, 0)
		nos.append(st)
	var g2 := Node3D.new()
	main.add_child(g2)
	g2.global_position = b2 + Vector3(4.0, 0, 3.0)
	Tripo.personagem(g2, "npc_ivo", 2.15)
	nos.append(g2)
	cam(b2 + Vector3(4.0, 6.0, 13.0), b2 + Vector3(4.0, 1.5, 0))
	await espera(1.0)
	await foto("vila2_13_serraria_e_pedreira")
	# 4. barracas e moinho do acampamento da vila, e a ponte na saída do portão
	cam(Vector3(-8, 7, 14), Vector3(-14, 2.5, 4))
	await espera(0.4)
	await foto("vila2_20_moinho_e_barraca")
	var g: Vector3 = main.get_tree().get_nodes_in_group("portoes")[0].global_position
	g.y = 0.0
	var fora := g.normalized()
	var lado := fora.cross(Vector3.UP)
	cam(g + fora * 4.0 + lado * 12.0 + Vector3(0, 7.0, 0), g + fora * 11.0)
	await espera(0.4)
	await foto("vila2_21_ponte")
	# 5. câmera do jogo no centro
	main.camera_foto = false
	main.hud.visible = true
	p.global_position = Vector3(2.0, 1, 4.0)
	await espera(1.5)
	await foto("vila2_30_camera_do_jogo")
	main.hud.visible = false
	main.camera_foto = true
	for no in nos:
		no.queue_free()


func Util_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func Util_yaw(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)  # olha para `dir` (a câmera fica desse lado)


const Equipamento = preload("res://scripts/equipamento.gd")
const ARMAS_OFICIO := {"fundidor": "martelo_pedra", "sineiro": "badalo_arauto", "armadilheiro": "machado_pedra",
	"andarilho": "lanca_sal", "batedor": "racha_nevoa", "curandeira": "maca_fonte", "bardo": "fuso_cinza", "cacador": "lanca_mare"}


func _oficios() -> void:
	var p = main.player
	# 1. câmera do jogo no hub, com o Fundidor
	p.global_position = Vector3(-4.0, 1, 2.0)
	await espera(1.2)
	await foto("ofc_01_camera_do_jogo")
	main.hud.visible = false
	main.camera_foto = true
	# 2. manequins da Sala dos Ofícios (lobby)
	var lb = main.lobby
	var m0: Node3D = lb.manequins[0]
	var m1: Node3D = lb.manequins[lb.manequins.size() - 1]
	var meio: Vector3 = (m0.global_position + m1.global_position) * 0.5
	cam(meio + Vector3(5.5, 3.0, 0.5), meio + Vector3(0, 1.0, 0))
	await espera(0.5)
	await foto("ofc_02_sala_dos_oficios")
	cam(m0.global_position + Vector3(3.2, 2.0, 1.2), m0.global_position + Vector3(0, 1.1, 1.4))
	await espera(0.3)
	await foto("ofc_03_manequins_de_perto")
	# 3. os 8 lado a lado, com a arma de cada um, de frente e de costas (com as 7 capas)
	var base := Vector3(-30, 0, 50)
	var ids: Array = Game.OFICIOS.keys()
	var capas: Array = Game.CAPAS.keys()
	var nos := []
	for i in ids.size():
		var r := Node3D.new()
		main.add_child(r)
		r.global_position = base + Vector3((float(i) - 3.5) * 1.5, 0, 0)
		var n := Tripo.personagem(r, "ofc_" + ids[i], 1.85)
		var pu := Equipamento.punho(n)
		Equipamento.arma(pu, String(ARMAS_OFICIO.get(ids[i], "machado_madeira")))
		nos.append(n)
	cam(base + Vector3(0, 2.6, -8.5), base + Vector3(0, 1.0, 0))
	await espera(0.5)
	await foto("ofc_04_os_oito_de_frente")
	cam(base + Vector3(-3.0, 1.8, -3.6), base + Vector3(-3.0, 1.0, 0))
	await espera(0.2)
	await foto("ofc_05_de_perto_esquerda")
	cam(base + Vector3(3.0, 1.8, -3.6), base + Vector3(3.0, 1.0, 0))
	await espera(0.2)
	await foto("ofc_06_de_perto_direita")
	for i in nos.size():
		if i < capas.size():
			Equipamento.capa(nos[i], capas[i])
	cam(base + Vector3(0, 2.6, 8.5), base + Vector3(0, 1.0, 0))
	await espera(0.5)
	await foto("ofc_07_capas_de_costas")
	cam(base + Vector3(-4.5, 2.0, 3.0), base + Vector3(-1.5, 1.1, 0))
	await espera(0.3)
	await foto("ofc_08_capas_de_lado")
	# 4. andando e golpeando (animações reaproveitadas), com capa
	var anims := ["walk", "run", "attack", "idle", "walk", "attack", "run", "death"]
	for i in nos.size():
		var ap: AnimationPlayer = nos[i].get_node("Anim")
		ap.play(anims[i])
		ap.seek(ap.current_animation_length * 0.4, true)
		ap.pause()
	cam(base + Vector3(5.0, 2.8, -6.5), base + Vector3(0, 1.0, 0))
	await espera(0.3)
	await foto("ofc_09_animacoes")
	for n in nos:
		n.get_parent().queue_free()
	# 5. o jogador de verdade: troca de ofício, armadura e capa da loja
	main.camera_foto = false
	main.hud.visible = true
	main._choose_oficio(p, "curandeira", false)
	p.weapon_id = "maca_fonte"
	p.armor_id = "carapaca"
	p.apply_loadout(true)
	p.enfeitar("capa_brasa", "")
	p.global_position = Vector3(5.0, 1, 11.0)
	await espera(1.0)
	await foto("ofc_10_jogador_curandeira_camera_do_jogo")
	main.hud.visible = false
	main.camera_foto = true
	var c: Vector3 = p.global_position
	cam(c + Vector3(1.8, 1.6, 2.6), c + Vector3(0, 1.0, 0))
	await espera(0.3)
	await foto("ofc_11_jogador_de_perto")
	cam(c + Vector3(-1.4, 1.8, -2.8), c + Vector3(0, 1.1, 0))
	await espera(0.3)
	await foto("ofc_12_jogador_de_costas_armadura_e_capa")
	main._choose_oficio(p, "bardo", false)
	p.enfeitar("capa_nevoa", "")
	await espera(0.5)
	cam(c + Vector3(1.8, 1.6, 2.6), c + Vector3(0, 1.0, 0))
	await espera(0.3)
	await foto("ofc_13_jogador_vira_bardo")


func _vida() -> void:
	var p = main.player
	main.phase_left = main.duracao_dia() * 0.55
	await espera(0.5)
	# 1. vila na câmera do jogo: nomes, falas dos moradores e o (E)
	for g in main.moradores.gente:
		g["fala_cd"] = 0.0
	p.global_position = Vector3(-3.0, 1, 4.0)
	await espera(1.2)
	await foto("vida_01_vila_camera_do_jogo")
	p.global_position = Vector3(-5.0, 1, -1.5)
	for g in main.moradores.gente:
		g["fala_cd"] = 0.0
	await espera(1.0)
	await foto("vida_02_perto_do_altar")
	# 2. a vila de cima: árvores dentro da muralha
	main.hud.visible = false
	main.camera_foto = true
	cam(Vector3(0, 46, 30), Vector3(0, 0, 0))
	await espera(0.8)
	await foto("vida_03_vila_de_cima")
	# 3. árvores e rochas fora da vila
	cam(Vector3(30, 9, 30), Vector3(52, 1, 52))
	await espera(0.6)
	await foto("vida_04_fora_da_vila")
	var r0: Dictionary = main.regioes[1]
	var c0: Vector3 = r0["centro"]
	cam(c0 + Vector3(-14, 10, -14), c0)
	await espera(0.6)
	await foto("vida_05_bioma")
	# 4. o jeito de andar de cada morador
	if main.moradores.has_method("passo_de"):
		var base := Vector3(-30, 0, 50)
		var gente: Array = main.moradores.gente
		main.moradores.set_process(false)
		for i in gente.size():
			var g: Dictionary = gente[i]
			var no: Node3D = g["no"]
			no.visible = true
			no.global_position = base + Vector3((float(i) - 2.5) * 2.4, 0, 0)
			no.rotation.y = PI * 0.5
			var ps: Dictionary = main.moradores.passo_de(g, g["perfil"] == "crianca")
			var ap: AnimationPlayer = g["modelo"].get_node("Anim")
			ap.play(ps["anim"])
			ap.speed_scale = ps["ritmo"]
			ap.seek(ap.current_animation_length * 0.3, true)
			ap.pause()
			var l := Label3D.new()
			l.text = "%s\n%s · %.1f m/s" % [g["nome"], g["perfil"], ps["vel"]]
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.pixel_size = 0.006
			l.font_size = 40
			l.outline_size = 10
			l.no_depth_test = true
			no.add_child(l)
			l.position = Vector3(0, 2.3, 0)
		cam(base + Vector3(0, 2.6, -9.5), base + Vector3(0, 1.0, 0))
		await espera(0.4)
		await foto("vida_06_jeito_de_andar")
