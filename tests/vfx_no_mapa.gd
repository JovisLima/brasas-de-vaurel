## Os efeitos no mapa de verdade: cada cena chama a função do jogo (não o mostruário) e fotografa na câmera do jogo.
## Precisa de tela ou xvfb, no modo do PC:
##   xvfb-run -a godot --path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 30 \
##     --resolution 1280x720 res://tests/vfx_no_mapa.tscn -- <pasta> [dia|noite|chuva|nevasca|chuva_cinzas|limpo] <cena>[,<cena>...] ...
## Cenas: vila, torre, muralha, sino, oficina, coleta, bau, bichos, caido, marca, acampamento, vulcao, resgate, caravana,
## missao, travessia, montaria, incendio, armadilha, poco. Hora e tempo valem para as cenas escritas depois. O mapa leva um
## minuto para carregar, então vale pedir várias de uma vez. Não grava nada na conta do jogador.
extends "res://tests/fotos_chuva_vila.gd"

## Campo aberto e plano, sem árvore por perto (o mesmo de filme_combate.gd).
const CAMPO := Vector3(-75, 0, 90)

var _hora := "dia"
## Segundos de jogo desde o último disparo.
var _agora := 0.0
var _n := 0
var _acabou := false
var _ultima := 0


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join("%02d_%s_%s.jpg" % [_n, _hora, nome]), 0.92)
	_ultima = Time.get_ticks_msec()
	print("MAPA %s %s aos %d s" % [_hora, nome, _ultima / 1000])


func _run() -> void:
	var p = main.player
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().disable_3d = true
	await quadros(2)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await quadros(2)
	main.begin_season()
	await quadros(2)
	main.cenas.pular()
	main.menu.close()
	Game.settings["qualidade"] = "alta"
	Game.settings["tremor"] = false
	load("res://scripts/qualidade.gd").aplicar(main)
	# como na RX 580, sem MSAA
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	main.teste_dev.imortal = true
	main.day = 3
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	for k in ["madeira", "pedra", "sal", "brasa", "couro", "fibra"]:
		Game.add(k, 900)
	await _luz("dia")
	for pedido in OS.get_cmdline_user_args().slice(1):
		for nome in pedido.split(","):
			if nome in ["dia", "noite"]:
				await _luz(nome)
			elif nome in ["chuva", "nevasca", "chuva_cinzas", "limpo", "neblina", "trovoada", "vendaval"]:
				main.tempo.definir("" if nome == "limpo" else nome)
				main.clima.pular()
				_hora = _hora.get_slice("-", 0) + ("" if nome == "limpo" else "-" + nome)
				await passar(3.0)
			elif has_method("_c_" + nome):
				_n += 1
				_sem_inimigos()
				await _cena(nome)
			else:
				push_error("não conheço a cena " + nome)
	print("MAPA FIM")
	# a Godot trava ao fechar se ainda há material compilando em segundo plano
	var fim := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < fim:
		await get_tree().process_frame
	get_tree().quit()


## Uma cena que quebra no meio não prende as outras: sem foto nova por um minuto e meio, passa adiante.
func _cena(nome: String) -> void:
	_acabou = false
	_ultima = Time.get_ticks_msec()
	_correr(nome)
	while not _acabou:
		await get_tree().process_frame
		if Time.get_ticks_msec() - _ultima > 90000:
			push_error("a cena %s parou no meio" % nome)
			return


func _correr(nome: String) -> void:
	await call("_c_" + nome)
	_acabou = true


func _luz(qual: String) -> void:
	_hora = qual
	_para_o_relogio()
	await passar(4.0)


func _para_o_relogio() -> void:
	main.is_night = _hora.begins_with("noite")
	main.phase_left = main.duracao_dia() * 0.6 if not main.is_night else 60.0


func _sem_inimigos() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()


## Anda até `t` segundos depois do disparo, desenhando o mapa só nos dois últimos quadros.
func _ate(t: float) -> void:
	while _agora < t - 0.001:
		await get_tree().process_frame
		var d := get_process_delta_time()
		_agora += d
		get_viewport().disable_3d = _agora < t - d * 2.5
	get_viewport().disable_3d = false


## Põe o jogador e a câmera em `onde`, dispara `faz` e fotografa `quando` segundos depois.
func _serie(nome: String, onde: Vector3, faz: Callable, quando: Array, perto := 0.72, ao_lado := Vector3(2.0, 0, 1.6)) -> void:
	var p = main.player
	_para_o_relogio()
	onde = _no_chao(onde)
	p.global_position = _no_chao(onde + ao_lado) + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	p.facing = Vector3(-ao_lado.x, 0, -ao_lado.z).normalized()
	de_jogo(onde, perto)
	await passar(0.7)
	faz.call()
	_agora = 0.0
	for t: float in quando:
		await _ate(t)
		await foto("%s_%03d" % [nome, roundi(t * 100.0)])
	get_viewport().disable_3d = true


