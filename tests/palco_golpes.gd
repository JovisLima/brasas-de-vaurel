## Palco dos golpes do jogador: o corpo de verdade faz cada golpe ou habilidade com o efeito dele, sem o mapa, e o teste
## fotografa os instantes que importam. É o jeito rápido de conferir animação + efeito juntos (Vulkan por software).
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 60 --resolution 640x480 \
##     res://tests/palco_golpes.tscn -- <pasta> [dia|noite] [cam=jogo|jogo_costas|lado|frente|tras|perto|cima] [chao=vila] \
##     [qualidade=alta] [depois=0.0,0.08,...] <arma>:<golpe>[,<golpe>...] ...
## `golpe` é um nome de combos.gd ou de movimentos_hab.gd; "combo", "pesado", "carregado", "todos" e "habilidades" valem
## no lugar dele. filme=1 grava todos os quadros. Junta as fotos numa folha: python3 tools/folha_fotos.py <pasta>
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Combos = preload("res://scripts/combos.gd")
const Movimentos = preload("res://scripts/movimentos.gd")
const VfxGolpes = preload("res://scripts/vfx_golpes.gd")
const HabArma = preload("res://scripts/hab_arma.gd")

## Segundos a partir do acerto.
var instantes := [-0.12, -0.02, 0.03, 0.09, 0.2, 0.45, 0.9]


class Palco extends Node3D:
	var state := "playing"
	var player: Node3D
	var colossus = null
	var coleta = null
	var camera: Camera3D

	func altura(_p) -> float:
		return 0.0


## O que os efeitos precisam saber do jogador (player.gd de verdade tem o mesmo).
class Dono extends CharacterBody3D:
	var main: Node3D
	var corpo
	var modelo: Node3D
	var weapon_id := "martelo_pedra"
	var class_id := ""
	var facing := Vector3(0, 0, -1)
	var remoto := false
	var dead := false

	func evento_do_golpe(nome: String, ev: Array) -> void:
		VfxGolpes.evento(self, nome, ev)


class Alvo extends Node3D:
	var hit_radius := 0.5


var pasta := "/tmp/palco"
var noite := false
var camera_de := "jogo"
var chao_tex := "vila"
var filme := false
var qualidade := "alta"
var sexo := "m"
var com_alvo := true
var palco: Palco
var p: Dono
var alvo: Alvo
var cam := Camera3D.new()
var _q := 0
var _ligado := true


func _ready() -> void:
	var pedidos: Array = []
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var a := String(args[i])
		if i == 0:
			pasta = a
		elif a in ["dia", "noite"]:
			noite = a == "noite"
		elif a.begins_with("cam="):
			camera_de = a.substr(4)
		elif a.begins_with("chao="):
			chao_tex = a.substr(5)
		elif a.begins_with("qualidade="):
			qualidade = a.substr(10)
		elif a.begins_with("sexo="):
			sexo = a.substr(5)
		elif a.begins_with("alvo="):
			com_alvo = a.substr(5) == "1"
		elif a.begins_with("filme="):
			filme = a.substr(6) == "1"
		elif a.begins_with("depois="):
			instantes = Array(a.substr(7).split(",")).map(func(x): return float(x))
		else:
			pedidos.append(a)
	DirAccess.make_dir_recursive_absolute(pasta)
	Game.settings["tremor"] = false
	Game.settings["qualidade"] = qualidade
	_ambiente()
	palco = Palco.new()
	add_child(palco)
	palco.camera = cam
	Fx.world = palco
	add_child(cam)
	cam.fov = 50.0
	cam.make_current()
	_rodar.call_deferred(pedidos)


## A mesma luz do jogo (main._build_environment e _update_lighting): noite de lua ou meio-dia.
func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.14, 0.24) if noite else Color(0.64, 0.7, 0.76)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.72, 0.95) if noite else Color(0.72, 0.74, 0.82)
	env.ambient_light_energy = 0.24 if noite else 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92 if noite else 0.95
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.82 if noite else 0.97
	env.adjustment_contrast = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-46.0, 62.0, 0.0) if noite else Vector3(-52.0, -100.0, 0.0)
	luz.light_color = Color(0.6, 0.7, 1.0) if noite else Color(1.0, 0.93, 0.82)
	luz.light_energy = 0.62 if noite else 1.0
	luz.shadow_enabled = true
	luz.directional_shadow_max_distance = 30.0
	add_child(luz)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(120, 120)
	chao.mesh = plano
	# a grama do mapa sai mais fosca que a textura (shader fosco do terreno): aqui, um resumo dele
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode specular_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
varying vec2 v_xz;
void vertex() { v_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec3 c = texture(tex, v_xz * 0.111).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.6);
	ALBEDO = mix(vec3(0.16, 0.18, 0.066), c * 0.62, 0.42);
	ROUGHNESS = 1.0;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", load("res://assets/texturas/chao/%s.jpg" % chao_tex))
	chao.material_override = m
	add_child(chao)


