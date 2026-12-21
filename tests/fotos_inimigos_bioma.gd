## Fotos dos comuns de cada bioma: a fila dos tipos novos ao lado de onde vêm, e cada um no seu
## bioma, na câmera do jogo. Precisa de tela ou xvfb:
## godot --path . res://tests/fotos_inimigos_bioma.tscn -- <pasta de saída>
extends Node

const Modelos = preload("res://scripts/modelos.gd")

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _limpar_inimigos() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()
		e.queue_free()


func _parar(e) -> void:
	e.speed = 0.0
	e.retarget_cd = 999.0
	e.target = null
	e.attack_cd = 999.0
	e.set_physics_process(false)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	await _esperar(0.5)
	main.menu.close()
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _esperar(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = true
	main.teste_dev.imortal = true
	main.player.set_physics_process(false)
	main.hud.show_message("", 0.01)
	_limpar_inimigos()
	await _filas()
	await _nos_biomas()
	print("FOTOS INIMIGOS BIOMA OK")
	get_tree().quit()


func _fila(kinds: Array, onde: Vector3, passo: float, nome: String, longe: float, alt: float) -> void:
	_limpar_inimigos()
	for i in kinds.size():
		var p: Vector3 = onde + Vector3((i - (kinds.size() - 1) / 2.0) * passo, 0, -6.0)
		p.y = onde.y + 0.2
		var e = main._make_enemy(kinds[i], p)
		e.is_guard = true
		_parar(e)
		e.global_position = p
		e.visual.rotation.y = PI * 0.8 if i % 2 == 0 else PI * 1.2
		Modelos.tocar_monstro(e.modelo, "andar")
	main.player.global_position = onde + Vector3(0, 1, 40)
	main.camera_foto = true
	main.camera.global_position = onde + Vector3(0, alt, longe - 6.0)
	main.camera.look_at(onde + Vector3(0, 0.9, -6.0))
	await _esperar(1.0)
	await _foto(nome)


func _filas() -> void:
	main.env.fog_enabled = false
	var onde: Vector3 = main.exploracao.terras["sino"].get("arena", Vector3(-30, 0, -60)) + Vector3(0, 0, 8.0)
	main.player.global_position = onde + Vector3(0, 1, 0)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 25, 0)
	sol.light_energy = 1.1
	main.add_child(sol)
	await _esperar(2.0)
	await _fila(["besourinho", "bruto_pedra", "armadura_oca", "escorinha"], onde, 3.2, "novos_1", 10.0, 3.4)
	await _fila(["ferrao_sal", "rastejante_geada", "cuspidor_geada", "sapinho"], onde, 2.8, "novos_2", 9.0, 3.0)
	# de onde vêm: original e variante lado a lado
	await _fila(["rastejante", "rastejante_geada", "cuspidor", "cuspidor_geada", "bruto", "bruto_pedra"], onde, 2.6, "origem_variante", 11.0, 3.4)
	_limpar_inimigos()
	sol.queue_free()
	main.env.fog_enabled = true


## Os guardas de cada região, perto do centro dela, na câmera alta do jogo.
func _nos_biomas() -> void:
	for i in main.regioes.size():
		var r: Dictionary = main.regioes[i]
		if not r.has("guardas") or not r.has("centro"):
			continue
		_limpar_inimigos()
		var c: Vector3 = r["centro"] + Vector3(6.0, 0, 6.0)
		c.y = main.altura(c)
		main.player.global_position = c + Vector3(0, 0.3, 3.5)
		main.player.visual.rotation.y = 0.0
		var lista: Array = r["guardas"]
		for j in lista.size():
			var a := TAU * j / lista.size()
			var p := c + Vector3(cos(a) * 3.0, 0, sin(a) * 1.6 - 0.5)
			p.y = main.altura(p) + 0.2
			var e = main._make_enemy(lista[j], p)
			e.is_guard = true
			_parar(e)
			e.global_position = p
			e.visual.rotation.y = Util_yaw(main.player.global_position - p)
			Modelos.tocar_monstro(e.modelo, "andar")
		main.camera_foto = true
		main.camera.global_position = c + Vector3(0, 6.0, 8.0)
		main.camera.look_at(c + Vector3(0, 0.8, 0.5))
		await _esperar(1.2)
		await _foto("bioma_%d_%s" % [i, String(r.get("bioma", "x"))])
	_limpar_inimigos()


static func Util_yaw(d: Vector3) -> float:
	return atan2(-d.x, -d.z)
