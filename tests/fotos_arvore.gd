## Prints da árvore de habilidades (estilo MMORPG) e do brilho da noite/tela nas Opções.
## Uso (precisa de tela ou xvfb): godot --path . res://tests/fotos_arvore.tscn -- <pasta> [arvore]
## Com "arvore", só as árvores, sem as Opções e as fotos da noite.
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"
var P


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_arvore_temporada.json"
	Save.account_path = "user://fotos_arvore_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	P = load("res://scripts/progressao.gd")
	Save.account["classes"] = ["fundidor", "curandeira"]
	Save.account["oficio"] = "fundidor"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	P.definir("fundidor", P.xp_total(9) + 260, ["c1", "c2", "o1", "o2", "o3"])
	P.definir("batedor", P.xp_total(30), ["o1", "o2", "o3", "o4", "o5", "o6", "o7", "o8", "o9", "o10", "c1", "c2", "c4"])
	P.definir("curandeira", P.xp_total(3))
	P.definir("baluarte", P.xp_total(16), ["c1", "c2", "c3", "c4", "o1", "o2", "o3", "o4"])
	main.progressao.carregar(main.player)
	_run.call_deferred()


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func ir(pos: Vector3, s: float = 3.0) -> void:
	pos.y = main.altura(pos) + 1.0
	main.player.global_position = pos
	main.player.velocity = Vector3.ZERO
	main.camera.global_position = main.player.global_position + main.CAMERA_OFFSET
	await espera(s)


## Passa o "mouse" (foco) no nó com esse id, para o detalhe aparecer.
func focar_no(id: String) -> void:
	await espera(0.3)
	var achou := _achar(main.menu, id)
	if achou != null:
		achou.grab_focus()
	await espera(0.4)


func _achar(n: Node, id: String) -> Control:
	if n is Control and String(n.get_meta("no_id", "")) == id:
		return n
	for c in n.get_children():
		var r := _achar(c, id)
		if r != null:
			return r
	return null


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a != "arvore":
			pasta = a
	DirAccess.make_dir_recursive_absolute(pasta)
	await espera(3.0)
	main.menu.close()
	if main.tela_principal:
		main.tela_principal.esconder()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	# árvore do Fundidor (nível 9, 5 nós aprendidos)
	main.progressao.abrir_arvore(Callable())
	await focar_no("o4")
	await foto("arvore_01_fundidor")
	main.menu.close()
	# árvore do Batedor (nível 30, galho do Ofício completo)
	main.player.oficio = "batedor"
	main.progressao.carregar(main.player)
	main.progressao.abrir_arvore(Callable())
	await focar_no("o10")
	await foto("arvore_02_batedor")
	main.menu.close()
	# Curandeira no começo (nível 3, nada aprendido)
	main.player.oficio = "curandeira"
	main.progressao.carregar(main.player)
	main.progressao.abrir_arvore(Callable())
	await focar_no("o3")
	await foto("arvore_03_curandeira")
	main.menu.close()
	# Baluarte: no lugar do galho de Combate, um de dano (Lâmina) e um de tanque (Muralha)
	main.player.oficio = "baluarte"
	main.progressao.carregar(main.player)
	main.progressao.abrir_arvore(Callable())
	await focar_no("o3")
	await foto("arvore_04_baluarte")
	main.menu.close()
	if OS.get_cmdline_user_args().has("arvore"):  # só as árvores, sem as fotos da noite
		get_tree().quit()
		return
	main.player.oficio = "fundidor"
	main.progressao.carregar(main.player)
	# opções
	main._open_options(Callable())
	await espera(0.6)
	for b in main.menu.list.get_children():
		if b is Button and b.text.begins_with("Brilho da noite"):
			b.grab_focus()
	await espera(0.6)
	await foto("opcoes_01")
	main.menu.close()
	# noite com o brilho padrão e com o brilho no máximo
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	await ir(Vector3(0, 0, 13), 1.0)
	main.phase_left = 0.5
	await espera(8.0)
	main.hud.show_message("", 0.01)
	for b in [100, 150, 200]:
		if not Game.settings.has("brilho_noite") and b != 100:
			break
		Game.settings["brilho_noite"] = b
		# a luz anda devagar até o alvo: aqui ela chega de uma vez
		for _i in 3:
			main._update_lighting(10.0)
		await espera(0.5)
		await foto("noite_brilho_%d" % b)
	get_tree().quit()
