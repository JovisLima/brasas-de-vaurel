## Progressão do personagem: cada ofício é um personagem com nível (1 a 30) guardado na conta.
## Quase tudo o que se faz na temporada dá XP (coletar, construir, orbes de XP dos Enfumados, pescar, cozinhar,
## pedidos dos moradores, Fenda, escolta da Caravana, resgates, amanhecer, colossos e o fim da temporada).
## Cada nível dá 1 ponto para a árvore de habilidades do ofício: 3 galhos (Combate, Ofício e Vila) de
## 5 nós. O 3º nó do galho do Ofício libera a segunda habilidade (R). Refazer a árvore é grátis fora da temporada.
## Renome = soma dos níveis ganhos em todos os ofícios. Ele libera ofícios novos, cores, itens e dificuldades.
## Quem decide o XP é o anfitrião (ou o jogo solo); cada convidado guarda o XP na própria conta e manda
## para o anfitrião o ofício, o nível e a árvore (o anfitrião calcula a vida e o dano de todos).
extends Node

const NIVEL_MAX := 30
## Custo em pontos de cada nó de um galho (o 1º custa 1, o último 3). Galho completo = 9; árvore inteira = 27.
const CUSTO_NO := [1, 1, 2, 2, 3]
## XP por coisa feita. "coleta" é por unidade de material; os outros, por vez.
const XP := {
	"abates": 0, "coleta": 1, "obras": 8, "salvos": 30,
	"peixe": 8, "banquete": 15, "pedido": 60, "fenda": 80, "caravana": 60, "resgate": 50,
	"amanhecer": 40, "colosso": 150, "pagina": 15,
	"noite_fim": 15, "colosso_fim": 50, "vitoria": 300,
}
const NOMES_GALHO := {"combate": "Combate", "oficio": "Ofício", "vila": "Vila"}
const COR_GALHO := {"combate": Color(1.0, 0.55, 0.35), "oficio": Color(1.0, 0.85, 0.45), "vila": Color(0.6, 0.9, 0.55)}

