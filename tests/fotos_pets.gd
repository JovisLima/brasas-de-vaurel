## Fotos do que os pets fazem pelo dono: setas do Ecozinho e do Silencinho, botão do inventário, viagem ao Baú, luz do
## Tecelãozinho e aviso do Badalinho. A tela do lobby com a ajuda de cada um: tests/fotos_lobby.tscn (12_personagem_mascote).
## godot --path . --fixed-fps 60 --resolution 1600x900 res://tests/fotos_pets.tscn -- <pasta>
## IDIOMA=en
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	super()


## Só desenha perto da foto: na nuvem, sem placa de vídeo, desenhar cada quadro da espera levava muitos minutos (precisa
## do --fixed-fps 60).
func espera(s: float) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	print("vai fotografar: ", nome)
	for i in 8:
		await get_tree().process_frame
	await super(nome)


func _mascote(id: String) -> void:
	main.mascotes.escolher(id)
	await espera(1.2)


func _perto_de(no: Node3D, dist: float) -> void:
	var p = main.player
	var para: Vector3 = (Vector3.ZERO - no.global_position).normalized() * dist
	var q: Vector3 = no.global_position + para
	p.global_position = Vector3(q.x, main.altura(q) + 0.2, q.z)
	p.velocity = Vector3.ZERO
	await espera(2.0)


func _run() -> void:
	var p = main.player
	if OS.has_environment("IDIOMA"):
		load("res://scripts/idioma.gd").aplicar(OS.get_environment("IDIOMA"))
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	print("temporada pronta")
	await espera(4.0)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.tempo.definir("")
	Save.account["mascotes"] = main.mascotes.MASCOTES.keys()
	for k in [["madeira", 50], ["pedra", 55], ["sal", 25]]:
		Game.coletar(p, k[0], k[1])
	await _mascote("eco")
	var minerio = main.pets._acha("eco").filter(func(a): return a[0].global_position.y > -60.0 and not main.na_nevoa(a[0].global_position))[0][0]
	await _perto_de(minerio, 6.0)
	await foto("01_ecozinho")
	main.abrir_inventario()
	await espera(1.0)
	await foto("02_inventario")
	main.inventario.bt_pet.pressed.emit()
	await espera(0.9)
	await foto("03_buscar_sai")
	await espera(2.0)
	await foto("04_buscar_fora")
	main.pets.encerrar(1)
	await _mascote("silencio")
	await _perto_de(main.chests.filter(func(c): return not c.opened and not main.na_nevoa(c.global_position))[0], 7.0)
	await foto("05_silencinho")
	p.global_position = Vector3(26, main.altura(Vector3(26, 0, 66)) + 0.2, 66)
	main.is_night = true
	main.phase_left = 80.0
	main.levas = [[20.0, 11, false]]
	main.leva_atual = 1
	await _mascote("carapacu")
	await espera(2.5)
	await foto("06_noite_outro")
	await _mascote("tecelao")
	await espera(2.5)
	await foto("07_noite_tecelaozinho")
	main.levas = [[70.0, 11, false]]
	main.phase_left = 81.0
	await _mascote("arauto")
	await foto("08_badalinho")
	get_tree().quit()
