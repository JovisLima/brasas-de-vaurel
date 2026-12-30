## Fendas Profundas (DLC 1, grátis): cinco andares sorteados embaixo da Fenda na Névoa. Desligadas no jogo base: com ATIVO em
## false este nó nem é criado, e nada delas aparece (masmorra.gd confere `ligada()`).
##
## Como corre: depois do 1º colosso, vencer o chefe de uma Fenda abre uma porta no fundo da caverna. Cada andar é uma cidade
## pendurada (fundo_planta.gd sorteia, fundo_andar.gd ergue) com bandos, baús e um chefe. Só com o chefe morto dá para tocar o
## Sino de Partida: descer mais um ou sair (no coop, votação; sai se a maioria dos vivos quiser). Quem sai recomeça do andar 1.
## Quem morre larga a bolsa inteira no chão; um aliado pode levá-la e ela volta para o dono na saída. Todos mortos, tudo se perde.
## Enquanto há gente aqui a Fenda não fecha, e se ninguém vivo ficou lá em cima o tempo de lá corre pela metade.
##
## Lógica no anfitrião. O convidado ergue o mesmo andar pela semente (foto lenta ou o efeito "fundo") e recebe só desenhos.
extends Node

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Planta = preload("res://scripts/fundo_planta.gd")
const Andar = preload("res://scripts/fundo_andar.gd")
const FimScript = preload("res://scripts/fim_do_fundo.gd")
const Bicho = preload("res://scripts/bicho_fundo.gd")
const Vfx = preload("res://scripts/vfx_mundo/fundo.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const Orbe = preload("res://scripts/orbe_vfx.gd")
const Tema = preload("res://scripts/tema.gd")
const Dialogos = preload("res://scripts/dialogos.gd")
const Estados = preload("res://scripts/estados_elementais.gd")
const ArmaCaidaScript = preload("res://scripts/arma_caida.gd")

## A chave da DLC. Fica em false até o lançamento dela. Para testar: `-- fendas-profundas` na linha de comando.
const ATIVO := false
static var forcar := false  # os testes ligam por aqui

## Longe do mapa (que tem raio 620) e bem abaixo da Fenda e das Arenas.
const CENTRO := Vector3(1000, -300, 0)
const ALCANCE := 330.0
const NOMES := ["Rua dos Sineiros", "Galeria das Iscas", "Portão Afundado", "Ala Costurada", "Beira da Ferida"]
const CHEFES := ["sineiro_mor", "isca_mae", "porteiro_rei", "cicatriz_velha", ""]  # o do 5 é o da terra
## Por andar: vida e dano dos inimigos, XP, e o chefe com cada jogador a mais.
const VIDA := [1.0, 1.15, 1.3, 1.5, 1.75]
const DANO := [1.0, 1.08, 1.16, 1.26, 1.38]
const XP := [1.0, 1.25, 1.5, 1.8, 2.2]
const CHEFE_GENTE := 0.6
## O chefe da terra vem da caverna, mais fraco: no fundo do mundo ele é outro.
const CHEFE_TERRA_VIDA := 2.4
const CHEFE_TERRA_DANO := 1.35
const CHEFE_TERRA_TAM := 1.7
const CHEFE_TERRA_ALTO := 5.8  # m: maior que isto a câmera corta a cabeça dele
## O que um baú de sala rende no andar 1 e quanto cresce por andar; o do chefe rende o triplo.
const BAU := {"brasa": 6, "sal": 5, "cinza": 1}
const BAU_CRESCE := 0.45
## Chance de arma no baú de sala e no do chefe. Andares 1 a 3: raras; 4 e 5: lendárias.
const ARMA_SALA := [0.12, 0.15, 0.2, 0.2, 0.25]
const ARMA_CHEFE := [0.4, 0.5, 0.65, 0.6, 1.0]
const VOTO := 25.0
## Segundos entre o último chefe cair e a cena da porta.
const CENA_DEPOIS := 3.4
## O sino atrás da porta do quinto andar, ouvido de cada andar: volume, o que se diz na primeira badalada e de quanto em quanto tempo.
const SINO_VOLUME := [-11.0, -7.5, -4.0, -0.5, 3.0]
const SINO_DIZ := ["Um sino tocou, muito abaixo de vocês.", "", "O sino de novo. Mais perto.", "Já dá para sentir o sino no chão.", "O sino está aqui, atrás da última plataforma."]
const SINO_CADA := Vector2(42.0, 60.0)
const QUEDA_DANO := 25.0
const POCO_CURA := 0.6
const COR := Color(1.0, 0.42, 0.32)
const COR_TXT := Color(1.0, 0.72, 0.62)

var main
## fechada; porta (a passagem está aberta na caverna); andar (luta); vencido (o chefe deste andar caiu)
var estado := "fechada"
var andar := 0
var semente := 0
var gente := 1
var planta := {}
var cenario: Node3D
var porta: Node3D
var sino: Node3D
var baus: Array = []        # nós, na ordem da planta; o último é o do chefe
var abertos: Array = []     # índices
var poco: Node3D
var desenho: Node3D         # o desenho a giz da Irmã Calada
var fim: Node3D             # a porta que não abre (fim_do_fundo.gd), só no último andar
var bebeu := {}             # peer -> true, neste andar
var inimigos: Array = []
var chefe = null
var chefe_id := 0
var desceram := {}          # peer -> true
var caidos := {}            # peer -> true: morreu lá embaixo e já voltou para a vila; não desce mais nesta vez
var bolsas: Array = []      # {id, de, nome, itens, com, pos, no}: com = peer de quem leva (0 = no chão)
var _do_fim: Array = []      # onde se fala com o barqueiro e se olha a porta
var _prox_bolsa := 1
var _morreu := {}
var _pocas: Array = []      # {pos, raio, resta, dano, t}
var _mudando := 0.0         # > 0 enquanto a cortina cobre a troca de andar
var _depois := Callable()
var votos := {}
var eleitores: Array = []
var _voto_resta := 0.0
var _cena_em := 0.0          # > 0 enquanto a cena da porta espera (anfitrião)
var _sino_em := 0.0
var _sino_andar := 0         # o andar em que o sino de baixo já se apresentou
var _avisou_ataque := false
var _avisou_noite := false
var pisadas := {}          # plataformas onde alguém já pisou neste andar (minimapa)
var _cortina: CanvasLayer
var _de_cima := {}         # o que a luz daqui trocou no ambiente do mapa


static func ligada() -> bool:
	return ATIVO or forcar or "fendas-profundas" in OS.get_cmdline_user_args()


func _ready() -> void:
	porta = _ponto("porta_funda", 2.2)
	porta.global_position = main.masmorra.CENTRO + Vector3(-main.masmorra.RAIO + 4.0, 0, -4.0)
	Tripo.objeto(porta, "fun_porta", Vector3(0, 5.2, 0), PI / 2.0, 0)
	PortalVfx.criar(porta, {"forma": PortalVfx.ARCO, "meio": Vector2(1.15, 1.75), "cor": COR, "pos": Vector3(0, 1.9, 0.25), "piso": -1.9, "tom": 0.7})
	Util.sign_label(porta, "Fendas Profundas  (F)", Vector3(0, 5.6, 0)).modulate = COR_TXT
	porta.visible = false


# ---------------------------------------------------------------- perguntas

func em_uso() -> bool:
	return estado in ["andar", "vencido"]


func dentro(pos: Vector3) -> bool:
	return pos.y < CENTRO.y + 60.0 and Util.flat_dist(pos, CENTRO) < ALCANCE


## Altura do chão para quem pergunta ao mapa (main.altura) um ponto daqui.
func piso(p: Vector3) -> float:
	return CENTRO.y if Vector2(p.x - CENTRO.x, p.z - CENTRO.z).length() < ALCANCE else -INF


func nome_do_lugar() -> String:
	return "Fendas Profundas · Andar %d de %d" % [andar, Planta.ANDARES]


func sala_de(pos: Vector3) -> int:
	return Planta.zona(planta, pos - CENTRO) if not planta.is_empty() else 0


func chao_perto(pos: Vector3) -> Vector3:
	var q := Planta.chao_perto(planta, pos - CENTRO) + CENTRO
	return Vector3(q.x, CENTRO.y, q.z)


## Não há peça do cenário a `folga` metros daqui?
func vago(pos: Vector3, folga: float) -> bool:
	for o in planta["pecas"]:
		if float(o["corpo"]) > 0.0 and Util.flat_dist(o["pos"] + CENTRO, pos) < float(o["corpo"]) + folga:
			return false
	for s in planta["salas"]:
		for b: float in s["bocas"]:
			if Util.flat_dist(s["meio"] + CENTRO + Vector3(cos(b), 0, sin(b)) * s["raio"], pos) < 3.2:
				return false
	return true


## Quem está aqui embaixo, vivo.
func vivos() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p) -> bool: return not p.dead and dentro(p.global_position))


