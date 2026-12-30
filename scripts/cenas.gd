## Cenas curtas: a história pintada (cinematica.gd: passa na primeira vez que o jogo é aberto e fica em Carreira, no
## lobby), a badalada que começa toda partida, o final, quando o Silêncio cai, e a quebra do sino (queda_sino.gd).
## Nas três últimas a câmera passeia por tomadas fixas com faixas pretas e uma frase em cada tomada.
## Cada jogador vê a sua (no coop o mundo segue andando por trás). Espaço, Enter, Esc ou o Start do controle pulam.
## O mosaico da Irmã Calada (mosaico.gd) também passa por aqui, mas com o mundo parado (ordem/cena_da_irma.gd).
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")

const CinematicaScript = preload("res://scripts/cinematica.gd")
const MosaicoScript = preload("res://scripts/mosaico.gd")
const FundoDaNevoa = preload("res://scripts/ordem/fundo_da_nevoa.gd")

const FAIXA := 0.11  # altura de cada faixa preta (fração da tela)
## Quanto dura a tomada do sino e em que segundo dela o bronze começa a balançar.
const BADALADA_S := 3.6
const BADALADA_EM := 0.35
## Quanto dura a tomada da morte do Silêncio (vfx_golpes/silencio.gd, `morre`).
const QUEDA_S := 6.6
## Quanto a câmera fica perto do sino que racha: até logo depois de ele estourar (queda_sino.QUEBRA).
const QUEBRA_S := 3.6

var main
var ativo := false
var tipo := ""
## Liga as cenas mesmo dentro das cenas de teste (que normalmente pulam direto).
var forcar := false
## Esta cena não se pula (a quebra do sino no coop: a sala vai junta para o lobby).
var sem_pular := false
var _tomadas: Array = []
var _i := 0
var _t := 0.0
var _ao_fim: Callable
var _sino_tocou := false
var cinematica: Control
var mosaico: Control
var _hud_antes := true
var _cima: ColorRect
var _baixo: ColorRect
var _legenda: Label
var _dica: Label
## Névoa que cobre a tela entre duas tomadas (o final "calar o sino" atravessa ela).
var _veu: ColorRect
var _fundo: Node3D


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_veu = _faixa()
	_veu.color = Color(0.62, 0.67, 0.76, 0.0)
	_cima = _faixa()
	_baixo = _faixa()
	_legenda = Label.new()
	_legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legenda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legenda.add_theme_font_override("font", Tema.fonte(false, 600))
	_legenda.add_theme_font_size_override("font_size", 34)
	_legenda.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
	_legenda.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.03))
	_legenda.add_theme_constant_override("outline_size", 10)
	add_child(_legenda)
	_dica = Label.new()
	# no controle só o Start pula (_input)
	var por_dica := func(): _dica.text = Game.com_teclas("{pause}: pular" if Game.usando_controle else "{avancar} ou {pause}: pular")
	por_dica.call()
	Game.teclas_mudaram.connect(por_dica)
	_dica.add_theme_font_override("font", Tema.fonte())
	_dica.add_theme_font_size_override("font_size", 17)
	_dica.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7, 0.7))
	add_child(_dica)
	cinematica = CinematicaScript.new()
	add_child(cinematica)
	cinematica.acabou.connect(_historia_acabou)
	mosaico = MosaicoScript.new()
	add_child(mosaico)
	mosaico.acabou.connect(_historia_acabou)
	visible = false


func _faixa() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0, 0, 0)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


## Liga ou desliga pela opção "Cenas" e pula nas cenas de teste.
func deve_tocar() -> bool:
	if forcar:
		return true
	if not bool(Game.settings.get("cenas", true)):
		return false
	return not em_teste()


func em_teste() -> bool:
	var cena := get_tree().current_scene
	return cena != null and cena.scene_file_path.begins_with("res://tests/")


## A cena `qual` passa nesta máquina agora?
func passa(qual: String) -> bool:
	if not deve_tocar() or main == null or main.player == null:
		return false
	return CinematicaScript.pronta() if qual == "abertura" else qual != "irma" or MosaicoScript.pronta()


