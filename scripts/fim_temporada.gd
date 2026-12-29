## Tela do fim da temporada (ganha ou perdida, solo e coop; cada computador mostra a sua).
## Abre por cima do jogo alguns segundos depois do fim, com animação que dá para pular (clique ou tecla):
## 1. o título (Vitória / O Sino se apagou), a noite e os colossos;
## 2. o XP da partida contando e a barra do nível da sua classe subindo desde o 1, com o sino a cada nível novo;
## 3. de onde veio o XP (coleta, obras, aliados, fim da temporada e o resto);
## 4. o que foi conquistado (conquistas, mascote, título de renome, Lascas de Sino, destaques do grupo);
## 5. o que ficou liberado para a próxima (classes, cores, modificadores, dificuldades, peças da loja) e quais são os
##    próximos desbloqueios. O nível e a árvore são da partida: a próxima começa do nível 1.
## Para isso guarda uma "foto" da conta quando a temporada começa (renome, Lascas, conquistas, mascotes, classes) e
## compara no fim. O resumo vai junto do diário na conta, para rever pelo lobby (Carreira).
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")
const Progressao = preload("res://scripts/progressao.gd")
const DiarioScript = preload("res://scripts/diario.gd")
const Encaixe = preload("res://scripts/encaixe.gd")
const Visuais = preload("res://scripts/visuais.gd")

## Segundos até a barra começar a encher.
const INICIO_BARRA := 0.9
## Intervalo entre os itens que aparecem depois da barra.
const ENTRE_ITENS := 0.22
## Quanto cada toque para cima ou para baixo rola a tela, quando ela não cabe inteira.
const PASSO_ROLAGEM := 70

var main
## Diário (para o texto completo).
var diario
## Foto da conta no começo da temporada ({} = ainda não tirou).
var inicio: Dictionary = {}
var aberta := false

var _pacote: Dictionary = {}
var _meu: Dictionary = {}
var _voltar: Callable
var _chegou := false
var _t := 0.0
## Até quando (ms) tudo o que se aperta só pula a animação: a tela abre sozinha, e ainda pode ser um golpe da luta.
var _calma_ate := 0
var _fim_anim := 0.0
var _dur_barra := 1.0
var _nivel_mostrado := 0
var _tique := 0.0
var _itens: Array = []  # [Control, quando aparece]

var raiz: Control
var painel: PanelContainer
var titulo: Label
var sub: Label
var oficio_l: Label
var nivel_l: Label
var barra: ProgressBar
var barra_txt: Label
var brilho: ColorRect
var xp_l: Label
var pontos_l: Label
var fontes: VBoxContainer
var conquistado: VBoxContainer
var liberado: VBoxContainer
var grupo_caixa: VBoxContainer
var grupo: GridContainer
var botoes: HBoxContainer
var dica: Label
var _fechou := -10  # quadro em que fechou
## O miolo da tela rola quando não cabe; o título e os botões ficam sempre à vista (encaixe.gd).
var rolagem: ScrollContainer
var encaixe: Encaixe


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar()
	raiz.visible = false


# ---------------------------------------------------------------- foto da conta

func _process(delta: float) -> void:
	if main != null and inicio.is_empty() and main.state == "playing" and not main.preparo and main.player != null:
		tirar_foto()
	if aberta:
		_animar(delta)


## Guarda como a conta estava no começo da temporada.
func tirar_foto() -> void:
	inicio = {
		"renome": Save.renome(), "titulo": Save.nivel_renome(),
		"lascas": int(Save.account.get("lascas", 0)),
		"conquistas": Array(Save.account.get("conquistas", [])).duplicate(),
		"mascotes": Array(Save.account.get("mascotes", [])).duplicate(),
		"essencias": Dictionary(Save.account.get("essencias", {})).duplicate(),
		"montarias": Array(Save.account.get("montarias", [])).duplicate(),
		"classes": Array(Save.account.get("classes", [])).duplicate(),
	}


