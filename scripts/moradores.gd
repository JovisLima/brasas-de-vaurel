## Moradores da vila: cada um tem um ofício (Odete varre as portas, Bento martela na bancada, Zeca
## racha e carrega lenha, Rosa cuida da panela, Lia joga milho para as galinhas, o Joca corre com o
## cachorro). À tardinha sentam em volta da fogueira e depois se recolhem; em dia de colosso vão
## direto para casa, correndo. Na manhã depois de um colosso vencido tem festa em volta do sino.
## Tudo sai da hora do dia (que o coop já sincroniza) e da semente do mundo, então cada jogador vê
## os moradores no mesmo lugar sem mandar nada pela rede.
## A hora do dia diz onde cada um devia estar (onde()); quem anda até lá é o corpo, com as contas de
## multidao.gd: ninguém atravessa construção nem passa por dentro de outra pessoa. De noite e na chuva eles
## ficam dentro das casas (abrigo.gd).
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const PoseOficio = preload("res://scripts/pose_oficio.gd")
const VfxColeta = preload("res://scripts/vfx_mundo/coleta.gd")
const Tora = preload("res://scripts/tora.gd")

const PARADA := Vector2(4.0, 9.0)
const RAIO_FALA := 5.5
## Até onde (m do sino) ficam os postos de trabalho.
const LONGE := 20.5
## Toco de rachar lenha (m): a altura dele e de onde o Zeca bate, para o machado cair no meio da tora.
const TOCO_ALTO := 0.42
const DO_TOCO := 1.0
## Fração do dia em que todos já foram para casa.
const RECOLHER := 0.9

## Partes do dia: vão sentar à fogueira, levantam para ir embora; até onde vai a festa.
const SENTAR := 0.66
const LEVANTAR := 0.81
const FESTA_ATE := 0.34
## Em dia de colosso ninguém senta: correm para casa a partir daqui.
const MEDO := 0.72
## De manhã saem de casa um depois do outro (s entre eles).
const SAEM := 2.2
## Nos pontos soltos da vila cada um fica no seu canto, a esta distância do meio (m).
const RODA := 0.85
## Chegou quando está a menos de CHEGA do lugar; só anda de novo se o lugar mudar mais que SAI (m).
const CHEGA := 0.12
const SAI := 0.35
## O dia pulou mais que isto (s): aparece no lugar certo em vez de atravessar a vila correndo.
const SALTO := 2.5
## Mais longe que isto do sino (m) o jogador não vê a vila: o corpo vai direto para onde a hora manda.
const LONGE_DA_VILA := 75.0

## [nome, pele antiga, altura, tinta antiga, arquivo do Tripo, jeito de andar (PERFIS)]
const GENTE := [
	["Tia Odete", "adventurer", 1.6, Color(0.95, 0.85, 0.8), "npc_odete", "idosa"],
	["Bento Cardo", "criminal-masculine", 1.8, Color(0.8, 0.85, 0.7), "npc_bento", "adulto"],
	["Lia Funda", "skater-feminine", 1.8, Color(0.85, 0.8, 0.95), "npc_lia", "sossegada"],
	["Zeca Lenha", "skater-masculine", 1.92, Color(0.95, 0.8, 0.6), "npc_zeca", "firme"],
	["Rosa Sal", "cyborg-feminine", 1.7, Color(0.95, 0.92, 0.85), "npc_rosa", "apressada"],
	["Joca", "adventurer", 1.25, Color(0.9, 0.95, 0.8), "npc_joca", "crianca"],
]

## Meia largura do corpo de cada um (m), na ordem de GENTE.
const CORPO := [0.33, 0.34, 0.34, 0.38, 0.34, 0.27]

## Jeito de andar: velocidade (m/s), ritmo da animação, quanto tempo fica parado (× PARADA) e,
## para as crianças, a chance de cada trecho ser uma corrida (com a velocidade e o ritmo da corrida).
const PERFIS := {
	"idosa": {"vel": 0.8, "ritmo": 0.7, "pausa": 1.7},
	"sossegada": {"vel": 1.15, "ritmo": 0.85, "pausa": 1.3},
	"adulto": {"vel": 1.4, "ritmo": 1.0, "pausa": 1.0},
	"firme": {"vel": 1.35, "ritmo": 1.15, "pausa": 0.9},
	"apressada": {"vel": 1.35, "ritmo": 1.3, "pausa": 0.6},
	"crianca": {"vel": 1.7, "ritmo": 1.35, "pausa": 0.5, "corre": 0.4, "vel_corre": 3.2, "ritmo_corre": 1.15},
}

