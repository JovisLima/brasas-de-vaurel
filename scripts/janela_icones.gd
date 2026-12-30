## Janelinha do HUD com uma fileira de ícones: a de melhorias (embaixo do objetivo, melhorias_prontas.gd) e a de eventos
## (embaixo do relógio, eventos_ativos.gd). Sem nada para mostrar, ela some. Com o mouse em cima de um ícone aparecem os
## detalhes; no controle, `acao` passa de um para o outro. O clique num ícone de melhoria leva a câmera até o lugar
## (espiada.gd); fora deles, continua valendo como ataque.
## Cada item: id, nome, desc, icone (textura do tema), cor, canto (texto curto no ícone), quando (última linha) e, nas melhorias,
## onde (os lugares que o clique mostra).
extends PanelContainer

const Tema = preload("res://scripts/tema.gd")
const Movimento = preload("res://scripts/movimento.gd")
const Detalhe = preload("res://scripts/detalhe_hud.gd")

const LADO := 40.0
const VAO := 6.0
const POR_LINHA := 8
## Quanto dura o brilho de um ícone que acabou de entrar (ms).
const ENTRADA_MS := 900.0

## Título da janela e a ação do controle que mostra os detalhes.
var nome := ""
var acao := ""
## Encostada na direita da tela: os ícones começam pela direita.
var na_direita := false
var itens: Array = []
## Há o que mostrar, mas não é a hora (tela_limpa.gd).
var guardada := false
var caixa: Detalhe
var dica: Label
var _grade: Control
var _nasceu := {}
var _escolhido := ""
var _escolhido_left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	var alto := HBoxContainer.new()
	alto.add_theme_constant_override("separation", 8)
	alto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	alto.alignment = BoxContainer.ALIGNMENT_END if na_direita else BoxContainer.ALIGNMENT_BEGIN
	v.add_child(alto)
	_rotulo(alto, Tema.BRASA_CLARA).text = nome
	dica = _rotulo(alto, Tema.TEXTO_SUAVE)
	_grade = Control.new()
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_grade.draw.connect(_desenhar)
	v.add_child(_grade)