## Compara a foto com a conta agora e monta o resumo deste computador.
func resumo_agora() -> Dictionary:
	# a classe é a que está jogando agora (no convidado ela chega do anfitrião depois do começo)
	var of := String(main.player.oficio) if main != null and main.player != null else Progressao.oficio_escolhido()
	var r := {
		"oficio": of,
		"xp_ini": 0, "xp_fim": Progressao.xp_de(of),
		"renome_ini": int(inicio.get("renome", Save.renome())), "renome_fim": Save.renome(),
		"titulo_ini": int(inicio.get("titulo", Save.nivel_renome())), "titulo_fim": Save.nivel_renome(),
		"lascas": int(Save.account.get("lascas", 0)) - int(inicio.get("lascas", Save.account.get("lascas", 0))),
		"conquistas": [], "mascotes": [], "classes": [], "essencias": {}, "montarias": [],
	}
	for c in Save.account.get("classes", []):
		if not Array(inicio.get("classes", [])).has(c):
			r["classes"].append(String(c))
	for c in Save.account.get("conquistas", []):
		if not Array(inicio.get("conquistas", [])).has(c):
			r["conquistas"].append(String(c))
	for m in Save.account.get("mascotes", []):
		if not Array(inicio.get("mascotes", [])).has(m):
			r["mascotes"].append(String(m))
	var tinha: Dictionary = inicio.get("essencias", {})
	for id in Dictionary(Save.account.get("essencias", {})):
		var agora := int(Save.account["essencias"][id])
		if agora > int(tinha.get(id, 0)):
			r["essencias"][id] = [agora - int(tinha.get(id, 0)), agora]
	for esp in Save.account.get("montarias", []):
		if not Array(inicio.get("montarias", [])).has(esp):
			r["montarias"].append(String(esp))
	return r


# ---------------------------------------------------------------- abrir e fechar

## Põe no pacote o resumo deste jogador e guarda na conta. Só na partida: é ela que sabe como a conta estava no começo.
func guardar_meu(pacote: Dictionary) -> void:
	if pacote.has("meu") or inicio.is_empty():
		return
	pacote["meu"] = resumo_agora()
	Save.account["ultimo_diario"] = pacote
	Save.save_account()


## Abre a tela. `voltar` válido = no lobby: só revendo, sem animação longa, ou `chegou` agora da partida que acabou.
func abrir(pacote: Dictionary, voltar: Callable = Callable(), chegou: bool = false) -> void:
	_pacote = pacote
	_voltar = voltar
	_chegou = chegou
	if not voltar.is_valid():
		guardar_meu(pacote)
	_meu = Dictionary(pacote.get("meu", {}))
	_preencher()
	aberta = true
	raiz.visible = true
	var animada := chegou or not voltar.is_valid()
	_t = 0.0 if animada else 0.35
	_calma_ate = Time.get_ticks_msec() + 1000 if animada else 0
	_nivel_mostrado = Progressao.nivel_de_xp(int(_meu.get("xp_ini", 0)))
	painel.modulate.a = 0.0
	rolagem.scroll_vertical = 0
	encaixe.ajustar()
	Fx.play("sino", 0.0 if bool(pacote.get("venceu", false)) else -6.0, 0.0, 1.0 if bool(pacote.get("venceu", false)) else 0.8)
	_animar(0.0)
	_focar.call_deferred()


func _focar() -> void:
	if botoes.get_child_count() > 0:
		(botoes.get_child(0) as Button).grab_focus()


func fechar() -> void:
	aberta = false
	raiz.visible = false
	_fechou = Engine.get_process_frames()


## Aberta, ou fechada agora mesmo: a tecla que a fechou não vale também para o jogo atrás dela (o Enter recomeça a partida).
func na_frente() -> bool:
	return aberta or Engine.get_process_frames() - _fechou <= 2


func pular() -> void:
	_t = maxf(_t, _fim_anim)


func animando() -> bool:
	return aberta and _t < _fim_anim


func _input(event: InputEvent) -> void:
	if not aberta:
		return
	var apertou: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed) \
		or (event is InputEventJoypadButton and event.pressed)
	if apertou and (animando() or Time.get_ticks_msec() < _calma_ate):
		pular()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_acao_voltar()
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_up", true):
		# os botões ficam lado a lado: para cima e para baixo servem para rolar
		rolagem.scroll_vertical += PASSO_ROLAGEM if event.is_action("ui_down") else -PASSO_ROLAGEM
		get_viewport().set_input_as_handled()


func _acao_voltar() -> void:
	fechar()
	if _voltar.is_valid():
		_voltar.call()


func _jogar_de_novo() -> void:
	fechar()
	main._restart()


func _ao_lobby() -> void:
	fechar()
	main._ao_lobby()


