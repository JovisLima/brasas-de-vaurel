## Inventário (tecla I) e Baú da Vila.
## - Inventário: o personagem em 3D como ele está agora (ofício, arma, armadura, capa), o que está
##   equipado e a mochila em quadradinhos (um por material, até Game.MOCHILA_PILHA de cada), com o peso dela.
## - Bolsa da montaria: uma coluna ao lado da mochila, para quem tem montaria. No inventário, clique num quadradinho
##   para passar o material de uma para a outra.
## - Baú da Vila (F no baú ao lado da forja): os quadradinhos do baú à esquerda e os da mochila à direita.
##   Clique num quadradinho da mochila para guardar tudo daquele material; no do baú, para pegar o quanto
##   couber. Botão direito move de 10 em 10. "Guardar tudo" esvazia a mochila no baú.
##   O baú é um só para a partida: no coop, todos veem e usam o mesmo.
## Construir, forjar e melhorar gastam primeiro da mochila e o que faltar sai do baú (game.gd).
## E, Esc ou I fecham. No coop o convidado manda o pedido ao anfitrião, que decide (main._executar_acao "bau").
extends CanvasLayer

const Movimento = preload("res://scripts/movimento.gd")
const Tema = preload("res://scripts/tema.gd")
const Previa3D = preload("res://scripts/previa_3d.gd")
const Hud = preload("res://scripts/hud.gd")
const Elementos = preload("res://scripts/elementos.gd")
const Encaixe = preload("res://scripts/encaixe.gd")

const LADO := 66.0