func _rotulo(pai: Control, cor: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func atualizar(novos: Array) -> void:
	if novos == itens:
		return
	var agora := Time.get_ticks_msec()
	var vistos := {}
	for e in novos:
		vistos[e["id"]] = true
		if not _nasceu.has(e["id"]):
			_nasceu[e["id"]] = agora
	for id in _nasceu.keys():
		if not vistos.has(id):
			_nasceu.erase(id)
	itens = novos
	visible = not itens.is_empty() and not guardada
	var colunas := mini(itens.size(), POR_LINHA)
	var linhas := ceili(float(itens.size()) / POR_LINHA)
	_grade.custom_minimum_size = Vector2(colunas * (LADO + VAO) - VAO, linhas * (LADO + VAO) - VAO).max(Vector2.ZERO)
	if na_direita:
		# de tamanho zero, a janela cresce para a esquerda a partir da margem (grow_horizontal)
		offset_left = offset_right
		offset_bottom = offset_top
	else:
		reset_size()
	_grade.queue_redraw()


## Tira a janela da tela, ou devolve, sem mexer nos itens.
func guardar(sim: bool) -> void:
	if sim == guardada:
		return
	guardada = sim
	if not sim:
		visible = not itens.is_empty()
		Movimento.clarear(self)
	elif visible:
		Movimento.sair(self, func() -> void:
			visible = false
			modulate.a = 1.0)


## Lugar do ícone `i` dentro da grade.
func lugar(i: int) -> Rect2:
	var x := (i % POR_LINHA) * (LADO + VAO)
	if na_direita:
		x = _grade.size.x - LADO - x
	return Rect2(Vector2(x, (i / POR_LINHA) * (LADO + VAO)), Vector2(LADO, LADO))


## O mesmo lugar na tela.
func lugar_na_tela(i: int) -> Rect2:
	return _grade.get_global_transform_with_canvas() * lugar(i)


func em(ponto: Vector2) -> int:
	for i in itens.size():
		if lugar(i).grow(VAO / 2.0).has_point(ponto):
			return i
	return -1


## Fecha os detalhes abertos pelo controle.
func largar() -> void:
	_escolhido = ""


## Controle: mostra os detalhes do próximo ícone.
func proximo() -> void:
	if itens.is_empty():
		return
	_escolhido = String(itens[(_indice(_escolhido) + 1) % itens.size()]["id"])
	_escolhido_left = Detalhe.CONTROLE_S


## O item debaixo do mouse ({} se nenhum).
func no_mouse() -> Dictionary:
	var i := em(_grade.get_local_mouse_position()) if is_visible_in_tree() else -1
	return itens[i] if i >= 0 else {}


## O item com os detalhes abertos pelo controle ({} se nenhum).
func escolhido() -> Dictionary:
	var i := _indice(_escolhido)
	return itens[i] if i >= 0 else {}


## Deixa abertos por mais um tempo os detalhes do item escolhido.
func segurar_detalhes() -> void:
	_escolhido_left = Detalhe.CONTROLE_S


## O que o clique (ou segurar o botão, no controle) faz com o item.
func _o_que_faz(e: Dictionary) -> String:
	if e["id"] == "arvore":
		return "Segure %s: abrir agora" % Game.tecla(acao) if Game.usando_controle else "Clique: abrir agora"
	if (e.get("onde", []) as Array).is_empty():
		return ""
	return "Segure %s: ver onde fica" % Game.tecla(acao) if Game.usando_controle else "Clique: ver onde fica"


func _indice(id: String) -> int:
	for i in itens.size():
		if itens[i]["id"] == id:
			return i
	return -1


func _process(delta: float) -> void:
	_escolhido_left -= delta
	if _escolhido_left <= 0.0 or not Game.usando_controle:
		_escolhido = ""
	var i := -1
	if is_visible_in_tree() and not get_tree().paused:
		i = _indice(_escolhido) if _escolhido != "" else (-1 if Game.usando_controle else em(_grade.get_local_mouse_position()))
		dica.text = Game.tecla_curta(acao) if Game.usando_controle else ""
		dica.visible = dica.text != ""
		for id in _nasceu:
			if Time.get_ticks_msec() - int(_nasceu[id]) < ENTRADA_MS + 100.0:
				_grade.queue_redraw()
				break
	mostrar(i)


## Abre os detalhes do ícone `i` embaixo da janela (-1 esconde). Sem lugar embaixo, abre ao lado dela.
func mostrar(i: int) -> void:
	caixa.visible = i >= 0 and i < itens.size()
	if not caixa.visible:
		return
	var e: Dictionary = itens[i]
	caixa.escrever(String(e["nome"]), Color(e["cor"]).lightened(0.35), String(e["desc"]), String(e["quando"]), _o_que_faz(e))
	var tela: Vector2 = (caixa.get_parent() as Control).size
	var para_pai := (caixa.get_parent() as Control).get_global_transform().affine_inverse()
	var eu := para_pai * get_global_rect()
	var ic := para_pai * (_grade.get_global_transform() * lugar(i))
	var tam := caixa.size
	var p := Vector2(ic.get_center().x - tam.x / 2.0, eu.end.y + 6.0)
	if p.y + tam.y > tela.y - 8.0:
		p = Vector2(eu.position.x - tam.x - 6.0 if na_direita else eu.end.x + 6.0, tela.y - 8.0 - tam.y)
	caixa.position = Vector2(clampf(p.x, 8.0, maxf(8.0, tela.x - 8.0 - tam.x)), maxf(8.0, p.y))


func _desenhar() -> void:
	var agora := Time.get_ticks_msec()
	for i in itens.size():
		var e: Dictionary = itens[i]
		var r := lugar(i)
		var cor: Color = e["cor"]
		_grade.draw_rect(r, Color(cor.darkened(0.82), 0.95))
		var ic := Tema.tex(String(e["icone"]))
		if ic != null:
			_grade.draw_texture_rect(ic, r.grow(-3.0), false)
		_grade.draw_rect(r.grow(-1.0), cor, false, 2.0)
		var idade := (agora - int(_nasceu.get(e["id"], 0))) / ENTRADA_MS
		if idade < 1.0 and Movimento.ligado():
			_grade.draw_rect(r.grow(7.0 * idade), Color(cor.lightened(0.4), 1.0 - idade), false, 2.0)
		var txt := String(e["canto"])
		if txt != "":
			var fonte := get_theme_default_font()
			var pos := Vector2(r.end.x - fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x - 3.0, r.end.y - 4.0)
			_grade.draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Color(0, 0, 0, 0.9))
			_grade.draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.96, 0.88))
