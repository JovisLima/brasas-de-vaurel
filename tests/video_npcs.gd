## Filma a gente da vila no jogo: parados com gestos, andando, correndo, golpe e queda, e o Tobias nas pernas de pau.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 res://tests/video_npcs.tscn -- <pasta> [cena] [direita]
## Cenas: parados, andar, correr, golpe, queda, tobias. "direita" filma do outro lado.
## Também mede quanto o pé de apoio escorrega ("PE npc_x walk 0.00 m/s").
extends Node3D

const NpcScript = preload("res://scripts/npc.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const GENTE := ["ivo", "nena", "ilda", "fia", "quim"]

const ANTIGOS := ["npc_tito", "npc_bia", "npc_pipa", "npc_odete", "npc_bento", "npc_lia", "npc_zeca", "npc_rosa", "npc_joca", "npc_vigia_recruta", "npc_vigia_veterano", "npc_vigia_guarda_sino"]

var pasta := ""
var cena := "parados"
var lado := 1.0
var cam: Camera3D
var npcs: Array = []
var isca: Node3D
var _n := 0
var _pes := {}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0] if a.size() > 0 else ""
	cena = a[1] if a.size() > 1 else "parados"
	lado = -1.0 if a.size() > 2 and a[2] == "direita" else 1.0
	seed(7)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.6, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.72, 0.76)
	we.environment = e
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 40, 0)
	sol.light_energy = 1.1
	sol.shadow_enabled = true
	add_child(sol)
	cam = Camera3D.new()
	cam.fov = 28
	add_child(cam)
	# chão xadrez: mostra se o pé escorrega
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	chao.mesh = pm
	var img := Image.create(2, 2, false, Image.FORMAT_RGB8)
	for i in 4:
		img.set_pixel(i % 2, i / 2, Color(0.44, 0.47, 0.38) if (i % 2) == (i / 2) else Color(0.38, 0.41, 0.33))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = Vector3(120, 120, 1)
	chao.material_override = mat
	add_child(chao)
	var quem: Array = ["tobias"] if cena == "tobias" else GENTE
	for i in quem.size():
		var n := NpcScript.new()
		n.kind = quem[i]
		add_child(n)
		n.position.x = (i - (quem.size() - 1) * 0.5) * 1.9
		# só a pessoa: sem placa de nome, barra de vida, curtume e banca
		for c in n.find_children("*", "Label3D", true, false):
			c.visible = false
		for j in range(1, n.visual.get_child_count()):
			if quem[i] in ["nena", "fia"]:
				n.visual.get_child(j).visible = false
		npcs.append(n)
	_rodar.call_deferred()


