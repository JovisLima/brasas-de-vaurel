## Teste da Caravana do Sal no mapa de verdade (caravana.gd): a barca traz o Tobias, ele vai a pé até a vila sem entrar em nada,
## o portão se abre e se fecha, ele passa a noite na banca, sai de manhã e some no mar. Também: queda na escolta, evento que o
## faz ficar mais um dia, noite antes de chegar, e salvar em cada parte do caminho.
## Uso: godot --headless --path . --fixed-fps 30 res://tests/caravana_teste.tscn [-- <partes> semente=<n>]
## Partes: visita fuga fica noite salvar rota (só mede os caminhos de ida e volta, sem esperar a caminhada: ~40 s)
extends "res://tests/barca_teste.gd"

const NOMES := ["visita", "fuga", "fica", "noite", "salvar", "rota"]

var car
var tob


func _run() -> void:
	await get_tree().create_timer(2.0).timeout
	print("semente ", main.semente)
	tr = main.travessia
	p = main.player
	car = main.caravana
	tob = main.tobias
	if main.menu.is_open:
		main.menu.close()
	if main.preparo:
		main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	var partes: Array = Array(OS.get_cmdline_user_args()).filter(func(a): return not String(a).contains("="))
	for parte in NOMES:
		if partes.is_empty() or parte in partes:
			print("== ", parte)
			await call("_" + parte)
	print("CARAVANA OK" if falhas.is_empty() else "CARAVANA FALHOU: %d\n  %s" % [falhas.size(), "\n  ".join(falhas)])
	get_tree().quit(0 if falhas.is_empty() else 1)


## Dia par, sem monstros e comprido; a caravana começa do zero.
func novo_dia(dia := 4) -> void:
	await limpar()
	main.is_night = false
	main.evento = ""
	main.day = dia
	main.phase_left = 5000.0
	main.levas.clear()
	main.spawn_queue = 0
	main.ataque_de_dia = 0
	Game.unlocks["balsa:bosque"] = true  # ele só vem depois da primeira barca consertada
	car.parar()
	car.dia_iniciado = -1
	p.ir_para(Vector3(0, 0.5, 8))
	main._update_caravan()


## Em que o corpo do Tobias está enfiado agora ("" = nada). A pé ele tem 0,3 m de raio.
func dentro_de() -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = 0.3
	forma.height = 1.1
	q.shape = forma
	q.collision_mask = 1 | 16 | 64 | 256
	var fora: Array[RID] = [main.corpo_chao.get_rid(), main.get_node("Mar").get_rid(), tob.get_rid()]
	q.exclude = fora
	q.transform.origin = tob.global_position + Vector3(0, 1.15, 0)
	for r in main.get_world_3d().direct_space_state.intersect_shape(q, 3):
		var c = r["collider"]
		if c is StaticBody3D and not c.is_in_group("npcs"):
			return "%s em %s" % [c.name if c.get_parent() == main else "%s/%s" % [c.get_parent().name, c.name], tob.global_position.snapped(Vector3.ONE * 0.1)]
	return ""


func seguir(ate_que: Callable, limite: float) -> Array:
	var bateu := {}
	var pulo := [0.0, tob.global_position, 0.0]
	var levou := await ate(ate_que, limite, func():
		await limpar_perto()
		var onde := dentro_de()
		if onde != "":
			bateu[onde.get_slice(" em ", 0)] = onde
		var passo := Util.flat_dist(tob.global_position, pulo[1])
		pulo[0] = maxf(pulo[0], passo)
		if car.trecho != "":
			pulo[2] = maxf(pulo[2], absf(tob.global_position.y - car._chao(tob.global_position)))
		pulo[1] = tob.global_position)
	return [levou, bateu.values(), pulo[0], pulo[2]]


func limpar_perto() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_guard and Util.flat_dist(e.global_position, tob.global_position) < 20.0:
			e.take_hit(1e6, null)


# ---------------------------------------------------------------- partes

func _visita() -> void:
	await novo_dia()
	ver(car.traco != null, "há lugar para o Cais do Sal")
	ver(car.estado == "chegando" and car.barca.visible or car.modo == "vem", "a barca vem do mar (%s, %s)" % [car.estado, car.modo])
	var t := await ate(func(): return car.estado == "caminho", 60.0)
	ver(t > 15.0 and t < 45.0, "encostou e ele desembarcou em %.0f s" % t)
	ver(get_tree().get_nodes_in_group("enemies").filter(func(e): return e.emboscada).size() >= 2, "emboscada no cais")
	var portao = car._o_portao()
	portao.aberto = false
	portao._passando.clear()
	portao._atualizar_trancas()
	var r := await seguir(func(): return portao.aberto, 150.0)
	ver(r[0] > 0.0, "o portão se abre com ele a %.0f m, depois de %.0f s a pé" % [Util.flat_dist(tob.global_position, portao.global_position), r[0]])
	ver(r[1].is_empty(), "na trilha não passa por dentro de nada %s" % [r[1]])
	ver(r[2] < 0.3, "sem pulos (%.2f m)" % r[2])
	var r2 := await seguir(func(): return car.estado == "chegou", 90.0)
	ver(r2[0] > 0.0, "chegou à banca em mais %.0f s (%s)" % [r2[0], tob.global_position.snapped(Vector3.ONE * 0.1)])
	ver(r2[1].is_empty(), "no portão e na vila também não %s" % [r2[1]])
	ver(r2[2] < 0.3 and maxf(r[3], r2[3]) < 0.6, "sem pulos (%.2f m) e no chão (%.2f m)" % [r2[2], maxf(r[3], r2[3])])
	ver(not portao.aberto, "o portão se fechou atrás dele")
	ver(Util.flat_dist(tob.global_position, Vector3.ZERO) < main.MURO_RAIO - 3.0, "a banca fica dentro da muralha")
	ver(car.ofertas.size() >= 2, "trouxe %d raridades" % car.ofertas.size())
	# a noite inteira na vila
	main.is_night = true
	main._update_caravan()
	await get_tree().create_timer(1.0).timeout
	ver(car.estado == "chegou" and tob.visible, "de noite continua na vila")
	main.is_night = false
	main.day += 1
	main._update_caravan()
	r = await seguir(func(): return car.estado == "saindo", 15.0)
	ver(r[0] >= 0.0, "de manhã junta a carga em %.0f s" % r[0])
	var estava: bool = portao.aberto  # os vigias abrem os portões de manhã
	r = await seguir(func(): return car.estado == "mar", 220.0)
	ver(r[0] > 0.0, "voltou ao cais a pé em %.0f s" % r[0])
	ver(r[1].is_empty(), "sem passar por dentro de nada %s" % [r[1]])
	ver(portao.aberto == estava, "o portão ficou como estava (%s)" % ("aberto" if estava else "fechado"))
	var de: Vector3 = tob.global_position
	t = await ate(func(): return car.estado == "longe", 60.0)
	ver(t > 0.0 and not tob.visible and not car.barca.visible, "sumiu no mar em %.0f s, a %.0f m do cais" % [t, Util.flat_dist(tob.global_position, de)])
	ver(main.relevo.no_mar(tob.global_position), "no meio do mar")


