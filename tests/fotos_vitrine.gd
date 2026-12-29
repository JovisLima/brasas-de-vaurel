## Fotos das telas dos NPCs em vitrine (scripts/conversa.gd) sem montar o mapa: a cena do lobby abre as mesmas telas em
## menos de um minuto. Confere também o que o mouse, o teclado e a reabertura fazem.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##   res://tests/fotos_vitrine.tscn -- <pasta> [filtros: ivo nena moradores obras torre lugares montarias jeito] [texto=150] [idioma=en]
##   `primaria` fotografa só a ficha da arma de cada classe.
## Em inglês, escreve em <pasta>/textos.txt cada texto das telas com a tradução dele, e diz os que ficaram em português.
## Não grava nada na conta do jogador.
extends Node

const IdiomaTeste = preload("res://tests/idioma.gd")
const ArmasDeClasse = preload("res://scripts/armas_de_classe.gd")


## O mínimo de jogador que as lojas olham.
class Fregues:
	var weapon_id := "marreta_fornalha"
	var arma_b := "machado_madeira"
	var armor_id := "gibao_casca"
	var pele := "clara"
	var cor := ""
	var pintura := ""
	var capa := ""
	var oficio := "fundidor"
	var personagem := ""
	var traje := ""
	var trajes: Array = []
	var blessing_day := -1
	var peer_id := 1
	var nivel := 5

	func arma_da_classe() -> String:
		return ArmasDeClasse.de(oficio)

	func secundaria() -> String:
		return arma_b if weapon_id == arma_da_classe() else weapon_id

	func equipar(id: String) -> void:
		if id == arma_b:
			arma_b = weapon_id
			weapon_id = id
		else:
			arma_b = id

	func apply_loadout() -> void:
		pass


class Sino:
	var level := 1
	var health := 430.0
	var max_health := 600.0

	func upgrade(custo: Dictionary) -> bool:
		if not Game.pay_cost(custo):
			return false
		level += 1
		return true


class Vigia:
	var nome := "Bastião"
	var nivel := 1
	var health := 120.0
	var max_health := 140.0
	var dano := 14.0

	func ensopado() -> bool:
		return false


## A montaria que está com o jogador.
class MontariaAqui extends Node3D:
	var dono := 1
	var especie := "tartaruga"

	func e_montaria() -> bool:
		return true


var cena
var pasta := ""
var filtros: Array = []
var falhas := 0
## Texto da tela -> [como ficou em inglês, onde apareceu].
var textos := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://vitrine_temporada.json"
	Save.account_path = "user://vitrine_conta.json"
	Save.account["tutorial"] = true
	Game.settings["qualidade"] = "alta"
	var args := OS.get_cmdline_user_args()
	pasta = args[0]
	for a in args.slice(1):
		if a.contains("="):
			var v := a.get_slice("=", 1)
			Game.settings[a.get_slice("=", 0)] = int(v) if v.is_valid_int() else v
		else:
			filtros.append(a)
	Game.apply_settings()
	DirAccess.make_dir_recursive_absolute(pasta)
	cena = load("res://scenes/lobby.tscn").instantiate()
	add_child(cena)
	_run.call_deferred()


func check(ok: bool, o_que: String) -> void:
	print(("ok: " if ok else "FALHOU: ") + o_que)
	if not ok:
		falhas += 1


## Espera sem desenhar: a tela se arruma do mesmo jeito, e quem desenha é a foto.
func espera(s: float) -> void:
	RenderingServer.render_loop_enabled = false
	await get_tree().create_timer(s).timeout
	RenderingServer.render_loop_enabled = true


func quer(nome: String) -> bool:
	return filtros.is_empty() or filtros.any(func(f): return nome.begins_with(f))


func foto(nome: String) -> void:
	await espera(0.4)
	for i in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func quadro(trecho: String) -> Button:
	for b in cena.menu.list.get_children():
		if b is Button and String(b.get_meta("rotulo")).contains(trecho):
			return b
	return null