var main
var aberto := false
var modo := "inventario"  # inventario, bau
var _fechou_quadro := -10
var raiz: Control
var janela: PanelContainer
var titulo: Label
var sub: Label
var corpo: HBoxContainer
var previa
var equip: VBoxContainer
var grade_bau: GridContainer
var grade_mochila: GridContainer
var grade_montaria: GridContainer
var rot_bau: Label
var rot_mochila: Label
var rot_montaria: Label
var aviso_montaria: Label
var rot_peso: Label
var barra_peso: ProgressBar
var col_bau: VBoxContainer
var col_previa: VBoxContainer
var col_montaria: VBoxContainer
var bt_guardar: Button
## Só no inventário: a ordem Buscar (pets.gd).
var bt_pet: Button
var bt_montaria: Button
var dica: Label
var info: Label
var centro: CenterContainer
## Mantém a janela dentro da tela, com qualquer tamanho de texto (encaixe.gd).
var encaixe: Encaixe
## Nome do material do quadradinho em foco (teclado e controle) ou debaixo do mouse.
var nome_foco: Label
## Onde está o foco: [lado, posição]. As grades são refeitas a cada mudança no estoque e ele volta para lá.
var _foco := ["mochila", 0]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 11
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.theme = Tema.criar()
	add_child(raiz)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.03, 0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(dim)
	centro = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	janela = PanelContainer.new()
	centro.add_child(janela)
	var margem := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 14)
	janela.add_child(margem)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margem.add_child(v)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 14)
	v.add_child(topo)
	titulo = Label.new()
	titulo.add_theme_font_size_override("font_size", 30)
	titulo.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	topo.add_child(titulo)
	sub = Label.new()
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	topo.add_child(sub)
	corpo = HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 22)
	v.add_child(corpo)
	# coluna do personagem (inventário)
	col_previa = VBoxContainer.new()
	col_previa.add_theme_constant_override("separation", 8)
	corpo.add_child(col_previa)
	var moldura := PanelContainer.new()
	moldura.add_theme_stylebox_override("panel", Tema.caixa(Color(0.05, 0.045, 0.06, 0.9), Tema.BORDA, 2, 10, Vector2(4, 4)))
	col_previa.add_child(moldura)
	previa = Previa3D.new()
	previa.custom_minimum_size = Vector2(300, 380)
	moldura.add_child(previa)
	equip = VBoxContainer.new()
	equip.add_theme_constant_override("separation", 4)
	col_previa.add_child(equip)
	# coluna do baú
	col_bau = VBoxContainer.new()
	col_bau.add_theme_constant_override("separation", 8)
	corpo.add_child(col_bau)
	rot_bau = _rotulo(col_bau)
	grade_bau = GridContainer.new()
	grade_bau.columns = 8
	grade_bau.add_theme_constant_override("h_separation", 6)
	grade_bau.add_theme_constant_override("v_separation", 6)
	col_bau.add_child(grade_bau)
	# coluna da mochila
	var col_m := VBoxContainer.new()
	col_m.add_theme_constant_override("separation", 8)
	corpo.add_child(col_m)
	rot_mochila = _rotulo(col_m)
	grade_mochila = GridContainer.new()
	grade_mochila.columns = 4
	grade_mochila.add_theme_constant_override("h_separation", 6)
	grade_mochila.add_theme_constant_override("v_separation", 6)
	col_m.add_child(grade_mochila)
	rot_peso = _rotulo(col_m)
	rot_peso.add_theme_font_size_override("font_size", 16)
	barra_peso = Tema.barra(Tema.TEXTO_SUAVE, 8.0)
	barra_peso.max_value = Game.PESO_MAXIMO
	col_m.add_child(barra_peso)
	nome_foco = _rotulo(col_m)
	nome_foco.add_theme_font_size_override("font_size", 16)
	nome_foco.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	info = Label.new()
	info.add_theme_font_size_override("font_size", 15)
	info.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(LADO * 4 + 18, 0)
	col_m.add_child(info)
	bt_guardar = Button.new()
	bt_guardar.text = "Guardar tudo no baú"
	bt_guardar.add_theme_font_size_override("font_size", 18)
	bt_guardar.pressed.connect(_guardar_tudo)
	col_m.add_child(bt_guardar)
	bt_pet = Button.new()
	bt_pet.add_theme_font_size_override("font_size", 18)
	bt_pet.pressed.connect(func():
		fechar()
		main.pets.pedir_buscar())
	col_m.add_child(bt_pet)
	# coluna da montaria
	col_montaria = VBoxContainer.new()
	col_montaria.add_theme_constant_override("separation", 8)
	corpo.add_child(col_montaria)
	rot_montaria = _rotulo(col_montaria)
	grade_montaria = GridContainer.new()
	grade_montaria.columns = 3
	grade_montaria.add_theme_constant_override("h_separation", 6)
	grade_montaria.add_theme_constant_override("v_separation", 6)
	col_montaria.add_child(grade_montaria)
	aviso_montaria = Label.new()
	aviso_montaria.add_theme_font_size_override("font_size", 15)
	aviso_montaria.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	aviso_montaria.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso_montaria.custom_minimum_size = Vector2(LADO * 3 + 12, 0)
	col_montaria.add_child(aviso_montaria)
	bt_montaria = Button.new()
	bt_montaria.text = "Trocar de montaria"
	bt_montaria.add_theme_font_size_override("font_size", 16)
	bt_montaria.pressed.connect(func():
		fechar()
		main.player._pedir_montaria("trocar_montaria"))
	col_montaria.add_child(bt_montaria)
	dica = Label.new()
	dica.add_theme_font_size_override("font_size", 14)
	dica.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(dica)
	encaixe = Encaixe.new(self, raiz, janela)
	raiz.visible = false
	Game.stock_changed.connect(_atualizar)


func _rotulo(pai: Control) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", Tema.TEXTO)
	pai.add_child(l)
	return l


## Abre o inventário (I) ou o Baú da Vila.
func abrir(qual: String) -> void:
	modo = qual
	aberto = true
	Movimento.firmar(raiz)
	raiz.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	raiz.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
	raiz.visible = true
	Movimento.clarear(raiz)
	Movimento.entrar(centro)
	col_previa.visible = modo == "inventario"
	col_bau.visible = modo == "bau"
	bt_guardar.visible = modo == "bau"
	bt_pet.visible = modo == "inventario" and main.pets.quem_vai(main.player) != ""
	if modo == "inventario":
		titulo.text = "Inventário"
		var p = main.player
		sub.text = "%s  ·  nível %d" % [Game.OFICIOS[p.oficio]["nome"], int(p.nivel)]
		previa.giro = 0.35
		previa.mostrar_personagem(main._visual_de(p))
		_montar_equip()
		dica.text = Game.com_teclas("{ui_cancel} fecha" if Game.usando_controle else "{inventario}, {interact} ou {ui_cancel} fecham") + "  ·  " \
			+ (Game.com_teclas("A: passar entre a mochila e a montaria  ·  {skill}: passar 10" if Game.usando_controle else "Clique: passar entre a mochila e a montaria  ·  Botão direito: passar 10") \
				if Game.espacos_alforje(p) > 0 else "Guarde o que colheu no Baú da Vila, ao lado da forja")
	else:
		titulo.text = "Baú da Vila"
		sub.text = "um só para a partida inteira" + ("  ·  compartilhado com o grupo" if not Rede.solo() else "")
		dica.text = Game.com_teclas("A: mover tudo  ·  {skill}: mover 10  ·  {ui_cancel} fecha" if Game.usando_controle \
			else "Clique ou Enter: mover tudo  ·  Botão direito ou {skill}: mover 10  ·  {interact} ou {ui_cancel} fecham")
	_foco = ["mochila", 0]
	_atualizar()
	encaixe.ajustar()
	get_tree().paused = Rede.solo()
	Fx.play("bau" if modo == "bau" else "clique", -8.0, 0.05)


