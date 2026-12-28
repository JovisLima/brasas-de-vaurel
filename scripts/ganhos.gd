## Destaque ao ganhar um item: um cartão entra pela direita com o ícone, o nome e a cor da raridade.
## Fica por cima das telas de conversa (comprar no Ivo mostra o cartão na hora). `observar` recebe o que o
## jogador tem agora e mostra só o que ele nunca teve nesta partida; vale igual no anfitrião e no convidado.
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")
const Movimento = preload("res://scripts/movimento.gd")
const Equipamento = preload("res://scripts/equipamento.gd")

const LARGURA := 330.0
const FICA_S := 3.2
const MAXIMO := 3
## Altura que os três cartões ocupam.
const ALTURA := 290.0
## Tempo de partida antes de valer: o que já veio do salvamento não é novidade.
const CARENCIA_S := 1.5
## Materiais que merecem cartão na primeira vez (os comuns só pulsam no estoque).
const MATERIAIS := ["escama", "fio", "cinza", "gelo", "ambar", "cristal_eco", "ferro", "obsidiana", "enxofre", "cristal_sal", "pele_neve", "seiva_lodo"]

var main
var raiz: Control
var coluna: VBoxContainer
var _vistos := {}
var _valendo := 0.0
var _fila: Array = []


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = Tema.criar()
	add_child(raiz)
	coluna = VBoxContainer.new()
	coluna.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	coluna.offset_left = -LARGURA - 18.0
	coluna.offset_right = -18.0
	coluna.offset_top = -190.0
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_theme_constant_override("separation", 8)
	raiz.add_child(coluna)


## Esquece tudo (partida nova ou carregada): o que o jogador tiver agora passa a ser o normal.
## `estoque`: o que já está no Baú da Vila também não conta como novidade ao ir para a mochila.
func zerar(estoque: Dictionary) -> void:
	_vistos.clear()
	for k in estoque:
		if int(estoque[k]) > 0:
			_vistos["material:" + String(k)] = true
	_fila.clear()
	_valendo = 0.0
	for c in coluna.get_children():
		c.queue_free()


## itens: chave única -> {"tipo", "nome", "icone", "raridade"}.
func observar(itens: Dictionary, delta: float) -> void:
	_valendo += delta
	for k in itens:
		if _vistos.has(k):
			continue
		_vistos[k] = true
		if _valendo > CARENCIA_S:
			mostrar(itens[k])


func mostrar(item: Dictionary) -> void:
	_fila.append(item)
	_proximo()


func _process(_delta: float) -> void:
	if main != null:
		main.observar_ganhos()


func _proximo() -> void:
	if _fila.is_empty() or coluna.get_child_count() >= MAXIMO:
		return
	var item: Dictionary = _fila.pop_front()
	var rar := String(item.get("raridade", "comum"))
	var cor: Color = Tema.BRASA_CLARA if rar == "comum" else Equipamento.COR_RARIDADE[rar]
	# a coluna cuida da posição; o cartão desliza dentro dela
	var vaga := Control.new()
	vaga.custom_minimum_size = Vector2(LARGURA, 84)
	vaga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(vaga)
	var cartao := PanelContainer.new()
	cartao.size = Vector2(LARGURA, 84)
	cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caixa := Tema.caixa(Color(0.09, 0.075, 0.085, 0.95), cor, 2, 10, Vector2(12, 8))
	caixa.shadow_color = Color(cor, 0.35)
	caixa.shadow_size = 12
	cartao.add_theme_stylebox_override("panel", caixa)
	vaga.add_child(cartao)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cartao.add_child(h)
	var ic := TextureRect.new()
	ic.texture = Tema.icone(String(item.get("icone", "")))
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.custom_minimum_size = Vector2(60, 60)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(ic)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	var tipo := Label.new()
	tipo.text = String(item.get("tipo", ""))
	tipo.add_theme_font_size_override("font_size", 14)
	tipo.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	v.add_child(tipo)
	var nome := Label.new()
	nome.text = String(item.get("nome", ""))
	nome.add_theme_font_override("font", Tema.fonte(true, 700))
	nome.add_theme_font_size_override("font_size", 17)
	nome.add_theme_color_override("font_color", cor)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(nome)
	Fx.play("ganhou", -7.0, 0.0, 1.0 if rar == "comum" else (1.12 if rar == "raro" else 1.26))
	if not Movimento.ligado():
		get_tree().create_timer(FICA_S).timeout.connect(_tirar.bind(vaga))
		return
	cartao.position.x = LARGURA + 40.0
	cartao.modulate = Color(1.7, 1.5, 1.3, 0.0)
	ic.pivot_offset = Vector2(30, 30)
	ic.scale = Vector2.ONE * 1.5
	var t := Movimento.tween(cartao)
	t.tween_property(cartao, "position:x", 0.0, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_property(cartao, "modulate:a", 1.0, 0.15)
	t.parallel().tween_property(ic, "scale", Vector2.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(cartao, "modulate", Color.WHITE, 0.45)
	t.tween_interval(FICA_S)
	t.tween_property(cartao, "position:x", LARGURA + 40.0, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(cartao, "modulate:a", 0.0, 0.25)
	t.tween_callback(_tirar.bind(vaga))


func _tirar(vaga) -> void:
	if is_instance_valid(vaga):
		coluna.remove_child(vaga)
		vaga.queue_free()
	_proximo()