const FALAS := {
	"manha": ["Bom dia! A névoa baixou um pouco hoje.", "Cedo assim e o Ivo já bate o malho.", "Dormi ouvindo o sino. Dá coragem.", "Vai sair? Volte antes do escuro."],
	"tarde": ["Precisamos de mais madeira pra muralha.", "Os vigias dizem que vem mais gente da névoa esta noite.", "Ouvi que a Nena faz couraça boa com couro de Bruto.", "O pão de hoje saiu queimado. Culpa da brasa.", "Já viu as Salinas? Brilham até doer os olhos."],
	"fim": ["O sol já cai. Vou fechar a janela.", "Mais uma noite... segure o portão por nós.", "Escuta o vento. Eles estão vindo.", "Acenda as torres antes da névoa subir."],
	"colosso": ["A terra tremeu ontem. É um colosso?", "Dizem que o colosso desta noite é maior que a muralha.", "Se o portão cair, eu me escondo no poço."],
	"incendio": ["Fogo! Tragam água!", "Me ajuda aqui, sozinho eu não dou conta!", "O enxofre acendeu tudo!", "Corre, enche mais um balde no poço!", "Meu balde está furado, mas eu tento!"],
	"festa": ["O colosso caiu! Hoje ninguém trabalha antes do almoço!", "Dança, que essa noite a gente ganhou!", "Eu vi da janela! Vi o bicho tombar!", "Viva o Sino-Brasa! Viva vocês!"],
	"fogo": ["Senta um pouco. O fogo é de todos.", "Meu avô dizia que a névoa tem medo de história bem contada.", "Escuta... hoje dá pra ouvir os grilos.", "Quando isso tudo acabar, vou plantar macieiras lá fora."],
	"medo": ["Corre, corre! Ele vem hoje!", "Tranca a porta! Tranca tudo!", "Não quero nem olhar pra fora."],
	"chuva": ["Corre, que a chuva apertou!", "Pra dentro, pra dentro! Lá se foi o fogo!", "Vou acender a vela e esperar passar.", "Coitados dos vigias, vão ficar ensopados."],
	"tocha": ["A chuva passou. Bora acender isso de novo.", "Lenha molhada demora, mas pega."],
	"lenha": ["Lenha seca, fogo bom. Lenha molhada, só fumaça.", "Mais uma pilha e a noite passa quente."],
	"conserto": ["Esse portão aguentou por pouco. Deixa comigo.", "Uma cunha aqui, um prego ali... fica de pé."],
	"panela": ["Hoje tem caldo. Se sobrar, é seu.", "Falta sal. Sempre falta sal."],
	"galinhas": ["Essa rajada só bota ovo quando quer.", "Não corre perto delas, que elas param de botar!"],
	"vassoura": ["Varro a névoa de manhã, e de noite ela volta.", "Olha a bota suja, criatura!"],
	"portao": ["Um portão caiu! Ainda bem que o Ivo sabe brigar.", "Quem vai consertar aquele portão?"],
}

var main
var pontos: Array[Vector3] = []
## Lugares de ofício: índice em `pontos` -> para onde a pessoa olha enquanto trabalha.
var olhar_para := {}
## nome do posto -> índice em `pontos` (ou lista deles).
var postos := {}
## Onde as galinhas ciscam (bichos_vila.gd). INF se não coube.
var canteiro_galinhas := Vector3.INF
var _cenario: Node3D
var _tora: Node3D
var _relogio_preparo := 40.0
## Onde não se monta cenário: [centro, raio] (o sino com a base, casas, bancas, oficinas, baús).
var obstaculos: Array = []
## Caminho já calculado de cada pessoa entre dois pontos: lista de Vector3 desviando das construções.
var _caminhos := {}
## Quantos pontos do começo de `pontos` são soltos (o resto são postos de trabalho, bancos e portas).
var _soltos := 0
var gente: Array = []  # [{no, nome, casa, rota, fala_cd, balao, balao_t}]
## Quem está com o balão de fala aberto (um por vez).
var falando: Node3D = null


