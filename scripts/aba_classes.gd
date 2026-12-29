## A aba Classes: os cartões de todas as classes (as trancadas mostram o objetivo e quanto falta), o personagem vestido
## da que está em foco e, à direita, o que ela faz. A escolha vale para a próxima partida inteira.
extends "res://scripts/aba.gd"

const BotaoJogar = preload("res://scripts/botao_jogar.gd")
const ProgressaoScript = preload("res://scripts/progressao.gd")
const ArvoreTela = preload("res://scripts/arvore_tela.gd")
const Bardo = preload("res://scripts/bardo.gd")

const CARTAO := Vector2(156, 164)
const LARGURA_FICHA := 436.0

## A classe em foco (nem sempre a escolhida).
var foco := ""
var _cartoes := {}
var _grade: GridContainer
var _aviso: Label
var _ficha: VBoxContainer
var _escolher: Button


func montar() -> void:
	var esquerda := canto(0.0, 0.0, CARTAO.x * 3 + 20.0 + 36.0, 10)
	caber(esquerda[0])
	var lista: VBoxContainer = esquerda[1]
	lista.add_child(Pecas.texto("Escolha a sua classe", 27, Tema.BRASA_CLARA, true, 700))
	lista.add_child(Pecas.paragrafo("Ela começa no nível 1 em toda partida e não muda depois que o sino toca.", 16))
	_grade = GridContainer.new()
	_grade.columns = 3
	_grade.add_theme_constant_override("h_separation", 10)
	_grade.add_theme_constant_override("v_separation", 10)
	lista.add_child(_grade)
	_aviso = Pecas.paragrafo("", 16, Tema.BRASA_CLARA)
	lista.add_child(_aviso)
	var direita := canto(1.0, 0.0, LARGURA_FICHA, 7, Vector2(20, 16))
	_ficha = direita[1]
	_escolher = BotaoJogar.new()
	prender(_escolher, 1.0, 1.0, LARGURA_FICHA)
	_escolher.custom_minimum_size.y = 92
	_escolher.pressed.connect(_confirmar)
	add_child(_escolher)
	caber(direita[0], _escolher)


func abrir() -> void:
	foco = _atual()
	cena.palco.focar("inteiro", 0.02)
	atualizar()
	_escolher.grab_focus.call_deferred()


func _atual() -> String:
	return cena.meu_cartao()["oficio"]


func atualizar() -> void:
	_mostrar_cartoes()
	_mostrar_ficha()
	var avisos: PackedStringArray = []
	if cena.entrada()["volta"]:
		avisos.append(tr("A temporada salva segue com %s. Escolher outra classe troca a partida para Temporada nova." if cena.mando() else "Você já esteve nesta temporada com %s: é com essa classe que volta.") % tr(Game.OFICIOS[_atual()]["nome"]))
	if bool(Game.settings.get("tudo_liberado", false)):
		avisos.append(tr("Modo de teste ligado: todas as classes estão abertas. Para jogar com os objetivos, desligue em Opções, na aba Jogo."))
	_aviso.visible = not avisos.is_empty()
	_aviso.text = "\n".join(avisos)


## Mostra a classe `id` no palco e na ficha.
func focar(id: String) -> void:
	foco = id
	cena.ver_classe(id)
	var d: Dictionary = Game.OFICIOS[id]
	cena.experimentar({} if id == _atual() else {"oficio": id, "arma": d.get("arma", "maos"), "armadura": "nenhuma"})
	atualizar()


func _confirmar() -> void:
	if foco == _atual():
		tela.ir_para("lobby")
		return
	if not Save.is_unlocked(foco) or _presa():
		return
	Fx.play("sino", -8.0, 0.0, 1.2)
	cena.escolher_classe(foco)
	cena.palco.acenar(cena.palco.eu, 3)
	tela.toast(tr("Classe escolhida: %s.") % tr(Game.OFICIOS[foco]["nome"]))
	atualizar()


## Convidado de volta a uma temporada em que já esteve: a classe é a de antes.
func _presa() -> bool:
	return not cena.mando() and bool(cena.entrada()["volta"])


# ---------------------------------------------------------------- os cartões

