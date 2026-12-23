## Faixa de ícones do que influencia o personagem (buffs e debuffs), logo acima do cartão do jogador.
## Moldura verde com seta para cima = ajuda; vermelha com seta para baixo = mal. A sombra que gira e o número são
## o tempo que falta. Com o mouse em cima (ou R3 no controle, um de cada vez) aparecem os detalhes.
## Os dados vêm de scripts/efeitos_ativos.gd. O mouse é só lido: o clique continua valendo como ataque.
extends Control

const Tema = preload("res://scripts/tema.gd")

const LADO := 44.0
const VAO := 6.0
const POR_LINHA := 14
## Segundos que os detalhes ficam na tela quando pedidos pelo controle.
const DETALHE_S := 4.0
## Nos últimos segundos o ícone pisca.
const PISCA_S := 3.0
const BOM := Color(0.42, 0.78, 0.36)
const MAU := Color(0.92, 0.26, 0.2)

var efeitos: Array = []
## Maior tempo visto de cada efeito desde que apareceu (para a sombra que gira).
var _cheio := {}
## Quando cada efeito apareceu (ms), para o brilho de entrada.
var _nasceu := {}
var _escolhido := ""
var _escolhido_left := 0.0
var caixa: PanelContainer
var titulo: Label
var texto: Label
var tempo: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	caixa = PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", Tema.caixa(Color(0.07, 0.06, 0.07, 0.95), Tema.BORDA, 2, 8, Vector2(14, 10)))
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.z_index = 10
	caixa.visible = false
	add_child(caixa)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.add_child(v)
	titulo = _rotulo(v, 19, Tema.TEXTO)
	texto = _rotulo(v, 16, Tema.TEXTO)
	texto.custom_minimum_size = Vector2(290, 0)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	tempo = _rotulo(v, 15, Tema.TEXTO_SUAVE)


