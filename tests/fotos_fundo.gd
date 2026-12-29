## Fotos dos inimigos e das peças de cenário das Fendas Profundas, com o visual do jogo e sem abrir o mapa.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-method forward_plus --rendering-driver vulkan \
##     --fixed-fps 30 --resolution 1600x900 res://tests/fotos_fundo.tscn -- <pasta> [parte,parte...] [andar] [semente]
## Partes: inimigos (os seis em fila), pecas (as doze), cena (plataformas, ponte e inimigos). Sem partes, tira todas.
extends Node3D

const EnemyScript = preload("res://scripts/enemy.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Planta = preload("res://scripts/fundo_planta.gd")
const Andar = preload("res://scripts/fundo_andar.gd")

const INIMIGOS := ["sineiro_afundado", "arrasta_corrente", "isca_palida", "porteiro_bronze", "cicatriz", "coro_fundo"]
const NOVOS := ["vaza_bronze", "sineta", "enguia", "revoada", "carcereiro", "santo_vitral"]
## peça -> altura em metros, como no jogo
const PECAS := {"fun_ancora": 5.0, "fun_arco": 5.0, "fun_lanterna": 2.8, "fun_poco": 3.0, "fun_sino_caido": 2.6, "fun_estatua": 3.4,
	"fun_cristal": 2.4, "fun_bau": 1.3, "fun_piso": 3.0, "fun_ponte": 2.6, "fun_ponte_quebrada": 2.6, "fun_mureta": 1.5}

var pasta := "/tmp/fundo"
var cam := Camera3D.new()
var palco: Node3D
var ar: Environment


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
	e.ambient_light_energy = Andar.AMBIENTE
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.fog_enabled = true
	e.fog_light_color = Color(0.1, 0.13, 0.19)
	e.fog_density = 0.006
	amb.environment = e
	ar = e
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 35, 0)
	sol.light_energy = Andar.LUAR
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


## Os seis na arena do chefe, com o abismo atrás.
func _inimigos(quais: Array = INIMIGOS) -> void:
	var p := Planta.sortear(7, 1)
	_ares(Andar.LUZ[0])
	Andar.erguer(palco, p)
	var meio: Vector3 = p["salas"][p["chefe"]]["meio"]
	var x := -5.9
	for i in quais.size():
		_monstro(quais[i], meio + Vector3(x, 0, 1.4 * float(i % 2)), 0.3 - 0.12 * i + PI)
		x += [2.2, 2.3, 2.6, 2.5, 2.3, 0.0][i]
	for l in [Vector3(-8.5, 0, -3), Vector3(8.5, 0, -3)]:
		Tripo.peca(palco, "fun_lanterna", 2.8, meio + l, 0.4, 0)
		_lampada(meio + l + Vector3(0, 2.2, 1.0), Color(1.0, 0.82, 0.52), 1.2, 10.0)
	_lampada(meio + Vector3(0, 5, 8), Color(1.0, 0.95, 0.9), 1.0, 18.0)
	_olhar(meio + Vector3(0, 5.0, 11.4), meio + Vector3(0, 1.35, 0), 43.0)
	await _foto("inimigos" if quais == INIMIGOS else "novos")


func _novos() -> void:
	await _inimigos(NOVOS)


func _ares(luz: Dictionary) -> void:
	ar.background_color = luz["nevoa"]
	ar.fog_light_color = luz["nevoa"]
	ar.ambient_light_color = luz["ambiente"]


func _pecas() -> void:
	_chao()
	var i := 0
	for p in PECAS:
		if ResourceLoader.exists("res://assets/modelos/tripo/%s.glb" % p):
			Tripo.peca(palco, p, PECAS[p], Vector3(-15.0 + 6.0 * (i % 6), 0, -7.0 if i < 6 else 2.5), 0.5, 0)
		i += 1
	_olhar(Vector3(0, 13, 25), Vector3(0, 0.6, -3), 40.0)
	await _foto("pecas")


## Um andar sorteado inteiro, visto de cima, e da câmera do jogo na entrada, numa sala de combate e na do chefe.
func _cena() -> void:
	var a := OS.get_cmdline_user_args()
	var andar := int(a[2]) if a.size() > 2 else 1
	var p := Planta.sortear(int(a[3]) if a.size() > 3 else 7, andar, 2)
	_ares(Andar.LUZ[andar - 1])
	for no in Andar.erguer(palco, p).find_children("*", "MultiMeshInstance3D", true, false):
		no.visibility_range_end = 0.0  # a vista de cima é de muito mais longe que a câmera do jogo
	for e in p["inimigos"]:
		_monstro(e["kind"], e["pos"], randf() * TAU)
	for b in p["baus"]:
		Tripo.peca(palco, "fun_bau", 1.3, b["pos"], b["giro"], 0)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for s in p["salas"]:
		lo = lo.min(s["meio"] - Vector3.ONE * s["raio"])
		hi = hi.max(s["meio"] + Vector3.ONE * s["raio"])
	var meio := (lo + hi) / 2.0
	var tam := maxf((hi.x - lo.x) / 1.5, hi.z - lo.z) + 14.0
	_olhar(meio + Vector3(0, tam * 1.05, tam * 0.75), meio, 45.0)
	await _foto("andar%d" % andar)
	_como_a_referencia(p)
	await _foto("andar%d_referencia" % andar, 0.1)
	for tipo in ["entrada", "combate", "elite", "descanso", "chefe"]:
		for s in p["salas"]:
			if s["tipo"] == tipo:
				_olhar(s["meio"] + Vector3(0, 14.5, 11.0), s["meio"], 50.0)
				await _foto("andar%d_%s" % [andar, tipo], 0.1)
				break


## O enquadramento da imagem de referência: uma sala de combate com duas pontes ou mais, um pouco de longe.
func _como_a_referencia(p: Dictionary) -> void:
	var melhor: Dictionary = p["salas"][0]
	var nota := -1.0
	for s in p["salas"]:
		if s["tipo"] in ["combate", "elite"]:
			var n: float = s["bocas"].size() + s["raio"] * 0.1 + p["pecas"].filter(func(o): return o["sala"] == s["id"]).size() * 0.3
			if n > nota:
				nota = n
				melhor = s
	_olhar(melhor["meio"] + Vector3(2.0, 18.0, 21.5), melhor["meio"] + Vector3(0, -2.5, 0), 52.0)
