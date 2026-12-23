## Fotos do centro da vila (só o sino) e da Serraria e da Pedreira paradas e ativadas no lugar fixo delas.
## Precisa de tela ou xvfb: godot --path . --resolution 1600x900 res://tests/fotos_centro_vila.tscn -- <pasta>
## PARTE=alto,centro,setores,produtoras,jogo escolhe as fotos.
extends "res://tests/fotos_clima.gd"


func _lugares(_t: String) -> void:
	var p = main.player
	var fala = main.hud
	p.global_position = Vector3(0, 0.5, 7.5)
	if _quer("alto"):
		cam(Vector3(0, 52.0, 44.0), Vector3(0, 0, 2.0), 50.0)
		await quadros(4)
		await foto("1_vila_alto")
	if _quer("centro"):
		cam(Vector3(0, 21.0, 24.0), Vector3(0, 0, 0.5), 50.0)
		await quadros(4)
		await foto("2_centro")
	if _quer("setores"):
		for s in [["leste", Vector3(13.5, 0, 0)], ["oeste", Vector3(-13.5, 0, 0)], ["norte", Vector3(0.5, 0, -13.0)]]:
			cam(s[1] + Vector3(0, 10.0, 10.5), s[1], 50.0)
			await quadros(4)
			await foto("3_%s" % s[0])
	if _quer("produtoras"):
		main.bell.level = 3
		cam(Vector3(0, 10.5, 27.5), Vector3(0, 0, 15.5), 50.0)
		await quadros(4)
		await foto("4_paradas")
		Game.add("madeira", 200)
		Game.add("pedra", 200)
		main.ativar_produtora(p, "serraria")
		main.ativar_produtora(p, "pedreira")
		await espera(1.0)
		await foto("5_ativadas")
	fala.show_message("", 0.01)