func _rotulo(pai: Control, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func atualizar(novos: Array) -> void:
	var agora := Time.get_ticks_msec()
	var vistos := {}
	for e in novos:
		var id: String = e["id"]
		vistos[id] = true
		if not _nasceu.has(id):
			_nasceu[id] = agora
			_cheio[id] = 0.0
		_cheio[id] = maxf(_cheio[id], float(e["resta"]))
	for id in _nasceu.keys():
		if not vistos.has(id):
			_nasceu.erase(id)
			_cheio.erase(id)
	efeitos = novos
	queue_redraw()


func linhas() -> int:
	return ceili(float(efeitos.size()) / POR_LINHA)


## Altura que a faixa ocupa: uma linha fica sempre reservada, para os avisos de cima não pularem.
func altura() -> float:
	return maxi(1, linhas()) * (LADO + VAO)


## Lugar do ícone `i`: da esquerda para a direita, com a primeira linha embaixo.
func lugar(i: int) -> Rect2:
	return Rect2(Vector2((i % POR_LINHA) * (LADO + VAO), size.y - LADO - (i / POR_LINHA) * (LADO + VAO)), Vector2(LADO, LADO))


func em(ponto: Vector2) -> int:
	for i in efeitos.size():
		if lugar(i).grow(VAO / 2.0).has_point(ponto):
			return i
	return -1


## Controle (R3): mostra os detalhes do próximo efeito.
func proximo() -> void:
	if efeitos.is_empty():
		return
	_escolhido = String(efeitos[(_indice(_escolhido) + 1) % efeitos.size()]["id"])
	_escolhido_left = DETALHE_S


func _indice(id: String) -> int:
	for i in efeitos.size():
		if efeitos[i]["id"] == id:
			return i
	return -1


func _process(delta: float) -> void:
	_escolhido_left -= delta
	if _escolhido_left <= 0.0 or not Game.usando_controle:
		_escolhido = ""
	var i := -1
	if is_visible_in_tree() and not get_tree().paused:
		i = _indice(_escolhido) if _escolhido != "" else (-1 if Game.usando_controle else em(get_local_mouse_position()))
	mostrar(i)


## Abre os detalhes do efeito `i` em cima do ícone (-1 esconde).
func mostrar(i: int) -> void:
	caixa.visible = i >= 0
	if i < 0:
		return
	var e: Dictionary = efeitos[i]
	titulo.text = e["nome"]
	titulo.add_theme_color_override("font_color", (BOM if e["bom"] else MAU).lightened(0.35))
	var t := tr(String(e["desc"]))
	texto.text = t.substr(0, 1).to_upper() + t.substr(1)
	tempo.text = "Acaba em %s" % _relogio(float(e["resta"])) if _conta(e) else String(e["quando"])
	tempo.visible = tempo.text != ""
	caixa.reset_size()
	var r := lugar(i)
	caixa.position = Vector2(clampf(r.get_center().x - caixa.size.x / 2.0, 0.0, maxf(0.0, size.x - caixa.size.x)), r.position.y - caixa.size.y - 8.0)


## Tem contagem para mostrar? Os que se renovam a cada instante (lama, fonte) não têm.
func _conta(e: Dictionary) -> bool:
	return float(e["resta"]) > 0.0 and float(_cheio.get(e["id"], 0.0)) >= 1.0


static func _relogio(s: float) -> String:
	var n := int(ceil(s))
	return "%d s" % n if n < 60 else "%d:%02d" % [n / 60, n % 60]


func _draw() -> void:
	var agora := Time.get_ticks_msec()
	for i in efeitos.size():
		var e: Dictionary = efeitos[i]
		var r := lugar(i)
		var cor: Color = BOM if e["bom"] else MAU
		var conta := _conta(e)
		var resta := float(e["resta"])
		var forca := 1.0
		if conta and resta < PISCA_S and float(_cheio[e["id"]]) > PISCA_S * 1.5:
			forca = 0.78 + 0.22 * sin(agora / 110.0)
		draw_rect(Rect2(r.position + Vector2(0, 2), r.size), Color(0, 0, 0, 0.35))
		draw_rect(r, Color(cor.darkened(0.8), 0.95 * forca))
		var ic := Tema.tex(String(e["icone"]))
		if ic != null:
			draw_texture_rect(ic, r.grow(-2.0), false, Color(1, 1, 1, forca))
		if conta:
			_sombra(r.grow(-2.0), 1.0 - resta / float(_cheio[e["id"]]))
		draw_rect(r.grow(-1.0), Color(cor, forca), false, 2.0)
		# entrada: um aro claro que se abre
		var idade := (agora - int(_nasceu.get(e["id"], 0))) / 500.0
		if idade < 1.0:
			draw_rect(r.grow(8.0 * idade), Color(cor.lightened(0.4), 1.0 - idade), false, 2.0)
		_seta(r, e["bom"], cor)
		var txt := String(e["canto"])
		if txt != "":
			_numero(txt, r, conta)
		if conta:
			_numero(("%d" % int(ceil(resta))) if resta < 60.0 else "%dm" % int(ceil(resta / 60.0)), r, false)


## Setinha no canto: a ajuda e o mal não dependem só da cor.
func _seta(r: Rect2, bom: bool, cor: Color) -> void:
	var c := r.position + Vector2(7, 7)
	var s := -1.0 if bom else 1.0
	draw_circle(c, 6.5, Color(0.06, 0.05, 0.06, 0.9))
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, 4 * s), c + Vector2(-4, -3 * s), c + Vector2(4, -3 * s)]), cor.lightened(0.25))


## O que já passou escurece no sentido do relógio.
func _sombra(r: Rect2, gasto: float) -> void:
	gasto = clampf(gasto, 0.0, 1.0)
	if gasto < 0.01:
		return
	var c := r.get_center()
	var m := r.size.x / 2.0
	var pts := PackedVector2Array([c])
	var passos := maxi(2, ceili(gasto * 32.0))
	for k in passos + 1:
		var a := -PI / 2.0 + TAU * gasto * k / passos
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * (m / maxf(absf(d.x), absf(d.y))))
	for k in range(1, pts.size() - 1):
		draw_colored_polygon(PackedVector2Array([c, pts[k], pts[k + 1]]), Color(0.02, 0.02, 0.04, 0.55))


## Número do tempo (embaixo, à direita) ou texto curto (no mesmo lugar, ou em cima se o tempo já está lá).
func _numero(txt: String, r: Rect2, no_alto: bool) -> void:
	var fonte := get_theme_default_font()
	var tam := 13 if no_alto else 15
	var w := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var pos := Vector2(r.end.x - w - 2.0, r.position.y + 12.0 if no_alto else r.end.y - 3.0)
	draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.9))
	draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1.0, 0.96, 0.88))
