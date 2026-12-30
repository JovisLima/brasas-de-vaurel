## Vídeo das capas em movimento: parado, corre, vira, para de repente, dispara, pula, rola e golpeia.
## godot --path . --resolution 1280x720 --fixed-fps 30 --write-movie <saida>.avi res://tests/video_capas.tscn -- [opções]
## opções (chave=valor): fotos=<pasta> cada=0.2 | vista=costas|lado|jogo|frente|perto|volta|caido|fila|fila_frente | de=<s> ate=<s> |
##   capas=capa_vinho,capa_sal | sexos=m,f,guarda (o Guarda do Sino) | armaduras=nenhuma,couraca_pedra | arma=machado_madeira | cinto=espada_vigia (a segunda arma, nas costas) | classe=baluarte (escudo no braço ou nas costas) | cabelo=cabelo_03 |
##   roteiro=2 (anda, golpe carregado, giro, cai, levanta, escala) | zoom=1.6 | parede=1 (tampa meio corpo) | qualidade=baixa | longe=1 (o pano como no fundo da tela, Vista.longe) | aj.inercia=0.4 (qualquer número de CapaViva.jeito) | pano.arrasto=0.2 (de PanoVivo.jeito; armaduras=mitico veste o traje) | capsulas=1 (mostra as cápsulas do corpo no lugar do pano; 2 = junto com o pano)
## Com "fotos" no lugar do vídeo, salva um quadro a cada `cada` segundos.
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Util = preload("res://scripts/util.gd")
const CapaViva = preload("res://scripts/capa_viva.gd")
const Visuais = preload("res://scripts/visuais.gd")
const PanoVivo = preload("res://scripts/pano_vivo.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Escudo = preload("res://scripts/escudo.gd")
const Costas = preload("res://scripts/costas.gd")
const Vista = preload("res://scripts/vista.gd")

## Roteiro: [segundos, velocidade (m/s), giro (rad/s), acontecimento]
const ROTEIRO := [
	[1.6, 0.0, 0.0, ""],
	[1.6, 5.0, 0.0, ""],
	[0.8, 5.0, 2.4, ""],
	[0.8, 5.0, -2.8, ""],
	[1.4, 0.0, 0.0, ""],
	[1.3, 7.0, 0.0, ""],
	[0.6, 7.0, 0.0, "pulo"],
	[0.5, 7.0, 0.0, ""],
	[1.2, 0.0, 0.0, ""],
	[0.4, 9.0, 0.0, "rola"],
	[1.0, 0.0, 0.0, ""],
	[0.5, 0.0, 0.0, "golpe"],
	[0.5, 0.0, 0.0, "golpe"],
	[0.9, 0.0, 0.0, "golpe"],
	[0.35, 0.0, 9.0, ""],
	[1.3, 0.0, 0.0, ""],
]
## O segundo (roteiro=2): anda, golpe carregado, golpe em giro, cai, levanta, escala.
const ROTEIRO_2 := [
	[1.0, 0.0, 0.0, ""],
	[1.6, 1.8, 0.0, ""],
	[0.6, 0.0, 0.0, ""],
	[1.0, 0.0, 0.0, "forte"],
	[1.2, 0.0, 0.0, "giro"],
	[2.2, 0.0, 0.0, "cai"],
	[2.0, 0.0, 0.0, "levanta"],
	[2.0, 0.0, 0.0, "escala"],
]
const ACEL := 55.0
const FREIO := 70.0

var op := {"fotos": "", "cada": "0.2", "vista": "costas", "de": "0", "ate": "99", "capas": "capa_vinho,capa_sal", "sexos": "m,f",
	"armaduras": "nenhuma", "arma": "machado_madeira", "cinto": "", "classe": "", "cabelo": "cabelo_03,cabelo_08", "sombra": "1", "capsulas": "0", "zoom": "1", "roteiro": "1", "parede": "0", "longe": "0", "qualidade": "alta"}
var cam := Camera3D.new()
var atores: Array = []  # [raiz, visual, corpo]
var t := 0.0
var vel := 0.0
var rumo := 0.0
var lugar := Vector3.ZERO
var parede: MeshInstance3D  # opção parede=1: tampa meio corpo, para ver a silhueta
var _alto := 0.0
var _solto := true
var _i := -1
var _resta := 0.0
var _pulo := -1.0
var _rola := -1.0
var _quadro := -1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		if p.size() == 2 and p[0].begins_with("aj."):
			CapaViva.jeito[p[0].trim_prefix("aj.")] = float(p[1])  # experimentar outro jeito de tecido
		elif p.size() == 2 and p[0].begins_with("pano."):
			PanoVivo.jeito[p[0].trim_prefix("pano.")] = float(p[1])
		elif p.size() == 2:
			op[p[0]] = p[1]
	seed(7)
	Game.settings["qualidade"] = op["qualidade"]
	_cenario()
	var capas := String(op["capas"]).split(",")
	var sexos := String(op["sexos"]).split(",")
	var armaduras := String(op["armaduras"]).split(",")
	var cabelos := String(op["cabelo"]).split(",")
	var n := maxi(capas.size(), maxi(sexos.size(), armaduras.size()))
	for i in n:
		var raiz := CharacterBody3D.new()
		add_child(raiz)
		var visual := Node3D.new()
		raiz.add_child(visual)
		var sexo := sexos[i % sexos.size()]
		if sexo == "guarda":
			var g := Tripo.personagem(visual, "npc_vigia_guarda_sino", 1.8)
			Equipamento.arma(Equipamento.punho(g), "lanca_vigia_brasa")
			CapaViva.vestir_guarda(g)
			atores.append([raiz, visual, null, (i - (n - 1) * 0.5) * 1.7, g])
			continue
		var m := VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": cabelos[i % cabelos.size()], "cor": "castanho", "pele": "pele2"}), 1.85)
		var punho := Equipamento.punho(m)
		var arma := String(op["arma"])
		var c = Corpo.montar(m, raiz, punho)
		if arma != "maos":
			Equipamento.arma(punho, arma)
			c.set_arma(arma)
		Equipamento.nas_costas(c, op["cinto"])
		var escudo := Escudo.vestir(m, c, op["classe"], arma, "", op["cinto"])
		if c.harpa != null:
			c.harpa.vestir(op["classe"] == "bardo")
		var arm := armaduras[i % armaduras.size()]
		if Game.ARMORS.has(arm) or Visuais.eh(arm):
			Equipamento.armadura(m, arm)
		Equipamento.capa(m, capas[i % capas.size()])
		# como no jogo (player._reassentar): o que vai nas costas encosta na roupa de agora
		Costas.de(c).reassentar()
		Escudo.assentar(escudo, c)
		if c.harpa != null:
			c.harpa.assentar()
		Util.realcar.call_deferred(m, Color(0, 0, 0, 0), 0.0, Color(1, 0.6, 0.25, 0.42))
		atores.append([raiz, visual, c, (i - (n - 1) * 0.5) * 1.7, m])
	cam.fov = 40.0 / float(op["zoom"])
	add_child(cam)
	if op["parede"] == "1":
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED  # no Vulkan por software, com MSAA a profundidade lida sai pela metade
		parede = MeshInstance3D.new()
		parede.mesh = BoxMesh.new()
		(parede.mesh as BoxMesh).size = Vector3(0.5, 3.0, 0.2)
		add_child(parede)
	_por_no_lugar()


func _cenario() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.54, 0.58)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.72, 0.8)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 150, 0)
	sol.light_color = Color(1.0, 0.93, 0.82)
	sol.light_energy = 1.25
	sol.shadow_enabled = op["sombra"] == "1"
	sol.directional_shadow_max_distance = 30.0
	add_child(sol)
	# chão quadriculado, para ver o quanto anda
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvarying vec3 w;\nvoid vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }\nvoid fragment() { float q = mod(floor(w.x) + floor(w.z), 2.0); ALBEDO = mix(vec3(0.33, 0.37, 0.27), vec3(0.38, 0.42, 0.31), q); ROUGHNESS = 0.95; }"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var chao := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(300, 300)
	chao.mesh = pl
	chao.material_override = mat
	add_child(chao)
	var corpo := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = WorldBoundaryShape3D.new()
	corpo.add_child(f)
	add_child(corpo)


