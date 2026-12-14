## Fotos dos acampamentos nos três tamanhos (pequeno, médio e grande), com os guardas e o elite,
## e a contagem de guardas de cada um no console. Semente fixa, para comparar antes e depois.
## godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/fotos_acampamentos.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	seed(424242)
	super._ready()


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
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	var total := 0
	var por_tam := {"pequeno": [], "medio": [], "grande": []}
	for id in main.exploracao.terras:
		var d: Dictionary = main.exploracao.terras[id]
		for ci in d["acampamentos"].size():
			var c: Dictionary = d["acampamentos"][ci]
			var chave := "%s:%d" % [id, ci]
			var n := 0
			var elites := 0
			for g in main.guards:
				if g["area"] is String and g["area"] == chave and is_instance_valid(g["no"]):
					n += 1
					if g["tipo"] == "bruto_elite":
						elites += 1
			total += n
			print("acampamento %s %s %s: %d guardas (%d elite)" % [chave, c["tamanho"], c["tipo"], n, elites])
			por_tam[c["tamanho"]].append(c)
	print("guardas em acampamentos: ", total)
	var dist := {"pequeno": 15.0, "medio": 19.0, "grande": 25.0}
	for tam in ["pequeno", "medio", "grande"]:
		var lista: Array = por_tam[tam]
		for k in mini(2, lista.size()):
			var c: Dictionary = lista[k]
			var pos: Vector3 = c["pos"]
			pos.y = main.altura(pos)
			var r: float = dist[tam]
			var de := pos + Vector3(r * 0.7, r * 0.75, r * 0.7)
			de.y = maxf(de.y, main.altura(de) + 8.0)
			main.player.global_position = pos + Vector3(40, 0, 40)
			main.player.global_position.y = main.altura(main.player.global_position) + 0.3
			cam(de, pos + Vector3(0, 1.0, 0), 55.0)
			await espera(2.0)
			cam(de, pos + Vector3(0, 1.0, 0), 55.0)
			await foto("acampamento_%s_%d_%s" % [tam, k + 1, c["tipo"]])
	get_tree().quit()
