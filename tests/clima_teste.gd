## Teste do clima mudando o mapa: transições, lagos, focos de fogo, apagar, moradores e poças.
## godot --headless --path . res://tests/clima_teste.tscn
extends Node

const Util = preload("res://scripts/util.gd")

var main
var falhas := 0


func _ready() -> void:
	seed(77)
	Save.season_path = "user://teste_clima_temporada.json"
	Save.account_path = "user://teste_clima_conta.json"
	Save.delete_season()
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(cond: bool, o_que: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + o_que)
	if not cond:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _run() -> void:
	var p = main.player
	await quadros(5)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await quadros(5)
	var cl = main.clima
	var inc = main.incendios
	check(cl.neve + cl.calor + cl.molhado + cl.queimado == 0.0 and cl.estado_lago == "agua", "começa com o mapa normal")

	# nevasca: a neve cresce aos poucos, o lago congela e aguenta o jogador
	main.tempo.definir("nevasca")
	for i in 10:
		cl.avancar(1.0)
	check(cl.neve > 0.15 and cl.neve < 0.3 and cl.estado_lago == "agua", "a neve se acumula devagar e o lago ainda não aguenta")
	cl.pular()
	await quadros(3)
	check(cl.neve == 1.0 and cl.estado_lago == "gelo", "nevasca completa congela os lagos")
	var l: Array = main.lagos[0]
	var nivel: float = main.relevo.nivel_lago(0)
	p.global_position = Vector3(l[0].x, nivel + 1.0, l[0].z)
	await quadros(90)
	check(absf(p.global_position.y - nivel) < 0.35, "o jogador fica em pé no gelo (%.2f de %.2f)" % [p.global_position.y, nivel])
	check(cl.piso_em(p.global_position) == "gelo" and cl.piso_em(Vector3(0, 0, 30)) == "neve", "o chão responde gelo e neve")
	main.tempo.definir("")
	cl.pular()
	await quadros(3)
	check(cl.neve == 0.0 and cl.molhado == 0.0 and cl.estado_lago == "agua", "o mapa volta ao normal")
	check(Util.flat_dist(p.global_position, l[0]) > float(l[1]), "quem estava no gelo vai para a margem")

	# chuva de cinzas: seca, ferve, queima
	p.global_position = Vector3(0, 1, 6)
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.7
	main.tempo.definir("chuva_cinzas")
	cl.pular()
	await quadros(3)
	check(cl.estado_lago == "seco" and cl.fervura == 1.0, "o calor seca os lagos e ferve o mar")
	p.global_position = Vector3(l[0].x, nivel + 0.6, l[0].z)
	await quadros(60)
	check(p.global_position.y < nivel - 0.4, "dá para descer no lago seco")
	check(cl.piso_em(p.global_position) == "lama", "o leito responde lama")
	p.global_position = Vector3(0, 1, 6)
	check(inc.mato.size() >= 40, "há queimadas pelo mapa (%d)" % inc.mato.size())
	check(inc.vila.size() == inc.VILA_INICIO, "a vila começa com %d focos (%d)" % [inc.VILA_INICIO, inc.vila.size()])
	check(inc.vila.any(func(q): return q["tipo"] == "casa") and inc.vila.any(func(q): return q["tipo"] != "casa"), "o fogo pega em casa e em torre ou portão")
	check(inc.mato.all(func(q): return main.dist_trilha(q["pos"]) > float(q["raio"])), "nenhuma queimada fecha uma trilha")
	for q in inc.vila:
		if q["tipo"] == "casa":
			check(inc._telhado(q["casa"], RandomNumberGenerator.new(), 5).size() == 5, "a chama acha o telhado da casa")
	var obra: Dictionary = inc.vila.filter(func(q): return q["tipo"] != "casa")[0]
	var a = obra["alvo"]
	var antes: float = a.health
	inc._cuidar_da_vila(10.0, 1.0)
	check(is_equal_approx(a.health, antes - a.max_health * 0.05), "o fogo tira 0,5%% da vida por segundo (%s: %.0f -> %.0f)" % [obra["tipo"], antes, a.health])
	inc._cuidar_da_vila(1000.0, 1.0)
	check(is_equal_approx(a.health, a.max_health * inc.VIDA_MINIMA), "o fogo sozinho não derruba nada")
	# queima quem encosta; o Traje de Brasa protege
	main.teste_dev.imortal = false
	p.global_position = obra["pos"] + Vector3(0, 0.2, 0)
	p.health = p.max_health
	inc._dano_t = 0.0
	inc._queimar_gente(0.1, 1.0)
	check(p.health < p.max_health, "encostar no fogo tira vida")
	p.health = p.max_health
	p.traje = "traje_brasa"
	inc._dano_t = 0.0
	inc._queimar_gente(0.1, 1.0)
	check(p.health == p.max_health, "o Traje de Brasa protege do fogo")
	p.traje = ""
	# apagar com E
	check(main._nearest_station(p) == obra["no"], "o E perto do portão em chamas é para apagar")
	for k in 4:
		main.interact(p)
	check(not inc.vila.has(obra), "quatro baldes apagam o foco")
	# moradores: vão até o foco e ajudam pouco
	inc._novo_foco("casa")
	var alvo_m: Dictionary = inc.vila[0]
	var v0: float = alvo_m["vida"]
	Engine.time_scale = 4.0
	var visto := 0
	for k in 900:
		await get_tree().physics_frame
		main.phase_left = main.duracao_dia() * 0.7
		visto = maxi(visto, main.brigada.ajudando)
		if visto >= 5 and k > 700:
			break
	Engine.time_scale = 1.0
	check(visto >= 5 and main.brigada.jogados >= 3, "correm ao poço, enchem e jogam baldes (%d com balde, %d jogados)" % [visto, main.brigada.jogados])
	check(visto >= 2, "moradores chegam para ajudar (%d)" % visto)
	check(float(alvo_m["vida"]) < v0 and float(alvo_m["vida"]) > v0 * 0.7, "a ajuda deles é pequena (%.2f de %.2f)" % [alvo_m["vida"], v0])
	# coop: a fotografia reproduz os focos
	var ft: Dictionary = bytes_to_var(var_to_bytes(cl.foto()))
	var ids: Array = inc.vila.map(func(q): return q["id"])
	while not inc.vila.is_empty():
		inc._tirar(inc.vila[0])
	cl.neve = 0.0
	inc.aplicar_rede(ft["f"])
	check(inc.vila.map(func(q): return q["id"]) == ids, "o convidado monta os mesmos focos")

	# chuva apaga e empoça
	main.tempo.definir("chuva")
	cl.pular()
	await quadros(3)
	check(inc.vila.is_empty() and inc.forca() == 0.0, "sem o calor o fogo acaba")
	check(cl.molhado == 1.0 and cl.estado_lago == "agua", "a chuva molha e o lago volta")
	for k in 200:
		if cl._ruido(0.5, 0.5) > 0.0:
			break
		await get_tree().process_frame
	var pocas := 0
	for ix in 60:
		for iz in 60:
			if cl.poca_em(Vector3(-60 + ix * 2.0, 0, -60 + iz * 2.0)) > 0.5:
				pocas += 1
	check(pocas > 60 and pocas < 1100, "poças em parte do chão (%.0f%%)" % (pocas / 36.0))
	print("CLIMA OK" if falhas == 0 else "CLIMA FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)