func _mostrar_cartoes() -> void:
	var novas: Array = cena.classes_novas()
	for id in Classes.ordem():
		var livre := Save.is_unlocked(id)
		var b: Button = _cartoes.get(id)
		if b == null:
			b = Pecas.botao_chato(CARTAO, focar.bind(id))
			_grade.add_child(b)
			_cartoes[id] = b
		var cor: Color = Color(Game.OFICIOS[id]["cor"]).lerp(Color.WHITE, 0.2)
		Pecas.vestir_chato(b, id == foco, cor)
		for c in b.get_children():
			b.remove_child(c)
			c.queue_free()
		var v := Pecas.coluna(1)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		v.add_child(Pecas.emblema(id, 84, not livre))
		var nome := Pecas.texto(Game.OFICIOS[id]["nome"], 17, Tema.TEXTO if livre else Tema.TEXTO_SUAVE, true, 700)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(nome)
		Pecas.encolher(nome, CARTAO.x - 18.0)
		if livre:
			var papel := Pecas.texto(Game.OFICIOS[id]["papel"], 15, Tema.TEXTO_SUAVE)
			papel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(papel)
			Pecas.encolher(papel, CARTAO.x - 18.0)
		else:
			var p := Classes.progresso(id)
			var quanto := Pecas.texto("%d / %d" % [p.x, p.y], 15, Tema.BRASA_CLARA)
			quanto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(quanto)
			v.add_child(Pecas.barra(p.x, p.y, Tema.BRASA, 6.0))
			_marca(b, "cadeado", Pecas.DOURADO)
		if livre and id == _atual():
			_marca(b, "certo", Pecas.VERDE)
		elif id in novas:
			Pecas.pendurar(b, Pecas.selo("NOVA", Pecas.VERDE, 13), Control.PRESET_TOP_RIGHT, 6)


func _marca(b: Button, desenho: String, cor: Color) -> void:
	var i := Pecas.imagem(Pecas.simbolo(desenho), Vector2(24, 24))
	i.modulate = cor
	Pecas.pendurar(b, i, Control.PRESET_TOP_RIGHT, 9)


# ---------------------------------------------------------------- a ficha

func _mostrar_ficha() -> void:
	Pecas.esvaziar(_ficha)
	var d: Dictionary = Game.OFICIOS[foco]
	var livre := Save.is_unlocked(foco)
	var cor := Color(d["cor"]).lerp(Color.WHITE, 0.45)
	var topo := Pecas.linha(14)
	topo.add_child(Pecas.emblema(foco, 88))
	var v := Pecas.coluna(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Pecas.texto(d["nome"], 29, cor, true, 700))
	v.add_child(Pecas.texto(d["papel"], 18, Tema.TEXTO_SUAVE))
	topo.add_child(v)
	_ficha.add_child(topo)
	_ficha.add_child(_atributos(d))
	_ficha.add_child(Pecas.secao("Passiva"))
	_ficha.add_child(Pecas.paragrafo(d["desc"], 17, Tema.TEXTO))
	_ficha.add_child(Pecas.secao("Habilidades"))
	_ficha.add_child(_habilidade("skill", ArvoreTela.icone_habilidade(foco, false), tr(d["habilidade"][0]), tr(d["habilidade"][1]), tr("%d s de recarga") % int(d["recarga"])))
	_ficha.add_child(_habilidade("skill2", ArvoreTela.icone_habilidade(foco, true), tr(ProgressaoScript.NOME_Q2[foco]), _texto_q2(foco), "aprendida na árvore"))
	if foco == Bardo.CLASSE:
		_ficha.add_child(_habilidade("acorde", ArvoreTela.icone("bardo_o10"), tr("Acordes da Harpa"), Bardo.explica(), ""))
	_ficha.add_child(Pecas.secao("Árvore de habilidades"))
	var galhos := HFlowContainer.new()
	galhos.add_theme_constant_override("h_separation", 6)
	galhos.add_theme_constant_override("v_separation", 6)
	for g in ProgressaoScript.galhos(foco):
		galhos.add_child(Pecas.selo(ProgressaoScript.nome_galho(foco, g), ProgressaoScript.cor_galho(foco, g), 14))
	_ficha.add_child(galhos)
	_ficha.add_child(Pecas.botao("Ver a árvore inteira", cena.ver_arvore.bind(foco, func(): cena.menu.close()), Vector2(0, 38), 16))
	if d.has("arma"):
		_ficha.add_child(Pecas.secao("Arma da classe (primária)"))
		_ficha.add_child(_arma(String(d["arma"])))
	if livre:
		var atual := foco == _atual()
		_escolher.definir("ESCOLHIDA" if atual else "ESCOLHER", "voltar ao lobby" if atual else ("só em outra partida" if _presa() else d["nome"]), atual, _presa() and not atual)
	else:
		_ficha.add_child(Pecas.secao("Para liberar"))
		_ficha.add_child(Pecas.paragrafo(Classes.OBJETIVOS[foco]["texto"], 18, Tema.TEXTO))
		var p := Classes.progresso(foco)
		_ficha.add_child(Pecas.barra(p.x, p.y, Tema.BRASA, 12.0))
		_ficha.add_child(Pecas.texto("Vale em qualquer partida, sozinho ou em grupo.", 15, Tema.TEXTO_SUAVE))
		_escolher.definir("TRANCADA", Classes.falta(foco), false, true)


