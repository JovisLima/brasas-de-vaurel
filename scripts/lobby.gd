## Lobby da preparação: antes do Dia 1 a vila vira ponto de encontro.
##  - Sala dos Ofícios: um manequim de cada ofício em volta do Altar. E no manequim mostra o ofício e
##    deixa escolher na hora; o boneco de treino ao lado aguenta os golpes e mostra o dano.
##  - Quadro do lobby (coop): quem está na partida, com nome, ofício e se já está pronto. Cada
##    convidado marca "pronto" no Sino-Brasa; o anfitrião vê quantos estão prontos antes de tocar.
## O nome de cada um fica na conta (Save.account["nome"]) e vai junto na fotografia rápida.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const VisualJogador = preload("res://scripts/visual_jogador.gd")

const ALTAR := preload("res://scripts/planta_vila.gd").ALTAR
## A Sala é uma fileira de manequins à esquerda do Altar, olhando para ele.
const FILEIRA_X := -10.5
const FILEIRA_Z := Vector2(-11.0, -4.5)
const BONECO_POS := Vector3(-15.0, 0, -4.5)
const PELES := ["adventurer", "skater-masculine", "skater-feminine", "criminal-masculine", "cyborg-feminine", "adventurer"]
const CORPOS := ["character-large", "character-medium", "character-feminine", "character-small", "character-feminine", "character-medium"]
const NOME_PADRAO := "Viajante"

var main
var manequins: Array = []
var boneco = null
var _enviado := ""
var _mascote_enviado := "?"
var _titulo_enviado := "?"
var _visual_enviado := "?"


class Ponto extends Node3D:
	var hit_radius := 0.9


func _ready() -> void:
	var ids: Array = Game.OFICIOS.keys()
	for i in ids.size():
		var id: String = ids[i]
		var of: Dictionary = Game.OFICIOS[id]
		var n := Ponto.new()
		n.set_meta("oficio", id)
		main.add_child(n)
		n.global_position = posicao(i, ids.size())
		Util.mesh(n, Util.cyl(0.55, 0.65, 0.25, 16), Color(0.35, 0.32, 0.3), Vector3(0, 0.12, 0))
		Util.mesh(n, Util.cyl(0.5, 0.5, 0.04, 16), of["cor"], Vector3(0, 0.26, 0), 0.6)
		var corpo: Node3D
		var arq := "ofc_" + String(Game.OFICIOS[id].get("modelo", id))
		if ResourceLoader.exists(Tripo.RAIZ + "tripo/" + arq + ".glb"):
			corpo = Tripo.personagem(n, arq, 1.7)
		else:
			corpo = Modelos.personagem(n, CORPOS[i % CORPOS.size()], PELES[i % PELES.size()], 1.7, of["cor"].lerp(Color.WHITE, 0.45))
		corpo.position.y = 0.26
		# olha para o altar
		n.rotation.y = Util.yaw_for((ALTAR - n.global_position).normalized())
		var placa := Util.sign_label(n, of["nome"], Vector3(0, 2.4, 0))
		placa.modulate = of["cor"].lerp(Color.WHITE, 0.4)
		n.set_meta("placa", placa)
		manequins.append(n)
	atualizar_bloqueios()


func posicao(i: int, total: int) -> Vector3:
	var t := float(i) / maxf(1.0, total - 1.0)
	return Vector3(FILEIRA_X, 0, lerpf(FILEIRA_Z.x, FILEIRA_Z.y, t))


## Pontos que o cenário e os recursos espalhados devem deixar livres.
func pontos_ocupados() -> Array[Vector3]:
	var r: Array[Vector3] = [BONECO_POS]
	var total := Game.OFICIOS.size()
	for i in total:
		r.append(posicao(i, total))
		r.append(posicao(i, total) + Vector3(1.5, 0, 0))
	return r


func nome_da_conta() -> String:
	var n := String(Save.account.get("nome", "")).strip_edges()
	return n if n != "" else NOME_PADRAO


func definir_nome(n: String) -> void:
	n = n.strip_edges().substr(0, 18)
	Save.account["nome"] = n if n != "" else NOME_PADRAO
	Save.save_account()
	main.player.nome_lobby = nome_da_conta()