func todos_aqui() -> Array:
	return get_tree().get_nodes_in_group("players").filter(func(p) -> bool: return dentro(p.global_position))


func gente_embaixo() -> int:
	return maxi(1, vivos().size())


## O tempo lá de cima: metade enquanto ninguém vivo ficou para defender.
func ritmo() -> float:
	if not em_uso() or _mudando > 0.0 or vivos().is_empty():
		return 1.0
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and not dentro(p.global_position):
			return 1.0
	return 0.5


func aliados(pos: Vector3, raio: float, fora = null) -> Array:
	return inimigos.filter(func(e) -> bool:
		return is_instance_valid(e) and e != fora and e.health > 0.0 and e.modo == 0 and Util.flat_dist(e.global_position, pos) < raio)


## O chefe deste andar, para a barra do alto (main.colosso_da_vez). Null longe dele.
func chefe_a_vista():
	var c = main.inimigos_rede.get(chefe_id) if Rede.cliente() else chefe
	if c == null or not is_instance_valid(c) or c.health <= 0.0 or not dentro(main.player.global_position):
		return null
	if Util.flat_dist(c.global_position, main.player.global_position) > 40.0:
		return null
	if Rede.cliente():
		c.set_meta("info", {"nome": Bicho.CHEFES.get(c.kind, "Chefe"), "kind": c.kind, "elemento": c.elemento, "variante": "", "vida": c.health,
			"max": c.max_health, "fase": 2 if c.health < c.max_health * 0.5 else 1, "fases": 2, "concha": false, "extra": ""})
	return c


# ---------------------------------------------------------------- estações do F

class Ponto extends Node3D:
	var hit_radius := 1.2


func _ponto(tipo: String, raio: float = 1.2) -> Node3D:
	var n := Ponto.new()
	n.hit_radius = raio
	n.set_meta("tipo", tipo)
	main.add_child(n)
	return n


## O que o painel de objetivo diz a quem está aqui.
func objetivo() -> Array:
	if estado == "vencido":
		if andar >= Planta.ANDARES:
			return ["Vocês venceram o fundo", "Abra o último baú, fale com o barqueiro diante da porta e toque o Sino de Partida ({interact}) para levar tudo para casa."]
		return ["Andar %d vencido" % andar, "Abra o baú do chefe e toque o Sino de Partida ({interact}) para descer ou sair."]
	return ["Andar %d de %d: %s" % [andar, Planta.ANDARES, NOMES[andar - 1]], "%s espera na última plataforma. Quem cai deixa a bolsa no chão." % Bicho.CHEFES.get(kind_do_chefe(), "O chefe do andar")]


## Pelo andar, e não pelo inimigo: ao convidado o chefe só chega pela rede quando ele está perto.
func kind_do_chefe() -> String:
	if andar < 1:
		return ""
	var k: String = CHEFES[andar - 1]
	return k if k != "" else String(main.masmorra.chefe_da_terra(main.masmorra.entrada_pos))


## O meio do andar, para o mapa inteiro (M).
func meio_do_andar() -> Vector3:
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for s in planta.get("salas", []):
		lo = lo.min(s["meio"])
		hi = hi.max(s["meio"])
	return CENTRO + (lo + hi) / 2.0 if lo != Vector3.INF else CENTRO


