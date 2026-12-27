## Fotos do cartão de item ganho, na forja e no jogo. (O lobby: fotos_lobby.tscn.)
## godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/fotos_menus.tscn -- <pasta>
## (com --fixed-fps 5 os cartões de item não passam depressa demais numa máquina sem placa de vídeo)
## A tela de carregamento só aparece no jogo de verdade (scripts/carregando.gd): rode sem cena para vê-la.
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	Save.account["personagem"] = {"sexo": "f", "cabelo": "cabelo_11", "cor": "ruivo", "pele": "pele1"}
	Save.account["nome"] = "Aurora"
	super._ready()


## Espera quadros desenhados: sem placa de vídeo cada um leva segundos.
func quadros(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _run() -> void:
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.preparo = false
	main.hud.show_message("", 0.01)
	await espera(2.0)
	Game.add("madeira", 60)
	Game.add("pedra", 60)
	main._open_forge(main.player, "arma")
	await quadros(2)
	main.menu.close()
	main._craft(main.player, "arma", "machado_madeira")
	await espera(1.0)
	await quadros(2)
	await foto("menus_04_item_ganho_na_forja")
	main.menu.close()
	main.player.weapon_id = "racha_nevoa"
	main.player.armor_id = Game.ARMORS.keys()[-1]
	await espera(1.2)
	await quadros(2)
	await foto("menus_05_item_ganho_no_jogo")
	get_tree().quit(0)
