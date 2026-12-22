## Fotos do movimento do jogador (andar, cambalhota, golpes por arma), sem o mapa: só o boneco num chão liso.
## xvfb-run godot --path . --rendering-driver opengl3 res://tests/fotos_movimento.tscn -- <pasta> [modo]
extends Node3D

const Tripo = preload("res://scripts/tripo.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Util = preload("res://scripts/util.gd")

var pasta := "/tmp"
var modo := "andar"
var cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	if args.size() > 1:
		modo = args[1]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 400)
	chao.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.5, 0.38)
	chao.material_override = m
	add_child(chao)
	cam = Camera3D.new()
	cam.fov = 35
	add_child(cam)
	_run.call_deferred()


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))


const Corpo = preload("res://scripts/corpo.gd")
var raiz: Node3D
var visual: Node3D
var corpo
var vel := 0.0


func _process(delta: float) -> void:
	if raiz != null:
		raiz.position += Vector3(0, 0, -vel * delta)
		cam.position = raiz.position + _cam_off
		cam.look_at(raiz.position + Vector3(0, 0.9, 0))

var _cam_off := Vector3(5, 1.2, 0)


func quadros(nome: String, n: int, cada: int = 1) -> void:
	for i in n:
		for j in cada:
			await get_tree().process_frame
		await foto("%s_%02d" % [nome, i])


func _run() -> void:
	raiz = Node3D.new()
	add_child(raiz)
	visual = Node3D.new()
	raiz.add_child(visual)
	var oficio := "ofc_fundidor"
	var arma := "machado_madeira"
	var partes := modo.split(":")
	if partes.size() > 1:
		arma = partes[1]
	if partes.size() > 2:
		oficio = "ofc_" + partes[2]
	var n := Tripo.personagem(visual, oficio, 1.85)
	var punho := Equipamento.punho(n)
	Equipamento.arma(punho, arma)
	corpo = Corpo.montar(n, raiz, punho)
	corpo.set_arma(arma)
	match partes[0]:
		"andar":
			for vista in [["lado", Vector3(5, 1.2, 0)], ["frente", Vector3(0, 1.2, -5)], ["diag", Vector3(3.5, 2.2, -3.5)]]:
				_cam_off = vista[1]
				vel = 5.0
				await quadros("corre_" + vista[0], 1, 30)
				await quadros("corre_" + vista[0], 12)
				vel = 0.0
				await quadros("parado_" + vista[0], 1, 30)
		"golpes":
			_cam_off = Vector3(3.2, 2.4, -3.6)
			for i in 3:
				corpo.golpear()
				await quadros("golpe%d" % i, 8, 2)
				await quadros("x", 1, 6)
			corpo.golpear(true)
			await quadros("giro", 6, 2)
			corpo.carga = 1.0
			await quadros("carga", 1, 20)
			corpo.carga = 0.0
			corpo.rolando = 0.4
			await quadros("rola", 1, 5)
		"rolar":
			# a cambalhota como o player.gd faz no visual (Corpo.giro_cambalhota), vista de lado
			_cam_off = Vector3(4.5, 1.0, 0)
			await quadros("antes", 1, 10)
			corpo.rolando = 5.0
			await quadros("bola", 1, 10)
			var sk: Skeleton3D = visual.find_children("*", "Skeleton3D", true, false)[0]
			for b in sk.get_bone_count():
				var gp: Vector3 = visual.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(b)).origin
				print("OSSO %s %.2f %.2f %.2f" % [sk.get_bone_name(b), gp.x, gp.y, gp.z])
			corpo.rolando = 0.32
			var n_q := 10
			for i in n_q:
				var u := float(i + 1) / n_q
				corpo.rolando = 0.32 * (1.0 - u) + 0.001
				var g: Array = Corpo.giro_cambalhota(u, true)
				visual.rotation.x = g[0]
				visual.position = g[1]
				raiz.position += Vector3(0, 0, -0.25)
				await quadros("rola_%02d" % i, 1, 1)
	get_tree().quit()
