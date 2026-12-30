## Palco dos colossos: roda um golpe de cada vez, sem o mapa, e fotografa os instantes que importam (preparo, acerto,
## rescaldo). É o jeito rápido de conferir animação + efeito juntos: ~20 s por golpe com Vulkan por software.
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 30 --resolution 960x540 \
##     res://tests/palco_colossos.tscn -- <pasta> [dia|noite] [cam=jogo|jogo_lado|jogo_costas|cena|lado|lado2|perto|frente|tras|cima|ancora|x,y,z,ax,ay,az] [chao=vila|arena] [qualidade=alta] \
##     [plantado=1] [rachada=1] [ancoras=1] [ladeira=12] [estrada=0] [longe=5.4] [de_lado=1.2] [recuo=1.0] [elemento=fogo] <colosso>:<golpe>[,<golpe>...] ...
## `golpe` é o nome no kit do colosso (scripts/golpes_colossos.gd) ou "fase", "morte", "parado", "andar",
## "enfurecido" (parado já na fase 2: o que escapa do corpo; também usa tempos=).
## "todos" no lugar do golpe = o kit inteiro. filme=1 grava todos os quadros (para virar vídeo com ffmpeg); com
## --write-movie <arquivo.avi> a Godot grava imagem e som juntos, e a linha PALCO CENA diz em que quadro cada golpe começa.
## som=1 (com --headless e sem --fixed-fps: tempo real) grava o que se ouve de cada golpe em <colosso>_<golpe>.wav.
## sumindo=1 (com --headless --fixed-fps 30) tira o colosso do mundo no meio de cada golpe e de cada momento, sem fotos: o
## efeito que ficou não pode dar SCRIPT ERROR nem ERROR. Cada golpe também é interrompido (atordoado) no meio do preparo.
## Junta as fotos numa folha: python3 tools/folha_fotos.py <pasta>
extends Node3D

const BossScript = preload("res://scripts/boss.gd")
const Exploracao = preload("res://scripts/exploracao.gd")
const Util = preload("res://scripts/util.gd")

## Instantes: fração do preparo (antes) e segundos depois do acerto.
var antes := [0.35, 0.85]
var depois := [0.04, 0.14, 0.3, 0.6, 1.1, 1.9]
## Morte e troca de fase: segundos desde o começo (tempos=1.0,3.5).
var tempos: Array = []


class Chefe extends "res://scripts/boss.gd":
	func super_ancoras(tipo: String) -> void:
		super._spawn_anchors(tipo)

	## As âncoras só com ancoras=1: os fios delas passam na frente de tudo.
	func _spawn_anchors(tipo: String = "") -> void:
		if "ancoras=1" in OS.get_cmdline_user_args():
			super._spawn_anchors(tipo)


class Palco extends Node3D:
	var state := "playing"
	var relevo = null
	var hud := Aviso.new()
	var masmorra := Fora.new()
	var bell: Node3D
	var player: Node3D
	var colossus = null
	var impactos
	var inimigos_rede := {}
	var is_night := true
	var evento := ""
	var preparo := false
	const MURO_RAIO := 25.0
	const MAPA_RAIO := 9999.0
	## ladeira=12: chão inclinado (graus), com ondulação; 0 = plano.
	static var ladeira := 0.0
	## estrada=0.6: a estrada alta dos portões (relevo.gd), com o meio dela a 0,6 m do colosso: 7,3 m de tampo e o vão dos dois
	## lados. INF = sem ela.
	static var estrada := INF

	func altura(p) -> float:
		return morro(p)

	static func plano() -> bool:
		return ladeira == 0.0 and estrada == INF

	static func morro(p: Vector3) -> float:
		if estrada != INF:
			return -8.0 * smoothstep(3.65, 5.45, absf(p.x - estrada))
		return 0.0 if ladeira == 0.0 else tan(deg_to_rad(ladeira)) * (p.x * 0.8 + p.z * 0.6) + 0.35 * sin(p.x * 0.45) * cos(p.z * 0.38)

	func _make_enemy(_k, _p):
		return null

	func aviso_para_todos(_texto: String, _grande := false) -> void:
		pass

	func _spawn_enemy(_x):
		return null


class Fora extends RefCounted:
	func dentro(_p) -> bool:
		return false


