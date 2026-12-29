## A aba Personagem: corpo, cabelo, rosto (bigode, barba, cicatrizes, pintura), adornos, roupa, visuais, enfeites, mascote, montaria, nome
## e título. O que se escolhe aparece no personagem na
## hora e já fica na conta. Na conta nova ela é a criação do personagem, que só vale depois de confirmar.
## A aba Loja (aba_loja.gd) é esta mesma, só com os enfeites.
extends "res://scripts/aba.gd"

const VJ = preload("res://scripts/visual_jogador.gd")
const Adornos = preload("res://scripts/adornos.gd")
const Montarias = preload("res://scripts/montarias.gd")
const Visuais = preload("res://scripts/visuais.gd")
const Progressao = preload("res://scripts/progressao.gd")
const Bicho = preload("res://scripts/bicho.gd")
const BotaoJogar = preload("res://scripts/botao_jogar.gd")

const LARGURA := 540.0
const COLUNAS := 3
## Seções: id -> [nome, quadro da câmera (palco_lobby.PERTO)].
const SECOES := {
	"corpo": ["Corpo", "inteiro"],
	"cabelo": ["Cabelo", "rosto"],
	"rosto": ["Rosto", "rosto"],
	"adornos": ["Adornos", "rosto"],
	"roupa": ["Roupa", "inteiro"],
	"traje": ["Trajes", "inteiro"],
	"conjunto": ["Armadura", "inteiro"],
	"pintura": ["Armas", "costas"],
	"capa": ["Capa", "costas"],
	"mascote": ["Mascote", "mascote"],
	"montaria": ["Montaria", "inteiro"],
	"nome": ["Nome", "inteiro"],
}

## As seções com miniaturas têm partes: campo do personagem -> [nome, quadro da câmera].
const PARTES := {
	"rosto": {"bigode": ["Bigode", "rosto"], "barba": ["Barba", "rosto"], "marca": ["Cicatrizes", "rosto"], "rosto": ["Tinta", "rosto"]},
	"adornos": {"cabeca": ["Cabeça", "rosto"], "olhos": ["Olhos", "rosto"], "orelhas": ["Orelhas", "orelha"], "pescoco": ["Pescoço", "pescoco"]},
}
## Cortes que descem por cima das orelhas.
const COBREM_AS_ORELHAS := ["cabelo_06", "cabelo_07"]
## As cores que mudam cada matéria das peças (adornos.gd): matéria -> [nome, tabela, campo do personagem].
const CORES := {
	"pelo": ["Cor do cabelo e da barba", VJ.CORES_CABELO, "cor"],
	"pano": ["Cor do pano", Adornos.TINTAS, "tinta"],
	"metal": ["Metal", Adornos.METAIS, "metal"],
}

var secoes: Array = SECOES.keys()
var secao := ""
## Parte aberta de cada seção com miniaturas.
var parte := {"rosto": "bigode", "adornos": "cabeca"}
## O personagem da conta ou, na criação, o que ainda está sendo feito.
var escolha := {}
## Enfeite da loja sendo experimentado, que ainda não é da conta.
var provando := ""
## Mostra também os enfeites à venda.
var vendendo := false
## O bigode de agora veio com a barba, e não de quem está escolhendo: sai junto com ela.
var _bigode_da_barba := false
var _titulo: Label
var _faixa: HFlowContainer
var _rolagem: ScrollContainer
var _corpo: VBoxContainer
var _pe: VBoxContainer
var _criar: Button
var _nome: LineEdit


func montar() -> void:
	var v: VBoxContainer = canto(1.0, 0.0, LARGURA, 10, Vector2(20, 16))[1]
	_titulo = Pecas.texto("Personagem", 27, Tema.BRASA_CLARA, true, 700)
	v.add_child(_titulo)
	_faixa = HFlowContainer.new()
	_faixa.add_theme_constant_override("h_separation", 5)
	_faixa.add_theme_constant_override("v_separation", 6)
	v.add_child(_faixa)
	_rolagem = ScrollContainer.new()
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.follow_focus = true
	v.add_child(_rolagem)
	_corpo = Pecas.coluna(10)
	_corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rolagem.add_child(_corpo)
	_pe = Pecas.coluna(8)
	v.add_child(_pe)
	_criar = BotaoJogar.new()
	prender(_criar, 1.0, 1.0, LARGURA)
	_criar.definir("CRIAR", "e escolher a classe")
	_criar.pressed.connect(_criar_personagem)
	add_child(_criar)
	resized.connect(_caber)
	# na primeira vez a página é montada atrás da história: os textos só quebram as linhas, e encolhem, depois dela
	_corpo.minimum_size_changed.connect(_caber)