## Vida e velocidade em barras: o meio da barra é a classe comum (100%).
func _atributos(d: Dictionary) -> Control:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 3)
	for a in [["Vida", float(d["vida"]), Color(0.9, 0.34, 0.28)], ["Velocidade", float(d["vel"]), Color(0.45, 0.78, 1.0)]]:
		g.add_child(Pecas.texto(a[0], 16, Tema.TEXTO_SUAVE))
		var b := Pecas.barra(a[1] - 0.7, 0.6, a[2], 10.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		g.add_child(b)
		g.add_child(Pecas.texto("%d%%" % int(round(a[1] * 100.0)), 16))
	return g


func _habilidade(acao: String, desenho: Texture2D, nome: String, oque: String, quando: String) -> Control:
	var h := Pecas.linha(10)
	var lado := Pecas.coluna(3)
	lado.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var t := Pecas.tecla(Game.tecla_curta(acao))
	t.custom_minimum_size.x = 44  # cabe "Meio", e as três habilidades do Bardo ficam alinhadas
	lado.add_child(t)
	lado.add_child(Pecas.imagem(desenho, Vector2(40, 40)))
	h.add_child(lado)
	var v := Pecas.coluna(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var topo := Pecas.linha(8)
	topo.add_child(Pecas.texto(nome, 18, Tema.TEXTO, true, 600))
	var q := Pecas.texto(quando, 15, Tema.TEXTO_APAGADO.lightened(0.2))
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	topo.add_child(q)
	v.add_child(topo)
	v.add_child(Pecas.paragrafo(oque, 16))
	h.add_child(v)
	return h


static func _no_q2(of: String) -> Dictionary:
	for n in ProgressaoScript.galhos(of)["oficio"]:
		if n.get("q2", false):
			return n
	return {}


## O nó da árvore diz "libera R: ergue uma torre..."; aqui só interessa o que vem depois dos dois-pontos.
func _texto_q2(of: String) -> String:
	var t := tr(String(_no_q2(of).get("desc", "")))
	var i := t.find(": ")
	t = t.substr(i + 2) if i >= 0 else t
	return t.substr(0, 1).to_upper() + t.substr(1) + "."


func _arma(id: String) -> Control:
	var w: Dictionary = Game.WEAPONS[id]
	var h := Pecas.linha(10)
	var ic := Tema.icone("arma_" + id)
	h.add_child(Pecas.imagem(ic if ic != null else Tema.icone("espada"), Vector2(40, 40)))
	var v := Pecas.coluna(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Pecas.texto(w["nome"], 18, Tema.TEXTO, true, 600))
	v.add_child(Pecas.paragrafo(String(tr(Game.com_teclas(w["habilidade"]))).trim_prefix("Passiva · ").trim_prefix("Passive · "), 15))
	h.add_child(v)
	return h