## A mais perto da vila entre as que servem.
func _perto_da_vila(lista: Array, serve: Callable) -> Node3D:
	var ok := lista.filter(serve)
	ok.sort_custom(func(a, b): return Util.flat_dist(a.global_position, Vector3.ZERO) < Util.flat_dist(b.global_position, Vector3.ZERO))
	return ok[0] if not ok.is_empty() else null


func _c_vila() -> void:
	var nada := func() -> void: pass
	await _serie("vila_fogueira", FOGO, nada, [0.5], 0.95)
	await _serie("vila_forja", main.forge.global_position, nada, [0.5], 0.8)
	await _serie("vila_sino", Vector3(0, 0, 2.0), nada, [0.5], 1.0, Vector3(5, 0, 5))
	cam(Vector3(0, main.altura(Vector3.ZERO) + 40.0, 34.0), Vector3(0, main.altura(Vector3.ZERO), 2.0), 50.0)
	get_viewport().disable_3d = false
	await quadros(2)
	await foto("vila_alto")


func _c_torre() -> void:
	var p = main.player
	var base = _perto_da_vila(get_tree().get_nodes_in_group("bases_torre"), func(b): return b.visible and b.global_position.z < 0.0)
	var onde: Vector3 = base.global_position
	await _serie("torre_ergue", onde, func(): main._build_on_base(p, base), [0.15, 0.5, 1.0])
	var s = _perto_da_vila(get_tree().get_nodes_in_group("structures"), func(x): return x.kind == "torre" and Util.flat_dist(x.global_position, onde) < 1.0)
	if s == null:
		push_error("a torre não subiu")
		return
	await _serie("torre_melhora", onde, func(): s.set_nivel_torre(s.nivel() + 1), [0.2, 0.6, 1.1])
	await _serie("torre_golpe", onde, func(): s.take_damage(60.0, p), [0.07, 0.3])
	await _serie("torre_conserta", onde, func(): main._consertar_torre(s), [0.2, 0.6])
	await _serie("torre_cai", onde, func(): s.take_damage(1e6, p), [0.1, 0.5, 1.3])


func _c_armadilha() -> void:
	var p = main.player
	var onde := _no_chao(CAMPO)
	for k in ["armadilha", "muro"]:
		await _serie(k + "_ergue", onde, func(): main.try_build(k, onde, Vector3.FORWARD, p), [0.15, 0.5])
		var s = _perto_da_vila(get_tree().get_nodes_in_group("structures") + get_tree().get_nodes_in_group("traps"), func(x): return Util.flat_dist(x.global_position, onde) < 1.0)
		if s != null:
			s.queue_free()
		onde.x += 5.0


func _c_muralha() -> void:
	var p = main.player
	var portao = get_tree().get_nodes_in_group("portoes")[3]
	var rua: Vector3 = portao.dir * (main.MURO_RAIO - 5.0)
	var ao_lado: Vector3 = -portao.dir * 4.0
	await _serie("muralha_sobe", rua, func(): main._set_muralha(main.muralha_nivel + 1), [0.4, 1.0, 1.7], 1.0, ao_lado)
	await _serie("portao_golpe", rua, func(): portao.take_damage(80.0, p), [0.07, 0.3], 0.8, ao_lado)
	await _serie("portao_cai", rua, func(): portao.take_damage(1e7, p), [0.3, 1.0, 2.4], 1.0, ao_lado * 2.0)
	await _serie("portao_volta", rua, func(): main._repair_muralha(), [0.3, 0.9, 1.7], 1.0, ao_lado * 2.0)


func _c_sino() -> void:
	var p = main.player
	var b = main.bell
	var onde: Vector3 = b.global_position
	var ao_lado := Vector3(5.0, 0, 4.0)
	await _serie("sino_golpe", onde, func(): b.take_damage(200.0, p), [0.07, 0.3], 0.9, ao_lado)
	await _serie("sino_cura", onde, func(): b.heal(150.0), [0.3, 0.8], 0.9, ao_lado)
	await _serie("sino_badala", onde, func(): b.badalar(), [0.25, 0.8], 1.0, ao_lado)
	await _serie("sino_bencao", onde, func(): main.receber_bencao("vigor"), [0.3, 0.9, 1.6], 1.0, ao_lado)
	await _serie("sino_nivel", onde, func(): b.upgrade({"brasa": 1}), [0.2, 0.7, 1.4], 1.0, ao_lado)
	await _serie("sino_reforja", onde, func():
		Game.fragments = 4
		b.reforge(), [0.3, 1.0, 1.8], 1.0, ao_lado)


