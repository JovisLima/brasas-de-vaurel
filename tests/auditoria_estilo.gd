## Auditoria do estilo pictórico: inventário de tudo que está visível no mundo (de onde vem a malha e o
## material) + fotos dos lugares que mais aparecem. Precisa de tela ou xvfb:
## godot --path . --resolution 1600x900 res://tests/auditoria_estilo.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"

var linhas := {}


func _ready() -> void:
	seed(424242)
	super._ready()


func _origem(gi: GeometryInstance3D) -> Array:
	var malha: Mesh = null
	if gi is MeshInstance3D:
		malha = (gi as MeshInstance3D).mesh
	elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
		malha = (gi as MultiMeshInstance3D).multimesh.mesh
	elif gi is GPUParticles3D:
		malha = (gi as GPUParticles3D).draw_pass_1
	elif gi is CPUParticles3D:
		malha = (gi as CPUParticles3D).mesh
	if gi is Label3D:
		return ["texto_3d", "Label3D"]
	if gi is Sprite3D:
		return ["sprite", str((gi as Sprite3D).texture.resource_path if (gi as Sprite3D).texture else "")]
	if malha == null:
		return ["outro", gi.get_class()]
	var p := malha.resource_path
	var tex := ""
	var mat: Material = gi.material_override
	if mat == null and malha.get_surface_count() > 0:
		mat = malha.surface_get_material(0)
		if gi is MeshInstance3D and (gi as MeshInstance3D).get_surface_override_material(0) != null:
			mat = (gi as MeshInstance3D).get_surface_override_material(0)
	if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
		tex = (mat as StandardMaterial3D).albedo_texture.resource_path
	elif mat is ShaderMaterial:
		for u in ["albedo_tex", "textura", "albedo_texture", "tex"]:
			var t = (mat as ShaderMaterial).get_shader_parameter(u)
			if t is Texture2D:
				tex = (t as Texture2D).resource_path
				break
		if tex == "":
			tex = "shader:" + str((mat as ShaderMaterial).shader.resource_path if (mat as ShaderMaterial).shader else "")
	var fonte := p + " " + tex
	var cat := "procedural"
	if fonte.contains("/tripo/"):
		cat = "tripo"
	elif fonte.contains("/natureza/") or fonte.contains("/sobrevivencia/") or fonte.contains("/castelo/") or fonte.contains("/personagens/"):
		cat = "kenney"
	elif fonte.contains("/monstros/"):
		cat = "quaternius"
	elif malha is PrimitiveMesh:
		cat = "primitiva_textura" if tex != "" and not tex.begins_with("shader:") else ("primitiva_shader" if tex.begins_with("shader:") else "primitiva_cor_lisa")
	elif p.ends_with(".glb") or p.contains(".glb::") or p.contains(".fbx"):
		cat = "glb_outro"
	var emissao := ""
	if mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled:
		emissao = " emissao=%.1f" % (mat as StandardMaterial3D).emission_energy_multiplier
	var arq := p.get_file().split("::")[0] if p != "" else (tex.get_file() if tex != "" else malha.get_class())
	return [cat, arq + emissao]


func _dono(n: Node) -> String:
	var a := n
	while a != null:
		var s = a.get_script()
		if s != null and a != main:
			return (s as Script).resource_path.get_file()
		if a == main:
			return "main.gd"
		a = a.get_parent()
	return "?"


