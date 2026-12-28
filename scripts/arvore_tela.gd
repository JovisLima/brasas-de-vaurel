## Árvore de habilidades desenhada no estilo dos MMORPGs: três galhos lado a lado (Combate, Classe e Vila),
## cada nó é um ícone redondo que se clica para aprender, as linhas mostram o que pede o quê e, ao passar
## o mouse (ou o cursor do controle), um quadro mostra o nome, o custo, o efeito e o que falta.
##
## Ícones: assets/interface/icones/arvore/<chave>.png, com <chave> = combate_c1..c10, vila_v1..v10,
## <classe>_o1..o10 (ex. fundidor_o3) ou <classe>_c1..c10 nas classes com galho de luta próprio (baluarte). Quem ainda
## não tem o seu usa um ícone da interface que lembra o efeito (espada = dano, coração = vida, escudo = defesa...).
## Emblema do galho: arvore/galho_combate, arvore/galho_vila, arvore/galho_<classe> e, no galho de luta próprio,
## arvore/galho_<classe>_combate. Os arquivos saem das folhas com tools/recortar_icones_arvore.py.
extends RefCounted

const Tema = preload("res://scripts/tema.gd")
const Idioma = preload("res://scripts/idioma.gd")

const LARG_COLUNA := 318.0
## Posição de cada nó dentro do galho (coluna 0–2, linha 0–5), pelo número do nó. Galhos de até 5 nós usam só
## as quatro primeiras linhas, mais espaçadas.
const GRADE := {1: Vector2(1, 0), 2: Vector2(0, 1), 3: Vector2(2, 1), 4: Vector2(0, 2), 5: Vector2(1, 3),
	6: Vector2(0, 3), 7: Vector2(2, 2.5), 8: Vector2(0, 4), 9: Vector2(2, 4), 10: Vector2(1, 5)}
const ALT_LINHA := 92.0
const ALT_LINHA_GRANDE := 82.0
const RAIO := 31.0
const RAIO_GRANDE := 37.0
## O nó cujo desenho mostra a primeira habilidade da classe (E); nas outras é o 1º. A segunda (R) é a do 3º, que a libera.
const NO_DA_PRIMEIRA := {"baluarte": "o6", "curandeira": "o6", "sineiro": "o6", "armadilheiro": "o6"}
## Ícone provisório por efeito (o primeiro efeito do nó que tiver ícone).
const ICONE_EFEITO := {"q2": "sino", "dano": "espada", "vida": "coracao", "defesa": "escudo", "vel": "mapa",
	"coleta": "madeira", "obra": "pedra", "clima": "brasa", "refeicao": "carne", "recarga": "pocao", "recarga2": "pocao",
	"carregado": "espada", "revide": "espada", "dano_chefe": "espada", "folego": "coracao", "furia_abate": "brasa",
	"estamina": "mapa", "obra_vida": "pedra", "frasco": "pocao", "defensor": "escudo", "coracao": "coracao",
	"onda_raio": "brasa", "pele_fere": "brasa", "onda_dano": "brasa", "escudo_grupo": "escudo", "pele_tempo": "armadura",
	"funda_dupla": "pedra", "chuva_alvos": "pedra", "marca_tempo": "mapa", "chuva_lenta": "pedra", "dano_marcado": "espada",
	"sal_raio": "sal", "socorro_raio": "coracao", "sal_tempo": "sal", "socorro_escudo": "escudo", "milagre": "coracao",
	"nevoa_tempo": "mapa", "pouso_raio": "pedra", "manto": "escudo", "pouso_dano": "espada", "dano_tonto": "espada",
	"sino_raio": "sino", "reparo": "pedra", "sino_tempo": "sino", "reparo_escudo": "escudo", "badalada": "sino",
	"espinho_dano": "espada", "bolso_vida": "brasa", "armadilha_dupla": "madeira", "espinho_tonto": "fio", "engenhocas": "brasa",
	"cancao_raio": "sino", "refrao_tempo": "escudo", "cancao_cura": "coracao", "refrao_dano": "espada", "hino": "sino",
	"lacos": "fio", "rede_raio": "fio", "laco_tempo": "fio", "rede_dano": "espada", "presa": "espada",
	"critico": "espada", "arco_cheio": "espada", "contragolpe": "escudo", "roubo": "coracao", "danca": "espada",
	"bloqueio": "escudo", "investida_longe": "escudo", "muralha_raio": "escudo", "investida_provoca": "sino",
	"espinhos": "escudo", "muralha_tempo": "escudo", "bola_raio": "brasa", "atravessa": "espada", "raio_saltos": "elem_raio",
	"chao_fogo": "elem_fogo", "estouro": "brasa", "eco": "brasa", "gelo_tempo": "elem_gelo", "empurra": "elem_fogo", "raio_tonto": "elem_raio",
	"conj_raio": "brasa", "gelo_largo": "elem_gelo", "conj_puxa": "brasa"}


