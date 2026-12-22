## Prints das pedras: o jogador encostado nelas, o trajeto dos colossos e a troca de detalhe dos paredões.
## Uso (precisa de tela ou xvfb): godot --path . res://tests/fotos_pedras.tscn -- <pasta>
extends "res://tests/fotos_rochas.gd"

const PedrasScript = preload("res://scripts/pedras.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	pasta = args[args.size() - 1] if args.size() > 0 else pasta
	DirAccess.make_dir_recursive_absolute(pasta)
	await espera(1.5)
	main.menu.close()
	if main.tela_principal:
		main.tela_principal.esconder()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.3)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 9999.0
	main.camera_foto = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	# trajeto dos colossos, nos mesmos pontos em que havia pedra saindo do chão (semente 424242 do teste)
	var retas: Array = PedrasScript.rotas(main)
	for i in [2, 8, 14]:
		var a: Vector2 = retas[i][0]
		var b: Vector2 = retas[i][1]
		var p := Vector3(a.lerp(b, 0.6).x, 0, a.lerp(b, 0.6).y)
		var f := Vector3(b.x - a.x, 0, b.y - a.y).normalized()
		p.y = main.altura(p)
		await olhar(p, p - f * 14.0 + Vector3(0, 12.0, 0), p + f * 8.0)
		await foto("trajeto_%d" % i)
	# empurra o jogador contra três pedras do cenário e fotografa onde ele para
	var feitas := 0
	for c in PedrasScript.copias(main):
		if feitas >= 3 or not String(c["modelo"]).contains(["kit_canion_a", "kit_lava_escura", "pen_ruina#0"][feitas]):
			continue
		var caixa: AABB = c["t"] * (c["malha"] as Mesh).get_aabb()
		var m := caixa.get_center()
		var de := m + Vector3(0, 0, caixa.size.z * 0.5 + 2.0)
		if not PedrasScript.segura(main, c) or absf(main.altura(de) - main.altura(m)) > 0.4:
			continue
		var pl = main.player
		pl.set_physics_process(false)
		pl.global_position = Vector3(de.x, main.altura(de) + 0.3, de.z)
		for k in 90:
			await get_tree().physics_frame
			pl.velocity = Vector3(0, -3.0, -4.0)
			pl.move_and_slide()
		main.camera.global_position = pl.global_position + Vector3(5.0, 3.5, 4.0)
		main.camera.look_at(pl.global_position + Vector3(0, 0.8, -0.5))
		print("%s: parou a %.2f m do meio" % [c["modelo"], Util_dist(pl.global_position, m)])
		await espera(0.5)
		await foto("encostado_%d" % feitas)
		feitas += 1
	get_tree().quit()


func Util_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
