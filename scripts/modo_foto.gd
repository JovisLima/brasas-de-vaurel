## Modo foto: some o HUD, a câmera gira livre em volta do personagem e dá para escolher filtro,
## desfoque de fundo, esconder o personagem e fazer emotes. No jogo solo o mundo congela (dá para soltar).
## A foto vai para a pasta "fotos" do jogo (user://fotos), com o caminho num aviso.
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")

const FILTROS := [
	{"nome": "Natural"},
	{"nome": "Viva", "sat": 1.4, "contraste": 1.12},
	{"nome": "Sépia", "sat": 0.0, "tom": [Color(0.12, 0.07, 0.04), Color(0.55, 0.38, 0.22), Color(1.0, 0.93, 0.78)]},
	{"nome": "Preto e branco", "sat": 0.0, "contraste": 1.15},
	{"nome": "Brasa", "sat": 1.15, "tom": [Color(0.1, 0.03, 0.05), Color(0.75, 0.38, 0.2), Color(1.0, 0.9, 0.7)]},
]
const DIST_MIN := 2.5
const DIST_MAX := 30.0
const PASTA := "user://fotos"
## As teclas deste modo e o botão de cada uma no controle.
const BOTOES := {KEY_T: JOY_BUTTON_X, KEY_Y: JOY_BUTTON_Y, KEY_U: JOY_BUTTON_LEFT_STICK, KEY_C: JOY_BUTTON_RIGHT_STICK}

var main
var ativo := false
var filtro := 0
var desfoque := false
var esconder := false
var congelado := false
var giro := 0.0
var inclinacao := 0.45
var dist := 8.0
## Caminho da última foto salva (para os testes e o aviso).
var ultima := ""
var _painel: PanelContainer
var _texto: Label
var _flash: ColorRect
var _hud_antes := true
var _env_antes := {}
var _arrastando := false
var _aviso := ""


func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	_painel = PanelContainer.new()
	_painel.theme = Tema.criar()
	_painel.add_theme_stylebox_override("panel", Tema.caixa(Color(0.08, 0.06, 0.05, 0.78), Tema.BRASA, 1, 8, Vector2(14, 10)))
	_painel.position = Vector2(16, 16)
	add_child(_painel)
	_texto = Label.new()
	_texto.add_theme_font_size_override("font_size", 17)
	_texto.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
	_painel.add_child(_texto)
	_flash = ColorRect.new()
	_flash.color = Color(1, 1, 1, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)
	Game.teclas_mudaram.connect(func(): if ativo: _atualizar_texto())
	visible = false


func pode_abrir() -> bool:
	return main != null and main.player != null and main.state == "playing" and not ativo and not main.menu.is_open \
		and not main.inventario.aberto and not main.preparo and not main.camera_cena and main.hud.visible


func abrir() -> void:
	if not pode_abrir():
		return
	ativo = true
	visible = true
	_aviso = ""
	_hud_antes = main.hud.visible
	main.hud.visible = false
	main.camera_foto = true
	get_tree().call_group("players", "adornos_de_perto", true)
	var off: Vector3 = main.camera.global_position - _alvo()
	giro = atan2(off.x, off.z)
	dist = clampf(off.length(), DIST_MIN, DIST_MAX)
	inclinacao = clampf(asin(clampf(off.y / maxf(off.length(), 0.01), -1.0, 1.0)), -0.1, 1.4)
	_env_antes = {"sat": main.env.adjustment_saturation, "contraste": main.env.adjustment_contrast, "tom": main.env.adjustment_color_correction}
	congelado = Rede.solo()
	_aplicar_congelar()
	main._atualizar_placas()
	_atualizar_texto()
	Fx.play("clique", -8.0, 0.0)


