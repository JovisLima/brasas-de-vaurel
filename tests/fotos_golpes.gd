## Compara os golpes de cada arma lado a lado, com os mesmos comandos: à esquerda o corpo de antes, à direita o novo
## (camada_golpes.gd + pes_no_chao.gd). Grava quadros JPG para montar o vídeo (30 por segundo):
## xvfb-run godot --path . --rendering-driver opengl3 --resolution 960x540 --fixed-fps 30 res://tests/fotos_golpes.tscn -- <pasta> [m|f] [cenas,separadas]
## Sem tela (--headless) não grava: só confere pés no chão, tempo do acerto e a volta à guarda ("GOLPES OK").
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")

var pasta := ""
var sexo := "m"
var arma := "lamina_sino"  # variável de ambiente ARMA
var cenas: PackedStringArray = ["parado", "combo", "andando", "terreno"]
var cam: Camera3D
var bonecos := []  # [raiz, visual, corpo]
var vel := Vector3.ZERO
var gravar := false
var cam_dir := Vector3(0.75, 0.55, 1.0)
var titulo: Label
var dist := 7.0
var q30 := 1  # quadros gravados por 1/30 s (--fixed-fps 60: 2)
var _n := 0
var falhas := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
	if a.size() > 1:
		sexo = a[1]
	if a.size() > 2:
		cenas = a[2].split(",")
	if OS.get_environment("ARMA") != "":
		arma = OS.get_environment("ARMA")
	gravar = pasta != "" and DisplayServer.get_name() != "headless"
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
	cam.fov = 30
	add_child(cam)
	_caixa(Vector3(80, 1, 80), Vector3(0, -0.5, 0), 0.0)
	# terreno: rampa e degraus na direção em que os bonecos andam (-Z), a partir de z = -20
	for x in [-1.1, 1.1]:
		_caixa(Vector3(0.5, 0.36, 1.2), Vector3(x + 0.27, 0.0, -20.0), 0.0)
		_caixa(Vector3(2.0, 0.5, 5.0), Vector3(x, 0.32, -25.0), 16.0)
	var ui := CanvasLayer.new()
	add_child(ui)
	for par in [["ANTES", 0.24], ["DEPOIS", 0.63]]:
		var l := Label.new()
		l.text = par[0]
		l.add_theme_font_size_override("font_size", 30)
		l.position = Vector2(960 * float(par[1]), 24)
		ui.add_child(l)
	titulo = Label.new()
	titulo.add_theme_font_size_override("font_size", 20)
	titulo.position = Vector2(24, 500)
	ui.add_child(titulo)
	for nova in [false, true]:
		var raiz := CharacterBody3D.new()
		raiz.position = Vector3(1.1 if nova else -1.1, 0, 0)
		add_child(raiz)
		var visual := Node3D.new()
		raiz.add_child(visual)
		Corpo.golpes_novos = nova
		var m := VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
		var punho := Equipamento.punho(m)
		Equipamento.arma(punho, arma)
		var c = Corpo.montar(m, raiz, punho)
		c.set_arma(arma)
		bonecos.append([raiz, visual, c])
	_run.call_deferred()


func _caixa(tam: Vector3, pos: Vector3, graus: float) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.position = pos
	b.rotation_degrees.x = graus
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = tam
	f.shape = s
	b.add_child(f)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = tam
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.46, 0.36) if tam.x > 50.0 else Color(0.55, 0.5, 0.42)
	mi.material_override = mat
	b.add_child(mi)
	add_child(b)


## Põe os bonecos lado a lado na tela, em volta de `centro`, para a câmera que olha da direção `de`.
func palco(centro: Vector3, de: Vector3, graus: float, folga: float = 1.1) -> void:
	cam_dir = de
	var lado := Vector3.UP.cross(de).normalized()
	bonecos[0][0].position = centro - lado * folga
	bonecos[1][0].position = centro + lado * folga
	virar(graus)


## Anda `n` quadros; a altura de cada boneco segue o chão no meio do corpo.
func quadros(n: int) -> void:
	for i in n * q30:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		for b in bonecos:
			var r: Node3D = b[0]
			r.position += vel * dt
			var q := PhysicsRayQueryParameters3D.create(r.position + Vector3(0, 1.5, 0), r.position - Vector3(0, 1, 0), 1, [(r as CharacterBody3D).get_rid()])
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty():
				r.position.y = h["position"].y
		var meio: Vector3 = ((bonecos[0][0] as Node3D).position + (bonecos[1][0] as Node3D).position) * 0.5 + Vector3(0, 0.95, 0)
		cam.position = meio + cam_dir.normalized() * dist
		cam.look_at(meio)
		if gravar:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(pasta.path_join("q_%04d.jpg" % _n), 0.93)
			_n += 1


