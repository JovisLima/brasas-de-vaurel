## Vídeo dos cabelos compridos em movimento: correm, param, viram e dão um salto.
## godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 --write-movie <saida>.avi res://tests/video_cabelos.tscn -- [m|f]
## Com "fotos <pasta>" no lugar do vídeo, salva um quadro a cada 0,2 s.
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const CABELOS := ["cabelo_07", "cabelo_12", "cabelo_08", "cabelo_10", "cabelo_11"]
const LARGURA := 0.9
const FIM := 6.4

var cam := Camera3D.new()
var bonecos := []
var t := 0.0
var andou := Vector3.ZERO
var rumo := 0.0
var pasta := ""
var quadro := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var sexo := a[0] if a.size() > 0 else "f"
	pasta = a[2] if a.size() > 2 and a[1] == "fotos" else ""
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.45, 0.5)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.7)
	env.environment = e
	add_child(env)
	var l := DirectionalLight3D.new()
	add_child(l)
	l.rotation_degrees = Vector3(-40, 145, 0)
	# chão quadriculado, para ver o quanto anda
	for x in range(-12, 13):
		for z in range(-30, 12):
			if (x + z) % 2 == 0:
				var m := MeshInstance3D.new()
				var pl := PlaneMesh.new()
				pl.size = Vector2.ONE
				m.mesh = pl
				m.position = Vector3(x, 0, z)
				add_child(m)
	for i in CABELOS.size():
		var p := Node3D.new()
		add_child(p)
		var n := VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": CABELOS[i], "cor": "ruivo", "pele": "pele2"}), 1.85)
		bonecos.append([p, n.get_node("Anim")])
	cam.fov = 34.0
	add_child(cam)
	_passo(0.0)


func _passo(delta: float) -> void:
	t += delta
	var vel := 0.0
	if t < 1.8:
		vel = 5.5
	elif t > 2.8 and t < 5.2:
		vel = 5.5
		rumo += delta * (2.6 if t < 4.0 else -3.4)
	andou += Vector3(sin(rumo), 0, cos(rumo)) * -vel * delta
	var salto := maxf(0.0, 0.7 - pow((t - 5.7) / 0.3, 2.0) * 0.7)
	for i in bonecos.size():
		var p: Node3D = bonecos[i][0]
		p.position = Vector3((i - (bonecos.size() - 1) * 0.5) * LARGURA, salto, 0) + andou
		p.rotation.y = rumo
		var clipe := "run" if vel > 0.0 else "idle"
		var ap: AnimationPlayer = bonecos[i][1]
		if ap.has_animation(clipe) and ap.current_animation != clipe:
			ap.play(clipe, 0.15)
	cam.position = andou + Vector3(1.2, 1.9, 4.6)
	cam.look_at(andou + Vector3(0.25, 1.3, 0))


func _process(delta: float) -> void:
	_passo(delta)
	if pasta != "" and int(t / 0.2) > quadro:
		quadro = int(t / 0.2)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(pasta.path_join("q_%02d.jpg" % quadro), 0.85)
	if t > FIM:
		get_tree().quit()
