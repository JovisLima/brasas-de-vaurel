## Filma, sem o mapa, os gestos de camada_acoes.gd: pescar, construir, beber o frasco (parado e correndo) e reerguer.
## xvfb-run godot --path . --rendering-driver opengl3 --resolution 960x540 --fixed-fps 30 res://tests/video_acoes.tscn -- <pasta> [m|f] [arma] [cenas] [de lado: 1]
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Util = preload("res://scripts/util.gd")

var pasta := ""
var cam: Camera3D
var titulo: Label
var _n := 0
var vel := Vector3.ZERO
var eu := []
var olha := Vector3(0, 0.95, 0)
var de := Vector3(3.6, 1.6, 4.2)
var lado := false
var gravar := true


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0]
	var sexo: String = a[1] if a.size() > 1 else "m"
	var arma: String = a[2] if a.size() > 2 else "machado_madeira"
	var cenas: PackedStringArray = a[3].split(",") if a.size() > 3 else PackedStringArray(["pesca", "obra", "beber", "correndo", "reergue"])
	lado = a.size() > 4 and a[4] == "1"
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.56, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.78)
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	sol.shadow_enabled = true
	add_child(sol)
	cam = Camera3D.new()
	cam.fov = 40
	add_child(cam)
	var chao := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = WorldBoundaryShape3D.new()
	chao.add_child(f)
	add_child(chao)
	Util.mesh(self, _placa(Vector2(80, 80)), Color(0.42, 0.46, 0.36))
	Util.mesh(self, _placa(Vector2(9, 7)), Color(0.2, 0.42, 0.55), Vector3(0, 0.012, 5.4))
	var ui := CanvasLayer.new()
	add_child(ui)
	titulo = Label.new()
	titulo.add_theme_font_size_override("font_size", 24)
	titulo.position = Vector2(24, 20)
	ui.add_child(titulo)
	eu = _boneco(sexo, arma, Vector3.ZERO)
	_run.call_deferred(cenas, "f" if sexo == "m" else "m")


func _placa(t: Vector2) -> PlaneMesh:
	var p := PlaneMesh.new()
	p.size = t
	return p


func _boneco(sexo: String, arma: String, pos: Vector3) -> Array:
	var raiz := CharacterBody3D.new()
	raiz.position = pos
	add_child(raiz)
	var visual := Node3D.new()
	visual.rotation.y = PI  # o modelo olha para -Z dentro do visual: aqui a frente é +Z
	raiz.add_child(visual)
	var m := VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
	var punho := Equipamento.punho(m)
	Equipamento.arma(punho, arma)
	var c = Corpo.montar(m, raiz, punho)
	c.set_arma(arma)
	return [raiz, visual, c]


func seg(s: float) -> void:
	for i in roundi(s * 30.0):
		await get_tree().process_frame
		(eu[0] as Node3D).position += vel * get_process_delta_time()
		var o: Vector3 = (eu[0] as Node3D).position + olha
		cam.position = (eu[0] as Node3D).position + (Vector3(-de.x, de.y, de.z) if lado else de)
		cam.look_at(o)
		if gravar:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(pasta.path_join("q_%04d.jpg" % _n), 0.92)
			_n += 1


func _run(cenas: PackedStringArray, outro: String) -> void:
	gravar = false
	await seg(0.8)
	gravar = true
	var c = eu[2]
	for cena in cenas:
		titulo.text = {"pesca": "Pescar", "obra": "Construir", "beber": "Beber o frasco", "correndo": "Beber correndo", "reergue": "Reerguer aliado"}[cena]
		print("CENA %s %d" % [cena, _n])
		await seg(0.4)
		match cena:
			"pesca":
				olha = Vector3(0, 1.0, 1.9)
				de = Vector3(7.6, 2.8, 2.6)
				c.agir("pesca_lanca", Vector3(0.3, 0.02, 4.4))
				await seg(3.0)
				c.agir("pesca_fisgou", c.acao_ponto)
				await seg(0.8)
				c.agir("pesca_puxa", c.acao_ponto)
				await seg(2.2)
				c.agir("pesca_lanca", Vector3(-0.8, 0.02, 4.6))
				await seg(1.8)
				c.agir("pesca_recolhe", c.acao_ponto)
				await seg(1.0)
			"obra":
				olha = Vector3(0, 0.8, 0.2)
				de = Vector3(3.0, 1.5, 3.0)
				c.agir("obra")
				await seg(2.2)
			"beber":
				olha = Vector3(0, 1.1, 0)
				de = Vector3(2.2, 1.6, 2.8)
				c.agir("beber")
				await seg(1.8)
			"correndo":
				olha = Vector3(0, 1.0, 0)
				de = Vector3(3.6, 1.5, 2.4)
				vel = Vector3(0, 0, 5.0)
				await seg(0.5)
				c.agir("beber")
				await seg(1.7)
				vel = Vector3.ZERO
				await seg(0.5)
				(eu[0] as Node3D).position = Vector3.ZERO
			"reergue":
				(eu[1] as Node3D).rotation.y = PI
				olha = Vector3(0, 0.7, 0.6)
				de = Vector3(4.2, 1.8, 1.2)
				var b := _boneco(outro, "machado_madeira", Vector3(0.6, 0, 0.72))
				(b[0] as Node3D).rotation.y = PI / 2.0
				Modelos.tocar(b[2].modelo, "death", 0.0)
				b[2].morto = true
				(b[2].punho as Node3D).visible = false
				await seg(2.6)
				c.agir("reergue", b[2].no_mundo("Spine2"))
				await seg(2.0)
				c.agir("reergue_puxa", c.acao_ponto)
				b[2].levantar()
				await seg(2.2)
	print("FIM %d" % _n)
	get_tree().quit()
