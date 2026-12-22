## Árvores do mapa lado a lado como o jogo as desenha (Modelos.multi, malha leve, vento e copa pintada),
## em luz neutra: mostra defeito de malha, de cor ou de tamanho sem montar o mundo.
## godot --path . --resolution 1600x900 res://tests/galeria_arvores.tscn -- <pasta>
## CIMA=1 olha do ângulo da câmera do jogo.
## LISTA=nat_mangue,nat_arvore7 (vírgulas) escolhe; vazio = todas as que nascem no mapa.
extends Node3D

const Modelos = preload("res://scripts/modelos.gd")
const Main = preload("res://scripts/main.gd")
const COLS := 4


func _ready() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0] if args.size() > 0 else "user://"
	var nomes: Array = []
	var so := OS.get_environment("LISTA")
	if so != "":
		nomes = so.split(",")
	else:
		for b in Main.BIOMAS:
			for m in Main.BIOMAS[b].get("grandes", []):
				var n := String(m).get_file()
				if (n.contains("arvore") or n.contains("salgueiro") or n.contains("mangue") or n.contains("zimbro") or n.contains("acacia") or n.contains("musgo")) and not nomes.has(n):
					nomes.append(n)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.5, 0.56, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.72, 0.76, 0.85)
	we.environment.ambient_light_energy = 0.7
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -35, 0)
	sol.light_energy = 1.3
	add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 24.0
	add_child(cam)
	cam.position = Vector3(16.0, 26.0, 40.0)
	cam.look_at(Vector3(16.0, 4.0, 5.0))
	if OS.get_environment("CIMA") != "":
		cam.position = Vector3(16.0, 44.0, 38.0)
		cam.look_at(Vector3(16.0, 3.0, 6.0))
	var i := 0
	while i < nomes.size():
		var grupo := Node3D.new()
		add_child(grupo)
		for k in COLS * 2:
			if i + k >= nomes.size():
				break
			var m := "tripo/" + String(nomes[i + k])
			var faixa: Array = Main.TRIPO_ESC.get(m, [6.0, 6.0])
			var esc := (float(faixa[0]) + float(faixa[1])) * 0.5
			var pos := Vector3((k % COLS) * 10.5, 0, (k / COLS) * 14.0)
			Modelos.multi(grupo, m, [Transform3D(Basis.from_scale(Vector3.ONE * esc), pos)], Color.WHITE, int(Main.TRIPO_TRIS.get(m, 900)))
			var lb := Label3D.new()
			lb.text = "%s  %.1f" % [nomes[i + k], esc]
			lb.pixel_size = 0.03
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.position = pos + Vector3(0, -0.9, 3.0)
			grupo.add_child(lb)
		for q in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("arvores_%d.png" % (i / (COLS * 2))))
		grupo.queue_free()
		i += COLS * 2
	get_tree().quit()