func _enquadrar() -> void:
	var o := p.global_position + p.facing * 1.4
	match camera_de:
		"jogo", "jogo_costas", "jogo_lado":
			# a do jogo (main._update_camera): 14,5 de alto por 11 de fundo, mais perto para ver o desenho
			var gira: float = {"jogo": PI * 0.82, "jogo_costas": 0.12, "jogo_lado": PI * 0.5}[camera_de]
			cam.global_position = o + (Vector3(0, 14.5, 11.0) * 0.56).rotated(Vector3.UP, gira)
			cam.look_at(o + Vector3(0, 0.7, 0))
		"lado":
			cam.global_position = o + Vector3(-7.5, 2.2, 0.6)
			cam.look_at(o + Vector3(0, 1.1, 0))
		"frente":
			cam.global_position = o + Vector3(2.6, 2.2, -7.0)
			cam.look_at(o + Vector3(0, 1.0, 0.4))
		"tras":
			cam.global_position = o + Vector3(2.0, 3.2, 8.0)
			cam.look_at(o + Vector3(0, 0.9, 0))
		"perto":
			cam.global_position = o + Vector3(-3.4, 2.0, -3.6)
			cam.look_at(o + Vector3(0, 1.0, 0.8))
		"cima":
			cam.global_position = o + Vector3(0, 13.0, 0.5)
			cam.look_at(o)


func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return  # sem tela só confere se nada dá erro
	_enquadrar()
	_mostrar(true)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.92)
	_mostrar(filme)


## Entre uma foto e outra não desenha nada: no processador cada quadro custa quase um segundo.
func _mostrar(sim: bool) -> void:
	if _ligado == sim:
		return
	_ligado = sim
	get_viewport().disable_3d = not sim


func _novo(arma: String) -> void:
	if p != null and is_instance_valid(p):
		for c in palco.get_children():  # o que sobrou do golpe anterior também
			c.queue_free()
	await get_tree().process_frame
	p = Dono.new()
	p.main = palco
	p.weapon_id = arma
	palco.add_child(p)
	palco.player = p
	var visual := Node3D.new()
	p.add_child(visual)
	p.modelo = VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
	var punho := Equipamento.punho(p.modelo)
	Equipamento.arma(punho, arma)
	p.corpo = Corpo.montar(p.modelo, p, punho)
	p.corpo.set_arma(arma)
	alvo = Alvo.new()
	alvo.visible = com_alvo
	palco.add_child(alvo)
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.42
	c.height = 1.7
	mi.mesh = c
	mi.position.y = 0.85
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.26, 0.22)
	mi.material_override = m
	alvo.add_child(mi)
	alvo.global_position = p.facing * 2.3 + Vector3(0.35, 0, 0)
	_enquadrar()


## Espera `s` segundos de jogo (quadro fixo), gravando se for filme.
func _passar(s: float) -> void:
	var t := 0.0
	while t < s - 0.001:
		await get_tree().process_frame
		if filme:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(pasta.path_join("f_%05d.jpg" % _q), 0.9)
			_q += 1
		t += get_process_delta_time()


func _golpes(arma: String, pedido: String) -> Array:
	var r: Array = []
	var a: Dictionary = Combos.ARMAS[arma]
	for g in pedido.split(","):
		match g:
			"combo":
				r.append_array(a["combo"])
			"pesado", "carregado":
				r.append(a[g])
			"todos":
				r.append_array(a["combo"])
				r.append_array([a["pesado"], a["carregado"]])
			"habilidades":
				r.append_array(Combos.LENDARIAS.get(arma, []))
			_:
				r.append(g)
	return r


func _rodar(pedidos: Array) -> void:
	seed(7)
	_mostrar(filme)
	for pedido in pedidos:
		var arma := String(pedido).get_slice(":", 0)
		for g in _golpes(arma, String(pedido).get_slice(":", 1) if ":" in pedido else "todos"):
			if not Movimentos.tem(g):
				print("PALCO sem movimento: ", g)
				continue
			await _novo(arma)
			await _passar(0.35)
			p.corpo.golpear(false, false, g)
			var acerto: float = p.corpo.golpe_dur * p.corpo.fracao_acerto()
			var agora := 0.0
			var i := 0
			for s in instantes:
				var t := maxf(0.0, acerto + float(s))
				await _passar(t - agora)
				agora = maxf(agora, t)
				await _foto("%s-%s_%02d" % [arma, g, i])
				i += 1
			await _passar(0.5)
			print("PALCO %s %s acerto=%.2f" % [arma, g, acerto])
	print("PALCO FIM")
	get_tree().quit()