func abrir() -> void:
	provando = ""
	_bigode_da_barba = false
	escolha = VJ.dados_da_conta() if VJ.tem_personagem() else VJ.normalizar({})
	if not vendendo:
		secoes = ["corpo", "cabelo", "rosto", "adornos", "nome"] if tela.criando else SECOES.keys()
		_titulo.text = "Crie o seu personagem" if tela.criando else "Personagem"
	_criar.visible = tela.criando
	ir(secoes[0])


func fechar() -> void:
	provando = ""


func ir(s: String) -> void:
	secao = s
	provando = ""
	cena.palco.focar(PARTES[s][parte[s]][1] if PARTES.has(s) else SECOES[s][1], -0.17)
	_mostrar_previa()
	_refazer()
	_rolagem.scroll_vertical = 0


func atualizar() -> void:
	# digitando o nome, refazer a página tiraria o cursor do campo
	if secao != "" and not (is_instance_valid(_nome) and _nome.has_focus()):
		_refazer()


## Na criação, o personagem do palco é o que está sendo feito; na loja, o que está sendo experimentado.
func _mostrar_previa() -> void:
	var p := {}
	if tela.criando:
		p["personagem"] = VJ.codigo(escolha)
	if provando != "":
		p["conjunto" if secao == "traje" else secao] = provando
		if secao == "traje":  # com a arma da classe dele
			p["arma"] = Game.OFICIOS[Visuais.item(provando)["classe"]].get("arma", "maos")
	if tela.criando or secao in ["corpo", "cabelo", "rosto", "adornos"]:
		p.merge({"arma": "maos", "armadura": "nenhuma", "conjunto": "", "escudo": false})  # elmo e escudo tapariam o que se escolhe
		if secao == "adornos" and parte[secao] == "pescoco":
			p["capa"] = ""  # a gola da capa taparia o colar
	elif secao == "capa":
		p.merge({"arma": "maos", "escudo": false})  # nas costas, tapariam a capa
	elif secao == "pintura" and String(cena.meu_cartao()["arma"]) == "maos":
		p["arma"] = "machado_pedra"  # de mãos vazias não dá para ver a pintura
	if secao == "pintura":
		p["capa"] = ""  # a capa taparia a arma das costas
	cena.experimentar(p)


func _refazer() -> void:
	Pecas.esvaziar(_faixa)
	for s in secoes:
		var b := Pecas.botao_chato(Vector2(0, 38), ir.bind(s), s == secao)
		b.text = SECOES[s][0]
		b.add_theme_font_size_override("font_size", 16)
		_faixa.add_child(b)
	Pecas.esvaziar(_corpo)
	Pecas.esvaziar(_pe)
	match secao:
		"corpo":
			_secao_corpo()
		"cabelo":
			_secao_cabelo()
		"rosto", "adornos":
			_secao_partes()
		"roupa":
			_secao_roupa()
		"traje", "conjunto", "capa", "pintura":
			_secao_enfeite()
		"mascote":
			_secao_mascote()
		"montaria":
			_secao_montaria()
		"nome":
			_secao_nome()
	_caber.call_deferred()


## A lista rola quando não cabe entre o alto e o pé da tela.
func _caber() -> void:
	var sobra := size.y - TOPO - MARGEM - _titulo.size.y - _faixa.get_combined_minimum_size().y - _pe.get_combined_minimum_size().y - 72.0
	if _criar.visible:
		sobra -= _criar.size.y + 14.0
	_rolagem.custom_minimum_size.y = minf(_corpo.get_combined_minimum_size().y, sobra)


# ---------------------------------------------------------------- corpo, cabelo, rosto e adornos

func _mudar(campo: String, valor: String) -> void:
	if campo == "bigode":
		_bigode_da_barba = false
	elif campo == "barba" and valor != "" and escolha["barba"] == "" and escolha["bigode"] == "":
		# a primeira barba traz o bigode dela para quem está sem nenhum; daí em diante vale o que for escolhido
		escolha["bigode"] = VJ.BARBAS[valor].get("bigode", "")
		_bigode_da_barba = true
	elif campo == "barba" and valor == "" and _bigode_da_barba:
		escolha["bigode"] = ""
		_bigode_da_barba = false
	escolha[campo] = valor
	escolha = VJ.normalizar(escolha)
	if tela.criando:
		_mostrar_previa()
		_refazer()
		return
	Save.account["personagem"] = escolha.duplicate()
	_salvar()