## Começa uma cena ("abertura", "badalada", "irma", "final", "final_calar", "quebra" ou "fundo", a porta das Fendas
## Profundas). `ao_fim` roda quando acaba ou é pulada. `grupo`: a página fica na tela até mosaico.soltar(), e quem não vê cenas também espera.
func tocar(qual: String, ao_fim: Callable = Callable(), grupo := false) -> void:
	if ativo:
		pular()
	var vai := passa(qual)
	if not vai and not grupo:
		if qual == "badalada":
			main.bell.badalar()
		if ao_fim.is_valid():
			ao_fim.call()
		return
	tipo = qual
	var historia := qual in ["abertura", "irma"]
	_tomadas = [] if historia else tomadas(qual)
	if qual == "final_calar":
		_fundo = FundoDaNevoa.new()
		main.add_child(_fundo)
	_ao_fim = ao_fim
	_i = 0
	_t = 0.0
	_sino_tocou = false
	ativo = true
	visible = true
	_hud_antes = main.hud.visible
	main.hud.visible = false
	for n in [_cima, _baixo, _legenda, _dica]:
		n.visible = not historia
	_dica.visible = not historia and not sem_pular
	if qual == "irma":
		main.camera_cena = true  # ninguém anda nem abre janela por baixo da página
		mosaico.espera_grupo = grupo
		if vai:
			mosaico.tocar(_grupo())
		else:
			mosaico.so_esperar()
		return
	if historia:
		cinematica.tocar()
		return
	main.camera_cena = true
	_mostrar_tomada()


## O visual de cada jogador da partida, o desta tela primeiro.
func _grupo() -> Array:
	var l := [main._visual_de(main.player)]
	for p in get_tree().get_nodes_in_group("players"):
		if p != main.player and not p.is_queued_for_deletion():
			l.append(main._visual_de(p))
	return l


## A história pintada está na tela?
func em_historia() -> bool:
	return ativo and (cinematica.ativo or mosaico.ativo)


## A badalada não gasta o dia de quem é dono do mundo.
func segura_o_dia() -> bool:
	return ativo and tipo == "badalada"


func _historia_acabou() -> void:
	if ativo and tipo in ["abertura", "irma"]:
		_terminar()


