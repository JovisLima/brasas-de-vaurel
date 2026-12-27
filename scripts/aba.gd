## Uma página do lobby (tela_lobby.gd): o que as aba_*.gd têm em comum. Cobre a tela abaixo da barra de abas e deixa
## passar o mouse onde não tem painel, para o personagem poder ser girado.
extends Control

const Tema = preload("res://scripts/tema.gd")
const Pecas = preload("res://scripts/pecas_lobby.gd")
const Movimento = preload("res://scripts/movimento.gd")
const Classes = preload("res://scripts/classes.gd")

## Folga até as bordas da tela e entre os painéis (px).
const MARGEM := 28.0
const TOPO := 96.0

var tela
## cena_lobby.gd
var cena


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	montar()


## Cria os painéis, uma vez só.
func montar() -> void:
	pass


## A página ficou à vista.
func abrir() -> void:
	atualizar()


## A página saiu da vista.
func fechar() -> void:
	pass


## A sala, a conta ou a partida escolhida mudou.
func atualizar() -> void:
	pass


## Tecla que nenhum botão usou. Devolve true se serviu para alguma coisa aqui.
func tecla(_evento: InputEvent) -> bool:
	return false


## Painel preso num canto da tela: `x` e `y` são 0 (esquerda, em cima) ou 1 (direita, embaixo) e ele cresce para
## dentro. Devolve [painel, coluna de dentro].
func canto(x: float, y: float, largura: float, sep: int = 8, margem: Vector2 = Vector2(18, 14)) -> Array:
	var r := Pecas.painel(margem, sep)
	var p: PanelContainer = r[0]
	prender(p, x, y, largura)
	add_child(p)
	return r


func prender(c: Control, x: float, y: float, largura: float) -> void:
	c.anchor_left = x
	c.anchor_right = x
	c.anchor_top = y
	c.anchor_bottom = y
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if x > 0.5 else Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if y > 0.5 else Control.GROW_DIRECTION_END
	c.offset_left = -MARGEM - largura if x > 0.5 else MARGEM
	c.offset_right = -MARGEM if x > 0.5 else MARGEM + largura
	c.offset_top = -MARGEM if y > 0.5 else TOPO
	c.offset_bottom = -MARGEM if y > 0.5 else TOPO
	c.custom_minimum_size.x = largura


## Encolhe o painel `p` (preso em cima) só o quanto faltar para ele acabar antes de `embaixo`, ou da borda da tela: com
## o texto grande das Opções sobra menos espaço. Refaz a conta sempre que um deles muda de tamanho.
func caber(p: Control, embaixo: Control = null) -> void:
	var ajustar := func() -> void:
		var chao := embaixo.position.y - 10.0 if embaixo != null else size.y - MARGEM
		p.pivot_offset.x = p.size.x if p.anchor_left > 0.5 else 0.0
		p.scale = Vector2.ONE * clampf((chao - p.position.y) / maxf(p.size.y, 1.0), 0.5, 1.0)
	p.resized.connect(ajustar)
	(embaixo if embaixo != null else self).item_rect_changed.connect(ajustar)