func montar() -> void:
	for g in gente:
		if is_instance_valid(g["no"]):
			g["no"].queue_free()
	gente.clear()
	pontos.clear()
	_caminhos.clear()
	_montar_obstaculos()
	_montar_postos()
	main.multidao.medir()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 7771
	var tentativas := 0
	while pontos.size() < 12 and tentativas < 400:
		tentativas += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(6.0, main.MURO_RAIO - 4.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if main._livre(p, 2.2) and _longe_dos_pontos(p, 3.5) and _fora_dos_obstaculos(p, 0.4) and _cabem_todos(p):
			pontos.append(p)
	if pontos.size() < 3:
		return
	# os sorteados vêm primeiro; os postos entram no fim da lista
	var livres := pontos.size()
	_soltos = livres
	_ligar_postos()
	for i in GENTE.size():
		var d: Array = GENTE[i]
		var no := Node3D.new()
		no.name = "Morador_%d" % i
		main.add_child(no)
		var modelo := Tripo.personagem(no, String(d[4]), float(d[2]))  # modelo do Tripo de cada morador
		var placa := Util.sign_label(no, String(d[0]), Vector3(0, float(d[2]) + 0.35, 0))
		placa.pixel_size = 0.006
		placa.modulate = Color(0.95, 0.92, 0.85, 0.75)
		var balao := Util.sign_label(no, "", Vector3(0, float(d[2]) + 0.8, 0))
		# balão pequeno, com quebra de linha; quem mostra e esconde é _falar (fora do grupo das placas)
		balao.remove_from_group("placas")
		balao.pixel_size = 0.0075
		balao.font_size = 40
		balao.outline_size = 14
		balao.outline_modulate = Color(0.18, 0.1, 0.06)
		balao.modulate = Color(1.0, 0.95, 0.82)
		balao.no_depth_test = true
		balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		balao.width = 520.0
		balao.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		balao.visible = false
		# rota do dia: uma sequência de pontos sorteada só desta pessoa
		var rota: Array = []
		var r2 := RandomNumberGenerator.new()
		r2.seed = int(main.semente) * 31 + i * 977
		var perfil: Dictionary = PERFIS[String(d[5])]
		# sorteio só do jeito (corridas da criança), separado para não mudar a rota de ninguém
		var r3 := RandomNumberGenerator.new()
		r3.seed = int(main.semente) * 53 + i * 131
		for k in 40:
			var corre := r3.randf() < float(perfil.get("corre", 0.0))
			var solto := [r2.randi() % livres, r2.randf_range(PARADA.x, PARADA.y) * float(perfil["pausa"]), corre, ""]
			var servico := _servico(String(d[0]), k, r3)
			if servico.is_empty():
				rota.append(solto)
			else:
				rota.append_array(servico)
				if k % 2 == 1:
					rota.append(solto)
		# a casa é a porta por onde a pessoa sai de manhã
		var casa_i: int = postos["soleira"][i]
		var casa: Vector3 = pontos[casa_i]
		no.global_position = casa
		gente.append({"no": no, "modelo": modelo, "nome": String(d[0]), "casa": casa, "casa_i": casa_i, "rota": rota, "fala_cd": rng.randf_range(2.0, 6.0), "balao": balao, "balao_t": 0.0, "anim": "", "perfil": String(d[5]),
			"indice": i, "pose": PoseOficio.criar(modelo, no, float(d[2])), "acao": "", "batidas": 0, "chave": "", "rota_dia": rota, "fim": {},
			"corpo": main.multidao.entrar(no, float(CORPO[i])), "t_ant": -1000.0, "chegou": true, "anda": Vector2.ZERO, "levando": ""})


## Os seis lugares em volta de um ponto solto estão livres de construções?
func _cabem_todos(p: Vector3) -> bool:
	for k in GENTE.size():
		var a := TAU * k / GENTE.size()
		if not main.multidao.livre(p + Vector3(cos(a), 0, sin(a)) * RODA, 0.45):
			return false
	return main.multidao.livre(p, 0.45)


# ---------------------------------------------------------------- postos de trabalho

## Um lugar livre dentro da muralha para montar um posto de trabalho.
func lugar(rng: RandomNumberGenerator, folga: float, de: float, ate: float) -> Vector3:
	var proibidos: Array = main.vila_arte._proibidos() if main.vila_arte != null else []
	for k in 700:
		var a := rng.randf() * TAU
		var r := rng.randf_range(de, ate)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var f := folga * (1.0 if k < 350 else 0.7)
		if not _fora_dos_obstaculos(p, f) or (main.vila_arte != null and main.vila_arte.na_rua(p, 1.9 + f * 0.6)):
			continue
		var ok := true
		for q in proibidos:
			if Util.flat_dist(p, q[0]) < maxf(float(q[1]) - 2.6, 1.2) + f:
				ok = false
				break
		if ok:
			return p
	return Vector3.INF


## Peça sólida do cenário de um posto (o jogador não atravessa; os moradores desviam).
func _peca(arquivo: String, alt: float, pos: Vector3, giro: float, raio: float) -> Node3D:
	var n := StaticBody3D.new()
	n.collision_layer = 64
	n.collision_mask = 0
	_cenario.add_child(n)
	n.position = pos
	Tripo.peca(n, arquivo, alt, Vector3.ZERO, giro)
	if raio > 0.0:
		var forma := CylinderShape3D.new()
		forma.radius = raio
		forma.height = 1.2
		Util.collider(n, forma, Vector3(0, 0.6, 0))
		obstaculos.append([pos, raio + 0.3])
	return n


## Monta o cenário dos ofícios. O sorteio é próprio (não muda o resto do mundo).
func _montar_postos() -> void:
	if _cenario != null and is_instance_valid(_cenario):
		_cenario.queue_free()
	_cenario = Node3D.new()
	_cenario.name = "PostosDosMoradores"
	_cenario.set_meta("relevo", true)
	main.add_child(_cenario)
	postos.clear()
	olhar_para.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 3301
	var fogo: Vector3 = main.PlantaVila.FOGUEIRA
	obstaculos.append([fogo, 0.8])
	# bancos de tronco em volta da fogueira, do lado de fora (o da praça fica livre para quem chega)
	var lado := fogo.normalized()
	var assentos: Array = []
	for i in 3:
		var dir := lado.rotated(Vector3.UP, deg_to_rad(-58.0 + 58.0 * i))
		var p := fogo + dir * 2.0
		var tronco := Node3D.new()
		_cenario.add_child(tronco)
		tronco.position = p
		tronco.rotation.y = Util.yaw_for(-dir)
		tronco.set_meta("banco", Vector2(1.75, 0.5))
		Tripo.objeto(tronco, "acf_banco", Vector3(1.75, 0.42, 0.5))
		obstaculos.append([p + dir * 0.25, 0.5])
		var ao_lado := dir.cross(Vector3.UP).normalized()
		for s in [-0.45, 0.45]:
			assentos.append([p + ao_lado * s - dir * 0.05, fogo])
	postos["fogo"] = assentos
	# lenha: cepo, pilha e o Zeca com o machado
	var c := lugar(rng, 1.5, 11.0, LONGE)
	if c != Vector3.INF:
		var d := -c.normalized()
		_tora = Tora.em_pe(_peca("nat_toco", TOCO_ALTO, c, rng.randf() * TAU, 0.3), TOCO_ALTO, Util.yaw_for(d))
		_peca("pr_pilha_madeira", 0.8, c + d.cross(Vector3.UP) * 1.35, Util.yaw_for(d), 0.55)
		postos["lenha"] = [[c - d * DO_TOCO, c]]
	postos["entrega"] = [[fogo + lado.rotated(Vector3.UP, deg_to_rad(105.0)) * 1.5, fogo]]
	# bancada do Bento
	c = lugar(rng, 1.4, 11.0, LONGE)
	if c != Vector3.INF:
		var d := -c.normalized()
		# a bigorna do lado esquerdo dele e perto da beira, para o martelo bater nela
		_peca("pr_bancada", 0.86, c, Util.yaw_for(-d), 0.55)
		postos["bancada"] = [[c + d * 0.72, c]]
	# panela da Rosa: caldeirão no fogo, com o caldo logo abaixo da boca e o cabo da concha do lado esquerdo dela
	c = lugar(rng, 1.4, 10.5, LONGE)
	if c != Vector3.INF:
		var d := -c.normalized()
		var n := _peca("acp_caldeirao", 0.9, c, Util.yaw_for(d) + rng.randf() * 0.6 - 0.3, 0.4)
		Util.buraco(n, 0.225, Color(0.58, 0.44, 0.2), Vector3(0, 0.58, 0))
		Fx.embers(n, Vector3(0, 0.15, 0), 0.4, 4)
		VfxColeta.vapor(n, Vector3(0, 0.62, 0))
		postos["panela"] = [[c + d * 0.72, c]]
	# canteiro das galinhas
	c = lugar(rng, 2.0, 11.0, LONGE - 0.5)
	if c != Vector3.INF:
		var d := -c.normalized()
		canteiro_galinhas = c
		_peca("pr_caixote", 0.6, c - d * 1.7, Util.yaw_for(d) + 0.2, 0.4)
		_peca("pr_balde", 0.38, c - d * 1.5 + d.cross(Vector3.UP) * 0.85, 0.0, 0.2)
		postos["galinhas"] = [[c + d * 1.4, c]]
	else:
		canteiro_galinhas = Vector3.INF
	# portas que a Odete varre e a frente dos portões (conserto do Bento)
	var portas: Array = []
	if main.vila_arte != null:
		for casa in main.vila_arte.casas:
			if casa["tipo"] == "banca":
				continue
			var frente := Basis(Vector3.UP, float(casa["giro"])) * Vector3(0, 0, 1)
			var raio := Vector2(float(main.vila_arte.TIPOS[casa["tipo"]]["largura"]), float(main.vila_arte.TIPOS[casa["tipo"]]["fundo"])).length() * 0.5 + 0.8
			var p: Vector3 = Vector3(casa["pos"].x, 0, casa["pos"].z) + frente * raio
			if _fora_dos_obstaculos(p, 0.05):
				portas.append([p, p + frente])
	postos["porta"] = portas
	var consertos: Array = []
	for g in get_tree().get_nodes_in_group("portoes"):
		var dir: Vector3 = g.dir
		# de frente para a torre da direita, à distância em que o martelo alcança a parede dela
		var torre: Vector3 = dir * main.MURO_RAIO + dir.cross(Vector3.UP).normalized() * 2.45
		consertos.append([torre - dir * 1.66, torre])
	postos["conserto"] = consertos
	# roda da festa em volta do sino
	var roda: Array = []
	var rr := float(main.bell.PATAMAR_RAIO) + 1.7 if main.bell != null else 6.2
	for i in GENTE.size():
		var a := deg_to_rad(18.0 + 24.0 * i)
		var p := Vector3(cos(a), 0, sin(a)) * rr
		roda.append([p, p * 1.6])
	postos["festa"] = roda
	# a porta da casa de cada um
	var soleiras: Array = []
	for d in GENTE:
		var s: Array = main.abrigo.soleira(String(d[0]))
		soleiras.append([s[0], s[0] + s[1]])
	postos["soleira"] = soleiras


## Põe os postos no fim da lista de pontos (a rota usa o índice).
func _ligar_postos() -> void:
	for nome in postos:
		var ids: Array = []
		for par in postos[nome]:
			olhar_para[pontos.size()] = par[1]
			ids.append(pontos.size())
			pontos.append(par[0])
		postos[nome] = ids


## O trabalho da vez de cada um: trechos [ponto, tempo, corre, ação, o que faz andando].
func _servico(nome: String, k: int, r: RandomNumberGenerator) -> Array:
	match nome:
		"Zeca Lenha":
			if not (postos.get("lenha", []) as Array).is_empty():
				return [[postos["lenha"][0], r.randf_range(13.0, 20.0), false, "rachar"], [postos["entrega"][0], 1.6, false, "", "carregar"]]
		"Bento Cardo":
			if not (postos.get("bancada", []) as Array).is_empty():
				return [[postos["bancada"][0], r.randf_range(16.0, 26.0), false, "martelar"]]
		"Tia Odete":
			var portas: Array = postos.get("porta", [])
			if not portas.is_empty():
				return [[portas[k % portas.size()], r.randf_range(10.0, 16.0), false, "varrer"]]
		"Rosa Sal":
			if not (postos.get("panela", []) as Array).is_empty():
				return [[postos["panela"][0], r.randf_range(15.0, 24.0), false, "mexer"]]
		"Lia Funda":
			if not (postos.get("galinhas", []) as Array).is_empty():
				return [[postos["galinhas"][0], r.randf_range(10.0, 15.0), false, "milho"]]
	return []


## A rota deste dia: a de sempre, com a festa na frente (dia seguinte a um colosso) ou, para o Bento,
## o portão que precisa de conserto. Muda só quando muda o dia ou o que o anfitrião mandou.
func _rota_do_dia(g: Dictionary) -> void:
	var viva = main.vila_viva
	var festa: bool = viva != null and viva.festa_hoje()
	var portao: int = viva.conserto if viva != null and String(g["nome"]) == "Bento Cardo" else -1
	# conserto que só pôde começar no meio do dia (a vila estava sob ataque)
	var desde: float = viva.conserto_desde if portao >= 0 else 0.0
	var chave := "%d:%s:%d:%d" % [int(main.day), festa, portao, int(desde)]
	if chave == String(g["chave"]):
		return
	g["chave"] = chave
	g["fim"] = {}
	var antes: Array = []
	var de := int(g["casa_i"])
	# saem de casa um depois do outro
	var saida := [de, 0.5 + SAEM * int(g["indice"]), false, "casa"]
	if festa:
		var p: int = postos["festa"][int(g["indice"])]
		var anda := _comprimento(caminho(de, p, int(g["indice"]))) / float(passo_de(g, true)["vel"]) + float(saida[1])
		antes.append([p, maxf(FESTA_ATE * main.duracao_dia() - anda, 5.0), true, "dancar" if int(g["indice"]) % 3 != 1 else "palmas"])
	if portao >= 0 and portao < (postos["conserto"] as Array).size():
		if desde > 0.0:
			antes = _ate(g, antes + (g["rota"] as Array), maxf(desde, FESTA_ATE * main.duracao_dia() if festa else 0.0))
		antes.append([postos["conserto"][portao], 70.0, false, "consertar"])
	g["rota_dia"] = [saida] + antes + (g["rota"] as Array)


## O que a pessoa faz até `fim` (s do dia): o passo dessa hora acaba ali mesmo e, se ela está andando, chega antes.
func _ate(g: Dictionary, passos: Array, fim: float) -> Array:
	var r: Array = []
	var de := int(g["casa_i"])
	var t := 0.0
	for passo in passos:
		if t >= fim:
			break
		t += _comprimento(caminho(de, int(passo[0]))) / float(passo_de(g, passo.size() > 2 and bool(passo[2]))["vel"])
		var p: Array = passo.duplicate()
		p[1] = clampf(fim - t, 0.0, float(passo[1]))
		t += float(p[1])
		r.append(p)
		de = int(passo[0])
	return r


## Está fazendo o quê, e onde (para os bichos, o som e os testes).
func acao_de(nome: String) -> String:
	for g in gente:
		if String(g["nome"]).begins_with(nome) and is_instance_valid(g["no"]) and g["no"].visible:
			return String(g["acao"])
	return ""


func no_de(nome: String) -> Node3D:
	for g in gente:
		if String(g["nome"]).begins_with(nome) and is_instance_valid(g["no"]):
			return g["no"]
	return null


## Onde a Lia está jogando milho agora (INF se não está).
func onde_joga_milho() -> Vector3:
	if acao_de("Lia") != "milho":
		return Vector3.INF
	var n := no_de("Lia")
	return n.global_position - n.global_transform.basis.z * 1.1


func _longe_dos_pontos(p: Vector3, d: float) -> bool:
	for q in pontos:
		if Util.flat_dist(p, q) < d:
			return false
	return true


## Fração do dia (0 de manhã, 1 no anoitecer); -1 à noite ou fora da temporada.
func hora() -> float:
	if main == null or main.is_night or main.state != "playing":
		return -1.0
	if main.preparo:
		return 0.35
	var dur: float = main.duracao_dia()
	return clampf(1.0 - float(main.phase_left) / maxf(dur, 1.0), 0.0, 1.0)


## Onde a pessoa está e se está andando, só pelo tempo do dia (igual em todos os jogadores).
## [posição, andando, direção, correndo, índice do último ponto alcançado, ação]
func onde(g: Dictionary, t_dia: float) -> Array:
	var de_i := int(g.get("casa_i", 0))
	var quem := int(g["indice"])
	var t := 0.0
	for passo in g.get("rota_dia", g["rota"]):
		var alvo_i := int(passo[0])
		var corre: bool = passo.size() > 2 and bool(passo[2])
		var trilha := caminho(de_i, alvo_i, quem)
		var comp := _comprimento(trilha)
		var anda := comp / float(passo_de(g, corre)["vel"])
		if t_dia < t + anda:
			var pd := _no_caminho(trilha, comp * (t_dia - t) / maxf(anda, 0.01))
			return [pd[0], true, pd[1], corre, de_i, String(passo[4]) if passo.size() > 4 else ""]
		t += anda
		de_i = alvo_i
		if t_dia < t + float(passo[1]):
			return [lugar_de(de_i, quem), false, Vector3.ZERO, false, de_i, String(passo[3]) if passo.size() > 3 else ""]
		t += float(passo[1])
	return [lugar_de(de_i, quem), false, Vector3.ZERO, false, de_i, ""]


## Onde a pessoa `quem` fica no ponto `i`. Nos pontos soltos cabem os seis, cada um no seu canto em volta do meio;
## posto de trabalho, banco e porta têm lugar certo.
func lugar_de(i: int, quem: int) -> Vector3:
	if i >= _soltos:
		return pontos[i]
	var a := TAU * quem / GENTE.size()
	return pontos[i] + Vector3(cos(a), 0, sin(a)) * RODA


## As obras dos jogadores mudaram (multidao.gd): os caminhos são refeitos na próxima vez que alguém precisar.
func esquecer_caminhos() -> void:
	_caminhos.clear()
	for g in gente:
		g["fim"] = {}


## O fim do dia de cada um, calculado uma vez: onde estava na hora de parar, o caminho até o banco da
## fogueira e o de casa. Com colosso à noite, vai direto para casa.
func _fim_do_dia(g: Dictionary, dur: float) -> Dictionary:
	var f: Dictionary = g["fim"]
	if not f.is_empty():
		return f
	var medo: bool = main.vila_viva != null and main.vila_viva.medo_hoje()
	var para := (MEDO if medo else SENTAR) * dur
	var de: Vector3 = onde(g, para)[0]
	f["medo"] = medo
	f["para"] = para
	if medo:
		f["volta"] = _a_estrela(de, g["casa"])
		f["sai"] = para
	else:
		var banco := int(postos["fogo"][int(g["indice"]) % (postos["fogo"] as Array).size()])
		var frente := pontos[banco].move_toward(olhar_para[banco], 0.75)
		f["banco"] = banco
		f["ida"] = _a_estrela(de, frente) + [pontos[banco]]
		f["volta"] = [pontos[banco]] + _a_estrela(frente, g["casa"])
		f["sai"] = LEVANTAR * dur
	return f


## Depois da hora de parar: mesmo formato de onde(). [.., .., .., .., .., ação]
func _tardinha(g: Dictionary, t: float, dur: float) -> Array:
	var f := _fim_do_dia(g, dur)
	if t < float(f["sai"]):
		var ida: Array = f["ida"]
		var vel := float(passo_de(g, false)["vel"])
		var d := (t - float(f["para"])) * vel
		if d < _comprimento(ida):
			var pd := _no_caminho(ida, d)
			return [pd[0], true, pd[1], false, 0, ""]
		return [ida[-1], false, Vector3.ZERO, false, int(f["banco"]), "sentar"]
	var volta: Array = f["volta"]
	var comp := _comprimento(volta)
	# anda no passo dela; se for longe, aperta o passo para chegar antes de RECOLHER
	var tempo: float = (RECOLHER - 0.01) * dur - float(f["sai"])
	var vel_v := maxf(float(passo_de(g, false)["vel"]), comp / maxf(tempo, 1.0))
	if f["medo"]:
		vel_v = maxf(vel_v, 3.4 if String(g["perfil"]) != "idosa" else 2.2)
	var dv := (t - float(f["sai"])) * vel_v
	if dv >= comp:
		return []  # já entrou
	var p := _no_caminho(volta, dv)
	return [p[0], true, p[1], vel_v > 2.6, 0, "medo" if f["medo"] else ""]


# ---------------------------------------------------------------- desvio dos obstáculos

func _montar_obstaculos() -> void:
	obstaculos.clear()
	if main.bell != null:
		obstaculos.append([Vector3(main.bell.global_position.x, 0, main.bell.global_position.z), float(main.bell.PATAMAR_RAIO) + 0.8])
	if main.vila_arte != null:
		for c in main.vila_arte.casas:
			var r := 1.7
			if String(c["tipo"]) != "banca":
				var t: Dictionary = main.vila_arte.TIPOS[c["tipo"]]
				r = Vector2(float(t["largura"]), float(t["fundo"])).length() * 0.5 + 0.5
			obstaculos.append([Vector3(c["pos"].x, 0, c["pos"].z), r])
	if main.vila_arte != null and main.vila_arte.poco != null:
		obstaculos.append([main.vila_arte.poco.position, 1.9])
	for n in [main.forge, main.altar, main.ilda, main.voz, main.tobias, main.pipa, main.quadro, main.bau_vila, main.missoes.quadro, main.pira.no] + main.chests:
		if n != null and is_instance_valid(n) and n is Node3D and Util.flat_dist(n.global_position, Vector3.ZERO) < main.MURO_RAIO:
			obstaculos.append([Vector3(n.global_position.x, 0, n.global_position.z), 1.6])
	for k in main.PlantaVila.PRODUTORAS:
		obstaculos.append([main.PlantaVila.PRODUTORAS[k], main.PlantaVila.PRODUTORA_RAIO])
	for b in main.multidao.bancas():
		obstaculos.append([b[0].origin, b[1].length() * 0.5])


func _fora_dos_obstaculos(p: Vector3, folga: float) -> bool:
	for o in obstaculos:
		if Util.flat_dist(p, o[0]) < float(o[1]) + folga:
			return false
	return true


## Caminho de um ponto a outro em volta das construções (multidao.gd). Fica guardado por pessoa e par de pontos;
## sem dizer quem, vai de meio a meio dos pontos.
func caminho(i: int, j: int, quem: int = -1) -> Array:
	var chave := (quem + 1) * 1000000 + i * 1000 + j
	if not _caminhos.has(chave):
		_caminhos[chave] = _a_estrela(pontos[i] if quem < 0 else lugar_de(i, quem), pontos[j] if quem < 0 else lugar_de(j, quem))
	return _caminhos[chave]


func _a_estrela(a: Vector3, b: Vector3) -> Array:
	var l: Array = []
	for q in main.multidao.caminho(Vector2(a.x, a.z), Vector2(b.x, b.z)):
		l.append(Vector3(q.x, 0, q.y))
	return l


func _reta_livre(a: Vector3, b: Vector3) -> bool:
	return main.multidao.ve(Vector2(a.x, a.z), Vector2(b.x, b.z))


func _comprimento(trilha: Array) -> float:
	var s := 0.0
	for k in range(1, trilha.size()):
		s += Util.flat_dist(trilha[k - 1], trilha[k])
	return s


## [posição, direção] a uma distância ao longo do caminho.
func _no_caminho(trilha: Array, d: float) -> Array:
	for k in range(1, trilha.size()):
		var a: Vector3 = trilha[k - 1]
		var b: Vector3 = trilha[k]
		var l := Util.flat_dist(a, b)
		if d <= l or k == trilha.size() - 1:
			var f := clampf(d / maxf(l, 0.01), 0.0, 1.0)
			return [a.lerp(b, f), (b - a).normalized()]
		d -= l
	return [trilha[-1], Vector3.ZERO]


## Animação, ritmo e velocidade de quem anda (ou corre, se for criança) com o jeito dessa pessoa.
func passo_de(g: Dictionary, correndo: bool) -> Dictionary:
	var pf: Dictionary = PERFIS.get(String(g.get("perfil", "adulto")), PERFIS["adulto"])
	if correndo and pf.has("vel_corre"):
		return {"anim": "run", "ritmo": float(pf["ritmo_corre"]), "vel": float(pf["vel_corre"])}
	return {"anim": "walk", "ritmo": float(pf["ritmo"]), "vel": float(pf["vel"])}


func _process(delta: float) -> void:
	if gente.is_empty():
		return
	var h := hora()
	var dur: float = main.duracao_dia() if main != null else 360.0
	if main.preparo:
		_relogio_preparo += delta
	# na Fenda ninguém vê a vila, mas a vida dela continua (o Bento, por exemplo, conserta o portão)
	var some: bool = main.masmorra != null and main.player != null and main.masmorra.dentro(main.player.global_position)
	var perto: bool = main.player != null and Util.flat_dist(main.player.global_position, Vector3.ZERO) < LONGE_DA_VILA and not some
	for g in gente:
		var no: Node3D = g["no"]
		if not is_instance_valid(no):
			continue
		var t := (h if h >= 0.0 else 1.0) * dur
		if main.preparo:
			# antes da partida o dia não anda: a rotina roda num relógio próprio
			t = fmod(_relogio_preparo, (SENTAR - 0.02) * dur)
		# o dia pulou (partida carregada, menu de teste, noite que virou dia): todo mundo já no lugar
		var pulou: bool = absf(t - float(g["t_ant"]) - delta) > SALTO
		g["t_ant"] = t
		_um_dia(g, t, h, dur, pulou, perto, delta)
		if some:
			no.visible = false


## A vez de uma pessoa: apagar fogo, entrar em casa ou seguir a rotina.
func _um_dia(g: Dictionary, t: float, h: float, dur: float, pulou: bool, perto: bool, delta: float) -> void:
	var no: Node3D = g["no"]
	if main.state != "playing":
		no.visible = false
		return
	# fogo na vila: larga a rotina e vai ajudar a apagar (brigada.gd)
	if h >= 0.0 and main.brigada != null and not main.abrigo.dentro(no) and main.brigada.conduz(g, delta):
		no.visible = true
		_agir(g, main.brigada.acao(g), delta)
		_falar(g, h, delta)
		return
	var r: Array = []
	if h >= 0.0:
		_rota_do_dia(g)
		if t >= (MEDO if main.vila_viva != null and main.vila_viva.medo_hoje() else SENTAR) * dur:
			r = _tardinha(g, t, dur) if h < RECOLHER else []
		else:
			r = onde(g, t)
	# de noite, antes de sair de manhã, na chuva e com a vila sob ataque: dentro de casa
	var em_casa: bool = r.is_empty() or String(r[5]) == "casa"
	if main.abrigo.conduz(g, em_casa, pulou or not perto, delta):
		_agir(g, main.abrigo.acao(g), delta)
		_falar(g, h, delta)
		return
	no.visible = true
	# a chuva apagou o fogo de que ela cuida: antes de tudo, vai acender (fogos_vila.gd)
	if perto and not pulou and main.fogos.conduz(g, delta):
		_agir(g, main.fogos.acao(g), delta)
	else:
		_seguir(g, r, pulou, perto, delta)
	_falar(g, h, delta)


## Leva o corpo até onde a hora do dia manda. Sozinho no caminho ele acompanha o ponto certo; se precisou esperar
## ou dar a volta em alguém, aperta o passo até alcançar.
func _seguir(g: Dictionary, r: Array, pulou: bool, perto: bool, delta: float) -> void:
	var no: Node3D = g["no"]
	var corpo = g["corpo"]
	var pos: Vector3 = r[0]
	var ps := passo_de(g, r[3])
	var antes := no.global_position
	var falta := Util.flat_dist(antes, pos)
	if pulou or not perto:
		main.multidao.largar(corpo, pos)
		g["chegou"] = not r[1]
		if r[1]:
			no.rotation.y = Util.yaw_for(r[2])
	else:
		if r[1]:
			g["chegou"] = false
		elif falta < CHEGA or (falta < 0.9 and main.multidao.ocupado(corpo, pos)):
			g["chegou"] = true
		elif falta > SAI:
			g["chegou"] = false
		corpo.firme = g["chegou"]
		if not g["chegou"]:
			main.multidao.andar(corpo, pos, float(ps["vel"]) * (1.0 if falta < 0.6 else (1.35 if falta < 2.0 else 1.8)), delta)
	corpo.firme = g["chegou"]
	var d := (no.global_position - antes) / maxf(delta, 0.001)
	var anda := (g["anda"] as Vector2).lerp(Vector2(d.x, d.z) if not pulou else Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))
	g["anda"] = anda
	var andando: bool = not g["chegou"] and (anda.length() > (0.15 if g["anim"] in ["walk", "run"] else 0.3) or (pulou and r[1]))
	if andando:
		if anda.length() > 0.2:
			no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(Vector3(anda.x, 0, anda.y).normalized()), clampf(8.0 * delta, 0.0, 1.0))
	elif g["chegou"]:
		_virar(g, int(r[4]), delta)
	# o que faz com as mãos: no posto, o ofício; no caminho, o que está levando
	if r[1]:
		g["levando"] = String(r[5])
	var acao := String(r[5]) if g["chegou"] or r[1] else String(g["levando"])
	# dança de verdade (clipe do modelo) no lugar da pose feita por conta
	var danca: bool = acao == "dancar" and not andando and (g["modelo"] as Node).has_meta("npc_clipes")
	_agir(g, "" if danca else acao, delta)
	g["acao"] = acao
	animar(g, String(ps["anim"]) if andando else ("dancar" if danca else "idle"), float(ps["ritmo"]))


