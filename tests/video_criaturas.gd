## Vídeo das animações das criaturas, uma por vez, num chão quadriculado que mostra se a pata patina:
## parado, andar, correr, atacar, gestos e golpes especiais, dano e morrer, com a mesma troca de animação do jogo.
## Uso (tela ou xvfb): godot --path . --write-movie saida.avi --fixed-fps 30 --resolution 960x540 \
##   res://tests/video_criaturas.tscn -- [direita] lobo_gelo caranguejo
## "direita" filma do lado direito do bicho.
extends Node3D

const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const EnemyScript = preload("res://scripts/enemy.gd")

var alvo: Node3D
var cam := Camera3D.new()
var rotulo := Label.new()
var vel := 0.0
var _lado := Vector3(-1.0, 0.45, -0.55)


func _ready() -> void:
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.45, 0.52, 0.58)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	amb.environment.ambient_light_energy = 0.42
	amb.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -40, 0)
	sol.light_energy = 0.9
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(400, 400)
	chao.mesh = plano
	var sh := Shader.new()
	sh.code = "shader_type spatial; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 g=floor(w.xz/0.5); float k=mod(g.x+g.y,2.0); ALBEDO=mix(vec3(0.16,0.17,0.13),vec3(0.21,0.22,0.17),k); ROUGHNESS=1.0;}"
	chao.material_override = ShaderMaterial.new()
	chao.material_override.shader = sh
	add_child(chao)
	cam.fov = 38
	add_child(cam)
	cam.make_current()
	rotulo.position = Vector2(28, 20)
	rotulo.add_theme_font_size_override("font_size", 26)
	rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	rotulo.add_theme_constant_override("outline_size", 6)
	add_child(rotulo)
	get_viewport().scaling_3d_scale = 0.6
	_rodar.call_deferred()


func _process(delta: float) -> void:
	if alvo == null:
		return
	alvo.position.z -= vel * delta
	var h: float = maxf(alvo.get_meta("alto"), 1.0)
	var foco := alvo.position + Vector3(0, h * 0.42, 0)
	cam.position = foco + _lado.normalized() * h * 2.5
	cam.look_at(foco)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _rodar() -> void:
	for kind in OS.get_cmdline_user_args():
		if kind == "direita":
			_lado.x = -_lado.x
			continue
		var k: Dictionary = EnemyScript.KINDS.get(kind, {"escala": 1.0, "vel": Vector2(6, 6), "preparo": 0.4})
		alvo = Node3D.new()
		add_child(alvo)
		var m = InimigoTripo.criar(alvo, kind, float(k["escala"]), float(k["preparo"]))
		alvo.set_meta("alto", float(InimigoTripo.TIPOS[kind]["altura"]) * float(k["escala"]) * (1.25 if float(InimigoTripo.TIPOS[kind]["alt_arq"]) < 0.8 else 1.0))
		var corre: float = k["vel"].y
		_passo(kind, "parado")
		m.acao("parado")
		await _esperar(3.2)
		_passo(kind, "andando")
		vel = corre * 0.4
		m.acao("andar")
		await _esperar(2.4)
		_passo(kind, "correndo" if InimigoTripo.TIPOS[kind].get("marcha", Vector2.ZERO).y > 0.0 else "andando depressa")
		vel = corre
		await _esperar(3.0)
		vel = 0.0
		m.acao("parado")
		await _esperar(0.4)
		_passo(kind, "atacando")
		for i in 2:
			m.acao("atacar")
			await _esperar(1.5)
		for gesto in ["farejar", "uivar", "fucar", "pastar", "empinar", "rugido", "arremessar", "badalar", "dividir", "invocar"]:
			if m.animado() and m._ap.has_animation(gesto):
				_passo(kind, gesto)
				m.especial(gesto)
				await _esperar(m._ap.get_animation(gesto).length + 0.2)
		_passo(kind, "levando dano")
		m.acao("dano")
		await _esperar(0.8)
		_passo(kind, "morrendo")
		m.morrer()
		await _esperar(2.4)
		alvo.queue_free()
		alvo = null
	get_tree().quit()


func _passo(kind: String, texto: String) -> void:
	rotulo.text = "%s: %s" % [kind.replace("_", " "), texto]
