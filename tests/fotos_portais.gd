## Portais e orbes no mapa, na câmera do jogo e de perto, de dia e de noite. Precisa de tela ou xvfb:
## godot --path . --resolution 1600x900 res://tests/fotos_portais.tscn -- <pasta>
## PARTE=guardiao|arena|fenda|fenda_saida|pedra|pedra_vila|retorno|travessia|orbes|lumes|pecas|cristal (vírgulas; vazio = todas)
## "orbes@noite" = essa parte só nessa hora.
## HORA=dia|noite; TERRAS=sino,gelo... (só esses Portais do Guardião); PERTO=orbes,fenda (só esses ganham a foto de perto; 0 = nenhum).
## Não grava nada na conta do jogador: usa os arquivos de salvamento de teste de fotos_terras.gd.
## ESTUDIO=arco|resto|abre|tela|orbes|voo (vírgulas) = sem carregar o mapa (rápido): os efeitos num chão liso, com a luz
## e a câmera do jogo. "abre" = quadros de abrir, atravessar e fechar; "tela" = o vórtice de quem atravessa; "voo" =
## quadros das orbes nascendo, voando para quem passa e estourando.
extends "res://tests/fotos_estilo2.gd"

const PortalVfx = preload("res://scripts/portal_vfx.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const CAMERA_OFFSET := Vector3(0, 14.5, 11)

const TIPOS := ["xp", "brasa", "gelo", "enxofre", "sal", "ambar", "cristal_eco", "cristal_sal", "cinza", "ferro", "pedra", "obsidiana", "carne", "la", "couro", "pele_neve",
	"madeira", "peixe", "enguia", "escama", "fio", "junco", "seiva_lodo", "outra"]


func _ready() -> void:
	if OS.get_environment("ESTUDIO") == "":
		super._ready()
		return
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	_estudio.call_deferred()


# ---------------------------------------------------------------- estúdio

var _cam: Camera3D
var _env: Environment
var _luzes: Array


## O mesmo céu, brilho e curva de cor de main._build_environment, sem o mapa.
func _montar_estudio() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.6, 0.72, 0.86)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.adjustment_enabled = true
	_env.adjustment_contrast = 1.1
	_env.glow_enabled = true
	_env.glow_intensity = 0.5
	_env.glow_strength = 0.9
	_env.glow_bloom = 0.0
	_env.glow_hdr_threshold = 1.1
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.03, 0.09))
	g.add_point(0.35, Color(0.33, 0.29, 0.36))
	g.add_point(0.7, Color(0.74, 0.7, 0.64))
	g.set_color(g.get_point_count() - 1, Color(1.0, 0.97, 0.9))
	var t := GradientTexture1D.new()
	t.gradient = g
	_env.adjustment_color_correction = t
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)
	var mundo := Node3D.new()
	add_child(mundo)
	_luzes = Iluminacao.montar_ceu(mundo)
	_luzes[0].rotation_degrees = Vector3(-52, -95, 0)
	var chao := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(80, 80)
	chao.mesh = pl
	var m := StandardMaterial3D.new()
	var n := NoiseTexture2D.new()
	n.seamless = true
	n.noise = FastNoiseLite.new()
	var r := Gradient.new()
	r.set_color(0, Color(0.24, 0.33, 0.13))
	r.set_color(1, Color(0.42, 0.5, 0.22))
	n.color_ramp = r
	m.albedo_texture = n
	m.uv1_scale = Vector3(12, 12, 1)
	m.roughness = 1.0
	chao.material_override = m
	add_child(chao)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	add_child(_cam)
	_cam.make_current()
	_hora(false)


func _hora(noite: bool) -> void:
	Iluminacao.cruzar(_luzes[0], _luzes[1], 1.0 if noite else 0.0, 1.15, 0.62)
	_env.ambient_light_energy = 0.24 if noite else 0.62
	_env.ambient_light_color = Color(0.66, 0.72, 0.95) if noite else Color(0.8, 0.82, 0.86)
	_env.adjustment_saturation = 0.82 if noite else 0.97
	_env.tonemap_exposure = 0.92 if noite else 0.95