## Ícone pintado de uma chave da árvore (null se ela ainda não tem).
static func icone(chave: String) -> Texture2D:
	return Tema.icone("arvore/" + chave)


## No Mago a primeira habilidade muda a cada uso: o nó que mostra o poder de cada elemento da Roda (mago.gd).
const NO_DA_VEZ := {"fogo": "c2", "gelo": "o8", "raio": "c4"}


## Ícone de uma das duas habilidades da classe, para a HUD e a ficha dela. `vez`: o elemento da vez, na HUD do Mago.
static func icone_habilidade(oficio: String, segunda: bool, vez: String = "") -> Texture2D:
	return icone("%s_%s" % [oficio, "o3" if segunda else String(NO_DA_VEZ.get(vez, NO_DA_PRIMEIRA.get(oficio, "o1")))])


## Emblema da classe (o do galho dela), para os cartões e telas de escolha.
static func emblema(oficio: String) -> Texture2D:
	return icone("galho_" + oficio)


## Chave do ícone de um nó (sem a pasta). `proprio`: o galho de Combate é só desta classe.
static func chave_icone(oficio: String, galho: String, id: String, proprio: bool = false) -> String:
	return "%s_%s" % [oficio if galho == "oficio" or proprio else galho, id]


static func icone_no(oficio: String, galho: String, no: Dictionary, proprio: bool = false) -> Array:
	var t := icone(chave_icone(oficio, galho, String(no["id"]), proprio))
	if t != null:
		return [t, false]
	if no.get("q2", false):
		return [Tema.icone("sino"), true]
	for k in ICONE_EFEITO:
		if no["mods"].has(k):
			return [Tema.icone(ICONE_EFEITO[k]), true]
	return [Tema.icone("brasa"), true]


