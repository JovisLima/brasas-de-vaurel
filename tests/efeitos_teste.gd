## Teste da faixa de buffs e debuffs do HUD: cada efeito aparece, some e mostra os detalhes. Com tela, também tira fotos.
## godot --headless --path . res://tests/efeitos_teste.tscn            ("EFEITOS OK")
## godot --path . --rendering-driver opengl3 res://tests/efeitos_teste.tscn -- <pasta das fotos>
extends Node

const Efeitos = preload("res://scripts/efeitos_ativos.gd")
const Tema = preload("res://scripts/tema.gd")

var main
var pasta := ""
var falhas: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://efeitos_temporada.json"
	Save.account_path = "user://efeitos_conta.json"
	Save.account["tutorial"] = true
	var P = load("res://scripts/progressao.gd")
	Save.account["classes"] = ["fundidor"]
	Save.account["oficio"] = "fundidor"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	P.definir("fundidor", P.xp_total(30), ["c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8", "c9", "c10", "o1", "o2", "o3"])
	main.progressao.carregar(main.player)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func check(cond: bool, oque: String) -> void:
	print("  ok   " if cond else "  FALHA ", oque)
	if not cond:
		falhas.append(oque)


func efeito(id: String) -> Dictionary:
	for e in Efeitos.lista(main, main.player):
		if Tema.tex(String(e["icone"])) == null:
			check(false, "ícone existe: " + String(e["icone"]))
		if e["id"] == id:
			return e
	return {}


func tem(id: String, bom: bool) -> void:
	var e := efeito(id)
	check(not e.is_empty() and e["bom"] == bom, "%s aparece como %s" % [id, "ajuda" if bom else "mal"])


func foto(nome: String) -> void:
	if pasta == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func ir(pos: Vector3) -> void:
	main.player.global_position = Vector3(pos.x, main.altura(pos) + 0.5, pos.z)
	main.player.velocity = Vector3.ZERO
	await espera(0.5)


func passar_mouse(i: int) -> void:
	var faixa = main.hud.faixa_efeitos
	var ev := InputEventMouseMotion.new()
	ev.position = faixa.get_global_transform_with_canvas() * faixa.lugar(i).get_center()
	ev.global_position = ev.position
	Input.warp_mouse(ev.position)
	get_viewport().push_input(ev, true)
	await espera(0.3)