## O minimapa aqui embaixo (minimapa.gd): as plataformas onde alguém já pisou e, mais apagadas, as que se veem no fim das pontes.
func desenhar_mapa(mm) -> void:
	if planta.is_empty():
		return
	var k: float = mm.escala()
	var salas: Array = planta["salas"]
	var perto := pisadas.duplicate()
	for t in planta["pontes"]:
		if not pisadas.has(t["a"]) and not pisadas.has(t["b"]):
			continue
		perto[t["a"]] = true
		perto[t["b"]] = true
		var claro := 0.85 if pisadas.has(t["a"]) and pisadas.has(t["b"]) else 0.45
		mm.linha(CENTRO + t["de"], CENTRO + t["ate"], Color(0.46, 0.4, 0.3, claro), maxf(2.0, Planta.PONTE_MEIA * 2.0 * k))
	for i in perto:
		var visto := pisadas.has(i)
		mm.disco(CENTRO + salas[i]["meio"], float(salas[i]["raio"]), Color(0.62, 0.56, 0.45) if visto else Color(0.3, 0.29, 0.28), Color(0.86, 0.68, 0.38, 1.0 if visto else 0.5))
	if perto.has(planta["chefe"]) and estado == "andar":
		mm.icone("caveira", CENTRO + salas[planta["chefe"]]["meio"], true)
	if estado == "vencido" and is_instance_valid(sino):
		mm.icone("sino", sino.global_position, true, true)
	if estado == "vencido" and is_instance_valid(fim):
		mm.icone("aqui", fim.barqueiro.global_position, true, true)
	for b in baus:
		if is_instance_valid(b) and b.visible and pisadas.has(sala_de(b.global_position)):
			mm.icone("bau", b.global_position)
	for b in bolsas:
		if is_instance_valid(b.get("no")):
			mm.icone("aqui", b["no"].global_position, true, true)


func estacoes() -> Array:
	var l: Array = []
	if porta.visible:
		l.append(porta)
	if em_uso() and _mudando <= 0.0:
		if is_instance_valid(sino) and sino.visible:
			l.append(sino)
		if is_instance_valid(poco):
			l.append(poco)
		if is_instance_valid(desenho):
			l.append(desenho)
		if is_instance_valid(fim) and estado == "vencido":
			l.append_array(_do_fim)
		for i in baus.size():
			if is_instance_valid(baus[i]) and baus[i].visible and not i in abertos:
				l.append(baus[i])
		for b in bolsas:
			if is_instance_valid(b.get("no")):
				l.append(b["no"])
	return l


func eh_estacao(n) -> bool:
	return n != null and String(n.get_meta("tipo", "")) in PROMPTS


const PROMPTS := {"porta_funda": "F: descer às Fendas Profundas", "sino_partida": "F: tocar o Sino de Partida", "poco_fundo": "F: beber do poço (cura)",
	"desenho_fundo": "F: olhar o desenho", "barqueiro_fundo": "F: falar com o barqueiro", "porta_fechada": "F: olhar a porta", "bau_fundo": "F: abrir o baú", "bolsa": "F: levar a bolsa caída"}


func texto_prompt(n) -> String:
	if String(n.get_meta("tipo")) == "bolsa":
		return "F: levar a bolsa de %s" % n.get_meta("nome", "um aliado")
	return PROMPTS[String(n.get_meta("tipo"))]


## Anfitrião (o convidado chega aqui pelo main, com o menu desviado para ele).
func interagir(who, n) -> void:
	match String(n.get_meta("tipo")):
		"porta_funda":
			_menu_da_porta(who)
		"sino_partida":
			_menu_do_sino(who)
		"poco_fundo":
			_beber(who)
		"barqueiro_fundo", "porta_fechada", "desenho_fundo":
			# a conversa e as vagas acesas são de cada um: abrem na máquina de quem perguntou
			mostrar("fim_diz", CENTRO, [who.peer_id, String(n.get_meta("tipo"))])
		"bau_fundo":
			_abrir_bau(who, baus.find(n))
		"bolsa":
			_pegar_bolsa(who, int(n.get_meta("id")))


func _menu_da_porta(who) -> void:
	if caidos.has(who.peer_id):
		main.menu.open("Fendas Profundas", "O fundo já levou você uma vez. Espere o grupo voltar para tentar de novo.", [main._opt("Voltar", true, Callable())])
		return
	var txt := "Embaixo da Fenda há uma cidade de sineiros pendurada sobre a Ferida. São %d andares, sorteados a cada descida, com um chefe em cada um.\n\nSó dá para sair depois de vencer o chefe do andar, e quem sai recomeça do primeiro.\nSe você cair, a bolsa inteira fica no chão. O que está equipado continua com você.\nSe ninguém ficar na vila, o tempo lá em cima corre pela metade." % Planta.ANDARES
	if em_uso():
		txt = "O grupo está no andar %d de %d: %s." % [andar, Planta.ANDARES, NOMES[andar - 1]]
	main.menu.open("Fendas Profundas", txt, [
		main._opt("Descer" if not em_uso() else "Ir até o grupo", true, entrar.bind(who), COR_TXT),
		main._opt("Ainda não", true, Callable()),
	])


# ---------------------------------------------------------------- abrir, descer, sair (anfitrião)

## O chefe da Fenda caiu (masmorra.gd): a porta aparece, se o grupo já venceu um colosso.
func abrir_porta() -> void:
	if estado != "fechada" or main.colossos_caidos() < 1:
		return
	estado = "porta"
	caidos = {}
	_aplicar_visual()
	main.aviso_para_todos("Uma porta se abriu no fundo da caverna: as Fendas Profundas.", true)


## A Fenda de cima fechou sem ninguém ter descido.
func fechar_porta() -> void:
	if estado == "porta":
		estado = "fechada"
		_aplicar_visual()


func entrar(who) -> void:
	if who.dead or caidos.has(who.peer_id):
		return
	if em_uso():
		desceram[who.peer_id] = true
		_teleportar(who, _entrada())
		return
	if estado != "porta":
		return
	semente = main.rng.randi()
	desceram = {who.peer_id: true}
	bolsas = []
	_morreu = {}
	_avisou_noite = main.is_night
	# quem está com ele na Fenda costuma descer logo atrás: o andar já conta com essa gente
	_ir_para_o_andar(1, [who], get_tree().get_nodes_in_group("players").filter(func(p) -> bool: return main.masmorra.na_fenda(p.global_position)).size())


## Cortina, andar novo, todo mundo na entrada dele. `g`: para quantos ele é montado (0 = os que descem agora).
func _ir_para_o_andar(n: int, quem: Array, g: int = 0) -> void:
	estado = "andar"
	mostrar("cortina", CENTRO, [n])
	_mudando = 0.6
	_depois = func() -> void:
		gente = maxi(1, maxi(g, quem.filter(func(p) -> bool: return is_instance_valid(p)).size()))
		mostrar("andar", CENTRO, [semente, n, gente])
		_povoar()
		var i := 0
		for p in quem:
			if is_instance_valid(p):
				_teleportar(p, _entrada() + Vector3(1.4 * (i % 3) - 1.4, 0, 1.2 * floorf(i / 3.0)))
				i += 1


func _entrada() -> Vector3:
	return CENTRO + planta["salas"][0]["meio"] + Vector3(0, 0.4, 1.0)


func _teleportar(who, pos: Vector3) -> void:
	main.masmorra._teleportar(who, pos)