## As tomadas: [câmera de, câmera até, olha de, olha até, segundos, frase]. Com um Vector2 no fim, a névoa cobre a tela no
## começo (x) e no fim (y) dela.
func tomadas(qual: String) -> Array:
	var sino: Vector3 = main.bell.global_position
	var pp: Vector3 = main.player.global_position
	var ninho: Vector3 = main.regioes[main.AREAS.size()]["centro"] if main.regioes.size() > main.AREAS.size() else Vector3(150, 0, 0)
	var para_ninho := Vector3(ninho.x, 0, ninho.z).normalized()
	if qual == "fundo":
		return main.masmorra.profundas.fim.tomadas()
	if qual in ["final", "final_calar"]:
		var lista := [
			[sino + Vector3(7.5, 2.2, 8.5), sino + Vector3(6.0, 6.0, 7.0), sino + Vector3(0, 2.2, 0), sino + Vector3(0, 2.8, 0), 4.0, "O Silêncio foi calado."],
			[sino + Vector3(-20, 14, 26), sino + Vector3(-50, 40, 70), sino, sino + para_ninho * 60.0, 5.0, "A névoa recua das chapadas de Vaurel."],
			[pp + Vector3(0, 9, 10), pp + Vector3(0, 5.5, 6.5), pp + Vector3(0, 1.0, 0), pp + Vector3(0, 1.2, 0), 4.5, "O Sino-Brasa toca, e a vila dorme em paz.\nAté a próxima temporada."],
		]
		if qual == "final_calar":
			var f: Vector3 = FundoDaNevoa.ONDE
			var beira: Vector3 = para_ninho * float(main.MAPA_RAIO)
			lista = [
				[sino + Vector3(7.5, 2.2, 8.5), sino + Vector3(6.0, 6.0, 7.0), sino + Vector3(0, 2.2, 0), sino + Vector3(0, 2.8, 0), 4.5, "O Sino-Brasa segura a voz.\nPela primeira vez, ninguém em Vaurel tem medo do silêncio."],
				[beira * 0.7 + Vector3(0, 40, 0), beira * 1.08 + Vector3(0, 6, 0), beira * 1.2 + Vector3(0, -10, 0), beira * 1.4 + Vector3(0, -40, 0), 5.0, "A névoa não avança. Ela se abre.", Vector2(0, 1)],
				[f + Vector3(0, 74, 34), f + Vector3(0, 34, 40), f + Vector3(0, 0, -34), f + Vector3(0, 0, -16), 6.5, "E lá embaixo, inteiras, estão as vilas que ela engoliu.", Vector2(1, 0)],
				[f + Vector3(7, 2.3, 13), f + Vector3(4.2, 1.9, 9.0), f + Vector3(0, 3.0, 0), f + Vector3(0, 3.0, -2), 6.0, "No fundo, alguém acende uma luz de volta.\nAté a próxima temporada."],
			]
		var caiu := _onde_caiu()
		if caiu != Vector3.INF:
			# antes do sino, o fim dele: a câmera de quem joga desce até perto e fica olhando a claridade sair do peito dele e levar as asas
			var de_onde: Vector3 = main.camera.global_position - caiu if main.camera != null else Vector3(0, 14, 18)
			de_onde.y = 0.0
			de_onde = de_onde.normalized() if de_onde.length() > 1.0 else Vector3(0, 0, 1)
			lista.push_front([caiu + de_onde * 29.0 + Vector3(0, 15.0, 0), caiu + de_onde.rotated(Vector3.UP, 0.3) * 19.0 + Vector3(0, 8.5, 0), caiu + Vector3(0, 8.0, 0), caiu + Vector3(0, 3.0, 0), QUEDA_S, lista[0][5]])
			lista[1][5] = ""
		return lista
	if qual == "quebra":
		# de perto enquanto ele racha, do lado em que ninguém tapa; de cima e do sul (como a câmera do jogo) quando a vila cai
		var bronze := sino + Vector3(0, 3.6, 0)
		var d := _lado_livre(sino)
		return [
			[sino + d * 9.8 + Vector3(0, 2.0, 0), sino + d * 7.6 + Vector3(0, 2.5, 0), bronze, bronze, QUEBRA_S, "O Sino-Brasa está se partindo."],
			[sino + Vector3(0, 21.0, 27.0), sino + Vector3(0, 27.0, 35.0), sino + Vector3(0, 1.0, 0), sino + Vector3(0, 0, -1.0), 7.0, "E Vaurel cai com ele."],
		]
	# badalada: de perto, de baixo para cima, e um voo até a câmera de quem joga
	var meio := sino + Vector3(0, 3.7, 0)
	return [
		[sino + Vector3(4.6, 1.9, 9.6), sino + Vector3(3.4, 2.3, 8.8), meio, meio, BADALADA_S, tr("O Sino-Brasa toca. É o Dia %d.") % main.day],
		[sino + Vector3(3.4, 2.3, 8.8), pp + main.CAMERA_OFFSET, meio, pp, 1.5, ""],
	]


## De onde olhar o sino de perto: o mais ao sul possível, sem monstro nem jogador entre a câmera e ele.
func _lado_livre(sino: Vector3) -> Vector3:
	var melhor := Vector3(0, 0, 1)
	var nota := -INF
	for g in [18.0, -18.0, 50.0, -50.0, 85.0, -85.0, 130.0, -130.0]:
		var d := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(g))
		var folga := 6.0
		for grupo in ["enemies", "players"]:
			for e: Node3D in get_tree().get_nodes_in_group(grupo):
				var p := e.global_position - sino
				p.y = 0.0
				if p.length() < 16.0:
					var raio := 3.0 if e.get("is_colossus") == true else 0.6
					folga = minf(folga, p.distance_to(d * clampf(p.dot(d), 2.0, 11.0)) - raio)
		var n := folga * 1.5 - absf(g) / 60.0
		if n > nota:
			nota = n
			melhor = d
	return melhor


## Onde o Silêncio acabou de cair (Vector3.INF se não foi agora).
func _onde_caiu() -> Vector3:
	var c = main.colossus
	if is_instance_valid(c) and c.kind == "silencio" and c.health <= 0.0:
		return c.global_position
	var no: Node = main.get_node_or_null("ColossoCaido")
	return no.global_position if no != null and no.kind == "silencio" else Vector3.INF


func _mostrar_tomada() -> void:
	if is_instance_valid(_fundo) and _tomadas[_i].size() > 6 and Vector2(_tomadas[_i][6]).x > 0.0:
		_fundo.acender(5.0)
	_legenda.text = String(_tomadas[_i][5])
	_legenda.modulate.a = 0.0