func _diario_completo() -> void:
	raiz.visible = false
	aberta = false
	main.menu.open("Diário da Temporada", DiarioScript.texto(_pacote), [main._opt("Voltar", true, reabrir)], false)


func reabrir() -> void:
	aberta = true
	raiz.visible = true
	_t = _fim_anim
	_focar.call_deferred()


# ---------------------------------------------------------------- conteúdo

func _preencher() -> void:
	var venceu := bool(_pacote.get("venceu", false))
	titulo.text = "VITÓRIA!" if venceu else "O SINO SE APAGOU"
	titulo.add_theme_color_override("font_color", Tema.BRASA_CLARA if venceu else Color(0.75, 0.78, 0.9))
	var partes: Array = []
	partes.append("Noite %d" % int(_pacote.get("noites", 0)))
	partes.append("%d colosso%s derrubado%s" % [int(_pacote.get("colossos", 0)), "" if int(_pacote.get("colossos", 0)) == 1 else "s", "" if int(_pacote.get("colossos", 0)) == 1 else "s"])
	var dif := String(_pacote.get("dificuldade", ""))
	if Game.DIFICULDADES.has(dif):
		partes.append(String(Game.DIFICULDADES[dif]["nome"]))
	if bool(_pacote.get("sem_fim", false)):
		partes.append("Modo Sem Fim")
	var jog: Array = _pacote.get("jogadores", [])
	if jog.size() > 1:
		partes.append("%d jogadores" % jog.size())
	sub.text = "  ·  ".join(partes)

	# personagem
	var meu_j := _meu_jogador()
	var of := String(_meu.get("oficio", meu_j.get("oficio", Save.Classes.PADRAO)))
	oficio_l.text = String(Game.OFICIOS.get(of, {"nome": of})["nome"])
	if _meu.is_empty():
		var xp_agora := Progressao.xp_de(of)
		_meu = {"oficio": of, "xp_ini": maxi(0, xp_agora - int(meu_j.get("xp", 0))), "xp_fim": xp_agora}
	var ganho := int(_meu["xp_fim"]) - int(_meu["xp_ini"])
	var niveis := Progressao.nivel_de_xp(int(_meu["xp_fim"])) - Progressao.nivel_de_xp(int(_meu["xp_ini"]))
	_dur_barra = clampf(1.0 + 0.6 * niveis + ganho / 2500.0, 1.2, 5.0) if ganho > 0 else 0.4

	# de onde veio
	_limpar(fontes)
	for f in fontes_do_xp(_pacote, meu_j, ganho):
		fontes.add_child(_linha_fonte(f[0], f[1]))

	# conquistado e liberado
	_itens.clear()
	_limpar(conquistado)
	_limpar(liberado)
	var conq := conquistas_da_temporada(_pacote, _meu)
	if String(_pacote.get("linha", "")) != "":
		conq.append(["★", String(_pacote["linha"]), Tema.BRASA_CLARA])
	for it in conq:
		_add_item(conquistado, it)
	if conq.is_empty():
		_add_item(conquistado, ["", "Nada novo desta vez. A próxima temporada é sua!", Tema.TEXTO_APAGADO])
	var lib := liberados(_meu)
	for it in lib:
		_add_item(liberado, it)

	# grupo
	_limpar(grupo)
	grupo_caixa.visible = jog.size() > 1
	if jog.size() > 1:
		for txt in ["Jogador", "Classe", "XP", "Abates", "Dano", "Coleta"]:
			_celula(txt, 14, Tema.TEXTO_APAGADO)
		for j in jog:
			var e: Dictionary = j.get("est", {})
			_celula(String(j.get("nome", "?")), 16, Tema.TEXTO)
			_celula(String(Game.OFICIOS.get(String(j.get("oficio", "")), {"nome": "?"})["nome"]), 16, Tema.TEXTO_SUAVE)
			_celula("+%d" % int(j.get("xp", 0)), 16, Tema.BRASA_CLARA)
			for k in ["abates", "dano", "coleta"]:
				_celula(str(int(e.get(k, 0))), 16, Tema.TEXTO_SUAVE)

	# quando cada item aparece
	var t0 := INICIO_BARRA + _dur_barra + 0.3
	var i := 0
	for c in fontes.get_children():
		_itens.append([c, t0 + i * 0.12])
		i += 1
	t0 += i * 0.12 + 0.2
	i = 0
	for box in [conquistado, liberado]:
		for c in box.get_children():
			_itens.append([c, t0 + i * ENTRE_ITENS])
			i += 1
	if grupo_caixa.visible:
		_itens.append([grupo_caixa, t0 + i * ENTRE_ITENS])
		i += 1
	_fim_anim = t0 + i * ENTRE_ITENS + 0.3

	dica.text = Game.com_teclas("{qualquer} para pular")  # agora, e não ao montar: o jogador pode ter pegado o controle depois
	# botões
	_limpar(botoes)
	if _voltar.is_valid():
		_botao("Continuar" if _chegou else "Voltar", _acao_voltar)
		_botao("Diário completo", _diario_completo)
	else:
		if not Rede.cliente() and main.state != "playing":
			_botao("Jogar de novo", _jogar_de_novo)
		if main.state != "playing":
			_botao("Voltar ao lobby", _ao_lobby)
		_botao("Diário completo", _diario_completo)
		_botao("Fechar", fechar)