## Ergue o andar aqui (em toda máquina). O mesmo andar duas vezes não refaz nada.
func _erguer(s: int, n: int, g: int) -> void:
	if is_instance_valid(cenario) and semente == s and andar == n and not planta.is_empty():
		return
	_desmontar()
	semente = s
	andar = n
	gente = g
	planta = Planta.sortear(hash([s, n]), n, g)
	pisadas = {}
	cenario = Andar.erguer(main, planta, CENTRO)
	for b in planta["baus"]:
		_por_bau(b["pos"], b["giro"], 1.3)
	var sc: Dictionary = planta["salas"][planta["chefe"]]
	var boca := float(sc["bocas"][0])
	var para := Vector3(cos(boca), 0, sin(boca))
	# o baú do chefe e o sino ficam no meio da arena, lado a lado, de frente para quem chega
	var lado := para.cross(Vector3.UP)
	_por_bau(sc["meio"] + lado * 3.4, -boca + PI / 2.0, 1.7)
	sino = _ponto("sino_partida", 1.5)
	sino.global_position = CENTRO + sc["meio"] - lado * 3.4
	sino.rotation.y = -boca + PI / 2.0
	Tripo.objeto(sino, "fun_sino_partida", Vector3(0, 3.6, 0), 0.0, 0)
	Util.sign_label(sino, "Sino de Partida  (F)", Vector3(0, 4.1, 0)).modulate = COR_TXT
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.78, 0.46)
	luz.light_energy = 2.4
	luz.omni_range = 9.0
	luz.position = Vector3(0, 2.6, 1.2)
	sino.add_child(luz)
	if planta.has("poco"):
		poco = _ponto("poco_fundo", 2.4)
		poco.global_position = CENTRO + planta["poco"]["pos"]
		Util.sign_label(poco, "Poço dos Sineiros  (F)", Vector3(0, 3.6, 0)).modulate = Color(0.7, 0.92, 1.0)
	desenho = _ponto("desenho_fundo", 1.0)
	desenho.global_position = CENTRO + planta["desenho"]["pos"]
	if planta.has("porta"):
		fim = FimScript.erguer(main, CENTRO + planta["porta"]["pos"], -float(planta["porta"]["ang"]) - PI / 2.0)
		for par in [["barqueiro_fundo", fim.barqueiro.global_position, 1.4], ["porta_fechada", fim.to_global(Vector3(1.6, 0, 1.8)), 1.8]]:
			var no := _ponto(par[0], par[2])
			no.global_position = par[1]
			_do_fim.append(no)
	_sino_em = 9.0
	_aplicar_visual()


func _por_bau(pos: Vector3, giro: float, alto: float) -> void:
	var b := _ponto("bau_fundo")
	b.global_position = CENTRO + pos
	b.rotation.y = giro
	Tripo.objeto(b, "fun_bau", Vector3(0, alto, 0), 0.0, 0)
	Util.sign_label(b, "Baú dos Sineiros  (F)", Vector3(0, alto + 0.9, 0)).modulate = COR_TXT
	baus.append(b)


func _desmontar() -> void:
	for n in [cenario, sino, poco, desenho, fim] + baus + _do_fim:
		if is_instance_valid(n):
			n.queue_free()
	cenario = null
	sino = null
	poco = null
	desenho = null
	fim = null
	_do_fim = []
	_cena_em = 0.0
	baus = []
	abertos = []
	bebeu = {}
	planta = {}
	_pocas = []
	chefe = null
	chefe_id = 0
	if Rede.cliente():
		return
	for e in inimigos:
		if is_instance_valid(e):
			e.queue_free()
	inimigos = []
	for grupo in ["armas_caidas", "structures", "traps"]:
		for d in get_tree().get_nodes_in_group(grupo):
			if dentro(d.global_position):
				d.queue_free()
	# a bolsa que ninguém pegou fica para trás; as que alguém leva seguem com ele
	for b in bolsas:
		if is_instance_valid(b.get("no")):
			b["no"].queue_free()
	bolsas = bolsas.filter(func(b) -> bool: return int(b["com"]) != 0)


func _povoar() -> void:
	for i in planta["inimigos"]:
		nascer(i["kind"], CENTRO + i["pos"], i["sala"])
	var sc: Dictionary = planta["salas"][planta["chefe"]]
	var da_terra: bool = CHEFES[andar - 1] == ""
	chefe = nascer(kind_do_chefe(), CENTRO + sc["meio"], planta["chefe"])
	chefe_id = chefe.get_instance_id()
	chefe.max_health *= (1.0 + CHEFE_GENTE * (gente - 1)) * (CHEFE_TERRA_VIDA if da_terra else 1.0)
	chefe.health = chefe.max_health
	if da_terra:
		chefe.damage *= CHEFE_TERRA_DANO


## O chefe da terra aqui no fundo é maior que o da Fenda de cima. Em toda máquina: o convidado o recebe do tamanho de sempre.
func _crescer_o_da_terra() -> void:
	if andar < Planta.ANDARES:
		return
	var c = _bicho(chefe_id)
	if c != null and c.modelo is Node3D and not c.has_meta("maior"):
		c.set_meta("maior", true)
		var alto = c.modelo.get("altura")
		var vezes: float = minf(CHEFE_TERRA_TAM, CHEFE_TERRA_ALTO / float(alto)) if alto != null else CHEFE_TERRA_TAM
		c.modelo.scale *= vezes
		c.hit_radius *= maxf(1.0, vezes * 0.82)


## Um inimigo daqui, com a força do andar.
func nascer(kind: String, pos: Vector3, sala: int):
	var e = Bicho.new()
	e.main = main
	e.kind = kind
	e.sala = sala
	main.add_child(e)
	e.global_position = Vector3(pos.x, CENTRO.y + 0.2, pos.z)
	e.home = Vector3(pos.x, CENTRO.y, pos.z)
	e.is_guard = true
	e.died.connect(main._on_enemy_died)
	e.max_health *= VIDA[andar - 1]
	e.health = e.max_health
	e.damage *= DANO[andar - 1]
	e.xp_vezes = XP[andar - 1]
	if main.tem_bencao("brasa_farta"):
		e.ember_drop += 1
	inimigos.append(e)
	return e


## Mais `n` de `kind` sobem pela beira da plataforma `sala`, já atrás de alguém.
func reforco(kind: String, n: int, sala: int) -> void:
	var s: Dictionary = planta["salas"][maxi(0, sala)]
	var volta := randf() * TAU
	for i in mini(n, 8):
		var a := volta + TAU * i / n
		var pos: Vector3 = CENTRO + s["meio"] + Vector3(cos(a), 0, sin(a)) * (float(s["raio"]) - 3.0)
		nascer(kind, pos, sala).despertar()
		mostrar("beira", pos, [])