func fechar() -> void:
	if not aberto:
		return
	aberto = false
	get_viewport().gui_release_focus()
	raiz.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	raiz.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	Movimento.sair(raiz, func():
		raiz.visible = false
		previa.limpar())
	_fechou_quadro = Engine.get_process_frames()
	if not (main.menu != null and main.menu.is_open):
		get_tree().paused = false


func acabou_de_fechar() -> bool:
	return Engine.get_process_frames() - _fechou_quadro <= 2


func _unhandled_input(event: InputEvent) -> void:
	if not aberto or event is InputEventMouse:
		return
	# as teclas param na janela: o L abria o bestiário atrás dela
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("inventario") or event.is_action_pressed("pause"):
		fechar()


func _montar_equip() -> void:
	for c in equip.get_children():
		c.queue_free()
	var p = main.player
	var linhas := [
		["Elemento", Elementos.nome(p.elemento_da_mao()) if p.elemento_da_mao() != "" else "nenhum", Elementos.icone(p.elemento_da_mao())],
		["Armadura", String(Game.ARMORS[p.armor_id]["nome"]) if p.armor_id != "nenhuma" else "nenhuma", main.icone_armadura(p.armor_id) if main.has_method("icone_armadura") else "armadura"],
		["Traje", String(Game.TRAJES[p.traje]["nome"]) if Game.TRAJES.has(p.traje) else "nenhum", "escama"],
		["Vida", "%d / %d" % [int(p.health), int(p.max_health)], "coracao"],
	]
	# a da classe em cima, a outra embaixo; o Tab troca qual está na mão
	var outra: String = p.secundaria()
	for l in [["Primária", p.arma_da_classe()], ["Secundária", outra]]:
		var nome := String(Game.WEAPONS[l[1]]["nome"]) if l[1] != "" else "nenhuma"
		var marca := "" if outra == "" else "na mão" if l[1] == p.weapon_id else Game.tecla("trocar_arma")
		linhas.insert(linhas.size() - 4, [l[0], nome, main.icone_arma(l[1]) if l[1] != "" and main.has_method("icone_arma") else "espada", marca])
	for l in linhas:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var ic := Tema.icone(String(l[2]))
		if ic != null:
			var tr := TextureRect.new()
			tr.texture = ic
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(24, 24)
			h.add_child(tr)
		var a := Label.new()
		a.text = String(l[0])
		a.custom_minimum_size = Vector2(84, 0)
		a.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
		a.add_theme_font_size_override("font_size", 16)
		h.add_child(a)
		var b := Label.new()
		b.text = String(l[1])
		b.add_theme_font_size_override("font_size", 16)
		h.add_child(b)
		if l.size() > 3 and l[3] != "":
			var c := Label.new()
			c.text = String(l[3])
			c.add_theme_color_override("font_color", Tema.BRASA_CLARA)
			c.add_theme_font_size_override("font_size", 13)
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(c)
		equip.add_child(h)


