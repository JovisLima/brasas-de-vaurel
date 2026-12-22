## Material da página da Steam: capturas de jogo em 1920x1080 e as cápsulas (capa, cápsulas pequena,
## principal e vertical, capa da biblioteca, herói e logo), nos tamanhos que a Steam pede.
## Precisa de tela ou xvfb, em 1920x1080:
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1920x1080 res://tests/steam_vitrine.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

const Util = preload("res://scripts/util.gd")

## [nome do arquivo, largura, altura, com título, enquadramento]
const CAPSULAS := [
	["capa_920x430", 920, 430, true, "largo"],
	["capsula_pequena_462x174", 462, 174, true, "largo"],
	["capsula_principal_1232x706", 1232, 706, true, "largo"],
	["capsula_vertical_748x896", 748, 896, true, "alto"],
	["biblioteca_capa_600x900", 600, 900, true, "alto"],
	["biblioteca_cabecalho_920x430", 920, 430, true, "largo"],
	["biblioteca_heroi_3840x1240", 3840, 1240, false, "heroi"],
]

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://vitrine_temporada.json"
	Save.account_path = "user://vitrine_conta.json"
	Save.account["tutorial"] = true
	Save.account["mascotes"] = ["carapacu"]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	DirAccess.make_dir_recursive_absolute(pasta.path_join("capturas"))
	DirAccess.make_dir_recursive_absolute(pasta.path_join("capsulas"))
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func captura(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(pasta.path_join("capturas").path_join(nome + ".png"))
	print("captura: ", nome, " ", img.get_size())


func _dia(fracao: float) -> void:
	main.is_night = false
	main.phase_left = main.duracao_dia() * fracao


func _run() -> void:
	var p = main.player
	var so_capsulas := OS.get_cmdline_user_args().has("--so-capsulas")
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	var td = main.teste_dev
	td.imortal = true
	td.sino_imortal = true
	td._materiais()
	td._liberar_oficinas()
	await espera(0.1)
	main.menu.close()
	p.weapon_id = "lamina_sino"
	p.apply_loadout()
	main.raio_nevoa = main.NEVOA_INICIO
	main._ajustar_nevoa_visual()
	if so_capsulas:
		await _capsulas()
		get_tree().quit()
		return

	# 1) a vila de dia, com o Sino-Brasa e os moradores
	_dia(0.55)
	p.global_position = Vector3(3.0, 1, 7.0)
	p.facing = Vector3(-0.3, 0, -1).normalized()
	await espera(4.0)
	await captura("01_vila_do_sino")

	# 2) coletando no Bosque Alto
	var bosque: Vector3 = main.regioes[0]["centro"]
	p.global_position = bosque + Vector3(2, 1, 4)
	await espera(2.5)
	var arvore = _mais_perto("recursos", p.global_position)
	if arvore != null:
		p.global_position = arvore.global_position + Vector3(0, 1, 1.6)
		p.facing = Vector3(0, 0, -1)
		await espera(0.4)
		p._attack()
		await espera(0.15)
	await captura("02_coleta_no_bosque")

	# 3) entardecer: os Enfumados chegam ao portão e as torres-brasa respondem
	_dia(0.08)
	p.global_position = Vector3(0, 1, -15.5)
	p.facing = Vector3(0, 0, -1)
	main.try_build("torre", Vector3(-6, 0, -16), Vector3.FORWARD, null, true)
	main.try_build("torre", Vector3(6, 0, -16), Vector3.FORWARD, null, true)
	await espera(3.0)
	for i in 9:
		var e = main._make_enemy(["enfumado", "enfumado", "bruto", "cuspidor", "rastejante", "vulto"][i % 6], Vector3(-7 + 1.8 * i, 0.5, -27 - (i % 3) * 2.0))
		e.max_health = 9999.0
		e.health = 9999.0
	await espera(2.6)
	await captura("03_defesa_do_portao")
	td._limpar_noite()

	# 4) Carapaçu, com a concha de gelo, na Geleira do Vento
	var geleira: Vector3 = main.regioes[main.AREAS.size() + 2]["centro"]
	_dia(0.1)
	main._spawn_boss("carapacu", 2)
	var b = main.colossus
	b.rota = []
	if is_instance_valid(b.marco):
		b.marco.queue_free()
	b.global_position = geleira + Vector3(0, 0.3, 0)
	p.global_position = geleira + Vector3(1.5, 1, 5.5)
	p.facing = Vector3(0, 0, -1)
	await espera(3.0)
	p._attack()
	await espera(0.12)
	await captura("04_carapacu_na_geleira")
	td._limpar_noite()

	# 5) Eco-de-Pedra arremessando pedregulhos na Garganta dos Ecos
	var canion: Vector3 = main.regioes[main.AREAS.size()]["centro"]
	_dia(0.12)
	main._spawn_boss("eco", 0)
	b = main.colossus
	b.rota = []
	if is_instance_valid(b.marco):
		b.marco.queue_free()
	b.global_position = canion + Vector3(0, 0.3, 0)
	b.pedra_cd = 99.0
	b.eco_cd = 99.0
	p.global_position = canion + Vector3(1.0, 1, 6.0)
	await espera(3.0)
	main.impactos.cair(p.global_position + Vector3(-4.5, 0, 2.5), 2.8, 3.0, "pedra", 0.0, 0.0, b)
	main.impactos.cair(p.global_position + Vector3(5.0, 0, 1.5), 2.8, 3.0, "pedra", 0.0, 0.0, b)
	await espera(1.8)
	await captura("05_eco_de_pedra")
	td._limpar_noite()

	# 6) Chuva de Brasas, à noite, perto da muralha
	main.definir_evento("chuva_brasa")
	main.is_night = true
	main.phase_left = 80.0
	p.global_position = Vector3(4, 1, 30)
	await espera(5.0)
	for i in 5:
		var e = main._make_enemy("enfumado", Vector3(-4 + 2.0 * i, 0.5, 38))
		e.max_health = 9999.0
		e.health = 9999.0
	for k in 3:
		main.impactos.cair(p.global_position + Vector3(-8 + 7.0 * k, 0, -2.0 + 3.0 * (k % 2)), 3.2, 0.2, "estrela", 0.0, 0.0)
	await espera(0.6)
	for k in 3:
		main.impactos.cair(p.global_position + Vector3(-7 + 6.5 * k, 0, 5.0 - 2.0 * (k % 2)), 3.2, 2.5, "estrela", 0.0, 0.0)
	await espera(1.6)
	await captura("06_chuva_de_brasas")
	main.definir_evento("")
	td._limpar_noite()

	# 7) Asas-Fuligem passando por cima da muralha
	_dia(0.5)
	main.is_night = false
	p.global_position = Vector3(0, 1, -16)
	p.facing = Vector3(0, 0, 1)
	await espera(4.0)
	for i in 5:
		var a = main._make_enemy("asa", Vector3(-5 + 2.5 * i, 2.2, -26 - (i % 2) * 2.0))
		a.max_health = 9999.0
		a.health = 9999.0
	await espera(1.1)
	await captura("07_asas_sobre_a_muralha")
	td._limpar_noite()

	await _capsulas()
	get_tree().quit()


## Cápsulas: a vila no fim da tarde, vista de cima, com o título por cima (sem placas de nome).
func _capsulas() -> void:
	var p = main.player
	_dia(0.1)
	main.hud.visible = false
	main.camera_foto = true
	p.global_position = Vector3(2.0, 1, 5.0)
	p.facing = Vector3(0, 0, 1)
	await espera(5.0)
	for c in CAPSULAS:
		await _capsula(String(c[0]), int(c[1]), int(c[2]), bool(c[3]), String(c[4]))
	await _logo()


func _mais_perto(grupo: String, de: Vector3):
	var melhor = null
	var md := INF
	for n in get_tree().get_nodes_in_group(grupo):
		if n.kind != "madeira":
			continue
		var d := Util.flat_dist(n.global_position, de)
		if d < md:
			md = d
			melhor = n
	return melhor


## Renderiza uma cápsula num SubViewport do tamanho pedido, com a mesma cena 3D e o título por cima.
func _capsula(nome: String, w: int, h: int, com_titulo: bool, enquadramento: String) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(w, h)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.world_3d = get_viewport().find_world_3d()
	sv.msaa_3d = Viewport.MSAA_4X
	add_child(sv)
	var cam := Camera3D.new()
	cam.fov = 40.0
	sv.add_child(cam)
	var sino: Vector3 = main.bell.global_position
	match enquadramento:
		"alto":
			cam.fov = 55.0
			cam.global_position = sino + Vector3(9, 17, 17)
			cam.look_at(sino + Vector3(0, 0.5, 3.0))
		"heroi":
			cam.fov = 32.0
			cam.global_position = sino + Vector3(24, 19, 32)
			cam.look_at(sino + Vector3(-2, 0.5, 0))
		_:
			cam.global_position = sino + Vector3(13, 15, 19)
			cam.look_at(sino + Vector3(-1.0, 1.0, 1.0))
	cam.current = true
	if com_titulo:
		_titulo(sv, w, h)
	await espera(0.3)
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.save_png(pasta.path_join("capsulas").path_join(nome + ".png"))
	print("capsula: ", nome, " ", img.get_size())
	sv.queue_free()


## O nome do jogo, grande e legível mesmo na cápsula pequena, com um degradê escuro atrás.
func _titulo(sv: SubViewport, w: int, h: int) -> void:
	var raiz := Control.new()
	raiz.size = Vector2(w, h)
	sv.add_child(raiz)
	var pequena := h < 200
	var alta := h > w
	var fundo := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.05, 0.02, 0.02, 0.0))
	grad.set_color(1, Color(0.05, 0.02, 0.02, 0.8))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.5, 0.35 if not alta else 0.45)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 64
	gt.height = 64
	fundo.texture = gt
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.size = Vector2(w, h)
	raiz.add_child(fundo)
	var l := Label.new()
	l.text = "VAUREL\nTHE LAST BELL" if alta else "VAUREL: THE LAST BELL"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# "VAUREL: THE LAST BELL" numa linha ocupa ~14 vezes o tamanho da letra: limita pela largura também
	var tam := int(minf(h * (0.34 if pequena else 0.13), w * 0.066)) if not alta else int(w * 0.105)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color(1.0, 0.84, 0.55))
	l.add_theme_color_override("font_outline_color", Color(0.18, 0.06, 0.02))
	l.add_theme_constant_override("outline_size", maxi(4, tam / 6))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", maxi(2, tam / 14))
	l.add_theme_constant_override("line_spacing", -tam / 5)
	var fonte := SystemFont.new()
	fonte.font_weight = 800
	l.add_theme_font_override("font", fonte)
	var alto_t := h * (0.9 if pequena else (0.34 if alta else 0.32))
	l.position = Vector2(0, h - alto_t - h * (0.04 if not pequena else 0.05))
	l.size = Vector2(w, alto_t)
	raiz.add_child(l)


## Logo da biblioteca: só o nome, fundo transparente, 1280x720.
func _logo() -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var l := Label.new()
	l.text = "VAUREL\nTHE LAST BELL"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 160)
	l.add_theme_color_override("font_color", Color(1.0, 0.84, 0.55))
	l.add_theme_color_override("font_outline_color", Color(0.18, 0.06, 0.02))
	l.add_theme_constant_override("outline_size", 26)
	l.add_theme_constant_override("line_spacing", -40)
	var fonte := SystemFont.new()
	fonte.font_weight = 800
	l.add_theme_font_override("font", fonte)
	l.position = Vector2.ZERO
	l.size = Vector2(1280, 720)
	sv.add_child(l)
	await espera(0.3)
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.save_png(pasta.path_join("capsulas").path_join("biblioteca_logo_1280x720.png"))
	print("capsula: logo ", img.get_size())
	sv.queue_free()