## Quem chegou olha para o trabalho; nos pontos soltos, para quem está junto.
func _virar(g: Dictionary, i: int, delta: float) -> void:
	var no: Node3D = g["no"]
	var olha := Vector3.ZERO
	if olhar_para.has(i):
		olha = olhar_para[i] - no.global_position
	elif i < _soltos and gente.any(func(o): return o != g and o["chegou"] and o["no"].visible and Util.flat_dist(o["no"].global_position, pontos[i]) < RODA + 0.4):
		olha = pontos[i] - no.global_position
	olha.y = 0.0
	if olha.length() > 0.05:
		no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(olha.normalized()), clampf(6.0 * delta, 0.0, 1.0))


func animar(g: Dictionary, anim: String, ritmo: float = 1.0) -> void:
	if anim == g["anim"]:
		return
	g["anim"] = anim
	Modelos.tocar(g["modelo"], anim)
	var ap := (g["modelo"] as Node).get_node_or_null("Anim") as AnimationPlayer
	if ap != null:
		# a idosa respira devagar até parada; a criança não para quieta
		ap.speed_scale = ritmo if anim in ["walk", "run"] else clampf(ritmo, 0.8, 1.2)


## Põe a pose do ofício e o som/lascas de cada batida (só para quem está perto).
func _agir(g: Dictionary, acao: String, delta: float) -> void:
	g["acao"] = acao
	var pose = g["pose"]
	if pose == null:
		return
	pose.fazer(acao)
	pose.passar(delta)
	if int(pose.batidas) == int(g["batidas"]):
		return
	g["batidas"] = int(pose.batidas)
	var no: Node3D = g["no"]
	if main.player == null or not no.visible or Util.flat_dist(main.player.global_position, no.global_position) > 20.0:
		return
	var frente: Vector3 = no.global_position - no.global_transform.basis.z * 0.75
	match acao:
		"rachar":
			var alto := _tora.global_position + Vector3(0, 0.2, 0)
			var pe := Vector3(alto.x, no.global_position.y, alto.z)
			Fx.play_em("madeira", alto, -8.0, 0.12, 0.85)
			VfxColeta.batida(main, pe, "tronco", "madeira", {"alto": alto.y - pe.y, "raio": -0.2, "forca": 0.6, "para": no.global_transform.basis.z})
			_tora.rachar()
		"martelar", "consertar":
			Fx.play_em("madeira", frente + Vector3(0, 0.9, 0), -13.0, 0.1, 1.35)
			VfxColeta.martelada(main, frente + Vector3(0, 0.9, 0), 0.8)


