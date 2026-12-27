## Criação de personagem: a primeira tela de quem ainda não tem personagem (e "Editar personagem" na tela
## principal). Escolhe nome, sexo, cabelo, cor do cabelo, cor da pele e a classe (ofício). O personagem
## aparece em 3D na frente do Sino-Brasa e muda na hora. Ao criar, salva em Save.account["personagem"]
## (ver visual_jogador.gd) e vai para a tela principal (o lobby).
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")
const VJ = preload("res://scripts/visual_jogador.gd")
const Movimento = preload("res://scripts/movimento.gd")

var main
var tela  # tela_principal.gd
var raiz: Control
var painel: PanelContainer
var coluna: VBoxContainer
var titulo: Label
var nome_edit: LineEdit
var sexo_botoes := {}
var cabelo_label: Label
var barba_label: Label
var cor_botoes := {}
var pele_botoes := {}
var classe_label: Label
var classe_desc: Label
var confirmar: Button
var voltar: Button
## Escolhas da tela (só vão para a conta ao confirmar).
var escolha := {}
var oficio: String = Save.Classes.PADRAO
var editando := false


func _ready() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS
	# fechou de qualquer jeito (até sem fechar()): os ofícios saem da vitrine e somem do hub
	visibility_changed.connect(func():
		if not visible and main != null and main.lobby != null:
			main.lobby.vitrine(false, tela.PALCO, oficio))
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.theme = Tema.criar()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	painel = PanelContainer.new()
	painel.position = Vector2(30, 24)
	painel.custom_minimum_size = Vector2(470, 0)
	painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.FUNDO_HUD, Tema.BORDA, 2, 12, Vector2(22, 16)))
	raiz.add_child(painel)
	coluna = VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 7)
	painel.add_child(coluna)
	titulo = Label.new()
	titulo.add_theme_font_size_override("font_size", 34)
	titulo.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	coluna.add_child(titulo)
	var sub := Label.new()
	sub.text = "Quem vai proteger o Sino-Brasa?"
	sub.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	coluna.add_child(sub)
	# nome
	_rotulo("NOME")
	nome_edit = LineEdit.new()
	nome_edit.max_length = 18
	nome_edit.placeholder_text = "Seu nome"
	nome_edit.custom_minimum_size = Vector2(0, 40)
	coluna.add_child(nome_edit)
	# sexo
	_rotulo("CORPO")
	var linha_sexo := HBoxContainer.new()
	linha_sexo.add_theme_constant_override("separation", 8)
	coluna.add_child(linha_sexo)
	for s in VJ.SEXOS:
		var b := Button.new()
		b.text = VJ.SEXOS[s]["nome"]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(150, 42)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_mudar.bind("sexo", s))
		linha_sexo.add_child(b)
		sexo_botoes[s] = b
	# cabelo
	_rotulo("CABELO")
	cabelo_label = _seletor(_girar_cabelo)
	_rotulo("BARBA")
	barba_label = _seletor(_girar_barba)
	_rotulo("COR DO CABELO")
	_amostras(VJ.CORES_CABELO, "cor", cor_botoes)
	_rotulo("COR DA PELE")
	_amostras(VJ.PELES, "pele", pele_botoes)
	# classe
	_rotulo("CLASSE")
	classe_label = _seletor(_girar_classe)
	classe_desc = Label.new()
	classe_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	classe_desc.custom_minimum_size = Vector2(420, 0)
	classe_desc.add_theme_font_size_override("font_size", 14)
	classe_desc.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	coluna.add_child(classe_desc)
	# girar o boneco
	var giro := HBoxContainer.new()
	giro.add_theme_constant_override("separation", 8)
	coluna.add_child(giro)
	for g in [["⟲ Girar", -1.0], ["Girar ⟳", 1.0]]:
		var b := Button.new()
		b.text = g[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_girar_boneco.bind(g[1]))
		giro.add_child(b)
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 6)
	coluna.add_child(espaco)
	confirmar = Button.new()
	confirmar.custom_minimum_size = Vector2(0, 52)
	confirmar.add_theme_font_size_override("font_size", 22)
	confirmar.pressed.connect(_confirmar)
	coluna.add_child(confirmar)
	voltar = Button.new()
	voltar.text = "Voltar sem salvar"
	voltar.custom_minimum_size = Vector2(0, 40)
	voltar.pressed.connect(_voltar)
	coluna.add_child(voltar)
	visible = false


