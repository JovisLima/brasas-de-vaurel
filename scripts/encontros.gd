## Encontros pelo caminho:
## - viajantes que andam pelas trilhas de dia (F: conversar, e uma vez por dia ganhar uma lembrança);
## - acampamentos abandonados da Companhia do Lume, cinco bilhetes que contam uma história (F: ler);
## - lobos rondando um rebanho (a caça em si está em enemy.gd: o lobo persegue, o carneiro foge).
## Viajantes e acampamentos saem da semente e da hora do dia, então são iguais para todos no coop. O que
## já foi pego fica em Game.unlocks ("companhia:<i>", "viajante:<dia>:<i>"), que já vai no salvamento e na rede.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Pedras = preload("res://scripts/pedras.gd")
const Modelos = preload("res://scripts/modelos.gd")
const RelevoScript = preload("res://scripts/relevo.gd")

## Viajantes por dia, passo (m/s) e a hora em que tomam o rumo da vila.
const POR_DIA := 3
const PASSO := 1.55
const VOLTAR := 0.68
const CHEGAR := 0.92
## Lobos que rondam o rebanho e a que distância nascem dele.
const LOBOS := 2
const RONDA := 13.0

## [modelo, nome, lembrança {recurso: quantidade}, falas]
const VIAJANTES := [
	["ofc_andarilho", "Caio Estrada", {"couro": 1}, [
		"Ando de sino em sino. O de vocês é o último que ainda responde.",
		"Trilha boa é a que tem pegada dos dois lados. Se só tem pegada indo, não vá.",
		"Vi os corvos levantarem todos de uma vez, lá adiante. Corvo não se assusta à toa."]],
	["ofc_curandeira", "Mirta das Ervas", {"carne": 1, "sal": 1}, [
		"Junto erva de beira de lago. O que cresce perto da água a névoa demora a pegar.",
		"Sal na soleira, sal na ferida. O resto é conversa.",
		"Tem um acampamento vazio por aqui. A comida ainda estava na panela. Não mexi."]],
	["ofc_bardo", "Zé da Viola", {"madeira": 3}, [
		"Tinha uma companhia que cantava nesta estrada. Seis vozes. Faz tempo que não escuto.",
		"Toco para a névoa não achar que está sozinha. Ela fica mais mansa.",
		"Se a vila fizer festa, me chamem! Trabalho por sopa."]],
	["ofc_cacador", "Jandir Rastro", {"carne": 2}, [
		"Lobo de dia só quer carneiro. De noite ele não escolhe.",
		"Os carneiros correm antes de eu ver o lobo. Aprendi a olhar para eles, não para o mato.",
		"Pega esta carne. Cacei demais, e de noite ela só chama bicho."]],
	["ofc_batedor", "Teca Atalho", {"pedra": 3}, [
		"Conheço três atalhos. Dois a névoa comeu.",
		"Quer ver longe? Suba nas pedras. Quer viver muito? Desça antes do sol.",
		"Contei as tochas da muralha lá do alto. Dá uma saudade de porta."]],
]

## Acampamentos da Companhia do Lume, do mais perto da vila ao mais longe: [título, bilhete, achado].
const COMPANHIA := [
	["O primeiro pouso", "Dia 1. Somos seis: Dara, Nuno, os gêmeos Ivã e Cora, o velho Amaro e um cachorro cor de caramelo que ninguém chamou e que não vai embora.\n\nVamos achar de onde vem o silêncio e levar o lume até lá. Deixamos lenha seca para quem vier atrás.\n\nDara", {"madeira": 5}],
	["O pouso da cantoria", "Dia 9. O Nuno parou de cantar. Diz que a névoa canta de volta, meio tom abaixo, e que ontem ela sabia a letra.\n\nO cachorro rosna para o lado de onde a gente veio. Não gosto disso.\n\nDara", {"pedra": 5}],
	["O pouso dos gêmeos", "Dia 17. Cora acordou sem voz. Ivã fala pelos dois. Os sinos que a gente traz na mochila não fazem mais barulho: batem, e nada.\n\nDeixamos as mochilas pesadas aqui. Se servir para alguém, leve.\n\nDara", {"couro": 3}],
	["O pouso do Amaro", "Já não conto os dias. Enterramos o Amaro virado para o Sino-Brasa, como ele pediu. Cada um pôs uma pedra. O cachorro ficou deitado em cima até de manhã.\n\nO Nuno foi buscar água e a névoa respondeu com a voz dele. Não era ele.\n\nDara", {"sal": 4}],
	["O último pouso", "Se ouvir seu nome nesse silêncio, não responda.\n\nO lume está baixo e eu vou levá-lo mais um pouco. Soltei o cachorro: ele sabe o caminho da vila. Tem uma orelha caída e tem medo de trovão. Se ele chegar, deem a ele um lugar perto do fogo.\n\nDara", {"brasa": 5}],
]


