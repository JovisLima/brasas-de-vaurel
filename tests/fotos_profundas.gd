## Fotos das Fendas Profundas dentro do jogo: a tela como o jogador vê em cada andar, os golpes dos doze inimigos e os chefes.
## (tests/fotos_fundo.gd tira as dos modelos e do cenário sem abrir o mapa.)
## xvfb-run -a godot --path . --rendering-driver vulkan --rendering-method forward_plus --fixed-fps 20 --resolution 1280x720 \
##   res://tests/fotos_profundas.tscn -- <pasta> [tela] [golpes] [chefes] [fim] [giz] [porta] [so=<kind>] [andar=<n>]
extends "res://tests/fotos_ordem.gd"

const Profundas = preload("res://scripts/fendas_profundas.gd")
const Util = preload("res://scripts/util.gd")
## Quem, a que distância do jogador e quantos segundos depois de o golpe começar sai a foto.
const GOLPES := [["arrasta_corrente", 6.5, 0.85], ["porteiro_bronze", 3.2, 0.55], ["vaza_bronze", 6.0, 1.7], ["sineta", 9.0, 1.4], ["coro_fundo", 5.0, 1.5],
	["vidreiro", 5.0, 1.3], ["carcereiro", 5.0, 1.1], ["enguia", 5.0, 0.4], ["isca_palida", 3.6, 0.5], ["cicatriz", 3.0, 0.3], ["revoada", 3.0, 0.3], ["sineiro_afundado", 2.6, 0.3]]

var f
var so := ""


func _ready() -> void:
	Profundas.forcar = true
	super()


func _andar(n: int, quem_vence := false) -> void:
	f.semente = 77
	f._ir_para_o_andar(n, [p])
	await ate(func(): return f.andar == n and f._mudando <= 0.0, 4.0)
	await espera(3.2)
	main._update_lighting(3.0)
	main._update_lighting(3.0)


func _run() -> void:
	p = main.player
	pasta = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	var partes := Array(OS.get_cmdline_user_args()).slice(1)
	var andar := 1
	for a in partes:
		if a.begins_with("so="):
			so = a.trim_prefix("so=")
		if a.begins_with("andar="):
			andar = int(a.trim_prefix("andar="))
	Game.settings["tremor"] = false
	get_viewport().disable_3d = true
	cam = Camera3D.new()
	cam.far = 900.0
	cam.cull_mask &= ~(1 << 19)
	add_child(cam)
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.phase_left = 9999.0
	main.teste_dev.imortal = true
	await espera(0.5)
	f = main.masmorra.profundas
	main.masmorra.abrir()
	f.estado = "porta"
	main.masmorra.entrar(p)
	if "porta" in partes:
		f._aplicar_visual()
		p.global_position = f.porta.global_position + Vector3(3.0, 0.2, 1.5)
		main.camera.current = true
		await espera(2.0)
		await foto("porta-da-caverna")
		perto(f.porta.global_position + Vector3(0, 2.4, 0), Vector3(9, 4, 3), 50.0)
		await foto("porta-da-caverna-perto", false)
	await _andar(andar)
	for parte in ["tela", "golpes", "chefes", "fim", "giz"]:
		if parte in partes:
			await call("_" + parte)
	get_tree().quit()


func _tela() -> void:
	await foto("tela-%d-entrada" % f.andar)
	perto(f.CENTRO + Vector3(0, -2, 0), Vector3(0, 21, 25), 52.0)  # como na imagem de referência
	await foto("vista-%d" % f.andar, false)
	main.camera.current = true
	var s: Dictionary = f.planta["salas"][f.planta["chefe"]]
	p.global_position = f.CENTRO + s["meio"] + Vector3(0, 0.2, 5.0)
	await espera(2.0)
	await foto("tela-%d-chefe" % f.andar)


func _sozinho(kind: String, longe: float):
	for e in f.inimigos:
		if is_instance_valid(e) and e != f.chefe:
			e.free()
	f.inimigos = f.inimigos.filter(func(e): return is_instance_valid(e))
	p.global_position = f.CENTRO + Vector3(-longe / 2.0, 0.1, 0)
	p.velocity = Vector3.ZERO
	var e = f.nascer(kind, f.CENTRO + Vector3(longe / 2.0, 0, 0), 0)
	duro(e)
	e._especial_cd = 0.2
	return e


