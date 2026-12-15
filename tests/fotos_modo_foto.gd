## Fotos do modo foto: o painel, os filtros e o desfoque, e uma foto tirada pelo próprio modo. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_modo_foto.tscn -- <pasta de saída>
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


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "bardo", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	main.phase_left = main.duracao_dia() * 0.75
	p.global_position = Vector3(2.5, 1, 5.5)
	p.facing = Vector3(0, 0, 1)
	await espera(1.5)
	var mf = main.modo_foto
	mf.abrir()
	mf.giro = 0.6
	mf.inclinacao = 0.25
	mf.dist = 6.0
	mf.posicionar()
	await espera(0.4)
	await foto("modo_foto_1_painel")
	mf.trocar_filtro()
	mf.trocar_filtro()
	mf.posicionar()
	await espera(0.2)
	await foto("modo_foto_2_sepia")
	mf.trocar_filtro()
	mf.trocar_filtro()
	mf.desfoque = true
	mf._aplicar_desfoque()
	mf.dist = 5.0
	mf.giro = 2.6
	mf.posicionar()
	await espera(0.3)
	await mf.tirar_foto()
	var img := Image.load_from_file(ProjectSettings.globalize_path(mf.ultima))
	img.save_png(pasta.path_join("modo_foto_3_foto_salva_brasa_desfoque.png"))
	print("foto: modo_foto_3 (", mf.ultima, ")")
	mf.fechar()
	get_tree().quit()