func _rodar() -> void:
	for i in 5:
		await get_tree().process_frame
	match cena:
		"parados":
			for n in npcs:
				n.rotation.y = PI
			# um "jogador" invisível passa na frente: as cabeças acompanham
			isca = Node3D.new()
			isca.add_to_group("players")
			add_child(isca)
			await _filmar(10.0, func(t):
				isca.position = Vector3(lerpf(-9.0, 9.0, clampf((t - 0.5) / 5.0, 0.0, 1.0)), 0, 2.4)
				_camera(Vector3(0, 1.0, 0), Vector3(0, 0.12, 1), 10.0))
		"andar", "correr":
			var clipe := "walk" if cena == "andar" else "run"
			var v := 1.3 if cena == "andar" else 4.0
			for i in npcs.size():
				npcs[i].position = Vector3((i - 2) * 0.9 * -lado, 0, (i - 2) * 1.45)
			await _filmar(4.0, func(t):
				for n in npcs:
					n.position.z -= v / 30.0
					Modelos.tocar(n._modelo(), clipe)
				_camera(Vector3(0, 0.85, npcs[2].position.z), Vector3(lado, 0.1, -0.15), 13.0))
		"antigos":
			for n in npcs:
				n.queue_free()
			var todos: Array = []
			for i in ANTIGOS.size():
				var no := Node3D.new()
				add_child(no)
				no.position = Vector3((i % 6 - 2.5) * 1.5, 0, -2.2 * (i / 6))
				todos.append([no, Tripo.personagem(no, ANTIGOS[i], 1.7)])
			await _filmar(6.0, func(t):
				for par in todos:
					if t > 2.5:
						par[0].position.x += 1.2 / 30.0 * lado
						par[0].rotation.y = lerp_angle(par[0].rotation.y, -PI / 2.0 * lado, 0.2)
						Modelos.tocar(par[1], "walk")
					else:
						par[0].rotation.y = PI
				_camera(Vector3(maxf(t - 2.5, 0.0) * 1.2 * lado, 1.0, -1.0), Vector3(0, 0.3, 1), 13.0))
		"golpe":
			for n in npcs:
				n.rotation.y = PI * 0.75
			await _filmar(4.5, func(t):
				if fmod(t, 1.5) < 0.03:
					for n in npcs:
						Modelos.tocar(n._modelo(), "attack", 0.08)
				_camera(Vector3(0, 1.0, 0), Vector3(0.2 * lado, 0.25, 1), 11.0))
		"queda":
			for n in npcs:
				n.rotation.y = PI * 0.75
			await _filmar(6.5, func(t):
				if absf(t - 0.5) < 0.01:
					for n in npcs:
						n.cair()
				if absf(t - 3.2) < 0.01:
					for n in npcs:
						n.levantar()
				_camera(Vector3(0, 0.8, 0), Vector3(0.2 * lado, 0.35, 1), 11.0))
		"tobias":
			var n: Node3D = npcs[0]
			await _filmar(9.0, func(t):
				# parado, anda, para e anda devagar
				var v := 0.0
				if t > 1.2 and t < 5.0:
					v = 2.6
				elif t > 6.0:
					v = 1.3
				n.position.z -= v / 30.0
				_camera(Vector3(0, 1.95, n.position.z), Vector3(lado, 0.08, -0.35), 10.5))
	for k in _pes:
		print("PE %s %.2f m/s" % [k, _pes[k][0] / maxf(_pes[k][1], 1.0)])
	print("VIDEO NPCS OK")
	get_tree().quit()


func _camera(alvo: Vector3, de: Vector3, dist: float) -> void:
	cam.position = alvo + de.normalized() * dist
	cam.look_at(alvo)


func _filmar(seg: float, passo: Callable) -> void:
	var antes := {}
	for q in int(seg * 30.0):
		var t := q / 30.0
		passo.call(t)
		await get_tree().process_frame
		if cena in ["andar", "correr", "tobias"] and t > 1.8 and t < 4.6:
			_medir(antes)
		if pasta != "" and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [pasta, _n], 0.9)
			_n += 1


## Escorregão: velocidade no chão do pé que está mais baixo.
func _medir(antes: Dictionary) -> void:
	for n in npcs:
		var m: Node3D = n._modelo()
		var pes: Array = []
		if cena == "tobias":
			pes = [n.visual.get_node("PernaE").global_position, n.visual.get_node("PernaD").global_position]
		else:
			var sk := Tripo._esqueleto(m)
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).ends_with("ToeBase"):
					pes.append((sk.global_transform * sk.get_bone_global_pose(i)).origin)
		var k: int = 0 if pes[0].y < pes[1].y else 1
		var chave := String(n.kind)
		if cena == "correr" and pes[k].y > n.position.y + 0.05 * 1.7:
			antes.erase(chave)  # na corrida há um instante com os dois pés no ar
			continue
		if antes.has(chave) and antes[chave][0] == k:
			var d: Vector3 = pes[k] - antes[chave][1]
			var s: Array = _pes.get(chave, [0.0, 0.0])
			_pes[chave] = [s[0] + Vector2(d.x, d.z).length() * 30.0, s[1] + 1.0]
		antes[chave] = [k, pes[k]]