func _meu_jogador() -> Dictionary:
	var jog: Array = _pacote.get("jogadores", [])
	var eu := int(_pacote.get("meu_peer", Rede.meu_id()))
	for j in jog:
		if int(j.get("peer", -1)) == eu:
			return j
	return jog[0] if jog.size() > 0 else {}


## [[texto, xp]] de onde veio o XP. O que não dá para separar vai para "Caça, pedidos e o resto".
static func fontes_do_xp(pacote: Dictionary, meu_j: Dictionary, ganho: int) -> Array:
	var e: Dictionary = meu_j.get("est", {})
	var jog: Array = pacote.get("jogadores", [])
	var m := float(Game.DIFICULDADES.get(String(pacote.get("dificuldade", "")), {"xp": 1.0})["xp"])
	var r: Array = []
	var soma := 0
	for f in [["coleta", "Coleta (%d materiais)"], ["obras", "Construções (%d)"], ["salvos", "Aliados levantados (%d)"]]:
		var n := int(e.get(f[0], 0))
		var x := int(round(n * int(Progressao.XP[f[0]]) * m))
		if n > 0 and x > 0:
			r.append([String(f[1]) % n, x])
			soma += x
	var bonus := int(pacote.get("bonus_fim", 0))
	if bonus > 0:
		r.append(["Fim da temporada (noites, colossos%s)" % (" e vitória" if bool(pacote.get("venceu", false)) else ""), bonus])
		soma += bonus
	if ganho - soma > 0:
		r.append(["Caça, colossos, pedidos, Fenda e o resto", ganho - soma])
	elif ganho > 0 and soma > ganho and not r.is_empty():
		# arredondamentos: ajusta a última linha para a soma bater
		r[r.size() - 1][1] = maxi(0, int(r[r.size() - 1][1]) - (soma - ganho))
	if jog.size() > 1 and r.is_empty() and ganho <= 0:
		r.append(["Nenhum XP nesta temporada", 0])
	return r


## [[ícone, texto, cor]] do que foi conquistado.
static func conquistas_da_temporada(pacote: Dictionary, meu: Dictionary) -> Array:
	var r: Array = []
	var ConqScript = load("res://scripts/conquistas.gd")
	for id in meu.get("conquistas", []):
		if ConqScript.LISTA.has(id):
			var nome_c := String(ConqScript.LISTA[id][0])
			var tit_c := String(ConqScript.LISTA[id][2])
			r.append(["escudo", ("Conquista e título: %s" % nome_c) if nome_c == tit_c else ("Conquista: %s (título \"%s\")" % [nome_c, tit_c]), Tema.BRASA_CLARA])
		for v in Visuais.premios(id):
			r.append(["armadura", "Visual novo: %s" % Visuais.item(v)["nome"], Tema.BRASA_CLARA])
	var MascScript = load("res://scripts/mascotes.gd")
	for id in meu.get("mascotes", []):
		if MascScript.MASCOTES.has(id):
			r.append(["coracao", "Mascote raro: %s!" % MascScript.MASCOTES[id]["nome"], Color(0.8, 0.75, 1.0)])
	for id in Dictionary(meu.get("essencias", {})):
		if MascScript.MASCOTES.has(id):
			var e: Array = meu["essencias"][id]
			r.append(["coracao", "Essências de %s: +%d (%d de %d)" % [MascScript.MASCOTES[id]["nome"], int(e[0]), int(e[1]), MascScript.COMPLETO], Color(0.8, 0.75, 1.0)])
	for esp in meu.get("montarias", []):
		if MascScript.Montarias.especie_de_montaria(esp):
			r.append(["coracao", "Montaria nova na conta: %s" % MascScript.Montarias.BichoScript.ESPECIES[esp]["nome"], Color(0.8, 0.75, 1.0)])
	if int(meu.get("titulo_fim", 0)) > int(meu.get("titulo_ini", 0)):
		var t: Dictionary = Save.RENOME[int(meu["titulo_fim"]) - 1]
		var novo := "Novo título de renome: %s" % t["titulo"]
		if t["enfeite"] != "":
			novo = "Novo título de renome: %s (na vila: %s)" % [t["titulo"], t["enfeite"]]
		r.append(["sino", novo, Tema.BRASA_CLARA])
	var col := int(pacote.get("colossos", 0))
	if col > 0:
		r.append(["espada", "%d colosso%s derrubado%s" % [col, "" if col == 1 else "s", "" if col == 1 else "s"], Tema.TEXTO])
	var lascas := int(meu.get("lascas", 0))
	if lascas > 0:
		r.append(["brasa", "+%d Lascas de Sino para a Loja de Vaurel" % lascas, Tema.TEXTO])
	for d in DiarioScript.destaques(pacote):
		r.append(["", "★ %s: %s (%d)" % [d[0], d[1], int(d[2])], Tema.TEXTO_SUAVE])
	return r


