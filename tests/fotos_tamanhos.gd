## Os inimigos em fila ao lado do personagem, todos na mesma escala, para ver quem está pequeno ou grande demais. Duas fotos
## por fila: "reta" (de lado, sem perspectiva, com uma risca a cada metro na parede) e "jogo" (ângulo e distância da câmera do jogo).
## Na segunda aparecem as barras de vida. Escreve também a medida de cada um: altura, a maior medida do corpo, o raio de acerto e
## o alcance.
##   VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-method forward_plus \
##     --rendering-driver vulkan --fixed-fps 30 --resolution 1600x700 res://tests/fotos_tamanhos.tscn -- saida=/tmp/tamanhos [fila...]
## Filas: os nomes de FILAS, ou nenhum para tirar todas.
extends Node3D

const EnemyScript = preload("res://scripts/enemy.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Boneco = preload("res://scripts/boneco.gd")
const Bestiario = preload("res://scripts/bestiario.gd")

const FILAS := {
	"noite": ["enfumado", "rastejante", "cuspidor", "vulto", "asa", "pavio", "bruto", "bruto_elite", "capitao"],
	"ordem": ["sabotador", "abafador", "portador_cinza", "irma_calada"],
	"crias": ["besourinho", "escorinha", "ferrao_sal", "sapinho", "lodinho", "rastejante_geada", "cuspidor_geada", "armadura_oca", "bruto_pedra"],
	"gelo": ["lobo_gelo", "javali_gelo", "besouro_gelo", "cervo_gelo", "fungo_gelo", "ente_gelo", "tigre_gelo", "ieti"],
	"brasa": ["lobo_brasa", "javali_brasa", "besouro_brasa", "cervo_brasa", "ente_brasa", "vulcao", "salamandra", "morcego_cinza"],
	"musgo": ["lobo_musgo", "javali_musgo", "besouro_musgo", "cervo_musgo", "fungo_musgo", "ente_musgo", "aranha_musgo", "planta_boca"],
	"agua": ["caranguejo", "lagosta", "casco_coral", "peixe_homem", "brumeiro", "serpente_sal", "marujo_sal", "jacare_lodo", "mosquito"],
	"campo": ["espantalho", "vespa", "lagarto_gola", "abutre", "tatu_rocha", "golem_minerio"],
	"bichos": ["carneiro", "potro", "javali", "lhama", "lobo", "urso_cinza"],
	"fendas": ["guardiao", "besouro_raiz", "escoria", "escorpiao_sal", "sapo_badalo"],
}

var cam := Camera3D.new()
var parede := MeshInstance3D.new()
var saida := "/tmp/tamanhos"


func _ready() -> void:
	Game.settings["qualidade"] = "alta"
	var quais: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("saida="):
			saida = a.get_slice("=", 1)
		elif FILAS.has(a):
			quais.append(a)
	if quais.is_empty():
		quais.assign(FILAS.keys())
	DirAccess.make_dir_recursive_absolute(saida)
	_cenario()
	for f in quais:
		await _fila(f)
	OS.delay_msec(1500)
	get_tree().quit()


func _cenario() -> void:
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.58, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.85, 0.95)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.environment = e
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 28, 0)
	sol.light_color = Color(1.0, 0.96, 0.88)
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	(chao.mesh as PlaneMesh).size = Vector2(200, 60)
	chao.material_override = _riscado("w.xz", Color(0.3, 0.34, 0.24), Color(0.27, 0.31, 0.21))
	add_child(chao)
	parede.mesh = QuadMesh.new()
	(parede.mesh as QuadMesh).size = Vector2(200, 12)
	parede.position = Vector3(0, 6, -6)
	parede.material_override = _riscado("vec2(0.0, w.y)", Color(0.66, 0.68, 0.68), Color(0.58, 0.6, 0.61))
	add_child(parede)
	add_child(cam)
	cam.make_current()


## Faixas de um metro, em duas cores.
func _riscado(onde: String, a: Color, b: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = "shader_type spatial; varying vec3 w; uniform vec3 a; uniform vec3 b; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 g=floor(%s); ALBEDO=mix(a,b,mod(g.x+g.y,2.0)); ROUGHNESS=1.0; SPECULAR=0.0;}" % onde
	m.set_shader_parameter("a", a)
	m.set_shader_parameter("b", b)
	return m


func _fila(nome: String) -> void:
	var grupo := Node3D.new()
	add_child(grupo)
	var inimigos: Array = []
	var x := 0.0
	var pivo := Node3D.new()
	grupo.add_child(pivo)
	Boneco.montar(pivo, {"arma": "machado_pedra", "armadura": "couraca_pedra", "personagem": "", "oficio": "batedor"})
	pivo.rotation.y = PI * 0.86
	x += 1.0
	for kind in FILAS[nome]:
		var k: Dictionary = EnemyScript.KINDS[kind]
		# o inimigo do jogo, sem o mapa: parado no lugar
		var e = EnemyScript.new()
		e.kind = kind
		grupo.add_child(e)
		e.set_physics_process(false)
		inimigos.append(e)
		var no: Node3D = e.visual
		var m = e.modelo
		var d := InimigoTripo.dados(kind)
		var maior: float = float(m.altura) / float(d["alt_arq"])
		# meio de lado: vê-se a cara e o comprimento do corpo
		no.rotation.y = PI * 0.72
		var larg := maxf(maior * 0.82, 1.0)
		x += larg * 0.5 + 0.35
		e.position = Vector3(x, e.voo, 0)
		x += larg * 0.5 + 0.35
		var letreiro := Label3D.new()
		letreiro.text = "%s\n%.1f m" % [_nome(kind), m.altura]
		letreiro.font_size = 40
		letreiro.pixel_size = 0.0055
		letreiro.outline_size = 12
		letreiro.position = Vector3(e.position.x, -0.05, 1.7)
		letreiro.rotation.x = -0.5
		letreiro.no_depth_test = true
		grupo.add_child(letreiro)
		print("TAMANHO %s altura=%.2f maior=%.2f raio=%.2f alcance=%.2f" % [kind, m.altura, maior, k["raio"], k["alcance"]])
	await get_tree().create_timer(1.2).timeout
	var meio := (x - 0.6) * 0.5
	var larg_total := x + 1.6
	var prop := get_viewport().get_visible_rect().size.aspect()
	parede.visible = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(larg_total / prop, 4.6)
	cam.position = Vector3(meio, cam.size * 0.5 - 0.9, 14)
	cam.rotation = Vector3.ZERO
	await _foto(nome + "_reta")
	parede.visible = false
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 50.0
	# distância do jogo (CAMERA_OFFSET do main), ou mais longe se a fila não couber
	var jogo := Vector3(0, 14.5, 11.0)
	var cabe := larg_total / prop / (2.0 * tan(deg_to_rad(25.0)))
	cam.position = Vector3(meio, 0.8, 0) + jogo.normalized() * maxf(jogo.length(), cabe)
	cam.look_at(Vector3(meio, 0.8, 0))
	for e in inimigos:
		e.health = e.max_health * 0.7
	await _foto(nome + "_jogo")
	grupo.queue_free()
	await get_tree().process_frame


## O nome que o jogador vê no bestiário.
func _nome(kind: String) -> String:
	var id: String = Bestiario.FAMILIAS.get(kind, kind)
	for p in Bestiario.PAGINAS:
		if p[0] == id:
			return p[1]
	return kind.capitalize()


func _foto(nome: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [saida, nome])
	print("FOTO ", nome)