class Aviso extends RefCounted:
	var desvio := Callable()

	func toast(_t) -> void:
		pass

	func show_message(_t, _s) -> void:
		pass


class Boneco extends Node3D:
	var dead := false
	var health := 1e9
	var hit_radius := 0.4
	var velocity := Vector3.ZERO
	var slow_left := 0.0
	var confused_left := 0.0
	var remoto := false
	var levou := 0.0

	func take_damage(d, _q = null) -> void:
		levou += float(d)


var pasta := "/tmp/palco"
var noite := true
var camera_de := "jogo"
var chao_tex := "vila"
var filme := false
var sumindo := false
var gravador: AudioEffectRecord
var _som_de := ""
var qualidade := "alta"
var plantado := false
## rachada=1: a concha do Carapaçu já vem quebrada, como na segunda metade da luta.
var rachada := false
var longe := 5.4
var de_lado := 1.2
## cam=cena mais longe (e mirando mais alto), para o colosso alto caber no quadro.
var recuo := 1.0
var elemento := ""
var palco: Palco
var c: Chefe
var quem: Boneco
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
		elif a == "dia":
			noite = false
		elif a == "noite":
			noite = true
		elif a.begins_with("cam="):
			camera_de = a.substr(4)
		elif a.begins_with("chao="):
			chao_tex = a.substr(5)
		elif a.begins_with("qualidade="):
			qualidade = a.substr(10)
		elif a.begins_with("plantado="):
			plantado = a.substr(9) == "1"
		elif a == "rachada=1":
			rachada = true
		elif a.begins_with("ancoras="):
			pass  # lido em Chefe._spawn_anchors
		elif a.begins_with("longe="):
			longe = float(a.substr(6))
		elif a.begins_with("de_lado="):
			de_lado = float(a.substr(8))
		elif a.begins_with("recuo="):
			recuo = float(a.substr(6))
		elif a.begins_with("elemento="):
			elemento = a.substr(9)
		elif a.begins_with("ladeira="):
			Palco.ladeira = float(a.substr(8))
		elif a.begins_with("estrada="):
			Palco.estrada = float(a.substr(8))
		elif a.begins_with("filme="):
			filme = a.substr(6) == "1"
		elif a == "sumindo=1":
			sumindo = true
		elif a == "som=1":
			gravador = AudioEffectRecord.new()
			AudioServer.add_bus_effect(0, gravador)
		elif a.begins_with("depois="):
			depois = Array(a.substr(7).split(",")).map(func(x): return float(x))
		elif a.begins_with("tempos="):
			tempos = Array(a.substr(7).split(",")).map(func(x): return float(x))
		elif a.begins_with("antes="):
			antes = Array(a.substr(6).split(",")).map(func(x): return float(x))
		else:
			pedidos.append(a)
	DirAccess.make_dir_recursive_absolute(pasta)
	Game.settings["tremor"] = false
	# no processador a Qualidade cairia para "baixa" e cortaria metade das peças
	Game.settings["qualidade"] = qualidade
	_ambiente()
	palco = Palco.new()
	add_child(palco)
	var impactos = load("res://scripts/impactos.gd").new()
	impactos.main = palco
	palco.impactos = impactos
	palco.add_child(impactos)
	impactos.set_process(false)
	Fx.world = palco
	var piso := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new() if Palco.plano() else malha_do_morro().create_trimesh_shape()
	piso.add_child(forma)
	add_child(piso)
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
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.6
	env.ssao_light_affect = 0.15
	env.fog_enabled = true
	env.fog_light_color = env.background_color
	env.fog_density = 0.0025
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-46.0, 62.0, 0.0) if noite else Vector3(-52.0, -100.0, 0.0)
	luz.light_color = Color(0.6, 0.7, 1.0) if noite else Color(1.0, 0.93, 0.82)
	luz.light_energy = 0.62 if noite else 1.0
	luz.shadow_enabled = true
	luz.directional_shadow_max_distance = 70.0
	add_child(luz)
	if chao_tex == "arena":
		_arena()
		return
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(300, 300)
	plano.subdivide_depth = 8
	plano.subdivide_width = 8
	chao.mesh = plano if Palco.plano() else malha_do_morro()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/texturas/chao/%s.jpg" % chao_tex)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.111
	m.albedo_color = Color(0.72, 0.72, 0.72)
	m.roughness = 1.0
	m.metallic_specular = 0.1
	chao.material_override = m
	add_child(chao)


