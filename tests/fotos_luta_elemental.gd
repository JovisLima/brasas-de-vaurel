## Fotos da luta com os colossos elementais no mapa de verdade: de noite, com o tempo que traz cada um, a câmera e a HUD do
## jogo. Precisa de tela ou xvfb:
## xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 30 --resolution 1280x720 \
##   res://tests/fotos_luta_elemental.tscn -- <pasta> [dia] [qualidade=baixa] carapacu+fogo:fendas:0.9,1.5 ...
## Os números são segundos desde que ele começa o ataque. Não grava nada na conta do jogador.
extends Node

const Util = preload("res://scripts/util.gd")
const TEMPO := {"fogo": "chuva_cinzas", "gelo": "nevasca", "agua": "chuva", "raio": "trovoada", "sombra": "neblina", "terra": "vendaval"}
const ARMA := {"fogo": "machado_pedra", "gelo": "espada_vigia", "agua": "racha_nevoa", "raio": "espada_vigia", "terra": "espada_vigia", "sombra": "espada_vigia"}

var main
var pasta := "user://"
var dia := false
var pedidos: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(11)
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	for a in OS.get_cmdline_user_args():
		if a == "dia":
			dia = true
		elif a.begins_with("qualidade="):
			Game.settings["qualidade"] = a.substr(10)
		elif ":" in a:
			pedidos.append(a)
		else:
			pasta = a
	DirAccess.make_dir_recursive_absolute(pasta)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


## Segundos de jogo (os quadros são fixos: a foto demora, a luta não).
func espera(s: float) -> void:
	var t := 0.0
	while t < s - 0.001:
		await get_tree().process_frame
		t += get_process_delta_time()


func foto(nome: String) -> void:
	print("foto: ", nome)
	if DisplayServer.get_name() == "headless":
		return
	get_viewport().disable_3d = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.93)
	get_viewport().disable_3d = true


func _run() -> void:
	var p = main.player
	Game.settings["tremor"] = false
	get_viewport().disable_3d = true
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.day = main.BOSS_NIGHTS.keys()[0]
	for pedido in pedidos:
		await _luta(String(pedido).get_slice(":", 0), String(pedido).get_slice(":", 1), Array(String(pedido).get_slice(":", 2).split(",")))
	print("FOTOS FIM")
	get_tree().quit()


func _luta(quem: String, ataque: String, tempos: Array) -> void:
	var p = main.player
	var kind := quem.get_slice("+", 0)
	var el := quem.get_slice("+", 1)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	main.tempo.definir(TEMPO[el])
	main.clima.pular()
	main.is_night = not dia
	main.phase_left = main.duracao_dia() * 0.45 if dia else 60.0
	main.spawn_queue = 0
	main.levas.clear()
	p.weapon_id = ARMA[el]
	p.apply_loadout()
	main._spawn_boss(kind, 0, el)
	var c = main.colossus
	c.rota = []
	var onde := Vector3(-34, 0, -62)
	p.global_position = Vector3(onde.x, main.altura(onde) + 0.3, onde.z)
	p.velocity = Vector3.ZERO
	p.males.clear()
	var la := onde + Vector3(1.5, 0, -9.5)
	c.global_position = Vector3(la.x, main.altura(la) + 0.2, la.z)
	c.visual.rotation.y = Util.yaw_for((onde - la).normalized())
	c.parado_left = 1e6
	c.attack_cd = 1e6
	c.elementais._cd = 1e6
	# a luz da noite e a câmera chegam aos poucos
	await espera(5.0)
	main.hud.show_message("", 0.01)
	c.elementais.usar(ataque, p)
	c.elementais._cd = 1e6
	var agora := 0.0
	for t in tempos:
		await espera(float(t) - agora)
		agora = float(t)
		await foto("%s_%s_%s" % [quem, ataque, t])
	main.colossus = null