class Ponto extends Node3D:
	var hit_radius := 0.9


var main
## [{pos, giro, ponto}] na ordem de COMPANHIA; bichos_vila.gd põe corvos neles.
var acampamentos: Array = []
var viajantes: Array = []  # [{no, modelo, quem, trilha, d0, d1, parado, anim}]
var _dia := -1
var _trilhas: Array = []


func montar() -> void:
	name = "Encontros"
	set_meta("relevo", true)
	# trilhas que saem da vila por terra firme, para os viajantes
	for t in main.relevo._trilhas:
		if not t.has("pts") or float(t["comp"]) < 60.0:
			continue
		var comeco: Vector3 = main.relevo.ponto_trilha(t, 0.0)[0]
		if Util.flat_dist(comeco, Vector3.ZERO) > main.MURO_RAIO + 8.0:
			continue
		var seco := _ate_onde_seco(t)
		if seco > 55.0:
			_trilhas.append([t, seco])
	_montar_companhia()


## Até que metro da trilha dá para ir a pé sem entrar na água.
func _ate_onde_seco(t: Dictionary) -> float:
	var d := 0.0
	while d < float(t["comp"]):
		var p: Vector3 = main.relevo.ponto_trilha(t, d)[0]
		if main.altura(p) < RelevoScript.MAR_NIVEL + 1.0 or main.em_lago(p, 0.5):
			return d - 6.0
		d += 3.0
	return float(t["comp"])


# ---------------------------------------------------------------- acampamentos abandonados

