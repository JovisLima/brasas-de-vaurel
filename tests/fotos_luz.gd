## Prints da luz (sol à esquerda, lua à direita, penumbra, fogo nos personagens, divisa de biomas),
## para comparar antes/depois. Precisa de tela (xvfb) e do Vulkan (a penumbra não existe no opengl3):
## xvfb-run -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 res://tests/fotos_luz.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

const Util = preload("res://scripts/util.gd")

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://luz_temporada.json"
	Save.account_path = "user://luz_conta.json"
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


func ir(pos: Vector3, s: float = 4.0, acima: float = 0.0) -> void:
	pos.y = main.altura(pos) + 0.2 + acima
	main.player.global_position = pos
	main.player.velocity = Vector3.ZERO
	main.camera.global_position = main.player.global_position + main.CAMERA_OFFSET * main.zoom_cam
	await espera(s)


## Hora do dia: 0 manhã, 1 entardecer.
func hora(t: float) -> void:
	main.phase_left = main.duracao_dia() * (1.0 - t)


func regiao(bioma: String) -> Dictionary:
	for r in main.regioes:
		if String(r.get("bioma", "")) == bioma:
			return r
	return {}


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
	main.teste_dev.imortal = true
	main.preparo = false
	Game.settings["zoom"] = main.ZOOM_MIN
	var p = main.player
	# manhã, meio do dia e fim da tarde na vila (a direção e o comprimento das sombras)
	for h in [[0.08, "01_manha_vila"], [0.45, "02_meio_dia_vila"], [0.93, "03_tarde_vila"]]:
		hora(h[0])
		await ir(Vector3(4, 0, 15), 6.0)
		await foto(h[1])
	# bosque ao meio-dia: sombra das árvores e do personagem
	hora(0.45)
	var bosque := regiao("bosque")
	await ir(bosque.get("centro", Vector3(60, 0, 60)), 6.0)
	await foto("04_bosque_meio_dia")
	# no ar: a sombra fica macia quanto mais longe do chão (o jogador "flutua" parado 1,6 m acima)
	await ir(Vector3(4, 0, 15), 3.0)
	p.set_physics_process(false)
	p.set_process(false)
	p.visual.position.y += 1.6
	await espera(2.0)
	await foto("05_pulo_sombra_macia")
	p.visual.position.y -= 1.6
	p.set_physics_process(true)
	p.set_process(true)
	await ir(Vector3(4, 0, 15), 3.0)
	await foto("06_no_chao_sombra_nitida")
	# divisa entre biomas: o ponto do meio entre duas regiões vizinhas
	Game.settings["zoom"] = 1.0
	var melhor := []
	for a in main.regioes:
		for b in main.regioes:
			if a != b and String(a.get("bioma", "")) != String(b.get("bioma", "")):
				var d: float = Util.flat_dist(a["centro"], b["centro"])
				if melhor.is_empty() or d < melhor[0]:
					melhor = [d, a, b]
	if not melhor.is_empty():
		var meio: Vector3 = (melhor[1]["centro"] + melhor[2]["centro"]) * 0.5
		await ir(meio, 6.0)
		await foto("07_divisa_%s_%s" % [melhor[1]["bioma"], melhor[2]["bioma"]])
	Game.settings["zoom"] = main.ZOOM_MIN
	# noite: luar da direita, fogo do Sino e dos braseiros nos personagens
	await ir(Vector3(4, 0, 15), 1.0)
	main.phase_left = 0.5
	await espera(10.0)
	await ir(Vector3(2, 0, 11), 8.0)
	await foto("08_noite_sino")
	await ir(Vector3(0.7071, 0, 0.7071) * 46.0, 6.0)
	await foto("09_noite_portao")
	# acampamento com fogueira, de noite
	var fogo := Vector3.INF
	for id in main.exploracao.terras:
		for c in main.exploracao.terras[id]["acampamentos"]:
			fogo = c["pos"]
			break
		if fogo != Vector3.INF:
			break
	if fogo != Vector3.INF:
		for e in get_tree().get_nodes_in_group("enemies"):
			if Util.flat_dist(e.global_position, fogo) < 30.0:
				e.queue_free()
		await ir(fogo + Vector3(2.0, 0, 2.5), 8.0)
		await foto("10_noite_fogueira")
	Game.settings["zoom"] = 1.0
	get_tree().quit()
