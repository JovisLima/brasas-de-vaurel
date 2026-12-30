## Fotos da magia profana do Cetro de Brasa Negra (Especial "Orbe Profano" e Suprema "Eclipse Profano"):
## acúmulo, orbe em voo, explosão (3 instantes) e desintegração (2 instantes), de dia e de noite. Precisa de tela ou xvfb:
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/fotos_magia_profana.tscn -- <pasta de saída> [prefixo]
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios. Sem tremor de câmera (fotos estáveis).
extends Node

const Util = preload("res://scripts/util.gd")

var main
var pasta := "user://"
var prefixo := ""
var centro := Vector3.ZERO
var n := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	if args.size() > 1:
		prefixo = args[1]
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(prefixo + "%02d_%s.png" % [n, nome]))
	print("foto: ", prefixo + "%02d_%s" % [n, nome])
	n += 1


## Espera a explosão nova aparecer (o orbe acertou ou chegou ao fim). Devolve false se passar de 3 s.
func espera_explosao(antes: int) -> bool:
	var t := 0.0
	while t < 3.0:
		if _explosoes() > antes:
			return true
		await get_tree().process_frame
		t += get_process_delta_time()
	return false


func _explosoes() -> int:
	var k := 0
	for c in main.get_children():
		if String(c.name).contains("ExplosaoProfana"):
			k += 1
	return k


func _inimigo(off: Vector3, vida: float):
	var pos: Vector3 = centro + off
	pos.y = main.altura(pos) + 0.3
	var e = main._make_enemy("enfumado", pos)
	e.set_physics_process(false)
	e.max_health = maxf(vida, 100.0)
	e.health = vida
	return e


func _limpar() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()


## Uma conjuração com fotos: acúmulo, voo, explosão em 3 instantes e, se houver fracos perto do alvo, a desintegração.
func conjurar(suprema: bool, sufixo: String, desintegra: bool) -> void:
	var p = main.player
	print("conjurar ", suprema, " ", sufixo, " ", desintegra)
	_limpar()
	await espera(0.3)
	p.global_position = Vector3(centro.x, main.altura(centro) + 1.0, centro.z)
	p.velocity = Vector3.ZERO
	p.facing = Vector3(1, 0, 0)
	p.visual.rotation.y = Util.yaw_for(p.facing)
	_inimigo(Vector3(7.0, 0, -0.3), 1e7)
	if desintegra:
		_inimigo(Vector3(6.0, 0, 1.4), 5.0)
		_inimigo(Vector3(8.2, 0, -1.6), 5.0)
	await espera(0.6)
	var nome := "suprema" if suprema else "especial"
	var acum := 1.0 if suprema else 0.6
	p.arma_cd = 0.0
	p.furia = Game.SUPREMA_GOLPES
	p.suprema_cd = 0.0
	var antes := _explosoes()
	p.usar_arma(suprema)
	await espera(acum * 0.75)
	await foto("%s_acumulo_%s" % [nome, sufixo])
	await espera(acum * 0.25 + 0.2)
	await foto("%s_orbe_voo_%s" % [nome, sufixo])
	if not await espera_explosao(antes):
		print("sem explosão: ", nome, " ", sufixo)
		return
	await espera(0.04)
	await foto("%s_explosao_a_flash_%s" % [nome, sufixo])
	await espera(0.3 if not suprema else 0.45)
	await foto("%s_explosao_b_%s" % [nome, sufixo])
	if desintegra:
		await espera(0.35)
		await foto("%s_desintegracao_a_%s" % [nome, sufixo])
		await espera(0.5)
		await foto("%s_desintegracao_b_%s" % [nome, sufixo])
		await espera(0.3)
	else:
		await espera(0.9)
	await foto("%s_explosao_c_dissipa_%s" % [nome, sufixo])
	await espera(3.0)


func _run() -> void:
	var p = main.player
	Game.settings["tremor"] = false
	Game.settings["zoom"] = main.ZOOM_MIN
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	# sem HUD: a foto é do efeito
	main.hud.visible = false
	main.teste_dev.imortal = true
	main.hud.show_message("", 0.01)
	main.phase_left = 9999.0
	# campo aberto ao sul da vila (o mesmo das fotos de combate)
	centro = Vector3(-8, 0, 104)
	centro.y = main.altura(centro)
	p.global_position = centro + Vector3(0, 1, 0)
	p.velocity = Vector3.ZERO
	p.weapon_id = "cetro_brasa_negra"
	p.apply_loadout()
	await espera(7.0)
	await foto("cetro_na_mao_dia")
	# dia
	await conjurar(false, "dia", false)
	await conjurar(false, "dia", true)
	await conjurar(true, "dia", true)
	# passiva (chama roxa)
	_limpar()
	await espera(0.2)
	_inimigo(Vector3(1.8, 0, 0), 1e7)
	for i in 3:
		p.attack_cd = 0.0
		p._attack()
		await espera(0.15)
	await foto("passiva_brasa_negra_dia")
	# noite
	main.phase_left = 0.5
	await espera(8.0)
	main.hud.show_message("", 0.01)
	main.hud.visible = false
	main.phase_left = 9999.0
	await conjurar(false, "noite", true)
	await conjurar(true, "noite", true)
	get_tree().quit(0)