## Monta a tela. Devolve [o Control com tudo, o botão que deve ganhar o foco].
## `aprender(id)` é chamado ao clicar num nó que dá para aprender; `refazer` e `voltar` nos botões de baixo. Sem
## `refazer` (Callable()), a árvore é só para ver, como na seleção de classes.
static func criar(P, oficio: String, arv: Array, nv: int, xp: int, aprender: Callable, refazer: Callable,
		pode_refazer: bool, voltar: Callable, fechar: Callable, foco: String = "") -> Array:
	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 10)
	var livres: int = P.pontos_do_nivel(nv) - P.gastos(arv)
	# cabeçalho: ofício e nível, barra de XP e pontos livres
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 16)
	raiz.add_child(topo)
	var nome := Label.new()
	nome.text = "%s  ·  nível %d" % [Game.OFICIOS[oficio]["nome"], nv]
	nome.add_theme_font_size_override("font_size", 22)
	nome.add_theme_color_override("font_color", Game.OFICIOS[oficio].get("cor", Tema.BRASA_CLARA).lightened(0.25))
	topo.add_child(nome)
	var b: Vector2i = P.barra(xp)
	var xpbar := Tema.barra(Color(1.0, 0.72, 0.3), 18.0)
	xpbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xpbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xpbar.max_value = maxi(b.y, 1)
	xpbar.value = b.x if b.y > 0 else 1
	(xpbar.get_node("Texto") as Label).text = ("%d / %d XP" % [b.x, b.y]) if b.y > 0 else "nível máximo"
	topo.add_child(xpbar)
	var pontos := Label.new()
	pontos.text = "%d ponto%s livre%s" % [livres, "" if livres == 1 else "s", "" if livres == 1 else "s"]
	pontos.add_theme_font_size_override("font_size", 20)
	pontos.add_theme_color_override("font_color", Tema.BRASA_CLARA if livres > 0 else Tema.TEXTO_APAGADO)
	var chip := PanelContainer.new()
	chip.add_theme_stylebox_override("panel", Tema.chip(Tema.BRASA if livres > 0 else Tema.TEXTO_APAGADO))
	chip.add_child(pontos)
	topo.add_child(chip)
	# os três galhos
	var area := Control.new()
	raiz.add_child(area)
	var dica := Dica.new()
	var gs: Dictionary = P.galhos(oficio)
	var maior := 0
	for g in gs:
		maior = maxi(maior, gs[g].size())
	var linha := ALT_LINHA_GRANDE if maior > 5 else ALT_LINHA
	var alt_coluna := 94.0 + (5.0 if maior > 5 else 3.0) * linha + (50.0 if maior > 5 else 42.0)
	area.custom_minimum_size = Vector2(LARG_COLUNA * 3 + 24, alt_coluna)
	var primeiro: Control = null
	var focado: Control = null
	var i := 0
	for g in ["combate", "oficio", "vila"]:
		var col := Coluna.new()
		col.cor = P.cor_galho(oficio, g)
		col.position = Vector2(i * (LARG_COLUNA + 12), 0)
		col.size = Vector2(LARG_COLUNA, alt_coluna)
		col.alt_linha = linha
		area.add_child(col)
		i += 1
		var gastos_g := 0
		var total_g := 0
		for nn in gs[g]:
			total_g += P.custo_no(nn["id"])
			if arv.has(nn["id"]):
				gastos_g += P.custo_no(nn["id"])
		col.titulo = P.nome_galho(oficio, g)
		col.contagem = "%d/%d" % [gastos_g, total_g]
		var proprio: bool = g == "combate" and P.COMBATE_PROPRIO.has(oficio)
		col.emblema = icone("galho_" + (oficio if g == "oficio" else (oficio + "_combate" if proprio else g)))
		var botoes := {}
		for nn in gs[g]:
			var id: String = nn["id"]
			var k := int(id.substr(1))
			var bt := NoBotao.new()
			bt.set_meta("no_id", id)
			bt.cor = col.cor
			bt.raio = RAIO_GRANDE if (k == gs[g].size() or nn.get("q2", false)) else RAIO
			bt.losango = nn.get("q2", false)
			bt.custo = P.custo_no(id)
			var ic: Array = icone_no(oficio, g, nn, proprio)
			bt.icone = ic[0]
			bt.provisorio = ic[1]
			bt.estado = "aprendido" if arv.has(id) else ("livre" if P.pode_aprender(oficio, arv, nv, id) else ("falta_ponto" if P.reqs_ok(arv, id) else "trancado"))
			bt.custom_minimum_size = Vector2.ONE * bt.raio * 2.0 + Vector2(8, 8)
			bt.size = bt.custom_minimum_size
			bt.position = col.centro(GRADE[k]) - bt.size / 2.0
			bt.focus_mode = Control.FOCUS_ALL
			bt.tooltip_text = ""
			if bt.estado == "livre":
				bt.set_meta("rotulo", "%s  ·  aprender %s" % [P.nome_galho(oficio, g), nn["nome"]])
				bt.pressed.connect(func(): aprender.call(id))
				if primeiro == null:
					primeiro = bt
			else:
				bt.set_meta("rotulo", nn["nome"])
				bt.pressed.connect(func(): bt.tremer())
			if id == foco:
				focado = bt
			var texto := _texto_dica(P, oficio, g, nn, arv, nv, bt.estado)
			bt.mouse_entered.connect(func(): dica.mostrar(bt, texto, col.cor))
			bt.focus_entered.connect(func(): dica.mostrar(bt, texto, col.cor))
			bt.mouse_exited.connect(func():
				if not bt.has_focus():
					dica.esconder(bt))
			bt.focus_exited.connect(func(): dica.esconder(bt))
			col.add_child(bt)
			botoes[k] = bt
		# ligações: do pré-requisito para o nó
		for nn in gs[g]:
			var k := int(String(nn["id"]).substr(1))
			for r in P.REQ[k]:
				var de: NoBotao = botoes[r]
				var para: NoBotao = botoes[k]
				var acesa := 2 if (de.estado == "aprendido" and para.estado == "aprendido") else (1 if de.estado == "aprendido" else 0)
				col.linhas.append([col.centro(GRADE[r]), col.centro(GRADE[k]), de.raio, para.raio, acesa])
	area.add_child(dica)
	if not refazer.is_valid():
		# só para ver: sem XP, pontos nem botões. O foco vai para o primeiro nó, que já mostra o que faz
		xpbar.hide()
		chip.hide()
		return [raiz, area.get_child(0).get_child(0)]
	# legenda e botões de baixo
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 12)
	raiz.add_child(baixo)
	var legenda := Label.new()
	legenda.text = Game.com_teclas("{clicar} num nó aceso para aprender. Cada nível dá 1 ponto.")
	legenda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legenda.add_theme_font_size_override("font_size", 14)
	legenda.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	baixo.add_child(legenda)
	var bref := Button.new()
	bref.text = "Refazer (uma vez por partida)" if pode_refazer else "Já refeita nesta partida"
	bref.disabled = not pode_refazer or arv.is_empty()
	bref.set_meta("rotulo", "Refazer a árvore")
	bref.pressed.connect(refazer)
	baixo.add_child(bref)
	var bvolta := Button.new()
	bvolta.text = "Voltar" if voltar.is_valid() else "Fechar"
	bvolta.custom_minimum_size = Vector2(130, 0)
	bvolta.pressed.connect(fechar)
	baixo.add_child(bvolta)
	var alvo: Control = focado if focado != null else (primeiro if primeiro != null else bvolta)
	return [raiz, alvo]


