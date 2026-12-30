## Fotos do mapa: o minimapa na vila, na estrada, na costa e em cada terra, e o mapa inteiro (M) pouco e muito explorado, com o
## mouse em cima de um ícone. Precisa de tela ou xvfb (uns 9 GB de memória; ~3 min):
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1920x1080 \
##   res://tests/fotos_minimapa_pintado.tscn -- <pasta> [idioma=en] [com3d]
## Sem com3d o fundo 3D fica desligado: só o HUD interessa, e cada foto sai na hora. Não grava nada na conta do jogador.
extends Node

const Idioma = preload("res://scripts/idioma.gd")
const Util = preload("res://scripts/util.gd")

var main
var p
var pasta := "user://"
var com_3d := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(11)
	Save.season_path = "user://fotos_mm_temporada.json"
	Save.account_path = "user://fotos_mm_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	Save.account["aula_caveiras"] = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("idioma="):
			Idioma.aplicar(a.get_slice("=", 1))
		elif a == "com3d":
			com_3d = true
		else:
			pasta = a
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().disable_3d = not com_3d
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, true, false).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


## O disco do minimapa, ampliado para se ver o traço.
func recorte(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var mm: Control = main.hud.minimapa
	var r := Rect2i(mm.get_viewport().get_final_transform() * mm.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, mm.size)).grow(14).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var pedaco := img.get_region(r)
	pedaco.resize(pedaco.get_width() * 3, pedaco.get_height() * 3, Image.INTERPOLATE_LANCZOS)
	pedaco.save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func ir(pos: Vector3) -> void:
	p.global_position = Vector3(pos.x, main.altura(pos) + 0.4, pos.z)
	p.velocity = Vector3.ZERO
	p.health = p.max_health


## Anda de um ponto ao outro abrindo o mapa.
func andar(pontos: Array) -> void:
	for i in pontos.size() - 1:
		var n := int(Util.flat_dist(pontos[i], pontos[i + 1]) / 12.0) + 1
		for k in n + 1:
			main.hud.minimapa.revelar(pontos[i].lerp(pontos[i + 1], float(k) / n), 34.0)


func _run() -> void:
	p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	if main.cenas != null and main.cenas.ativo:
		main.cenas.pular()
	main.menu.close()
	main.hud.show_message("", 0.01)
	var mm = main.hud.minimapa
	for r in Game.stock:
		Game.stock[r] = 60
	var g = get_tree().get_nodes_in_group("portoes")[0]
	for b in get_tree().get_nodes_in_group("bases_torre").slice(0, 2):
		main._build_on_base(p, b)
	g.health = g.max_health * 0.4
	ir(Vector3(3, 0, 9))
	await espera(3.0)
	await recorte("1_vila")
	await foto("1_vila_tela")
	var reg := {}
	for r in main.regioes:
		reg[r["bioma"]] = r["centro"]
	andar([Vector3.ZERO, reg["campina"] * 0.6, reg["campina"], reg["campina"] + Vector3(40, 0, -40)])
	ir(reg["campina"] * 0.6)
	await espera(1.6)
	await recorte("2_campina")
	andar([Vector3.ZERO, reg["bosque"], reg["canion"]])
	for id in main.travessia.ilhas:
		if main.travessia.ilhas[id].has("cais_c"):
			ir(main.travessia.ilhas[id]["cais_c"].global_position)
			mm._revelar_grupo()
			await espera(1.0)
			await recorte("3_costa_" + id)
			break
	ir(reg["bosque"])
	await espera(1.6)
	await recorte("4_bosque")
	mm.mudar_vista(1)
	await espera(1.0)
	await foto("5_inteiro_comeco")
	mm.mudar_vista(0)
	andar([Vector3.ZERO, reg["salinas"], reg["gelo"]])
	andar([Vector3.ZERO, reg["pedreira"], reg["cinzas"]])
	for b in ["gelo", "cinzas"]:
		ir(reg[b])
		mm._revelar_grupo()
		await espera(1.0)
		await recorte("6_" + b)
	for x in range(-600, 601, 40):
		for z in range(-600, 601, 40):
			mm.revelar(Vector3(x, 0, z), 34.0)
	for b in main.marcos.marcos:
		main.marcos.marcos[b]["achado"] = true
	main.exploracao.acender("sino", 1)
	ir(Vector3(3, 0, 9))
	mm.mudar_vista(1)
	await espera(1.2)
	await foto("7_inteiro_explorado")
	if "_lista" in mm:
		for f in mm._lista:
			if f["nome"] == "marco":
				get_viewport().warp_mouse(mm._topo.get_screen_transform() * (f["q"] as Vector2))
				break
		await espera(0.6)
		await foto("8_inteiro_mouse")
	main.raio_nevoa = 470.0
	await espera(0.6)
	await foto("9_nevoa_subindo")
	get_tree().quit()