func _c_oficina() -> void:
	await _serie("oficina_ivo", main.forge.global_position, func(): main.set_oficina("ivo", 2), [0.2, 0.7, 1.3])
	await _serie("oficina_nena", main.nena.global_position, func(): main.set_oficina("nena", 2), [0.2, 0.7, 1.3])
	var v = get_tree().get_nodes_in_group("vigias")[0]
	await _serie("treino", v.global_position, func(): main._treinar_vigia(v), [0.2, 0.6])


func _c_coleta() -> void:
	var p = main.player
	var arma = p.weapon_id
	p.weapon_id = "machado_pedra"  # de mãos vazias o golpe cheio só sai a cada três
	for k in ["madeira", "pedra", "sal"]:
		var r = _perto_da_vila(get_tree().get_nodes_in_group("recursos"), func(x): return x.kind == k and x.hits_left > 2 and Util.flat_dist(x.global_position, Vector3.ZERO) > 45.0)
		if r == null:
			continue
		p.gather = 3
		var onde: Vector3 = r.global_position
		await _serie(k + "_golpe", onde, func(): r.take_hit(10.0, p), [0.07, 0.3])
		while r.hits_left > 1:
			r.take_hit(10.0, p)
			await passar(0.1)
		await _serie(k + "_cai", onde, func(): r.take_hit(10.0, p), [0.15, 0.6, 1.2])
	p.weapon_id = arma


func _c_bau() -> void:
	var b = _perto_da_vila(main.chests, func(x): return not x.opened)
	await _serie("bau", b.global_position, func(): b.open_chest(main.player), [0.15, 0.5, 1.0], 0.6)


func _c_bichos() -> void:
	var onde := _no_chao(CAMPO)
	for k in ["enfumado", "bruto", "sapinho", "ente_gelo", "vulto"]:
		var quem := []
		await _serie("nasce_" + k, onde, func():
			quem.append(main._make_enemy(k, onde))
			quem[0].Inimigos.surge(quem[0]), [0.25, 0.8], 0.6, Vector3(3.0, 0, 2.4))
		var e = quem[0]
		e.set_physics_process(false)
		await _serie("bate_" + k, onde, func(): e.take_hit(1.0, main.player), [0.07], 0.6, Vector3(1.4, 0, 1.0))
		await _serie("morre_" + k, onde, func():
			e.set_physics_process(true)
			e.take_hit(e.health + 1.0, main.player), [0.12, 0.5, 1.0], 0.6, Vector3(1.4, 0, 1.0))


func _c_caido() -> void:
	main.criar_remoto(900)
	var q = main.remotos[900]
	q.personagem = "f;cabelo_09;loiro;pele4"
	q.oficio = "curandeira"
	q.apply_loadout(true)
	q.global_position = _no_chao(CAMPO)
	q.alvo_pos = q.global_position
	await passar(0.5)
	await _serie("caido_levanta", CAMPO, func(): main.levantar_caido(main.player, q), [0.2, 0.6, 1.1], 0.6)
	q.queue_free()
	main.remotos.erase(900)


func _c_marca() -> void:
	var onde := _no_chao(CAMPO)
	await _serie("marca_aqui", onde, func(): main.comunicacao.aplicar("ping", 1, [onde, "aqui"]), [0.3, 1.5], 0.9)
	await _serie("marca_perigo", onde + Vector3(6, 0, 0), func(): main.comunicacao.aplicar("ping", 1, [onde + Vector3(6, 0, 0), "perigo"]), [0.3, 1.5], 0.9)


func _c_poco() -> void:
	for r in main.regioes:
		if r.has("ninho"):
			await _serie("poco_" + String(r["bioma"]), _no_chao(r["centro"]), func(): pass, [0.5], 1.15, Vector3(7, 0, 7))


func _c_acampamento() -> void:
	var vistos := {}
	for id in main.exploracao.terras:
		for ac in main.exploracao.terras[id].get("acampamentos", []):
			var t := String(ac.get("tipo", ""))
			if vistos.has(t) or vistos.size() >= 5:
				continue
			vistos[t] = true
			await _serie("acampamento_%s_%s" % [id, t], ac["pos"], func(): pass, [0.5], 1.1, Vector3(9, 0, 9))