func _passo(delta: float) -> void:
	t += delta
	_resta -= delta
	var rot: Array = ROTEIRO_2 if op["roteiro"] == "2" else ROTEIRO
	if _resta <= 0.0:
		_i += 1
		if _i >= rot.size():
			get_tree().quit()
			return
		_resta += float(rot[_i][0])
		match rot[_i][3]:
			"cai":
				for a in atores:
					if a[2] != null:
						a[2].morrer()
					else:
						Modelos.tocar(a[4], "death", 0.05)
			"levanta":
				for a in atores:
					if a[2] != null:
						a[2].levantar()
					else:
						Modelos.tocar(a[4], "levantar", 0.2)
			"escala":
				for a in atores:
					if a[2] != null:
						a[2].escalando = true
			"forte", "giro":
				for a in atores:
					if a[2] != null:
						a[2].golpear(rot[_i][3] == "forte", rot[_i][3] == "giro")
					else:
						Modelos.tocar(a[4], "attack", 0.05)
			"pulo":
				_pulo = 0.0
			"rola":
				_rola = 0.0
				for a in atores:
					if a[2] != null:
						a[2].rolando = 0.4
			"golpe":
				for a in atores:
					if a[2] != null:
						a[2].golpear()
					else:
						Modelos.tocar(a[4], "attack", 0.05)
	var r: Array = rot[_i]
	_alto += delta * 1.2 if r[3] == "escala" else 0.0
	_solto = r[3] == ""
	vel = move_toward(vel, r[1], (ACEL if float(r[1]) > vel else FREIO) * delta) if r[3] != "rola" else float(r[1])
	rumo += float(r[2]) * delta
	lugar += Vector3(sin(rumo), 0, cos(rumo)) * -vel * delta
	if _pulo >= 0.0:
		_pulo += delta / 0.6
		if _pulo >= 1.0:
			_pulo = -1.0
	if _rola >= 0.0:
		_rola += delta / 0.4
		if _rola >= 1.0:
			_rola = -1.0
	_por_no_lugar()