## O Sineiro viu alguém: o bando da mesma plataforma vem junto.
func chamar(pos: Vector3, sala: int, alvo) -> void:
	for e in inimigos:
		if is_instance_valid(e) and e.sala == sala and e.modo == 0:
			e.despertar(alvo)
	mostrar("toque", pos, [])


## A Sineta tocou até o fim: o andar inteiro vem, menos o chefe e quem está escondido.
func alarme(quem) -> void:
	for e in inimigos:
		if is_instance_valid(e) and e != chefe and e.modo == 0 and Util.flat_dist(e.global_position, quem.global_position) < 60.0:
			e.alerta_left = 25.0
			e.retarget_cd = 0.0
	main.aviso_para_todos("A Sineta tocou o alarme. O andar ouviu!", false)


func sair_todos(motivo: String = "") -> void:
	estado = "fechada"
	for p in todos_aqui():
		main.masmorra.sair(p)
	_devolver_bolsas()
	_encerrar()
	main.aviso_para_todos(motivo if motivo != "" else "Vocês voltaram das Fendas Profundas. A porta se fechou.", true)


## Ninguém voltou.
func _perdeu() -> void:
	var n := andar
	bolsas = []
	_encerrar()
	main.aviso_para_todos("O fundo levou o grupo no andar %d. O que estava nas bolsas ficou lá." % n, true)


func _encerrar() -> void:
	estado = "fechada"
	votos = {}
	eleitores = []
	_voto_resta = 0.0
	desceram = {}
	caidos = {}
	_morreu = {}
	mostrar("fim", CENTRO, [])
	andar = 0


# ---------------------------------------------------------------- a cada quadro

func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	_cair(delta)
	if andar > 0:
		for p in todos_aqui():
			var s := sala_de(p.global_position)
			if s >= 0:
				pisadas[s] = true
	_crescer_o_da_terra()
	_tocar_o_de_baixo(delta)
	if Rede.cliente() or not em_uso() or main.state != "playing":
		return
	if _mudando > 0.0:
		_mudando -= delta
		if _mudando <= 0.0:
			var faz := _depois
			_depois = Callable()
			faz.call()
		return
	_ferver(delta)
	var aqui := todos_aqui()
	for p in aqui:
		if p.dead and not _morreu.has(p.peer_id):
			_morreu[p.peer_id] = true
			_largar_bolsa(p)
		elif not p.dead:
			_morreu.erase(p.peer_id)
	for peer in desceram:
		if _morreu.has(peer) and not aqui.any(func(p) -> bool: return p.peer_id == peer):
			_morreu.erase(peer)
			caidos[peer] = true
	if aqui.is_empty():
		_perdeu()
		return
	if estado == "andar" and (chefe == null or not is_instance_valid(chefe) or chefe.health <= 0.0):
		_venceu_o_andar()
	_avisar_da_vila()
	if _cena_em > 0.0:
		_cena_em -= delta
		if _cena_em <= 0.0:
			mostrar("fim_cena", CENTRO, [])
	if _voto_resta > 0.0:
		_voto_resta -= delta
		if _voto_resta <= 0.0 or votos.size() >= eleitores.filter(_ainda_vota).size():
			_contar()


## O sino atrás da porta, cada vez mais alto. Só se ouve aqui dentro, e cada máquina toca o seu.
func _tocar_o_de_baixo(delta: float) -> void:
	if not em_uso() or planta.is_empty() or _mudando > 0.0 or not dentro(main.player.global_position) or main.cenas.ativo:
		return
	_sino_em -= delta
	if _sino_em > 0.0:
		return
	_sino_em = randf_range(SINO_CADA.x, SINO_CADA.y)
	if is_instance_valid(fim):
		fim.badalar(SINO_VOLUME[andar - 1])
	else:
		var cam := get_viewport().get_camera_3d()
		var ouvido: Vector3 = cam.global_position if cam != null else main.player.global_position
		var rumo: Vector3 = (CENTRO + planta["salas"][planta["chefe"]]["meio"] - main.player.global_position).normalized()
		Fx.play_colosso("sino_fundo", ouvido + rumo * 20.0 + Vector3(0, -12.0, 0), SINO_VOLUME[andar - 1], 0.0)
	if _sino_andar != andar:
		_sino_andar = andar
		if SINO_DIZ[andar - 1] != "":
			main.hud.toast(SINO_DIZ[andar - 1])


## Um pedaço do sino antigo entrou na conta de quem joga nesta máquina (pistas.gd).
func achou_pedaco(id: String) -> void:
	if is_instance_valid(fim) and dentro(main.player.global_position):
		fim.encaixar(id)


## Quem passou da beira volta para a plataforma mais perto, machucado. Cada máquina cuida do seu jogador.
func _cair(_delta: float) -> void:
	var p = main.player
	if planta.is_empty() or p.dead or not dentro(p.global_position) or p.global_position.y > CENTRO.y - 9.0:
		return
	p.ir_para(chao_perto(p.global_position) + Vector3(0, 0.4, 0))
	if Rede.cliente():
		Rede.acao.rpc_id(1, "cair_fundo", [])
	else:
		p.take_damage(QUEDA_DANO)


## As poças de metal queimam quem pisa.
func _ferver(delta: float) -> void:
	for c in _pocas:
		c["resta"] -= delta
		c["t"] -= delta
		if c["t"] > 0.0:
			continue
		c["t"] = 0.5
		for p in vivos():
			if p.esquiva_left <= 0.0 and Util.flat_dist(p.global_position, c["pos"]) < float(c["raio"]) + float(p.hit_radius) * 0.5:
				Estados.ferir_jogador(p, "fogo", float(c["dano"]) * 0.5, null)
	_pocas = _pocas.filter(func(c) -> bool: return c["resta"] > 0.0)


## `dano` por segundo para quem ficar nela.
func poca(pos: Vector3, raio: float, vida: float, dano: float) -> void:
	pos = Vector3(pos.x, CENTRO.y, pos.z)
	_pocas.append({"pos": pos, "raio": raio, "resta": vida, "dano": dano, "t": 0.4})
	mostrar("poca", pos, [raio, vida])