func _run() -> void:
	var p = main.player
	await espera(1.0)
	main.hud.visible = true
	main._new_season()
	main.menu.close()
	await espera(0.5)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(4.0)
	main.hud.show_message("", 0.01)
	main.phase_left = 200.0
	main.evento = ""
	main.tempo.definir("")
	var faixa = main.hud.faixa_efeitos

	# longe do Sino, sem nada
	await ir(Vector3(0, 0, 18))
	check(efeito("coragem").is_empty() and efeito("sino").is_empty(), "sem efeito, sem ícone")
	# perto do Sino, de dia
	await ir(Vector3(4, 0, 4))
	tem("sino", true)
	await ir(Vector3(0, 0, 18))

	# ajudas com tempo
	p.oficio = "fundidor"
	p.efeito_q2()
	tem("pele", true)
	tem("coragem", true)
	check(efeito("protecao").is_empty(), "a Pele de Bigorna não aparece duas vezes")
	p.abates_seguidos = 3
	p.abates_left = 8.0
	check(efeito("furia").get("canto", "") == "x3" and "18%" in String(efeito("furia").get("desc", "")), "Fúria mostra x3 e +18%")
	p.revide_left = 3.0
	tem("revide", true)
	p.escudo_left = 6.0
	tem("escudo", true)
	p.comer("espeto", 90.0)
	tem("refeicao", true)
	p.na_area("sal", 14.0)
	tem("sal", true)
	await espera(0.6)
	check(efeito("sal").is_empty(), "sair do círculo de sal apaga o ícone")
	p.blessing_day = main.day
	tem("eco", true)
	main.receber_bencao("lamina_benta")
	main.hud.show_message("", 0.01)
	tem("bencao_lamina_benta", true)
	main.receber_bencao("torres_ardentes")
	main.hud.show_message("", 0.01)
	check(efeito("bencao_torres_ardentes").is_empty(), "bênção das torres não entra na faixa do personagem")
	p.esquiva_left = 0.4
	check(efeito("intocavel").is_empty(), "o rolamento comum não vira ícone")
	p.esquiva_left = 3.0
	tem("intocavel", true)

	# males
	p.slow_left = 5.0
	tem("lento", false)
	p.armor_id = "capa_charco"
	check(efeito("lento").is_empty(), "com a Capa do Charco a lentidão não aparece")
	p.armor_id = "nenhuma"
	p.confused_left = 5.0
	tem("confuso", false)
	p._esgotado = true
	tem("sem_folego", false)
	p._esgotado = false
	main.tempo.definir("nevasca")
	tem("nevasca", false)
	check(efeito("frio").is_empty(), "dentro da muralha a nevasca não dá frio")
	p.slow_left = 8.0
	p.abates_left = 8.0
	p.buff_left = 6.0
	await espera(0.4)
	check(faixa.efeitos.size() >= 8 and not faixa.efeitos[0]["bom"], "o HUD recebe a lista, com os males primeiro")

	# detalhes: mouse e controle
	main.hud.show_message("", 0.01)
	faixa.mostrar(0)
	check(faixa.caixa.visible and faixa.titulo.text == faixa.efeitos[0]["nome"], "detalhes do primeiro efeito")
	check(faixa.em(faixa.lugar(2).get_center()) == 2 and faixa.em(Vector2(-50, -50)) == -1, "o mouse acha o ícone certo")
	var i_furia := -1
	for i in faixa.efeitos.size():
		if faixa.efeitos[i]["id"] == "furia":
			i_furia = i
	if pasta != "":
		Game.usando_controle = false
		await passar_mouse(i_furia)
		check(faixa.caixa.visible and faixa.titulo.text == "Fúria de Vaurel", "passar o mouse abre os detalhes")
		await foto("1_varios_efeitos")
		p.slow_left = 8.0
		await espera(0.2)
		await passar_mouse(faixa._indice("lento"))
		await foto("2_debuff")
	Game.usando_controle = true
	faixa.proximo()
	await espera(0.1)
	var primeiro: String = faixa.titulo.text
	faixa.proximo()
	await espera(0.1)
	check(faixa.caixa.visible and faixa.titulo.text != primeiro, "R3 passa de um efeito para o outro")
	Game.usando_controle = false

	# frio de verdade, fora da muralha
	await ir(Vector3(0, 0, 34))
	p.health = p.max_health
	tem("frio", false)
	p.mist_left = 2.0
	check(efeito("frio").is_empty() and not efeito("nevoa").is_empty(), "a corrida na névoa livra do frio")
	p.mist_left = 0.0
	p.traje = "traje_geada"
	check(efeito("frio").is_empty(), "com o traje, o mal some")
	tem("traje", true)
	p.traje = ""
	await espera(0.3)
	if pasta != "":
		await passar_mouse(faixa._indice("frio"))
		await foto("3_frio")

	# o que o anfitrião manda para o convidado
	p.protecao = 0.3
	p.protecao_left = 6.0
	p.pele_left = 0.0
	p.na_area("fonte", 14.0)
	var f: Array = p.foto_efeitos()
	p.aplicar_efeitos([])
	check(efeito("protecao").is_empty() and efeito("fonte").is_empty(), "fotografia vazia apaga os efeitos do convidado")
	p.aplicar_efeitos(f)
	tem("protecao", true)
	tem("fonte", true)
	p.dead = true
	check(Efeitos.lista(main, p).is_empty(), "caído, sem ícones")
	p.dead = false
	print("EFEITOS OK" if falhas.is_empty() else "EFEITOS FALHOU: " + ", ".join(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)
