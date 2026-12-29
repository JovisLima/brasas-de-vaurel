## Teste dos bichos de enfeite (scripts/fauna_viva.gd), sem tela: todo bioma tem moradores, as aves levantam
## voo e voltam, quem foge se afasta, ninguém fica dentro da água, os patos respeitam o lago e o mar tem bichos.
## Uso: godot --headless --path . res://tests/fauna_viva.tscn
extends Node

const Util = preload("res://scripts/util.gd")

var main
var falhas: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	Save.delete_season()
	Save.account["personagem"] = {"nome": "Teste", "sexo": "f"}
	get_tree().create_timer(280.0, true, false, true).timeout.connect(func():
		print("FAUNA VIVA FALHOU: tempo esgotado")
		get_tree().quit(2))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func ver(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", o_que)
	if not cond:
		falhas.append(o_que)


## Passa `s` segundos só para os bichos, com o jogador parado onde está.
func passar(s: float) -> void:
	for i in int(s * 30.0):
		main.fauna_viva._process(1.0 / 30.0)


func por(pos: Vector3) -> void:
	pos.y = main.altura(pos) + 0.3
	main.player.global_position = pos
	main.player.velocity = Vector3.ZERO
	# chegou de longe: o que estava em volta já nasceu antes
	main.fauna_viva._t = 0.0
	main.fauna_viva._conta = 0.0
	main.fauna_viva._vazias.clear()
	main.fauna_viva.grupos.clear()


func _run() -> void:
	await get_tree().create_timer(0.3, true, false, true).timeout
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	var f = main.fauna_viva
	f.set_process(false)
	main.is_night = false
	for nome in f.ESPECIES:
		ver(f._desenho.has(nome), "modelo carregado: %s" % nome)
		if f.ESPECIES[nome].has("voa"):
			ver(f.ESPECIES[nome]["voa"][0] == nome + "_voando", "%s foge voando com o próprio corpo" % nome)
	var vistos := {}
	var custo := 0.0
	var medidas := 0
	var maximo := 0
	for r in main.regioes:
		var biomas := 0
		for k in 6:
			por(r["centro"] + Vector3(cos(k * 1.05), 0, sin(k * 1.05)) * 22.0 * (k % 3))
			passar(0.4)
			biomas = maxi(biomas, f.grupos.size())
			var n := 0
			for g in f.grupos.values():
				vistos[g["tipo"]] = true
				n += g["aves"].size()
			maximo = maxi(maximo, n)
			var t0 := Time.get_ticks_usec()
			passar(1.0)
			custo += Time.get_ticks_usec() - t0
			medidas += 30
		ver(biomas >= 4, "%s: até %d grupos à volta do jogador" % [r["bioma"], biomas])
	print("espécies vistas: ", vistos.keys(), "; máximo de bichos juntos: ", maximo)
	print("custo por quadro: %.2f ms" % (custo / medidas / 1000.0))
	ver(vistos.size() >= 16, "variedade: %d espécies" % vistos.size())
	# aves levantam voo e voltam; quem corre se afasta
	for tipo in ["azulao", "lebre", "suricato", "capivara"]:
		var c: Vector3 = main.regioes[0]["centro"]
		var onde := Vector3.INF
		for k in 400:
			var q := c + Vector3(randf_range(-60, 60), 0, randf_range(-60, 60))
			if f._chao_bom(q, 3.0):
				onde = q
				break
		por(onde + Vector3(30, 0, 0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var g: Dictionary = f._grupo(tipo, onde, 4, rng)
		f.grupos[Vector2i(999, 999)] = g
		main.player.global_position = onde + Vector3(1.5, 0.3, 0)
		passar(1.6)
		var longe := 0
		for b in g["aves"]:
			if b["estado"] in ["voa", "toca"] or Util.flat_dist(b["pos"], main.player.global_position) > 2.0:
				longe += 1
		ver(longe >= 3, "%s reage a quem chega (%d de 4)" % [tipo, longe])
		main.player.global_position = onde + Vector3(34, 0.3, 0)
		passar(40.0)
		var volta: int = g["aves"].filter(func(b): return b["estado"] in ["parado", "anda"]).size()
		ver(volta == 4, "%s se acalma depois (%d de 4)" % [tipo, volta])
		var molhado: int = g["aves"].filter(func(b): return main.em_lago(b["pos"]) or main.altura(b["pos"]) < main.relevo.MAR_NIVEL).size()
		ver(molhado == 0, "%s não entra na água" % tipo)
	# caça: o golpe derruba, o grupo foge, dá pouco XP e ninguém levanta
	for tipo in ["lebre", "capivara", "azulao"]:
		var onde := Vector3.INF
		for k in 400:
			var q: Vector3 = main.regioes[0]["centro"] + Vector3(randf_range(-60, 60), 0, randf_range(-60, 60))
			if f._chao_bom(q, 3.0):
				onde = q
				break
		por(onde)
		main.player.global_position = Vector3(onde.x + 30.0, main.altura(onde) + 0.3, onde.z)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var g: Dictionary = f._grupo(tipo, onde, 3, rng)
		f.grupos.clear()
		f.grupos[Vector2i(998, 998)] = g
		var b: Dictionary = g["aves"][0]
		var golpes := 0
		var xp0: int = main.ProgressaoScript.xp_de(main.player.oficio)
		while b["estado"] != "morto" and golpes < 5:
			# em cima dele, de frente: o caminho inteiro do golpe do jogador
			var alvo: Vector3 = b["pos"]
			main.player.global_position = Vector3(alvo.x + 0.8, main.altura(alvo) + 0.3, alvo.z)
			main.player.facing = Vector3.LEFT
			main.player._attack()
			golpes += 1
			f._t += 0.5
		var xp: int = main.ProgressaoScript.xp_de(main.player.oficio) - xp0
		ver(b["estado"] == "morto" and golpes == (2 if tipo == "capivara" else 1), "%s cai com %d golpe(s)" % [tipo, golpes])
		ver(xp >= 1 and xp <= 9, "%s dá pouco XP (%d)" % [tipo, xp])
		ver(g["aves"].all(func(o): return o["estado"] in ["morto", "foge", "voa", "toca"]), "o resto do grupo de %s foge" % tipo)
		passar(8.0)
		ver(b["estado"] == "morto" and float(b["some"]) >= 1.0, "%s some depois de caído" % tipo)
	# a flecha alcança de longe
	var g_t: Dictionary = f._grupo("lebre", main.regioes[0]["centro"], 1, RandomNumberGenerator.new())
	f.grupos.clear()
	f.grupos[Vector2i(998, 998)] = g_t
	var pos_t: Vector3 = g_t["aves"][0]["pos"]
	f.atingir(func(q: Vector3, r: float) -> bool: return Util.dist_linha(q, pos_t - Vector3(9, 0, 0), pos_t + Vector3(1, 0, 0)) < 0.3 + r, pos_t - Vector3(9, 0, 0), true)
	ver(g_t["aves"][0]["estado"] == "morto", "o tiro derruba quem está na linha dele")
	# lagos
	ver(f.lagos.size() >= 2, "%d lagos com patos" % f.lagos.size())
	for l in f.lagos:
		por(l["centro"] + Vector3(l["raio"] + 3.0, 0, 0))
		var fora := 0
		for i in 60:
			passar(0.3)
			for p in l["patos"]:
				if f._volta_lago(l, p, float(l["t"]) - float(p["atras"])).length() > float(l["raio"]) + 0.01:
					fora += 1
		ver(fora == 0, "patos dentro do lago de %.1f m" % l["raio"])
	# mar: anda até uma praia e espera os bichos se acharem
	var praia := Vector3.INF
	for i in 6000:
		var a := randf() * TAU
		var q := Vector3(cos(a), 0, sin(a)) * randf_range(120.0, main.MAPA_RAIO - 60.0)
		var dc: float = main.relevo.dist_costa(q)
		if dc > -5.0 and dc < -2.5:
			praia = q
			break
	ver(praia != Vector3.INF, "achou uma praia")
	por(praia)
	passar(40.0)
	var no_mar: Array = f.mares.filter(func(c): return c["centro"] != Vector3.INF and Util.flat_dist(c["centro"], praia) < 46.0).map(func(c): return c["tipo"])
	print("no mar: ", no_mar)
	ver(no_mar.size() >= 3, "bichos no mar perto da praia: %d tipos" % no_mar.size())
	if falhas.is_empty():
		print("FAUNA VIVA OK")
	else:
		print("FAUNA VIVA FALHOU: ", falhas)
	get_tree().quit(0 if falhas.is_empty() else 1)