func _avisar_da_vila() -> void:
	var atacam: bool = main.vila_sob_ataque() or (main.is_night and not main.atacantes().is_empty())
	if main.is_night and not _avisou_noite:
		_avisou_noite = true
		_so_aqui("Anoiteceu lá em cima. O sino vai precisar de vocês.")
	elif not main.is_night:
		_avisou_noite = false
	if atacam and not _avisou_ataque:
		_avisou_ataque = true
		_so_aqui("A vila está sob ataque!")
	elif not atacam:
		_avisou_ataque = false


## Um aviso só para quem está aqui embaixo.
func _so_aqui(texto: String) -> void:
	for p in todos_aqui():
		if p == main.player:
			main.hud.toast(texto)
		elif Rede.host():
			Rede.aviso.rpc_id(p.peer_id, texto, false, 0.0)


# ---------------------------------------------------------------- chefe vencido, sino e votação

func _venceu_o_andar() -> void:
	estado = "vencido"
	for e in inimigos:
		if is_instance_valid(e) and e.health > 0.0:
			e.alerta_left = 0.0
	mostrar("vencido", CENTRO + planta["salas"][planta["chefe"]]["meio"], [])
	main.progressao.dar_xp_todos(main.ProgressaoScript.XP["fenda"] * XP[andar - 1], "fendas")
	var txt := "Andar %d vencido! O baú do chefe e o Sino de Partida estão no meio da arena." % andar
	if andar >= Planta.ANDARES:
		txt = "Vocês venceram o fundo das Fendas Profundas!"
		# ninguém apanha no meio da cena: o que sobrou do andar volta para a sombra
		for e in inimigos:
			if is_instance_valid(e) and e.health > 0.0:
				mostrar("sombra", e.global_position, [true])
				e.queue_free()
		inimigos = []
		_cena_em = CENA_DEPOIS
	main.aviso_para_todos(txt, true)


func _menu_do_sino(who) -> void:
	if estado != "vencido" or _voto_resta > 0.0:
		return
	var ultimo := andar >= Planta.ANDARES
	var op: Array = []
	if Rede.solo() or ultimo or vivos().size() < 2:
		if not ultimo:
			op.append(main._opt("Descer ao andar %d: %s" % [andar + 1, NOMES[andar]], true, _descer, COR_TXT))
		op.append(main._opt("Sair e levar tudo", true, sair_todos, Color(0.75, 0.95, 0.8)))
	else:
		op.append(main._opt("Tocar o sino e chamar a votação", true, _abrir_votacao.bind(who), COR_TXT))
	op.append(main._opt("Ainda não", true, Callable()))
	main.menu.open("Sino de Partida", _texto_do_sino(), op)


func _texto_do_sino() -> String:
	var t := "Andar %d de %d vencido." % [andar, Planta.ANDARES]
	if andar < Planta.ANDARES:
		t += " Lá embaixo os monstros são mais fortes e os baús, melhores. Quem sai recomeça do primeiro andar."
	var no_chao := bolsas.filter(func(b) -> bool: return int(b["com"]) == 0).size()
	if no_chao > 0:
		t += "\nAinda há %s no chão deste andar." % ("uma bolsa caída" if no_chao == 1 else "%d bolsas caídas" % no_chao)
	if not eleitores.is_empty():
		t += "\nO grupo vota: vocês saem se a maioria quiser (%d s)." % ceili(maxf(_voto_resta, 0.0))
	return t


func _descer() -> void:
	if estado == "vencido" and andar < Planta.ANDARES and _mudando <= 0.0:
		_ir_para_o_andar(andar + 1, todos_aqui())


func _abrir_votacao(_quem = null) -> void:
	if estado != "vencido" or _voto_resta > 0.0:
		return
	votos = {}
	_voto_resta = VOTO
	eleitores = vivos().map(func(p) -> int: return p.peer_id)
	for peer in eleitores:
		if peer == 1:
			# esta função pode estar rodando no menu de um convidado: o do anfitrião abre depois, sem o desvio
			(func() -> void:
				main.fechar_telas()
				_menu_de_voto(1)).call_deferred()
		else:
			(func() -> void: main._como(peer, _menu_de_voto.bind(peer))).call_deferred()


func _menu_de_voto(peer: int) -> void:
	main.menu.open("Votação: sair ou descer?", _texto_do_sino(), [
		main._opt("Descer ao andar %d: %s" % [andar + 1, NOMES[andar]], true, votar.bind(peer, false), COR_TXT),
		main._opt("Sair e levar tudo", true, votar.bind(peer, true), Color(0.75, 0.95, 0.8)),
	], false)


func votar(peer: int, quer_sair: bool) -> void:
	if _voto_resta > 0.0 and peer in eleitores:
		votos[peer] = quer_sair


## Quem morreu ou saiu da partida no meio da votação não conta.
func _ainda_vota(peer: int) -> bool:
	return vivos().any(func(p) -> bool: return p.peer_id == peer)


func _contar() -> void:
	var valem := eleitores.filter(_ainda_vota)
	var sair := valem.filter(func(peer) -> bool: return bool(votos.get(peer, false))).size()
	_voto_resta = 0.0
	eleitores = []
	if main.menu.is_open and main.menu.title_label.text.begins_with("Votação:"):
		main.menu.close()
	if sair * 2 > valem.size():
		sair_todos("A maioria quis sair. Vocês voltaram das Fendas Profundas.")
	else:
		main.aviso_para_todos("O grupo vai descer!", false)
		_descer()


# ---------------------------------------------------------------- baús, poço e bolsas

func _abrir_bau(who, i: int) -> void:
	if i < 0 or i in abertos or not baus[i].visible:
		return
	abertos.append(i)
	var do_chefe := i == baus.size() - 1
	var onde: Vector3 = baus[i].global_position
	mostrar("bau", onde, [i])
	var vezes := (1.0 + BAU_CRESCE * (andar - 1)) * (3.0 if do_chefe else 1.0)
	var premio := {}
	for k in BAU:
		premio[k] = maxi(1, roundi(BAU[k] * vezes))
	# cada um que está aqui leva a sua parte na própria bolsa: é ela que se arrisca no próximo andar
	for p in vivos():
		for k in premio:
			Game.coletar(p, k, premio[k])
	var txt := "Baú dos Sineiros: +%s para cada um." % Game.cost_str(premio)
	if do_chefe and andar >= Planta.ANDARES:
		main.pistas.achar(String(main.relevo.terra_de(main.masmorra.entrada_pos).get("id", "")))
	var arma := _arma() if randf() < (ARMA_CHEFE if do_chefe else ARMA_SALA)[andar - 1] else ""
	if arma != "":
		Game.unlocks["arma:" + arma] = true
		var d = ArmaCaidaScript.new()
		d.arma = arma
		main.add_child(d)
		d.global_position = onde + baus[i].global_basis.z * 2.0
		txt += "\nE uma arma: %s!" % Game.WEAPONS[arma]["nome"]
	main.aviso_para_todos(txt, false)


