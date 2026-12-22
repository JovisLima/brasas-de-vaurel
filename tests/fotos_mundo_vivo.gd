## Fotos do mundo mais vivo: moradores no ofício, bichos, festa, medo, noite, água, arbustos e encontros.
## godot --path . --resolution 1600x900 res://tests/fotos_mundo_vivo.tscn -- <pasta>
## SO=nome1,nome2 tira só essas fotos (com Vulkan por software cada uma leva minutos).
## PARTE=oficios|tarde|festa|medo|noite|bichos|natureza|pousos|caminho (vírgulas); vazio = todas.
extends "res://tests/fotos_estilo2.gd"

const Util2 = preload("res://scripts/util.gd")

var _hora_fixa := -1.0


func _process(_delta: float) -> void:
	# a foto demora: o relógio do dia fica parado na hora pedida
	if _hora_fixa >= 0.0 and main != null and main.state == "playing":
		main.is_night = false
		main.phase_left = main.duracao_dia() * (1.0 - _hora_fixa)


func quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## Tira a foto olhando para `alvo` de `lado` (direção no chão), a `dist` metros e `alto` de altura.
func perto(nome: String, alvo: Vector3, lado: Vector3, dist: float, alto: float, mira := 0.8, n := 8) -> void:
	var so := OS.get_environment("SO")
	if so != "" and not nome in so.split(","):
		return
	var a := _no_chao(alvo)
	lado.y = 0.0
	cam(a + lado.normalized() * dist + Vector3(0, alto, 0), a + Vector3(0, mira, 0), 45.0)
	await quadros(n)
	await foto(nome)