func _atualizar() -> void:
	if not aberto:
		return
	var moch: Dictionary = Game.mochila(main.player)
	rot_mochila.text = "Mochila  %d / %d" % [Game.espacos_usados(main.player), Game.MOCHILA_ESPACOS]
	_preencher(grade_mochila, moch, Game.MOCHILA_ESPACOS, "mochila")
	if modo == "bau":
		rot_bau.text = "Baú  %d / %d" % [Game.espacos_bau(), Game.BAU_ESPACOS]
		_preencher(grade_bau, Game.stock, Game.BAU_ESPACOS, "bau")
	_atualizar_peso()
	_atualizar_pet()
	_atualizar_montaria()
	info.text = "Até %d de cada material por quadradinho. O que não cabe fica no chão.\nPara construir e forjar, o que faltar na mochila sai do baú." % Game.MOCHILA_PILHA
	var dono := get_viewport().gui_get_focus_owner()
	if dono == null or not raiz.is_ancestor_of(dono):
		_focar()


## Quanto a mochila pesa e o que isso faz agora.
func _atualizar_peso() -> void:
	var kg: float = Game.peso(main.player)
	var f: float = Game.fator_peso(main.player)
	var cor := Tema.TEXTO_SUAVE if f <= 0.0 else Tema.BRASA_CLARA.lerp(Color(0.95, 0.35, 0.25), f)
	rot_peso.text = "Carga  %d kg  ·  leve até %d" % [roundi(kg), int(Game.peso_leve(main.player))] if f <= 0.0 \
		else "Carga  %d kg  ·  %d%% mais lento" % [roundi(kg), maxi(1, roundi(f * Game.PESO_LENTO * 100.0))]
	rot_peso.add_theme_color_override("font_color", cor)
	barra_peso.value = kg
	barra_peso.add_theme_stylebox_override("fill", Tema.caixa(cor, cor, 0, 4, Vector2.ZERO))


func _atualizar_pet() -> void:
	if not bt_pet.visible:
		return
	var volta: float = main.pets.volta_em(main.player)
	bt_pet.disabled = volta > 0.0 or main.preparo
	bt_pet.text = "Pet a caminho: volta em %d s" % ceili(volta) if volta > 0.0 else Game.com_teclas("Mandar o pet levar ao Baú  ({buscar})")


## A coluna da montaria: os quadradinhos dela, ou por que ainda não dá para usar.
func _atualizar_montaria() -> void:
	var p = main.player
	var b = main.montarias.de(p.peer_id, true)
	var itens: Dictionary = Game.alforje(p)
	var espacos: int = Game.espacos_alforje(p)
	var usados := Game.ocupados(itens)
	bt_montaria.visible = modo == "inventario" and not main.montarias.da_conta().is_empty()
	col_montaria.visible = b != null or usados > 0 or bt_montaria.visible
	if not col_montaria.visible:
		return
	if b == null:
		rot_montaria.text = "Bolsa da montaria"
	else:
		rot_montaria.text = "%s  %d / %d" % [b.nome(), usados, espacos] if espacos > 0 else b.nome()
	_preencher(grade_montaria, itens, maxi(espacos, usados), "montaria")
	if b == null and usados <= 0:
		aviso_montaria.text = "Nenhuma montaria com você agora."
	elif b != null and espacos <= 0:
		aviso_montaria.text = "A bolsa dele se abre no nível %d desta temporada." % main.montarias.nivel_de(b.especie)
	else:
		aviso_montaria.text = "O que vai aqui não pesa em você."


## Põe o foco no quadradinho em que ele estava; se aquele lado esvaziou, no outro e, sem mais nada, em "Guardar tudo".
func _focar() -> void:
	nome_foco.text = ""
	var grades := {"bau": grade_bau, "mochila": grade_mochila, "montaria": grade_montaria}
	for grade in [grades[_foco[0]], grade_mochila, grade_bau, grade_montaria]:
		var cheios: Array = grade.get_children().filter(func(b): return not b.disabled)
		if grade.is_visible_in_tree() and not cheios.is_empty():
			cheios[mini(_foco[1], cheios.size() - 1)].grab_focus()
			return
	if bt_guardar.visible:
		bt_guardar.grab_focus()


## Ordem fixa dos materiais (a mesma do HUD) e depois o resto.
static func _ordem(itens: Dictionary) -> Array:
	var l: Array = []
	for r in Hud.RECURSOS:
		if int(itens.get(r[0], 0)) > 0:
			l.append(r[0])
	var resto: Array = []
	for k in itens:
		if int(itens[k]) > 0 and not l.has(k):
			resto.append(k)
	resto.sort()
	return l + resto


