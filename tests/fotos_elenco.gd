## Elenco lado a lado, na mesma luz e no mapa de verdade: pessoas, monstros, colossos, cenário e uma fila com um de cada.
## Serve para ver o que ficou realista ou cartoon demais e para conferir antes e depois de mexer em cor ou textura.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-method forward_plus --rendering-driver vulkan \
##     --fixed-fps 30 --resolution 1600x900 res://tests/fotos_elenco.tscn -- <pasta> [parte,parte...]
## Partes: mapa (de cima, para escolher o lugar), mistura, pessoas, monstros, colossos, cenario, construcoes, jogo e recortes (um por um, com
## fundo transparente). Sem partes, tira todas. Na nuvem, rodar antes tools/texturas_do_build.py e importar.
extends "res://tests/fotos_terras.gd"

const EnemyScript = preload("res://scripts/enemy.gd")
const BossScript = preload("res://scripts/boss.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Modelos = preload("res://scripts/modelos.gd")

## Campo aberto e plano, sem árvore por perto.
const LUGAR := Vector3(-17, 0, 119)
## arquivo em assets/modelos/tripo -> altura em metros, como no jogo
const PESSOAS := {"npc_ivo": 2.15, "npc_nena": 1.75, "npc_ilda": 1.65, "npc_pipa": 1.35, "npc_bento": 1.75, "npc_bia": 1.7, "npc_quim": 1.8, "npc_vigia_veterano": 1.8}
const MONSTROS := ["cuspidor", "bruto", "sapinho", "lobo", "urso_cinza", "golem_minerio", "capitao", "besouro_gelo", "ente_brasa", "fungo_musgo"]
const COLOSSOS := ["carapacu", "tecelao", "mae_lodo", "eco", "arauto", "sentinela", "silencio"]
const CENARIO := {"vil_casa_pequena": 5.0, "vil_forja": 3.6, "vil_torre_n2": 5.5, "nat_carvalho_bosque": 6.0, "nat_arvore4b": 6.5, "nat_rocha_kit_bosque": 2.2, "rec_rocha_a": 1.6, "nat_flores": 0.6, "nat_cogumelos": 0.6, "pr_barril": 1.1}
## A parte "construcoes" põe estas em duas filas, na distância da câmera do jogo: [arquivo, altura, x, z]
const CONSTRUCOES := [["vil_torre_n1", 5.0, -9.0, -1.0], ["vil_torre_n2", 5.6, -3.2, -1.0], ["vil_torre_n3", 6.4, 3.0, -1.0], ["vil_sino_n2", 5.4, 9.0, -1.0],
	["acp_torre", 5.0, -11.0, -8.5], ["vil_casa_comprida", 4.2, -4.5, -9.0], ["vil_portao", 6.0, 6.5, -9.0], ["vil_muro_n2", 2.5, 14.0, -5.0], ["ru_pilar", 3.5, -13.5, -3.0]]

var postos: Array = []  # [nome, nó que se vê]


func _ready() -> void:
	seed(424242)
	# sem isto o jogo vê a placa por software e escolhe a Baixa
	Game.settings["qualidade"] = "alta"
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": "barba_01"}
	get_viewport().disable_3d = true
	super._ready()
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED


## Sem desenhar o mapa enquanto espera: por software cada quadro leva mais de um segundo.
func espera(s: float) -> void:
	get_viewport().disable_3d = true
	await super.espera(s)


func foto(nome: String) -> void:
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await super.foto(nome)


func _no_chao(x: float, z: float) -> Vector3:
	var q := LUGAR + Vector3(x, 0, z)
	q.y = main.altura(q)
	return q


func _limpa() -> void:
	for p in postos:
		if is_instance_valid(p[1]) and p[1] != main.player.visual:
			var dono: Node = p[1].get_meta("dono", p[1])
			dono.queue_free()
	postos.clear()
	main.player.global_position = LUGAR + Vector3(0, 0.3, 45)


func _jogador(x: float, z: float) -> void:
	main.player.global_position = _no_chao(x, z)
	main.player.visual.rotation.y = PI
	postos.append(["jogador", main.player.visual])


func _pessoa(arq: String, x: float, z: float) -> void:
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = _no_chao(x, z)
	n.rotation.y = PI
	var m := Tripo.personagem(n, arq, PESSOAS[arq])
	Modelos.tocar(m, "idle")
	postos.append([arq, n])


func _bicho(kind: String, x: float, z: float) -> void:
	var e
	if kind in COLOSSOS:
		e = BossScript.new()
		e.main = main
		e.kind = kind
		main.add_child(e)
	else:
		e = main._make_enemy(kind, _no_chao(x, z))
	e.set_physics_process(false)
	e.global_position = _no_chao(x, z)
	e.visual.rotation.y = PI * 0.88
	Modelos.tocar_monstro(e.modelo, "parado")
	e.visual.set_meta("dono", e)
	postos.append([kind, e.visual])


func _coisa(arq: String, x: float, z: float) -> void:
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = _no_chao(x, z)
	Tripo.peca(n, arq, CENARIO[arq], Vector3.ZERO, 0.0, 0)
	postos.append([arq, n])


## Mesmo ângulo da câmera do jogo, a `longe` metros do ponto.
func _camera_do_jogo(alvo: Vector3, longe: float) -> void:
	cam(alvo + main.CAMERA_OFFSET.normalized() * longe, alvo, 50.0)


func _baixa(alvo: Vector3, longe: float, alto: float) -> void:
	cam(alvo + Vector3(0, alto, longe), alvo + Vector3(0, alto * 0.35, 0), 40.0)


func _fila(nomes: Array, passo: float, z := 0.0) -> void:
	for i in nomes.size():
		var x := (i - (nomes.size() - 1) * 0.5) * passo
		var n := String(nomes[i])
		if n == "jogador":
			_jogador(x, z)
		elif n in PESSOAS:
			_pessoa(n, x, z)
		elif n in CENARIO:
			_coisa(n, x, z)
		else:
			_bicho(n, x, z)


## Cada um sozinho, com a luz do mapa e fundo transparente.
func _recorta() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(512, 512)
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var amb := WorldEnvironment.new()
	amb.environment = main.env.duplicate()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0, 0, 0, 0)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.fog_enabled = false
	amb.environment.volumetric_fog_enabled = false
	amb.environment.glow_enabled = false
	sv.add_child(amb)
	for l in main.find_children("*", "DirectionalLight3D", false, false):
		if l.visible:
			sv.add_child(l.duplicate())
	var c := Camera3D.new()
	sv.add_child(c)
	c.make_current()
	for p in postos:
		var n: Node3D = p[1]
		var t := n.global_transform
		n.reparent(sv, true)
		n.global_transform = t
		var caixa := AABB(t.origin, Vector3.ZERO)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			if mi.is_visible_in_tree() and mi.mesh != null:
				caixa = caixa.merge(mi.global_transform * mi.get_aabb())
		var meio := caixa.get_center()
		c.fov = 30.0
		c.far = 500.0
		c.global_position = meio + Vector3(0.25, 0.45, 1.0).normalized() * maxf(1.5, caixa.size.length() * 1.9)
		c.look_at(meio)
		await espera(0.3)
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png(pasta.path_join("rec_%s.png" % p[0]))
		n.visible = false
	sv.queue_free()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	var args := OS.get_cmdline_user_args()
	var partes: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(["mistura", "pessoas", "monstros", "colossos", "cenario", "jogo", "recortes"])
	await espera(0.4)
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.6
	main.player.set_physics_process(false)
	main.camera_foto = true
	main.camera_cena = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()
		e.queue_free()
	_limpa()
	await espera(3.0)
	if "mapa" in partes:
		# de cima, para escolher o lugar: 1 m = 9 pixels
		cam(LUGAR + Vector3(0, 110, 0.1), LUGAR, 48.5)
		await espera(0.3)
		await foto("mapa")
	var recortar := "recortes" in partes
	if "mistura" in partes:
		_fila(["npc_ivo", "jogador", "npc_nena", "npc_vigia_veterano", "cuspidor", "capitao", "urso_cinza", "besouro_gelo"], 2.3, 2.0)
		_coisa("vil_casa_pequena", -9.0, -5.0)
		_coisa("nat_carvalho_bosque", -2.5, -6.0)
		_coisa("nat_rocha_kit_bosque", 1.5, -4.0)
		_bicho("carapacu", 8.0, -10.0)
		_camera_do_jogo(_no_chao(0, -1), 17.0)
		await espera(2.0)
		await foto("mistura_jogo")
		_baixa(_no_chao(0, 0), 17.0, 5.0)
		await espera(1.0)
		await foto("mistura_perto")
		_limpa()
	for grupo in [["pessoas", ["jogador"] + PESSOAS.keys(), 1.5, 11.0, 2.6], ["monstros", MONSTROS, 2.9, 21.0, 5.0], ["colossos", COLOSSOS, 8.5, 44.0, 14.0], ["cenario", CENARIO.keys(), 4.2, 34.0, 8.0]]:
		if not grupo[0] in partes:
			continue
		_fila(grupo[1], grupo[2])
		_baixa(_no_chao(0, 0), grupo[3], grupo[4])
		await espera(2.0)
		await foto(grupo[0])
		if recortar:
			await _recorta()
		_limpa()
		await espera(0.3)
	if "construcoes" in partes:
		_limpa()
		for c in CONSTRUCOES:
			Tripo.objeto(main, c[0], Vector3(0, c[1], 0)).position += _no_chao(c[2], c[3])
		cam(_no_chao(0, 0) + Vector3(0, 14.5, 10.0), _no_chao(0, -4.0) + Vector3(0, 1.5, 0), 50.0)
		await espera(0.3)
		await foto("construcoes")
	if "jogo" in partes:
		main.camera_foto = false
		main.camera_cena = false
		for l in [["vila", Vector3(9, 0, 9)], ["vila_portao", Vector3(0, 0, 21)]]:
			main.player.global_position = l[1] + Vector3(0, main.altura(l[1]) + 0.3, 0)
			await espera(4.0)
			await foto("jogo_" + l[0])
	print("FOTOS ELENCO OK em %d s" % (Time.get_ticks_msec() / 1000))
	OS.delay_msec(1500)
	get_tree().quit()