func jogador(pos: Vector3) -> void:
	main.player.global_position = _no_chao(pos) + Vector3(0, 0.1, 0)
	main.player.velocity = Vector3.ZERO


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	var m = main.moradores
	var h0: float = main.altura(Vector3.ZERO)
	_hora_fixa = 0.3
	jogador(Vector3(0, 0, 9))
	await quadros(4)
	if _quer("oficios"):
		for par in [["lenha", "Zeca", "rachar"], ["bancada", "Bento", "martelar"], ["panela", "Rosa", "mexer"], ["galinhas", "Lia", "milho"], ["porta", "Tia", "varrer"], ["", "Zeca", "carregar"]]:
			# acha uma hora em que a pessoa está fazendo isso
			var g: Dictionary = m.gente.filter(func(x): return String(x["nome"]).begins_with(par[1]))[0]
			for k in 150:
				var h := 0.02 + k * 0.004
				if m.onde(g, h * main.duracao_dia())[5] == par[2]:
					_hora_fixa = h + 0.006
					break
			await quadros(5)
			var no: Node3D = g["no"]
			var f := -no.global_transform.basis.z
			await perto("oficio_%s" % par[2], no.position, f * 0.8 + f.cross(Vector3.UP), 4.2, 2.3)
		_hora_fixa = 0.3
		cam(Vector3(0, h0 + 24.0, 22.0), Vector3(0, h0, 1.0), 50.0)
		await quadros(5)
		await foto("vila_de_dia")
	if _quer("tarde"):
		_hora_fixa = 0.77
		await quadros(5)
		var fogo: Vector3 = main.pesca.FOGUEIRA_POS
		await perto("tarde_fogueira", fogo, Vector3(-0.2, 0, 1), 7.0, 4.6, 0.5)
		await perto("tarde_fogueira_perto", fogo, Vector3(-1, 0, 0.2), 4.6, 2.2, 0.5)
	if _quer("bichos"):
		_hora_fixa = 0.35
		var b = main.bichos_vila
		await quadros(4)
		await perto("bichos_galinhas", b.canteiro, Vector3(0.4, 0, 1), 5.5, 2.8, 0.3)
		jogador(b.cao["no"].position + Vector3(1.6, 0, 0.6))
		await quadros(6)
		await perto("bichos_cachorro", b.cao["no"].position, Vector3(0.5, 0, 1), 3.4, 1.5, 0.4)
		await perto("bichos_gato", b.gato["sentado"].position, Vector3(-0.4, 0, -1) if b.gato["sentado"].position.z > 0 else Vector3(0.4, 0, 1), 2.8, 1.3, 0.3)
		var bd: Dictionary = b.bandos[1]
		jogador(bd["pos"] + Vector3(14, 0, 0))
		await quadros(3)
		await perto("bichos_corvos_chao", bd["pos"], Vector3(0.3, 0, 1), 6.0, 2.6, 0.2)
		b.levantar(bd, bd["pos"] + Vector3(2, 0, 6))
		for k in 60:
			await quadros(1)
			if float(bd["t"]) > 1.1:
				break
		await perto("bichos_corvos_voo", bd["pos"], Vector3(0.3, 0, 1), 9.0, 2.6, 3.4, 1)
		var fl: Vector3 = main.flores[main.flores.size() / 3]
		jogador(fl + Vector3(3, 0, 0))
		await perto("bichos_borboletas", fl, Vector3(0.3, 0, 1), 5.0, 2.6, 0.4)
	if _quer("medo"):
		main.day = 4
		_hora_fixa = 0.86
		jogador(Vector3(0, 0, 9))
		await quadros(12)
		var c0: Dictionary = main.vila_arte.casas[0]
		await perto("medo_casa", c0["pos"] + Vector3(0, 0, 0), Vector3(-c0["pos"].x, 0, -c0["pos"].z), 8.0, 3.2, 1.4)
		cam(Vector3(0, h0 + 20.0, 20.0), Vector3(0, h0, 0.0), 50.0)
		await quadros(4)
		await foto("medo_vila")
		main.day = 1
	if _quer("festa"):
		main.day = 5
		Game.unlocks["festa:5"] = true
		_hora_fixa = 0.14
		jogador(Vector3(0, 0, 9))
		await quadros(10)
		cam(Vector3(0, h0 + 15.0, 16.0), Vector3(0, h0 + 1.0, 0.0), 50.0)
		await quadros(5)
		await foto("festa_praca")
		cam(Vector3(8.5, h0 + 2.6, 10.5), Vector3(2.0, h0 + 1.7, 0.0), 55.0)
		await quadros(3)
		await foto("festa_perto")
		main.day = 1
	if _quer("noite"):
		_hora_fixa = -1.0
		jogador(Vector3(0, 0, 9))
		main.is_night = true
		main.phase_left = main.NIGHT_LENGTH * 0.72
		await quadros(12)
		main.phase_left = main.NIGHT_LENGTH * 0.72
		cam(Vector3(0, h0 + 17.0, 18.0), Vector3(0, h0, -2.0), 50.0)
		await quadros(6)
		await foto("noite_janelas")
		main.is_night = false
		_hora_fixa = 0.3
		await quadros(8)
	if _quer("natureza"):
		_hora_fixa = 0.35
		var n = main.natureza
		var melhor := []
		for c in n.arbustos.values():
			for a in c:
				if main.guards.any(func(g): return is_instance_valid(g["no"]) and Util2.flat_dist(g["no"].global_position, a[0]) < 25.0):
					continue
				if melhor.is_empty() or a[1] > melhor[1]:
					if Util2.flat_dist(a[0], Vector3.ZERO) < 160.0 and Util2.flat_dist(a[0], Vector3.ZERO) > 60.0:
						melhor = a
		jogador(melhor[0] + Vector3(6, 0, 0))
		await perto("natureza_moita_antes", melhor[0], Vector3(0, 0, 1), 5.0, 2.8, 0.5)
		for k in 10:
			jogador(melhor[0] + Vector3(1.6 - k * 0.12, 0, 0.3))
			await quadros(1)
		await perto("natureza_moita_depois", melhor[0], Vector3(0, 0, 1), 5.0, 2.8, 0.5, 1)
		for i in [1, 4]:
			var l: Array = main.lagos[i]
			var beira: Vector3 = l[0] + Vector3(0, 0, float(l[1]) + 1.0)
			jogador(beira)
			await quadros(3)
			for k in 14:
				jogador(l[0] + Vector3(-1.4 + k * 0.18, 0, float(l[1]) - 1.45))
				await quadros(1)
			await perto("natureza_lago_%d" % i, p.global_position, Vector3(0.3, 0, 1), 6.0, 4.2, 0.2, 1)
	if _quer("pousos"):
		_hora_fixa = 0.45
		for i in main.encontros.acampamentos.size():
			var a: Dictionary = main.encontros.acampamentos[i]
			var f := Vector3(-sin(a["giro"]), 0, -cos(a["giro"]))
			jogador(a["pos"] + f * 9.5)
			await perto("pouso_%d" % i, a["pos"], f + f.cross(Vector3.UP) * 0.35, 9.0, 5.0, 0.6)
	if _quer("caminho"):
		_hora_fixa = 0.4
		await quadros(3)
		for i in mini(2, main.encontros.viajantes.size()):
			var v: Node3D = main.encontros.viajantes[i]["no"]
			jogador(v.position + Vector3(2.0, 0, 0.8))
			await quadros(5)
			await perto("caminho_viajante_%d" % i, v.position, Vector3(0.3, 0, 1), 6.5, 3.4, 1.0, 3)
		var lobos: Array = main.guards.filter(func(g): return g["area"] is String and g["area"] == "ronda")
		if not lobos.is_empty():
			var lobo = lobos[0]["no"]
			jogador(lobo.global_position + Vector3(20, 0, 8))
			for k in 40:
				await quadros(1)
				if lobo.target != null and Util2.flat_dist(lobo.global_position, lobo.target.global_position) < 6.0:
					break
			await perto("caminho_lobos", lobo.global_position, Vector3(0.4, 0, 1), 9.0, 4.5, 0.4, 1)
	get_tree().quit()