func _ate_o_cais() -> void:
	await novo_dia()
	car.tempo_mar = 100.0
	await ate(func(): return car.trecho == "terra", 30.0, limpar_perto)


func _fuga() -> void:
	await _ate_o_cais()
	ver(car.a_caminho(), "a caminho")
	tob.take_damage(10000.0)
	ver(car.estado == "fugiu" and not tob.visible, "caiu na escolta: foge")
	var t := await ate(func(): return car.modo == "", 60.0)
	ver(t > 0.0, "e o barqueiro vai embora sem ele")
	main._update_caravan()
	ver(car.estado == "fugiu", "não volta no mesmo dia")
	main.day += 2
	main._update_caravan()
	ver(car.estado == "chegando", "volta no próximo dia de caravana")


func _na_banca() -> void:
	await novo_dia()
	car.modo = "espera"
	tob.global_position = car.destino()
	car._chegar()
	await get_tree().physics_frame


func _fica() -> void:
	await _na_banca()
	main.day += 1
	main.definir_evento("caravana")
	main._update_caravan()
	await get_tree().create_timer(12.0).timeout
	ver(car.estado == "chegou", "Caravana Fora de Hora: fica mais um dia")
	main.definir_evento("")
	main.day += 1
	main._update_caravan()
	await get_tree().create_timer(12.0).timeout
	ver(car.estado == "chegou", "e no dia par, que seria dele de novo, também")
	main.day += 1
	main._update_caravan()
	ver(await ate(func(): return car.estado == "saindo", 15.0) >= 0.0, "na manhã seguinte vai embora")


func _noite() -> void:
	await _ate_o_cais()
	main.is_night = true
	main._update_caravan()
	ver(car.estado == "fugiu", "anoiteceu na trilha: volta para o mar")
	main.is_night = false


func _salvar() -> void:
	await _ate_o_cais()
	await ate(func(): return car._falta() < 60.0, 80.0, limpar_perto)
	var d: Dictionary = str_to_var(var_to_str(car.para_salvar()))
	var onde: Vector3 = tob.global_position
	car.parar()
	car.restaurar(d)
	ver(car.a_caminho() and Util.flat_dist(tob.global_position, onde) < 1.0 and car._falta() < 75.0, "retoma no meio da trilha (faltam %.0f m)" % car._falta())
	var r := await seguir(func(): return car.estado == "chegou", 150.0)
	ver(r[0] > 0.0 and r[1].is_empty(), "e chega %s" % [r[1]])
	d = str_to_var(var_to_str(car.para_salvar()))
	var n: int = car.ofertas.size()
	car.parar()
	car.restaurar(d)
	ver(car.estado == "chegou" and car.ofertas.size() == n and tob.visible, "retoma na banca")
	# salvo de antes da barca
	car.restaurar({"estado": "chegou", "dia": main.day, "ofertas": [], "pos": Vector3(30, 0, 22)})
	ver(Util.flat_dist(tob.global_position, car.destino()) < 0.5, "o salvo antigo, com a banca fora do muro, vai para a de dentro")


## Os dois caminhos entre o cais e o portão, medidos de ponta a ponta sem esperar o Tobias andar.
func _rota() -> void:
	await novo_dia()
	var cais_dele: Vector3 = car.traco.cais - car.traco.para_agua * 2.6
	for volta in [false, true]:
		var de: Vector3 = car._porta(car.FORA) if volta else cais_dele
		var linha: Array = [de] + car.traco.a_pe(volta, de)
		if volta:
			linha.append(cais_dele)
		var bateu := {}
		var comp := 0.0
		var pior := 0.0
		for i in linha.size() - 1:
			var vao := Util.flat_dist(linha[i], linha[i + 1])
			comp += vao
			for k in maxi(1, int(vao / 0.3)):
				var q: Vector3 = linha[i].lerp(linha[i + 1], k * 0.3 / maxf(vao, 0.3))
				q.y = car._chao(q)
				pior = maxf(pior, main.relevo.inclinacao(q))
				tob.global_position = q
				var onde := dentro_de()
				if onde != "":
					bateu[onde.get_slice(" em ", 0)] = onde
		ver(bateu.is_empty(), "%s: %.0f m sem passar por dentro de nada (ladeira %.2f) %s" % ["volta" if volta else "ida", comp, pior, bateu.values()])
	car.parar()
