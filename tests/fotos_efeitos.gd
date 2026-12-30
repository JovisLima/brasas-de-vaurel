## Fotos dos efeitos das armas: passiva de cada arma e Especial/Suprema das lendárias. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_efeitos.tscn -- <pasta de saída> [prefixo] [filtro]
## `filtro` (opcional): ações ou arma_ação separadas por vírgula (ex.: "especial,suprema" ou "malho_lodo_especial").
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"
var prefixo := ""
var filtro: PackedStringArray = []

## [arma, ação, golpes ou espera antes da foto]
const CENAS := [
	["machado_madeira", "passiva", 2],
	["machado_pedra", "passiva", 8],
	["martelo_pedra", "passiva", 3],
	["lanca_sal", "passiva", 2],
	["racha_nevoa", "passiva", 8],
	["lanca_mare", "passiva", 2],
	["lamina_sino", "passiva", 10],
	["lamina_sino", "especial", 0.12],
	["lamina_sino", "suprema", 0.25],
	["tenaz_carapacu", "passiva", 2],
	["tenaz_carapacu", "especial", 0.35],
	["tenaz_carapacu", "suprema", 0.35],
	["malho_lodo", "passiva", 1],
	["malho_lodo", "especial", 0.2],
	["malho_lodo", "suprema", 0.25],
	["fuso_cinza", "passiva", 2],
	["fuso_cinza", "especial", 0.3],
	["fuso_cinza", "suprema", 0.3],
	["badalo_arauto", "passiva", 5],
	["badalo_arauto", "especial", 0.3],
	["badalo_arauto", "suprema", 0.2],
	["maca_fonte", "passiva", 4],
	["maca_fonte", "especial", 0.3],
	["maca_fonte", "suprema", 0.6],
]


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
	if args.size() > 2:
		filtro = args[2].split(",", false)
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(prefixo + nome + ".png"))
	print("foto: ", prefixo + nome)


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = true
	main.teste_dev.imortal = true
	main.hud.show_message("", 0.01)
	main.phase_left = 9999.0
	# campo aberto ao sul da vila (o mesmo das fotos de combate)
	var centro := Vector3(0, 0, 100)
	centro.y = main.altura(centro)
	p.global_position = centro + Vector3(0, 1, 0)
	p.velocity = Vector3.ZERO
	await espera(7.0)
	var es: Array = []
	for i in 5:
		var off := Vector3(-2.0 + i * 1.0, 0.3, -randf_range(1.6, 3.0))
		var e = main._make_enemy("enfumado", centro + off)
		e.set_physics_process(false)
		e.max_health = 1e7
		e.health = 1e7
		es.append(e)
	var n := 1
	for c in CENAS:
		var arma: String = c[0]
		var acao: String = c[1]
		if not filtro.is_empty() and not acao in filtro and not (arma + "_" + acao) in filtro:
			n += 1
			continue
		p.weapon_id = arma
		p.apply_loadout()
		p.global_position = Vector3(centro.x, p.global_position.y, centro.z)
		p.facing = Vector3(0, 0, -1)
		p.health = p.max_health * 0.6
		await espera(0.3)
		if acao == "passiva":
			for i in int(c[2]):
				p.attack_cd = 0.0
				p._attack()
				await espera(0.12 if i < int(c[2]) - 1 else 0.1)
		else:
			p.arma_cd = 0.0
			p.furia = Game.SUPREMA_GOLPES
			p.suprema_cd = 0.0
			p.usar_arma(acao == "suprema")
			await espera(float(c[2]))
		await foto("%02d_%s_%s" % [n, arma, acao])
		n += 1
		await espera(1.4)
	get_tree().quit(0)