func _salvar() -> void:
	Save.save_account()
	cena.publicar()
	_mostrar_previa()
	_refazer()


func _grade(colunas: int = COLUNAS) -> GridContainer:
	var g := GridContainer.new()
	g.columns = colunas
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	_corpo.add_child(g)
	return g


func _opcoes(tabela: Dictionary, campo: String) -> void:
	var g := _grade()
	for id in tabela:
		var b := Pecas.botao_chato(Vector2(0, 42), _mudar.bind(campo, id), escolha[campo] == id)
		b.text = tabela[id]["nome"]
		b.add_theme_font_size_override("font_size", 17)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)


func _cores(tabela: Dictionary, campo: String) -> void:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 8)
	h.add_theme_constant_override("v_separation", 8)
	_corpo.add_child(h)
	for id in tabela:
		h.add_child(Pecas.amostra(tabela[id]["cor"], escolha[campo] == id, _mudar.bind(campo, id), tabela[id]["nome"], 50.0))


func _secao_corpo() -> void:
	_corpo.add_child(Pecas.secao("Corpo"))
	_opcoes(VJ.SEXOS, "sexo")
	_corpo.add_child(Pecas.secao("Pele"))
	_cores(VJ.PELES, "pele")
	_corpo.add_child(Pecas.paragrafo("Arraste o personagem para girar.", 15))


func _secao_cabelo() -> void:
	_corpo.add_child(Pecas.secao("Corte"))
	_opcoes(VJ.CABELOS, "cabelo")
	_corpo.add_child(Pecas.secao("Cor"))
	_cores(VJ.CORES_CABELO, "cor")


func _abrir_parte(campo: String) -> void:
	parte[secao] = campo
	ir(secao)


## Uma parte por vez (bigode, barba... ou cabeça, olhos...), em miniaturas, e as cores que valem para ela.
func _secao_partes() -> void:
	var campo: String = parte[secao]
	var abas := _grade(4)
	for c in PARTES[secao]:
		var b := Pecas.botao_chato(Vector2(0, 38), _abrir_parte.bind(c), c == campo, Pecas.DOURADO)
		b.text = PARTES[secao][c][0]
		b.add_theme_font_size_override("font_size", 16)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abas.add_child(b)
	var tabela: Dictionary = VJ.BARBAS if campo == "barba" else Adornos.CAMPOS[campo]
	var g := _grade(4)
	for id in tabela:
		g.add_child(_cartao_peca(campo, id, tabela[id]["nome"]))
	if campo == "orelhas" and escolha["cabelo"] in COBREM_AS_ORELHAS:
		_corpo.add_child(Pecas.paragrafo("Este corte de cabelo cobre as orelhas.", 15, Tema.BRASA_CLARA))
	elif campo == "pescoco" and String(Save.account.get("capa", "")) != "":
		_corpo.add_child(Pecas.paragrafo("A sua capa cobre o pescoço.", 15, Tema.BRASA_CLARA))
	elif campo == "pescoco":
		_corpo.add_child(Pecas.paragrafo("O peitoral das armaduras cobre esta peça.", 15))
	# só as cores que mudam a peça escolhida
	if campo == "rosto" and escolha[campo] != "":
		_corpo.add_child(Pecas.secao("Cor da tinta"))
		_cores(Adornos.TINTAS, "tinta")
	for m in Adornos.materias(VJ.arquivo(escolha), escolha[campo]):
		if CORES.has(m):
			_corpo.add_child(Pecas.secao(CORES[m][0]))
			_cores(CORES[m][1], CORES[m][2])
	if campo in Adornos.SOB_O_ELMO:
		_corpo.add_child(Pecas.secao("Elmo das armaduras"))
		_opcoes(Adornos.ELMO, "elmo")
		_corpo.add_child(Pecas.paragrafo("Com o elmo à mostra, o cabelo, a peça da cabeça e os brincos ficam debaixo dele." if escolha["elmo"] == "" else "As armaduras deixam a sua cabeça à mostra. A proteção é a mesma.", 15))