static func no_morro(p: Vector3) -> Vector3:
	return Vector3(p.x, Palco.morro(p), p.z)


static func malha_do_morro() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 120
	for j in n + 1:
		for i in n + 1:
			var p := Vector3(i - n * 0.5, 0, j - n * 0.5)
			p.y = Palco.morro(p)
			st.add_vertex(p)
	for j in n:
		for i in n:
			var k := j * (n + 1) + i
			for v in [k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1]:
				st.add_index(v)
	st.generate_normals()
	return st.commit()


## O chão e a luz das Arenas (exploracao._montar_arena), onde cada terra tem o seu chefe e a Sentinela sempre luta: a laje é
## clara, e o que se lê na grama pode sumir ali.
func _arena() -> void:
	var raio: float = Exploracao.ARENA_RAIO
	var cor: Color = Exploracao.ARTEFATOS["sino"]["cor"]
	var chao := Node3D.new()
	add_child(chao)
	chao.position = Vector3(0, 0, -3.0)
	Util.mesh(chao, Util.cyl(raio + 2.0, raio + 2.0, 0.1, 48), Color(0.36, 0.32, 0.3), Vector3(0, -0.15, 0))
	var piso := Exploracao.Tripo.objeto(chao, "are_piso", Vector3(raio * 2.0 + 1.0, 0.12, raio * 2.0 + 1.0))
	piso.position.y -= 0.09
	Exploracao.Modelos.tingir(piso, Color.WHITE.lerp(cor, 0.18))
	for i in 5:
		var luz := OmniLight3D.new()
		luz.light_color = cor if i < 4 else Color(1.0, 0.85, 0.7)
		luz.light_energy = 2.0 if i < 4 else 1.2
		luz.omni_range = 14.0 if i < 4 else raio * 1.6
		luz.position = Vector3(0, 10.0, 0) if i == 4 else Vector3(0, 4.0, raio * 0.94).rotated(Vector3.UP, PI * 0.25 + PI * 0.5 * i)
		chao.add_child(luz)


func _process(_delta: float) -> void:
	if quem == null or c == null or not is_instance_valid(c) or not c.is_inside_tree():
		return
	_enquadrar()


func _enquadrar() -> void:
	var p := c.global_position
	var meio := p + Vector3(0, 4.2, 0)
	match camera_de:
		"jogo", "jogo_lado", "jogo_costas":
			# a do jogo com o colosso por perto (main._update_camera, ZOOM_COLOSSO), vinda de três lados
			var de := quem.global_position + Vector3(0, 0.8, 0)
			var gira: float = {"jogo": PI, "jogo_lado": PI * 0.5, "jogo_costas": 0.0}[camera_de]
			cam.global_position = de + (Vector3(0, 14.5, 11.0) * 1.75).rotated(Vector3.UP, gira)
			cam.look_at(de)
		"lado":
			cam.global_position = meio + Vector3(-19.0, 3.0, -8.0)
			cam.look_at(meio + Vector3(0, -0.6, -2.5))
		"lado2":
			cam.global_position = meio + Vector3(19.0, 3.0, -8.0)
			cam.look_at(meio + Vector3(0, -0.6, -2.5))
		"frente":
			cam.global_position = meio + Vector3(7.0, 2.0, -19.0)
			cam.look_at(meio + Vector3(0, -0.8, 0))
		"tras":
			cam.global_position = meio + Vector3(-6.0, 4.0, 19.0)
			cam.look_at(meio)
		"cena":
			# para vídeo: parada, em diagonal, com o corpo inteiro e o lugar do golpe no quadro
			var alvo := quem.global_position + Vector3(0, 3.0 + 6.0 * (recuo - 1.0), 3.0)
			cam.global_position = alvo + Vector3(-13.5, 8.0, -14.0) * recuo
			cam.look_at(alvo)
		"perto":
			cam.global_position = meio + Vector3(-9.0, 0.5, -12.0)
			cam.look_at(meio + Vector3(0, -1.8, -4.0))
		"cima":
			cam.global_position = p + Vector3(0, 26.0, 6.0)
			cam.look_at(p + Vector3(0, 0, -4.0))
		_:
			# cam=x,y,z,ax,ay,az: de onde e para onde olha, em metros a partir dos pés dele (ele olha para -z)
			var n := camera_de.split_floats(",")
			if n.size() == 6:
				cam.global_position = p + Vector3(n[0], n[1], n[2])
				cam.look_at(p + Vector3(n[3], n[4], n[5]))


