## Fotos das melhorias de 22/12: capim e flores, beira das estradas, loja com prévia 3D, costas da Bia e do
## Tobias. Precisa de tela ou xvfb:
## godot --path . --rendering-driver vulkan res://tests/fotos_sete.tscn -- <pasta de saída> [filtro]
## `filtro`: campo, estrada, loja, npc (separados por vírgula; sem ele, tudo). Usa salvamentos próprios.
extends Node

const Previa3D = preload("res://scripts/previa_3d.gd")

var main
var pasta := "user://"
var filtro: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	Save.account["lascas"] = 150
	Save.account["compras"] = ["capa_vinho", "pintura_cobre"]
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	if args.size() > 1:
		filtro = args[1].split(",", false)
	if quer("npc"):
		await _npcs()
	if quer("campo") or quer("estrada") or quer("loja"):
		main = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		await _mundo()
	get_tree().quit()


func quer(x: String) -> bool:
	return filtro.is_empty() or x in filtro


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.9)
	print("foto: ", nome)


func _npcs() -> void:
	var previa := Previa3D.new()
	previa.size = get_viewport().get_visible_rect().size
	add_child(previa)
	for kind in ["bia", "tobias"]:
		previa.mostrar_npc(kind)
		previa.giro = 0.0
		previa.pivo.rotation.y += PI
		previa.camera.position = Vector3(0, 1.1 if kind == "bia" else 3.2, 4.2)
		previa.camera.look_at(Vector3(0, 0.9 if kind == "bia" else 3.0, 0))
		await espera(0.5)
		await foto("npc_" + kind)
	previa.queue_free()


func _mundo() -> void:
	await espera(1.0)
	if quer("loja"):
		main.tela_principal.esconder()
		for aba in ["capa", "pintura"]:
			main.loja.abrir(Callable(), aba)
			await espera(0.6)
			await foto("loja_" + aba)
			main.menu.list.get_child(5).mouse_entered.emit()
			await espera(0.6)
			await foto("loja_%s_outra" % aba)
			main.menu.close()
	if not quer("campo") and not quer("estrada"):
		return
	main.menu.close()
	main.tela_principal.esconder()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 9999.0
	main.player.set_physics_process(false)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	for b in ["campina", "bosque"]:
		for t in main.relevo._trilhas:
			var r: Array = main.relevo.ponto_trilha(t, float(t["comp"]) * 0.5)
			var p: Vector3 = r[0]
			var pl = main.plateau_at(p)
			if t.get("ramal", false) or pl == null or String(pl["bioma"]) != b:
				continue
			if quer("estrada"):
				await _ir(p + Vector3(1.5, 0, 1.5))
				await foto("estrada_" + b)
			if quer("campo"):
				await _ir(_campo(b))
				await foto("campo_" + b)
				main.camera_foto = true
				var q: Vector3 = main.player.global_position
				main.camera.global_position = q + Vector3(3.0, 2.2, 5.0)
				main.camera.look_at(q + Vector3(-1.0, 0.2, -2.0))
				await espera(0.3)
				await foto("perto_" + b)
				main.camera_foto = false
			break


## Um ponto plano no meio de uma moita do bioma, fora da estrada.
func _campo(b: String) -> Vector3:
	var melhor := Vector3.ZERO
	var nota := -9.0
	for k in 4000:
		var a := randf() * TAU
		var q := Vector3(cos(a), 0, sin(a)) * randf_range(45.0, 230.0)
		var pl = main.plateau_at(q)
		if pl == null or String(pl["bioma"]) != b or not main._livre(q, 6.0) or main.em_lago(q, 6.0) or main.relevo.no_mar(q, 8.0):
			continue
		var n: float = main._moita(q) - main.relevo.inclinacao(q) * 3.0 - (1.0 if main.dist_trilha(q) < 7.0 else 0.0)
		if n > nota:
			nota = n
			melhor = q
	return melhor


func _ir(p: Vector3) -> void:
	p.y = main.altura(p) + 0.1
	main.player.global_position = p
	main.player.velocity = Vector3.ZERO
	main.hud.show_message("", 0.01)
	await espera(2.0)