## Rara até o andar 3, lendária nos dois últimos; se o grupo já tem todas, nenhuma.
func _arma() -> String:
	var quer := "raro" if andar <= 3 else "lendario"
	var livres := Game.WEAPONS.keys().filter(func(id) -> bool:
		var w: Dictionary = Game.WEAPONS[id]
		return String(w.get("raridade", "comum")) == quer and not w.has("chefe") and not Game.unlocks.has("arma:" + id))
	return "" if livres.is_empty() else String(livres[randi() % livres.size()])


func _beber(who) -> void:
	if bebeu.has(who.peer_id):
		if who == main.player:
			main.hud.toast("A água já fez o que podia por você neste andar.")
		return
	bebeu[who.peer_id] = true
	who.curar(who.max_health * POCO_CURA)
	mostrar("poco", who.global_position, [who.peer_id])


## A bolsa inteira cai no chão. Quem levava a de outro larga essa também.
func _largar_bolsa(p) -> void:
	var m := Game.mochila(p)
	var itens := {}
	for k in m:
		if int(m[k]) > 0:
			itens[k] = int(m[k])
	m.clear()
	Game.stock_changed.emit()
	var onde := chao_perto(p.global_position)
	if not itens.is_empty():
		_por_bolsa({"id": _prox_bolsa, "de": p.peer_id, "nome": p.nome_lobby, "itens": itens, "com": 0, "pos": onde})
		_prox_bolsa += 1
	for b in bolsas:
		if int(b["com"]) == p.peer_id:
			b["com"] = 0
			b["pos"] = onde + Vector3(0.9, 0, 0.4)
			_no_da_bolsa(b)
	if vivos().is_empty() or itens.is_empty():
		return
	main.aviso_para_todos("%s caiu e a bolsa ficou no chão. Dá para levantar quem caiu ou levar a bolsa." % p.nome_lobby, false)


func _por_bolsa(b: Dictionary) -> void:
	_no_da_bolsa(b)
	bolsas.append(b)


func _no_da_bolsa(b: Dictionary) -> void:
	var n := _ponto("bolsa", 0.9)
	n.global_position = b["pos"]
	n.set_meta("id", int(b["id"]))
	n.set_meta("nome", String(b["nome"]))
	Tripo.objeto(n, "fun_urna", Vector3(0, 0.9, 0), 0.0, 0)
	Util.sign_label(n, "Bolsa de %s  (F)" % b["nome"], Vector3(0, 1.7, 0)).modulate = Color(1.0, 0.85, 0.5)
	Festa.facho(n, Color(1.0, 0.8, 0.45), 4.5)
	b["no"] = n


func _pegar_bolsa(who, id: int) -> void:
	for b in bolsas:
		if int(b["id"]) != id or int(b["com"]) != 0:
			continue
		if is_instance_valid(b.get("no")):
			b["no"].queue_free()
		b["no"] = null
		if int(b["de"]) == who.peer_id:
			for k in b["itens"]:
				Game.coletar(who, k, int(b["itens"][k]))
			bolsas.erase(b)
			main.aviso_para_todos("%s recuperou a própria bolsa." % who.nome_lobby, false)
		else:
			b["com"] = who.peer_id
			main.aviso_para_todos("%s está levando a bolsa de %s." % [who.nome_lobby, b["nome"]], false)
		Fx.play("moedas")
		return


## Na saída, cada bolsa que alguém carregou volta para o dono (ou fica com quem trouxe, se o dono saiu da partida).
func _devolver_bolsas() -> void:
	for b in bolsas:
		if int(b["com"]) == 0:
			continue
		var quem = null
		for p in get_tree().get_nodes_in_group("players"):
			if p.peer_id == int(b["de"]) or (quem == null and p.peer_id == int(b["com"])):
				quem = p
				if p.peer_id == int(b["de"]):
					break
		for k in b["itens"]:
			Game.coletar(quem, k, int(b["itens"][k]))
		if quem != null and quem.peer_id == int(b["de"]):
			main.aviso_para_todos("A bolsa de %s voltou para o dono." % b["nome"], false)
	bolsas = []


# ---------------------------------------------------------------- desenho (em toda máquina) e rede

## Mostra aqui e nos convidados.
func mostrar(qual: String, pos: Vector3, args: Array) -> void:
	main.impactos.efeito("fundo", pos, [qual, args])


func desenhar(qual: String, pos: Vector3, args: Array) -> void:
	match qual:
		"cortina":
			if dentro(main.player.global_position) or main.masmorra.na_fenda(main.player.global_position):
				_fechar_cortina(int(args[0]))
		"andar":
			estado = "andar"
			_erguer(int(args[0]), int(args[1]), int(args[2]))
		"fim":
			if main.cenas.ativo and main.cenas.tipo == "fundo":
				main.cenas.pular()
			_sino_andar = 0
			_desmontar()
			estado = "fechada"
			_aplicar_visual()
		"vencido":
			estado = "vencido"
			_aplicar_visual()
			Fx.play("sino", 0.0, 0.0)
			Festa.badalada(main, pos, Color(1.0, 0.78, 0.46), 9.0, 2.0)
		"fim_cena":
			if is_instance_valid(fim) and dentro(main.player.global_position):
				if main.menu.is_open:
					main.fechar_telas()
				fim.cena()
		"fim_diz":
			if int(args[0]) == Rede.meu_id() and andar > 0:
				if String(args[1]) == "desenho_fundo":
					main.menu.open("Desenho a giz", Dialogos.FUNDO_DESENHOS[andar - 1], [main._opt("Afastar-se", true, Callable())])
				elif not is_instance_valid(fim):
					pass
				elif String(args[1]) == "porta_fechada":
					fim.ler()
				else:
					fim.conversar()
		"bau":
			var i := int(args[0])
			if not i in abertos:
				abertos.append(i)
			if i < baus.size() and is_instance_valid(baus[i]):
				baus[i].visible = false
			Fx.play_em("bau", pos)
			Festa.bau(main, pos, {"cor": COR, "tipos": BAU.keys(), "quem": main.player if dentro(main.player.global_position) else null, "alto": 0.8})
		"poco":
			for p in get_tree().get_nodes_in_group("players"):
				if p.peer_id == int(args[0]):
					Festa.cura(main, p)
			Fx.play_em("agua", pos)
		"mira": Vfx.mira(main, pos, args[0], float(args[1]), float(args[2]))
		"badalada":
			Vfx.badalada(main, pos, float(args[0]), float(args[1]), float(args[2]))
		"gancho":
			Vfx.gancho(main, pos, args[0], int(args[1]) != 0)
			if int(args[1]) == Rede.meu_id():
				var d: Vector3 = pos - main.player.global_position
				d.y = 0.0
				# até a frente dele: v² = 2·a·d, com o freio do empurrão do jogador (26 m/s²)
				main.player.empurrao = d.normalized() * sqrt(52.0 * maxf(0.0, d.length() - 1.6))
		"cerco": Vfx.cerco(main, pos, float(args[0]), float(args[1]))
		"algema": Vfx.algema(main, pos)
		"poca": Vfx.poca(main, pos, float(args[0]), float(args[1]))
		"toque": Vfx.toque(main, pos)
		"alarme": Vfx.alarme(main, pos, float(args[0]))
		"canto": Vfx.canto(main, pos, float(args[0]), float(args[1]))
		"ouviu": Vfx.ouviu(main, args[0])
		"vidro":
			for id in args[0]:
				var e = _bicho(int(id))
				if e != null:
					Vfx.vidro(e, float(e.KINDS[e.kind]["escala"]) * 1.25, float(args[1]))
		"vidro_quebra": Vfx.vidro_quebra(main, pos, _bicho(int(args[0])))
		"porta": Vfx.porta(main, pos, args[0])
		"racha": Vfx.racha(main, pos)
		"sombra": Vfx.sombra(main, pos, bool(args[0]))
		"beira": Vfx.beira(main, pos)
		"iscas": Vfx.iscas(main, args[0], float(args[1]))