## [[ícone, texto, cor]] do que ficou liberado e do próximo desbloqueio.
static func liberados(meu: Dictionary) -> Array:
	var r: Array = []
	var ri := int(meu.get("renome_ini", 0))
	var rf := int(meu.get("renome_fim", ri))
	for id in meu.get("classes", []):
		if Game.OFICIOS.has(id):
			r.append(["escudo", "Classe nova: %s (%s)" % [Game.OFICIOS[id]["nome"], Game.OFICIOS[id]["papel"]], Tema.BRASA_CLARA])
	for u in Save.UNLOCKS:
		var c := int(u["custo"])
		if c > ri and c <= rf:
			r.append(["mapa", String(u["nome"]), Tema.BRASA_CLARA])
	for id in Game.DIFICULDADES:
		var c := int(Game.DIFICULDADES[id]["libera"])
		if c > ri and c <= rf:
			r.append(["mapa", "Dificuldade: %s" % Game.DIFICULDADES[id]["nome"], Tema.BRASA_CLARA])
	var ti := int(meu.get("titulo_ini", 0))
	var tf := int(meu.get("titulo_fim", ti))
	if tf > ti:
		for d in [Game.CAPAS, Game.PINTURAS, Visuais.CONJUNTOS, Visuais.ARMAS]:
			for id in d:
				var tr := int(d[id].get("renome", 0))  # sem "renome": prêmio de conquista, não se vende
				if tr > ti and tr <= tf:
					r.append(["armadura", "Na loja: %s" % d[id]["nome"], Tema.TEXTO])
	# próximos desbloqueios: a classe mais perto de sair e a próxima recompensa do renome
	var classe: String = Save.Classes.proxima()
	if classe != "":
		r.append([String(Save.Classes.OBJETIVOS[classe]["icone"]), "Próxima classe: %s (%s)" % [Game.OFICIOS[classe]["nome"], Save.Classes.falta(classe)], Tema.TEXTO_SUAVE])
	var prox := {}
	for u in Save.UNLOCKS:
		if int(u["custo"]) > rf:
			prox = u
			break
	if not prox.is_empty():
		var falta := int(prox["custo"]) - rf
		r.append(["", "Próximo: %s (falta%s %d nível%s de renome)" % [prox["nome"], "" if falta == 1 else "m", falta, "" if falta == 1 else "s"], Tema.TEXTO_SUAVE])
	elif r.is_empty():
		r.append(["", "Tudo liberado. Agora é pelo renome!", Tema.TEXTO_SUAVE])
	return r


# ---------------------------------------------------------------- animação