func fechar() -> void:
	if not ativo:
		return
	ativo = false
	visible = false
	filtro = 0
	_aplicar_filtro()
	main.env.adjustment_saturation = _env_antes.get("sat", 1.15)
	main.env.adjustment_contrast = _env_antes.get("contraste", 1.08)
	main.env.adjustment_color_correction = _env_antes.get("tom", null)
	desfoque = false
	main.camera.attributes = null
	if esconder:
		esconder = false
		main.player.visual.visible = true
	congelado = false
	_aplicar_congelar()
	main.camera_foto = false
	get_tree().call_group("players", "adornos_de_perto", false)
	main.hud.visible = _hud_antes
	main._atualizar_placas()


func _alvo() -> Vector3:
	return main.player.global_position + Vector3(0, 1.0, 0)


func _aplicar_congelar() -> void:
	if Rede.solo():
		get_tree().paused = congelado


func _aplicar_filtro() -> void:
	var f: Dictionary = FILTROS[filtro]
	main.env.adjustment_saturation = float(f.get("sat", _env_antes.get("sat", 1.15)))
	main.env.adjustment_contrast = float(f.get("contraste", _env_antes.get("contraste", 1.08)))
	if f.has("tom"):
		var g := Gradient.new()
		var cores: Array = f["tom"]
		g.set_color(0, cores[0])
		g.set_color(1, cores[2])
		g.add_point(0.5, cores[1])
		var tex := GradientTexture1D.new()
		tex.gradient = g
		main.env.adjustment_color_correction = tex
	else:
		main.env.adjustment_color_correction = _env_antes.get("tom", null)


func _aplicar_desfoque() -> void:
	if not desfoque:
		main.camera.attributes = null
		return
	var at := CameraAttributesPractical.new()
	at.dof_blur_far_enabled = true
	at.dof_blur_far_distance = dist + 2.0
	at.dof_blur_far_transition = 6.0
	at.dof_blur_near_enabled = dist > 5.0
	at.dof_blur_near_distance = maxf(dist - 3.0, 0.5)
	at.dof_blur_near_transition = 1.5
	at.dof_blur_amount = 0.12
	main.camera.attributes = at


func _atualizar_texto() -> void:
	var t := func(a: String) -> String: return Game.tecla(a)
	var c: bool = Game.usando_controle
	var girar := "Analógico esquerdo" if c else "%s%s%s%s ou botão direito do mouse" % [t.call("move_up"), t.call("move_left"), t.call("move_down"), t.call("move_right")]
	var b := func(k: Key) -> String: return Game.JOY_NOMES[BOTOES[k]] if c else OS.get_keycode_string(k)
	_texto.text = ("Foto salva em %s\n" % _aviso if _aviso != "" else "") + "MODO FOTO\n%s: girar  ·  %s: aproximar\n%s: filtro (%s)  ·  %s: desfoque (%s)  ·  %s: esconder personagem (%s)%s\n%s: emotes  ·  %s: tirar foto  ·  %s ou %s: sair" % [
		girar, "Analógico direito" if c else "roda ou R/F",
		b.call(KEY_T), FILTROS[filtro]["nome"], b.call(KEY_Y), "sim" if desfoque else "não", b.call(KEY_U), "sim" if esconder else "não",
		("  ·  %s: congelar o mundo (%s)" % [b.call(KEY_C), "sim" if congelado else "não"]) if Rede.solo() else "",
		Game.teclas_dos_emotes(), t.call("ui_accept"), t.call("ui_cancel"), t.call("modo_foto")]


## Apertou a tecla `k` do modo foto, ou o botão dela no controle?
func _apertou(event: InputEvent, k: Key) -> bool:
	return (event is InputEventKey and event.physical_keycode == k) or (event is InputEventJoypadButton and event.button_index == BOTOES[k])