func _process(delta: float) -> void:
	if not ativo or em_historia():
		return
	# a tela de carregamento ainda cobre o mundo: a tomada espera para começar do começo
	if main.carregando != null and is_instance_valid(main.carregando) and not main.carregando.saindo():
		delta = 0.0
	delta = minf(delta, 0.1)
	var tela := get_viewport().get_visible_rect().size
	var h := tela.y * FAIXA
	_cima.position = Vector2.ZERO
	_cima.size = Vector2(tela.x, h)
	_baixo.position = Vector2(0, tela.y - h)
	_baixo.size = Vector2(tela.x, h)
	_veu.size = tela
	_legenda.position = Vector2(tela.x * 0.1, tela.y - h - 110)
	_legenda.size = Vector2(tela.x * 0.8, 100)
	_dica.position = Vector2(tela.x - 190, tela.y - h + 12)
	_t += delta
	if tipo == "badalada" and not _sino_tocou and _t >= BADALADA_EM:
		_tocar_sino()
	var tm: Array = _tomadas[_i]
	var dur := float(tm[4])
	var f := clampf(_t / dur, 0.0, 1.0)
	var s := f * f * (3.0 - 2.0 * f)
	var cam: Camera3D = main.camera
	cam.global_position = Vector3(tm[0]).lerp(tm[1], s)
	var olha: Vector3 = Vector3(tm[2]).lerp(tm[3], s)
	if cam.global_position.distance_to(olha) > 0.1:
		cam.look_at(olha)
	_legenda.modulate.a = clampf(minf(_t / 0.6, (dur - _t) / 0.5), 0.0, 1.0)
	var veu: Vector2 = tm[6] if tm.size() > 6 else Vector2.ZERO
	_veu.color.a = maxf(veu.x * (1.0 - smoothstep(0.1, 1.8, _t)), veu.y * smoothstep(dur - 1.6, dur - 0.15, _t))
	if _t >= dur:
		_t = 0.0
		_i += 1
		if _i >= _tomadas.size():
			_terminar()
		else:
			_mostrar_tomada()


func _tocar_sino() -> void:
	_sino_tocou = true
	main.bell.badalar()


func _input(event: InputEvent) -> void:
	if not ativo:
		return
	if cinematica.ativo and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if not event.is_echo():
			cinematica.avancar()
		return
	if mosaico.ativo:
		# a página abre no meio do jogo: o golpe em curso (Espaço, A) espera um segundo, e no controle só o Start pula
		if event.is_action_pressed("pause") or (event.is_action_pressed("ui_cancel") and not event is InputEventJoypadButton):
			mosaico.pular()
		elif event.is_action_pressed("ui_accept") and not event.is_echo() and mosaico.lida():
			mosaico.avancar()
		# só o aperto fica aqui: o LB ou RB solto com a página aberta precisa chegar ao Game
		if event.is_pressed():
			get_viewport().set_input_as_handled()
		return
	if sem_pular:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
		return
	# o final começa no último golpe da luta: no controle só o Start pula, e o Espaço (que também bate) espera um segundo
	var golpe: bool = event is InputEventJoypadButton or (tipo in ["final", "final_calar", "quebra", "fundo"] and _i == 0 and _t < 1.0 and event.is_action("attack"))
	if event.is_action_pressed("pause") or (not golpe and (event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"))):
		get_viewport().set_input_as_handled()
		pular()


func pular() -> void:
	if ativo:
		_terminar()


func _terminar() -> void:
	ativo = false
	cinematica.terminar()
	mosaico.terminar()
	visible = false
	sem_pular = false
	_veu.color.a = 0.0
	if is_instance_valid(_fundo):
		_fundo.queue_free()
	_fundo = null
	if tipo == "badalada" and not _sino_tocou:
		_tocar_sino()  # pulou antes: o sino toca do mesmo jeito
	main.camera_cena = false
	main.hud.visible = _hud_antes or main.state == "playing"
	if main.player != null and not tipo in ["abertura", "irma"]:
		main.camera.global_position = main.player.global_position + main.CAMERA_OFFSET
		main.camera.look_at(main.player.global_position)
	var cb := _ao_fim
	_ao_fim = Callable()
	if cb.is_valid():
		cb.call()
