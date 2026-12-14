## Fotos das armaduras do Tripo no corpo (peças separadas de um kit). Sem o jogo: só o personagem num palco.
## xvfb-run godot --path . --rendering-driver opengl3 res://tests/fotos_armadura.tscn -- <pasta de saída> [armadura] [ofício]
extends Node3D

const Tripo = preload("res://scripts/tripo.gd")
const Equipamento = preload("res://scripts/equipamento.gd")

var pasta := "user://"
var cam: Camera3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	var arm := args[1] if args.size() > 1 else "couraca_ferro"
	var ofc := args[2] if args.size() > 2 else "fundidor"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.36, 0.4)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	sol.light_energy = 1.2
	add_child(sol)
	cam = Camera3D.new()
	cam.fov = 30
	add_child(cam)
	_run.call_deferred(arm, ofc)


func foto(nome: String, alvo: Vector3, de: Vector3) -> void:
	cam.look_at_from_position(alvo + de, alvo)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func _run(arm: String, ofc: String) -> void:
	# 1) as peças soltas, como vieram do kit
	var kit: Node3D = load("res://assets/modelos/tripo/kit_%s.glb" % arm).instantiate()
	add_child(kit)
	var x := -0.75
	for c in kit.get_children():
		(c as Node3D).position = Vector3(x, 0, 0)
		x += 0.3
	await foto("pecas_frente", Vector3(0, 0, 0), Vector3(0, 0.25, 3.8))
	await foto("pecas_costas", Vector3(0, 0, 0), Vector3(0, 0.25, -3.8))
	kit.queue_free()
	# 2) no corpo: sem armadura e com a armadura, de vários lados
	for vestido in ([true] if OS.get_environment("SO_COM") != "" else [false, true]):
		var palco := Node3D.new()
		add_child(palco)
		var corpo := Tripo.personagem(palco, "ofc_" + ofc, 1.85)
		var anim := corpo.get_node("Anim") as AnimationPlayer
		anim.play("idle")
		anim.seek(0.4, true)
		anim.pause()
		if vestido:
			Equipamento.armadura(corpo, arm)
		var pre := "%s_%s_" % [ofc, "com" if vestido else "sem"]
		var meio := Vector3(0, 1.0, 0)
		await foto(pre + "frente", meio, Vector3(0, 0.3, -5.2))
		await foto(pre + "lado", meio, Vector3(5.2, 0.3, 0))
		await foto(pre + "costas", meio, Vector3(0, 0.3, 5.2))
		await foto(pre + "jogo", meio, Vector3(0, 5.5, -3.5))
		await foto(pre + "maos", Vector3(0, 0.8, 0), Vector3(0, 0.1, -2.2))
		await foto(pre + "maos_lado", Vector3(0.3, 0.8, 0), Vector3(2.2, 0.1, -0.8))
		palco.queue_free()
		await get_tree().process_frame
	get_tree().quit()
