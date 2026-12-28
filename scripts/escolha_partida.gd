## Telinha por cima da aba Lobby: escolher o tipo de partida (três cartões pintados) ou o que levar na Bagagem.
## Também guarda os textos curtos de cada tipo, que o cartão do lobby e o botão JOGAR usam.
extends Control

const Tema = preload("res://scripts/tema.gd")
const Pecas = preload("res://scripts/pecas_lobby.gd")
const Movimento = preload("res://scripts/movimento.gd")
const DesafioScript = preload("res://scripts/desafio.gd")

const TIPOS := {
	"continuar": {"nome": "Continuar", "arte": "07_silencio_fundo", "desc": "Volta à temporada salva de onde ela parou, com o mesmo mapa, a mesma classe e o mesmo nível."},
	"nova": {"nome": "Temporada nova", "arte": "08_viajante_fundo", "desc": "Um mapa sorteado na hora, a vila no começo e a classe no nível 1. Aguente 20 noites e derrube o Silêncio."},
	"desafio": {"nome": "Desafio da Semana", "arte": "02_rachadura_fundo", "desc": "O mesmo mapa e as mesmas regras para todo mundo nesta semana, valendo pontos. Não salva no meio."},
}
const CARTAO := Vector2(372, 470)

var cena
## "tipo" ou "bagagem".
var pagina := "tipo"
var _titulo: Label
var _corpo: HFlowContainer
var _rodape: HBoxContainer


## A pintura cobrindo o cartão, mais escura embaixo, onde ficam as letras.
static func pintura(arte: String, escuro: float) -> Control:
	var c := Control.new()
	c.clip_contents = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	var t := TextureRect.new()
	t.texture = load("res://assets/cinematica/%s.webp" % arte)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(t)
	var g := Gradient.new()
	g.set_color(0, Color(0.03, 0.02, 0.03, escuro * 0.15))
	g.set_color(1, Color(0.03, 0.02, 0.03, minf(1.0, escuro * 1.4)))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	var s := TextureRect.new()
	s.texture = gt
	s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	s.stretch_mode = TextureRect.STRETCH_SCALE
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(s)
	return c


## Linha curta do cartão: "Dia 7", "Semana 52"...
static func resumo(e: Dictionary) -> String:
	match String(e.get("tipo", "nova")):
		"continuar":
			return TranslationServer.translate("Dia %d") % int(e.get("dia", 1))
		"desafio":
			return semana_curta(String(e.get("semana", "")))
	return "20 noites até o Silêncio"


## "2026-S52" → "Semana 52".
static func semana_curta(sem: String) -> String:
	return TranslationServer.translate("Semana %d") % int(sem.get_slice("-S", 1))


static func resumo_do_botao(e: Dictionary, oficio: String) -> String:
	if String(e.get("tipo", "nova")) == "continuar":
		return TranslationServer.translate("volta ao Dia %d") % int(e.get("dia", 1))
	return TranslationServer.translate("%s no nível 1") % TranslationServer.translate(Game.OFICIOS[oficio]["nome"])


static func regras(semana: String) -> Array:
	if semana == "":
		return []
	return Array(TranslationServer.translate(DesafioScript.texto_regras(DesafioScript.regras_de(semana))).split("\n"))


## Ícone de um item da Bagagem.
static func icone_item(id: String) -> String:
	var it: Dictionary = Game.ITENS_INICIAIS.get(id, {})
	if it.has("arma"):
		return "arma_" + String(it["arma"])
	if it.has("armadura"):
		return "armadura_" + String(it["armadura"])
	if it.has("muralha"):
		return "escudo"
	return String(Dictionary(it.get("estoque", {"madeira": 1})).keys()[0])


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.035, 0.86)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: visible = false)
	add_child(fundo)
	var meio := CenterContainer.new()
	meio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	meio.offset_top = 74.0
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(meio)
	var v := Pecas.coluna(16)
	meio.add_child(v)
	_titulo = Pecas.texto("", 34, Tema.BRASA_CLARA, true, 700)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_titulo)
	_corpo = HFlowContainer.new()
	_corpo.alignment = FlowContainer.ALIGNMENT_CENTER
	_corpo.add_theme_constant_override("h_separation", 18)
	_corpo.add_theme_constant_override("v_separation", 12)
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_corpo)
	_rodape = Pecas.linha(12)
	_rodape.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_rodape)
	visibility_changed.connect(_isolar)