## Mostra o boneco de treino só na preparação. Os manequins dos ofícios não ficam mais na vila
## (pedido de 10/12): eles aparecem lado a lado na criação de personagem (vitrine).
func mostrar(sim: bool) -> void:
	if not _na_vitrine:
		for m in manequins:
			m.visible = false
	if sim and not Rede.cliente():
		if boneco == null or not is_instance_valid(boneco):
			boneco = main._make_enemy("boneco", BONECO_POS + Vector3(0, 0.3, 0))
			boneco.add_to_group("bonecos")
	elif not sim and boneco != null and is_instance_valid(boneco):
		boneco._remove()
		boneco = null


func atualizar_bloqueios() -> void:
	for m in manequins:
		var id := String(m.get_meta("oficio"))
		var of: Dictionary = Game.OFICIOS[id]
		var livre: bool = Save.is_unlocked(id)
		var placa: Label3D = m.get_meta("placa")
		placa.text = of["nome"] if livre else "%s (bloqueado)" % of["nome"]


func estacoes() -> Array:
	return []


var _na_vitrine := false
## Espaço entre os manequins na vitrine da criação de personagem.
const VITRINE_PASSO := 1.25


## Criação de personagem: os ofícios lado a lado atrás do personagem, olhando para a câmera.
## O escolhido fica aceso e um pouco maior; os bloqueados ficam escuros.
func vitrine(sim: bool, palco: Vector3, escolhido: String) -> void:
	_na_vitrine = sim
	var total := manequins.size()
	for i in total:
		var m: Node3D = manequins[i]
		m.visible = sim
		if not sim:
			m.global_position = posicao(i, total)
			m.rotation.y = Util.yaw_for((ALTAR - m.global_position).normalized())
			m.scale = Vector3.ONE
			continue
		var x := palco.x + 1.0 + (float(i) - (total - 1) * 0.5) * VITRINE_PASSO
		m.global_position = Vector3(x, palco.y, palco.z - 3.4 - absf(float(i) - (total - 1) * 0.5) * 0.18)
		m.rotation.y = 0.0  # de frente para a câmera (+Z)
	if sim:
		destacar(escolhido)


func destacar(escolhido: String) -> void:
	for m in manequins:
		var id := String(m.get_meta("oficio"))
		var of: Dictionary = Game.OFICIOS[id]
		var livre: bool = Save.is_unlocked(id)
		var sel := id == escolhido
		m.scale = Vector3.ONE * (1.0 if sel else 0.82)
		var placa: Label3D = m.get_meta("placa")
		placa.modulate = (of["cor"].lerp(Color.WHITE, 0.5) if sel else of["cor"].lerp(Color.WHITE, 0.2).darkened(0.25 if livre else 0.6))
		placa.font_size = 40 if sel else 28
		var luz: OmniLight3D = m.get_node_or_null("LuzVitrine")
		if luz == null:
			luz = OmniLight3D.new()
			luz.name = "LuzVitrine"
			luz.position = Vector3(0, 1.6, 0.9)
			luz.omni_range = 3.0
			m.add_child(luz)
		luz.light_color = of["cor"].lerp(Color.WHITE, 0.4)
		luz.light_energy = 1.6 if sel else 0.0


## Manequim debaixo do ponto da tela (clique na vitrine), ou "".
func oficio_na_tela(camera: Camera3D, ponto: Vector2) -> String:
	var melhor := ""
	var melhor_d := 70.0
	for m in manequins:
		if not m.visible or camera.is_position_behind(m.global_position + Vector3(0, 1.0, 0)):
			continue
		var p := camera.unproject_position(m.global_position + Vector3(0, 1.0, 0))
		var d := Vector2(absf(p.x - ponto.x), absf(p.y - ponto.y) * 0.4).length()
		if d < melhor_d:
			melhor_d = d
			melhor = String(m.get_meta("oficio"))
	return melhor


func eh_estacao(n) -> bool:
	return n != null and n.has_meta("oficio") and manequins.has(n)


func texto_prompt(n) -> String:
	return "F: ver a classe %s" % Game.OFICIOS[String(n.get_meta("oficio"))]["nome"]


