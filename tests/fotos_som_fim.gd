## Fotos e medidas do som e da tela do fim da temporada.
## Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_som_fim.tscn -- <pasta de saída>
## Grava as fotos da tela do fim e um medidas_som.txt com o som de passo de cada chão,
## as badaladas do anoitecer e a música do colosso conforme ele se aproxima.
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"
var P
var PS
var linhas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_som_temporada.json"
	Save.account_path = "user://fotos_som_conta.json"
	Save.account["tutorial"] = true
	P = load("res://scripts/progressao.gd")
	PS = load("res://scripts/paisagem_sonora.gd")
	# partida de exemplo: Fundidor nível 4 quase no 5; faltam 2 pedidos para liberar o Bardo
	Save.account["classes"] = ["fundidor"]
	Save.account["feitos"] = {"pedidos": 6}
	Save.account["xp_conta"] = 900
	Save.account["oficio"] = "fundidor"
	Save.account["conquistas"] = []
	Save.account["lascas"] = 10
	Save.account.erase("ultimo_diario")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	P.definir("fundidor", P.xp_total(4) + 300, ["c1", "c2"])
	main.progressao.carregar(main.player)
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


func anotar(t: String) -> void:
	print(t)
	linhas.append(t)


func _run() -> void:
	var p = main.player
	await espera(1.0)
	main.hud.visible = true
	main._new_season()
	main.menu.close()
	await espera(0.5)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(4.0)
	main.bell.max_health = 1e7
	main.bell.health = 1e7

	# passos: o som de cada chão
	anotar("== Passos por chão")
	anotar("vila (dentro da muralha): %s" % PS.piso(main, Vector3(0, 0, 4)))
	for pl in main.plateaus.slice(1):
		var pos: Vector3 = pl["centro"]
		pos.y = main.altura(pos)
		anotar("%s (%s): %s" % [pl["nome"], pl["bioma"], PS.piso(main, pos)])
	anotar("em cima da balsa / ponte (2 m acima do chão): %s" % PS.piso(main, Vector3(0, main.altura(Vector3(0, 0, 4)) + 2.0, 4)))
	anotar("no mar raso: %s" % PS.piso(main, Vector3(0, -15.8, 500)))

	# sino do anoitecer: aviso 15 s antes e três badaladas quando a noite chega
	anotar("")
	anotar("== Sino do anoitecer")
	var b0: int = main.paisagem_sonora.badaladas_tocadas
	main.phase_left = 14.0
	await espera(0.6)
	anotar("aviso a 15 s da noite: %d badalada" % (main.paisagem_sonora.badaladas_tocadas - b0))
	main.phase_left = 0.01
	await espera(4.5)
	anotar("quando a noite chegou: %d badaladas" % (main.paisagem_sonora.badaladas_tocadas - b0 - 1))

	# música do colosso conforme ele se aproxima
	anotar("")
	anotar("== Música do colosso (você parado na vila)")
	main._spawn_boss("carapacu", 0)
	var c = main.colossus
	c.speed = 0.0
	p.global_position = Vector3(0, 1, 6)
	for d in [220.0, 160.0, 110.0, 70.0, 40.0]:
		var pos := Vector3(0, 0, d)
		pos.y = main.altura(pos)
		c.global_position = pos
		await espera(3.0)
		anotar("colosso a %3d m do Sino: intensidade %.2f, tema %.1f dB, tambores %s" % [int(d), Musica.intensidade, Musica.volume_alvo(), ("%.1f dB" % Musica.tambores_alvo()) if Musica.tambores_alvo() > Musica.SILENCIO_DB else "desligados"])
	anotar("== Indo ao encontro dele longe da vila")
	var longe := Vector3(0, 0, 200)
	longe.y = main.altura(longe)
	c.global_position = longe
	await espera(2.0)
	p.global_position = longe + Vector3(0, 1, -18)
	await espera(3.0)
	anotar("colosso a 200 m do Sino e a 18 m de você: intensidade %.2f, tambores %s" % [Musica.intensidade, "ligados" if Musica._tambores.playing else "desligados"])
	main.colossus = null
	c._remove()
	p.global_position = Vector3(0, 1, 6)
	await espera(0.5)

	var f := FileAccess.open(pasta.path_join("medidas_som.txt"), FileAccess.WRITE)
	f.store_string("\n".join(linhas) + "\n")
	f.close()

	# fim da temporada: o que se fez nesta temporada
	p.diario["coleta"] = 640
	p.diario["obras"] = 14
	p.diario["salvos"] = 2
	p.diario["abates"] = 96
	p.diario["dano"] = 15800
	main.progressao.ganhar(1600)
	main.day = 9
	Game.fragments = 2
	main.bell.max_health = 100.0
	main.bell.health = 0.0
	main._on_bell_destroyed()
	await espera(3.4)
	await espera(1.1)
	await foto("fim_1_abrindo")
	await espera(1.4)
	await foto("fim_2_barra_subindo")
	main.diario.tela.pular()
	await espera(0.6)
	await foto("fim_3_completa")
	main.diario.tela._diario_completo()
	await espera(0.5)
	await foto("fim_4_diario_completo")
	main.menu.close()
	# rever pelo menu principal
	main.diario.tela.fechar()
	main._open_title()
	await espera(1.0)
	main.diario.abrir(main._open_title)
	main.diario.tela.pular()
	await espera(0.6)
	await foto("fim_5_rever_no_menu_principal")
	print("FOTOS OK")
	get_tree().quit()