func _rotulo(texto: String) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_color_override("font_color", Tema.BRASA)
	l.add_theme_font_size_override("font_size", 14)
	coluna.add_child(l)


## ‹ texto › : devolve o rótulo do meio.
func _seletor(acao: Callable) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	coluna.add_child(h)
	var a := Button.new()
	a.text = "‹"
	a.custom_minimum_size = Vector2(52, 42)
	a.pressed.connect(acao.bind(-1))
	h.add_child(a)
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 19)
	h.add_child(l)
	var b := Button.new()
	b.text = "›"
	b.custom_minimum_size = Vector2(52, 42)
	b.pressed.connect(acao.bind(1))
	h.add_child(b)
	return l


## Fileira de quadradinhos de cor (a cor de exibição é a do dicionário, mais clara que o resultado).
func _amostras(tabela: Dictionary, campo: String, guarda: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	coluna.add_child(h)
	for id in tabela:
		var b := Button.new()
		b.custom_minimum_size = Vector2(44, 40)
		b.tooltip_text = tabela[id]["nome"]
		b.toggle_mode = true
		var c: Color = tabela[id]["cor"]
		var mostrar := Color(minf(c.r, 1.0), minf(c.g, 1.0), minf(c.b, 1.0)) * (0.85 if campo == "cor" else 1.0)
		mostrar.a = 1.0
		for estado in ["normal", "hover", "focus", "pressed", "hover_pressed"]:
			var borda: Color = Tema.BRASA_CLARA if estado in ["pressed", "hover_pressed", "focus"] else Color(0.1, 0.08, 0.07)
			b.add_theme_stylebox_override(estado, Tema.caixa(mostrar, borda, 3 if borda != Color(0.1, 0.08, 0.07) else 2, 8, Vector2(4, 4)))
		b.pressed.connect(_mudar.bind(campo, id))
		h.add_child(b)
		guarda[id] = b


# ---------------------------------------------------------------- abrir e fechar

## Abre a tela. `editar` = veio da tela principal (já tem personagem: pode voltar sem salvar).
func abrir(editar := false) -> void:
	editando = editar
	escolha = VJ.dados_da_conta() if VJ.tem_personagem() else VJ.PADRAO.duplicate()
	oficio = main.ProgressaoScript.oficio_escolhido()
	nome_edit.text = String(Save.account.get("nome", "")).strip_edges()
	titulo.text = "Editar personagem" if editar else "Crie seu personagem"
	confirmar.text = "Salvar personagem" if editar else "Criar personagem"
	voltar.visible = editar
	visible = true
	Movimento.clarear(painel)
	main.hud.visible = false
	main.camera_palco = true
	main.camera_criacao = true
	var p = main.player
	p.global_position = tela.PALCO + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	p.facing = Vector3(0, 0, 1)
	main.lobby.vitrine(true, tela.PALCO, oficio)
	_aplicar()
	confirmar.call_deferred("grab_focus")


func fechar() -> void:
	visible = false
	main.lobby.vitrine(false, tela.PALCO, oficio)
	main.camera_criacao = false


func _voltar() -> void:
	Fx.play("clique", -10.0, 0.05)
	# devolve o boneco como estava na conta
	main.player.personagem = VJ.codigo_da_conta()
	main.player.oficio = main.ProgressaoScript.oficio_escolhido()
	fechar()
	tela.mostrar()


func _confirmar() -> void:
	Fx.play("clique", -6.0, 0.05)
	Save.account["personagem"] = escolha.duplicate()
	Save.account["oficio"] = oficio
	if nome_edit.text.strip_edges() != "":
		main.lobby.definir_nome(nome_edit.text)
	Save.save_account()
	var p = main.player
	p.personagem = VJ.codigo(escolha)
	p.oficio = oficio
	main.progressao.carregar(p)
	p.apply_loadout(true)
	fechar()
	tela.mostrar()
	main.hud.toast("Personagem salvo. Bem-vindo a Vaurel, %s!" % main.lobby.nome_da_conta())


# ---------------------------------------------------------------- escolhas

func _mudar(campo: String, valor: String) -> void:
	Fx.play("clique", -12.0, 0.08)
	escolha[campo] = valor
	_aplicar()


func _girar_cabelo(passo: int) -> void:
	var ids: Array = VJ.CABELOS.keys()
	var i := ids.find(String(escolha.get("cabelo", "")))
	_mudar("cabelo", ids[(i + passo + ids.size()) % ids.size()])


func _girar_barba(passo: int) -> void:
	var ids: Array = VJ.BARBAS.keys()
	var i := ids.find(String(escolha.get("barba", "")))
	_mudar("barba", ids[(i + passo + ids.size()) % ids.size()])


## Clique num dos ofícios lado a lado atrás do personagem escolhe a classe.
func _unhandled_input(ev: InputEvent) -> void:
	if not visible or not (ev is InputEventMouseButton) or not ev.pressed or ev.button_index != MOUSE_BUTTON_LEFT:
		return
	var id: String = main.lobby.oficio_na_tela(main.camera, ev.position)
	if id == "":
		return
	get_viewport().set_input_as_handled()
	if not Save.is_unlocked(id):
		main.hud.toast("%s ainda está bloqueado. %s: %s." % [Game.OFICIOS[id]["nome"], Save.Classes.OBJETIVOS[id]["texto"], Save.Classes.falta(id)])
		return
	oficio = id
	Fx.play("clique", -12.0, 0.08)
	_aplicar()


## Só as classes liberadas.
func _classes() -> Array:
	return Save.Classes.ordem().filter(func(id): return Save.is_unlocked(id))


func _girar_classe(passo: int) -> void:
	var ids := _classes()
	var i := ids.find(oficio)
	oficio = ids[(i + passo + ids.size()) % ids.size()]
	Fx.play("clique", -12.0, 0.08)
	_aplicar()


func _girar_boneco(lado: float) -> void:
	var p = main.player
	# o corpo vira sozinho para onde `facing` aponta (player._virar_corpo)
	p.facing = p.facing.rotated(Vector3.UP, lado * PI / 4.0)


## Põe as escolhas no boneco e nos botões.
func _aplicar() -> void:
	escolha = VJ.normalizar(escolha)
	for s in sexo_botoes:
		sexo_botoes[s].set_pressed_no_signal(s == escolha["sexo"])
	for c in cor_botoes:
		cor_botoes[c].set_pressed_no_signal(c == escolha["cor"])
	for c in pele_botoes:
		pele_botoes[c].set_pressed_no_signal(c == escolha["pele"])
	cabelo_label.text = String(VJ.CABELOS[escolha["cabelo"]]["nome"])
	barba_label.text = String(VJ.BARBAS[escolha["barba"]]["nome"])
	var of: Dictionary = Game.OFICIOS[oficio]
	classe_label.text = String(of["nome"])
	classe_label.add_theme_color_override("font_color", Color(of["cor"]).lerp(Color.WHITE, 0.35))
	var bloqueadas: int = Game.OFICIOS.size() - _classes().size()
	classe_desc.text = "%s  ·  nível %d\n%s%s" % [of["papel"], main.ProgressaoScript.nivel(oficio), of["desc"], ("\n(%d classe%s abre%s com o renome)" % [bloqueadas, "" if bloqueadas == 1 else "s", "" if bloqueadas == 1 else "m"]) if bloqueadas > 0 else ""]
	main.lobby.destacar(oficio)
	var p = main.player
	p.personagem = VJ.codigo(escolha)
	p.oficio = oficio
	p.vestir(p.pele, p.cor)