func abrir(who, n) -> void:
	var id := String(n.get_meta("oficio"))
	var of: Dictionary = Game.OFICIOS[id]
	var txt := "%s  ·  %s\n\n%s\n\nVida: %d%%  ·  Velocidade: %d%%  ·  Habilidade (E) a cada %d s." % [of["nome"], of["papel"], of["desc"], int(round(float(of["vida"]) * 100.0)), int(round(float(of["vel"]) * 100.0)), int(of["recarga"])]
	var ops: Array = []
	if not Save.is_unlocked(id):
		ops.append(main._opt("Bloqueado. %s: %s" % [Save.Classes.OBJETIVOS[id]["texto"], Save.Classes.falta(id)], false, Callable()))
	elif who.oficio == id:
		ops.append(main._opt("Você já é %s. Teste no boneco de treino!" % of["nome"], false, Callable()))
	else:
		ops.append(main._opt("Escolher %s e testar no boneco" % of["nome"], true, escolher.bind(who, id), of["cor"]))
	ops.append(main._opt("Fechar", true, Callable()))
	main.menu.open("Sala das Classes", txt, ops)


func escolher(who, id: String) -> void:
	main._choose_oficio(who, id, false)
	main.menu.close()


# ---------------------------------------------------------------- quadro do lobby

## Texto do quadro (só no coop, na preparação). Vazio fora disso.
func texto() -> String:
	if Rede.solo() or not main.preparo:
		return ""
	var linhas: Array = []
	var jogadores: Array = [main.player]
	for id in main.remotos:
		if is_instance_valid(main.remotos[id]):
			jogadores.append(main.remotos[id])
	var prontos := 0
	var convidados := 0
	for p in jogadores:
		var anfitriao: bool = (Rede.host() and p == main.player) or (Rede.cliente() and p.peer_id == 1)
		var of_nome: String = Game.OFICIOS.get(p.oficio, {"nome": "?"})["nome"]
		var estado := "anfitrião"
		if not anfitriao:
			convidados += 1
			if p.pronto_lobby:
				prontos += 1
			estado = "pronto" if p.pronto_lobby else "se preparando"
		var nome: String = p.nome_lobby if p.titulo == "" else "%s «%s»" % [p.nome_lobby, p.titulo]
		linhas.append("%s %s  ·  %s  ·  %s" % ["●" if anfitriao or p.pronto_lobby else "○", nome, of_nome, estado])
	return "Lobby  ·  %d/%d prontos\n%s" % [prontos, convidados, "\n".join(linhas)]


func todos_prontos() -> bool:
	for id in main.remotos:
		var p = main.remotos[id]
		if is_instance_valid(p) and not p.pronto_lobby:
			return false
	return true


func contagem() -> Vector2i:
	var prontos := 0
	var total := 0
	for id in main.remotos:
		var p = main.remotos[id]
		if is_instance_valid(p):
			total += 1
			if p.pronto_lobby:
				prontos += 1
	return Vector2i(prontos, total)


func _process(_delta: float) -> void:
	if main == null or main.player == null:
		return
	# os ofícios só aparecem na vitrine da criação de personagem (pedido de 10/12)
	for m in manequins:
		m.visible = _na_vitrine
	if not Rede.cliente():
		main.player.nome_lobby = nome_da_conta()
		main.player.titulo = main.conquistas.titulo_ativo()
		return
	# convidado: manda o nome para o anfitrião quando muda
	if not main.pronto_na_rede:
		return
	var n := nome_da_conta()
	if n != _enviado:
		_enviado = n
		Rede.acao.rpc_id(1, "lobby_nome", [n])
	var m: String = main.mascotes.ativo()
	if m != _mascote_enviado:
		_mascote_enviado = m
		main.player.mascote = m
		Rede.acao.rpc_id(1, "lobby_mascote", [m])
	var t: String = main.conquistas.titulo_ativo()
	if t != _titulo_enviado:
		_titulo_enviado = t
		main.player.titulo = t
		Rede.acao.rpc_id(1, "lobby_titulo", [t])
	var acc: Dictionary = Save.account
	var vis := "%s|%s|%s|%s|%s" % [acc.get("pele", "adventurer"), acc.get("cor", ""), acc.get("capa", ""), acc.get("pintura", ""), VisualJogador.codigo_da_conta()]
	if vis != _visual_enviado:
		_visual_enviado = vis
		Rede.acao.rpc_id(1, "aparencia", Array(vis.split("|")))