func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return  # sem tela só confere se nada dá erro
	_mostrar(true)
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_jpg(pasta.path_join(nome + ".jpg"), 0.92)
	_mostrar(filme)


## Entre uma foto e outra não desenha nada: no processador cada quadro custa quase um segundo.
func _mostrar(sim: bool) -> void:
	if _ligado == sim:
		return
	_ligado = sim
	get_viewport().disable_3d = not sim


func _novo(kind: String) -> void:
	if c != null and is_instance_valid(c):
		c.queue_free()
	if quem != null and is_instance_valid(quem):
		quem.queue_free()
	await get_tree().process_frame
	quem = Boneco.new()
	var corpo: Node3D = load("res://assets/modelos/tripo/jog_base_masculino.glb").instantiate()
	quem.add_child(corpo)
	quem.add_to_group("players")
	palco.add_child(quem)
	palco.player = quem
	var sino := Boneco.new()
	palco.add_child(sino)
	sino.global_position = Vector3(0, 0, -300)
	palco.bell = sino
	c = Chefe.new()
	c.main = palco
	c.kind = kind
	if elemento != "":
		c.variante = elemento
	palco.add_child(c)
	palco.colossus = c
	c.global_position = Vector3.ZERO
	quem.global_position = Vector3(1.2, 0, -5.4)


