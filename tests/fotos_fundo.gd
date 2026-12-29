## Fotos dos inimigos e das peças de cenário das Fendas Profundas, com o visual do jogo e sem abrir o mapa.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-method forward_plus --rendering-driver vulkan \
##     --fixed-fps 30 --resolution 1600x900 res://tests/fotos_fundo.tscn -- <pasta> [parte,parte...]
## Partes: inimigos (os seis em fila), pecas (as doze), cena (plataformas, ponte e inimigos). Sem partes, tira todas.
extends Node3D

const EnemyScript = preload("res://scripts/enemy.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Tripo = preload("res://scripts/tripo.gd")

const INIMIGOS := ["sineiro_afundado", "arrasta_corrente", "isca_palida", "porteiro_bronze", "cicatriz", "coro_fundo"]
## peça -> altura em metros, como no jogo
const PECAS := {"fun_ancora": 5.0, "fun_arco": 5.0, "fun_lanterna": 2.8, "fun_poco": 3.0, "fun_sino_caido": 2.6, "fun_estatua": 3.4,
	"fun_cristal": 2.4, "fun_bau": 1.3, "fun_piso": 3.0, "fun_ponte": 2.6, "fun_ponte_quebrada": 2.6, "fun_mureta": 1.5}

var pasta := "/tmp/fundo"
var cam := Camera3D.new()
var palco: Node3D


func _ready() -> void:
	Game.settings["qualidade"] = "alta"
	RenderingServer.render_loop_enabled = false  # só desenha os quadros que grava; precisa de --fixed-fps
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	add_child(cam)
	cam.make_current()
	_luz()
	for parte in (a[1].split(",") if a.size() > 1 else ["inimigos", "pecas", "cena"]):
		palco = Node3D.new()
		add_child(palco)
		await call("_" + parte)
		palco.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _luz() -> void:
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.028, 0.04, 0.062)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.62, 0.82)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.fog_enabled = true
	e.fog_light_color = Color(0.1, 0.13, 0.19)
	e.fog_density = 0.006
	amb.environment = e
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 35, 0)
	sol.light_energy = 0.8
	sol.light_color = Color(0.86, 0.9, 1.0)
	sol.shadow_enabled = true
	add_child(sol)


func _lampada(pos: Vector3, cor: Color, forca: float, alcance: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = cor
	l.light_energy = forca
	l.omni_range = alcance
	palco.add_child(l)


func _chao() -> void:
	var c := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(200, 200)
	c.mesh = p
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.2, 0.22, 0.25)
	m.roughness = 1.0
	c.material_override = m
	palco.add_child(c)


func _monstro(kind: String, pos: Vector3, giro: float, acao := "parado") -> Node3D:
	var k: Dictionary = EnemyScript.KINDS[kind]
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = giro
	palco.add_child(h)
	var m := InimigoTripo.criar(h, kind, float(k["escala"]), float(k["preparo"]))
	m.acao(acao)
	return m


func _olhar(de: Vector3, para: Vector3, fov: float) -> void:
	cam.position = de
	cam.look_at(para)
	cam.fov = fov


func _foto(nome: String, espera := 0.6) -> void:
	await get_tree().create_timer(espera).timeout
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false
	print("foto: ", nome)


func _inimigos() -> void:
	_chao()
	var x := -8.6
	for i in INIMIGOS.size():
		_monstro(INIMIGOS[i], Vector3(x, 0, 0.6 * float(i % 2)), PI + 0.35 - 0.1 * i)
		x += [3.0, 3.5, 3.5, 3.6, 3.2, 0.0][i]
	_olhar(Vector3(0, 3.6, 15.5), Vector3(0, 1.25, 0), 40.0)
	await _foto("inimigos")


func _pecas() -> void:
	_chao()
	var i := 0
	for p in PECAS:
		if ResourceLoader.exists("res://assets/modelos/tripo/%s.glb" % p):
			Tripo.peca(palco, p, PECAS[p], Vector3(-15.0 + 6.0 * (i % 6), 0, -7.0 if i < 6 else 2.5), 0.5, 0)
		i += 1
	_olhar(Vector3(0, 13, 25), Vector3(0, 0.6, -3), 40.0)
	await _foto("pecas")


## Uma amostra do andar: duas plataformas e a ponte sobre o abismo, com a Ferida lá embaixo.
func _cena() -> void:
	var ferida := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(90, 90)
	ferida.mesh = p
	ferida.position.y = -26.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.gradient.colors = PackedColorArray([Color(0.95, 0.32, 0.2), Color(0.42, 0.09, 0.08), Color(0.028, 0.04, 0.062)])
	m.albedo_texture = g
	ferida.material_override = m
	palco.add_child(ferida)
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			_piso(Vector3(-9.0 + 5.9 * x, 0, 5.9 * z))
			_piso(Vector3(16.5 + 5.9 * x, 0, 5.9 * z))
	var ponte := Tripo.objeto(palco, "fun_ponte", Vector3(0, 0, 0), 0.0, 0)
	print("ponte: ", ponte.get_child(0))
	_lampada(Vector3(3.5, -7, 3), Color(1.0, 0.36, 0.24), 6.0, 26.0)


func _piso(pos: Vector3) -> void:
	var h := Node3D.new()
	h.position = pos
	palco.add_child(h)
	Tripo.objeto(h, "fun_piso", Vector3(6.0, 0, 6.0), 0.0, 0)
