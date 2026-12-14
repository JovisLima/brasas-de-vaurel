## Fotos da tela de conversa com os NPCs (para comparar antes e depois). Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_conversa.tscn -- <pasta de saída>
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


func ir(pos: Vector3, s: float = 1.2) -> void:
	main.player.global_position = pos + Vector3(0, 1, 0)
	main.player.velocity = Vector3.ZERO
	await espera(s)


## Põe o foco (como o teclado ou o mouse) no botão `i` da lista aberta.
func focar(i: int, s: float = 0.6) -> void:
	var lista: Control = main.menu.list
	var n := 0
	for c in lista.get_children():
		if c is Button:
			if n == i:
				c.grab_focus()
				break
			n += 1
	await espera(s)


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	await espera(6.5)
	main.phase_left = 200.0
	for k in ["madeira", "pedra", "sal", "brasa"]:
		Game.add(k, 25)
	Game.add("peixe", 3)
	Game.add("escama", 2)
	# pouca brasa: algumas armas ficam sem material (custo em vermelho)
	Game.stock["brasa"] = 3
	# Ivo: arma barata (dá para comprar), arma cara (falta material), rara trancada e a melhoria da oficina
	await ir(main.ivo.global_position + Vector3(0, 0, 2.0), 0.6)
	main._talk(main.ivo)
	await espera(0.5)
	await focar(1)
	if OS.get_cmdline_user_args().has("--medir"):
		_medir(main.menu.conversa.janela, 0)
	await foto("conversa_01_ivo_arma")
	await focar(3)
	await foto("conversa_02_ivo_sem_material")
	main.menu.close()
	Game.stock["brasa"] = 25
	main._talk(main.ivo)
	await espera(0.4)
	await focar(4)
	await foto("conversa_03_ivo_rara_trancada")
	var n_ivo := 0
	for c in main.menu.list.get_children():
		if c is Button:
			n_ivo += 1
	await focar(n_ivo - 2)
	await foto("conversa_04_ivo_oficina")
	main.menu.close()
	# Nena: armadura com comparação de vida e defesa
	await ir(main.nena.global_position + Vector3(0, 0, 2.0), 0.6)
	main._talk(main.nena)
	await espera(0.5)
	await focar(0)
	await foto("conversa_05_nena_armadura")
	await focar(1)
	await foto("conversa_06_nena_outra")
	main.menu.close()
	# NPC só de conversa e vigias
	main._talk_pipa()
	await espera(0.5)
	await foto("conversa_07_pipa")
	main.menu.close()
	main._open_vigias()
	await espera(0.5)
	await focar(0)
	await foto("conversa_08_vigias")
	main.menu.close()
	main._talk_voz()
	await espera(0.5)
	await foto("conversa_09_voz")
	main.menu.close()
	main._talk_ilda()
	await espera(0.5)
	await foto("conversa_10_ilda")
	main.menu.close()
	get_tree().quit()


func _medir(n: Node, nivel: int) -> void:
	if nivel > 5 or not n is Control:
		return
	print("  ".repeat(nivel), n.get_class(), " ", n.name, " size=", n.size, " min=", n.get_combined_minimum_size())
	for c in n.get_children():
		_medir(c, nivel + 1)