func _mira(alvo: Vector3, perto := 1.0) -> void:
	_cam.global_position = alvo + CAMERA_OFFSET * perto
	_cam.look_at(alvo)


func _faz(parte: String) -> bool:
	return parte in OS.get_environment("ESTUDIO").split(",")


func _arco(pos: Vector3, cor: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = pos
	Util.mesh(n, Util.cyl(4.2, 4.6, 0.3, 24), Color(0.4, 0.36, 0.34), Vector3(0, 0.05, 0))
	Tripo.objeto(n, "are_portal", Vector3(0, 5.0, 0), 0.0, 8000).position += Vector3(0, 0, -1.7)
	return PortalVfx.criar(n, {"forma": PortalVfx.ARCO, "meio": Vector2(0.97, 1.44), "cor": cor, "pos": Vector3(0.03, 1.93, 0.52), "alcance": 5.0, "piso": -1.73})


func _pedra(pos: Vector3, z := 0.5) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = pos
	Tripo.objeto(n, "trv_pedra_portal", Vector3(0, 3.6, 0), -0.257)
	return PortalVfx.criar(n, {"forma": PortalVfx.SOLTO, "meio": Vector2(0.86, 1.3), "cor": Color(1.0, 0.5, 0.2), "pos": Vector3(0, 1.62, z)})


func _fenda(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = pos
	Tripo.objeto(n, "ru_entrada_fenda", Vector3(4.6, 0, 0), 0.0, 6000)
	return PortalVfx.criar(n, {"forma": PortalVfx.VAZIO, "deitado": true, "meio": Vector2(1.12, 1.12), "cor": Color(0.62, 0.32, 1.0), "pos": Vector3(-0.36, 0.62, 0.0), "piso": -0.62, "alcance": 4.0})


func _boca(pos: Vector3, forma: int, cor: Color) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	n.position = pos
	for lado in [-1.0, 1.0]:
		Tripo.objeto(n, "ru_rocha_caverna", Vector3(0, 2.8, 0), lado * 0.6 + (PI if lado < 0.0 else 0.0), 4000).position += Vector3(1.8 * lado, 0, 0)
	return PortalVfx.criar(n, {"forma": forma, "meio": Vector2(1.25, 1.75), "cor": cor, "pos": Vector3(0, 1.85, 0.2)})


func _estudio() -> void:
	_montar_estudio()
	var horas := OS.get_environment("HORA").split(",") if OS.get_environment("HORA") != "" else PackedStringArray(["dia"])
	var ex = load("res://scripts/exploracao.gd")
	if _faz("arco"):
		var ids := ["sino", "bosque", "cinzas", "gelo", "charco"]
		var vs: Array = []
		for i in ids.size():
			vs.append(_arco(Vector3(-20 + 10 * i, 0, 0), ex.ARTEFATOS[ids[i]]["cor"]))
		for v in vs:
			v.por_perto(true)
			v.abrir(true, false)
		await espera(1.0)
		for h in horas:
			_hora(h == "noite")
			_mira(Vector3(0, 1.0, 0), 1.0)
			await espera(1.2)
			await foto("arco_jogo_" + h)
			_mira(Vector3(0, 1.7, 0), 0.42)
			await espera(0.3)
			await foto("arco_perto_" + h)
			_mira(Vector3(-10, 1.7, 0), 0.55)
			await espera(0.3)
			await foto("arco_dois_" + h)
		for v in vs:
			v.get_parent().queue_free()
	if _faz("resto"):
		var vs := [_pedra(Vector3(-12, 0, 0), 0.35), _pedra(Vector3(-6, 0, 0), 0.62), _fenda(Vector3(0, 0, 0)), _boca(Vector3(6.5, 0, 0), PortalVfx.VAZIO, Color(0.62, 0.32, 1.0)), _boca(Vector3(13, 0, 0), PortalVfx.SOLTO, ex.ARTEFATOS["gelo"]["cor"])]
		for v in vs:
			v.por_perto(true)
			v.abrir(true, false)
		await espera(1.0)
		for h in horas:
			_hora(h == "noite")
			_mira(Vector3(0.5, 0.8, 0), 1.45)
			await espera(1.0)
			await foto("resto_jogo_" + h)
			for par in [["pedra", -9.0], ["fenda", 0.0], ["saida", 9.7]]:
				_mira(Vector3(par[1], 1.2, 0), 0.62)
				await espera(0.3)
				await foto("resto_%s_%s" % [par[0], h])
		for v in vs:
			v.get_parent().queue_free()
	if _faz("abre"):
		_hora(horas[0] == "noite")
		var vs := [_arco(Vector3(-6, 0, 0), ex.ARTEFATOS["bosque"]["cor"]), _fenda(Vector3(0, 0, 0)), _pedra(Vector3(5, 0, 0), 0.62)]
		_mira(Vector3(-0.5, 1.2, 0), 0.8)
		for v in vs:
			v.por_perto(true)
		await espera(0.5)
		for v in vs:
			v.abrir(true)
		for k in 6:
			await espera(0.16)
			await foto("abre_%d" % k)
		await espera(1.0)
		for v in vs:
			v.atravessar()
		for k in 4:
			await espera(0.12)
			await foto("passa_%d" % k)
		await espera(0.8)
		for v in vs:
			v.abrir(false)
		for k in 4:
			await espera(0.13)
			await foto("fecha_%d" % k)
		for v in vs:
			v.get_parent().queue_free()
	if _faz("orbes"):
		var os: Array = []
		var mesa := Node3D.new()
		add_child(mesa)
		for i in TIPOS.size():
			os.append(OrbeVfx.criar(mesa, TIPOS[i], {"pos": Vector3(-6.3 + 1.8 * float(i % 8), OrbeVfx.ALTO, -2.0 + 2.0 * float(i / 8))}))
		for h in horas:
			_hora(h == "noite")
			_mira(Vector3(0, 0.4, 0), 0.62)
			await espera(1.3)
			await foto("orbes_%s" % h)
			_mira(Vector3(0, 0.4, 0), 1.0)
			await espera(0.2)
			await foto("orbes_jogo_%s" % h)
			for k in 3:
				_mira(Vector3(-4.5 + 4.6 * float(k), 0.4, -0.2), 0.3)
				await espera(0.2)
				await foto("orbes_perto%d_%s" % [k, h])
		mesa.queue_free()
	if _faz("voo"):
		_hora(horas[0] == "noite")
		_mira(Vector3(0, 0.6, 0), 0.4)
		var mesa := Node3D.new()
		add_child(mesa)
		await espera(0.3)
		Engine.time_scale = 0.25  # sem placa de vídeo cada quadro demora: assim as poses não se perdem
		var os: Array = []
		for i in 5:
			var o := OrbeVfx.criar(mesa, ["xp", "brasa", "gelo", "ferro", "xp"][i], {"pos": Vector3(-3.2 + 1.6 * i, OrbeVfx.ALTO, 0)})
			o.nascer()
			os.append(o)
		for k in 5:
			await foto("voo_nasce_%d" % k)
			await espera(0.09)
		await espera(0.4)
		var destino := Vector3(0, 1.1, -2.4)
		var t := 0.0
		var k := 0
		while t < 0.42:
			await get_tree().process_frame
			var d := get_process_delta_time()
			t += d
			for o in os:
				o.global_position = o.global_position.move_toward(destino, 11.0 * d)
				o.andou(d)
			if t > 0.06 + 0.07 * k and k < 4:
				await foto("voo_%d" % k)
				k += 1
		for o in os:
			OrbeVfx.estourar(mesa, Vector3(o.global_position.x + os.find(o) * 1.3 - 2.6, 1.1, -1.2), o.tipo, 1.0, null)
			o.murchar(o)
		for j in 5:
			await foto("voo_estoura_%d" % j)
			await espera(0.07)
		Engine.time_scale = 1.0
		mesa.queue_free()
	if _faz("tela"):
		_mira(Vector3(0, 1, 0))
		var camada := CanvasLayer.new()
		add_child(camada)
		var pano := ColorRect.new()
		pano.set_anchors_preset(Control.PRESET_FULL_RECT)
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/portal_tela.gdshader")
		pano.material = m
		camada.add_child(pano)
		m.set_shader_parameter("energia", PortalVfx.energia())
		for par in [["brasa", Color(1.0, 0.5, 0.2)], ["fenda", Color(0.62, 0.32, 1.0)]]:
			var c: Color = PortalVfx.viva(par[1])
			m.set_shader_parameter("cor", c)
			m.set_shader_parameter("cor_clara", PortalVfx.clara(c))
			m.set_shader_parameter("cor_media", PortalVfx.media(c, 0.4))
			m.set_shader_parameter("cor_funda", PortalVfx.media(c, 0.07))
			for f in [1.0, 0.75, 0.5, 0.25]:
				m.set_shader_parameter("fecha", f)
				await espera(0.1)
				await foto("tela_%s_%d" % [par[0], int(f * 100.0)])
		camada.queue_free()
	get_tree().quit()


# ---------------------------------------------------------------- no mapa

var _h := ""


func _quer(parte: String) -> bool:
	return super._quer(parte) or (parte + "@" + _h) in OS.get_environment("PARTE").split(",")


## O jogador fica ao lado do alvo (os efeitos acordam com alguém por perto) e a câmera olha como no jogo.
func _tira(alvo: Vector3, nome: String, afasta := Vector3(-2.6, 0, 1.6), mira := 0.6, perto := 0.5) -> void:
	var p = main.player
	var onde := alvo + afasta
	p.global_position = (_no_chao(onde) if alvo.y > -50.0 else onde) + Vector3(0, 0.3, 0)
	await espera(2.4)
	cam(alvo + main.CAMERA_OFFSET, alvo + Vector3(0, mira, 0), 50.0)
	main._atualizar_placas()
	await espera(0.6)
	await foto(nome)
	var de_perto := OS.get_environment("PERTO")
	if de_perto == "" or nome.get_slice("_", 0) in de_perto.split(","):
		cam(alvo + main.CAMERA_OFFSET * perto + Vector3(0, mira, 0), alvo + Vector3(0, mira * 1.4, 0), 50.0)
		await espera(0.3)
		await foto(nome + "_perto")


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(1.0)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	var ex = main.exploracao
	var horas := OS.get_environment("HORA").split(",") if OS.get_environment("HORA") != "" else PackedStringArray(["dia", "noite"])
	var so := OS.get_environment("TERRAS").split(",") if OS.get_environment("TERRAS") != "" else PackedStringArray()
	# tudo aberto: encaixes completos, Pedras-Portal acesas
	for id in ex.terras:
		for i in 3:
			Game.unlocks["encaixe:%s:%d" % [id, i]] = true
	for id in main.travessia.ilhas:
		Game.unlocks["portal:" + id] = true
	for h in horas:
		_h = h
		main.is_night = h == "noite"
		main.phase_left = (main.NIGHT_LENGTH if h == "noite" else main.duracao_dia()) * 0.5
		await espera(2.0)
		if _quer("guardiao"):
			for id in ex.terras:
				if so.is_empty() or id in so:
					await _tira(ex.terras[id]["portal"].global_position, "guardiao_%s_%s" % [id, h], Vector3(-4.5, 0, 3.5), 1.6, 0.6)
		if _quer("arena"):
			var c: Vector3 = ex.terras["sino"]["arena"]
			await _tira(c + Vector3(0, 0, ex.ARENA_RAIO - 1.0), "arena_%s" % h, Vector3(-3.0, 0.2, -3.0), 1.2)
		if _quer("fenda") or _quer("fenda_saida"):
			if not main.masmorra.aberta():
				main.masmorra.abrir()
			if _quer("fenda"):
				await _tira(main.masmorra.entrada.global_position, "fenda_%s" % h, Vector3(-3.4, 0, 2.6))
			if _quer("fenda_saida"):
				await _tira(main.masmorra.saida.global_position, "fenda_saida_%s" % h, Vector3(-3.0, 0.2, -2.0), 1.2)
		if _quer("pedra") or _quer("pedra_vila"):
			for id in main.travessia.ilhas:
				var il: Dictionary = main.travessia.ilhas[id]
				if not il.has("portal_ilha"):
					continue
				if _quer("pedra"):
					await _tira(il["portal_ilha"].global_position, "pedra_%s_%s" % [id, h], Vector3(-3.0, 0, 2.2), 1.2)
				if _quer("pedra_vila"):
					await _tira(il["portal_vila"].global_position, "pedra_vila_%s_%s" % [id, h], Vector3(-3.0, 0, 2.2), 1.2)
				break
		if _quer("orbes"):
			# uma fileira de cada coisa que cai, longe do ímã do jogador
			var c := _no_chao(ex.terras["bosque"]["pilares"][0].global_position + Vector3(0, 0, 9.0))
			for i in TIPOS.size():
				main.drops.largar(TIPOS[i], 6, c + Vector3(-5.6 + 1.6 * float(i % 8), 0, -1.2 + 2.6 * float(i / 8)))
			await _tira(c, "orbes_%s" % h, Vector3(0, 0, -7.0), 0.2, 0.42)
			main.drops.limpar()
		if _quer("lumes"):
			for id in main.ruinas.ruinas:
				main.ruinas.ruinas[id]["acesos"] = [true, true, true]
				main.ruinas._aplicar_visual(id)
				await _tira(main.ruinas.ruinas[id]["relicario"].global_position, "lumes_%s_%s" % [id, h], Vector3(-3, 0, 4), 0.6)
				break
		if _quer("pecas"):
			await _tira(ex.terras["bosque"]["pecas"][1].global_position, "peca_%s" % h)
		if _quer("cristal"):
			var c := _no_chao(ex.terras["bosque"]["pilares"][0].global_position + Vector3(4.5, 0, 10.5))
			main.impactos.efeito_local("cristal", c, [9999])
			await _tira(c, "cristal_%s" % h, Vector3(-3.0, 0, 1.0), 0.6)
			main.impactos.efeito_local("cristal_some", c, [9999, true])
		if _quer("travessia"):
			# como o jogador vê: câmera do jogo, HUD, o vórtice na tela e a chegada
			main.camera_foto = false
			main.camera_cena = false
			main.hud.visible = true
			var id: String = main.travessia.ilhas.keys()[0]
			p.global_position = main.travessia.ilhas[id]["portal_vila"].to_global(Vector3(0, 0.3, 2.6))
			await espera(3.0)
			await foto("travessia_antes_%s" % h)
			Engine.time_scale = 0.2
			main.travessia.teleportar_portal(p, id, true)
			for k in 5:
				await foto("travessia_%d_%s" % [k, h])
				await espera(0.1)
			Engine.time_scale = 1.0
			await espera(2.0)
			await foto("travessia_depois_%s" % h)
			main.camera_foto = true
			main.camera_cena = true
			main.hud.visible = false
		if _quer("retorno"):
			var c := _no_chao(ex.terras["bosque"]["pilares"][0].global_position + Vector3(4.0, 0, 7.0))
			await _tira(c, "retorno_antes_%s" % h, Vector3.ZERO, 0.8)
			p.pedir_retorno()
			for k in 3:
				await espera(1.1)
				await foto("retorno_%d_%s" % [k, h])
			await espera(3.0)
			cam(p.global_position + main.CAMERA_OFFSET, p.global_position + Vector3(0, 0.6, 0), 50.0)
			await foto("retorno_chegada_%s" % h)
	get_tree().quit()
