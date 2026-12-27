## A aba Carreira: o renome, os números de todas as partidas e as portas para o que fica na conta (recompensas,
## conquistas, bestiário, o diário da última partida e a história da abertura).
extends "res://scripts/aba.gd"

const ProgressaoScript = preload("res://scripts/progressao.gd")
const DesafioScript = preload("res://scripts/desafio.gd")

const LARGURA := 420.0

var _renome: VBoxContainer
var _numeros: VBoxContainer
var _portas: VBoxContainer


func montar() -> void:
	var v := Pecas.coluna(16)
	prender(v, 0.0, 0.0, LARGURA)
	add_child(v)
	var a := Pecas.painel(Vector2(22, 18), 8)
	_renome = a[1]
	v.add_child(a[0])
	var b := Pecas.painel(Vector2(22, 18), 6)
	_numeros = b[1]
	v.add_child(b[0])
	_portas = canto(1.0, 0.0, LARGURA, 10, Vector2(22, 18))[1]


func abrir() -> void:
	cena.palco.focar("inteiro", 0.0)
	atualizar()
	(_portas.get_child(1) as Control).grab_focus.call_deferred()


func atualizar() -> void:
	_mostrar_renome()
	_mostrar_numeros()
	_mostrar_portas()


func _mostrar_renome() -> void:
	Pecas.esvaziar(_renome)
	var r := Save.renome()
	var h := Pecas.linha(16)
	h.add_child(Pecas.texto(str(r), 62, Pecas.DOURADO, true, 800))
	var v := Pecas.coluna(-2)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Pecas.texto("Renome", 18, Tema.TEXTO_SUAVE))
	v.add_child(Pecas.texto(Save.titulo_renome(), 24, Tema.TEXTO, true, 700))
	h.add_child(v)
	_renome.add_child(h)
	var b := ProgressaoScript.barra_renome()
	_renome.add_child(Pecas.barra(b.x, b.y, Pecas.DOURADO, 12.0))
	_renome.add_child(Pecas.texto(tr("%d de %d de XP para o renome %d") % [b.x, b.y, r + 1], 16, Tema.TEXTO_SUAVE))
	_renome.add_child(Pecas.paragrafo("O renome sobe com todo o XP que você ganha, em qualquer partida e com qualquer classe. Ele nunca se perde.", 16))


func _mostrar_numeros() -> void:
	Pecas.esvaziar(_numeros)
	_numeros.add_child(Pecas.secao("Em todas as partidas"))
	var f := Classes.feitos()
	for n in [["Temporadas", Save.account.get("temporadas", 0)], ["Vitórias", Save.account.get("vitorias", 0)], ["Melhor noite", Save.account.get("melhor_noite", 0)],
			["Colossos derrubados", f.get("colossos", 0)], ["Inimigos derrubados", f.get("abates", 0)], ["Fendas vencidas", f.get("fendas", 0)], ["Pedidos cumpridos", f.get("pedidos", 0)]]:
		var h := Pecas.linha(8)
		var l := Pecas.texto(n[0], 18, Tema.TEXTO_SUAVE)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(Pecas.texto(str(int(n[1])), 20, Tema.TEXTO, true, 700))
		_numeros.add_child(h)


func _mostrar_portas() -> void:
	Pecas.esvaziar(_portas)
	_portas.add_child(Pecas.texto("Carreira", 27, Tema.BRASA_CLARA, true, 700))
	var fechar_menu := func(): pass
	var classes: Array = Classes.ordem()
	_porta("Classes", tr("%d de %d liberadas") % [classes.filter(Save.is_unlocked).size(), classes.size()], tela.ir_para.bind("classes"))
	_porta("Renome e recompensas", "cores, itens da bagagem e modificadores", cena._open_memories.bind(fechar_menu))
	_porta("Conquistas e títulos", tr("%d de %d") % [cena.conquistas.ganhas().size(), cena.conquistas.LISTA.size()], cena.conquistas.abrir.bind(fechar_menu))
	var pontos: Array = DesafioScript.placar(DesafioScript.semana_atual())
	_porta("Desafio da Semana", tr("seu melhor: %d pontos") % int(pontos[0]["pontos"]) if not pontos.is_empty() else "ainda sem pontos nesta semana", _abrir_desafio)
	_porta("Bestiário", tr("%d de %d páginas") % [cena.bestiario.liberadas(), cena.bestiario.PAGINAS.size()], cena.bestiario.abrir.bind(fechar_menu))
	_porta("Diário da última partida", "quem fez o quê" if cena.diario.tem_ultimo() else "nenhuma partida terminada ainda", cena.diario.abrir.bind(fechar_menu), cena.diario.tem_ultimo())
	_porta("Rever a abertura", "a história do Sino-Mãe", cena.rever_abertura)


## Regras e placar da semana. A partida se escolhe no lobby.
func _abrir_desafio() -> void:
	var sem := DesafioScript.semana_atual()
	cena.menu.open("Desafio da Semana", "Semana %s. Mapa e regras iguais para todo mundo nesta semana, sempre em Chama Firme e sem salvamento.\n\nRegras:\n%s\n\nPontos: 100 por noite, 400 por colosso, 1500 pela vitória e até 500 pelo sino inteiro.\n\nSeu placar:\n%s" % [sem, DesafioScript.texto_regras(DesafioScript.regras_de(sem)), DesafioScript.texto_placar(sem)], [
		cena._opt("Escolher esta partida", cena.mando(), func():
			cena.escolher_tipo("desafio")
			tela.ir_para("lobby")),
		cena._opt("Voltar", true, Callable()),
	], false)


func _porta(nome: String, linha: String, acao: Callable, pode: bool = true) -> void:
	var b := Pecas.botao_chato(Vector2(0, 66), acao)
	b.disabled = not pode
	var v := Pecas.coluna(-3)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(v)
	v.add_child(Pecas.texto(nome, 20, Tema.TEXTO if pode else Tema.TEXTO_APAGADO, true, 600))
	v.add_child(Pecas.texto(linha, 16, Tema.TEXTO_SUAVE if pode else Tema.TEXTO_APAGADO))
	_portas.add_child(b)