## Aberta, as setas e o controle não escapam para os botões que ficaram atrás.
func _isolar() -> void:
	for c in get_parent().get_children():
		if c != self and c is Control:
			c.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if visible else Control.FOCUS_BEHAVIOR_INHERITED


func mostrar() -> void:
	if not cena.mando():
		visible = false
		return
	var abrindo := not visible
	visible = true
	Pecas.esvaziar(_corpo)
	Pecas.esvaziar(_rodape)
	if pagina == "tipo":
		_mostrar_tipos()
	else:
		_mostrar_bagagem()
	_rodape.add_child(Pecas.botao("Pronto", func(): visible = false, Vector2(220, 48), 20))
	if abrindo:
		Movimento.clarear(self)


func _mostrar_tipos() -> void:
	_titulo.text = "Escolha a partida"
	_corpo.custom_minimum_size.x = CARTAO.x * TIPOS.size() + 18.0 * (TIPOS.size() - 1)
	for t in TIPOS:
		var pode: bool = cena.tipos().has(t)
		var atual: bool = cena.tipo == t
		var b := Pecas.botao_chato(CARTAO, _escolher.bind(t), atual)
		b.disabled = not pode
		var p := pintura(TIPOS[t]["arte"], 0.66)
		p.modulate = Color.WHITE if pode else Color(0.4, 0.38, 0.42)
		b.add_child(p)
		var v := Pecas.coluna(6)
		v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		v.grow_vertical = Control.GROW_DIRECTION_BEGIN
		v.offset_left = 20.0
		v.offset_right = -20.0
		v.offset_bottom = -18.0
		b.add_child(v)
		v.add_child(Pecas.texto(TIPOS[t]["nome"], 28, Color.WHITE if pode else Tema.TEXTO_APAGADO, true, 700))
		v.add_child(Pecas.paragrafo(TIPOS[t]["desc"], 17, Tema.TEXTO if pode else Tema.TEXTO_APAGADO))
		match t:
			"continuar":
				if pode:
					v.add_child(Pecas.paragrafo(_da_salva(), 17, Tema.BRASA_CLARA))
				else:
					v.add_child(Pecas.texto("Nenhuma temporada salva", 17, Tema.BRASA))
			"desafio":
				v.add_child(Pecas.paragrafo("\n".join(PackedStringArray(regras(DesafioScript.semana_atual()))), 16, Tema.BRASA_CLARA))
				var placar := DesafioScript.placar(DesafioScript.semana_atual())
				if not placar.is_empty():
					v.add_child(Pecas.texto(tr("Seu melhor: %d pontos") % int(placar[0]["pontos"]), 17, Pecas.DOURADO))
			"nova":
				if not cena.salva.is_empty():
					v.add_child(Pecas.paragrafo("A temporada salva é apagada quando esta começa.", 16, Tema.BRASA_CLARA))
		_corpo.add_child(b)
		if atual:
			b.grab_focus.call_deferred()


func _da_salva() -> String:
	var s: Dictionary = cena.salva
	return tr("Dia %d  ·  %s  ·  %s") % [int(s.get("dia", 1)), tr(Game.OFICIOS.get(s.get("oficio", ""), {"nome": "?"})["nome"]), tr(Game.DIFICULDADES.get(s.get("dificuldade", ""), Game.DIFICULDADES[Game.DIFICULDADE_PADRAO])["nome"])]


func _escolher(t: String) -> void:
	visible = false
	cena.escolher_tipo(t)


func _mostrar_bagagem() -> void:
	_titulo.text = tr("Bagagem: leve até %d") % cena.itens_permitidos()
	_corpo.custom_minimum_size.x = 226.0 * 5 + 18.0 * 4
	for id in Game.ITENS_INICIAIS:
		var it: Dictionary = Game.ITENS_INICIAIS[id]
		var livre: bool = cena.item_liberado(id)
		var b := Pecas.botao_chato(Vector2(226, 178), cena.trocar_item.bind(id), cena.itens.has(id))
		b.disabled = not livre
		var v := Pecas.coluna(4)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		var ic := Pecas.imagem(Tema.icone(icone_item(id)), Vector2(62, 62), not livre)
		v.add_child(ic)
		var nome := Pecas.texto(it["nome"], 18, Tema.TEXTO if livre else Tema.TEXTO_APAGADO, true, 600)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(nome)
		var d := Pecas.paragrafo(it["desc"] if livre else tr("Abre no renome %d") % int(it["renome"]), 16, Tema.TEXTO_SUAVE if livre else Tema.BRASA)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(d)
		_corpo.add_child(b)
