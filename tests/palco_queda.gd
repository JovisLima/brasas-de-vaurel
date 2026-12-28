## A quebra do Sino-Brasa (queda_sino.gd) numa vila de mentira, sem o mapa: o sino, casas, muros, torres e uma portaria nos lugares
## de verdade. Serve para acertar rachadura, desabamento, câmera e clarão em um ou dois minutos.
##   export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json
##   xvfb-run -a godot --path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 30 --resolution 960x540 \
##     res://tests/palco_queda.tscn -- <pasta> [dia|noite] [nivel=1] [em=0.3,1.3,3.2,3.6,5,7,8.5] [so_rachas=1]
## so_rachas=1: só o sino de perto, com as três rachaduras de quem ainda está na luta.
extends "res://tests/palco_golpes.gd"

const Bell = preload("res://scripts/bell.gd")
const Cenas = preload("res://scripts/cenas.gd")
const Queda = preload("res://scripts/queda_sino.gd")
const Tripo = preload("res://scripts/tripo.gd")
const VilaArte = preload("res://scripts/vila_arte.gd")


class Nada extends Node:
	var visible := true
	func cancelar() -> void: pass
	func fechar() -> void: pass
	func levar_ao_lobby() -> void: pass
	func adiantar() -> void: pass


class Vila extends "res://tests/palco_golpes.gd".Palco:
	const AREAS := []
	const CAMERA_OFFSET := Vector3(0, 14, 10)
	var regioes: Array = []
	var bell
	var cenas
	var queda
	var votacao = Nada.new()
	var modo_foto = Nada.new()
	var diario = Nada.new()
	var hud = Nada.new()
	var carregando = null
	var montando := false
	var esperando_vila := false
	var camera_cena := false

	func fechar_telas() -> void:
		pass

	func _ao_lobby() -> void:
		pass


func _process(_delta: float) -> void:
	pass


func _enquadrar() -> void:
	pass


func _rodar(pedidos: Array) -> void:
	seed(7)
	var em := [0.35, 1.4, 2.4, 3.2, 3.4, 3.7, 4.4, 5.2, 6.2, 7.6, 8.5, 8.8]
	var nivel := 1
	var so_rachas := false
	for a: String in pedidos:
		if a.begins_with("em="):
			em = Array(a.substr(3).split(",")).map(func(x): return float(x))
		elif a.begins_with("nivel="):
			nivel = int(a.substr(6))
		elif a == "so_rachas=1":
			so_rachas = true
	palco.queue_free()
	var v := Vila.new()
	palco = v
	add_child(v)
	v.camera = cam
	Fx.world = v
	Game.main_ref = v
	v.player = Node3D.new()
	v.add_child(v.player)
	v.player.global_position = Vector3(0, 0, 60)
	v.bell = Bell.new()
	v.add_child(v.bell)
	v.bell.level = nivel
	v.bell.mostrar_nivel()
	v.cenas = Cenas.new()
	v.cenas.main = v
	v.add_child(v.cenas)
	v.queda = Queda.new()
	v.queda.main = v
	v.queda.forcar = true
	v.queda.ao_fim = func(): pass
	v.add_child(v.queda)
	cam.far = 400.0
	if so_rachas:
		cam.global_position = Vector3(2.4, 3.2, 8.6)
		cam.look_at(Vector3(0, 3.6, 0))
		for f in [0.65, 0.35, 0.15]:
			v.bell.health = v.bell.max_health * f
			await _segundos(0.3)
			await _foto("racha_%02d_a" % int(f * 100))
			await _segundos(1.0)
			await _foto("racha_%02d_b" % int(f * 100))
		get_tree().quit()
		return
	_vila(v)
	await _segundos(0.3)
	v.bell.health = 0.0
	v.queda.comecar()
	for t in em:
		while v.queda._t < t:
			await get_tree().process_frame
		await _foto("queda_%04.1f" % t)
	OS.delay_msec(1500)
	get_tree().quit()


func _segundos(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto ", nome)


func _peca(v: Node3D, arq: String, tam: Vector3, pos: Vector3, giro: float) -> void:
	var n := Node3D.new()
	v.add_child(n)
	n.position = pos
	n.rotation.y = giro
	Tripo.objeto(n, arq, tam)


func _vila(v: Node3D) -> void:
	for l in VilaArte.LUGARES:
		var a := deg_to_rad(float(l[0]))
		var p := Vector3(cos(a), 0, sin(a)) * float(l[1])
		var t: Dictionary = VilaArte.TIPOS[l[2]]
		_peca(v, "vil_casa_" + String(l[2]), Vector3(t["largura"], 0, t["fundo"]), p, atan2(-p.x, -p.z))
	for i in 56:
		var a := TAU * i / 56.0
		if fposmod(a, PI / 2.0) > PI / 4.0 - 0.2 and fposmod(a, PI / 2.0) < PI / 4.0 + 0.2:
			continue
		_peca(v, "vil_muro_n2", Vector3(2.9, 2.6, 1.0), Vector3(cos(a), 0, sin(a)) * 25.0, PI * 0.5 - a)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		_peca(v, "vil_portao", Vector3(11.0, 6.0, 2.6), Vector3(cos(a), 0, sin(a)) * 25.0, PI * 0.5 - a)
		_peca(v, "vil_torre_n2", Vector3(2.7, 5.6, 2.7), Vector3(cos(a + 0.3), 0, sin(a + 0.3)) * 21.0, -a)
	_peca(v, "vil_forja", Vector3(0, 3.0, 0), Vector3(12.9, 0, 0), -PI * 0.5)
	_peca(v, "vil_poco", Vector3(0, 2.6, 0), Vector3(0, 0, 14.0), 0.0)
	_peca(v, "vil_serraria", Vector3(4.4, 0, 0), Vector3(-5.5, 0, 16.8), PI)
	_peca(v, "vil_banca", Vector3(0, 2.6, 0), Vector3(0, 0, -16.5), 0.0)
