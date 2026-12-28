## Segura uma janela dentro da tela. O "Tamanho do texto e da interface" das Opções amplia tudo e deixa a tela virtual
## menor (a 150%, 1067 x 600), e uma lista ou um texto comprido pede mais do que há. Primeiro a parte que rola fica com a
## altura que sobra; se nem assim couber, a camada inteira encolhe só o que falta, e o título, os botões e o X continuam à
## vista em qualquer tamanho. A conta se refaz sozinha quando a janela do jogo ou o conteúdo mudam.
## Uso: guarde o objeto e chame `ajustar` ao abrir a tela. A HUD, que não é uma janela, usa só `encolher`.
extends RefCounted

## Distância mínima entre a janela e a borda da tela.
const FOLGA := Vector2(12, 8)

var camada: CanvasLayer
var raiz: Control
var janela: Control
## O que rola na janela (null = ela só encolhe) e a menor altura com que isso ainda serve para alguma coisa.
var rolagem: ScrollContainer
var minima := 150.0
## Quanto da altura da tela o que rola pode ocupar, e a altura que ele ocupa mesmo com pouca coisa dentro.
var parte := 1.0
var piso := 0.0
## Quadro ao lado do que rola, na mesma linha, e as alturas que ele aceita (x = menor, y = maior).
var ao_lado: Control
var altura_ao_lado := Vector2(240, 410)
## Faixa do alto da tela que já tem dono (a barra de abas do lobby).
var topo := 0.0


func _init(_camada: CanvasLayer, _raiz: Control, _janela: Control, _rolagem: ScrollContainer = null) -> void:
	camada = _camada
	raiz = _raiz
	janela = _janela
	rolagem = _rolagem
	raiz.get_viewport().size_changed.connect(ajustar)
	janela.minimum_size_changed.connect(ajustar)


func ajustar() -> void:
	if not janela.visible or not raiz.is_inside_tree():
		return
	var tela := raiz.get_viewport_rect().size - Vector2(0, topo)
	var cabe := tela - FOLGA * 2.0
	var pede := janela.get_combined_minimum_size()
	var f := quanto(Vector2(pede.x, 1.0), cabe)
	if rolagem != null:
		var linha: Control = rolagem.get_parent() if ao_lado != null else rolagem
		var fora := pede.y - linha.get_combined_minimum_size().y
		var lista := maxf((rolagem.get_child(0) as Control).get_combined_minimum_size().y, piso)
		var sobra := cabe.y / f - fora
		rolagem.custom_minimum_size.y = clampf(sobra, minf(lista, minima), minf(lista, tela.y / f * parte))
		if ao_lado != null:
			ao_lado.custom_minimum_size.y = clampf(sobra, altura_ao_lado.x, altura_ao_lado.y)
		pede.y = fora + linha.get_combined_minimum_size().y
	f = quanto(pede, cabe)
	encolher(camada, raiz, f)
	if topo > 0.0:
		(janela.get_parent() as Control).offset_top = topo / f


## Quanto algo que pede `pede` px encolhe para caber em `cabe` (1 = cabe inteiro; nunca cresce).
static func quanto(pede: Vector2, cabe: Vector2) -> float:
	return minf(1.0, minf(cabe.x / maxf(pede.x, 1.0), cabe.y / maxf(pede.y, 1.0)))


## Põe a camada na escala `f`, com a raiz do tamanho que enche a tela.
static func encolher(_camada: CanvasLayer, _raiz: Control, f: float) -> void:
	_camada.scale = Vector2(f, f)
	_raiz.size = _raiz.get_viewport_rect().size / f
