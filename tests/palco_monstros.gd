## Folha de poses de um monstro comum, com o visual e as trocas de animação do jogo: parado, andando, correndo, golpe, susto e
## morte, quadro a quadro. Para conferir movimento e fumaça sem abrir o mapa. Uso (Forward+, com tela ou xvfb):
##   godot --path . --rendering-method forward_plus --resolution 400x400 --fixed-fps 30 res://tests/palco_monstros.tscn \
##     -- saida=/tmp/folhas [noite] [perto=1.0] [lado=esq|frente|costas] [so=correr,morrer] [filme] enfumado vulto
## "filme": não salva folha; é para usar com --write-movie.
extends Node3D

const EnemyScript = preload("res://scripts/enemy.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")

const LADOS := {"esq": Vector3(-1.0, 0.5, -0.8), "frente": Vector3(-0.15, 0.4, -1.0), "costas": Vector3(0.5, 0.6, 1.0)}
## [ação, velocidade (fração da corrida), segundos, quadros na folha]
const ROTEIRO := [["parado", 0.0, 2.4, 4], ["andar", 0.45, 1.6, 6], ["andar", 1.0, 1.6, 6], ["atacar", 0.0, 1.2, 8], ["dano", 0.0, 0.6, 2], ["morrer", 0.0, 2.0, 6]]

var alvo: Node3D
var cam := Camera3D.new()
var vel := 0.0
var alto := 1.8
var opcoes := {"saida": "/tmp/folhas", "perto": "1.0", "lado": "esq"}


func _ready() -> void:
	Game.settings["qualidade"] = "alta"
	var tipos: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if "=" in a:
			opcoes[a.get_slice("=", 0)] = a.get_slice("=", 1)
		elif a in ["noite", "filme"]:
			opcoes[a] = true
		else:
			tipos.append(a)
	_cenario(opcoes.has("noite"))
	DirAccess.make_dir_recursive_absolute(opcoes["saida"])
	for k in tipos:
		await _um(k)
	OS.delay_msec(1500)
	get_tree().quit()


func _cenario(noite: bool) -> void:
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.035, 0.045, 0.08) if noite else Color(0.5, 0.58, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.55, 0.85) if noite else Color(0.8, 0.85, 0.95)
	e.ambient_light_energy = 0.3 if noite else 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	amb.environment = e
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -40, 0)
	sol.light_energy = 0.35 if noite else 0.95
	sol.light_color = Color(0.6, 0.72, 1.0) if noite else Color(1.0, 0.96, 0.88)
	sol.shadow_enabled = true
	add_child(sol)
	if noite:
		# a tocha de quem o enfrenta
		var tocha := OmniLight3D.new()
		tocha.light_color = Color(1.0, 0.6, 0.28)
		tocha.light_energy = 2.0
		tocha.omni_range = 7.0
		tocha.position = Vector3(1.8, 1.8, 1.6)
		cam.add_child(tocha)
		tocha.position = Vector3(2.0, 0.6, -2.0)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(400, 400)
	chao.mesh = plano
	var sh := Shader.new()
	sh.code = "shader_type spatial; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 g=floor(w.xz/0.5); float k=mod(g.x+g.y,2.0); ALBEDO=mix(vec3(0.17,0.2,0.12),vec3(0.22,0.25,0.16),k); ROUGHNESS=1.0;}"
	chao.material_override = ShaderMaterial.new()
	chao.material_override.shader = sh
	add_child(chao)
	cam.fov = 36
	add_child(cam)
	cam.make_current()


func _process(delta: float) -> void:
	if alvo == null:
		return
	alvo.position.z -= vel * delta
	var foco := alvo.position + Vector3(0, alto * 0.5, 0)
	cam.position = foco + (LADOS[opcoes["lado"]] as Vector3).normalized() * alto * 2.3 / float(opcoes["perto"])
	cam.look_at(foco)


func _um(kind: String) -> void:
	# quem não é inimigo (a Ruína Andante) só tem o visual
	var k: Dictionary = EnemyScript.KINDS.get(kind, {"escala": 1.0, "preparo": 0.4, "vel": Vector2.ONE * 2.2})
	alvo = Node3D.new()
	add_child(alvo)
	alto = float(InimigoTripo.dados(kind)["altura"]) * float(k["escala"])
	var m = InimigoTripo.criar(alvo, kind, float(k["escala"]), float(k["preparo"]))
	var linhas: Array = []
	for r in ROTEIRO:
		if opcoes.has("so") and not r[0] in String(opcoes["so"]).split(","):
			continue
		vel = float(k["vel"].y) * float(r[1])
		if r[0] == "morrer":
			m.morrer()
		else:
			m.acao(r[0])
		var linha: Array[Image] = []
		var n := int(r[3])
		if opcoes.has("filme"):
			await get_tree().create_timer(float(r[2])).timeout
			continue
		for i in n:
			await get_tree().create_timer(float(r[2]) / n).timeout
			await RenderingServer.frame_post_draw
			linha.append(get_viewport().get_texture().get_image())
		if r[0] in ["atacar", "dano"]:
			m.acao("parado")
		linhas.append(linha)
	alvo.queue_free()
	alvo = null
	if linhas.is_empty():
		return
	var tam: Vector2i = linhas[0][0].get_size()
	var folha := Image.create(tam.x * 8, tam.y * linhas.size(), false, linhas[0][0].get_format())
	for y in linhas.size():
		for x in linhas[y].size():
			folha.blit_rect(linhas[y][x], Rect2i(Vector2i.ZERO, tam), Vector2i(x * tam.x, y * tam.y))
	folha.save_png("%s/%s.png" % [opcoes["saida"], kind])
