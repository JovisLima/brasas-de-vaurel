## Teste da barca no mapa de verdade (travessia.gd): caminhos por água funda, subir e descer a pé nos dois cais de cada braço de
## mar, viagem com bicho a bordo, chamar pelo sino, acasos do caminho e volta segura de quem cai, morre ou salva a bordo.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/barca_teste.tscn [-- <partes> semente=<n>]
## Partes: caminhos andar viagem sino acasos seguro
extends Node

const Util = preload("res://scripts/util.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const Barca = preload("res://scripts/barca.gd")

var main
var tr
var p
var falhas: PackedStringArray = []


func _ready() -> void:
	Save.season_path = "user://teste_barca_temporada.json"
	Save.account_path = "user://teste_barca_conta.json"
	Save.delete_season()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("semente="):
			Game.partida = {"tipo": "nova", "semente": int(a.trim_prefix("semente="))}  # outro mapa sorteado
	Save.account["personagem"] = {"nome": "Teste", "sexo": "f"}
	get_tree().create_timer(900.0, true, false, true).timeout.connect(func():
		print("BARCA FALHOU: tempo esgotado")
		get_tree().quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	Game.partida = {}
	_run.call_deferred()


func ver(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", o_que)
	if not cond:
		falhas.append(o_que)


## Espera até `limite` segundos de jogo, chamando `cada` a cada passo; devolve quanto levou (-1 se não aconteceu).
func ate(cond: Callable, limite: float, cada := Callable()) -> float:
	var t := 0.0
	while t < limite:
		if cond.call():
			return t
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if cada.is_valid():
			cada.call()
	return -1.0


## Anda com as teclas até perto de `alvo`.
func andar(alvo: Vector3, limite := 12.0, perto := 0.5) -> bool:
	var ok := await ate(func(): return Util.flat_dist(p.global_position, alvo) < perto, limite, func():
		var d: Vector3 = (alvo - p.global_position) * Vector3(1, 0, 1)
		d = d.normalized()
		Input.action_press("move_right", maxf(d.x, 0.0)) if d.x > 0.0 else Input.action_release("move_right")
		Input.action_press("move_left", maxf(-d.x, 0.0)) if d.x < 0.0 else Input.action_release("move_left")
		Input.action_press("move_down", maxf(d.z, 0.0)) if d.z > 0.0 else Input.action_release("move_down")
		Input.action_press("move_up", maxf(-d.z, 0.0)) if d.z < 0.0 else Input.action_release("move_up"))
	for a in ["move_right", "move_left", "move_down", "move_up"]:
		Input.action_release(a)
	if ok < 0.0 and limite > 1.0:
		var bate: Array = []
		for i in p.get_slide_collision_count():
			var k = p.get_slide_collision(i).get_collider()
			if k != null and not k.name in bate:
				bate.append(k.name)
		print("     travou em %s, encostado em %s, morto %s, menu %s, vida %.0f" % [p.global_position.snapped(Vector3.ONE * 0.1), bate, p.dead, main.menu.is_open, p.health])
	return ok >= 0.0


func limpar() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	await get_tree().physics_frame


func _run() -> void:
	await get_tree().create_timer(2.0).timeout
	print("semente ", main.semente)
	tr = main.travessia
	p = main.player
	if main.menu.is_open:
		main.menu.close()
	main.phase_left = 5000.0  # dia comprido: nada de noite no meio do teste
	var partes: Array = Array(OS.get_cmdline_user_args()).filter(func(a): return not String(a).contains("="))
	for parte in ["caminhos", "andar", "viagem", "sino", "acasos", "seguro"]:
		if partes.is_empty() or parte in partes:
			print("== ", parte)
			main.teste_dev.imortal = not parte in ["acasos", "seguro"]  # nesses dois o golpe tem de doer
			p.max_health = 5000.0
			p.health = 5000.0
			await limpar()
			await call("_" + parte)
	print("BARCA OK" if falhas.is_empty() else "BARCA FALHOU: %d\n  %s" % [falhas.size(), "\n  ".join(falhas)])
	get_tree().quit(0 if falhas.is_empty() else 1)


func pronta(id: String, lado := 0) -> void:
	Game.unlocks["balsa:" + id] = true
	Game.unlocks["barca:" + id] = true
	var c: Dictionary = tr.ilhas[id]
	c.merge({"lado": lado, "viaja": false, "t": 0.0, "vazia": false, "conta": -1.0, "chamada": -1, "folga": 0.0, "acaso": "", "fez": false, "luta": 0.0}, true)
	tr._atualizar()
	await ate(func(): return c["barca"].pronta(), 3.0)


func no_conves(id: String, x := 0.2, z := 0.5) -> Vector3:
	return tr.ilhas[id]["barca"].to_global(Vector3(x, Barca.CONVES_Y, z))


# ---------------------------------------------------------------- partes

func _caminhos() -> void:
	var q := PhysicsShapeQueryParameters3D.new()
	var forma := BoxShape3D.new()
	forma.size = Vector3(5.0, 3.5, 12.6)
	q.shape = forma
	q.collision_mask = 1 | 16 | 256
	for id in tr._ordem:
		var c: Dictionary = tr.ilhas[id]
		var proprios: Array[RID] = [main.corpo_chao.get_rid()]
		for corpo in c["barca"].find_children("*", "StaticBody3D", true, false):
			proprios.append(corpo.get_rid())
		q.exclude = proprios
		for lado in 2:
			var raso: float = tr._raso(c["caminho"][lado])
			var dura: float = tr.duracao(id, lado)
			ver(raso == 0.0, "%s, lado %d: caminho de %.0f m todo em água funda (raso %.1f)" % [id, lado, c["caminho"][lado].get_baked_length(), raso])
			ver(dura > 9.5 and dura < 22.0, "%s, lado %d: viagem de %.1f s" % [id, lado, dura])
			var bateu := ""
			var giro := 0.0
			var t := 0.0
			while t <= dura:
				var a: Transform3D = tr.pose(id, lado, t)
				giro = maxf(giro, absf(angle_difference(a.basis.get_euler().y, tr.pose(id, lado, t + 0.1).basis.get_euler().y)) / 0.1)
				q.transform = a * Transform3D(Basis.IDENTITY, Vector3(0, 2.4, -0.9))
				for r in main.get_world_3d().direct_space_state.intersect_shape(q, 4):
					if not r["collider"].is_in_group("bichos"):
						bateu = "%s em t=%.1f" % [r["collider"], t]
				t += 0.25
			ver(bateu == "", "%s, lado %d: nada no caminho do casco %s" % [id, lado, bateu])
			ver(giro < 1.5, "%s, lado %d: gira no máximo %.2f rad/s" % [id, lado, giro])


## Da terra ao convés e de volta, nos dois cais de cada barca.
func _andar() -> void:
	# so=ilhota: só os cais das ilhotas
	var so := ""
	for a in OS.get_cmdline_user_args():
		so = a.trim_prefix("so=") if a.begins_with("so=") else so
	for id in tr._ordem.filter(func(i): return so == "" or so in i):
		for lado in 2:
			await pronta(id, lado)
			var cais: Node3D = tr.ilhas[id]["cais_i" if lado == 1 else "cais_c"]
			var de: Vector3 = cais.global_position + cais.get_meta("terra") * 9.0
			de.y = main.altura(de) + 0.5
			p.ir_para(de)
			main.camera.global_position = de + main.CAMERA_OFFSET
			await get_tree().create_timer(0.4).timeout
			await limpar()
			var subiu: bool = await andar(cais.to_global(Vector3(0, 0, 1.5))) and await andar(cais.to_global(Vector3(0, 0, -6.8))) and await andar(no_conves(id))
			ver(subiu and tr.bordo_de(p) == id, "%s, lado %d: subiu a pé (parou em %s do cais, %s)" % [id, lado, cais.to_local(p.global_position).snapped(Vector3.ONE * 0.1), tr._em.get(p.get_instance_id(), {})])
			ver(absf(p.global_position.y - no_conves(id).y) < 0.25, "%s, lado %d: em pé no convés (%.2f)" % [id, lado, p.global_position.y - no_conves(id).y])
			# contra a amurada, dos dois lados e na proa: não cai
			for fora in [no_conves(id, 6.0, 0.0), no_conves(id, -6.0, 1.0), no_conves(id, 0.0, -9.0)]:
				await andar(fora, 0.8)
			ver(tr.bordo_de(p) == id and absf(p.global_position.y - no_conves(id).y) < 0.3, "%s, lado %d: não passa da amurada" % [id, lado])
			var desceu: bool = await andar(no_conves(id, 0.1, 3.0)) and await andar(cais.to_global(Vector3(0, 0, -6.0))) and await andar(cais.to_global(Vector3(0, 0, 1.0))) and await andar(de)
			ver(desceu and not tr._em.has(p.get_instance_id()), "%s, lado %d: voltou à terra (%s)" % [id, lado, cais.to_local(p.global_position).snapped(Vector3.ONE * 0.1)])


func _viagem() -> void:
	var id := "bosque"
	# a parte de antes pode ter deixado alguém noutro cais: em terra, até a barca saber que ele saiu
	p.ir_para(tr.entrada(tr.ilhas[id]["cais_c"]))
	await get_tree().create_timer(1.0).timeout
	await pronta(id)
	var c: Dictionary = tr.ilhas[id]
	Game.unlocks["barca:" + id] = true
	p.ir_para(no_conves(id))
	await get_tree().create_timer(0.5).timeout
	var bicho = main.montarias.criar("cogumelo", p.global_position + Vector3(3, 0, 0))
	bicho.dono = p.peer_id
	await get_tree().create_timer(1.0).timeout
	ver(tr.bordo_de(p) == id, "a bordo")
	ver(tr.texto_prompt(c["barqueiro"]).contains("barqueiro") and tr.estacoes().has(c["barqueiro"]), "dá para falar com o barqueiro")
	tr.interagir(p, c["barqueiro"])
	ver(main.menu.is_open, "o barqueiro abre a conversa")
	print("     ", main.menu.info.text)
	main.menu.close()
	seed(1)
	tr.zarpar(id)
	c["acaso"] = ""
	ver(c["viaja"], "sozinho, zarpa na hora")
	var l0: Vector3 = c["barca"].to_local(p.global_position)
	var pior := [0.0, 0.0, 0.0]
	var levou := await ate(func(): return not c["viaja"], 20.0, func():
		var l: Vector3 = c["barca"].to_local(p.global_position)
		pior[0] = maxf(pior[0], l.distance_to(l0))
		pior[1] = maxf(pior[1], p.corpo.vel)
		var lb: Vector3 = c["barca"].to_local(bicho.global_position)
		if float(c["t"]) > 2.0:
			pior[2] = maxf(pior[2], maxf(absf(lb.x) - 1.6, absf(lb.z) - 4.4)))
	ver(levou > 9.0 and levou < 17.5, "chegou em %.1f s" % levou)
	ver(pior[0] < 0.25, "parado no convés, vai junto com a barca (saiu %.2f m)" % pior[0])
	ver(pior[1] < 0.5, "as pernas ficam paradas (velocidade medida %.2f)" % pior[1])
	ver(pior[2] < 0.2, "o bicho viaja no convés (%.2f)" % pior[2])
	ver(int(c["lado"]) == 1, "a barca encostou do outro lado")
	await ate(func(): return c["barca"].pronta(), 3.0)
	var cais: Node3D = c["cais_i"]
	ver(await andar(cais.to_global(Vector3(0, 0, -6.0))) and await andar(cais.global_position + cais.get_meta("terra") * 6.0), "desceu andando na ilha")
	ver(main.relevo.ilha_de(p.global_position) != null, "está na ilha")
	await ate(func(): return Util.flat_dist(bicho.global_position, p.global_position) < 5.0, 4.0)
	ver(Util.flat_dist(bicho.global_position, p.global_position) < 5.0, "o bicho veio junto (%.1f m)" % Util.flat_dist(bicho.global_position, p.global_position))
	# montado, andando no convés com a barca em movimento
	bicho.queue_free()
	var mont = main.montarias.criar("brasalisco", p.global_position)
	mont.dono = p.peer_id
	mont.montado = true
	p.set_montado(true)
	p.ir_para(no_conves(id))
	await get_tree().physics_frame
	await get_tree().physics_frame
	tr.zarpar(id)
	c["acaso"] = ""
	var rumo := [0.0]
	var fora := [0.0]
	await ate(func(): return not c["viaja"], 20.0, func():
		rumo[0] += get_physics_process_delta_time()
		var d := Vector2.from_angle(rumo[0] * 1.3)
		for par in [["move_right", d.x], ["move_left", -d.x], ["move_down", d.y], ["move_up", -d.y]]:
			Input.action_press(par[0], par[1]) if par[1] > 0.0 else Input.action_release(par[0])
		var l: Vector3 = c["barca"].to_local(p.global_position)
		fora[0] = maxf(fora[0], maxf(maxf(absf(l.x) - 1.6, absf(l.z) - 4.4), absf(l.y - Barca.CONVES_Y) - 0.6)))
	for a in ["move_right", "move_left", "move_down", "move_up"]:
		Input.action_release(a)
	ver(fora[0] < 0.25, "montado e andando, não sai do convés (%.2f)" % fora[0])
	ver(p.montado and tr.bordo_de(p) == id and int(c["lado"]) == 0, "chegou montado")
	mont.montado = false
	p.set_montado(false)
	mont.queue_free()


func _sino() -> void:
	var id := "gelo"
	await pronta(id, 1)
	var c: Dictionary = tr.ilhas[id]
	var cais: Node3D = c["cais_c"]
	p.ir_para(tr.entrada(cais))
	await get_tree().create_timer(0.5).timeout
	ver(tr.texto_prompt(cais).contains("sino"), "a barca está do outro lado: %s" % tr.texto_prompt(cais))
	tr.interagir(p, cais)
	var t := await ate(func(): return not c["viaja"] and int(c["lado"]) == 0 and c["barca"].pronta(), 25.0)
	ver(t > 0.0 and t < 16.0, "a barca vazia chegou em %.1f s" % t)
	ver(tr.a_bordo(id).is_empty(), "sem ninguém a bordo")


func _acasos() -> void:
	var id := "charco"
	for acaso in ["monstros", "bau", "nevoa"]:
		await limpar()
		await pronta(id)
		var c: Dictionary = tr.ilhas[id]
		p.ir_para(no_conves(id))
		await get_tree().create_timer(0.6).timeout
		tr.zarpar(id)
		c["acaso"] = acaso
		await ate(func(): return c["fez"], 12.0)
		ver(c["fez"], "%s: aconteceu no meio do caminho" % acaso)
		match acaso:
			"monstros":
				ver(c["monstros"].size() == 2, "%d monstros a bordo" % c["monstros"].size())
				var t0: float = c["t"]
				var pior := [0.0]
				await ate(func(): return false, 5.0, func():
					for e in c["monstros"]:
						if is_instance_valid(e):
							var l: Vector3 = c["barca"].to_local(e.global_position)
							pior[0] = maxf(pior[0], maxf(maxf(absf(l.x) - 1.6, absf(l.z) - 4.4), absf(l.y - Barca.CONVES_Y) - 0.9)))
				ver(c["t"] == t0, "a barca espera a luta")
				ver(pior[0] < 0.4, "os monstros lutam no convés (%.2f)" % pior[0])
				ver(p.health < p.max_health, "e batem (vida %.0f)" % p.health)
				for e in c["monstros"]:
					if is_instance_valid(e):
						e.take_hit(1e6, null)
				await ate(func(): return float(c["luta"]) == 0.0, 6.0)
				ver(float(c["luta"]) == 0.0, "limpou o convés: segue viagem")
			"bau":
				ver(is_instance_valid(c.get("bau")), "o baú está no convés")
				await get_tree().create_timer(1.2).timeout
				var antes: int = Game.stock.get("madeira", 0) + Game.stock.get("sal", 0) + Game.stock.get("brasa", 0)
				tr.interagir(p, c["bau"])
				ver(c["bau"].opened, "o baú abre")
				print("     estoque ", antes, " -> ", Game.stock)
		var t := await ate(func(): return not c["viaja"], 25.0)
		ver(t >= 0.0 and int(c["lado"]) == 1, "%s: chegou" % acaso)
		ver(tr.bordo_de(p) == id, "%s: continua a bordo" % acaso)


func _seguro() -> void:
	var id := "cinzas"
	await limpar()
	await pronta(id)
	var c: Dictionary = tr.ilhas[id]
	# no meio do mar sem barca
	p.ir_para((c["caminho"][0] as Curve3D).sample_baked(18.0) + Vector3(0, -1.0, 0))
	var t := await ate(func(): return not main.relevo.no_mar(p.global_position) and p.global_position.y > RelevoScript.MAR_NIVEL, 5.0)
	ver(t >= 0.0, "quem aparece no mar volta ao cais mais perto em %.1f s" % t)
	# morre a bordo
	p.ir_para(no_conves(id))
	await get_tree().create_timer(0.6).timeout
	tr.zarpar(id)
	c["acaso"] = ""
	await get_tree().create_timer(5.0).timeout
	var pos: Array = main._lugar_para_salvar()
	var onde := Vector3(pos[0], 0, pos[1])
	ver(not main.relevo.no_mar(onde, 0.5), "salvar no meio do caminho guarda um lugar em terra (%.0f m do cais)" % Util.flat_dist(onde, c["cais_c"].global_position))
	p.health = 1.0
	p.take_damage(100000.0)
	ver(p.dead, "morreu a bordo")
	await get_tree().create_timer(1.0).timeout
	ver(c["barca"].to_local(p.global_position).length() < 5.0, "o corpo vai com a barca")
	t = await ate(func(): return not p.dead, 60.0)
	ver(t >= 0.0 and not main.relevo.no_mar(p.global_position), "renasceu em terra firme (%.0f m da vila)" % Vector2(p.global_position.x, p.global_position.z).length())
	await get_tree().create_timer(2.0).timeout
	ver(not main.relevo.no_mar(p.global_position), "e fica em terra")
