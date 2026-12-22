## Filma a gente da vila no jogo: parados com gestos, andando, correndo, golpe e queda, e o Tobias nas pernas de pau.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 res://tests/video_npcs.tscn -- <pasta> [cena] [direita]
## Cenas: parados, andar, correr, golpe, queda, tobias; e os outros doze em turma, turma_andar, turma_correr, turma_golpe,
## turma_queda, oficios e ferramentas; passeio e susto: os moradores no tamanho e na velocidade do jogo. "direita" filma do outro lado.
## Também mede quanto o pé de apoio escorrega ("PE npc_x walk 0.00 m/s").
extends Node3D

const NpcScript = preload("res://scripts/npc.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const GENTE := ["ivo", "nena", "ilda", "fia", "quim"]

const Equipamento = preload("res://scripts/equipamento.gd")
const VidaNpc = preload("res://scripts/vida_npc.gd")
const PoseOficio = preload("res://scripts/pose_oficio.gd")
const Moradores = preload("res://scripts/moradores.gd")
const TURMA := ["npc_tito", "npc_bia", "npc_pipa", "npc_odete", "npc_bento", "npc_lia", "npc_zeca", "npc_rosa", "npc_joca", "npc_vigia_recruta", "npc_vigia_veterano", "npc_vigia_guarda_sino"]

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
	if cena.begins_with("turma") or cena in ["oficios", "ferramentas"]:
		quem = []
		for i in TURMA.size():
			var no := Node3D.new()
			add_child(no)
			no.position = Vector3((i % 6 - 2.5) * 1.7, 0, -2.4 * (i / 6))
			var m := Tripo.personagem(no, TURMA[i], 1.7)
			no.set_meta("modelo", m)
			no.set_meta("nome", TURMA[i])
			if TURMA[i].begins_with("npc_vigia") and cena.begins_with("turma"):
				Equipamento.arma(Equipamento.punho(m), "lanca_vigia")
				VidaNpc.armar(m)
			npcs.append(no)
	if cena in ["passeio", "susto"]:
		quem = []
		for g in Moradores.GENTE:
			var no := Node3D.new()
			add_child(no)
			no.set_meta("modelo", Tripo.personagem(no, g[4], g[2]))
			no.set_meta("nome", g[4])
			var vel: float = Moradores.PERFIS[g[5]]["vel"]
			if cena == "susto":
				vel = 2.2 if g[5] == "idosa" else 3.4
			no.set_meta("vel", vel)
			npcs.append(no)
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
		"turma":
			await _filmar(6.0, func(t):
				for n in npcs:
					if t > 2.5:
						n.position.x += 1.2 / 30.0 * lado
						n.rotation.y = lerp_angle(n.rotation.y, -PI / 2.0 * lado, 0.2)
						Modelos.tocar(_modelo(n), "walk")
					else:
						n.rotation.y = PI
				_camera(Vector3(maxf(t - 2.5, 0.0) * 1.2 * lado, 1.0, -1.0), Vector3(0, 0.3, 1), 14.5))
		"passeio", "susto":
			# cada um na velocidade dele; a câmera segue o meio do grupo
			for i in npcs.size():
				npcs[i].position = Vector3((i - 2.5) * 1.9, 0, 5.0)
			await _filmar(5.0, func(t):
				for n in npcs:
					n.position.z -= float(n.get_meta("vel")) / 30.0
					Modelos.tocar(_modelo(n), "walk")
				_camera(Vector3(0, 0.6, 5.0 - (3.0 if cena == "susto" else 1.3) * t), Vector3(lado, 0.6, -0.5), 21.0))
		"turma_andar", "turma_correr":
			var clipe := "walk" if cena == "turma_andar" else "run"
			var v := 1.2 if cena == "turma_andar" else 3.6
			for i in npcs.size():
				npcs[i].position = Vector3(-1.6 * lado * (i / 6), 0, (i % 6 - 2.5) * 1.9 + 0.9 * (i / 6))
			await _filmar(4.0, func(t):
				for n in npcs:
					n.position.z -= v / 30.0
					Modelos.tocar(_modelo(n), clipe)
				_camera(Vector3(-0.8 * lado, 0.75, -v * t), Vector3(lado, 0.32, -0.1), 15.5))
		"turma_golpe":
			for n in npcs:
				n.rotation.y = PI * 0.85
			await _filmar(3.0, func(t):
				if fmod(t, 1.5) < 0.03:
					for n in npcs:
						Modelos.tocar(_modelo(n), "attack", 0.08)
				_camera(Vector3(0, 0.9, -1.0), Vector3(0.1 * lado, 0.35, 1), 14.5))
		"turma_queda":
			for n in npcs:
				n.rotation.y = PI * 0.75
			await _filmar(5.0, func(t):
				if absf(t - 0.3) < 0.01:
					for n in npcs:
						Modelos.tocar(_modelo(n), "death", 0.1)
				if absf(t - 2.6) < 0.01:
					for n in npcs:
						Modelos.tocar(_modelo(n), "levantar", 0.1)
				_camera(Vector3(0, 0.7, -1.0), Vector3(0.1 * lado, 0.45, 1), 14.5))
		"oficios":
			var fazem := ["carregar", "rachar", "consertar", "dancar", "sentar_falar", "falar"]
			for i in npcs.size():
				npcs[i].visible = TURMA[i].trim_prefix("npc_") in ["odete", "bento", "lia", "zeca", "rosa", "joca"]
				npcs[i].rotation.y = PI
			for i in 6:
				npcs[i + 3].position = Vector3((i - 2.5) * 1.8, 0, 0)
			await _filmar(6.0, func(t):
				for i in 6:
					Modelos.tocar(_modelo(npcs[i + 3]), fazem[(i + int(t / 2.0)) % 6])
				_camera(Vector3(0, 0.9, 0), Vector3(0.3 * lado, 0.2, 1), 12.0))
		"ferramentas":
			# os moradores com as ferramentas (pose_oficio.gd) e a criança do poço
			var usam := ["varrer", "martelar", "milho", "rachar", "mexer", "palmas"]
			var poses: Array = [null, null, null, null, null, null]
			for i in 6:
				var nome: String = ["npc_odete", "npc_bento", "npc_lia", "npc_zeca", "npc_rosa", "npc_joca"][i]
				for n in npcs:
					if n.get_meta("nome") == nome:
						poses[i] = n
			for n in npcs:
				n.visible = n in poses
			for i in 6:
				var no: Node3D = poses[i]
				no.position = Vector3((i - 3) * 1.75, 0, 0)
				no.rotation.y = PI * 0.8
				var p := PoseOficio.criar(_modelo(no), no, 1.7)
				p.fazer(usam[i])
				no.set_meta("pose", p)
			var voz := NpcScript.new()
			voz.kind = "voz"
			add_child(voz)
			voz.position = Vector3(5.4, 0, 0)
			voz.rotation.y = PI
			await _filmar(4.0, func(_t):
				for no in poses:
					no.get_meta("pose").passar(1.0 / 30.0)
				_camera(Vector3(0.1, 0.95, 0), Vector3(0.05 * lado, 0.2, 1), 14.0))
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


func _modelo(n: Node3D) -> Node3D:
	return n.get_meta("modelo") if n.has_meta("modelo") else n._modelo()


func _camera(alvo: Vector3, de: Vector3, dist: float) -> void:
	cam.position = alvo + de.normalized() * dist
	cam.look_at(alvo)


func _filmar(seg: float, passo: Callable) -> void:
	var antes := {}
	for q in int(seg * 30.0):
		var t := q / 30.0
		passo.call(t)
		await get_tree().process_frame
		if cena in ["andar", "correr", "tobias", "turma_andar", "turma_correr", "passeio", "susto"] and t > 1.8 and t < 4.6:
			_medir(antes)
		if pasta != "" and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [pasta, _n], 0.9)
			_n += 1


## Escorregão: velocidade no chão do pé que está mais baixo.
func _medir(antes: Dictionary) -> void:
	for n in npcs:
		var m: Node3D = _modelo(n)
		var pes: Array = []
		if cena == "tobias":
			pes = [n.visual.get_node("PernaE").global_position, n.visual.get_node("PernaD").global_position]
		else:
			var sk := Tripo._esqueleto(m)
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).ends_with("ToeBase"):
					pes.append((sk.global_transform * sk.get_bone_global_pose(i)).origin)
		var k: int = 0 if pes[0].y < pes[1].y else 1
		var chave := String(n.get_meta("nome") if n.has_meta("nome") else n.kind)
		if (cena.ends_with("correr") or cena in ["passeio", "susto"]) and pes[k].y > n.position.y + 0.05 * 1.7:
			antes.erase(chave)  # na corrida há um instante com os dois pés no ar
			continue
		if antes.has(chave) and antes[chave][0] == k:
			var d: Vector3 = pes[k] - antes[chave][1]
			var s: Array = _pes.get(chave, [0.0, 0.0])
			_pes[chave] = [s[0] + Vector2(d.x, d.z).length() * 30.0, s[1] + 1.0]
		antes[chave] = [k, pes[k]]