func _montar_companhia() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 6637
	var candidatos: Array = []
	for t in main.relevo._trilhas:
		if not t.has("pts"):
			continue
		var d := 25.0
		while d < float(t["comp"]) - 15.0:
			candidatos.append([t, d + rng.randf_range(-6.0, 6.0), 1.0 if rng.randf() < 0.5 else -1.0, rng.randf_range(6.5, 9.0)])
			d += 14.0
	var ocupados: Array = main.exploracao.pontos_ocupados() + main.ruinas.pontos_ocupados() + main.travessia.pontos_ocupados()
	for r in main.regioes:
		ocupados.append(r["centro"])
	var pedras := {}  # lugar (grade de 8 m) -> pedras do cenário
	for c in Pedras.copias(main):
		var o: Vector3 = c["t"].origin
		(pedras.get_or_add(Vector2i(floori(o.x / 8.0), floori(o.z / 8.0)), []) as Array).append(c)
	var bons: Array = []
	# embaralha com o sorteio próprio e fica com lugares afastados entre si
	for i in range(candidatos.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = candidatos[i]
		candidatos[i] = candidatos[j]
		candidatos[j] = tmp
	for afast in [85.0, 55.0, 35.0]:
		for c in candidatos:
			if bons.size() >= COMPANHIA.size():
				break
			var em: Array = main.relevo.ponto_trilha(c[0], c[1])
			var lado := Vector3(-em[1].z, 0, em[1].x) * float(c[2])
			var p: Vector3 = em[0] + lado * float(c[3])
			if _serve(p, ocupados, bons, afast) and not _com_pedra(p, pedras):
				bons.append({"pos": p, "para": -lado})
	bons.sort_custom(func(a, b): return a["pos"].length() < b["pos"].length())
	for i in bons.size():
		var b: Dictionary = bons[i]
		var giro := Util.yaw_for(b["para"])
		main._marcar(b["pos"])
		acampamentos.append({"pos": b["pos"], "giro": giro, "ponto": _pouso(i, b["pos"], giro, rng)})


func _serve(p: Vector3, ocupados: Array, bons: Array, afast: float) -> bool:
	if Util.flat_dist(p, Vector3.ZERO) < main.MURO_RAIO + 38.0 or main.plateau_at(p) == null or main.em_lago(p, 5.0):
		return false
	if main.altura(p) < RelevoScript.MAR_NIVEL + 2.0 or main.relevo.areia(p) > 0.3 or main.dist_trilha(p) < 5.5 or not main._livre(p, 4.2):
		return false
	var y0: float = main.altura(p)
	for k in 8:
		var q := p + Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * 3.2
		if absf(main.altura(q) - y0) > 0.9 or not main._livre(q, 1.8):
			return false
	for o in ocupados:
		if Util.flat_dist(p, o) < 17.0:
			return false
	for b in bons:
		if Util.flat_dist(p, b["pos"]) < afast:
			return false
	return true


## Há pedra em cima do lugar? As lajes dos desníveis não entram nas marcas do mapa (main._livre) e saíam por dentro da tenda.
func _com_pedra(p: Vector3, pedras: Dictionary) -> bool:
	var chao: Array = []
	for ix in range(-4, 5):
		for iz in range(-4, 5):
			var q := p + Vector3(ix, 0, iz) * 0.9
			if Util.flat_dist(p, q) <= 3.8:
				chao.append(Vector3(q.x, main.altura(q), q.z))
	var grade: Dictionary = Pedras._grade(chao)
	for kx in range(-2, 3):
		for kz in range(-2, 3):
			for c in pedras.get(Vector2i(floori(p.x / 8.0) + kx, floori(p.z / 8.0) + kz), []):
				if Pedras.cobre(c, grade) > 0.4:
					return true
	return false


## Um acampamento vazio, cada um com o que o bilhete conta. -Z local olha para a trilha.
func _pouso(i: int, pos: Vector3, giro: float, rng: RandomNumberGenerator) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Companhia%d" % i
	add_child(raiz)
	raiz.position = Vector3(pos.x, 0, pos.z)
	raiz.rotation.y = giro
	var poe := func(arquivo: String, alt: float, x: float, z: float, g: float, afunda := 0.03, tomba := Vector3.ZERO) -> Node3D:
		var no := Node3D.new()
		raiz.add_child(no)
		no.position = Vector3(x, 0, z)
		no.position.y = main.altura(raiz.to_global(no.position)) - afunda
		no.rotation = Vector3(tomba.x, g, tomba.z)
		Tripo.peca(no, arquivo, alt)
		return no
	# fogueira apagada, com cinza em volta, e um banco de tronco
	Util.moldar(Util.buraco(raiz, 0.95, Color(0.17, 0.15, 0.14), Vector3(0, main.altura(pos), 0)), main.relevo.altura_malha)
	poe.call("pr_fogueira", 0.4, 0.0, 0.0, rng.randf() * TAU, 0.05)
	var bz := main.altura(raiz.to_global(Vector3(-1.7, 0, 0.3))) as float
	var banco := Node3D.new()
	raiz.add_child(banco)
	banco.position = Vector3(-1.7, bz, 0.3)
	Tripo.objeto(banco, "acf_banco", Vector3(1.6, 0.4, 0.46), PI * 0.5 + 0.1)
	match i:
		0:
			poe.call("acf_tenda", 2.0, 0.6, 2.9, PI + 0.15)
			poe.call("pr_pilha_madeira", 0.7, 2.6, 1.0, 1.2)
			poe.call("pr_balde", 0.4, 1.3, -0.9, 0.4)
		1:
			poe.call("acf_tenda", 1.9, -0.8, 3.0, PI - 0.3)
			# a tenda do Nuno, arriada
			poe.call("acf_tenda", 1.5, 2.8, 1.7, 2.2, 0.35, Vector3(0.0, 0, 0.55))
			poe.call("pr_vaso", 0.5, 1.2, 0.9, 0.0, 0.05, Vector3(1.45, 0, 0))
		2:
			poe.call("acf_suprimentos", 0.9, 2.1, 1.0, 0.5)
			poe.call("pr_saco_sal", 0.55, 1.5, -0.7, 0.2, 0.02, Vector3(0, 0, 0.9))
			poe.call("pr_caixote", 0.55, -1.0, 2.2, 0.7, 0.04, Vector3(0.0, 0, 0.25))
			poe.call("acf_tenda", 1.9, 0.3, 3.1, PI)
		3:
			# o túmulo do Amaro: pedras em fila, uma lanterna e o cajado
			var rumo := (raiz.global_transform.basis.inverse() * (-pos.normalized())) as Vector3
			var g := atan2(rumo.x, rumo.z)
			for k in 7:
				var q := Vector3(2.1, 0, 1.1) + Vector3(sin(g), 0, cos(g)) * (k - 3) * 0.32 + Vector3(cos(g), 0, -sin(g)) * rng.randf_range(-0.22, 0.22)
				poe.call("nat_pedrinha", rng.randf_range(0.2, 0.32), q.x, q.z, rng.randf() * TAU, 0.05)
			var ponta := Vector3(2.1, 0, 1.1) + Vector3(sin(g), 0, cos(g)) * 1.35
			poe.call("kit_estaca_placa", 1.1, ponta.x, ponta.z, g)
			poe.call("acf_tenda", 1.9, -0.9, 3.0, PI + 0.2)
		_:
			poe.call("acf_tenda", 1.7, 1.0, 2.7, PI + 0.5, 0.3, Vector3(-0.35, 0, 0.3))
			poe.call("pr_caixote", 0.5, -0.9, 1.9, 0.3, 0.06, Vector3(0.7, 0, 0))
			poe.call("cz_ossos", 0.35, 2.4, -0.4, 0.8)
	# o bilhete, preso por uma pedra num caixote, com uma vela que ainda não apagou
	var bx := Vector3(-0.2, 0, -1.55)
	poe.call("pr_caixote", 0.5, bx.x, bx.z, 0.2)
	var alto: float = main.altura(raiz.to_global(bx)) + 0.5
	# tampa de tábuas (o caixote é aberto em cima)
	Util.mesh(raiz, Util.box(Vector3(0.66, 0.04, 0.5)), Color(0.36, 0.26, 0.17), Vector3(bx.x, alto, bx.z)).rotation.y = 0.2
	alto += 0.027
	var papel := Util.mesh(raiz, Util.box(Vector3(0.36, 0.012, 0.27)), Color(0.88, 0.8, 0.62), Vector3(bx.x, alto, bx.z))
	papel.rotation = Vector3(0.03, 0.35, 0.02)
	Util.mesh(raiz, Util.cyl(0.03, 0.035, 0.12, 8), Color(0.86, 0.8, 0.68), Vector3(bx.x + 0.2, alto + 0.05, bx.z - 0.1))
	Fx.fogo(raiz, Vector3(bx.x + 0.2, alto + 0.11, bx.z - 0.1), 0.14)
	var ponto := Ponto.new()
	ponto.set_meta("companhia", i)
	raiz.add_child(ponto)
	ponto.position = Vector3(bx.x, alto, bx.z)
	Util.sign_label(ponto, "Bilhete  (F)", Vector3(0, 0.75, 0)).pixel_size = 0.007
	return ponto


## Quantos bilhetes a partida já leu.
func lidos() -> int:
	var n := 0
	for i in COMPANHIA.size():
		if Game.unlocks.has("companhia:%d" % i):
			n += 1
	return n


# ---------------------------------------------------------------- viajantes

func _sortear_viajantes() -> void:
	for v in viajantes:
		if is_instance_valid(v["no"]):
			v["no"].queue_free()
	viajantes.clear()
	_a_caminho.clear()
	_dia = int(main.day)
	if _trilhas.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:viajantes:%d" % [int(main.semente), _dia])
	var quem := range(VIAJANTES.size())
	for k in mini(POR_DIA, _trilhas.size() + 1):
		var qi: int = quem.pop_at(rng.randi() % quem.size())
		var tr: Array = _trilhas[(k + _dia) % _trilhas.size()]
		var d1 := clampf(float(tr[1]) * rng.randf_range(0.6, 0.85), 45.0, 170.0)
		# não entra no acampamento dos guardas, no fim da trilha
		d1 = minf(d1, float(tr[0]["comp"]) - 24.0)
		var d0 := minf(rng.randf_range(16.0, 26.0), d1 - 15.0)
		_a_caminho.append({"quem": qi, "trilha": tr[0], "d0": d0, "d1": d1, "fase": rng.randf() * 60.0,
			"lado": rng.randf_range(-0.9, 0.9), "anim": "", "novo": true, "fala": rng.randi() % (VIAJANTES[qi][3] as Array).size()})


## Os sorteados que ainda não têm corpo: um por quadro (cada um custa uns 15 ms, e o amanhecer já tem muito o que montar).
var _a_caminho: Array = []


func _por_viajante(v: Dictionary) -> void:
	var dados: Array = VIAJANTES[int(v["quem"])]
	var no := Ponto.new()
	no.name = "Viajante%d" % viajantes.size()
	no.set_meta("viajante", viajantes.size())
	add_child(no)
	v["no"] = no
	v["modelo"] = Tripo.personagem(no, String(dados[0]), 1.78)
	var placa := Util.sign_label(no, String(dados[1]), Vector3(0, 2.15, 0))
	placa.pixel_size = 0.0065
	viajantes.append(v)


## Metros andados na trilha aos `t` segundos do dia: vai e volta entre d0 e d1, com paradas nas pontas.
func _vai_e_volta(v: Dictionary, t: float) -> Array:
	var comp: float = float(v["d1"]) - float(v["d0"])
	var anda := comp / PASSO
	const PARA := 9.0
	var u := fposmod(t + float(v["fase"]), 2.0 * (anda + PARA))
	if u < anda:
		return [float(v["d0"]) + u * PASSO, 1.0]
	u -= anda
	if u < PARA:
		return [float(v["d1"]), 0.0]
	u -= PARA
	if u < anda:
		return [float(v["d1"]) - u * PASSO, -1.0]
	return [float(v["d0"]), 0.0]


## [metros na trilha, sentido (1 indo, -1 voltando, 0 parado), velocidade]; vazio se já entrou na vila.
func _onde(v: Dictionary, h: float, dur: float) -> Array:
	if h < VOLTAR:
		var r := _vai_e_volta(v, h * dur)
		return [r[0], r[1], PASSO]
	var de: float = _vai_e_volta(v, VOLTAR * dur)[0]
	var tempo := (CHEGAR - VOLTAR) * dur
	var vel := maxf(PASSO, de / tempo)
	var d := de - (h - VOLTAR) * dur * vel
	return [d, -1.0, vel] if d > 1.0 else []


func _process(delta: float) -> void:
	if main == null or main.moradores == null or main.player == null or delta <= 0.0:
		return
	var h: float = main.moradores.hora()
	if main.preparo or main.state != "playing" or h < 0.0:
		for v in viajantes:
			v["no"].visible = false
			v["novo"] = true
		return
	if _dia != int(main.day):
		_sortear_viajantes()
	elif not _a_caminho.is_empty():
		_por_viajante(_a_caminho.pop_front())
	var dur: float = main.duracao_dia()
	for v in viajantes:
		var no: Node3D = v["no"]
		var r := _onde(v, h, dur)
		no.visible = not r.is_empty()
		if r.is_empty():
			continue
		var em: Array = main.relevo.ponto_trilha(v["trilha"], float(r[0]))
		var dir: Vector3 = em[1] * float(r[1])
		var alvo: Vector3 = em[0] + Vector3(-em[1].z, 0, em[1].x) * float(v["lado"])
		if v["novo"] or Util.flat_dist(no.position, alvo) > 30.0:
			v["novo"] = false
			no.position = alvo
		# para e olha para quem chega; depois aperta o passo e alcança o lugar dele
		var perto := _jogador_perto(no.position, 3.0)
		var anda := 0.0
		if perto != Vector3.INF and h < VOLTAR + 0.1:
			dir = perto - no.position
		else:
			var falta := alvo - no.position
			falta.y = 0.0
			anda = minf(falta.length() / delta, float(r[2]) * (1.9 if falta.length() > 1.5 else 1.15))
			if falta.length() > 0.02:
				no.position += falta.normalized() * minf(anda * delta, falta.length())
				if falta.length() > 0.5 or dir.length() < 0.1:
					dir = falta
		no.position.y = main.altura(no.position)
		dir.y = 0.0
		if dir.length() > 0.05:
			no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(dir.normalized()), clampf(delta * 6.0, 0.0, 1.0))
		var anim := "idle" if anda < 0.3 else ("walk" if anda < 2.6 else "run")
		if anim != v["anim"]:
			v["anim"] = anim
			Modelos.tocar(v["modelo"], anim)