func inventario(rotulo: String) -> void:
	var tab := {}
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var o := _origem(gi)
		var chave := "%s | %s | %s" % [o[0], _dono(gi), o[1]]
		tab[chave] = int(tab.get(chave, 0)) + 1
	var f := FileAccess.open(pasta.path_join("inventario_%s.txt" % rotulo), FileAccess.WRITE)
	var chaves := tab.keys()
	chaves.sort()
	for c in chaves:
		f.store_line("%5d  %s" % [tab[c], c])
	f.close()
	print("inventario: ", rotulo, " ", chaves.size())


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
	await espera(1.0)
	var parte2 := OS.get_environment("PARTE2") == "1"
	if not parte2:
		inventario("mundo_dia")
	# câmera do jogo, com HUD
	await espera(1.5)
	if not parte2:
		await foto("01_vila_camera_jogo_hud")
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	# NPCs e estações de perto
	var vistos := 0
	for n in main.find_children("*", "Node3D", true, false):
		var s = n.get_script()
		if s == null:
			continue
		var arq: String = (s as Script).resource_path.get_file()
		if not parte2 and arq in ["npc.gd", "station.gd", "structure.gd"] and vistos < 14:
			vistos += 1
			olhar(n, 6.5, 2.6, 1.2)
			await espera(0.8)
			await foto("02_%02d_%s_%s" % [vistos, arq.get_basename(), String(n.name).to_lower()])
	# jogador de perto com arma
	main.camera_foto = true
	p.visible = true
	if main.teste_dev.has_method("_pegar_arma"):
		main.teste_dev._pegar_arma("lamina_sino")
	await espera(0.5)
	cam(p.global_position + Vector3(2.6, 1.8, 3.2), p.global_position + Vector3(0, 1.0, 0), 45.0)
	await espera(0.8)
	await foto("03_jogador_perto")
	# um acampamento por bioma
	var feitos := {}
	for r in main.regioes:
		var b := String(r["bioma"])
		if feitos.has(b):
			continue
		feitos[b] = true
		var alvo := _no_chao(r["centro"])
		p.global_position = alvo + Vector3(0, 0.3, 0)
		await espera(1.5)
		cam(alvo + main.CAMERA_OFFSET * 1.2, alvo + Vector3(0, 0.6, 0), 50.0)
		await espera(1.0)
		await foto("04_regiao_%s" % b)
	# acampamentos (estacas com crânio, ossos, totens e fogo) e ponto de pesca (trapiche)
	var n_acp := 0
	if main.exploracao != null:
		for id in main.exploracao.terras:
			for ac in main.exploracao.terras[id].get("acampamentos", []):
				if n_acp >= 4:
					break
				var pa := _no_chao(ac["pos"])
				p.global_position = pa + Vector3(14, 0.3, 0)
				await espera(1.5)
				cam(pa + Vector3(9.0, 7.0, 11.0), pa + Vector3(0, 0.8, 0), 50.0)
				await espera(1.0)
				n_acp += 1
				await foto("08_acampamento_%d_%s" % [n_acp, String(ac.get("tipo", ""))])
	if main.pesca != null and not main.pesca.pontos.is_empty():
		var pp: Node3D = main.pesca.pontos[0]
		p.global_position = pp.global_position + Vector3(3, 0.3, 3)
		await espera(1.5)
		olhar(pp, 5.0, 2.4, 0.6)
		await espera(0.8)
		await foto("09_ponto_de_pesca")
	# noite com monstros e colosso
	p.global_position = Vector3(0, main.relevo.altura(Vector3.ZERO) + 0.5, 6) if main.relevo != null else Vector3(0, 0.5, 6)
	main.teste_dev._chamar("carapacu")
	await espera(2.0)
	for i in 6:
		main._spawn_enemy(false)
	await espera(3.0)
	inventario("noite_monstros")
	if is_instance_valid(main.colossus):
		olhar(main.colossus, 16.0, 7.0, 3.0)
		await espera(1.0)
		await foto("05_colosso")
	var inis: Array = main.get_tree().get_nodes_in_group("enemies")
	if inis.size() > 0:
		var e: Node3D = inis[0]
		olhar(e, 6.0, 2.5, 1.0)
		await espera(0.8)
		await foto("06_inimigo")
	cam(Vector3(0, 0, 0) + main.CAMERA_OFFSET * 1.1, Vector3(0, 0.5, 0), 50.0)
	await espera(1.0)
	await foto("07_vila_noite")
	get_tree().quit()