func _cartao_peca(campo: String, id: String, nome: String) -> Button:
	var b := Pecas.botao_chato(Vector2(0, 126), _mudar.bind(campo, id), escolha[campo] == id)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	var v := Pecas.coluna(2)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	b.add_child(v)
	v.add_child(Pecas.imagem(Adornos.miniatura(escolha["sexo"], campo, id), Vector2(80, 80)))
	var l := Pecas.paragrafo(nome, 14, Tema.TEXTO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(l)
	return b


# ---------------------------------------------------------------- roupa e enfeites

func _secao_roupa() -> void:
	_corpo.add_child(Pecas.secao("Tom da roupa"))
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 8)
	h.add_theme_constant_override("v_separation", 8)
	_corpo.add_child(h)
	var atual := String(Save.account.get("cor", ""))
	for id in Game.TINTAS:
		h.add_child(Pecas.amostra(Game.TINTAS[id]["cor"], atual == id, _vestir.bind("cor", id), Game.TINTAS[id]["nome"], 56.0))
	_corpo.add_child(Pecas.secao("Tons do renome"))
	for u in Save.UNLOCKS:
		if u["tipo"] != "cor":
			continue
		var livre := Save.is_unlocked(u["id"])
		var l := Pecas.linha(12)
		l.add_child(Pecas.amostra(u["cor"], atual == u["id"], func():
			if livre:
				_vestir("cor", u["id"])
			else:
				tela.toast(tr("Abre no renome %d.") % int(u["custo"])), "", 50.0, not livre))
		var v := Pecas.coluna(-2)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		v.add_child(Pecas.texto(String(tr(u["nome"])).get_slice(": ", 1), 18, Tema.TEXTO if livre else Tema.TEXTO_SUAVE, true, 600))
		if not livre:
			v.add_child(Pecas.texto(tr("Abre no renome %d.") % int(u["custo"]), 15, Tema.TEXTO_SUAVE))
		l.add_child(v)
		_corpo.add_child(l)


func _vestir(campo: String, id: String) -> void:
	var minha := Progressao.oficio_escolhido()
	if campo == "traje" and id == "":
		Visuais.tirar_traje(minha)
	elif campo in ["traje", "conjunto"]:
		Visuais.escolher(id, minha)
		var classe := String(Visuais.item(id).get("classe", minha))
		if classe != minha:
			tela.toast(tr("Guardado. Você veste quando jogar com esta classe: %s.") % tr(Game.OFICIOS[classe]["nome"]))
	else:
		Save.account[campo] = id
	provando = ""
	_salvar()


func _secao_enfeite() -> void:
	var minha := Progressao.oficio_escolhido()
	var visuais: Dictionary = {"traje": Visuais.conjuntos(true), "conjunto": Visuais.conjuntos(false), "pintura": Visuais.ARMAS}.get(secao, {})
	var lisos: Dictionary = {"capa": Game.CAPAS, "pintura": Game.PINTURAS}.get(secao, {})
	var atual := String(Save.account.get(secao, ""))
	if secao == "traje":
		atual = Visuais.traje_da_conta(minha)
		_corpo.add_child(Pecas.paragrafo("Cada traje é de uma classe e volta sozinho quando você joga com ela. Aparece por cima de qualquer armadura, e a vida e a defesa continuam as dela.", 16))
		# o da classe de agora vem primeiro
		var ordem := visuais.keys().filter(func(id): return visuais[id]["classe"] == minha) + visuais.keys().filter(func(id): return visuais[id]["classe"] != minha)
		var em_ordem := {}
		for id in ordem:
			em_ordem[id] = visuais[id]
		visuais = em_ordem
	elif secao == "conjunto":
		if Visuais.traje_da_conta(minha) != "":
			atual = "traje"  # o traje da classe está por cima: nenhum destes aceso
		_corpo.add_child(Pecas.paragrafo("O conjunto aparece por cima de qualquer armadura que você vestir. A vida e a defesa continuam as dela.", 16))
	elif secao == "pintura":
		_corpo.add_child(Pecas.paragrafo("Vale para todas as suas armas, com o escudo e a harpa. O dano não muda.", 16))
	var sem := {"nome": {"traje": "Sem traje", "conjunto": "A armadura de verdade", "capa": "Sem capa", "pintura": "Como a arma é"}[secao]}
	var primeiro := _cartao_enfeite("", sem, provando == "" and atual == "")
	if not visuais.is_empty():
		primeiro.custom_minimum_size.y = 44
		_corpo.add_child(primeiro)
	for tabela in [visuais, lisos]:
		var g := _grade(2 if tabela == visuais else COLUNAS)
		if tabela == lisos and secao == "capa":
			g.add_child(primeiro)
		for id in tabela:
			if vendendo or cena.loja.tem(id):
				g.add_child(_cartao_enfeite(id, tabela[id], id == provando if provando != "" else id == atual))
	if not vendendo:
		_pe.add_child(Pecas.botao("Ver as da Loja", func():
			tela.ir_para("loja")
			tela.paginas["loja"].ir(secao), Vector2(0, 44), 17))
	if provando == "":
		return
	var it: Dictionary = cena.loja.item(provando)
	if it.has("desc"):
		_pe.add_child(Pecas.paragrafo(it["desc"], 16))
	if it.has("conquista"):
		var c: Array = cena.conquistas.LISTA[it["conquista"]]
		_pe.add_child(Pecas.paragrafo(tr("Prêmio da conquista %s: %s") % [tr(c[0]), tr(c[1])], 17, Tema.BRASA_CLARA))
		return
	var motivo: String = cena.loja.motivo(provando)
	var b := Pecas.botao(tr("Comprar por %d Lascas") % int(it["preco"]), _comprar, Vector2(0, 52), 20)
	b.disabled = motivo != ""
	_pe.add_child(b)
	_pe.add_child(Pecas.paragrafo(tr("%s: %s.") % [tr(it["nome"]), tr(motivo)] if motivo != "" else tr("Você tem %d Lascas de Sino.") % cena.loja.lascas(), 16, Tema.BRASA_CLARA))