func _animar(delta: float) -> void:
	_t += delta
	painel.modulate.a = clampf(_t / 0.35, 0.0, 1.0)
	var s := 0.94 + 0.06 * clampf(_t / 0.35, 0.0, 1.0)
	painel.scale = Vector2(s, s)
	painel.pivot_offset = painel.size * 0.5
	# barra
	var k := clampf((_t - INICIO_BARRA) / _dur_barra, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 2.2)
	var xi := int(_meu.get("xp_ini", 0))
	var xf := int(_meu.get("xp_fim", xi))
	var xp := int(round(lerpf(xi, xf, k)))
	_mostrar_xp(xp, xp - xi)
	if k > 0.0 and k < 1.0:
		_tique -= delta
		if _tique <= 0.0:
			_tique = 0.075
			Fx.play("clique", -22.0, 0.0, 0.9 + 0.5 * k)
	brilho.modulate.a = move_toward(brilho.modulate.a, 0.0, delta * 2.5)
	nivel_l.scale = nivel_l.scale.move_toward(Vector2.ONE, delta * 2.0)
	# itens
	for it in _itens:
		var c = it[0]
		if not is_instance_valid(c):
			continue
		var a := clampf((_t - float(it[1])) / 0.25, 0.0, 1.0)
		if a > 0.0 and c.modulate.a <= 0.0 and delta > 0.0 and _t < _fim_anim + 0.3:
			Fx.play("clique", -14.0, 0.05, 1.3)
			if _t < _fim_anim:
				rolagem.ensure_control_visible(c)  # quem pula a animação fica no começo da lista
		c.modulate.a = a
	dica.modulate.a = 1.0 if animando() else 0.0


func _mostrar_xp(xp: int, ganho: int) -> void:
	var nv := Progressao.nivel_de_xp(xp)
	if nv > _nivel_mostrado:
		_nivel_mostrado = nv
		if raiz.visible and _t > 0.05:
			_subiu_nivel()
	nivel_l.text = "Nível %d" % nv
	var b := Progressao.barra(xp)
	if b.y > 0:
		barra.max_value = b.y
		barra.value = b.x
		barra_txt.text = "%d / %d XP" % [b.x, b.y]
	else:
		barra.max_value = 1
		barra.value = 1
		barra_txt.text = "nível máximo"
	xp_l.text = "+%d XP" % maxi(0, ganho)
	var ni := Progressao.nivel_de_xp(int(_meu.get("xp_ini", 0)))
	var pts := Progressao.pontos_do_nivel(nv) - Progressao.pontos_do_nivel(ni)
	var subiu := nv - ni
	pontos_l.text = ("+%d níve%s  ·  +%d ponto%s na árvore" % [subiu, "l" if subiu == 1 else "is", pts, "" if pts == 1 else "s"]) if subiu > 0 else ""


func _subiu_nivel() -> void:
	Fx.play("sino", -3.0, 0.0, 1.15)
	brilho.modulate.a = 1.0
	nivel_l.pivot_offset = nivel_l.size * 0.5
	nivel_l.scale = Vector2(1.45, 1.45)


# ---------------------------------------------------------------- montagem

