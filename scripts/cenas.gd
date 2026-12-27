## Cenas curtas: a abertura quando o sino toca o Dia 1 e o final quando o Silêncio cai.
## A abertura começa pela cinemática pintada (cinematica.gd) e termina nas tomadas da vila ("chegada").
## A câmera passeia por tomadas fixas com faixas pretas e uma frase em cada tomada.
## Cada jogador vê a sua (no coop o mundo segue andando por trás). Espaço, Enter ou Esc pulam.
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")

const CinematicaScript = preload("res://scripts/cinematica.gd")

const FAIXA := 0.11  # altura de cada faixa preta (fração da tela)

var main
var ativo := false
var tipo := ""
## Liga as cenas mesmo dentro das cenas de teste (que normalmente pulam direto).
var forcar := false
var _tomadas: Array = []
var _i := 0
var _t := 0.0
var _ao_fim: Callable
var cinematica: Control
var _hud_antes := true
var _cima: ColorRect
var _baixo: ColorRect
var _legenda: Label
var _dica: Label


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cima = _faixa()
	_baixo = _faixa()
	_legenda = Label.new()
	_legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legenda.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_legenda.add_theme_font_size_override("font_size", 30)
	_legenda.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
	_legenda.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.03))
	_legenda.add_theme_constant_override("outline_size", 10)
	add_child(_legenda)
	_dica = Label.new()
	_dica.text = "Espaço ou Esc: pular"
	_dica.add_theme_font_size_override("font_size", 14)
	_dica.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7, 0.7))
	add_child(_dica)
	cinematica = CinematicaScript.new()
	add_child(cinematica)
	cinematica.acabou.connect(_historia_acabou)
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


## Começa uma cena ("abertura" ou "final"). `ao_fim` roda quando acaba ou é pulada.
func tocar(qual: String, ao_fim: Callable = Callable()) -> void:
	if ativo:
		pular()
	if not deve_tocar() or main == null or main.player == null:
		if ao_fim.is_valid():
			ao_fim.call()
		return
	tipo = qual
	var historia := qual == "abertura" and CinematicaScript.pronta()
	_tomadas = tomadas("chegada" if historia else qual)
	_ao_fim = ao_fim
	_i = 0
	_t = 0.0
	ativo = true
	visible = true
	_hud_antes = main.hud.visible
	main.hud.visible = false
	main.camera_cena = true
	_mostrar_tomada()
	for n in [_cima, _baixo, _legenda, _dica]:
		n.visible = not historia
	if historia:
		cinematica.tocar()


## A história pintada está na tela? Enquanto estiver, o dia não corre para quem é dono do mundo.
func em_historia() -> bool:
	return ativo and cinematica.ativo


func _historia_acabou() -> void:
	if not ativo:
		return
	for n in [_cima, _baixo, _legenda, _dica]:
		n.visible = true


## As tomadas: [câmera de, câmera até, olha de, olha até, segundos, frase].
func tomadas(qual: String) -> Array:
	var sino: Vector3 = main.bell.global_position
	var pp: Vector3 = main.player.global_position
	var ninho: Vector3 = main.regioes[main.AREAS.size()]["centro"] if main.regioes.size() > main.AREAS.size() else Vector3(150, 0, 0)
	var para_ninho := Vector3(ninho.x, 0, ninho.z).normalized()
	if qual == "final":
		return [
			[sino + Vector3(7.5, 2.2, 8.5), sino + Vector3(6.0, 6.0, 7.0), sino + Vector3(0, 2.2, 0), sino + Vector3(0, 2.8, 0), 4.0, "O Silêncio foi calado."],
			[sino + Vector3(-20, 14, 26), sino + Vector3(-50, 40, 70), sino, sino + para_ninho * 60.0, 5.0, "A névoa recua das chapadas de Vaurel."],
			[pp + Vector3(0, 9, 10), pp + Vector3(0, 5.5, 6.5), pp + Vector3(0, 1.0, 0), pp + Vector3(0, 1.2, 0), 4.5, "O Sino-Brasa toca, e a vila dorme em paz.\nAté a próxima temporada."],
		]
	if qual == "chegada":  # logo depois da cinemática, que já contou a história
		return [
			[para_ninho * 120.0 + Vector3(0, 34, 0), para_ninho * 60.0 + Vector3(0, 22, 0), Vector3.ZERO, Vector3(0, 0, 0), 5.0, "Vaurel. Chapadas sobre um mar de névoa."],
			[pp + Vector3(0, 14, 16), pp + main.CAMERA_OFFSET, pp, pp, 3.0, "Colete, construa e defenda o sino.\nAté o Silêncio cair."],
		]
	return [
		[para_ninho * 120.0 + Vector3(0, 34, 0), para_ninho * 75.0 + Vector3(0, 26, 0), Vector3.ZERO, Vector3(0, 0, 0), 4.5, "Vaurel. Chapadas sobre um mar de névoa."],
		[sino + Vector3(9, 3.5, 9), sino + Vector3(-9, 4.5, 9), sino + Vector3(0, 2.0, 0), sino + Vector3(0, 2.5, 0), 4.0, "No centro da vila, o Sino-Brasa guarda a última chama."],
		[sino + para_ninho * 22.0 + Vector3(0, 9, 0), sino + para_ninho * 34.0 + Vector3(0, 12, 0), ninho, ninho, 4.0, "Toda noite a névoa sobe, e com ela os Enfumados e os colossos."],
		[pp + Vector3(0, 14, 16), pp + main.CAMERA_OFFSET, pp, pp, 3.0, "Colete, construa e defenda o sino.\nAté o Silêncio cair."],
	]


func _mostrar_tomada() -> void:
	_legenda.text = String(_tomadas[_i][5])
	_legenda.modulate.a = 0.0


func _process(delta: float) -> void:
	if not ativo:
		return
	if cinematica.ativo and not cinematica.vila_a_vista():
		return
	var tela := get_viewport().get_visible_rect().size
	var h := tela.y * FAIXA
	_cima.position = Vector2.ZERO
	_cima.size = Vector2(tela.x, h)
	_baixo.position = Vector2(0, tela.y - h)
	_baixo.size = Vector2(tela.x, h)
	_legenda.position = Vector2(tela.x * 0.1, tela.y - h - 110)
	_legenda.size = Vector2(tela.x * 0.8, 100)
	_dica.position = Vector2(tela.x - 190, tela.y - h + 12)
	if not cinematica.ativo:
		_t += delta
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
	if _t >= dur:
		_t = 0.0
		_i += 1
		if _i >= _tomadas.size():
			_terminar()
		else:
			_mostrar_tomada()


func _input(event: InputEvent) -> void:
	if not ativo:
		return
	if cinematica.ativo and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if not event.is_echo():
			cinematica.avancar()
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		pular()


func pular() -> void:
	if ativo:
		_terminar()


func _terminar() -> void:
	ativo = false
	cinematica.terminar()
	visible = false
	main.camera_cena = false
	main.hud.visible = _hud_antes or main.state == "playing"
	if main.player != null:
		main.camera.global_position = main.player.global_position + main.CAMERA_OFFSET
		main.camera.look_at(main.player.global_position)
	var cb := _ao_fim
	_ao_fim = Callable()
	if cb.is_valid():
		cb.call()
