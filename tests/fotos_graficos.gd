## Fotos dos ajustes gráficos de 14/12: encostas ao lado das pontes da vila, arco da ponte principal com
## o personagem, moradores, acampamento das Cinzas, tendas, árvores/arbustos/grama de perto, estrada fora
## da vila e o personagem à noite (sombra da lua). Precisa de tela ou xvfb:
## godot --path . --resolution 1600x900 res://tests/fotos_graficos.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"


const _AF = preload("res://scripts/arte_fosca.gd")


func _ready() -> void:
	seed(424242)
	super._ready()


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, main.altura(p), p.z)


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
	await espera(1.5)
	var va = main.vila_arte
	# PARTE=2 pula direto para os acampamentos e a noite
	var so_fim := OS.get_environment("PARTE") == "2"
	var d: Vector3 = va.dir_principal()
	var lado := Vector3(-d.z, 0, d.x)
	# 1) encostas dos dois lados das pontes da vila
	for i in (0 if so_fim else 2):
		var dd: Vector3 = d.rotated(Vector3.UP, PI / 2.0 * i)
		var ll := Vector3(-dd.z, 0, dd.x)
		var meio: Vector3 = dd * 46.0
		meio.y = main.altura(Vector3.ZERO)
		cam(meio + ll * 26.0 + dd * 4.0 + Vector3(0, 6.0, 0), meio + Vector3(0, -8.0, 0), 55.0)
		await espera(1.2)
		await foto("01_encosta_ponte_%d" % i)
	# 2) arco da ponte principal com o personagem embaixo
	if OS.get_environment("PARTE") == "3":
		await _vitrine_arvores()
		await _noite()
		return
	if so_fim:
		await _fim()
		return
	var arco_em: float = (main.relevo.VILA_BORDA + va.ESTRADA_FIM) * 0.5
	var pa: Vector3 = d * (arco_em - 2.0)
	pa.y = main.altura(Vector3.ZERO) + 0.3
	p.global_position = pa
	p.rotation.y = atan2(d.x, d.z)
	await espera(1.5)
	cam(pa + lado * 9.0 - d * 6.0 + Vector3(0, 3.0, 0), pa + d * 2.0 + Vector3(0, 2.0, 0), 50.0)
	await espera(0.8)
	await foto("02_arco_ponte")
	cam(pa + main.CAMERA_OFFSET, pa + Vector3(0, 0.8, 0), 50.0)
	await espera(0.6)
	await foto("02_arco_ponte_camera_jogo")
	# 3) moradores de perto (meio-dia: todos fora de casa)
	p.global_position = Vector3(0, main.altura(Vector3.ZERO) + 0.3, 30)
	var k := 0
	if main.moradores != null:
		for g in main.moradores.gente:
			var no: Node3D = g["no"]
			if not is_instance_valid(no):
				continue
			no.visible = true
			k += 1
			olhar(no, 3.6, 1.0, 0.95, 0.15)
			await espera(0.7)
			await foto("03_morador_%d_%s" % [k, String(g["nome"]).to_lower().replace(" ", "_")])
	# 4) estrada fora da vila e grama
	var fora: Vector3 = d * 95.0
	fora = _no_chao(fora)
	p.global_position = fora + Vector3(0, 0.3, 0)
	await espera(1.5)
	cam(fora + main.CAMERA_OFFSET, fora + Vector3(0, 0.6, 0), 50.0)
	await espera(1.0)
	await foto("04_estrada_fora_da_vila")
	# 5) árvores, arbustos e grama por região (câmera do jogo e de lado)
	var feitos := {}
	for r in main.regioes:
		var b := String(r["bioma"])
		if feitos.has(b) or not (b in ["bosque", "campina", "charco", "pedreira"]):
			continue
		feitos[b] = true
		var alvo := _no_chao(r["centro"]) + Vector3(18, 0, 6)
		alvo = _no_chao(alvo)
		p.global_position = alvo + Vector3(0, 0.3, 0)
		await espera(1.5)
		cam(alvo + main.CAMERA_OFFSET * 1.3, alvo + Vector3(0, 0.6, 0), 50.0)
		await espera(1.0)
		await foto("05_vegetacao_%s_cima" % b)
		cam(alvo + Vector3(9.0, 3.0, 9.0), alvo + Vector3(-8.0, 3.0, -8.0), 60.0)
		await espera(0.8)
		await foto("05_vegetacao_%s_lado" % b)
	await _fim()


