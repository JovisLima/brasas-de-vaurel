## Fotos das telas dos NPCs em vitrine (scripts/conversa.gd) sem montar o mapa: a cena do lobby abre as mesmas telas em
## menos de um minuto. Confere também o que o mouse, o teclado e a reabertura fazem.
## xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##   res://tests/fotos_vitrine.tscn -- <pasta> [filtros: ivo nena ...]
## Não grava nada na conta do jogador.
extends Node


## O mínimo de jogador que as lojas olham.
class Fregues:
	var weapon_id := "machado_madeira"
	var arma_b := "espada_vigia"
	var armor_id := "gibao_casca"
	var pele := "clara"
	var cor := ""
	var pintura := ""
	var capa := ""
	var oficio := "fundidor"
	var personagem := ""
	var traje := ""
	var trajes: Array = []

	func equipar(id: String) -> void:
		arma_b = weapon_id
		weapon_id = id

	func apply_loadout() -> void:
		pass


var cena
var pasta := ""
var filtros: Array = []
var falhas := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://vitrine_temporada.json"
	Save.account_path = "user://vitrine_conta.json"
	Save.account["tutorial"] = true
	Game.settings["qualidade"] = "alta"
	var args := OS.get_cmdline_user_args()
	pasta = args[0]
	filtros = Array(args.slice(1))
	DirAccess.make_dir_recursive_absolute(pasta)
	cena = load("res://scenes/lobby.tscn").instantiate()
	add_child(cena)
	_run.call_deferred()


func check(ok: bool, o_que: String) -> void:
	print(("ok: " if ok else "FALHOU: ") + o_que)
	if not ok:
		falhas += 1


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func quer(nome: String) -> bool:
	return filtros.is_empty() or filtros.any(func(f): return nome.begins_with(f))


func foto(nome: String) -> void:
	await espera(0.5)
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
	for k in {"madeira": 33, "pedra": 25, "sal": 12, "brasa": 6, "ferro": 5, "la": 4, "couro": 2}:
		Game.stock[k] = {"madeira": 33, "pedra": 25, "sal": 12, "brasa": 6, "ferro": 5, "la": 4, "couro": 2}[k]
	Game.unlocks["arma:cajado_aprendiz"] = true
	if quer("ivo"):
		await _ivo(p)
	if quer("jeito"):
		await _jeito(p)
	print("fim: %d falhas" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func _ivo(p) -> void:
	cena._open_forge(p, "arma")
	await foto("ivo_01_comeco")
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
	# a ficha inteira de cada arma cabe sem rolar
	for b in cena.menu.list.get_children():
		if b is Button and b.get_meta("forma") == "quadro":
			b.grab_focus()
			await espera(0.08)
			var rol: ScrollContainer = cena.menu.conversa.f_rol
			if rol.get_v_scroll_bar().visible:
				check(false, "a ficha de %s cabe sem rolar" % cena.menu.conversa.f_titulo.text)
	await focar("Montante da Caldeira")
	await foto("ivo_05_montante")
	await focar("Traje de Geada")
	await foto("ivo_06_traje")
	cena.menu.close()
	await espera(0.3)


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
	get_viewport().push_input(ev)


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