func _falar(g: Dictionary, h: float, delta: float) -> void:
	var balao: Label3D = g["balao"]
	var longe: bool = main.player == null or Util.flat_dist(main.player.global_position, g["no"].global_position) > RAIO_FALA + 3.0
	if g["balao_t"] > 0.0:
		g["balao_t"] -= delta
		if g["balao_t"] <= 0.0 or longe or not main.hud.visible:
			g["balao_t"] = 0.0
			balao.visible = false
			balao.text = ""
			if falando == g["no"]:
				falando = null
	g["fala_cd"] -= delta
	if g["fala_cd"] > 0.0 or main.player == null or not main.hud.visible or (h < 0.0 and not String(g["acao"]) in ["medo", "chuva"]):
		return
	# uma fala por vez, e só de quem está mais perto do jogador
	if falando != null and is_instance_valid(falando):
		return
	if Util.flat_dist(main.player.global_position, g["no"].global_position) > RAIO_FALA or _mais_perto() != g:
		return
	# uma fala por vez: com vários moradores juntos na praça os balões se encavalavam
	for outro in gente:
		if outro != g and outro["balao_t"] > 0.0:
			g["fala_cd"] = randf_range(2.0, 5.0)
			return
	g["fala_cd"] = randf_range(14.0, 24.0)
	balao.text = fala(h, String(g["acao"]))
	balao.visible = true
	g["balao_t"] = 4.5
	falando = g["no"]