static func _texto_dica(P, oficio: String, g: String, nn: Dictionary, arv: Array, nv: int, estado: String) -> Dictionary:
	var k := int(String(nn["id"]).substr(1))
	var pede: PackedStringArray = []
	for r in P.REQ[k]:
		var rid := "%s%d" % [String(nn["id"]).substr(0, 1), r]
		if not arv.has(rid):
			pede.append(P.no(oficio, rid)["nome"])
	var situacao := ""
	match estado:
		"aprendido":
			situacao = "Aprendido"
		"livre":
			situacao = Game.com_teclas("{clicar} para aprender")
		"falta_ponto":
			var falta: int = P.custo_no(nn["id"]) - (P.pontos_do_nivel(nv) - P.gastos(arv))
			situacao = "Falta%s %d ponto%s (suba de nível)" % ["m" if falta > 1 else "", falta, "s" if falta > 1 else ""]
		_:
			situacao = "Aprenda antes: " + " e ".join(pede)
	var tipo := "Habilidade nova (tecla %s)" % Game.tecla("skill2") if nn.get("q2", false) else ("Nó final" if k == P.galhos(oficio)[g].size() else "Passiva")
	# traduzida antes de ganhar a maiúscula e o ponto (o en.po tem a frase como está na tabela)
	var desc := Idioma.t(Game.com_teclas(String(nn["desc"])))
	return {"nome": nn["nome"], "linha": "%s  ·  %s  ·  %d ponto%s" % [P.nome_galho(oficio, g), tipo, P.custo_no(nn["id"]), "" if P.custo_no(nn["id"]) == 1 else "s"],
		"desc": desc.substr(0, 1).to_upper() + desc.substr(1) + ".", "situacao": situacao, "estado": estado}


# ---------------------------------------------------------------- peças

## Um galho: fundo, título e as linhas entre os nós.
class Coluna extends Control:
	var cor := Color.WHITE
	var titulo := ""
	var contagem := ""
	var emblema: Texture2D
	## Distância entre as linhas de nós, em pixels.
	var alt_linha := 92.0
	## [de, para, raio de, raio para, acesa (0 apagada, 1 próxima, 2 aprendida)]
	var linhas: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		clip_contents = false

	func centro(grade: Vector2) -> Vector2:
		return Vector2(56 + grade.x * 103, 94 + grade.y * alt_linha)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color(0.06, 0.05, 0.065, 0.72)
		fundo.border_color = Color(cor, 0.35)
		fundo.set_border_width_all(1)
		fundo.set_corner_radius_all(12)
		draw_style_box(fundo, r)
		# brilho do galho vindo de cima
		var topo := Rect2(Vector2(1, 1), Vector2(size.x - 2, 46))
		var faixa := StyleBoxFlat.new()
		faixa.bg_color = Color(cor.darkened(0.55), 0.55)
		faixa.corner_radius_top_left = 11
		faixa.corner_radius_top_right = 11
		draw_style_box(faixa, topo)
		draw_line(Vector2(14, 47), Vector2(size.x - 14, 47), Color(cor, 0.5), 1.5)
		var fonte := get_theme_default_font()
		var x := 16.0
		if emblema != null:
			draw_texture_rect(emblema, Rect2(Vector2(10, 6), Vector2(36, 36)), false)
			x = 52.0
		draw_string(fonte, Vector2(x, 31), tr(titulo), HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 60, 19, cor.lightened(0.15))
		draw_string(fonte, Vector2(size.x - 66, 31), tr(contagem), HORIZONTAL_ALIGNMENT_RIGHT, 52, 15, Tema.TEXTO_SUAVE)
		# ligações
		for l in linhas:
			var a: Vector2 = l[0]
			var b: Vector2 = l[1]
			var dir := (b - a).normalized()
			var p0 := a + dir * (float(l[2]) + 2.0)
			var p1 := b - dir * (float(l[3]) + 2.0)
			match int(l[4]):
				2:
					draw_line(p0, p1, Color(cor, 0.35), 9.0, true)
					draw_line(p0, p1, cor.lightened(0.2), 4.0, true)
				1:
					draw_line(p0, p1, Color(0.3, 0.26, 0.24), 5.0, true)
					_tracejada(p0, p1, Color(cor, 0.85), 3.0)
				_:
					draw_line(p0, p1, Color(0.22, 0.2, 0.2), 4.0, true)

	func _tracejada(a: Vector2, b: Vector2, c: Color, w: float) -> void:
		var tam := a.distance_to(b)
		var d := (b - a) / maxf(tam, 0.01)
		var t := 0.0
		while t < tam:
			draw_line(a + d * t, a + d * minf(t + 7.0, tam), c, w, true)
			t += 12.0