## Galhos iguais para todos os ofícios. "mods": dano/vida/vel/defesa em fração, coleta em unidades,
## obra = desconto nas construções, clima = menos dano de frio/calor, refeicao = refeição dura mais,
## recarga/recarga2 = habilidade Q/R volta mais rápido (fração negativa).
const COMBATE := [
	{"id": "c1", "nome": "Braço Firme", "desc": "+6% de dano", "mods": {"dano": 0.06}},
	{"id": "c2", "nome": "Couro Grosso", "desc": "+8% de vida", "mods": {"vida": 0.08}},
	{"id": "c3", "nome": "Guarda Alta", "desc": "+6% de defesa", "mods": {"defesa": 0.06}},
	{"id": "c4", "nome": "Golpe Pesado", "desc": "+10% de dano", "mods": {"dano": 0.10}},
	{"id": "c5", "nome": "Veterano da Névoa", "desc": "+10% de vida e +6% de defesa", "mods": {"vida": 0.10, "defesa": 0.06}},
]
const VILA := [
	{"id": "v1", "nome": "Mão Leve", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
	{"id": "v2", "nome": "Pé na Estrada", "desc": "+6% de velocidade", "mods": {"vel": 0.06}},
	{"id": "v3", "nome": "Mestre de Obra", "desc": "muros, torres e armadilhas 25% mais baratos", "mods": {"obra": 0.25}},
	{"id": "v4", "nome": "Pele Curtida", "desc": "frio e calor tiram 35% menos vida", "mods": {"clima": 0.35}},
	{"id": "v5", "nome": "Bom de Garfo", "desc": "refeições duram 50% mais e +1 de coleta", "mods": {"refeicao": 0.5, "coleta": 1}},
]
## Galho do Ofício: o 3º nó ("q2") libera a segunda habilidade, na tecla R.
const OFICIO := {
	"fundidor": {"nome": "Bigorna Viva", "nos": [
		{"id": "o1", "nome": "Onda Curta", "desc": "onda de choque (Q) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Couro de Bigorna", "desc": "+10% de vida", "mods": {"vida": 0.10}},
		{"id": "o3", "nome": "Pele de Bigorna", "desc": "libera R: por 6 s leva 40% menos dano e bate 40% mais forte", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Fornalha Acesa", "desc": "Q volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Coração de Forja", "desc": "R volta 30% mais rápido e +8% de defesa", "mods": {"recarga2": -0.30, "defesa": 0.08}},
	]},
	"batedor": {"nome": "Olho de Falcão", "nos": [
		{"id": "o1", "nome": "Mira Calma", "desc": "funda (Q) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Pedra Afiada", "desc": "+8% de dano", "mods": {"dano": 0.08}},
		{"id": "o3", "nome": "Chuva de Pedras", "desc": "libera R: acerta e marca até 5 Enfumados na sua frente", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Passo Largo", "desc": "+6% de velocidade", "mods": {"vel": 0.06}},
		{"id": "o5", "nome": "Tiro de Mestre", "desc": "R volta 30% mais rápido e +8% de dano", "mods": {"recarga2": -0.30, "dano": 0.08}},
	]},
	"curandeira": {"nome": "Sal Bento", "nos": [
		{"id": "o1", "nome": "Sal Fino", "desc": "círculo de sal (Q) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Mão Morna", "desc": "+10% de vida", "mods": {"vida": 0.10}},
		{"id": "o3", "nome": "Sal de Socorro", "desc": "libera R: cura 35% da vida de quem está a até 9 m e tira lentidão", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Bênção da Maré", "desc": "Q volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Salmoura Viva", "desc": "R volta 30% mais rápido e +6% de defesa", "mods": {"recarga2": -0.30, "defesa": 0.06}},
	]},
	"andarilho": {"nome": "Passo de Névoa", "nos": [
		{"id": "o1", "nome": "Bruma Curta", "desc": "corrida na névoa (Q) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Pernas de Ponte", "desc": "+6% de velocidade", "mods": {"vel": 0.06}},
		{"id": "o3", "nome": "Salto de Névoa", "desc": "libera R: salta 7 m para a frente e atordoa quem estiver onde cair", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Mochila Funda", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
		{"id": "o5", "nome": "Filho da Névoa", "desc": "R volta 30% mais rápido e +8% de dano", "mods": {"recarga2": -0.30, "dano": 0.08}},
	]},
	"sineiro": {"nome": "Badalo Longo", "nos": [
		{"id": "o1", "nome": "Corda Leve", "desc": "sino de mão (Q) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Bronze no Peito", "desc": "+6% de defesa", "mods": {"defesa": 0.06}},
		{"id": "o3", "nome": "Dobre de Reparo", "desc": "libera R: conserta 30% de torres, portões e muros a até 10 m", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Sino-Mestre", "desc": "Q volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Dobre Final", "desc": "R volta 30% mais rápido e +8% de dano", "mods": {"recarga2": -0.30, "dano": 0.08}},
	]},
	"armadilheiro": {"nome": "Mãos de Mola", "nos": [
		{"id": "o1", "nome": "Molas Prontas", "desc": "armadilha grátis (Q) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Bolsos de Ferro", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
		{"id": "o3", "nome": "Torre de Bolso", "desc": "libera R: ergue uma torre-brasa grátis na sua frente", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Oficina Ambulante", "desc": "Q volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Engenho Fino", "desc": "R volta 30% mais rápido e +8% de vida", "mods": {"recarga2": -0.30, "vida": 0.08}},
	]},
	"bardo": {"nome": "Voz Longa", "nos": [
		{"id": "o1", "nome": "Fôlego Fundo", "desc": "canção (Q) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Corda de Tripa", "desc": "+8% de vida", "mods": {"vida": 0.08}},
		{"id": "o3", "nome": "Refrão de Coragem", "desc": "libera R: o grupo a até 9 m leva 30% menos dano por 6 s e perde lentidão e confusão", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Cantiga do Porto", "desc": "Q volta 15% mais rápido", "mods": {"recarga": -0.15}},
		{"id": "o5", "nome": "Coro de Vaurel", "desc": "R volta 30% mais rápido e +6% de velocidade", "mods": {"recarga2": -0.30, "vel": 0.06}},
	]},
	"cacador": {"nome": "Rastro Fundo", "nos": [
		{"id": "o1", "nome": "Laço Rápido", "desc": "laço (Q) volta 10% mais rápido", "mods": {"recarga": -0.10}},
		{"id": "o2", "nome": "Faca de Esfola", "desc": "+8% de dano", "mods": {"dano": 0.08}},
		{"id": "o3", "nome": "Rede de Caça", "desc": "libera R: prende e marca todos os Enfumados a até 7 m por 2 s", "mods": {}, "q2": true},
		{"id": "o4", "nome": "Couro de Caça", "desc": "+10% de vida", "mods": {"vida": 0.10}},
		{"id": "o5", "nome": "Golpe de Misericórdia", "desc": "R volta 30% mais rápido e +8% de dano", "mods": {"recarga2": -0.30, "dano": 0.08}},
	]},
}
## Recarga da segunda habilidade (R) de cada ofício, em segundos.
const RECARGA_Q2 := {"fundidor": 22.0, "batedor": 14.0, "curandeira": 24.0, "andarilho": 12.0, "sineiro": 30.0, "armadilheiro": 35.0, "bardo": 26.0, "cacador": 20.0}
const NOME_Q2 := {"fundidor": "Pele de Bigorna", "batedor": "Chuva de Pedras", "curandeira": "Sal de Socorro", "andarilho": "Salto de Névoa", "sineiro": "Dobre de Reparo", "armadilheiro": "Torre de Bolso", "bardo": "Refrão de Coragem", "cacador": "Rede de Caça"}

var main
## Anfitrião: XP que ainda vai para cada convidado (junta um pouco para não mandar a cada golpe).
var _pendente := {}
var _envio_t := 0.0
var _salvar_t := 0.0
var _sujo := false
## Convidado: o que já mandou ao anfitrião ("oficio|nivel|arvore") e se ele já aceitou o ofício.
var _enviado := ""
## XP do fim da temporada que cada jogador ganhou (noites, colossos e vitória), para a tela do fim.
var bonus_fim := 0
var _oficio_enviado := ""
var _confirmado := false


# ---------------------------------------------------------------- tabelas

static func xp_para_subir(nivel: int) -> int:
	return 200 + 80 * (nivel - 1)


## XP total para chegar ao nível `nivel` (nível 1 = 0).
static func xp_total(nivel: int) -> int:
	var t := 0
	for n in range(1, nivel):
		t += xp_para_subir(n)
	return t


static func nivel_de_xp(xp: int) -> int:
	var n := 1
	while n < NIVEL_MAX and xp >= xp_total(n + 1):
		n += 1
	return n


## [XP dentro do nível, XP para o próximo] (no nível máximo, [0, 0]).
static func barra(xp: int) -> Vector2i:
	var n := nivel_de_xp(xp)
	if n >= NIVEL_MAX:
		return Vector2i.ZERO
	return Vector2i(xp - xp_total(n), xp_para_subir(n))


static func pontos_do_nivel(nivel: int) -> int:
	return maxi(0, nivel - 1)


## Os três galhos do ofício: {"combate": [...], "oficio": [...], "vila": [...]}.
static func galhos(oficio: String) -> Dictionary:
	var of: Dictionary = OFICIO.get(oficio, OFICIO["fundidor"])
	return {"combate": COMBATE, "oficio": of["nos"], "vila": VILA}


static func nome_galho(oficio: String, g: String) -> String:
	if g == "oficio":
		return "%s (%s)" % [NOMES_GALHO[g], OFICIO.get(oficio, OFICIO["fundidor"])["nome"]]
	return NOMES_GALHO[g]


## Nó pelo id ("c3", "o2", "v1") ou {} se não existir.
static func no(oficio: String, id: String) -> Dictionary:
	for g in galhos(oficio).values():
		for n in g:
			if n["id"] == id:
				return n
	return {}


static func custo_no(id: String) -> int:
	var i := int(id.substr(1)) - 1
	return CUSTO_NO[clampi(i, 0, CUSTO_NO.size() - 1)]


static func gastos(arvore: Array) -> int:
	var s := 0
	for id in arvore:
		s += custo_no(String(id))
	return s


## Só os nós válidos, na ordem de cada galho, sem passar dos pontos (para o que chega pela rede ou do disco).
static func limpar(oficio: String, arvore: Array, nivel: int) -> Array:
	var r: Array = []
	var pontos := pontos_do_nivel(nivel)
	for g in galhos(oficio).values():
		for n in g:
			if not arvore.has(n["id"]):
				break
			if gastos(r) + custo_no(n["id"]) > pontos:
				break
			r.append(n["id"])
	return r


static func pode_aprender(oficio: String, arvore: Array, nivel: int, id: String) -> bool:
	if arvore.has(id) or no(oficio, id).is_empty():
		return false
	var i := int(id.substr(1))
	if i > 1 and not arvore.has("%s%d" % [id.substr(0, 1), i - 1]):
		return false
	return gastos(arvore) + custo_no(id) <= pontos_do_nivel(nivel)


## Soma de um efeito em todos os nós aprendidos.
static func mod(oficio: String, arvore: Array, chave: String) -> float:
	var s := 0.0
	for id in arvore:
		var n := no(oficio, String(id))
		if not n.is_empty():
			s += float(n["mods"].get(chave, 0.0))
	return s


static func tem_q2(oficio: String, arvore: Array) -> bool:
	return arvore.has("o3") and OFICIO.has(oficio)


# ---------------------------------------------------------------- conta (deste computador)

static func _dados(oficio: String) -> Dictionary:
	if not Save.account.has("progresso") or not Save.account["progresso"] is Dictionary:
		Save.account["progresso"] = {}
	var pr: Dictionary = Save.account["progresso"]
	if not pr.has(oficio) or not pr[oficio] is Dictionary:
		pr[oficio] = {"xp": 0, "arvore": []}
	return pr[oficio]


static func xp_de(oficio: String) -> int:
	return int(_dados(oficio).get("xp", 0))


static func nivel(oficio: String) -> int:
	return nivel_de_xp(xp_de(oficio))


static func arvore_de(oficio: String) -> Array:
	var d := _dados(oficio)
	return limpar(oficio, Array(d.get("arvore", [])), nivel(oficio))


## Renome: níveis ganhos somando todos os ofícios (cada ofício começa no 1).
static func renome() -> int:
	var s := 0
	var pr = Save.account.get("progresso", {})
	if pr is Dictionary:
		for o in pr:
			if Game.OFICIOS.has(o):
				s += nivel(o) - 1
	return s


## Ofício escolhido na tela principal (o personagem que entra na próxima temporada).
static func oficio_escolhido() -> String:
	var o := String(Save.account.get("oficio", "fundidor"))
	if not Game.OFICIOS.has(o) or not Save.is_unlocked(o):
		o = "fundidor"
	return o


# ---------------------------------------------------------------- XP (anfitrião ou solo)

## Dá XP a um jogador. No anfitrião, o de um convidado é juntado e mandado pela rede.
func dar_xp(p, qtd: float) -> void:
	if Rede.cliente() or p == null or not is_instance_valid(p) or not p.is_in_group("players"):
		return
	if main.state != "playing" or main.preparo:
		return
	var n := int(round(qtd * mult()))
	if n <= 0:
		return
	# soma da temporada, para a tela do fim (fim_temporada.gd)
	p.set_meta("xp_temporada", int(p.get_meta("xp_temporada", 0)) + n)
	if p == main.player:
		ganhar(n)
	elif p.remoto:
		_pendente[p.peer_id] = int(_pendente.get(p.peer_id, 0)) + n


## XP que nasce neste computador (pesca, páginas do bestiário): vai direto para a conta daqui.
func xp_local(qtd: float) -> void:
	if main.state != "playing" or main.preparo:
		return
	var n := int(round(qtd * mult()))
	if n > 0:
		ganhar(n)


## XP igual para todos os jogadores da partida.
func dar_xp_todos(qtd: float) -> void:
	for p in main.get_tree().get_nodes_in_group("players"):
		dar_xp(p, qtd)


## Vindo do diário (abates, coleta, obras, aliados levantados).
func anotado(p, campo: String, valor: float) -> void:
	if XP.has(campo):
		dar_xp(p, float(XP[campo]) * valor)


## Dificuldade e modificadores multiplicam o XP.
func mult() -> float:
	var m := float(main.dif().get("xp", 1.0)) if main.has_method("dif") else 1.0
	for k in ["nevoa_densa", "sino_fragil"]:
		if Save.mod_active(k):
			m += 0.25
	return m


## XP do fim da temporada: noites, colossos e a vitória.
func fim_de_temporada(venceu: bool, noites: int, colossos: int) -> void:
	var total := noites * int(XP["noite_fim"]) + colossos * int(XP["colosso_fim"]) + (int(XP["vitoria"]) if venceu else 0)
	bonus_fim = int(round(total * mult()))
	var antes_estado: String = main.state
	var antes_preparo: bool = main.preparo
	main.state = "playing"
	main.preparo = false
	dar_xp_todos(total)
	main.state = antes_estado
	main.preparo = antes_preparo
	_enviar_pendentes()
	_salvar(true)


# ---------------------------------------------------------------- XP (cada computador guarda o seu)

## Soma XP ao ofício atual deste computador e avisa quando sobe de nível.
func ganhar(n: int) -> void:
	var of: String = main.player.oficio
	var antes := nivel(of)
	var d := _dados(of)
	d["xp"] = int(d.get("xp", 0)) + n
	_sujo = true
	var depois := nivel(of)
	main.player.nivel = depois
	if depois > antes:
		_subiu(of, depois)


func _subiu(of: String, nv: int) -> void:
	_salvar(true)
	Fx.play("sino", -4.0, 0.1)
	Fx.burst(main.player.global_position + Vector3(0, 1.2, 0), Color(1.0, 0.8, 0.35), 30, 4.0, 0.12, 0.8)
	var livres := pontos_do_nivel(nv) - gastos(arvore_de(of))
	main.hud.show_message("%s chegou ao nível %d!\n%d ponto%s para a árvore de habilidades (%s)." % [Game.OFICIOS[of]["nome"], nv, livres, "" if livres == 1 else "s", Game.tecla("arvore")], 3.5)
	main.player.apply_loadout()


func _salvar(agora := false) -> void:
	if agora or _sujo:
		_sujo = false
		_salvar_t = 0.0
		Save.save_account()


## Convidado: chegou XP do anfitrião.
func receber_xp(n: int) -> void:
	if n > 0:
		ganhar(n)


func _enviar_pendentes() -> void:
	for peer in _pendente:
		var n := int(_pendente[peer])
		if n > 0 and Rede.host():
			Rede.sinal.rpc_id(int(peer), "xp", int(peer), [n])
	_pendente.clear()


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	_envio_t += delta
	if _envio_t >= 1.5:
		_envio_t = 0.0
		_enviar_pendentes()
	_salvar_t += delta
	if _salvar_t >= 20.0:
		_salvar()
	var p = main.player
	if Rede.cliente():
		_sincronizar_convidado(p)
	else:
		p.nivel = nivel(p.oficio)


## Convidado: o ofício, o nível e a árvore vão para o anfitrião quando mudam. Se o anfitrião trocou o ofício
## (na Sala dos Ofícios), a escolha passa a ser a da conta.
func _sincronizar_convidado(p) -> void:
	if not main.pronto_na_rede:
		return
	if _confirmado and p.oficio != _oficio_enviado and Game.OFICIOS.has(p.oficio):
		Save.account["oficio"] = p.oficio
		_sujo = true
		carregar(p)
	elif not _confirmado and p.oficio == _oficio_enviado and _oficio_enviado != "":
		_confirmado = true
	if _oficio_enviado == "":
		p.oficio = oficio_escolhido()
		carregar(p)
	var sig := "%s|%d|%s" % [p.oficio, p.nivel, ",".join(p.arvore)]
	if sig != _enviado:
		_enviado = sig
		_oficio_enviado = p.oficio
		Rede.acao.rpc_id(1, "progresso", [p.oficio, p.nivel, p.arvore])


## Põe no jogador deste computador o nível e a árvore do ofício dele (da conta).
func carregar(p) -> void:
	p.nivel = nivel(p.oficio)
	p.arvore = arvore_de(p.oficio)
	p.apply_loadout()


## Anfitrião: o convidado mandou ofício, nível e árvore.
func receber_progresso(p, oficio: String, nv: int, arvore: Array) -> void:
	nv = clampi(nv, 1, NIVEL_MAX)
	if Game.OFICIOS.has(oficio) and oficio != p.oficio and (main.preparo or not p.has_meta("progresso_ok")):
		p.oficio = oficio
		p.skill_cd = 0.0
	p.set_meta("progresso_ok", true)
	p.nivel = nv
	p.arvore = limpar(p.oficio, arvore, nv)
	p.apply_loadout()


# ---------------------------------------------------------------- menus

## Árvore do jogador deste computador. Refazer é grátis fora da temporada (tela principal e preparação).
func abrir_arvore(voltar: Callable = Callable()) -> void:
	var p = main.player
	var of: String = p.oficio
	var nv := nivel(of)
	var arv := arvore_de(of)
	var livres := pontos_do_nivel(nv) - gastos(arv)
	var b := barra(xp_de(of))
	var txt := "%s  ·  nível %d%s\n%d ponto%s livre%s. Cada nível dá 1 ponto; os nós de cada galho se aprendem em ordem e custam 1, 1, 2, 2 e 3." % [
		Game.OFICIOS[of]["nome"], nv, ("  ·  %d/%d XP" % [b.x, b.y]) if b.y > 0 else "  ·  nível máximo",
		livres, "" if livres == 1 else "s", "" if livres == 1 else "s"]
	var ops: Array = []
	var gs := galhos(of)
	for g in ["combate", "oficio", "vila"]:
		var linhas := ""
		var prox := ""
		for nn in gs[g]:
			var tem: bool = arv.has(nn["id"])
			linhas += "\n    %s %s (%d pt): %s" % ["✓" if tem else "·", nn["nome"], custo_no(nn["id"]), nn["desc"]]
			if not tem and prox == "":
				prox = nn["id"]
		if prox == "":
			ops.append(main._opt("%s  ·  completo%s" % [nome_galho(of, g), linhas], false, Callable(), COR_GALHO[g]))
		else:
			var n := no(of, prox)
			ops.append(main._opt("%s  ·  aprender %s (%d pt)%s" % [nome_galho(of, g), n["nome"], custo_no(prox), linhas],
				pode_aprender(of, arv, nv, prox), _aprender.bind(prox, voltar), COR_GALHO[g]))
	if fora_da_temporada():
		ops.append(main._opt("Refazer a árvore (grátis: os pontos voltam)", not arv.is_empty(), _refazer.bind(voltar)))
	else:
		ops.append(main._opt("Refazer a árvore: só fora da temporada (tela principal ou preparação)", false, Callable()))
	ops.append(main._opt("Voltar" if voltar.is_valid() else "Fechar", true, voltar))
	if main.menu.desvio.is_valid() or not main.menu.is_inside_tree():
		main.menu.open("Árvore de habilidades", txt, ops, true)
		return
	# na tela: a árvore desenhada (três galhos lado a lado, nós ligados de cima para baixo) e só os
	# botões de refazer e fechar embaixo
	main.menu.open("Árvore de habilidades", txt, ops.slice(ops.size() - 2), true)
	var desenho := _desenho_arvore(of, arv, nv, voltar)
	main.menu.list.add_child(desenho[0])
	main.menu.list.move_child(desenho[0], 0)
	main.menu.call_deferred("_ajustar_altura")
	if desenho[1] != null:
		(desenho[1] as Control).call_deferred("grab_focus")


## Árvore desenhada: [o nó com tudo, o primeiro botão que dá para aprender (ou null)].
func _desenho_arvore(of: String, arv: Array, nv: int, voltar: Callable) -> Array:
	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 10)
	var colunas := HBoxContainer.new()
	colunas.add_theme_constant_override("separation", 18)
	raiz.add_child(colunas)
	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(0, 48)
	desc.add_theme_color_override("font_color", Color(0.86, 0.82, 0.76))
	desc.text = "Passe o mouse (ou o cursor) num nó para ler o que ele faz."
	var primeiro: Button = null
	var gs := galhos(of)
	for g in ["combate", "oficio", "vila"]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.custom_minimum_size = Vector2(250, 0)
		colunas.add_child(col)
		var cab := Label.new()
		cab.text = nome_galho(of, g)
		cab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cab.add_theme_font_size_override("font_size", 20)
		cab.add_theme_color_override("font_color", COR_GALHO[g])
		col.add_child(cab)
		var ja_proximo := false
		var lista: Array = gs[g]
		for i in lista.size():
			var nn: Dictionary = lista[i]
			var tem: bool = arv.has(nn["id"])
			var proximo: bool = not tem and not ja_proximo
			if proximo:
				ja_proximo = true
			# traço que liga um nó ao de baixo
			if i > 0:
				var traco := ColorRect.new()
				traco.custom_minimum_size = Vector2(4, 14)
				traco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				traco.color = COR_GALHO[g] if tem else Color(0.35, 0.32, 0.3)
				col.add_child(traco)
			var b := Button.new()
			b.custom_minimum_size = Vector2(240, 46)
			b.text = "%s  %s  (%d pt)" % ["✓" if tem else ("›" if proximo else "·"), nn["nome"], custo_no(nn["id"])]
			b.focus_mode = Control.FOCUS_ALL
			var pode: bool = proximo and pode_aprender(of, arv, nv, nn["id"])
			b.disabled = not pode and not tem
			var cor: Color = COR_GALHO[g] if tem else (Color(1, 1, 1) if pode else Color(0.62, 0.58, 0.54))
			b.add_theme_color_override("font_color", cor)
			b.add_theme_color_override("font_disabled_color", Color(0.5, 0.47, 0.44) if not proximo else Color(0.75, 0.7, 0.62))
			b.add_theme_color_override("font_focus_color", cor.lightened(0.2))
			b.add_theme_color_override("font_hover_color", cor.lightened(0.2))
			var texto_desc := "%s · %s: %s%s" % [nome_galho(of, g), nn["nome"], nn["desc"], "  (aprendido)" if tem else ("" if pode else ("  (próximo: falta ponto)" if proximo else "  (aprenda os de cima antes)"))]
			b.mouse_entered.connect(func(): desc.text = texto_desc)
			b.focus_entered.connect(func(): desc.text = texto_desc)
			if pode:
				b.set_meta("rotulo", "%s  ·  aprender %s" % [nome_galho(of, g), nn["nome"]])
				b.pressed.connect(func():
					main.menu.close()
					_aprender(nn["id"], voltar))
				if primeiro == null:
					primeiro = b
			col.add_child(b)
	raiz.add_child(desc)
	return [raiz, primeiro]


func fora_da_temporada() -> bool:
	return main.preparo or (main.tela_principal != null and main.tela_principal.ativo) or main.state != "playing"


func _aprender(id: String, voltar: Callable) -> void:
	var p = main.player
	var arv := arvore_de(p.oficio)
	if not pode_aprender(p.oficio, arv, nivel(p.oficio), id):
		return
	arv.append(id)
	_dados(p.oficio)["arvore"] = arv
	_salvar(true)
	carregar(p)
	Fx.play("bau")
	var n := no(p.oficio, id)
	main.hud.toast("Aprendido: %s.%s" % [n["nome"], (" Segunda habilidade na tecla %s!" % Game.tecla("skill2")) if n.get("q2", false) else ""])
	abrir_arvore(voltar)


func _refazer(voltar: Callable) -> void:
	var p = main.player
	_dados(p.oficio)["arvore"] = []
	_salvar(true)
	carregar(p)
	main.hud.toast("Árvore refeita. Os pontos voltaram.")
	abrir_arvore(voltar)


## Escolha do personagem (tela principal): cada ofício com o nível e o que libera.
func abrir_escolha(voltar: Callable) -> void:
	var ops: Array = []
	var atual := oficio_escolhido()
	for id in Game.OFICIOS:
		var of: Dictionary = Game.OFICIOS[id]
		if not Save.is_unlocked(id):
			ops.append(main._opt("%s  (%s)  ·  bloqueado: precisa de renome %d" % [of["nome"], of["papel"], main._unlock_cost(id)], false, Callable()))
			continue
		var nv := nivel(id)
		var label := "%s  (%s)  ·  nível %d%s\n    %s\n    R: %s" % [of["nome"], of["papel"], nv, "  ·  escolhido" if id == atual else "", of["desc"], NOME_Q2[id] if tem_q2(id, arvore_de(id)) else "%s (aprenda o 3º nó do galho do Ofício)" % NOME_Q2[id]]
		ops.append(main._opt(label, id != atual, _escolher.bind(id, voltar), of["cor"]))
	ops.append(main._opt("Voltar", true, voltar))
	main.menu.open("Escolha seu personagem", "O ofício escolhido entra na temporada e fica até o fim dela. Cada ofício tem seu próprio nível e sua árvore.\nRenome %d (%s): a soma dos níveis de todos os ofícios libera ofícios novos." % [renome(), Save.titulo_renome()], ops, true)


func _escolher(id: String, voltar: Callable) -> void:
	Save.account["oficio"] = id
	_salvar(true)
	var p = main.player
	p.oficio = id
	p.skill_cd = 0.0
	p.skill2_cd = 0.0
	carregar(p)
	p.apply_loadout(true)
	Fx.play("clique")
	abrir_escolha(voltar)
