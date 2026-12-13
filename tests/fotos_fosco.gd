## Fotos da arte fosca (arte_fosca.gd): cada bioma na câmera do jogo e um pouco mais aberta, e a vila.
## Mesma semente sempre, para comparar antes/depois. Precisa de tela ou xvfb:
## godot --path . --resolution 1600x900 res://tests/fotos_fosco.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"

const ORDEM := ["bosque", "campina", "pedreira", "salinas", "canion", "cinzas", "gelo", "charco"]


func _ready() -> void:
	seed(424242)
	super._ready()


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, main.relevo.altura(p) if main.relevo != null else 0.0, p.z)


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(1.0)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	p.visible = false
	await espera(1.0)
	# vila
	cam(Vector3(0, 0, 0) + main.CAMERA_OFFSET * 1.1 + Vector3(4, 0, 6), Vector3(4, 0.5, 6), 50.0)
	await espera(1.2)
	await foto("fosco_vila_jogo")
	cam(Vector3(30, 34, 30), Vector3(0, 0, 0), 50.0)
	await espera(1.2)
	await foto("fosco_vila_alto")
	var feitos := {}
	for r in main.regioes:
		var b := String(r["bioma"])
		if feitos.has(b) or not b in ORDEM:
			continue
		feitos[b] = true
		# um ponto a meio caminho entre o centro da região e a borda, longe do acampamento
		var dir: Vector3 = (r["centro"] as Vector3).normalized()
		var lado := Vector3(-dir.z, 0, dir.x)
		var alvo := _no_chao(r["centro"] + lado * 26.0)
		p.global_position = alvo + Vector3(0, 0.2, 0)
		await espera(1.5)
		cam(alvo + main.CAMERA_OFFSET * 1.15, alvo + Vector3(0, 0.6, 0), 50.0)
		await espera(1.2)
		await foto("fosco_%s_jogo" % b)
		# de perto e baixo: pé das rochas/árvores e acabamento
		cam(alvo + Vector3(-7, 3.2, 7), alvo + Vector3(0, 0.8, 0), 55.0)
		await espera(0.8)
		await foto("fosco_%s_perto" % b)
	get_tree().quit()