func _fim() -> void:
	var p = main.player
	# 6) acampamento das Cinzas e tendas de outros acampamentos
	if main.exploracao != null:
		var ex = main.exploracao
		for id in ex.terras:
			var n_t := 0
			for ac in ex.terras[id].get("acampamentos", []):
				var tipo := String(ac.get("tipo", ""))
				var cinzas: bool = id == "cinzas" and tipo in ["forte", "saqueadores"]
				if not cinzas and tipo != "saqueadores":
					continue
				if n_t >= 1:
					break
				n_t += 1
				var c := _no_chao(ac["pos"])
				p.global_position = c + Vector3(3, 0.3, 3)
				await espera(1.5)
				if cinzas:
					cam(c + Vector3(26.0, 20.0, 30.0), c + Vector3(0, 0.5, 0), 50.0)
					await espera(1.0)
					await foto("06_acampamento_cinzas_%s" % String(ac["tamanho"]))
					cam(c + main.CAMERA_OFFSET * 1.2, c + Vector3(0, 0.5, 0), 50.0)
					await espera(0.8)
					await foto("06_acampamento_cinzas_camera_jogo")
				else:
					cam(c + Vector3(10.0, 7.0, 12.0), c + Vector3(0, 0.8, 0), 50.0)
					await espera(1.0)
					await foto("07_tendas_%s" % id)
	await _noite()


# árvores enviadas pelo usuário (refeitas), lado a lado num chão plano perto da vila
func _vitrine_arvores() -> void:
	var p = main.player
	var base := _no_chao(Vector3(0, 0, 40))
	var nomes := ["nat_arvore1", "nat_arvore2", "nat_arvore6", "nat_arvore7", "nat_arvore4", "nat_arvore5"]
	var i := 0
	for n in nomes:
		var cena: PackedScene = load("res://assets/modelos/tripo/%s.glb" % n)
		var no: Node3D = cena.instantiate()
		main.add_child(no)
		var pos := _no_chao(base + Vector3(-17.5 + i * 7.0, 0, 0))
		no.global_position = pos
		no.scale = Vector3.ONE * 6.0
		for m in no.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				var mf := _AF.material_enfeite(mi.mesh.surface_get_material(s), "tripo/" + n)
				_AF.vegetacao(mf, "tripo/" + n, mi.mesh.get_aabb())
				mi.set_surface_override_material(s, mf)
		i += 1
	p.global_position = base + Vector3(0, 0.3, 7)
	await espera(1.5)
	cam(base + Vector3(0, 7.0, 34.0), base + Vector3(0, 4.0, 0), 55.0)
	await espera(1.0)
	await foto("09_arvores_refeitas_lado")
	cam(base + main.CAMERA_OFFSET * 1.4, base + Vector3(0, 1.0, 0), 50.0)
	await espera(0.8)
	await foto("09_arvores_refeitas_camera_jogo")


func _noite() -> void:
	var p = main.player
	# 7) noite: personagem com a sombra da lua
	main.is_night = true
	var pn := Vector3(6, main.altura(Vector3(6, 0, 30)), 30)
	p.global_position = pn + Vector3(0, 0.3, 0)
	await espera(6.0)
	cam(pn + Vector3(4.0, 3.5, 5.0), pn + Vector3(0, 0.8, 0), 50.0)
	await espera(0.8)
	await foto("08_noite_personagem_perto")
	cam(pn + main.CAMERA_OFFSET, pn + Vector3(0, 0.8, 0), 50.0)
	await espera(0.8)
	await foto("08_noite_camera_jogo")
	get_tree().quit()
