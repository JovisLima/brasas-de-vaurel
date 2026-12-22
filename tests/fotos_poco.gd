## Fotos da vila ampliada, do poço e dos moradores apagando o fogo com baldes.
## Precisa de tela ou xvfb: godot --path . --resolution 1600x900 res://tests/fotos_poco.tscn -- <pasta>
## PARTE=alto,poco,balde,jogar escolhe as fotos; VIDEO=n grava n quadros seguidos do vaivém (com --fixed-fps 15).
extends "res://tests/fotos_clima.gd"


## Leva o dia adiante sem desenhar o 3D até alguém estar na fase pedida.
func _ate_fase(fase: String, t: float) -> Node3D:
	get_viewport().disable_3d = true
	var achou: Node3D = null
	for i in 900:
		await get_tree().process_frame
		main.phase_left = main.duracao_dia() * 0.7
		for g in main.moradores.gente:
			var b: Dictionary = g.get("brigada", {})
			if String(b.get("fase", "")) == fase and float(b.get("andou" if fase == "ao_fogo" else "t", 0.0)) >= t:
				achou = g["no"]
		if achou != null:
			break
	get_viewport().disable_3d = false
	return achou


func _lugares(_t: String) -> void:
	var p = main.player
	p.global_position = Vector3(3.5, 0.5, 8.0)
	var poco: Vector3 = main.vila_arte.poco.position
	if _quer("alto"):
		cam(Vector3(0, 52.0, 44.0), Vector3(0, 0, 2.0), 50.0)
		await quadros(4)
		await foto("1_vila_alto")
	if _quer("poco"):
		cam(poco + Vector3(-3.5, 4.2, -6.5), poco + Vector3(0, 0.9, 0), 50.0)
		await _ate_fase("encher", 0.9)
		await foto("2_poco_enchendo")
	if _quer("balde"):
		var n := await _ate_fase("ao_fogo", 3.0)
		if n != null:
			cam(n.global_position - n.global_transform.basis.z * 3.2 + n.global_transform.basis.x * 1.6 + Vector3(0, 1.9, 0), n.global_position + Vector3(0, 0.8, 0), 50.0)
			await foto("3_balde_cheio")
	if _quer("jogar"):
		var n := await _ate_fase("jogar", 0.55)
		if n != null:
			cam(n.global_position + n.global_transform.basis.x * 5.0 + n.global_transform.basis.z * 2.0 + Vector3(0, 3.0, 0), n.global_position - n.global_transform.basis.z * 1.2 + Vector3(0, 1.2, 0), 50.0)
			await quadros(3)
			await foto("4_jogando_agua")
	if OS.has_environment("VIDEO"):
		cam(Vector3(-2.0, 13.0, 27.0), Vector3(0, 0.5, 12.0), 50.0)
		await _filmar("vila")
