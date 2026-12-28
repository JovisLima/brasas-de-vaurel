## Fotos do perigo das terras: o mapa com as caveiras, veteranos com a aura de cada terra e o golpe de cada uma na hora do
## aviso e na hora em que bate. Precisa de tela ou xvfb, com Forward+ (uns 11 GB de memória: nada pesado ao lado):
## xvfb-run -a godot --path . --rendering-driver vulkan --rendering-method forward_plus --fixed-fps 20 --resolution 1280x720 \
##   res://tests/fotos_perigo.tscn -- <pasta> [mapa] [barqueiro] [veteranos] [bioma...]
extends Node

const Perigo = preload("res://scripts/perigo.gd")

var main
var p
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(11)
	Save.season_path = "user://fotos_perigo_temporada.json"
	Save.account_path = "user://fotos_perigo_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, true, false).timeout


## Entre uma foto e outra o 3D fica desligado: no processador cada quadro custa quase um segundo.
func foto(nome: String) -> void:
	get_viewport().disable_3d = false
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	get_viewport().disable_3d = true
	print("foto: ", nome)


func limpar() -> void:
	main.guards.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()


func ir(bioma: String) -> Vector3:
	var c: Vector3 = main.regioes.filter(func(r): return r["bioma"] == bioma)[0]["centro"]
	for i in 200:
		var a := i * 2.39996
		var q: Vector3 = c + Vector3(cos(a), 0, sin(a)) * (6.0 + 0.5 * i)
		if not main.em_lago(q, 9.0) and not main.relevo.no_mar(q, 9.0) and main.relevo.inclinacao(q) < 0.12:
			c = q
			break
	p.global_position = Vector3(c.x, main.altura(c) + 0.3, c.z)
	p.velocity = Vector3.ZERO
	return p.global_position


func veterano(kind: String, onde: Vector3, bioma: String):
	var e = main._make_enemy(kind, onde, "" if kind in ["capitao", "ente_brasa", "ieti"] else String(Perigo.ELEMENTO[bioma]))
	e.is_guard = true
	e.home = onde
	Perigo.fortalecer(main, e, bioma)
	e.set_physics_process(false)
	e.visual.rotation.y = PI * 0.9
	return e


func _run() -> void:
	p = main.player
	var args := OS.get_cmdline_user_args()
	pasta = args[0]
	var quais := args.slice(1)
	Game.settings["tremor"] = false
	get_viewport().disable_3d = true
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	limpar()
	Game.settings["qualidade"] = "alta"
	load("res://scripts/qualidade.gd").aplicar(main)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED  # como na RX 580
	Save.account["aula_caveiras"] = true
	main.hud.show_message("", 0.01)
	if quais.is_empty() or quais.has("mapa"):
		ir("campina")
		await espera(1.5)
		main.hud.minimapa.mudar_vista(1)
		await espera(1.0)
		await foto("mapa_dia_1")
		main.day = 7
		await espera(0.5)
		await foto("mapa_dia_7")
		main.hud.minimapa.mudar_vista(0)
		main.day = 1
	if quais.is_empty() or quais.has("barqueiro"):
		main.travessia._falar(p, "charco")
		await espera(0.8)
		await foto("barqueiro")
		main.menu.close()
	main.day = 7
	for b in Perigo.ELEMENTO:
		if not quais.is_empty() and not quais.has(b):
			continue
		limpar()
		var c := ir(b)
		var tipos := {"campina": "espantalho", "bosque": "enfumado", "canion": "lagarto_gola", "charco": "peixe_homem", "salinas": "marujo_sal",
			"gelo": "fungo_gelo", "pedreira": "besouro_brasa", "cinzas": "enfumado"}
		var perto := 2.8 if Perigo.ELEMENTO[b] == "terra" else 5.0
		veterano(tipos[b], c + Vector3(-4.5, 0.2, -3.0), b)
		var cap = veterano("capitao", c + Vector3(perto * 0.6, 0.2, -perto * 0.8), b)
		await espera(2.0)
		main.hud.show_message("", 0.01)
		cap.gesto_da_terra(main.golpes_terra.usar(cap, p))
		await espera(0.65)
		await foto(b + "_aviso")
		await espera(0.5)
		await foto(b + "_golpe")
		await espera(2.0)
	print("FOTOS PERIGO OK")
	get_tree().quit()
