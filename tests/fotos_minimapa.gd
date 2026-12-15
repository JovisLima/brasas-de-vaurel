## Fotos do minimapa com névoa de guerra: começo (só a vila), depois de uma volta e o mapa ampliado. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_minimapa.tscn -- <pasta de saída>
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


func recorte(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var mm: Control = main.hud.minimapa
	var r := Rect2i(mm.get_global_rect())
	r = r.grow(8).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var pedaco := img.get_region(r)
	pedaco.resize(pedaco.get_width() * 3, pedaco.get_height() * 3, Image.INTERPOLATE_NEAREST)
	pedaco.save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	var mm = main.hud.minimapa
	mm.explorado = PackedByteArray()
	await espera(0.5)
	await recorte("minimapa_1_comeco")
	# uma volta pelo mapa: trilha até um ninho e de volta pelo outro lado
	var rota := [Vector3(0, 0, -60), Vector3(0, 0, -120), Vector3(40, 0, -170), Vector3(90, 0, -150), Vector3(130, 0, -90), Vector3(150, 0, -20), Vector3(110, 0, 40), Vector3(60, 0, 50)]
	for alvo in rota:
		var de: Vector3 = p.global_position
		for k in 8:
			p.global_position = de.lerp(alvo + Vector3(0, 1, 0), (k + 1) / 8.0)
			mm._revelar_grupo()
			await get_tree().process_frame
	await espera(0.4)
	await recorte("minimapa_2_depois_da_volta")
	await foto("minimapa_3_tela")
	get_tree().quit()