func focar(trecho: String) -> void:
	quadro(trecho).grab_focus()
	await espera(0.15)


func _run() -> void:
	await espera(1.5)
	cena.menu.close()
	cena.tela.visible = false  # a barra do lobby fica por cima dos menus
	var p := Fregues.new()
	cena.municao = load("res://scripts/municao.gd").new()
	cena.municao.main = cena
	for k in {"madeira": 33, "pedra": 25, "sal": 12, "brasa": 6, "ferro": 5, "la": 4, "couro": 2}:
		Game.stock[k] = {"madeira": 33, "pedra": 25, "sal": 12, "brasa": 6, "ferro": 5, "la": 4, "couro": 2}[k]
	Game.unlocks["arma:cajado_aprendiz"] = true
	if "primaria" in filtros:
		await _primarias(p)
	if quer("ivo"):
		await _ivo(p)
	cena.ator_rede = p
	if quer("nena"):
		await _nena(p)
	if quer("moradores"):
		await _moradores()
	if quer("obras"):
		await _obras()
	if quer("torre"):
		await _torre()
	if quer("lugares"):
		await _lugares(p)
	if quer("montarias"):
		await _montarias(p)
	if quer("jeito"):
		await _jeito(p)
	_conferir_idioma()
	print("fim: %d falhas" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


# ---------------------------------------------------------------- inglês

## Guarda os textos à vista na tela aberta, se o jogo está em inglês.
func _anotar(onde: String) -> void:
	if Game.settings.get("idioma", "pt") != "en":
		return
	for no in cena.menu.conversa.find_children("*", "Control", true, false):
		if not no.is_visible_in_tree():
			continue
		for t in [no.text if no is Label or no is Button or no is RichTextLabel else "", no.tooltip_text]:
			if t != "" and t.to_lower() != t.to_upper() and not textos.has(t):
				textos[t] = [no.atr(t), onde]


func _conferir_idioma() -> void:
	if textos.is_empty():
		return
	var leitor := IdiomaTeste.new()
	var f := FileAccess.open(pasta.path_join("textos.txt"), FileAccess.WRITE)
	for t in textos:
		var en: String = textos[t][0]
		var ficou: bool = en == t or leitor._parece_pt(en)
		f.store_line("%s%s\n    %s\n    %s" % ["?? " if ficou else "", textos[t][1], t.replace("\n", "⏎"), en.replace("\n", "⏎")])
	leitor.free()


func _ivo(p) -> void:
	cena._open_forge(p, "arma")
	await foto("ivo_01_comeco")
	await focar("Munição de gelo")
	await foto("ivo_09_municao")
	await focar("Machado de Pedra")
	await foto("ivo_02_machado_pedra")
	await focar("Lâmina do Primeiro Sino")
	await foto("ivo_03_lendaria_trancada")
	cena.menu.close()
	await espera(0.3)
	cena.oficinas["ivo"] = 3
	Game.fragments = 3
	for k in ["pedra", "sal", "brasa"]:
		Game.stock[k] = 40
	Game.unlocks["receita:racha_nevoa"] = true
	Game.unlocks["arma:tenaz_carapacu"] = true
	cena._open_forge(p, "arma")
	await espera(0.3)
	await focar("Lâmina do Primeiro Sino")
	await foto("ivo_04_lendaria")
	await focar("Presas do Eco")
	await foto("ivo_07_ficha_mais_longa")
	await focar("Âncora da Maré Funda")
	await foto("ivo_08_ficha_longa_com_custo")
	var cv = cena.menu.conversa
	if cv._ficha_rola:  # texto ampliado: a ficha não cabe, e sem mouse dá para ler o resto
		check(cv.dica.text.contains("resto da ficha"), "o rodapé diz como rolar a ficha")
		for acao in ["ui_page_down", "mira_baixo"]:
			cv.f_rol.scroll_vertical = 0
			Input.action_press(acao)
			await espera(0.3)
			Input.action_release(acao)
			check(cv.f_rol.scroll_vertical > 20, "%s rola a ficha" % acao)
	# a ficha inteira de cada arma cabe sem rolar
	for b in cena.menu.list.get_children():
		if b is Button and b.get_meta("forma") == "quadro":
			b.grab_focus()
			await espera(0.08)
			_anotar("ivo")
			_conferir_ficha("ivo")
	await focar("Montante da Caldeira")
	await foto("ivo_05_montante")
	await focar("Traje de Geada")
	await foto("ivo_06_traje")
	cena.menu.close()
	await espera(0.3)


## A primária de cada classe no balcão do Ivo, com a prévia de quem a usa.
func _primarias(p) -> void:
	for of in Game.OFICIOS:
		p.oficio = of
		p.weapon_id = ArmasDeClasse.de(of)
		cena._open_forge(p, "arma")
		await espera(0.3)
		await focar(String(Game.WEAPONS[p.weapon_id]["nome"]))
		_conferir_ficha("primaria")
		await foto("primaria_" + of)
		cena.menu.close()
		await espera(0.2)


func estoque(quanto: int) -> void:
	for k in ["madeira", "pedra", "sal", "brasa"]:
		Game.stock[k] = quanto


## A ficha à vista cabe sem rolar. Com o texto ampliado nas Opções ela pode rolar, contanto que o rodapé diga como.
func _conferir_ficha(onde: String) -> void:
	var cv = cena.menu.conversa
	if not cv.f_rol.get_v_scroll_bar().visible:
		return
	if int(Game.settings.get("texto", 100)) > 100 and cv.dica.text.contains("resto da ficha"):
		return
	check(false, "%s: a ficha de %s cabe sem rolar, ou o rodapé diz como" % [onde, cv.f_titulo.text])


## Fotografa a tela aberta e confere a ficha de cada item.
func tela(nome: String, foco := "") -> void:
	await espera(0.4)
	var cv = cena.menu.conversa
	var comeco := get_viewport().gui_get_focus_owner()
	check(comeco != null, "%s: a tela abre com o cursor em algum lugar" % nome)
	check(not cv.col_opcoes.get_v_scroll_bar().visible, "%s: os quadros cabem sem rolar" % nome)
	_anotar(nome)
	for b in cena.menu.list.get_children():
		if b is Button and b.has_meta("forma") and b.is_visible_in_tree():
			b.grab_focus()
			await espera(0.08)
			_anotar(nome)
			_conferir_ficha(nome)
	if foco != "":
		await focar(foco)
	elif comeco != null:
		comeco.grab_focus()
	await foto(nome)
	cena.menu.close()
	await espera(0.25)


func _nena(p) -> void:
	cena._open_forge(p, "armadura")
	await tela("nena_01")
	cena.oficinas["nena"] = 3
	estoque(40)
	cena._open_forge(p, "armadura")
	await tela("nena_02_nivel_3", "Manto")


func _moradores() -> void:
	estoque(12)
	var c = load("res://scripts/caravana.gd").new()
	c.main = cena
	cena.caravana = c
	cena.pistas = load("res://scripts/pistas.gd").new()
	cena.pistas.main = cena
	cena.bell = Sino.new()
	c.ofertas = [c.RAROS[4], {"tipo": "receita", "id": "racha_nevoa", "custo": {"brasa": 10, "sal": 4}}, {"tipo": "receita", "id": "couraca_brasa", "custo": {"brasa": 14, "sal": 6}}]
	cena._open_caravan()
	await tela("moradores_01_tobias", "Receita: Machado")
	cena._open_caravan()
	await tela("moradores_02_tobias_troca", "Trocar 8 pedra")
	cena._open_caravan()
	await tela("moradores_02_tobias_bronze", "Pedaço de bronze")
	cena.contract_done = true
	c.ofertas = [c.RAROS[3]]
	cena._open_caravan()
	await tela("moradores_03_tobias_contrato", "Contrato")
	var r = load("res://scripts/resgates.gd").new()
	r.main = cena
	r._falar("fia")
	await tela("moradores_04_fia")
	for id in ["quim", "tito", "bia"]:
		r._falar(id)
		await tela("moradores_05_" + id)
	cena._talk_voz()
	await tela("moradores_06_voz")
	cena._talk_pipa()
	await tela("moradores_07_pipa")
	cena._combos_pipa()
	await tela("moradores_08_combos", "Rasteira")
	cena._talk_ilda()
	await tela("moradores_09_ilda")
	var e = load("res://scripts/encontros.gd").new()
	e.main = cena
	for i in e.VIAJANTES.size():
		e.viajantes = [{"quem": i, "fala": 0}]
		e._conversar(cena.ator(), 0)
		await tela("moradores_10_viajante_%d" % i)
	for n in [c, r, e]:
		n.free()


func _obras() -> void:
	estoque(12)
	var v := Vigia.new()
	for n in [1, 2, 3]:
		v.nivel = n
		cena._open_vigias(v)
		await tela("obras_01_vigia_%d" % n)
	cena.bell = Sino.new()
	cena._open_bell()
	await tela("obras_02_sino")
	cena.bell.level = 3
	cena.bell.max_health = 1300.0
	cena._open_bell()
	await tela("obras_03_sino_no_maximo")
	cena._open_muralha()
	await tela("obras_04_muralha")
	estoque(200)
	cena.muralha_nivel = 3
	cena._open_muralha()
	await tela("obras_05_muralha_no_maximo", "Serraria")


## A tela da torre (municao.gd): uma torre sem mapa, fora da árvore.
func _torre() -> void:
	estoque(12)
	cena.avisos_obras = load("res://scripts/avisos_obras.gd").new()
	var s = load("res://scripts/structure.gd").new()
	s.kind = "torre"
	s.add_to_group("structures")
	s.max_health = 255.0
	s.health = 255.0
	s.definir_municao("comum", 0)
	cena.municao.abrir(s)
	await tela("torre_01_sem_nada", "Munição de fogo")
	Game.stock["mun_comum"] = 45
	Game.stock["mun_gelo"] = 20
	Game.stock["mun_raio"] = 60
	s.set("nivel_torre", 2)
	s.definir_municao("comum", 23)
	cena.municao.abrir(s)
	await tela("torre_02_escolher", "Munição de gelo")
	s.health = 120.0
	s.definir_municao("raio", 80)
	cena.municao.abrir(s)
	await tela("torre_03_ferida", "Consertar")
	s.free()


func _lugares(p) -> void:
	estoque(60)
	Game.stock["peixe"] = 2
	var pe = load("res://scripts/pesca.gd").new()
	pe.main = cena
	pe.abrir_cozinha(p)
	await tela("lugares_01_fogueira", "Ensopado")
	var pi = load("res://scripts/pira.gd").new()
	pi.main = cena
	pi.pontos = 210
	pi.ativas = [["vigor", 2]]
	pi.abrir()
	await tela("lugares_02_pira")
	var mi = load("res://scripts/missoes.gd").new()
	mi.main = cena
	mi.atual = {"tipo": "entregar", "quem": "Ivo Malho", "alvo": "madeira", "qtd": 32, "prog": 0, "feita": false, "brasa": 9, "extra": "sal", "extra_qtd": 4}
	mi.abrir(p)
	await tela("lugares_03_pedido_entregar")
	mi.atual = {"tipo": "cacar", "quem": "Nena Couraça", "alvo": "inimigos", "qtd": 12, "prog": 5, "feita": false, "brasa": 7, "extra": "pedra", "extra_qtd": 9}
	mi.abrir(p)
	await tela("lugares_04_pedido_cacar")
	mi.atual["feita"] = true
	mi.abrir(p)
	await tela("lugares_05_pedido_feito")
	for n in [pe, pi, mi]:
		n.free()


func _montarias(p) -> void:
	var mo = load("res://scripts/montarias.gd").new()
	mo.main = cena
	var conta: Array = Save.account.get("montarias", [])
	Save.account["montarias"] = ["tartaruga", "brasalisco", "corcel"]
	var bicho := MontariaAqui.new()
	mo.add_child(bicho)
	bicho.add_to_group("bichos")
	mo.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(mo)
	mo.abrir_estabulo(p)
	await tela("montarias_01_estabulo", "Mandar para o estábulo")
	mo.abrir_estabulo(p)
	await espera(0.3)
	await focar("Brasalisco")
	await foto("montarias_02_compara")
	await focar("Corcel-Raiz")
	await foto("montarias_03_falta_nivel")
	await focar("Draco-das-Chapadas")
	await foto("montarias_04_por_domar")
	cena.menu.close()
	Save.account["montarias"] = conta
	mo.free()


# ---------------------------------------------------------------- mouse e teclado

func _mouse(onde: Vector2, aperta: int = -1, duplo := false) -> void:
	var ev: InputEventMouse
	if aperta < 0:
		ev = InputEventMouseMotion.new()
	else:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = aperta == 1
		b.double_click = duplo
		ev = b
	ev.position = onde
	ev.global_position = onde
	get_viewport().push_input(ev, true)


func _clicar(c: Control, duplo := false) -> void:
	var onde := c.get_global_transform_with_canvas() * (c.size / 2.0)
	_mouse(onde)
	await get_tree().process_frame
	_mouse(onde, 1, duplo)
	_mouse(onde, 0)
	await espera(0.1)


func _tecla(acao: String) -> void:
	for aperta in [true, false]:
		var ev := InputEventAction.new()
		ev.action = acao
		ev.pressed = aperta
		get_viewport().push_input(ev)
	await espera(0.1)


func _jeito(p) -> void:
	var cv = cena.menu.conversa
	p.weapon_id = "machado_madeira"
	cena.oficinas["ivo"] = 1
	Game.unlocks.erase("arma:machado_pedra")
	Game.unlocks.erase("arma:martelo_pedra")
	Game.unlocks.erase("arma:lanca_sal")
	for k in ["madeira", "pedra", "sal", "brasa"]:
		Game.stock[k] = 40
	cena._open_forge(p, "arma")
	await espera(0.4)
	await _clicar(quadro("Machado de Pedra"))
	check(cena.menu.is_open and p.weapon_id == "machado_madeira" and cv.f_titulo.text == "Machado de Pedra", "um clique só escolhe e mostra a ficha")
	await _clicar(quadro("Racha-Névoa"))
	check(cv.f_titulo.text == "Machado Racha-Névoa" and not cv.f_fazer.visible, "clicar num trancado mostra a ficha, sem botão")
	await _clicar(quadro("Machado de Pedra"))
	_mouse(quadro("Martelo-Brasa").get_global_transform_with_canvas() * Vector2(40, 40))
	await espera(0.25)
	check(cv.f_titulo.text == "Martelo-Brasa", "o mouse parado num quadro mostra a ficha dele")
	_mouse(cv.f_titulo.get_global_transform_with_canvas() * Vector2(5, 5))
	await espera(0.1)
	check(cv.f_titulo.text == "Machado de Pedra", "tirar o mouse volta para o escolhido")
	await _clicar(cv.f_fazer)
	await espera(0.3)
	check(p.weapon_id == "machado_pedra" and Game.stock["madeira"] == 32, "o botão Forjar compra o escolhido")
	check(cena.menu.is_open and cv.f_titulo.text == "Machado de Pedra", "depois de comprar, a tela volta no mesmo item")
	await foto("jeito_depois_de_forjar")
	await _clicar(quadro("Martelo-Brasa"), true)
	await espera(0.3)
	check(p.weapon_id == "martelo_pedra", "dois cliques compram direto")
	quadro("Lança de Sal").grab_focus()
	await espera(0.1)
	await _tecla("ui_left")
	check(cv.f_titulo.text == "Martelo-Brasa", "a seta anda para o quadro do lado")
	await _tecla("ui_right")
	await _tecla("ui_down")
	check(get_viewport().gui_get_focus_owner().get_meta("opt")["elemento"] == "fogo" and String(cv.f_titulo.text).contains("Montante"), "a seta desce para a linha de baixo")
	await _tecla("ui_up")
	await _tecla("ui_accept")
	await espera(0.3)
	check(p.weapon_id == "lanca_sal", "Enter compra o quadro em que o teclado está")
	await _clicar(cv.adeus)
	await espera(0.3)
	check(not cena.menu.is_open, "a despedida fecha a tela")
	# os níveis lado a lado: quem sobe um segue para o próximo
	estoque(400)
	Game.stock["cinza"] = 10
	cena.bell = Sino.new()
	cena._open_bell()
	await espera(0.3)
	check(cv.f_titulo.text.contains("nível 2"), "a tela do Sino abre no próximo nível")
	await _tecla("ui_accept")
	await espera(0.3)
	check(cena.bell.level == 2 and cena.menu.is_open and cv.f_titulo.text.contains("nível 3"), "Enter sobe o Sino, e o cursor vai para o nível seguinte")
	await _clicar(quadro("(nível 1)"))
	check(cena.bell.level == 2 and cv.f_titulo.text.contains("nível 1") and not cv.f_fazer.visible, "um nível que já passou só mostra a ficha")
	await _clicar(quadro("nível 3"))
	await _clicar(cv.f_fazer)
	await espera(0.3)
	check(cena.bell.level == 3 and cv.f_titulo.text.contains("nível 3") and not cv.f_fazer.visible, "no último nível não há mais o que fazer")
	await _tecla("ui_cancel")
	await espera(0.3)
	check(not cena.menu.is_open, "Esc fecha a tela")
	# uma coisa só a fazer: o cursor começa no botão dela
	p.blessing_day = -1
	cena._talk_voz()
	await espera(0.3)
	check(cv.sozinha and get_viewport().gui_get_focus_owner() == cv.f_fazer, "com uma coisa só a fazer, o cursor começa no botão dela")
	await _tecla("ui_down")
	check(get_viewport().gui_get_focus_owner() == cv.adeus, "a seta desce do botão para a despedida")
	await _tecla("ui_up")
	check(get_viewport().gui_get_focus_owner() == cv.f_fazer, "e volta para o botão")
	await _tecla("ui_accept")
	await espera(0.3)
	check(p.blessing_day == cena.day, "Enter pede a bênção")
	cena.menu.close()
	cena._talk_voz()
	await espera(0.3)
	check(get_viewport().gui_get_focus_owner() == cv.adeus and not cv.f_fazer.visible, "já pedida, o cursor começa na despedida")
	await _tecla("ui_accept")
	await espera(0.3)
	check(not cena.menu.is_open, "e Enter sai da conversa")
	# no controle: o direcional escolhe, A faz e B sai
	Game.unlocks.erase("arma:martelo_pedra")
	cena._open_forge(p, "arma")
	await espera(0.3)
	quadro("Machado de Pedra").grab_focus()
	await _controle(JOY_BUTTON_DPAD_RIGHT)
	check(cv.f_titulo.text == "Martelo-Brasa", "o direcional do controle anda para o quadro do lado")
	check(cv.dica.text.begins_with("Direcional"), "o rodapé troca para os botões do controle")
	await _controle(JOY_BUTTON_A)
	await espera(0.3)
	check(p.weapon_id == "martelo_pedra" and cv.f_titulo.text == "Martelo-Brasa", "A compra o escolhido")
	await foto("jeito_no_controle")
	await _controle(JOY_BUTTON_B)
	await espera(0.3)
	check(not cena.menu.is_open, "B fecha a tela")


func _controle(botao: int) -> void:
	for aperta in [true, false]:
		var ev := InputEventJoypadButton.new()
		ev.button_index = botao
		ev.pressed = aperta
		Input.parse_input_event(ev)
		await espera(0.06)