## Um nó: ícone redondo (losango para a habilidade nova), anel pelo estado e o custo num selo.
class NoBotao extends Button:
	var cor := Color.WHITE
	var raio := 31.0
	var losango := false
	var custo := 1
	var icone: Texture2D
	var provisorio := false
	## aprendido, livre (dá para aprender agora), falta_ponto ou trancado
	var estado := "trancado"
	var _t := 0.0
	var _tremor := 0.0

	func _init() -> void:
		flat = true
		for s in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func tremer() -> void:
		_tremor = 0.35
		Fx.play("clique", -8.0)

	func _process(delta: float) -> void:
		_t += delta
		if _tremor > 0.0:
			_tremor = maxf(_tremor - delta, 0.0)
		if estado == "livre" or _tremor > 0.0 or has_focus() or is_hovered():
			queue_redraw()

	func _forma(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		if losango:
			for a in [0.0, 0.5, 1.0, 1.5]:
				pts.append(c + Vector2(cos(a * PI), sin(a * PI)) * r * 1.18)
		else:
			for j in 40:
				var a := TAU * j / 40.0
				pts.append(c + Vector2(cos(a), sin(a)) * r)
		return pts

	func _draw() -> void:
		var c := size / 2.0 + Vector2(sin(_tremor * 60.0) * 4.0 * _tremor, 0)
		var foco := has_focus() or is_hovered()
		var r := raio * (1.06 if foco else 1.0)
		# brilho em volta: aprendido fica aceso; o que dá para aprender pulsa
		if estado == "aprendido":
			draw_colored_polygon(_forma(c, r + 7.0), Color(cor, 0.22))
		elif estado == "livre":
			var p := 0.5 + 0.5 * sin(_t * 4.0)
			draw_colored_polygon(_forma(c, r + 6.0 + 3.0 * p), Color(Tema.BRASA, 0.18 + 0.22 * p))
		# moldura de cobre
		var aro: Color = cor if estado == "aprendido" else (Tema.BRASA_CLARA if estado == "livre" else (Color(0.55, 0.45, 0.36) if estado == "falta_ponto" else Color(0.32, 0.29, 0.28)))
		draw_colored_polygon(_forma(c, r), aro.darkened(0.35))
		draw_colored_polygon(_forma(c, r - 3.0), Color(0.13, 0.09, 0.08))
		# ícone, recortado na forma do nó (círculo, ou losango na habilidade nova)
		if icone != null:
			var mod := Color.WHITE
			if estado == "falta_ponto":
				mod = Color(0.62, 0.58, 0.55)
			elif estado == "trancado":
				mod = Color(0.32, 0.31, 0.31)
			var ri := r - 4.0
			var pts := _forma(c, ri)
			var uvs := PackedVector2Array()
			# a arte provisória já vem com moldura própria: ela entra inteira; a do nó é recortada
			var lado := ri * (2.0 if provisorio else (2.36 if losango else 2.0))
			for q in pts:
				uvs.append((q - c) / lado + Vector2(0.5, 0.5))
			if provisorio:
				draw_texture_rect(icone, Rect2(c - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false, mod)
				if estado != "trancado":
					# tingido com a cor do galho até chegar a arte do nó
					draw_texture_rect(icone, Rect2(c - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false, Color(cor, 0.18))
			else:
				draw_colored_polygon(pts, mod, uvs, icone)
		var contorno := _forma(c, r - 1.5)
		contorno.append(contorno[0])
		draw_polyline(contorno, aro.lightened(0.15) if estado != "trancado" else aro, 3.0 if (foco or estado == "aprendido") else 2.0, true)
		if foco:
			var fora := _forma(c, r + 3.5)
			fora.append(fora[0])
			draw_polyline(fora, Color(1, 0.95, 0.85, 0.9), 2.0, true)
		# selo do custo (embaixo, à direita) ou do aprendido
		var sc := c + Vector2(r * 0.72, r * 0.72)
		var fonte := get_theme_default_font()
		if estado == "aprendido":
			draw_circle(sc, 10.0, cor.darkened(0.2))
			draw_polyline(PackedVector2Array([sc + Vector2(-5, 0), sc + Vector2(-1.5, 4), sc + Vector2(5, -4)]), Color(0.1, 0.07, 0.05), 2.5, true)
		else:
			draw_circle(sc, 10.0, Color(0.1, 0.08, 0.07))
			draw_arc(sc, 10.0, 0, TAU, 20, aro, 1.5, true)
			draw_string(fonte, sc + Vector2(-5, 5.5), str(custo), HORIZONTAL_ALIGNMENT_CENTER, 10, 14, Tema.TEXTO if estado != "trancado" else Tema.TEXTO_APAGADO)
		# cadeado pequeno nos trancados
		if estado == "trancado":
			var lc := c + Vector2(-r * 0.72, r * 0.72)
			draw_circle(lc, 9.0, Color(0.1, 0.08, 0.07))
			draw_rect(Rect2(lc + Vector2(-4.5, -1), Vector2(9, 7)), Color(0.6, 0.55, 0.5))
			draw_arc(lc + Vector2(0, -1.5), 3.2, PI, TAU, 8, Color(0.6, 0.55, 0.5), 1.6)


## Quadro de detalhe que aparece ao lado do nó em foco.
class Dica extends PanelContainer:
	var _nome: Label
	var _linha: Label
	var _desc: Label
	var _sit: Label
	var _dono: Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false
		z_index = 5
		custom_minimum_size = Vector2(270, 0)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(vb)
		_nome = Label.new()
		_nome.add_theme_font_size_override("font_size", 19)
		_linha = Label.new()
		_linha.add_theme_font_size_override("font_size", 13)
		_linha.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
		_desc = Label.new()
		_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_desc.add_theme_font_size_override("font_size", 16)
		_sit = Label.new()
		_sit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_sit.add_theme_font_size_override("font_size", 14)
		for l in [_nome, _linha, _desc, _sit]:
			l.custom_minimum_size.x = 250
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(l)

	func mostrar(no: Control, t: Dictionary, cor: Color) -> void:
		_dono = no
		var s := Tema.caixa(Color(0.07, 0.055, 0.06, 0.97), Color(cor, 0.8), 2, 10, Vector2(14, 10))
		s.shadow_color = Color(0, 0, 0, 0.5)
		s.shadow_size = 10
		add_theme_stylebox_override("panel", s)
		_nome.text = t["nome"]
		_nome.add_theme_color_override("font_color", cor.lightened(0.2))
		_linha.text = t["linha"]
		_desc.text = t["desc"]
		_sit.text = t["situacao"]
		var cores := {"aprendido": cor, "livre": Tema.BRASA_CLARA, "falta_ponto": Color(0.95, 0.7, 0.45), "trancado": Color(0.75, 0.6, 0.58)}
		_sit.add_theme_color_override("font_color", cores.get(t["estado"], Tema.TEXTO))
		visible = true
		size = Vector2.ZERO
		reset_size()
		_posicionar.call_deferred()

	func _posicionar() -> void:
		if _dono == null or not is_instance_valid(_dono) or get_parent() == null:
			return
		reset_size()
		var area := get_parent() as Control
		var r := Rect2(_dono.global_position - area.global_position, _dono.size)
		var pos := Vector2(r.end.x + 10, r.position.y - 6)
		if pos.x + size.x > area.size.x:
			pos.x = r.position.x - size.x - 10
		pos.y = clampf(pos.y, 0.0, maxf(area.size.y - size.y, 0.0))
		position = pos

	func esconder(no: Control) -> void:
		if no == _dono:
			visible = false
