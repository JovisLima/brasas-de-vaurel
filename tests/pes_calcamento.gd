## Pés no calçamento e distância do rolamento. Mede quanto o desenho do piso (praça, ruas, pontes e estradas) fica
## acima do chão em que se pisa (a colisão é a do relevo): passou de FOLGA, os pés aparecem enterrados. Mede também
## se o relevo fura a pista e quantos metros o rolamento anda, parado e até frear.
## godot --headless --path . res://tests/pes_calcamento.tscn            (só as medidas; sai com 1 se algo falhar)
## godot --path . --rendering-driver opengl3 res://tests/pes_calcamento.tscn -- <pasta> <prefixo>   (com fotos)
extends Node

## O que cabe na sola da bota (média e 95% dos pontos).
const FOLGA := 0.035
const FOLGA_95 := 0.05
const PONTE_MIOLO := 1.3
const ROLA_MIN := 3.0
const ROLA_MAX := 5.0

var main
var falhas := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func confere(ok: bool, texto: String) -> void:
	print(("ok: " if ok else "FALHOU: ") + texto)
	if not ok:
		falhas += 1


## Pontos do piso de uma malha (no mundo): o meio de cada triângulo virado para cima e das arestas. Nas estradas, só o miolo
## da pista onde ela está inteira (as beiras e as pontas afundam de propósito); nas pontes, só o miolo plano (a beira desce para o desfiladeiro).
func _pontos(mi: MeshInstance3D, estrada: bool, ponte: bool) -> PackedVector3Array:
	var r := PackedVector3Array()
	var arr := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = mi.global_transform * (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var custom = arr[Mesh.ARRAY_CUSTOM0]
	var idx = arr[Mesh.ARRAY_INDEX]
	var total: int = idx.size() if idx != null else v.size()
	for i in range(0, total, 3):
		var t := [i, i + 1, i + 2]
		if idx != null:
			t = [idx[i], idx[i + 1], idx[i + 2]]
		var nrm := (v[t[2]] - v[t[0]]).cross(v[t[1]] - v[t[0]]).normalized()
		if absf(nrm.y) < 0.7:
			continue
		if estrada or ponte:
			var fora := false
			for k in t:
				if absf(uv[k].x) > (2.05 if estrada else PONTE_MIOLO) or (estrada and custom[k * 4 + 1] < 0.99):
					fora = true
			if fora:
				continue
		var meio: Vector3 = (v[t[0]] + v[t[1]] + v[t[2]]) / 3.0
		if normais[t[0]].y < 0.0:
			continue  # a tampa de baixo do disco e das faixas
		for c in [meio, (v[t[0]] + v[t[1]]) / 2.0, (v[t[1]] + v[t[2]]) / 2.0, (v[t[2]] + v[t[0]]) / 2.0]:
			r.append(c)
	return r


## Altura do desenho do piso acima do chão: menor, média, a que 95% não passam, maior e quanto o relevo fura.
func _medir(nome: String, malhas: Array) -> void:
	var ds := PackedFloat32Array()
	var soma := 0.0
	var furos := 0
	for mi in malhas:
		for c in _pontos(mi, nome == "estradas", nome == "pontes"):
			var d: float = c.y - main.relevo.altura_malha(c)
			ds.append(d)
			soma += d
			if d < 0.0:
				furos += 1
	confere(ds.size() > 0, "%s encontradas" % nome)
	if ds.is_empty():
		return
	ds.sort()
	var alto := ds[int(ds.size() * 0.95)]
	print("%s: piso acima do chão: menor %.3f, média %.3f, 95%% até %.3f, maior %.3f m; %.2f%% abaixo do relevo (%d pontos)" % [
		nome, ds[0], soma / ds.size(), alto, ds[-1], 100.0 * furos / ds.size(), ds.size()])
	confere(soma / ds.size() <= FOLGA and alto <= FOLGA_95, "%s: pés não enterram" % nome)
	confere(100.0 * furos / ds.size() < 1.0, "%s: o relevo não fura o piso" % nome)


## Rola pela ponte do portão principal (reta e sem nada no caminho).
func _rolar(p, nome: String, maximo: float) -> void:
	var dir: Vector3 = main.vila_arte.dir_principal()
	p.global_position = dir * (main.MURO_RAIO + 3.0) + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	await espera(1.0)
	p.dash_cd = 0.0
	var de: Vector3 = p.global_position
	p.rolar(dir)
	await espera(1.0)
	var d := Vector2(p.global_position.x - de.x, p.global_position.z - de.z).length()
	confere(d >= ROLA_MIN and d <= maximo, "%s anda %.2f m" % [nome, d])


func _foto(arq: String, pos: Vector3) -> void:
	var p = main.player
	p.global_position = pos + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	await espera(2.0)
	main.camera_foto = true
	main.camera.fov = 30.0
	# de perto, no ângulo da câmera do jogo e quase rente ao chão
	for v in [["jogo", Vector3(0, 4.6, 3.6)], ["rente", Vector3(1.2, 0.7, 3.4)]]:
		var alvo: Vector3 = p.global_position + Vector3(0, 0.5, 0)
		main.camera.global_position = alvo + v[1]
		main.camera.look_at(alvo)
		await espera(0.4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [arq, v[0]])
	main.camera_foto = false


func _na_trilha(t: Dictionary, u: float) -> Vector3:
	var q: Vector3 = main.relevo.ponto_trilha(t, float(t["comp"]) * u)[0]
	return Vector3(q.x, main.altura(q), q.z)


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.phase_left = 999.0
	for v in get_tree().get_nodes_in_group("enemies"):
		v.queue_free()
	var grupos := {"praca_e_ruas": [], "pontes": [], "estradas": []}
	for mi in main.vila_arte.find_children("*", "MeshInstance3D", false, false):
		var m = mi.material_override
		if m is ShaderMaterial and m.shader.resource_path.ends_with("estrada.gdshader"):
			grupos["pontes"].append(mi)
		elif m is ShaderMaterial and m.shader.resource_path.contains("cobble"):
			grupos["praca_e_ruas"].append(mi)
	for mi in main.find_child("Estradas", true, false).find_children("*", "MeshInstance3D", false, false):
		grupos["estradas"].append(mi)
	for g in grupos:
		_medir(g, grupos[g])
	await _rolar(p, "rolamento", ROLA_MAX)
	Game.unlocks["gancho"] = true
	await _rolar(p, "rolamento com o gancho", ROLA_MAX * 1.3)
	Game.unlocks.erase("gancho")
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		main.hud.visible = false
		var base := args[0].path_join(args[1] if args.size() > 1 else "pes")
		var t: Dictionary = main.relevo._trilhas[0]
		await _foto(base + "_praca", Vector3(1.0, 0, 8.3))
		main.camera_foto = true
		main.camera.fov = 50.0
		main.camera.global_position = Vector3(0, 34, 22)
		main.camera.look_at(Vector3(0, 0, 1))
		await espera(0.6)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(base + "_vila.png")
		await _foto(base + "_ponte", main.vila_arte.dir_principal() * 45.0)
		await _foto(base + "_estrada", _na_trilha(t, 0.25))
	print("falhas: ", falhas)
	get_tree().quit(1 if falhas > 0 else 0)