## O morador visível mais perto do jogador.
func _mais_perto() -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_d := INF
	for g in gente:
		var no: Node3D = g["no"]
		if not is_instance_valid(no) or not no.visible:
			continue
		var d := Util.flat_dist(main.player.global_position, no.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = g
	return melhor


## Uma fala que combina com a hora e com o que está acontecendo na vila.
func fala(h: float, acao: String = "") -> String:
	var do_oficio: String = {"rachar": "lenha", "carregar": "lenha", "consertar": "conserto", "mexer": "panela", "milho": "galinhas",
		"varrer": "vassoura", "sentar": "fogo", "medo": "medo", "chuva": "chuva", "tocha": "tocha", "acender": "tocha", "dancar": "festa", "palmas": "festa"}.get(acao, "")
	if do_oficio != "" and (do_oficio in ["medo", "chuva", "tocha", "festa", "conserto"] or randf() < 0.6):
		var lo: Array = FALAS[do_oficio]
		return String(lo[randi() % lo.size()])
	var grupo := "tarde"
	if h < 0.25:
		grupo = "manha"
	elif h > 0.7:
		grupo = "fim"
	if main.incendios != null and not main.incendios.vila.is_empty():
		grupo = "incendio"
	elif main.defesa != null and main.defesa.portao_caido() and randf() < 0.7:
		grupo = "portao"
	elif main.chefe_da_noite(int(main.day)) != "" and randf() < 0.5:
		grupo = "colosso"
	var l: Array = FALAS[grupo]
	return String(l[randi() % l.size()])