func _bicho(id: int):
	var e = main.inimigos_rede.get(id) if Rede.cliente() else instance_from_id(id)
	return e if e != null and is_instance_valid(e) else null


func _aplicar_visual() -> void:
	porta.visible = estado != "fechada"
	porta.get_child(1).abrir(porta.visible, false)
	if is_instance_valid(sino):
		sino.visible = estado == "vencido"
	if is_instance_valid(fim):
		fim.barqueiro.visible = estado == "vencido"
	for i in baus.size():
		if is_instance_valid(baus[i]):
			baus[i].visible = not i in abertos and (i < baus.size() - 1 or estado == "vencido")


## Tela preta com o nome do andar enquanto ele é erguido.
func _fechar_cortina(n: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if is_instance_valid(_cortina):
		_cortina.queue_free()
	_cortina = CanvasLayer.new()
	_cortina.layer = 90
	add_child(_cortina)
	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.025, 0.04)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cortina.add_child(fundo)
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	fundo.add_child(caixa)
	for linha in [["FENDAS PROFUNDAS", 22, COR], [NOMES[n - 1], 52, Color(0.96, 0.92, 0.84)], ["Andar %d de %d" % [n, Planta.ANDARES], 24, Color(0.72, 0.76, 0.84)]]:
		var l := Label.new()
		l.text = linha[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", linha[1])
		l.add_theme_color_override("font_color", linha[2])
		caixa.add_child(l)
	fundo.modulate.a = 0.0
	Fx.play("noite", -6.0, 0.0)
	var tw := fundo.create_tween()
	tw.tween_property(fundo, "modulate:a", 1.0, 0.45)
	tw.tween_interval(1.6)
	tw.tween_property(fundo, "modulate:a", 0.0, 0.9)
	tw.tween_callback(_cortina.queue_free)


## A luz daqui para quem está aqui (main._update_lighting, por último). O que o mapa não refaz sozinho a cada passo fica
## guardado em `_de_cima` e volta quando a pessoa sai.
func iluminar(env: Environment, sol: DirectionalLight3D, lua: DirectionalLight3D, aqui: bool) -> void:
	if not aqui or andar < 1:
		for k in _de_cima:
			env.set(k, _de_cima[k])
		_de_cima = {}
		return
	if _de_cima.is_empty():
		for k in ["tonemap_mode", "adjustment_contrast", "adjustment_color_correction", "fog_height_density"]:
			_de_cima[k] = env.get(k)
	var l: Dictionary = Andar.LUZ[andar - 1]
	sol.light_energy = 0.0
	sol.visible = false
	lua.visible = true
	lua.light_energy = Andar.LUAR
	env.ambient_light_color = l["ambiente"]
	env.ambient_light_energy = Andar.AMBIENTE * clampf(float(Game.settings.get("brilho_noite", 100)) / 100.0, 0.6, 2.0)
	env.background_color = l["nevoa"]
	env.fog_light_color = l["nevoa"]
	env.fog_density = 0.006
	env.fog_height_density = 0.0
	env.tonemap_exposure = 1.0
	# a curva de cor do mapa puxa a sombra para o lilás, que é a cor da superfície; aqui embaixo é azul-tinta e bronze
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 0.92
	env.adjustment_color_correction = null


func foto() -> Array:
	if estado == "fechada":
		return []
	return [estado, semente, andar, gente, abertos, chefe_id, bolsas.filter(func(b) -> bool: return int(b["com"]) == 0).map(func(b) -> Array: return [b["id"], b["nome"], b["pos"]])]


func aplicar_rede(d: Array) -> void:
	var novo: String = "fechada" if d.is_empty() else String(d[0])
	if novo == "fechada":
		if estado != "fechada":
			desenhar("fim", CENTRO, [])
		return
	estado = novo
	if em_uso() and int(d[2]) > 0:
		# quem entrou na partida no meio, ou perdeu o aviso, ergue o andar por aqui
		if not d[4].is_empty() or planta.is_empty() or semente != int(d[1]) or andar != int(d[2]):
			_erguer(int(d[1]), int(d[2]), int(d[3]))
		for i in d[4]:
			if not int(i) in abertos:
				abertos.append(int(i))
	chefe_id = int(d[5])
	var ids := {}
	for x in d[6]:
		ids[int(x[0])] = true
		if not bolsas.any(func(b) -> bool: return int(b["id"]) == int(x[0])):
			_por_bolsa({"id": int(x[0]), "de": 0, "nome": String(x[1]), "itens": {}, "com": 0, "pos": x[2]})
	for b in bolsas.filter(func(q) -> bool: return not ids.has(int(q["id"]))):
		if is_instance_valid(b.get("no")):
			b["no"].queue_free()
		bolsas.erase(b)
	_aplicar_visual()