func _por_no_lugar() -> void:
	var alto := (1.4 * 4.0 * _pulo * (1.0 - _pulo) if _pulo >= 0.0 else 0.0) + _alto
	for a in atores:
		var raiz: Node3D = a[0]
		raiz.position = lugar + Vector3(a[3], alto, 0)
		if a[2] == null and _solto:
			Modelos.tocar(a[4], "run" if vel > 3.0 else ("walk" if vel > 0.5 else "idle"))
		a[1].rotation.y = rumo
	var alvo := lugar + Vector3(0, 1.0 + _alto, 0)
	match op["vista"]:
		"lado":
			cam.position = lugar + Vector3(5.2, 1.5, 0.6)
		"frente":
			cam.position = lugar + Vector3(1.4, 1.7, -4.6)
		"perto":
			cam.position = lugar + Vector3(1.5, 1.8, 2.9)
		"volta":  # cada foto de um lado: costas, esquerda, frente, direita
			cam.position = lugar + Vector3(0, 1.6, 5.2).rotated(Vector3.UP, int(t / float(op["cada"])) * PI / 2.0)
		"caido":
			alvo = lugar + Vector3(0, 0.4, 0.8)
			cam.position = alvo + Vector3(3.6, 2.6, 0.6)
		"fila", "fila_frente":
			# todos lado a lado, sem perspectiva: para conferir as armaduras
			var tela := get_viewport().get_visible_rect().size
			cam.projection = Camera3D.PROJECTION_ORTHOGONAL
			cam.size = maxf(atores.size() * 1.7 * tela.y / tela.x, 2.4)
			cam.position = lugar + Vector3(0, 1.7, 8.0 if op["vista"] == "fila" else -8.0)
		"jogo":
			cam.fov = 50.0
			cam.position = lugar + Vector3(0, 14.5, 11.0)
		_:
			cam.position = lugar + Vector3(2.0, 2.1, 5.0)
	cam.look_at(alvo)
	if op["longe"] == "1":
		Vista.foco = cam.position.distance_to(lugar) - Vista.LONGE_ATE - 4.0
	if parede != null:
		parede.position = alvo.lerp(cam.position, 0.4) + cam.basis.x * 0.25
		parede.rotation.y = cam.rotation.y


