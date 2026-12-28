## Fotos da bolsa da montaria e do peso: estábulo, bicho selvagem, inventário, Baú da Vila e HUD com a mochila pesada.
## godot --path . --fixed-fps 60 --resolution 1600x900 res://tests/fotos_montaria_bolsa.tscn -- <pasta>
## IDIOMA=en
extends "res://tests/fotos_terras.gd"


func _run() -> void:
	var p = main.player
	if OS.has_environment("IDIOMA"):
		load("res://scripts/idioma.gd").aplicar(OS.get_environment("IDIOMA"))
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(4.0)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.montarias.livres[1] = ["brasalisco", "corcel", "tartaruga"]
	Save.account["montarias"] = ["brasalisco", "corcel", "tartaruga", "draco"]
	main.montarias.trocar(p, "corcel")
	for k in [["madeira", 60], ["pedra", 60], ["sal", 25], ["la", 12], ["couro", 8]]:
		Game.coletar(p, k[0], k[1])
	var a: Dictionary = Game.alforje(p)
	a["ferro"] = 22
	a["obsidiana"] = 9
	Game.stock_changed.emit()
	await espera(2.0)
	await foto("01_hud_pesado")
	main.abrir_inventario()
	await espera(1.0)
	await foto("02_inventario")
	main.fechar_telas()
	p.global_position = main.bau_vila.global_position + Vector3(0, 0.4, 1.8)
	await espera(0.4)
	main.abrir_bau_vila(p)
	await espera(1.0)
	await foto("03_bau_da_vila")
	main.fechar_telas()
	await espera(0.3)
	main.montarias.abrir_estabulo(p)
	await espera(0.6)
	await foto("04_estabulo")
	main.menu.close()
	Save.account["montarias"] = ["brasalisco"]
	main.montarias.interagir(p, main.montarias.lista().filter(func(b): return b.especie == "corcel" and b.selvagem())[0])
	await espera(0.6)
	await foto("05_corcel_selvagem")
	main.menu.close()
	main.montarias.livres.clear()
	main.montarias._cuidar(0.0)
	main.abrir_inventario()
	await espera(1.0)
	await foto("06_inventario_nivel_baixo")
	main.fechar_telas()
	get_tree().quit()