func virar(graus: float) -> void:
	for b in bonecos:
		(b[1] as Node3D).rotation.y = deg_to_rad(graus)


func golpe() -> void:
	for b in bonecos:
		b[2].golpear()


func confere(ok: bool, texto: String) -> void:
	print("ok: " if ok else "FALHA: ", texto)
	if not ok:
		falhas += 1


func _run() -> void:
	q30 = maxi(1, roundi(Engine.max_fps / 30.0)) if Engine.max_fps > 0 else (2 if OS.get_environment("Q60") != "" else 1)
	palco(Vector3.ZERO, Vector3(0.0, 0.45, 1.0), 180)
	var g := gravar
	gravar = false
	await quadros(20)
	gravar = g
	for c in cenas:
		match c:
			"parado":
				titulo.text = "Parado, na guarda"
				palco(Vector3.ZERO, Vector3(0.0, 0.45, 1.0), 150)
				await quadros(60)
			"combo":
				titulo.text = "Combo de 3 golpes"
				palco(Vector3.ZERO, Vector3(0.0, 0.55, 1.0), 130, 1.4)
				for i in 3:
					golpe()
					await quadros(ceili(float(Game.WEAPONS[arma]["recarga"]) * 30.0))
				await quadros(48)
				titulo.text = "Um golpe e volta à guarda"
				golpe()
				await quadros(45)
			"andando":
				titulo.text = "Correndo e golpeando"
				palco(Vector3(8, 0, -12), Vector3(1.0, 0.45, 0.0), 180, 1.4)
				vel = Vector3(0, 0, 5.0)
				await quadros(24)
				for i in 3:
					golpe()
					await quadros(ceili(float(Game.WEAPONS[arma]["recarga"]) * 30.0))
				await quadros(24)
				vel = Vector3.ZERO
				await quadros(24)
			"terreno":
				titulo.text = "Pés em degrau e rampa"
				vel = Vector3.ZERO
				for z in [-20.0, -25.0]:
					palco(Vector3(0, 0, z), Vector3(0.0, 0.25, 1.0), 150)
					await quadros(40)
					await _conferir_pes()
					golpe()
					await quadros(35)
	_conferir_tempos()
	print("GOLPES OK" if falhas == 0 else "GOLPES COM FALHAS")
	get_tree().quit(0 if falhas == 0 else 1)


## Tornozelo de cada pé acima do chão que está embaixo dele, comparado com o do corpo em pé (m).
func _conferir_pes() -> void:
	for k in 2:
		var c = bonecos[k][2]
		var sk: Skeleton3D = c._sk
		var pior := 0.0
		# a pose final só existe até este sinal (fora dele a Godot devolve a pose sem os modificadores)
		await sk.skeleton_updated
		for lado in ["Left", "Right"]:
			var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(c._o[lado + "Foot"]).origin
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1, 0), p - Vector3(0, 1, 0), 1, [bonecos[k][0].get_rid()])
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty():
				pior = maxf(pior, absf(p.y - float(h["position"].y) - float(c._p(lado + "Foot").y)))
		if k == 0:
			print("antes: pé até %.0f cm fora do chão" % (pior * 100.0))
		else:
			confere(pior < 0.06, "pé até %.0f cm fora do chão" % (pior * 100.0))


func _conferir_tempos() -> void:
	var novo = bonecos[1][2]
	confere(novo.camada != null, "a camada de golpes está ligada")
	confere(bonecos[0][2].camada == null, "o corpo de antes continua disponível")
	if novo.camada == null:
		return
	var recarga := float(Game.WEAPONS[arma]["recarga"])
	for nome in Corpo.COMBOS[novo.tipo]:
		novo.golpear(false, false, nome)
		var t: float = novo.golpe_dur * novo.fracao_acerto()
		confere(novo.golpe_na_camada and t > 0.1 and t < recarga, "%s: %s acerta em %.2f s (recarga %.2f s)" % [arma, nome, t, recarga])
	novo.golpear(true)
	confere(not novo.golpe_na_camada, "o golpe carregado continua no corpo.gd")
	novo.golpear(false, true)
	confere(not novo.golpe_na_camada, "a pancada das habilidades continua como era")