func _jogador_perto(pos: Vector3, d: float) -> Vector3:
	for p in [main.player] + main.remotos.values():
		if p != null and is_instance_valid(p) and not p.dead and Util.flat_dist(p.global_position, pos) < d:
			return p.global_position
	return Vector3.INF


# ---------------------------------------------------------------- E

func estacoes() -> Array:
	var r: Array = []
	for a in acampamentos:
		r.append(a["ponto"])
	for v in viajantes:
		if v["no"].visible:
			r.append(v["no"])
	return r


func eh_estacao(n) -> bool:
	return n != null and (n.has_meta("companhia") or n.has_meta("viajante"))


func texto_prompt(n) -> String:
	if n.has_meta("companhia"):
		return "F: ler o bilhete" if not Game.unlocks.has("companhia:%d" % int(n.get_meta("companhia"))) else "F: reler o bilhete"
	return "F: falar com %s" % VIAJANTES[int(viajantes[int(n.get_meta("viajante"))]["quem"])][1]


## Anfitrião (ou solo): `who` apertou E.
func interagir(who, n) -> void:
	if n.has_meta("companhia"):
		_ler(who, int(n.get_meta("companhia")))
	else:
		_conversar(who, int(n.get_meta("viajante")))


func _ler(who, i: int) -> void:
	var c: Array = COMPANHIA[i]
	var chave := "companhia:%d" % i
	var texto := String(c[1])
	var fim: String = "Guardar o bilhete."
	if not Game.unlocks.has(chave):
		Game.unlocks[chave] = true
		_dar(who, c[2])
		texto += "\n\n" + "Achado no pouso: %s." % Game.cost_str(c[2])
		if lidos() == COMPANHIA.size():
			texto += "\n\n" + "Uma orelha caída, cor de caramelo... O Caramelo da vila é o cachorro da Companhia do Lume."
	Fx.play_em("pano", main.player.global_position if who == main.player else who.global_position, -8.0)
	main.menu.open("%s  (%d/%d)" % [String(c[0]), i + 1, COMPANHIA.size()], texto, [main._opt(fim, true, Callable())])


