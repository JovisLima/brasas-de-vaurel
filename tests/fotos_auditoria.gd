## Prints da auditoria de gráficos e jogabilidade (antes/depois), na câmera do jogo.
## Uso (precisa de tela ou xvfb): godot --path . res://tests/fotos_auditoria.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://auditoria_temporada.json"
	Save.account_path = "user://auditoria_conta.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


## Leva o jogador e espera a câmera chegar (máquina lenta: quadros longos).
func ir(pos: Vector3, s: float = 3.0) -> void:
	pos.y = main.altura(pos) + 1.0
	main.player.global_position = pos
	main.player.velocity = Vector3.ZERO
	main.camera.global_position = main.player.global_position + main.CAMERA_OFFSET
	await espera(s)


func regiao(bioma: String) -> Vector3:
	for r in main.regioes:
		if String(r.get("bioma", "")) == bioma:
			return r["centro"]
	return Vector3.ZERO


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	DirAccess.make_dir_recursive_absolute(pasta)
	await espera(3.0)
	await foto("01_tela_inicial")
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
	await espera(1.5)
	await foto("02_vila_hud")
	main.hud.show_message("", 0.01)
	await ir(Vector3(0, 0, 13))
	await foto("03_vila_sino")
	await ir(Vector3(0.7071, 0, 0.7071) * 47.0)
	await foto("04_saida_portao")
	main._talk(main.nena)
	await espera(0.8)
	await foto("05_conversa_nena")
	main.menu.close()
	await espera(0.3)
	main._talk(main.ivo)
	await espera(0.8)
	await foto("06_conversa_ivo")
	main.menu.close()
	await espera(0.3)
	main.abrir_arvore_de(main.player)
	await espera(0.8)
	await foto("07_arvore")
	main.menu.close()
	await espera(0.3)
	for b in ["bosque", "campina", "cinzas", "gelo", "salinas"]:
		await ir(regiao(b))
		await foto("08_bioma_" + b)
	# combate de perto
	var p = main.player
	await ir(regiao("campina") + Vector3(6, 0, 6), 2.0)
	var inim := []
	for k in 3:
		inim.append(main._make_enemy("enfumado", p.global_position + Vector3(k * 1.6 - 1.6, 0, -2.8)))
	await espera(1.0)
	await foto("09_inimigos_perto")
	for n in 6:
		var alvo = null
		for x in inim:
			if is_instance_valid(x) and x.health > 0.0:
				alvo = x
				break
		if alvo == null:
			break
		p.facing = (alvo.global_position - p.global_position) * Vector3(1, 0, 1)
		p.facing = p.facing.normalized()
		p.attack_cd = 0.0
		p._attack()
		await espera(0.35)
		if n == 1:
			await foto("10_golpe_acerto")
	await foto("11_apos_golpes")
	# noite
	await ir(Vector3(0, 0, 13), 1.0)
	main.phase_left = 0.5
	await espera(8.0)
	main.hud.show_message("", 0.01)
	await espera(1.0)
	await foto("12_noite_vila")
	await ir(Vector3(0.7071, 0, 0.7071) * 47.0)
	await foto("13_noite_portao")
	if main.colossus == null or not is_instance_valid(main.colossus):
		main._spawn_boss("carapacu")
	var c = main.colossus
	c.speed = 0.0
	await ir(c.global_position + Vector3(0, 0, 9), 4.0)
	await foto("14_colosso")
	main.teste_dev.imortal = false
	main._on_bell_destroyed()
	await espera(4.0)
	await foto("15_fim_temporada")
	print("FOTOS AUDITORIA OK")
	get_tree().quit()