func _process(delta: float) -> void:
	if not ativo:
		return
	if main.state != "playing" or not is_instance_valid(main.player):
		fechar()
		return
	var gx := Input.get_axis("move_left", "move_right")
	var gy := Input.get_axis("move_down", "move_up")
	giro += gx * 1.8 * delta
	inclinacao = clampf(inclinacao + gy * 1.2 * delta, -0.1, 1.4)
	if Input.is_physical_key_pressed(KEY_R):
		dist = maxf(DIST_MIN, dist - 10.0 * delta)
	if Input.is_physical_key_pressed(KEY_F):
		dist = minf(DIST_MAX, dist + 10.0 * delta)
	dist = clampf(dist + Input.get_axis("mira_cima", "mira_baixo") * 10.0 * delta, DIST_MIN, DIST_MAX)
	posicionar()


## Coloca a câmera na órbita atual.
func posicionar() -> void:
	var alvo := _alvo()
	var dir := Vector3(sin(giro) * cos(inclinacao), sin(inclinacao), cos(giro) * cos(inclinacao))
	main.camera.global_position = alvo + dir * dist
	main.camera.look_at(alvo)
	if desfoque and main.camera.attributes != null:
		main.camera.attributes.dof_blur_far_distance = dist + 2.0


func _input(event: InputEvent) -> void:
	if not ativo:
		if event.is_action_pressed("modo_foto") and pode_abrir():
			Game.usou_botao()
			get_viewport().set_input_as_handled()
			abrir()
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		Game.usando_controle = event is InputEventJoypadButton  # o que esta tela usa não chega ao game.gd
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			dist = maxf(DIST_MIN, dist - 0.8)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			dist = minf(DIST_MAX, dist + 0.8)
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_arrastando = mb.pressed
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and _arrastando:
		var mm := event as InputEventMouseMotion
		giro -= mm.relative.x * 0.008
		inclinacao = clampf(inclinacao + mm.relative.y * 0.006, -0.1, 1.4)
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction) or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventJoypadButton and Game.JOY_TOQUES.has(event.button_index):
		return  # LB e RB segurados mudam os outros botões (game.gd)
	if event.is_action_pressed("pause") or event.is_action_pressed("modo_foto") or event.is_action_pressed("ui_cancel"):
		fechar()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.physical_keycode == KEY_ENTER):
		tirar_foto()
	elif _apertou(event, KEY_T):
		trocar_filtro()
	elif _apertou(event, KEY_Y):
		desfoque = not desfoque
		_aplicar_desfoque()
	elif _apertou(event, KEY_U):
		esconder = not esconder
		main.player.visual.visible = not esconder
	elif _apertou(event, KEY_C) and Rede.solo():
		congelado = not congelado
		_aplicar_congelar()
	else:
		for i in 4:
			if event.is_action_pressed("emote_%d" % (i + 1)):
				if congelado:
					congelado = false
					_aplicar_congelar()
				main.comunicacao.pedir_emote(i)
	_atualizar_texto()
	Game.usou_botao()
	get_viewport().set_input_as_handled()


func trocar_filtro() -> void:
	filtro = (filtro + 1) % FILTROS.size()
	_aplicar_filtro()
	_atualizar_texto()


## Salva a tela sem o painel do modo foto, com um clarão.
func tirar_foto() -> void:
	if DisplayServer.get_name() == "headless":
		return  # sem tela, não há o que fotografar
	_painel.visible = false
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		_painel.visible = true
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PASTA))
	var dt := Time.get_datetime_dict_from_system()
	var nome := "vaurel_%04d%02d%02d_%02d%02d%02d_%03d.png" % [dt["year"], dt["month"], dt["day"], dt["hour"], dt["minute"], dt["second"], Time.get_ticks_msec() % 1000]
	ultima = PASTA.path_join(nome)
	img.save_png(ultima)
	_painel.visible = true
	_flash.color.a = 0.8
	create_tween().tween_property(_flash, "color:a", 0.0, 0.35)
	Fx.play("clique", -2.0, 0.0)
	_aviso = ProjectSettings.globalize_path(ultima)
	_atualizar_texto()