func _cartao_enfeite(id: String, it: Dictionary, aceso: bool) -> Button:
	var minha: bool = id == "" or cena.loja.tem(id)
	var visual := Visuais.eh(id)
	var b := Pecas.botao_chato(Vector2(0, (250 if secao == "traje" and id != "" else 196) if visual else 112), func():
		if minha:
			_vestir(secao, id)
		else:
			provando = id
			_mostrar_previa()
			_refazer(), aceso)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Pecas.coluna(3)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(v)
	if id != "":
		v.add_child(Pecas.imagem(Visuais.miniatura(id), Vector2(136, 190 if secao == "traje" else 136)) if visual else Pecas.imagem(cena.loja.amostra(id), Vector2(44, 44)))
	var nome := Pecas.paragrafo(it["nome"], 15, Tema.TEXTO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nome)
	if not minha:
		var p := Pecas.texto("Prêmio de conquista" if it.has("conquista") else tr("%d Lascas") % int(it["preco"]), 14, Pecas.DOURADO)
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(p)
	return b


func _comprar() -> void:
	var nome: String = cena.loja.item(provando)["nome"]
	if cena.loja.comprar(provando):
		tela.toast(tr("%s é seu!" if Visuais.eh(provando) else "%s é sua!") % tr(nome))
		provando = ""
		tela.atualizar()
		_mostrar_previa()


# ---------------------------------------------------------------- mascote, nome e título

func _de_onde_vem(id: String) -> String:
	return ("Presente da %s, muito raramente." if id == "ruina" else "Cai do %s, muito raramente.") % cena.mascotes._nome_colosso(id)


func _secao_mascote() -> void:
	_corpo.add_child(Pecas.paragrafo("Cada colosso que cai tem uma chance pequena de deixar um filhote. Ele segue você em toda partida, ajuda do jeito dele e leva carga ao Baú da Vila quando você manda.", 16))
	_corpo.add_child(Pecas.paragrafo("Vencer de novo o colosso do seu mascote pode dar uma essência. Com 3 ele cresce, com 6 chega ao tamanho máximo e com 10 abre a prova final.", 16))
	var g := _grade(2)
	var atual: String = cena.mascotes.ativo()
	for id in [""] + cena.mascotes.MASCOTES.keys():
		var tenho: bool = id == "" or cena.mascotes.tem(id)
		var d: Dictionary = cena.mascotes.MASCOTES.get(id, {"nome": "Sem mascote", "desc": "", "brilho": Color.WHITE})
		var b := Pecas.botao_chato(Vector2(0, 208 if tenho and id != "" else 132 if id != "" else 92), func():
			cena.mascotes.escolher(id)
			_salvar(), id == atual, Color(d["brilho"]))
		b.disabled = not tenho
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := Pecas.coluna(0)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		v.add_child(Pecas.texto(d["nome"], 18, Color(d["brilho"]).lerp(Color.WHITE, 0.4) if tenho else Tema.TEXTO_APAGADO, true, 600))
		if d["desc"] != "":
			v.add_child(Pecas.paragrafo(d["desc"] if tenho else _de_onde_vem(id), 14, Tema.TEXTO_SUAVE if tenho else Tema.TEXTO_APAGADO))
			v.add_child(Pecas.paragrafo(d["ajuda"], 14, Tema.TEXTO if tenho else Tema.TEXTO_APAGADO))
			if tenho:
				v.add_child(Pecas.paragrafo("Está grande: anda com você como montaria. Escolha aqui para levar o pequeno." if cena.mascotes.grande(id) else cena.mascotes.texto_essencias(id), 14, Color(d["brilho"]).lerp(Color.WHITE, 0.55)))
		g.add_child(b)