func _montar() -> void:
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.theme = Tema.criar()
	raiz.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(raiz)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.03, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(dim)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	painel = PanelContainer.new()
	painel.custom_minimum_size = Vector2(1020, 0)
	centro.add_child(painel)
	var mg := MarginContainer.new()
	for lado in ["left", "right"]:
		mg.add_theme_constant_override("margin_" + lado, 34)
	for lado in ["top", "bottom"]:
		mg.add_theme_constant_override("margin_" + lado, 22)
	painel.add_child(mg)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	mg.add_child(vb)

	titulo = _rotulo("", 46, Tema.BRASA_CLARA)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_outline_color", Color(0.25, 0.08, 0.02))
	titulo.add_theme_constant_override("outline_size", 10)
	vb.add_child(titulo)
	sub = _rotulo("", 18, Tema.TEXTO_SUAVE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	vb.add_child(_divisor())

	rolagem = ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(rolagem)
	var colunas := HBoxContainer.new()
	colunas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colunas.add_theme_constant_override("separation", 36)
	rolagem.add_child(colunas)

	# coluna do personagem
	var esq := VBoxContainer.new()
	esq.custom_minimum_size = Vector2(470, 0)
	esq.add_theme_constant_override("separation", 8)
	colunas.add_child(esq)
	esq.add_child(_cabecalho("SEU PERSONAGEM"))
	var linha := HBoxContainer.new()
	esq.add_child(linha)
	oficio_l = _rotulo("", 26, Tema.TEXTO)
	oficio_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(oficio_l)
	nivel_l = _rotulo("", 28, Tema.BRASA_CLARA)
	nivel_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	nivel_l.add_theme_constant_override("outline_size", 6)
	linha.add_child(nivel_l)
	var caixa_barra := Control.new()
	caixa_barra.custom_minimum_size = Vector2(470, 26)
	esq.add_child(caixa_barra)
	barra = Tema.barra(Tema.BRASA, 26.0)
	barra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caixa_barra.add_child(barra)
	barra_txt = barra.get_node("Texto")
	barra_txt.add_theme_font_size_override("font_size", 15)
	brilho = ColorRect.new()
	brilho.color = Color(1.0, 0.85, 0.5, 0.55)
	brilho.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brilho.modulate.a = 0.0
	caixa_barra.add_child(brilho)
	var linha2 := HBoxContainer.new()
	esq.add_child(linha2)
	xp_l = _rotulo("", 24, Tema.BRASA)
	xp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha2.add_child(xp_l)
	pontos_l = _rotulo("", 17, Color(0.6, 0.9, 0.55))
	linha2.add_child(pontos_l)
	esq.add_child(_cabecalho("DE ONDE VEIO O XP"))
	fontes = VBoxContainer.new()
	fontes.add_theme_constant_override("separation", 2)
	esq.add_child(fontes)
	# o grupo (coop) fica embaixo, no espaço que sobra ao lado das conquistas
	grupo_caixa = VBoxContainer.new()
	grupo_caixa.add_theme_constant_override("separation", 4)
	esq.add_child(grupo_caixa)
	grupo_caixa.add_child(_cabecalho("O GRUPO"))
	grupo = GridContainer.new()
	grupo.columns = 6
	grupo.add_theme_constant_override("h_separation", 12)
	grupo.add_theme_constant_override("v_separation", 2)
	grupo_caixa.add_child(grupo)

	# coluna do que ganhou
	var dir := VBoxContainer.new()
	dir.custom_minimum_size = Vector2(440, 0)
	dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dir.add_theme_constant_override("separation", 6)
	colunas.add_child(dir)
	dir.add_child(_cabecalho("CONQUISTADO NESTA TEMPORADA"))
	conquistado = VBoxContainer.new()
	conquistado.add_theme_constant_override("separation", 4)
	dir.add_child(conquistado)
	var esp := Control.new()
	esp.custom_minimum_size = Vector2(0, 8)
	dir.add_child(esp)
	dir.add_child(_cabecalho("LIBERADO PARA A PRÓXIMA"))
	liberado = VBoxContainer.new()
	liberado.add_theme_constant_override("separation", 4)
	dir.add_child(liberado)

	vb.add_child(_divisor())
	botoes = HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 16)
	vb.add_child(botoes)
	dica = _rotulo("", 13, Tema.TEXTO_APAGADO)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(dica)
	encaixe = Encaixe.new(self, raiz, painel, rolagem)


## Tira os filhos já (para a lista nova não contar os velhos) e solta da memória.
func _limpar(no: Node) -> void:
	for c in no.get_children():
		no.remove_child(c)
		c.queue_free()


func _rotulo(texto: String, tam: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	return l


## Casa da tabela do grupo: o nome e a classe à esquerda, os números à direita.
func _celula(texto: String, tam: int, cor: Color) -> void:
	var l := _rotulo(texto, tam, cor)
	if grupo.get_child_count() % grupo.columns >= 2:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	elif grupo.get_child_count() % grupo.columns == 0:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grupo.add_child(l)


func _cabecalho(texto: String) -> Label:
	var l := _rotulo(texto, 14, Tema.BRASA)
	return l


func _divisor() -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(Tema.BORDA, 0.6)
	c.custom_minimum_size = Vector2(0, 2)
	return c


func _linha_fonte(texto: String, xp: int) -> Control:
	var h := HBoxContainer.new()
	h.modulate.a = 0.0
	var l := _rotulo(texto, 16, Tema.TEXTO_SUAVE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(_rotulo("+%d" % xp, 16, Tema.BRASA_CLARA))
	return h


func _add_item(box: VBoxContainer, it: Array) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.modulate.a = 0.0
	var ic: Texture2D = Tema.icone(String(it[0])) if String(it[0]) != "" else null
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(24, 24)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture = ic
	h.add_child(tr)
	var l := _rotulo(String(it[1]), 17, it[2])
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(400, 0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	box.add_child(h)


func _botao(texto: String, acao: Callable) -> void:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(200, 46)
	b.pressed.connect(func():
		Fx.play("clique", -6.0)
		acao.call())
	botoes.add_child(b)