## Espera `s` segundos de jogo (quadro fixo), gravando se for filme.
func _passar(s: float) -> void:
	var t := 0.0
	while t < s - 0.001:
		await get_tree().process_frame
		if filme and not OS.has_feature("movie"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(pasta.path_join("f_%05d.jpg" % _q), 0.9)
			_q += 1
		t += get_process_delta_time()


func _quieto() -> void:
	c.attack_cd = 1e9
	for k in ["toll_cd", "chamar_cd", "mud_cd", "summon_cd"]:
		if k in c:
			c.set(k, 1e9)


## Dispara o golpe e devolve em quanto tempo ele acerta.
func _disparar(golpe: String) -> float:
	c.luta.comecar(golpe, quem, not plantado and c.luta._metros(c.luta.kit[golpe]) > 0.0)
	c.attack_cd = 1e9
	return c.windup_left


## Guarda o som do golpe que acabou e começa a gravar o de `nome` ("" = só guarda).
func _corta_som(nome: String) -> void:
	if gravador == null:
		return
	if _som_de != "":
		var ouvido := gravador.get_recording()
		if ouvido != null:
			ouvido.save_to_wav(pasta.path_join(_som_de + ".wav"))
	_som_de = nome
	gravador.set_recording_active(false)
	gravador.set_recording_active(nome != "")


## Cada golpe, a virada, a morte e os momentos da luta com o colosso saindo do mundo no meio.
func _sumir(kind: String, golpes: Array) -> void:
	for g in golpes + ["fase", "morte", "engasga", "concha", "seca", "afinado", "toque", "rompe"]:
		# fração do preparo (negativo) ou s depois da pancada (ou do começo, no que não é golpe)
		for quando: float in ([-0.3, -0.8] if g in golpes else []) + [0.0, 0.2, 0.7, 1.6]:
			await _novo(kind)
			_quieto()
			await _passar(0.2)
			quem.global_position = no_morro(c.global_position + Vector3(de_lado, 0, -longe))
			if c.luta.kit.has(g):
				await _passar(_disparar(g) * (absf(quando) if quando < 0.0 else 1.0))
			elif g == "fase":
				c._enfurecer()
			elif g == "morte":
				c.health = 0.0
				c._remove()
			else:
				c._evento(g)
			await _passar(maxf(0.0, quando))
			if is_instance_valid(c):
				c.queue_free()
			await _passar(2.4)
	# atordoado no meio do preparo: o que já tinha nascido precisa cair ou apagar sem erro
	for g in golpes:
		for quando: float in [0.3, 0.8]:
			await _novo(kind)
			_quieto()
			await _passar(0.2)
			quem.global_position = no_morro(c.global_position + Vector3(de_lado, 0, -longe))
			await _passar(_disparar(g) * quando)
			c.stun(4.0)
			await _passar(1.6)
	print("PALCO SUMIU %s (%d golpes)" % [kind, golpes.size()])


func _rodar(pedidos: Array) -> void:
	seed(7)
	_mostrar(filme)
	for pedido in pedidos:
		var kind := String(pedido).get_slice(":", 0)
		var golpes: Array = Array(String(pedido).get_slice(":", 1).split(",")) if ":" in pedido else ["parado"]
		if golpes == ["todos"]:
			golpes = load("res://scripts/golpes_colossos.gd").kit(kind).keys()
		if sumindo:
			await _sumir(kind, golpes)
			continue
		for g in golpes:
			await _novo(kind)
			_corta_som("%s_%s" % [kind, g])
			_quieto()
			if rachada:
				c.shell_hp = 0.0
				c._visual_estado()
			print("PALCO CENA %d %s_%s" % [Engine.get_process_frames(), kind, g])
			await _passar(1.2)
			# bem à frente do lugar em que ele vai estar na hora da pancada
			quem.global_position = no_morro(c.global_position + Vector3(de_lado, 0, -(longe if g != "lancar" else 13.0) - (c.luta._metros(c.luta.kit[g]) if c.luta.kit.has(g) and not plantado else 0.0)))
			var nome := "%s_%s" % [kind, g]
			if g in ["parado", "andar"]:
				await _foto(nome)
				continue
			if g == "enfurecido":
				c.fase = 2
				c.visual.scale = Vector3.ONE * 1.1
				c._furia_k = 1.0
				c._visual_estado()
				preload("res://scripts/vfx_colossos.gd").aura(c)
				var ja := 0.0
				for t: float in (tempos if not tempos.is_empty() else [1.25, 1.45, 1.75, 2.45]):
					await _passar(t - ja)
					ja = t
					await _foto("%s_%04d" % [nome, int(t * 1000)])
				continue
			if g in ["fase", "morte"] or not c.luta.kit.has(g):
				if g == "fase":  # a virada como no jogo; só a animação da fúria: peça o golpe "furia"
					c._enfurecer()
				elif g == "morte":
					c.health = 0.0
					c._remove()
				elif g == "ancoras":  # as âncoras do Tecelão ou os Sinos Mudos; partem todas depois do segundo instante
					c.super_ancoras("mudo" if kind == "silencio" else "")
					if camera_de == "ancora":
						var junto: Vector3 = c.anchors[0].global_position
						cam.global_position = junto + Vector3(3.0, 5.5, 8.0)
						cam.look_at(junto + Vector3(0, 2.0, 0))
				else:  # momento da luta que não é golpe: concha, engasga, seca, afinado, toque, rompe
					if g == "concha":
						c.shell_hp = 0.0
						c._visual_estado()
					c._evento(g)
				var t0 := 0.0
				for t: float in (tempos if not tempos.is_empty() else [0.3, 1.0, 1.8, 2.6, 3.3, 4.0, 4.7, 5.5]):
					await _passar(t - t0)
					t0 = t
					await _foto("%s_%04d" % [nome, int(t * 1000)])
					if g == "ancoras" and t >= float(tempos[mini(1, tempos.size() - 1)]) and not c.anchors.is_empty():
						for a in c.anchors:
							a.take_hit(1e6, quem)
						c.anchors.clear()
				continue
			var ate := _disparar(g)
			var agora := 0.0
			for k in antes:
				await _passar(ate * float(k) - agora)
				agora = ate * float(k)
				await _foto("%s_a%03d" % [nome, int(float(k) * 100)])
			await _passar(ate - agora)
			agora = 0.0
			for s in depois:
				await _passar(float(s) - agora)
				agora = float(s)
				await _foto("%s_d%04d" % [nome, int(float(s) * 1000)])
			print("PALCO %s acertou=%.0f" % [nome, quem.levou])
	_corta_som("")
	print("PALCO FIM")
	# com tela, a Godot trava ao fechar se ainda há material compilando em segundo plano: 4 s de relógio de verdade
	var fim := Time.get_ticks_msec() + (0 if DisplayServer.get_name() == "headless" else 4000)
	while Time.get_ticks_msec() < fim:
		await get_tree().process_frame
	get_tree().quit()
