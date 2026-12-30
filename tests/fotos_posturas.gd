## Folha das posturas do lobby (postura_lobby.gd), todas lado a lado, de frente, de lado e de costas.
## godot --path . --fixed-fps 60 --resolution 1800x620 res://tests/fotos_posturas.tscn -- <pasta> [conjunto=...] [sexo=f] [espelha=1] [t=2.0,9.0] [vistas=frente,lado,costas] [arma=espada_vigia] [oficio=batedor]
extends Node3D

const Boneco = preload("res://scripts/boneco.gd")
const Postura = preload("res://scripts/postura_lobby.gd")
const VJ = preload("res://scripts/visual_jogador.gd")

var op := {"conjunto": "", "sexo": "m", "espelha": "0", "t": "2.0", "vistas": "frente", "arma": "espada_vigia", "oficio": "batedor", "armadura": "nenhuma", "capa": "", "so": "", "antes": "0"}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	for x in a.slice(1):
		op[x.get_slice("=", 0)] = x.get_slice("=", 1)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.55, 0.57, 0.6)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.85, 0.85, 0.9)
	amb.environment.ambient_light_energy = 0.7
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, -34, 0)
	add_child(sol)
	var ids: Array = Postura.POSTURAS.keys() if op["so"] == "" else Array(String(op["so"]).split(","))
	var conj := String(op["conjunto"]).split(",")
	var sexos := String(op["sexo"]).split(",")
	var pivos := []
	for i in ids.size():
		var pivo := Node3D.new()
		add_child(pivo)
		pivo.position.x = (i - (ids.size() - 1) * 0.5) * 1.15
		var sexo: String = sexos[i % sexos.size()]
		var r := Boneco.montar(pivo, {"personagem": VJ.codigo(VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"})),
			"oficio": op["oficio"], "arma": op["arma"], "armadura": op["armadura"], "conjunto": conj[i % conj.size()], "capa": op["capa"], "nas_costas": true})
		if op["antes"] != "1":
			var p = Postura.prender(r["pose"], i + 3)
			p.qual = ids[i]
			p.espelha = op["espelha"] == "1"
		pivos.append(pivo)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.15
	cam.position = Vector3(0, 0.98, 8)
	add_child(cam)
	var t := 0.0
	RenderingServer.render_loop_enabled = false  # precisa de --fixed-fps
	for ate in String(op["t"]).split_floats(","):
		while t < ate:
			await get_tree().process_frame
			t += 1.0 / 60.0
		for v in String(op["vistas"]).split(","):
			for p in pivos:
				p.rotation.y = PI + {"frente": 0.0, "lado": 1.2, "outro": -1.2, "costas": PI}[v]
			for k in 20:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			for k in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/post_%s_%s.png" % [a[0], v, String.num(ate, 1)])
			RenderingServer.render_loop_enabled = false
	get_tree().quit()
