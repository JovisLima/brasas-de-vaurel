## Fotos das armas guardadas nas costas (Equipamento.nas_costas), de costas e de três quartos, numa fila por foto:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x700 res://tests/fotos_costas.tscn -- <pasta> [arma ...]
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = Array(a.slice(1)) if a.size() > 1 else Game.WEAPONS.keys().filter(func(w): return w != "maos")
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.42, 0.46, 0.5)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, 2.6, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 30.0
	add_child(cam)
	var visuais: Array = []
	for i in ids.size():
		var raiz := Node3D.new()
		raiz.position = Vector3((i - (ids.size() - 1) * 0.5) * 1.5, 0, 0)
		add_child(raiz)
		var visual := Node3D.new()
		raiz.add_child(visual)
		visuais.append(visual)
		var m := VJ.montar(visual, VJ.normalizar({"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2"}), 1.85)
		var punho := Equipamento.punho(m)
		Equipamento.arma(punho, "machado_madeira")
		var c = Corpo.montar(m, raiz, punho)
		c.set_arma("machado_madeira")
		Equipamento.nas_costas(c, String(ids[i]))
	cam.position = Vector3(0, 1.3, 0.95 * ids.size() + 2.2)
	cam.look_at(Vector3(0, 1.0, 0))
	for v in [["costas", 0.0], ["tres_quartos", 0.7], ["lado", PI / 2.0]]:
		for n: Node3D in visuais:
			n.rotation.y = v[1]
		for q in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/costas_%s.jpg" % [a[0], v[0]], 0.92)
	get_tree().quit()