## Desenha as cápsulas com que o pano esbarra, para acertar a tabela de capa_viva.gd.
func _mostrar_capsulas() -> void:
	for a in atores:
		for c in (a[1] as Node3D).find_children("Capa", "MeshInstance3D", true, false):
			if not c.get("viva"):
				continue
			c.transparency = 0.0 if op["capsulas"] == "2" else 1.0
			var velho := c.get_node_or_null("Capsulas")
			if velho != null:
				velho.free()
			var im := ImmediateMesh.new()
			var mi := MeshInstance3D.new()
			mi.name = "Capsulas"
			mi.mesh = im
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(0.1, 1.0, 0.9)
			c.add_child(mi)
			im.surface_begin(Mesh.PRIMITIVE_LINES, m)
			var pecas := []
			for i in c._caps_antes.size() / 3:
				var a4: Vector4 = c._caps_antes[i * 3]
				var b4: Vector4 = c._caps_antes[i * 3 + 1]
				var l4: Vector4 = c._caps_antes[i * 3 + 2]
				var larga := Vector3(l4.x, l4.y, l4.z)
				for l in ([-1.0, 1.0] if larga.length() > 0.001 else [0.0]):
					pecas.append([Vector3(a4.x, a4.y, a4.z) + larga * l, Vector3(b4.x, b4.y, b4.z) + larga * l, a4.w, b4.w])
			if pecas.is_empty():
				im.surface_add_vertex(Vector3.ZERO)
				im.surface_add_vertex(Vector3.ZERO)
			for pc in pecas:
				var p0: Vector3 = pc[0]
				var p1: Vector3 = pc[1]
				var r0: float = pc[2]
				var r1: float = pc[3]
				var eixo := (p1 - p0).normalized() if p0.distance_to(p1) > 0.001 else Vector3.UP
				var u := eixo.cross(Vector3.RIGHT if absf(eixo.x) < 0.9 else Vector3.UP).normalized()
				var v := eixo.cross(u)
				for k in 24:
					var d0 := (u * cos(TAU * k / 24.0) + v * sin(TAU * k / 24.0))
					var d1 := (u * cos(TAU * (k + 1) / 24.0) + v * sin(TAU * (k + 1) / 24.0))
					for f in [[p0, r0], [p1, r1]]:
						im.surface_add_vertex(f[0] + d0 * f[1])
						im.surface_add_vertex(f[0] + d1 * f[1])
					if k % 3 == 0:
						im.surface_add_vertex(p0 + d0 * r0)
						im.surface_add_vertex(p1 + d0 * r1)
						for f in [[p0, r0, -1.0], [p1, r1, 1.0]]:
							for s in 4:
								for e in [s, s + 1]:
									im.surface_add_vertex(f[0] + (d0 * cos(PI / 8 * e) + eixo * f[2] * sin(PI / 8 * e)) * f[1])
			im.surface_end()


func _process(delta: float) -> void:
	_passo(delta)
	if op["capsulas"] != "0":
		_mostrar_capsulas()
	if op["fotos"] == "":
		return
	var q := int(t / float(op["cada"]))
	var agora := q > _quadro and t >= float(op["de"])
	# entre uma foto e outra só anda, sem desenhar (a silhueta precisa do quadro anterior desenhado: aí só até chegar em `de`)
	get_viewport().disable_3d = not agora and (parede == null or t < float(op["de"]) - 0.2)
	if agora:
		_quadro = q
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(String(op["fotos"]).path_join("q_%03d.jpg" % q), 0.88)
	if t > float(op["ate"]):
		get_tree().quit()
