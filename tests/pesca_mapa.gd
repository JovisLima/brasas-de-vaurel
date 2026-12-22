## Pesca nos cinco pontos do mapa de verdade: a boia tem de pousar na água e ficar lá. Sem tela só confere;
## com tela (ou xvfb) e uma pasta, também tira fotos do arremesso, da espera e do peixe.
## Uso: godot [--headless] --path . res://tests/pesca_mapa.tscn [-- <pasta>]
extends Node

const Util = preload("res://scripts/util.gd")

var main
var pasta := ""
var falhas := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _check(ok: bool, o_que: String) -> void:
	print("  ok   " if ok else "  FALHA ", o_que)
	if not ok:
		falhas += 1


func _foto(nome: String) -> void:
	if pasta == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.92)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	await _esperar(0.3)
	main.menu.close()
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _esperar(0.3)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.hud.show_message("", 0.01)
	var p = main.player
	var pes = main.pesca
	for i in pes.pontos.size():
		for e in get_tree().get_nodes_in_group("enemies"):
			e._remove()
			e.queue_free()
		p.global_position = pes.pontos[i].global_position + Vector3(0, 0.5, 0)
		await _esperar(0.6)
		p._interagir()
		await _esperar(0.7)
		await _foto("ponto%d_1_arremesso" % i)
		await _esperar(0.7)
		var lago: Array = main.lagos[pes.pontos[i].get_meta("lago")]
		var b: Vector3 = pes.boia.global_position if pes.boia != null else Vector3.INF
		_check(pes.estado == "esperando" and Util.flat_dist(b, p.corpo.acao_ponto) < 0.3, "ponto %d: a boia pousa onde foi mirada (estado '%s', gesto '%s', anda %.2f, vel %s)" % [i, pes.estado, p.corpo.acao, pes._anda, p.velocity])
		_check(Util.flat_dist(b, lago[0]) < float(lago[1]) * 0.8 and main.altura(b) < b.y, "ponto %d: a boia está na água" % i)
		await _foto("ponto%d_2_espera" % i)
		pes._t = 0.01
		await _esperar(0.3)
		_check(pes.estado == "fisgou", "ponto %d: fisgou" % i)
		p._interagir()
		await _esperar(0.9)
		await _foto("ponto%d_3_peixe" % i)
		await _esperar(1.0)
		_check(p.corpo.acao == "" and p.weapon.visible, "ponto %d: a arma volta para a mão" % i)
	print("PESCA MAPA %s" % ("OK" if falhas == 0 else "FALHOU"))
	get_tree().quit(1 if falhas > 0 else 0)
