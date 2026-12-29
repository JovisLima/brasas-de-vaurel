## Fotos do mascote que cresce e da montaria dele: Silencinho pequeno, crescido e no tamanho máximo (de dia e de noite), a
## prova no menu do Sino-Brasa, o estábulo e o Silencinho grande com o dono na sela.
## godot --path . --fixed-fps 60 --resolution 1600x900 res://tests/fotos_crescer.tscn -- <pasta>
extends "res://tests/fotos_pets.gd"

const LUGAR := Vector3(0, 0, 60)
var de_perto := Camera3D.new()


## Câmera baixa, de lado, para ver o jogador e o bicho juntos.
func _perto(nome: String, lado: Vector3, foco_y := 1.2) -> void:
	var foco: Vector3 = main.player.global_position + Vector3(0, foco_y, 0)
	de_perto.global_position = foco + lado
	de_perto.look_at(foco)
	var antes := get_viewport().get_camera_3d()
	de_perto.current = true
	main.hud.visible = false
	await foto(nome)
	main.hud.visible = true
	antes.current = true


func _run() -> void:
	var p = main.player
	de_perto.fov = 42
	add_child(de_perto)
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(4.0)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.tempo.definir("")
	main.phase_left = 9999.0
	Save.account["mascotes"] = ["silencio"]
	Save.account["montarias"] = []
	Save.account["montaria"] = ""
	Save.account["essencias"] = {}
	p.global_position = Vector3(LUGAR.x, main.altura(LUGAR) + 0.2, LUGAR.z)
	for e in get_tree().get_nodes_in_group("enemies"):
		if Util.flat_dist(e.global_position, LUGAR) < 70.0:
			e.free()
	# os três tamanhos lado a lado, com o dono
	var trio: Array = []
	for f in 3:
		var n = main.mascotes._criar("silencio", f)
		var q: Vector3 = p.global_position + Vector3([1.3, 2.9, -2.0][f], 0, 0)
		n.global_position = Vector3(q.x, main.altura(q) + n.voa, q.z)
		trio.append(n)
	await espera(6.0)
	await _perto("1_tamanhos", Vector3(1.0, 0.7, -7.5))
	for n in trio:
		n.queue_free()
	Save.account["essencias"] = {"silencio": 6}
	main.mascotes.escolher("silencio")
	main.is_night = true
	main.phase_left = 80.0
	main.levas = []
	await espera(3.0)
	await foto("4_fase_2_noite")
	main.is_night = false
	main.phase_left = 9999.0
	Save.account["essencias"] = {"silencio": 10}
	main.dificuldade = "sino_rachado"
	main.day = main.FINAL_NIGHT
	main._open_bell()
	await espera(0.6)
	await foto("5_sino")
	main.menu.close()
	main.montarias.na_conta(p, "silencinho")
	main.montarias.trocar(p, "silencinho")
	main.montarias.livres[p.peer_id] = ["silencinho"]
	await espera(3.0)
	main.montarias.abrir_estabulo(p)
	await espera(0.6)
	await foto("7_estabulo")
	main.menu.close()
	main.montarias.montar(p)
	await espera(2.0)
	await _perto("8_montado", Vector3(5.0, 0.8, -5.5), 1.8)
	Input.action_press("move_down")
	await espera(1.6)
	await foto("9_voando")
	await _perto("10_voando_perto", Vector3(6.0, 1.0, 1.5), 1.8)
	Input.action_release("move_down")
	get_tree().quit()
