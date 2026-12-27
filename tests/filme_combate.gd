## Combate no mapa de verdade: o jogador bate em inimigos parados com cada golpe pedido, pelos mesmos botões do jogo, e o
## teste fotografa (ou filma) o corpo, o efeito, o impacto e o contorno de luz juntos. Precisa de tela ou xvfb.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 1280x720 \
##     res://tests/filme_combate.tscn -- <pasta> [noite] [filme=1] [zoom=0.65] [lugar=x,z] [inimigos=4] [oficio=fundidor] \
##     [depois=0.05,0.16] <arma>:<acao>[,<acao>...] ...
## `acao`: combo, pesado, carregado, arma_especial, arma_suprema, skill, skill2. Sem filme, cada golpe vira uma foto por
## instante de `depois` (segundos a partir do acerto). Não grava nada na conta do jogador.
extends Node

const Combos = preload("res://scripts/combos.gd")

var main
var p
var pasta := "/tmp/filme"
var noite := false
var filme := false
var zoom := 0.65  # main.ZOOM_MIN é o mais perto; 1 é o padrão do jogo
var lugar := Vector3(0, 0, 100)
var quantos := 4
var oficio := "fundidor"
var depois := [0.05, 0.16]
var _q := 0
var _alvos: Array = []
var _fotos: Array = []  # [hora, nome]
var _agora := 0.0
var _golpe_n := -1
var _item := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().disable_3d = true
	seed(7)
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	var pedidos: Array = []
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var a := String(args[i])
		if i == 0:
			pasta = a
		elif a == "noite":
			noite = true
		elif a.begins_with("filme="):
			filme = a.substr(6) == "1"
		elif a.begins_with("zoom="):
			zoom = float(a.substr(5))
		elif a.begins_with("inimigos="):
			quantos = int(a.substr(9))
		elif a.begins_with("oficio="):
			oficio = a.substr(7)
		elif a.begins_with("lugar="):
			lugar = Vector3(float(a.substr(6).get_slice(",", 0)), 0, float(a.substr(6).get_slice(",", 1)))
		elif a.begins_with("depois="):
			depois = Array(a.substr(7).split(",")).map(func(x): return float(x))
		else:
			pedidos.append(a)
	DirAccess.make_dir_recursive_absolute(pasta)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_rodar.call_deferred(pedidos)


## Passa `s` segundos de jogo; nesse meio tempo filma ou bate as fotos marcadas.
func espera(s: float) -> void:
	var ate := _agora + s
	while _agora < ate - 0.001:
		await get_tree().process_frame
		_agora += get_process_delta_time()
		if p != null and p.corpo != null and _item != "" and p.corpo.golpe_n != _golpe_n:
			_golpe_n = p.corpo.golpe_n
			if p.corpo.golpe != "" and p.corpo.golpe_t <= 0.12:
				var falta: float = p.corpo.golpe_dur * p.corpo.fracao_acerto() - p.corpo.golpe_t
				for d in depois:
					_fotos.append([_agora + maxf(0.0, falta + float(d)), "%s-%s_%.2f" % [_item, p.corpo.golpe, float(d)]])
		if filme and _item != "":
			await _imagem("f_%05d" % _q)
			_q += 1
		while not _fotos.is_empty() and _agora >= float(_fotos[0][0]):
			await _imagem(String(_fotos.pop_front()[1]))


func _imagem(nome: String) -> void:
	get_viewport().disable_3d = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.92)
	get_viewport().disable_3d = not (filme and _item != "")


func _inimigos(centro: Vector3) -> void:
	for e in _alvos:
		if is_instance_valid(e):
			e.queue_free()
	_alvos.clear()
	for i in quantos:
		var a := (i - (quantos - 1) * 0.5) * 0.62
		var q := centro + Vector3(sin(a), 0, -cos(a)) * (2.5 + 0.35 * (i % 2))
		q.y = main.altura(q)
		var e = main._make_enemy(["enfumado", "bruto"][1 if i == quantos / 2 and quantos > 2 else 0], q)
		e.set_physics_process(false)
		e.max_health = 1e7
		e.health = 1e7
		if e.visual != null:
			e.visual.rotation.y = 0.0
			e.look_at(Vector3(centro.x, e.global_position.y, centro.z))
		_alvos.append(e)


func _segura(acao: String, s: float) -> void:
	Input.action_press(acao)
	await espera(s)
	Input.action_release(acao)


func _rodar(pedidos: Array) -> void:
	p = main.player
	await espera(0.4)
	main._choose_oficio(p, oficio, true)
	main.menu.close()
	await espera(0.2)
	main.menu.close()
	main.begin_season()
	await espera(0.4)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	if noite:
		main.is_night = true
	main.phase_left = 9999.0
	lugar.y = main.altura(lugar)
	Game.settings["zoom"] = zoom
	Game.settings["tremor"] = false
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p.global_position = lugar + Vector3(0, 0.6, 0)
	p.velocity = Vector3.ZERO
	await espera(4.0)
	for pedido in pedidos:
		var arma := String(pedido).get_slice(":", 0)
		p.weapon_id = arma
		p.apply_loadout()
		for acao in String(pedido).get_slice(":", 1).split(","):
			p.global_position = Vector3(lugar.x, p.global_position.y, lugar.z)
			p.velocity = Vector3.ZERO
			p.facing = Vector3(0, 0, -1)
			p.set("_mira_mouse", false)
			_inimigos(lugar)
			p.skill_cd = 0.0
			p.skill2_cd = 0.0
			for k in ["especial_cd", "suprema_cd"]:
				if k in p:
					p.set(k, 0.0)
			await espera(0.5)
			_item = "%s-%s" % [arma, acao]
			_golpe_n = p.corpo.golpe_n
			match acao:
				"combo":
					await _segura("attack", 0.42 * (Combos.ARMAS[arma]["combo"] as Array).size() + 0.1)
				"pesado":
					await _segura("ataque_pesado", 0.06)
				"carregado":
					await _segura("ataque_pesado", 1.15)
				_:
					p.usar_habilidade(acao)
			await espera(1.9 if filme else 1.6)
			_item = ""
			_fotos.clear()
			print("FILME ", arma, " ", acao)
			await espera(0.4)
	print("FILME FIM")
	get_tree().quit()