func _secao_montaria() -> void:
	_corpo.add_child(Pecas.paragrafo("A montaria domada fica na sua conta e vai com você em toda temporada. Montar e usar a bolsa dela depende do seu nível na partida. As apagadas você ainda não domou: elas vivem nas regiões de fora.", 16))
	_corpo.add_child(Pecas.paragrafo("O Silencinho só vem da prova final do mascote. Com o grande ao seu lado, o pequeno descansa.", 16))
	var g := _grade(2)
	var tem := Montarias.da_conta()
	var atual := Montarias.ativa_da_conta()
	var todas: Array = Bicho.ESPECIES.keys().filter(Montarias.especie_de_montaria)
	todas.sort_custom(func(a, b): return Montarias.nivel_de(a) < Montarias.nivel_de(b))
	for id in [""] + todas:
		var tenho: bool = id == "" or tem.has(id)
		var b := Pecas.botao_chato(Vector2(0, 92), func():
			Save.account["montaria"] = id
			_salvar(), id == atual)
		b.disabled = not tenho
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := Pecas.coluna(0)
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.add_child(v)
		v.add_child(Pecas.texto(Bicho.ESPECIES[id]["nome"] if id != "" else "Nenhuma (no estábulo)", 18, Tema.TEXTO if tenho else Tema.TEXTO_APAGADO, true, 600))
		if id != "":
			v.add_child(Pecas.paragrafo(Montarias.resumo(id), 14, Tema.TEXTO_SUAVE if tenho else Tema.TEXTO_APAGADO))
		g.add_child(b)


func _secao_nome() -> void:
	_corpo.add_child(Pecas.secao("Nome"))
	_nome = LineEdit.new()
	_nome.text = String(Save.account.get("nome", ""))
	_nome.placeholder_text = "Seu nome"
	_nome.max_length = Rede.sala.MAX_NOME
	_nome.custom_minimum_size.y = 48
	_nome.add_theme_font_size_override("font_size", 21)
	_nome.keep_editing_on_text_submit = false
	_nome.text_changed.connect(func(t: String): _guardar_nome(t))
	_nome.text_submitted.connect(func(_t): if tela.criando: _criar.grab_focus())
	_corpo.add_child(_nome)
	if tela.criando:
		_corpo.add_child(Pecas.paragrafo("É como os amigos vão ver você no grupo. Dá para mudar depois.", 16))
		_nome.grab_focus.call_deferred()
		return
	_corpo.add_child(Pecas.secao("Título"))
	_corpo.add_child(Pecas.paragrafo("Cada conquista libera um título, que aparece embaixo do seu nome.", 16))
	var g := _grade(2)
	var atual := String(Save.account.get("titulo", ""))
	for id in [""] + cena.conquistas.LISTA.keys():
		if id != "" and not cena.conquistas.tem(id):
			continue
		var b := Pecas.botao_chato(Vector2(0, 42), func():
			cena.conquistas.escolher_titulo(id)
			_salvar(), id == atual, Pecas.DOURADO)
		b.text = "Sem título" if id == "" else String(cena.conquistas.LISTA[id][2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(b)


func _guardar_nome(t: String) -> void:
	Save.account["nome"] = t.strip_edges()
	Save.save_account()
	if not tela.criando:
		cena.publicar()


# ---------------------------------------------------------------- criação

func _criar_personagem() -> void:
	Fx.play("sino", -6.0, 0.0, 1.1)
	Save.account["personagem"] = VJ.normalizar(escolha)
	cena.lobby.definir_nome(String(Save.account.get("nome", "")))
	Save.save_account()
	cena.publicar()
	cena.palco.acenar(cena.palco.eu, 3)
	tela.personagem_criado()