func _c_vulcao() -> void:
	var v: Vector3 = main.relevo.vulcao
	var dentro := -Vector3(v.x, 0, v.z).normalized()
	var de := _no_chao(v + dentro * 125.0)
	main.player.global_position = de + Vector3(0, 0.4, 0)
	cam(de + dentro * 14.0 + Vector3(0, 16.0, 0), v + Vector3(0, 42.0, 0), 55.0)
	await passar(9.0)
	await foto("vulcao_longe")
	await _serie("vulcao_pe", v + dentro * 72.0, func(): pass, [0.5], 1.1)


func _c_resgate() -> void:
	var r = main.resgates
	r.aparecer(r.pendentes()[0], -1, false)
	await passar(0.4)
	var n = r.estacoes()[0] if not r.estacoes().is_empty() else null
	if n == null:
		push_error("ninguém para resgatar")
		return
	await _serie("resgate_preso", n.global_position, func(): pass, [0.5], 0.7, Vector3(3, 0, 2))
	await _serie("resgate_solta", n.global_position, func(): r.resgatar(main.player), [0.2, 0.6, 1.1], 0.7, Vector3(3, 0, 2))


func _c_caravana() -> void:
	main.caravana.dia_iniciado = -1
	main.caravana.iniciar()
	await passar(0.5)
	var t = main.tobias
	await _serie("caravana_golpe", t.global_position, func(): main.caravana.ferir(20.0), [0.07, 0.3], 0.8, Vector3(3, 0, 2))
	_sem_inimigos()
	t.global_position = _no_chao(main.caravana.destino())
	await _serie("caravana_chega", t.global_position, func(): main.caravana._chegar(), [0.3, 0.9], 0.9, Vector3(3, 0, 2))


func _c_missao() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	main.missoes.sortear(3, rng)
	await _serie("missao", Vector3(4, 0, 6), func(): main.missoes._concluir(), [0.2, 0.7, 1.3], 0.8)


func _c_travessia() -> void:
	var t = main.travessia
	var id: String = t.ilhas.keys()[0]
	var c: Dictionary = t.ilhas[id]
	for k in t.custo(id):
		Game.add(k, 900)
	for k in t.CUSTO_PORTAL:
		Game.add(k, 900)
	await _serie("travessia_cais", c["cais_c"].global_position, func(): t.consertar(id), [0.2, 0.8], 0.9)
	await _serie("travessia_portal", c["portal_vila"].global_position, func(): t.acender(id), [0.3, 1.2], 0.8, Vector3(1.0, 0, 3.0))
	# de volta da ilha: o respingo da balsa e a saída pelo portal da vila
	await _serie("travessia_rema", c["cais_c"].global_position, func(): t.atravessar(main.player, id, false), [0.3, 0.6], 0.9)
	await _serie("travessia_chega", c["portal_vila"].global_position, func(): t.teleportar_portal(main.player, id, false), [0.15, 0.6], 0.8, Vector3(3.0, 0, 5.0))


func _c_montaria() -> void:
	var p = main.player
	var onde := _no_chao(CAMPO)
	var b = main.montarias.criar("brasalisco", onde)
	await passar(0.4)
	await _serie("montaria_fica", onde, func(): main.montarias.ficar_com(p, b), [0.2, 0.7], 0.7)
	await _serie("montaria_monta", onde, func(): main.montarias.montar(p), [0.2, 0.6], 0.7, Vector3(1.2, 0, 0.8))
	await _serie("montaria_desce", onde, func(): main.montarias.desmontar(p), [0.2, 0.6], 0.7, Vector3(1.2, 0, 0.8))


func _c_incendio() -> void:
	main.tempo.definir("chuva_cinzas")
	main.clima.pular()
	_hora = _hora.get_slice("-", 0) + "-cinzas"
	await passar(2.0)
	_fogo_no_auge()
	for i in mini(2, main.incendios.vila.size()):
		var q: Dictionary = main.incendios.vila[i]
		await _serie("incendio_%d" % i, q["pos"], func(): pass, [0.6], 0.9, Vector3(3, 0, 5))
	if not main.incendios.vila.is_empty():
		var q: Dictionary = main.incendios.vila[0]
		await _serie("incendio_agua", q["pos"], func(): main.incendios.jogar_agua(q, 0.4, true), [0.12, 0.4, 0.9], 0.8, Vector3(3, 0, 4))
		await _serie("incendio_apaga", q["pos"], func(): main.incendios.jogar_agua(q, 9.0, true), [0.2, 0.7, 1.4], 0.8, Vector3(3, 0, 4))
