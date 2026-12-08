## Prints do lote 6 do Tripo no jogo: árvores, pedras e cristais de cada terra, Fenda e drops.
## Uso (precisa de tela ou xvfb): godot --path . res://tests/fotos_lote6.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_lote6_temporada.json"
	Save.account_path = "user://fotos_lote6_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func foto(nome: String) -> void:
	main.hud.show_message("", 0.01)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func ir(pos: Vector3, s: float = 3.0) -> void:
	pos.y = main.altura(pos) + 1.0
	main.player.global_position = pos
	main.player.velocity = Vector3.ZERO
	main.camera.global_position = main.player.global_position + main.CAMERA_OFFSET
	await espera(s)


## Perto do centro da terra, num lugar com recursos (árvores e pedras colhíveis) por perto.
func lugar(bioma: String) -> Vector3:
	var centro := Vector3.ZERO
	for r in main.regioes:
		if String(r.get("bioma", "")) == bioma:
			centro = r["centro"]
	var melhor := centro
	var mais := -1
	for n in get_tree().get_nodes_in_group("recursos"):
		if n.bioma != bioma or Util2.flat(n.global_position, centro) > 60.0:
			continue
		var k := 0
		for m in get_tree().get_nodes_in_group("recursos"):
			if Util2.flat(m.global_position, n.global_position) < 14.0:
				k += 1
		if k > mais:
			mais = k
			melhor = n.global_position + Vector3(0, 0, 4)
	return melhor


class Util2:
	static func flat(a: Vector3, b: Vector3) -> float:
		return Vector2(a.x - b.x, a.z - b.z).length()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	DirAccess.make_dir_recursive_absolute(pasta)
	await espera(3.0)
	main.menu.close()
	if main.tela_principal:
		main.tela_principal.esconder()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 9999.0
	main.player.set_physics_process(false)
	await ir(Vector3(8, 0, 14))
	await foto("01_vila")
	# materiais caídos no chão
	var pos: Vector3 = main.player.global_position + Vector3(3.5, 0, -4.5)
	for t in ["pedra", "gelo", "brasa", "sal", "ferro", "cristal_eco"]:
		main.drops.largar(t, 3, pos)
		pos += Vector3(-1.3, 0, 0)
	await espera(1.5)
	await foto("00_drops")
	for d in get_tree().get_nodes_in_group("drops"):
		d.queue_free()
	var i := 2
	for b in ["bosque", "campina", "canion", "pedreira", "salinas", "charco", "cinzas", "gelo"]:
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		await ir(lugar(b), 4.0)
		await foto("%02d_%s" % [i, b])
		i += 1
	# a Fenda
	main.masmorra.abrir()
	main.masmorra.entrar(main.player)
	await espera(1.0)
	main.camera.global_position = main.player.global_position + main.CAMERA_OFFSET
	await espera(3.0)
	await foto("%02d_fenda" % i)
	get_tree().quit()