func _conversar(who, k: int) -> void:
	var v: Dictionary = viajantes[k]
	var d: Array = VIAJANTES[int(v["quem"])]
	var chave := "viajante:%d:%d" % [int(main.day), k]
	var falas: Array = d[3]
	var fala := String(falas[(int(v["fala"]) + (1 if Game.unlocks.has(chave) else 0)) % falas.size()])
	var opcoes: Array = []
	if not Game.unlocks.has(chave):
		var aceitar := func():
			if Game.unlocks.has(chave):
				return
			Game.unlocks[chave] = true
			_dar(who, d[2])
		opcoes.append(main._cartao("Aceitar a lembrança: %s" % Game.cost_str(d[2]), true, aceitar, main.icone_de(d[2]), {"nome": "Uma lembrança", "verbo": "Aceitar", "estado": "de graça", "recebe": d[2],
			"ficha": {"titulo": "Uma lembrança", "tipo": "Presente de %s, só uma vez por dia" % d[1]}}))
	opcoes.append(main._opt("Boa viagem.", true, Callable()))
	main.menu.open(String(d[1]), "\"%s\"" % fala, opcoes)


func _dar(who, coisas: Dictionary) -> void:
	if who == null or not is_instance_valid(who):
		return
	var k := 0
	for r in coisas:
		Game.coletar(who, r, int(coisas[r]))
		Fx.float_text(who.global_position + Vector3(0, 0.4 * k, 0), "+%d %s" % [int(coisas[r]), r], Color(0.9, 0.95, 0.8))
		k += 1
	Fx.play_em("madeira", who.global_position, -8.0)