func _golpes() -> void:
	for g in GOLPES:
		if so != "" and so != g[0]:
			continue
		var e = _sozinho(g[0], g[1])
		if g[0] in ["coro_fundo", "vidreiro"]:
			for x in [Vector3(3.6, 0, 2.9), Vector3(0.5, 0, -2.8)]:
				var a = f.nascer("sineiro_afundado", f.CENTRO + x, 0)
				a.speed = 0.0
				a.damage = 0.0
				a.attack_cd = 99.0
		perto(f.CENTRO + Vector3(0, 1.4, 0), Vector3(1.5, 6.5, 10.5), 42.0)
		await ate(func(): return e._gesto != "" or e.windup_left > 0.0 or (g[0] in ["enguia", "isca_palida"] and e.modo == 0), 6.0)
		await espera(float(g[2]))
		perto((p.global_position + e.global_position) / 2.0 + Vector3(0, 1.2, 0), Vector3(1.0, 5.0, 8.0), 42.0)
		await foto("golpe-" + g[0], false)
		if so != "":  # de perto, e depois o golpe comum
			perto(e.global_position + Vector3(0, 1.3, 0), Vector3(-2.9, 0.9, 4.2), 42.0)
			await foto("perto-" + g[0], false)
			e._especial_cd = 99.0
			await ate(func(): return e._gesto == "" and e.windup_left > 0.0, 8.0)
			await espera(e.windup_left * 0.6)
			await foto("ataque-" + g[0], false)


func _chefes() -> void:
	for n in range(1, 6):
		if n != f.andar:
			if so != "" and so != str(n):
				continue
			await _andar(n)
		for e in f.inimigos:
			if is_instance_valid(e) and e != f.chefe:
				e.free()
		f.inimigos = [f.chefe]
		p.global_position = f.CENTRO + f.planta["salas"][f.planta["chefe"]]["meio"] + Vector3(0, 0.2, 5.0)
		main.camera.current = true
		var c = f.chefe
		duro(c)
		await espera(0.8)
		c._especial_cd = 0.0
		await ate(func(): return c._gesto != "" or c.windup_left > 0.0, 6.0)
		await espera(0.45)
		await foto("chefe-%d" % n)


## O desenho a giz de cada andar, na tela do jogo e de cima; no quinto, também o que se lê nele.
func _giz() -> void:
	for n in range(f.andar, 6):
		if n != f.andar:
			await _andar(n)
		for e in f.inimigos:
			if is_instance_valid(e) and e != f.chefe:
				e.free()
		f.inimigos = [f.chefe]
		p.global_position = f.desenho.global_position + Vector3(1.6, 0.2, 2.4)
		main.camera.current = true
		await espera(1.6)
		await foto("giz-%d" % n)
		perto(f.desenho.global_position, Vector3(0, 5.6, 2.6), 50.0)
		await foto("giz-%d-perto" % n, false)
		if so == "um":
			return
	main.camera.current = true
	f.interagir(p, f.desenho)
	await espera(0.6)
	await foto("giz-ler")
	main.menu.close()


## A porta que não abre: como o jogador a vê, a cena inteira (uma foto no meio de cada tomada), as vagas acesas e a conversa.
## Só com andar=5. Os pedaços da conta ficam só na memória.
func _fim() -> void:
	Save.account["pedacos_sino"] = ["alvorem", "charco"]
	Save.account["viu_porta_funda"] = false
	f.fim.acender()
	main.cenas.forcar = true
	var meio: Vector3 = f.CENTRO + f.planta["salas"][f.planta["chefe"]]["meio"]
	p.global_position = meio + (f.fim.global_position - meio) * 0.35 + Vector3(0, 0.2, 0)
	f.chefe.health = 0.0
	f.chefe._remove()
	main.camera.current = true
	await espera(1.5)
	await foto("fim-0-jogo")
	await ate(func(): return main.cenas.ativo, 6.0)
	var i := 0
	while main.cenas.ativo:
		var dura: float = main.cenas._tomadas[main.cenas._i][4]
		await ate(func(): return not main.cenas.ativo or main.cenas._t > dura * 0.5, 9.0)
		i += 1
		await foto("fim-%d" % i, true)
		var agora: int = main.cenas._i
		await ate(func(): return not main.cenas.ativo or main.cenas._i != agora, 9.0)
	p.global_position = f.fim.barqueiro.global_position + f.fim.global_basis.z * 2.0
	await espera(1.2)
	f.interagir(p, f._do_fim[0])
	await espera(0.6)
	await foto("fim-conversa")
	main.menu.close()
	f.interagir(p, f._do_fim[1])
	await ate(func(): return main.menu.is_open, 5.0)
	await espera(0.3)
	await foto("fim-ler")
	main.menu.close()
	f.interagir(p, f.baus[-1])
	await ate(func(): return main.cenas.ativo, 4.0)
	await espera(0.75)
	await foto("fim-pedaco-1")
	await espera(1.6)
	await foto("fim-pedaco-2")
	await ate(func(): return not main.cenas.ativo, 6.0)
	await espera(0.4)
	await foto("fim-depois")
