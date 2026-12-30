## O quadro que abre ao lado de um ícone do HUD: nome, o que faz e até quando vale. Usado pela faixa de efeitos
## (faixa_efeitos.gd) e pelas janelas de melhorias e eventos (janela_icones.gd).
extends PanelContainer

const Tema = preload("res://scripts/tema.gd")

## Segundos que os detalhes ficam na tela quando pedidos pelo controle.
const CONTROLE_S := 4.0

var titulo: Label
var texto: Label
var tempo: Label
## Última linha: o que fazer com o ícone.
var dica: Label


func _init() -> void:
	add_theme_stylebox_override("panel", Tema.caixa(Color(0.07, 0.06, 0.07, 0.95), Tema.BORDA, 2, 8, Vector2(14, 10)))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	titulo = _rotulo(v, 19, Tema.TEXTO)
	texto = _rotulo(v, 16, Tema.TEXTO)
	texto.custom_minimum_size = Vector2(290, 0)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tempo = _rotulo(v, 15, Tema.TEXTO_SUAVE)
	dica = _rotulo(v, 15, Tema.BRASA_CLARA)


func _rotulo(pai: Control, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func escrever(nome: String, cor: Color, desc: String, quando: String, clique := "") -> void:
	titulo.text = nome
	titulo.add_theme_color_override("font_color", cor)
	var t := tr(Game.com_teclas(desc))
	texto.text = t.substr(0, 1).to_upper() + t.substr(1)
	tempo.text = Game.com_teclas(quando)
	tempo.visible = tempo.text != ""
	dica.text = Game.com_teclas(clique)
	dica.visible = dica.text != ""
	reset_size()


static func relogio(s: float) -> String:
	var n := int(ceil(s))
	return "%d s" % n if n < 60 else "%d:%02d" % [n / 60, n % 60]