# ---------------------------------------------------------------- lobos e rebanho

## Anfitrião, no começo e a cada amanhecer: dois lobos rondam um rebanho (carneiros ou lhamas) do dia.
func povoar_lobos() -> void:
	if main.exploracao == null:
		return
	var rebanhos: Array = []
	for id in main.exploracao.terras:
		for f in main.exploracao.terras[id]["fauna"]:
			if f["tipo"] in ["carneiro", "lhama"] and not main.na_nevoa(f["pos"]):
				rebanhos.append(f["pos"])
	if rebanhos.is_empty():
		return
	for g in main.guards:
		if g["area"] is String and g["area"] == "ronda" and is_instance_valid(g["no"]):
			return  # os de ontem ainda estão por aí
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:lobos:%d" % [int(main.semente), int(main.day)])
	var centro: Vector3 = rebanhos[rng.randi() % rebanhos.size()]
	for tentativa in 24:
		var a := rng.randf() * TAU
		var p := centro + Vector3(cos(a), 0, sin(a)) * RONDA
		if main.em_lago(p, 2.0) or main.relevo.inclinacao(p) > 0.35 or absf(main.altura(p) - main.altura(centro)) > 4.0:
			continue
		for j in LOBOS:
			var pos := p + Vector3(j * 1.6, 0, 0)
			pos.y = main.altura(pos) + 0.3
			var e = main.novo_guarda("lobo", pos)
			e.set_meta("origem", p)
			main.guards.append({"area": "ronda", "tipo": "lobo", "no": e})
		return
