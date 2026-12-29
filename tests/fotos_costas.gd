## Fotos das armas guardadas nas costas (Equipamento.nas_costas), de costas e de três quartos, numa fila por foto:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1600x700 res://tests/fotos_costas.tscn -- <pasta> [vitrine] [sexo=f] [armadura=<id>] [capa=<id>] [pintura=<id>] [arma ...]
## Com "vitrine", como no lobby: mãos vazias e a arma no ombro direito. Com mao=1, cada arma vai na mão (com o escudo, se for
## espada), e as fotos são de frente.
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Escudo = preload("res://scripts/escudo.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var op := {}
	var ids: Array = []
	for x in a.slice(1):
		if Game.WEAPONS.has(x):
			ids.append(x)
		else:
			op[x.get_slice("=", 0)] = x.get_slice("=", 1)
	if ids.is_empty():
		ids = Game.WEAPONS.keys().filter(func(w): return w != "maos")
	var vitrine: bool = op.has("vitrine")
	var na_mao := "maos" if vitrine else "machado_madeira"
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
	cam.fov = 14.0
	add_child(cam)
	var visuais: Array = []
	for i in ids.size():
		var raiz := Node3D.new()
		raiz.position = Vector3((i - (ids.size() - 1) * 0.5) * 1.25, 0, 0)
		add_child(raiz)
		var visual := Node3D.new()
		raiz.add_child(visual)
		visuais.append(visual)
		var m := VJ.montar(visual, VJ.normalizar({"sexo": op.get("sexo", "m"), "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2"}), 1.85)
		var punho := Equipamento.punho(m)
		if op.has("mao"):
			na_mao = ids[i]
		Equipamento.arma(punho, na_mao)
		if op.has("armadura"):
			Equipamento.armadura(m, op["armadura"])
		Equipamento.capa(m, String(op.get("capa", "")))
		Corpo.golpes_novos = not vitrine
		var c = Corpo.montar(m, raiz, punho)
		c.set_arma(na_mao)
		c.guarda = "vitrine" if vitrine else ""
		var pintura := String(op.get("pintura", ""))
		if op.has("mao"):
			Equipamento.pintar(punho, pintura)
			if na_mao.begins_with("espada_"):
				Escudo.vestir(m, c, "baluarte", na_mao, pintura)
			if c.harpa != null:
				c.harpa.vestir(na_mao == "harpa_bardo", pintura)
		else:
			Equipamento.nas_costas(c, String(ids[i]), pintura, false, vitrine)
	cam.position = Vector3(0, 1.2, 1.4 * ids.size() + 1.0)
	cam.look_at(Vector3(0, 1.0, 0))
	for v in [["costas", 0.0], ["tres_quartos", 0.7], ["lado", PI / 2.0]]:
		for n: Node3D in visuais:
			n.rotation.y = v[1] + (PI if op.has("mao") else 0.0)
		for q in 20:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/costas_%s.jpg" % [a[0], v[0]], 0.92)
	get_tree().quit()