func _preencher(grade: GridContainer, itens: Dictionary, espacos: int, lado: String) -> void:
	for c in grade.get_children():
		grade.remove_child(c)
		c.queue_free()
	var ks := _ordem(itens)
	for i in espacos:
		var k: String = ks[i] if i < ks.size() else ""
		var b := _quadradinho(k, int(itens.get(k, 0)) if k != "" else 0, lado)
		grade.add_child(b)
		b.focus_entered.connect(func(): _foco = [lado, i])


static func _info(k: String) -> Array:
	for r in Hud.RECURSOS:
		if r[0] == k:
			return r
	return [k, Game.nome_material(k), Color(0.8, 0.75, 0.7)]


func _quadradinho(k: String, n: int, lado: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(LADO, LADO)
	b.focus_mode = Control.FOCUS_NONE if k == "" else Control.FOCUS_ALL
	b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	var vazio := k == ""
	b.add_theme_stylebox_override("normal", Tema.caixa(Color(0.12, 0.1, 0.1, 0.92) if not vazio else Color(0.07, 0.06, 0.07, 0.75), Tema.BORDA if not vazio else Color(0.28, 0.2, 0.15), 2, 6, Vector2(2, 2)))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color(0.2, 0.14, 0.1, 0.95), Tema.BRASA, 2, 6, Vector2(2, 2)))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Color(0.25, 0.16, 0.1, 0.95), Tema.BRASA_CLARA, 2, 6, Vector2(2, 2)))
	b.add_theme_stylebox_override("focus", Tema.caixa(Color(0.2, 0.14, 0.1, 0.95), Tema.BRASA_CLARA, 3, 6, Vector2(2, 2)))
	b.add_theme_stylebox_override("disabled", b.get_theme_stylebox("normal"))
	if vazio:
		b.disabled = true
		return b
	var r := _info(k)
	b.tooltip_text = "%s: %d" % [String(Game.NOMES_ESTOQUE.get(k, r[1])), n]
	for sinal in [b.focus_entered, b.mouse_entered]:
		sinal.connect(func(): nome_foco.text = "%s: %d" % [r[1], n])
	var ic := Tema.icone(k)
	if ic != null:
		var tr := TextureRect.new()
		tr.texture = ic
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 9
		tr.offset_top = 6
		tr.offset_right = -9
		tr.offset_bottom = -14
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
	else:
		var cr := ColorRect.new()
		cr.color = r[2]
		cr.position = Vector2(LADO * 0.3, LADO * 0.22)
		cr.size = Vector2(LADO * 0.4, LADO * 0.4)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cr)
	var q := Label.new()
	q.text = str(n)
	q.add_theme_font_size_override("font_size", 16)
	q.add_theme_color_override("font_color", Tema.TEXTO if lado == "bau" or n < Game.MOCHILA_PILHA else Tema.BRASA_CLARA)
	q.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	q.add_theme_constant_override("outline_size", 5)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	q.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	q.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	q.offset_right = -5
	q.offset_bottom = -1
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(q)
	var op := ""
	if modo == "bau":
		op = {"mochila": "guardar", "montaria": "guardar_da_montaria", "bau": "retirar"}[lado]
	elif lado == "montaria":
		op = "mochila"
	elif Game.espacos_alforje(main.player) > 0:
		op = "montaria"
	if op != "":
		b.pressed.connect(_pedir.bind(op, k, -1))
		b.gui_input.connect(func(ev: InputEvent):
			var dez: bool = ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT if ev is InputEventMouseButton else ev.is_action_pressed("skill")
			if dez:
				b.accept_event()
				_pedir(op, k, 10))
	return b


func _guardar_tudo() -> void:
	_pedir("guardar_tudo", "", -1)


## Solo e anfitrião fazem na hora; o convidado pede ao anfitrião.
func _pedir(op: String, k: String, qtd: int) -> void:
	Fx.play("clique", -10.0, 0.05)
	var entre_bolsas := modo == "inventario"
	if Rede.cliente():
		Rede.acao.rpc_id(1, "bolsa" if entre_bolsas else "bau", [op, k, qtd])
	elif entre_bolsas:
		main.operar_bolsa(main.player, op, k, qtd)
	else:
		main.operar_bau(main.player, op, k, qtd)
