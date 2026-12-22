## Movimento e som dos menus. As funções estáticas fazem telas e cartões entrarem e saírem com suavidade;
## o nó (um só, filho do main) dá som e um lampejo de brasa a todo botão do jogo, sem mudar cada tela.
## Sem tela (testes), nada anima: abrir e fechar valem na hora.
extends Node

const ENTRAR_S := 0.2
const SAIR_S := 0.13

var _ultimo_passar := 0


static func ligado() -> bool:
	return DisplayServer.get_name() != "headless"


static func parar(c: CanvasItem) -> void:
	if not c.has_meta("mov_tween"):
		return
	var antigo = c.get_meta("mov_tween")
	if antigo is Tween and antigo.is_valid():
		antigo.kill()


## Tween preso ao nó, que anda mesmo com o jogo pausado ou em câmera lenta.
static func tween(c: CanvasItem) -> Tween:
	parar(c)
	var t := c.create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	t.set_ignore_time_scale(true)
	c.set_meta("mov_tween", t)
	return t


## Aparece crescendo um pouco (`de` = escala inicial) enquanto clareia.
static func entrar(c: Control, de: float = 0.965, tempo: float = ENTRAR_S) -> void:
	if not ligado() or not c.is_inside_tree():
		return
	c.pivot_offset = c.size / 2.0
	c.modulate.a = 0.0
	c.scale = Vector2.ONE * de
	var t := tween(c).set_parallel()
	t.tween_property(c, "modulate:a", 1.0, tempo).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(c, "scale", Vector2.ONE, tempo).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Só clareia (para fundos, e para trocar o conteúdo de uma tela que já estava aberta).
static func clarear(c: CanvasItem, de: float = 0.0, tempo: float = ENTRAR_S) -> void:
	if not ligado() or not c.is_inside_tree():
		return
	c.modulate.a = de
	tween(c).tween_property(c, "modulate:a", 1.0, tempo)


## Apaga e chama `fim`. Sem animação, chama na hora.
static func sair(c: CanvasItem, fim: Callable, tempo: float = SAIR_S) -> void:
	if not ligado() or not c.is_inside_tree():
		fim.call()
		return
	var t := tween(c)
	t.tween_property(c, "modulate:a", 0.0, tempo)
	t.tween_callback(fim)


## Volta ao normal no meio de uma animação.
static func firmar(c: CanvasItem) -> void:
	parar(c)
	c.modulate.a = 1.0
	if c is Control:
		c.scale = Vector2.ONE


# ---------------------------------------------------------------- botões

## Liga os botões que já existem e os que vierem. Chame com o mundo já montado.
func ligar() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_varrer(get_tree().root)
	get_tree().node_added.connect(_novo)


func _varrer(no: Node) -> void:
	_novo(no)
	for c in no.get_children():
		_varrer(c)


func _novo(no: Node) -> void:
	if not (no is BaseButton) or no.has_meta("mov_som"):
		return
	no.set_meta("mov_som", true)
	var b := no as BaseButton
	b.mouse_entered.connect(_passou.bind(b))
	b.focus_entered.connect(_focou.bind(b))
	b.pressed.connect(_apertou)


func _passou(b: BaseButton) -> void:
	if b.disabled:
		return
	var agora := Time.get_ticks_msec()
	if agora - _ultimo_passar > 45:
		_ultimo_passar = agora
		Fx.play("passar", -17.0, 0.04)
	if b is Button and ligado():
		b.self_modulate = Color(1.3, 1.2, 1.1)
		tween(b).tween_property(b, "self_modulate", Color.WHITE, 0.25)


## O foco também muda sozinho quando uma tela abre: só conta quando foi o jogador que andou.
func _focou(b: BaseButton) -> void:
	for a in ["ui_up", "ui_down", "ui_left", "ui_right", "ui_focus_next", "ui_focus_prev"]:
		if Input.is_action_pressed(a):
			_passou(b)
			return


## Várias telas já tocam o próprio clique; no fim do quadro, toca só se ninguém tocou.
func _apertou() -> void:
	_clique_se_mudo.call_deferred(Engine.get_process_frames())


func _clique_se_mudo(quadro: int) -> void:
	if Fx.quadro_do_clique != quadro:
		Fx.play("clique", -10.0, 0.05)
