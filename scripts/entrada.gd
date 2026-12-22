## Vibração do controle e cursor próprio do mouse. Fica dentro do autoload Fx (Fx.entrada).
## A vibração acompanha o tremor de câmera (Fx.shake) e só acontece para quem jogou por último no controle;
## a opção "Vibração do controle" desliga.
extends Node

## Abaixo disto o eixo do analógico é folga, não é o jogador.
const FOLGA_EIXO := 0.4

var no_controle := false
var _pad := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	var tam := 48 if DisplayServer.screen_get_size().y >= 1300 else 32
	for par in [["normal", Input.CURSOR_ARROW], ["mao", Input.CURSOR_POINTING_HAND], ["mao", Input.CURSOR_DRAG]]:
		var arq := "res://assets/interface/cursor_%s_%d.png" % [par[0], tam]
		if ResourceLoader.exists(arq):
			Input.set_custom_mouse_cursor(load(arq), par[1], Vector2.ONE * roundf(tam / 20.0))
	# todo botão da interface acende o cursor, sem precisar marcar um por um
	get_tree().node_added.connect(_no_novo)


func _no_novo(n: Node) -> void:
	if n is BaseButton and n.mouse_default_cursor_shape == Control.CURSOR_ARROW:
		n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > FOLGA_EIXO):
		no_controle = true
		_pad = event.device
	elif event is InputEventKey or event is InputEventMouseButton:
		no_controle = false


## `forca` na mesma escala do tremor de câmera: 0.2 leve, 0.5 forte, 1.0 máximo.
func vibrar(forca: float) -> void:
	if not no_controle or get_tree().paused or not bool(Game.settings.get("vibracao", true)):
		return
	var f := clampf(forca, 0.0, 1.0)
	# motor fraco (agudo) em tudo; o forte (grave) entra nas pancadas de verdade
	Input.start_joy_vibration(_pad, clampf(0.25 + f * 0.6, 0.0, 1.0), clampf((f - 0.15) * 1.2, 0.0, 1.0), 0.1 + f * 0.3)


## Uma amostra ao ligar a opção (com o menu aberto o jogo está pausado).
func amostra() -> void:
	if no_controle:
		Input.start_joy_vibration(_pad, 0.5, 0.4, 0.25)
