## Travessia para as outras terras e ilhotas do mapa:
## - Barca: um cais de cada lado da água e uma barca com barqueiro entre eles (barca.gd). Na primeira vez é preciso
##   consertá-la (vale para o grupo todo e para a temporada). Depois é tocar o sino do cais: se ela estiver do outro lado, vem
##   buscar. Todos sobem a pé ou montados, falam com o barqueiro e andam pelo convés durante a viagem (10 a 15 s). Às vezes
##   acontece alguma coisa no caminho: algo sobe a bordo, a névoa fecha ou um baú passa boiando.
## - Pedra-Portal: na ilha há uma pedra apagada. Acesa com brasa, ela passa a ligar a ilha à pedra
##   gêmea na vila (ida e volta num instante).
## O conserto e a pedra acesa ficam em Game.unlocks ("balsa:<bioma>", "portal:<bioma>"), que já vai no salvamento e na rede.
##
## Coop: quem decide partidas e acontecimentos é o anfitrião (`foto`); cada máquina leva a sua cópia da barca pelo mesmo
## caminho e cuida só do próprio jogador. A posição de quem está a bordo viaja pela rede no espaço da barca (`bordo_de`), então
## um atraso não joga ninguém na água.
## Ninguém fica preso: do cais e do convés não se cai (`_prender`), quem morre a bordo renasce na vila, quem salva ou cai da
## conexão no caminho volta no cais, e quem aparecer dentro do mar sem barca vai para o cais mais perto (`_socorro`).
extends Node

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")
const VilaArteScript = preload("res://scripts/vila_arte.gd")
const Barca = preload("res://scripts/barca.gd")
const ChestScript = preload("res://scripts/chest.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const RotaCaravana = preload("res://scripts/rota_caravana.gd")
const RotaBarca = preload("res://scripts/rota_barca.gd")
const Lanternas = preload("res://scripts/lanternas.gd")

## O vidro do lampião no arquivo do cais (trv_cais).
const LAMPIAO := Vector3(-0.139, 0.227, -0.356)

## Quanto a Pedra-Portal pode virar para os lados (radianos): a câmera olha do sul e o portal tem de aparecer.
const PORTAL_GIRO := 0.55

const CUSTO_BARCA := {"madeira": 25, "pedra": 10}
const CUSTO_PORTAL := {"brasa": 8}
## A barca das ilhotas é menor de consertar.
const CUSTO_ILHOTA := {"madeira": 12}

## A viagem: o caminho leva VIAGEM.x segundos nas travessias curtas e VIAGEM.z a mais por metro além de PERTO, até VIAGEM.y;
## no fim ela vira a popa para o cais (VIRA) e
## encosta de ré (ENCOSTA). Vazia, vindo buscar alguém, anda PRESSA vezes mais rápido.
const VIAGEM := Vector3(8.8, 29.0, 0.115)
const PERTO := 45.0
const VIRA := 3.0
const ENCOSTA := 2.6
const PRESSA := 1.8
## Metros do cais onde ela vira.
const FOLGA := 7.0
## Metros entre um berço e o outro: menos que isto, a barca dá a volta pelo canal.
const ESTREITO := 24.0
## Com alguém do grupo ainda em terra, o barqueiro espera isto antes de soltar a corda.
const ESPERA := 5.0
## Tempo com a barca parada do lado errado antes de voltar para quem tocou o sino.
const DESCANSO := 3.0
## Metros entre os meios de duas barcas que se cruzam.
const ENTRE_BARCAS := 15.0
## O que pode acontecer no caminho (chance de cada um, por viagem com gente a bordo).
const ACASOS := {"monstros": 0.22, "bau": 0.18, "nevoa": 0.15}
const SOBE_A_BORDO := ["caranguejo", "marujo_sal", "peixe_homem", "lagosta"]
## A barca espera a luta acabar, mas não para sempre: quem sobrar volta para a água.
const LUTA_MAX := 40.0
const BAU_BOIANDO := {"madeira": Vector2i(5, 10), "sal": Vector2i(1, 4), "brasa": Vector2i(3, 7)}
## Nível em que o barqueiro para de avisar que a terra é perigosa. É só aviso: ele leva qualquer um.
const NIVEL_DA_TERRA := {"bosque": 3, "charco": 5, "gelo": 7, "cinzas": 9}
const NIVEL_POR_CAVEIRA := 2

## O cais (no espaço dele, -Z para a água): altura do tablado acima do mar e onde o meio do corpo pode ficar.
const TABLADO := 0.78
const CAIS := Rect2(-1.05, -7.45, 2.1, 9.3)
## Onde fica a barca encostada: o meio dela, no espaço do cais.
const ENCOSTADA := Vector3(-0.108, 0.0, -14.5)

var main
## Por ilha (bioma): {"nome", "cais_c", "cais_i", "portal_ilha", "portal_vila", "barca": Node3D, "bote"} e o estado da barca:
## "lado" (0 = cais_c, 1 = cais_i: onde está, ou de onde saiu), "viaja", "t" (s de viagem), "vazia", "conta" (s para sair, ou -1),
## "chamada" (lado que tocou o sino, ou -1), "folga" (s encostada), "acaso", "fez" (o acaso já aconteceu), "luta" (s).
var ilhas := {}
var _ordem: Array = []
var _estado := ""
var _t := 0.0
## Quem está em cima de um cais ou barca nesta máquina: id do corpo -> {"id": ilha, "em": "barca"/"cais_c"/"cais_i"}.
var _em := {}
## Cais por quadrado de CELULA m do mapa, para `piso` custar quase nada longe deles.
const CELULA := 16.0
var _celulas := {}
var _cais_todos: Array = []
var _mar: Node
## As rotas de planejar(), guardadas por preparar().
var rotas: Array = []
## O caminho da Caravana (rota_caravana.gd), ou null.
var _sal
var _na_agua := 0.0
var _perto: Array = []  # monstros perto de um cais ou barca com gente
var _conta_perto := 0


class Ponto extends Node3D:
	var hit_radius := 1.6


func _init() -> void:
	# depois de o jogador e os monstros andarem: aqui a barca anda e leva todos juntos
	process_physics_priority = 20


# ---------------------------------------------------------------- montagem

## Escolhe as rotas e abre no barranco a saída de cada cais. Chamado por main com o relevo pronto e o chão ainda por montar.
func preparar() -> void:
	# o cais por onde a Caravana do Sal chega e vai embora; as barcas usam a mesma grade do mar
	var sal := RotaCaravana.new(main, self)
	rotas = planejar(sal)
	for r in rotas:
		main.relevo.abrir_saida(r["de"], -r["dir_de"])
		main.relevo.abrir_saida(r["ate"], -r["dir_ate"])
	if sal.planejar(rotas):
		_sal = sal
		main.relevo.abrir_saida(sal.cais, -sal.para_agua)


func montar() -> void:
	for r in rotas:
		_criar_barca(r)
	if _sal != null:
		_cais("sal", "cais_sal", _sal.cais, _sal.para_agua)
	main.caravana.montar(_sal)
	for il in main.relevo.ilhas:
		var id := String(il["bioma"])
		if not ilhas.has(id):
			continue
		var c: Dictionary = ilhas[id]
		var centro: Vector3 = il["centro"]
		var para_vila := (Vector3.ZERO - centro).normalized()
		var lado_i := Vector3(-para_vila.z, 0, para_vila.x)
		c["portal_ilha"] = _portal(id, "portal_ilha", centro + para_vila * 17.0 - lado_i * 9.0, "Pedra-Portal")
		var na_vila := Vector3(centro.x, 0, centro.z).normalized() * 29.0
		c["portal_vila"] = _portal(id, "portal_vila", na_vila, "Portal para %s" % il["nome"])
	_atualizar()


## Onde ficam os cais e por onde passa cada barca: [{"id", "dados", "de", "ate" (os dois cais), "dir_de", "dir_ate" (de cada um
## para a água), "caminho"}]. Só conta com o relevo (tests/barca_rotas.gd confere muitos mapas de uma vez).
func planejar(sal) -> Array:
	var r: Array = []
	var longa := RotaBarca.new(main, self, sal)
	for il in main.relevo.ilhas:
		if il["trilha"] == null:
			continue
		var de: Vector3 = il["trilha"][0]
		var ate: Vector3 = il["trilha"][1]
		var dir := (ate - de)
		dir.y = 0.0
		var comp := dir.length()
		dir = dir / comp
		var lado := Vector3(-dir.z, 0, dir.x)
		# onde a trilha entra e sai da água
		var entra := -1.0
		var sai := -1.0
		var k := 0.0
		while k < comp:
			if main.relevo.no_mar(de + dir * k):
				if entra < 0.0:
					entra = k
				sai = k
			k += 1.0
		if entra < 0.0:
			continue
		# os cais ficam na beira do vau (a descida suave da trilha até a água), ao lado do caminho
		var rota := {"id": String(il["bioma"]), "dados": {"nome": il["nome"]}, "raso": INF}
		var saidas: Array = []
		for q in [3.6, -3.6, 12.0, -12.0, 20.0, -20.0]:
			var pe := _beira(de + lado * q, dir, entra + 6.0, -1.0)
			saidas.append([pe, dir, absf(q) + longa.subida(pe, dir)])
		var achada := longa.ate_a_ilha(saidas, ate, main.relevo.terra_de(ate), r)
		if not achada.is_empty():
			rota.merge(achada, true)
			r.append(rota)
			continue
		# não coube: a travessia curta, de uma margem do vau à outra
		for q in [3.6, -3.6]:
			_melhor_rota(rota, _beira(de + lado * q, dir, entra + 6.0, -1.0), _beira(de + lado * q, dir, sai - 6.0, 1.0))
		r.append(rota)
	for il in main.relevo.ilhotas:
		var rota := {"id": String(il["id"]), "dados": {"nome": il["nome"], "bote": true}, "raso": INF}
		var achada := longa.ate_a_ilhota(il, r)
		if not achada.is_empty():
			rota.merge(achada, true)
			r.append(rota)
			continue
		for e in _rotas_da_ilhota(il["centro"], float(il["raio"])):
			_melhor_rota(rota, _beira(e[4], e[0], float(e[2]) - 3.0, 1.0), _beira(e[4], e[0], float(e[1]) + 3.0, -1.0))
			if rota["raso"] == 0.0:
				break
		if rota.has("de"):
			r.append(rota)
	return r


## Fica com este par de cais em `rota` se a barca passar melhor por ele.
func _melhor_rota(rota: Dictionary, p_c: Vector3, p_i: Vector3) -> void:
	if rota["raso"] == 0.0:
		return
	var dir := ((p_i - p_c) * Vector3(1, 0, 1)).normalized()
	var t := _tracar(_berco_de(p_c, dir), _berco_de(p_i, -dir))
	if t[0] < rota["raso"]:
		rota.merge({"raso": t[0], "caminho": t[1], "de": p_c, "ate": p_i, "dir_de": dir, "dir_ate": -dir}, true)


## As travessias possíveis da ilhota até uma terra, da melhor para a pior: [direção, onde começa a água, onde volta a terra,
## custo, de onde sai a linha]. Vale a mais curta com praia baixa e fácil de andar dos dois lados (cada metro de barranco no
## cais conta como 12 m de água).
func _rotas_da_ilhota(centro: Vector3, raio: float) -> Array:
	var relevo = main.relevo
	var achadas: Array = []
	for k in 72:
		var a := TAU * k / 72.0
		var dir := Vector3(cos(a), 0, sin(a))
		for q in [0.0, -0.45, 0.45]:
			var origem: Vector3 = centro + Vector3(-dir.z, 0, dir.x) * raio * q
			var agua := -1.0
			var terra := -1.0
			var t := 2.0
			while t < raio + 260.0:
				var p := origem + dir * t
				if Vector2(p.x, p.z).length() > main.MAPA_RAIO - 6.0:
					break
				if relevo.no_mar(p):
					if agua < 0.0:
						agua = t
				elif agua > 0.0 and relevo.dist_terra(p, relevo.terra_de(p)) < 0.0:
					# chegou numa das cinco terras (outra ilhota no caminho não conta)
					terra = t
					break
				t += 1.0 if agua < 0.0 else 2.0
			if agua < 0.0 or terra < 0.0:
				continue
			var custo_rota := terra - agua
			for p in [origem + dir * (agua - 6.0), origem + dir * (terra + 6.0)]:
				custo_rota += 12.0 * maxf(0.0, relevo.altura(p) - RelevoScript.MAR_NIVEL - 1.8)
			for sobe in [ladeira(_beira(origem, dir, terra - 3.0, 1.0), dir), ladeira(_beira(origem, dir, agua + 3.0, -1.0), -dir)]:
				custo_rota += 150.0 * maxf(0.0, sobe - 0.5) + 600.0 * maxf(0.0, sobe - 0.9)
			achadas.append([dir, agua, terra, custo_rota, origem])
	achadas.sort_custom(func(x, y): return x[3] < y[3])
	return achadas.slice(0, 20)


## Anda pela trilha a partir de `k` (para trás se sentido < 0) até achar chão seco logo acima da água.
func _beira(origem: Vector3, dir: Vector3, k: float, sentido: float) -> Vector3:
	var p := origem + dir * k
	for i in 80:
		if main.relevo.altura(p) > RelevoScript.MAR_NIVEL + 0.5:
			return p
		p += dir * sentido * 0.5
	return p


## A maior ladeira (subida por metro andado) na saída de um cais em `p` para o lado `para_terra`. Poça de mar no caminho
## conta como paredão: a barreira da água passa por ela.
func ladeira(p: Vector3, para_terra: Vector3) -> float:
	var pior := 0.0
	var lado := Vector3(-para_terra.z, 0, para_terra.x)
	for q in [-1.6, 0.0, 1.6]:
		# o primeiro metro é do tablado
		var antes: float = main.relevo.altura(p + lado * q + para_terra)
		for k in range(1, 11):
			var h: float = main.relevo.altura(p + lado * q + para_terra * float(k))
			pior = maxf(pior, 1.5 if h < RelevoScript.MAR_NIVEL + 0.35 else absf(h - antes))
			antes = h
	return pior


## Os dois cais, a barca e os dois caminhos dela.
func _criar_barca(rota: Dictionary) -> void:
	var id: String = rota["id"]
	var c: Dictionary = rota["dados"]
	c.merge({"lado": 0, "viaja": false, "t": 0.0, "vazia": false, "conta": -1.0, "chamada": -1, "folga": 0.0, "acaso": "", "fez": false, "luta": 0.0})
	ilhas[id] = c
	_ordem.append(id)
	c["cais_c"] = _cais(id, "cais_c", rota["de"], rota["dir_de"])
	c["cais_i"] = _cais(id, "cais_i", rota["ate"], rota["dir_ate"])
	c["bercos"] = [_berco_de(rota["de"], rota["dir_de"]), _berco_de(rota["ate"], rota["dir_ate"])]
	c["caminho"] = rota["caminho"]
	var b := Barca.criar(main)
	c["barca"] = b
	b.global_transform = _berco(id, 0)
	# falar com o barqueiro
	var n := Ponto.new()
	n.hit_radius = 1.9
	n.set_meta("travessia", "barqueiro")
	n.set_meta("ilha", id)
	b.add_child(n)
	n.position = Barca.BARQUEIRO
	c["barqueiro"] = n


## A barca encostada no cais do lado `lado`.
func _berco(id: String, lado: int) -> Transform3D:
	return ilhas[id]["bercos"][lado]


## A barca encostada num cais em `pos` que olha para `para_agua`.
func _berco_de(pos: Vector3, para_agua: Vector3) -> Transform3D:
	var t := Transform3D(Basis(Vector3.UP, Util.yaw_for(para_agua)), pos) * Transform3D(Basis.IDENTITY, ENCOSTADA)
	t.origin.y = RelevoScript.MAR_NIVEL
	return t


## Os caminhos de ida e de volta, [Curve3D, Curve3D], do berço até a virada. Num braço de mar estreito a linha reta acabaria em
## 2 s: a barca dá uma volta larga pelo canal, por onde houver água funda dos dois lados do casco. Devolve [quanto raspa, caminhos].
func _tracar(a: Transform3D, b: Transform3D) -> Array:
	var frente := -a.basis.z
	var melhor: Array = []
	var menos := INF
	var vao := (b.origin - a.origin).dot(frente)
	var formas: Array = [Vector2(8, 6), Vector2(8, 5), Vector2(6, 5), Vector2(11, 5), Vector2(8, 4)] if vao < ESTREITO else [Vector2.ZERO, Vector2(8, 0), Vector2(14, 0), Vector2(20, 0), Vector2(27, 0)]
	for forma in formas:
		for q in [1.0, -1.0]:
			var l := Vector3(-frente.z, 0, frente.x) * float(q)
			var par := [_curva(a, b, l, forma, vao), _curva(b, a, l, forma, vao)]
			var raso := _raso(par[0]) + _raso(par[1])
			if raso < menos:
				menos = raso
				melhor = par
			if raso == 0.0:
				return [raso, melhor]
	return [menos, melhor]


## Largo: quase reto, saindo `forma.x` m para o lado `l`. Estreito: a volta tem 2 * `forma.y` m de largura e vai até
## `forma.x` + `forma.y` m para o lado.
func _curva(a: Transform3D, b: Transform3D, l: Vector3, forma: Vector2, vao: float) -> Curve3D:
	var f := -a.basis.z
	# num braço de mar bem estreito ela vira mais perto do cais de chegada, para a proa não varrer o de partida
	var fim := b.origin - b.basis.z * clampf(vao - 1.5, 2.0, FOLGA)
	var c := Curve3D.new()
	c.bake_interval = 0.5
	if vao < ESTREITO:
		var meio := (a.origin + b.origin) * 0.5
		var r := forma.y
		var k := r * 0.55
		c.add_point(a.origin, Vector3.ZERO, f * r)
		c.add_point(meio + l * forma.x + f * r, -l * forma.x * 0.6, l * k)
		c.add_point(meio + l * (forma.x + r), f * k, -f * k)
		c.add_point(meio + l * forma.x - f * r, l * k, -l * forma.x * 0.45)
		c.add_point(fim, l * forma.x * 0.45)
	else:
		c.add_point(a.origin, Vector3.ZERO, f * vao * 0.3)
		c.add_point((a.origin + fim) * 0.5 + l * forma.x, -f * vao * 0.22, f * vao * 0.22)
		c.add_point(fim, l * 9.0 - f * 3.0)
	return c


## Quanto do caminho passa por água rasa, por terra ou pela beira do mapa (0 = livre).
func _raso(c: Curve3D, raio: float = 0.0) -> float:
	var r := 0.0
	raio = main.MAPA_RAIO - 4.0 if raio == 0.0 else raio
	var comp := c.get_baked_length()
	var s := 0.0
	while s <= comp:
		var p := c.sample_baked(s)
		var f := (c.sample_baked(minf(s + 1.0, comp)) - c.sample_baked(maxf(s - 1.0, 0.0))).normalized()
		var l := Vector3(-f.z, 0, f.x)
		for q in [Vector2(0, 6.5), Vector2(0, -5.0), Vector2(2.7, 2.0), Vector2(-2.7, 2.0), Vector2(2.7, -4.0), Vector2(-2.7, -4.0)]:
			var o: Vector3 = p + f * q.y + l * q.x
			var h: float = main.relevo.altura(o) - RelevoScript.MAR_NIVEL
			if h > -0.4 or Vector2(o.x, o.z).length() > raio:
				r += 1.0 + maxf(h, 0.0)
		s += 2.0
	return r


## Os pontos do casco que não podem encostar no raso: o mesmo contorno de `_raso`, com a barca em `b`.
func _aperto(b: Transform3D) -> float:
	var r := 0.0
	for q in [Vector2(0, -7.2), Vector2(0, 5.6), Vector2(2.7, -2.0), Vector2(-2.7, -2.0), Vector2(2.7, 4.0), Vector2(-2.7, 4.0)]:
		var o: Vector3 = b * Vector3(q.x, 0, q.y)
		var h: float = main.relevo.altura(o) - RelevoScript.MAR_NIVEL
		if h > -0.4 or Vector2(o.x, o.z).length() > main.MAPA_RAIO - 4.0:
			r += 1.0 + maxf(h, 0.0)
	return r


## Quanto o casco raspa no fundo, na praia ou num dos dois cais, da partida à chegada, com as viradas (0 = passa livre).
func aperto_da_viagem(de: Transform3D, ate: Transform3D, curva: Curve3D) -> float:
	var r := 0.0
	var dura := _tempo(curva) + VIRA + ENCOSTA
	var t := 0.0
	while t <= dura:
		var b := _pose(de, ate, curva, t)
		r += _aperto(b)
		for berco in [de, ate]:
			# a ponta do cais, vista do berço (que fica a ENCOSTADA dela)
			var ponta: Vector3 = b.affine_inverse() * (berco * Vector3(0.108, 0, -ENCOSTADA.z + CAIS.position.y))
			if absf(ponta.x) < 3.4 and ponta.z > -8.2 and ponta.z < 5.9:
				r += 1.0
		if r > 0.0:
			return r
		t += 0.4
	return r


## Cais de tábuas que entra na água, com o sino de chamar a barca na entrada.
func _cais(id: String, tipo: String, pos: Vector3, para_agua: Vector3) -> Node3D:
	var n := Ponto.new()
	n.hit_radius = 2.6
	n.set_meta("travessia", tipo)
	n.set_meta("ilha", id)
	n.set_meta("terra", -para_agua)
	n.set_meta("relevo", true)
	main.add_child(n)
	pos.y = maxf(main.relevo.altura(pos), RelevoScript.MAR_NIVEL + 0.3)
	n.global_position = pos
	n.rotation.y = Util.yaw_for(para_agua)
	var nivel: float = RelevoScript.MAR_NIVEL - pos.y
	# cais do Tripo (a ponta com o lampião vai para a água); as estacas afundam no mar
	var cais := Tripo.objeto(n, "trv_cais", Vector3(0, 0, 8.4), 0.0, 4000)
	cais.scale.y *= CAIS_ALTO
	cais.position = Vector3(cais.position.x, nivel + TABLADO - float(cais.get_meta("altura")) * CAIS_ALTO * CAIS_TABUA, cais.position.z - 3.0)
	# as estacas do modelo são curtas: estas vão até o fundo
	for q in [Vector2(-0.95, -7.0), Vector2(0.95, -7.0), Vector2(-0.95, -4.4), Vector2(0.95, -4.4), Vector2(-0.95, -1.8), Vector2(0.95, -1.8)]:
		Util.mesh(n, Util.cyl(0.13, 0.16, 3.4, 7), Color(0.3, 0.22, 0.16), Vector3(q.x, nivel + TABLADO - 1.8, q.y))
	# o piso: o tablado e, do lado da terra, uma rampa que nasce do chão
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 1
	corpo.collision_mask = 0
	n.add_child(corpo)
	var y := nivel + TABLADO
	_laje(corpo, Vector3(0, y, 0.6), Vector3(0, y, -7.6))
	# margem mais alta que o tablado: a rampa sobe por cima do barranco, com a menor subida que passa dele
	var sobe := 0.0
	var topo := 0.0
	for k in 12:
		var z := -2.0 + k * 0.5
		var s: float = (main.relevo.altura(n.to_global(Vector3(0, 0, z))) - pos.y - y) / (z + 2.5)
		if s > sobe:
			sobe = s
			topo = z
	if sobe > 0.12:
		# acaba onde encosta no chão: mais longe, a ponta ficaria no ar e fecharia a passagem
		_laje(corpo, Vector3(0, y + sobe * (topo + 2.7) + 0.03, topo + 0.2), Vector3(0, y, -2.5))
		n.set_meta("rampa", Vector2(sobe, topo + 0.2))
	else:
		_laje(corpo, Vector3(0, y - 0.8, 2.6), Vector3(0, y, 0.5))
	n.set_meta("cais", true)
	Lanternas.marcar(cais, LAMPIAO)
	_guardar(n)
	if id == "sal":
		Util.sign_label(n, "Cais do Sal", Vector3(0, 2.4, 1.0)).modulate = Color(0.95, 0.9, 0.75)
		return n
	# o sino, ao lado da entrada
	var sino := Tripo.objeto(n, "trv_sino_cais", Vector3(0, 2.9, 0))
	var ps := Vector3(-1.75, 0, 1.1)
	ps.y = main.relevo.altura(n.to_global(ps)) - pos.y - 0.08
	sino.position += ps
	# o braço (na diagonal do modelo) aponta para a entrada do cais, atravessado na tela: de topo ninguém vê o sino
	sino.global_rotation.y = PI / 4.0 if n.global_basis.x.x > 0.0 else PI * 1.25
	n.set_meta("sino", sino)
	var placa := Util.sign_label(n, "Cais da barca", Vector3(0, 2.4, 1.0))
	placa.modulate = Color(0.75, 0.88, 1.0)
	return n


## Pontos do tablado e da saída de cada cais, e de toda a água por onde passa o casco, que nenhuma rocha pode cobrir (pedras.gd).
func chao_livre() -> Array:
	var r: Array = []
	for cel in _celulas:
		for n in _celulas[cel]:
			if Vector2i(floori(n.global_position.x / CELULA), floori(n.global_position.z / CELULA)) != cel:
				continue
			var z := -7.2
			while z < 7.5:
				for x in [-1.3, -0.65, 0.0, 0.65, 1.3]:
					var p: Vector3 = n.to_global(Vector3(x, 0, z))
					p.y = maxf(main.relevo.altura(p), RelevoScript.MAR_NIVEL + TABLADO) if z < 0.6 else main.relevo.altura(p)
					r.append(p)
				z += 0.6
	for q in _a_pe(0.6):
		for x in [-1.3, -0.65, 0.0, 0.65, 1.3]:
			var p: Vector3 = q[0] + q[1] * x
			p.y = main.relevo.altura(p)
			r.append(p)
	for id in _ordem:
		for lado in 2:
			var t := 0.0
			while t <= duracao(id, lado):
				var casco := pose(id, lado, t)
				for x in [-3.0, -1.5, 0.0, 1.5, 3.0]:
					for k in 11:
						r.append(casco * Vector3(x, 0.4, -7.7 + k * 1.35))
				t += 0.5
	return r


func _guardar(n: Node3D) -> void:
	_cais_todos.append(n)
	var cel := Vector2i(floori(n.global_position.x / CELULA), floori(n.global_position.z / CELULA))
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			var k: Vector2i = cel + Vector2i(dx, dz)
			if not _celulas.has(k):
				_celulas[k] = []
			_celulas[k].append(n)


## Altura do tablado do cais do Tripo, em fração da altura do modelo (o resto são as estacas).
const CAIS_TABUA := 0.3
const CAIS_ALTO := 1.35


func _laje(corpo: StaticBody3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var forma := BoxShape3D.new()
	forma.size = Vector3(2.9, 0.4, d.length())
	var cs := CollisionShape3D.new()
	cs.shape = forma
	corpo.add_child(cs)
	cs.basis = Basis.looking_at(d.normalized())
	cs.position = (a + b) * 0.5 - cs.basis.y * 0.2


## Pedra-Portal: o arco de pedra, o portal de brasa (quando acesa) e uma placa.
func _portal(id: String, tipo: String, pos: Vector3, texto: String) -> Node3D:
	var n := Ponto.new()
	n.hit_radius = 1.4
	n.set_meta("travessia", tipo)
	n.set_meta("ilha", id)
	n.set_meta("relevo", true)
	main.add_child(n)
	pos.y = main.altura(pos)
	n.global_position = pos
	n.rotation.y = clampf(wrapf(Util.yaw_for(Vector3(-pos.x, 0, -pos.z).normalized()), -PI, PI), -PORTAL_GIRO, PORTAL_GIRO)
	# Pedra-Portal do Tripo: arco de pedra com runas, com a fresta virada para a frente
	Tripo.objeto(n, "trv_pedra_portal", Vector3(0, 3.6, 0), -0.257)
	VilaArteScript.largo_no_relevo(n, 2.5, main.relevo.altura_malha)
	# acesa, o portal de brasa se abre na frente da fresta (portal_vfx.gd)
	PortalVfx.criar(n, {"forma": PortalVfx.SOLTO, "meio": Vector2(0.86, 1.3), "cor": Color(1.0, 0.5, 0.2), "pos": Vector3(0, 1.62, 0.62), "piso": -1.62})
	Util.sign_label(n, texto, Vector3(0, 3.4, 0)).modulate = Color(1.0, 0.8, 0.6)
	return n


# ---------------------------------------------------------------- estações e textos

## Lugares que o cenário e os recursos não podem cobrir: cais, portais e o caminho das barcas.
func pontos_ocupados() -> Array:
	var r: Array = []
	for id in ilhas:
		var c: Dictionary = ilhas[id]
		for k in ["cais_c", "cais_i", "portal_ilha", "portal_vila"]:
			if c.has(k):
				r.append(c[k].global_position)
			if k.begins_with("cais"):
				# a saída para a terra também: no barranco, uma rocha ali fechava o cais
				for m in [3.5, 7.0]:
					r.append(c[k].global_position + c[k].get_meta("terra") * m)
		for i in 2:
			r.append(_berco(id, i).origin)
			var curva: Curve3D = c["caminho"][i]
			var s := 4.0
			while s < curva.get_baked_length():
				r.append(curva.sample_baked(s))
				s += 5.0
	if _sal != null:
		r.append_array([_sal.cais, _sal.cais + _sal.para_agua * 5.0, _sal.berco.origin])
		for i in mini(4, _sal.terra.size() - 1):
			r.append(_sal.terra[i])
			r.append(_sal.terra[i].lerp(_sal.terra[i + 1], 0.5))
	for q in _a_pe(2.5):
		r.append(q[0])
	return r


## O começo da trilha a pé de cada cais novo e a do Tobias, do cais dele até a trilha da vila, a cada `passo` m:
## [[ponto, para o lado]].
func _a_pe(passo: float) -> Array:
	var r: Array = []
	var trilhas: Array = rotas.map(func(o): return o.get("a_pe", []))
	if _sal != null:
		trilhas.append(_sal.terra.slice(0, 2))
	for l in trilhas:
		for i in l.size() - 1:
			var lado: Vector3 = ((l[i + 1] - l[i]) * Vector3(1, 0, 1)).cross(Vector3.UP).normalized()
			var n := maxi(1, ceili(Util.flat_dist(l[i], l[i + 1]) / passo))
			for k in n + 1:
				r.append([l[i].lerp(l[i + 1], float(k) / n), lado])
	return r


func estacoes() -> Array:
	var r: Array = []
	for id in ilhas:
		var c: Dictionary = ilhas[id]
		for k in ["cais_c", "cais_i", "portal_ilha", "portal_vila"]:
			if c.has(k):
				r.append(c[k])
		if balsa_pronta(id) and not c["viaja"]:
			r.append(c["barqueiro"])
		if is_instance_valid(c.get("bau")) and not c["bau"].opened:
			r.append(c["bau"])
	return r


## As barcas e os cais a menos de `raio` m de `p`, para quem nada contornar (barca.contornar): [lugar, meia largura e meio
## comprimento, meio no eixo z].
func obstaculos_no_mar(p: Vector3, raio: float) -> Array:
	var r: Array = []
	for n in _cais_todos:
		if Util.flat_dist(n.global_position, p) < raio:
			r.append([n.global_transform, Vector2(2.0, 5.6), -3.2])
	# as barcas por último: apertado entre as duas, o bicho passa por baixo do cais, nunca por dentro do casco
	for b in main.get_tree().get_nodes_in_group("barcas"):
		if b.visible and Util.flat_dist(b.global_position, p) < raio:
			r.append([b.global_transform, Vector2(3.5, 8.2), -0.9])
	return r


## Os corpos de física dos cais (a caravana não conta o próprio cais como obstáculo).
func corpos_dos_cais() -> Array[RID]:
	var r: Array[RID] = []
	for cel in _celulas:
		for n in _celulas[cel]:
			for f in n.get_children():
				if f is StaticBody3D and not f.get_rid() in r:
					r.append(f.get_rid())
	return r


func eh_estacao(n) -> bool:
	return n != null and n.has_meta("travessia")


func balsa_pronta(id: String) -> bool:
	return Game.unlocks.has("balsa:" + id)


func portal_aceso(id: String) -> bool:
	return Game.unlocks.has("portal:" + id)


func custo(id: String) -> Dictionary:
	return CUSTO_ILHOTA if ilhas[id].get("bote", false) else CUSTO_BARCA


## Para onde a barca vai se sair do lado `lado`.
func _destino(id: String, lado: int) -> String:
	return String(ilhas[id]["nome"]) if lado == 0 else "a outra margem"


func texto_prompt(n) -> String:
	var id := String(n.get_meta("ilha"))
	var c: Dictionary = ilhas[id]
	var nome: String = c["nome"]
	match String(n.get_meta("travessia")):
		"cais_c", "cais_i":
			if not balsa_pronta(id):
				return "F: consertar a barca (%s)" % Game.cost_str(custo(id))
			var meu := 1 if String(n.get_meta("travessia")) == "cais_i" else 0
			if c["viaja"]:
				return "A barca está chegando" if meu != int(c["lado"]) else ("A barca volta em seguida" if int(c["chamada"]) == meu else "F: tocar o sino e chamar a barca")
			if int(c["lado"]) == meu:
				return "Suba na barca e fale com o barqueiro"
			return "A barca já vem" if int(c["chamada"]) == meu else "F: tocar o sino e chamar a barca"
		"barqueiro":
			return "A barca sai em %d s" % ceili(float(c["conta"])) if float(c["conta"]) > 0.0 else "F: falar com o barqueiro"
		"bau":
			return "F: abrir o baú"
		"portal_ilha":
			return "F: voltar à vila pela Pedra-Portal" if portal_aceso(id) else "F: acender a Pedra-Portal (%s)" % Game.cost_str(CUSTO_PORTAL)
		"portal_vila":
			return "F: ir para %s pelo portal" % nome if portal_aceso(id) else "Portal apagado: acenda a pedra gêmea em %s" % nome
	return ""


func interagir(who, n) -> void:
	var id := String(n.get_meta("ilha"))
	var c: Dictionary = ilhas[id]
	var nome: String = c["nome"]
	match String(n.get_meta("travessia")):
		"cais_c", "cais_i":
			if not balsa_pronta(id):
				main.menu.open("Cais da barca", "A barca para %s está encalhada, com um rombo no convés e a prancha solta.\nConsertar custa %s e vale para todo o grupo nesta temporada." % [nome, Game.cost_str(custo(id))], [
					main._opt("Consertar a barca", Game.can_pay(custo(id)), consertar.bind(id), Color(1.0, 0.85, 0.55)),
					main._opt("Agora não", true, Callable()),
				])
				return
			chamar(id, 1 if String(n.get_meta("travessia")) == "cais_i" else 0)
		"barqueiro":
			_falar(who, id)
		"bau":
			var achou: String = n.open_chest(who)
			if achou != "":
				main.hud.toast("O baú tinha: %s." % achou)
				_sinal("bau_aberto", id)
		"portal_ilha":
			if not portal_aceso(id):
				main.menu.open("Pedra-Portal", "Uma pedra antiga, gêmea de outra na vila. Com brasa ela acende de novo e liga %s à vila.\nCusta %s." % [nome, Game.cost_str(CUSTO_PORTAL)], [
					main._opt("Acender a pedra", Game.can_pay(CUSTO_PORTAL), acender.bind(id), Color(1.0, 0.6, 0.3)),
					main._opt("Agora não", true, Callable()),
				])
				return
			main.menu.open("Pedra-Portal", "Voltar para a vila?", [
				main._opt("Voltar à vila", true, teleportar_portal.bind(who, id, false), Color(1.0, 0.7, 0.4)),
				main._opt("Ficar", true, Callable()),
			])
		"portal_vila":
			if not portal_aceso(id):
				main.menu.open("Portal apagado", "Este portal só acende quando alguém acender a Pedra-Portal gêmea, lá em %s.\nAté lá, o jeito é ir de barca." % nome, [main._opt("Entendi", true, Callable())])
				return
			main.menu.open("Portal", "Ir para %s?" % nome, [
				main._opt("Atravessar o portal", true, teleportar_portal.bind(who, id, true), Color(1.0, 0.7, 0.4)),
				main._opt("Ficar", true, Callable()),
			])


func consertar(id: String) -> void:
	if balsa_pronta(id) or not Game.pay_cost(custo(id)):
		return
	var primeira: bool = not main.caravana.liberada()
	Game.unlocks["balsa:" + id] = true
	Fx.play("construir")
	main.aviso_para_todos("A barca para %s está pronta! Suba a bordo e fale com o barqueiro." % ilhas[id]["nome"], true)
	if primeira:
		main.aviso_para_todos("O Tobias soube da barca: a Caravana do Sal agora pode vir a Vaurel.", false)
	_atualizar()


func acender(id: String) -> void:
	if portal_aceso(id) or not Game.pay_cost(CUSTO_PORTAL):
		return
	Game.unlocks["portal:" + id] = true
	Fx.play("forja")
	main.aviso_para_todos("A Pedra-Portal de %s acendeu: o portal da vila leva até lá." % ilhas[id]["nome"], true)
	_atualizar()


func teleportar_portal(who, id: String, ida: bool) -> void:
	var c: Dictionary = ilhas[id]
	var destino: Node3D = c["portal_ilha"] if ida else c["portal_vila"]
	var aqui := destino.global_position
	# sai pela frente da pedra, à vista da câmera; se ali for água ou barranco, para o lado da vila
	var chega := aqui + destino.global_transform.basis.z * 2.3
	if main.relevo.no_mar(chega, 1.0) or absf(main.altura(chega) - aqui.y) > 1.2:
		var frente := Vector3(-aqui.x, 0, -aqui.z)
		chega = aqui + (frente.normalized() if frente.length() > 0.1 else Vector3.FORWARD) * 2.5
	_teleportar(who, chega + Vector3(0, 0.6, 0))


func _teleportar(who, pos: Vector3) -> void:
	pos.y = maxf(pos.y, main.altura(pos) + 0.6)
	who.ir_para(pos)
	if who.remoto:
		Rede.teleportar.rpc_id(who.peer_id, pos)


# ---------------------------------------------------------------- sino, barqueiro e partida (anfitrião)

## Alguém tocou o sino do cais do lado `lado`.
func chamar(id: String, lado: int) -> void:
	var c: Dictionary = ilhas[id]
	if not c["viaja"] and int(c["lado"]) == lado:
		main.hud.toast("A barca está aqui: suba a bordo e fale com o barqueiro.")
		return
	_sinal("sino", id, lado)
	if c["viaja"] and int(c["lado"]) != lado:
		return  # já está vindo para cá
	c["chamada"] = lado


func _falar(who, id: String) -> void:
	var c: Dictionary = ilhas[id]
	if c["viaja"]:
		return
	if float(c["conta"]) > 0.0:
		main.hud.toast("O barqueiro já vai soltar a corda.")
		return
	var lado := int(c["lado"])
	var texto := "\"Suba, suba. Levo você até %s num instante. Pode andar pelo convés, e o bicho vai junto.\"" % _destino(id, lado)
	var caveiras: int = main.Perigo.caveiras_da_terra(main, id) if lado == 0 else 0
	if caveiras > 0:
		texto += "\nPerigo de lá hoje: %d de %d caveiras." % [caveiras, main.Perigo.CAVEIRAS_MAX]
	var aviso := _aviso(who, id) if lado == 0 else ""
	if aviso != "":
		texto += "\n\"%s\"" % aviso
	else:
		texto += "\n\"%s\"" % main.pistas.do_barqueiro()
	var gente := a_bordo(id)
	if main.jogadores_na_partida() > 1:
		texto += "\nA bordo: %s." % (", ".join(gente.map(func(p): return _nome_de(p))) if not gente.is_empty() else "ninguém ainda")
	main.menu.open("Barqueiro", texto, [
		main._opt("Zarpar", true, zarpar.bind(id), Color(0.7, 0.85, 1.0)),
		main._opt("Ainda não", true, Callable()),
	])


## O que o barqueiro diz a quem parece despreparado para a terra do outro lado ("" = nada).
func _aviso(who, id: String) -> String:
	var falta: PackedStringArray = []
	# a terra endurece com os dias, e o nível que ele acha bastante sobe junto
	if NIVEL_DA_TERRA.has(id) and int(who.nivel) < int(NIVEL_DA_TERRA[id]) + NIVEL_POR_CAVEIRA * main.Perigo.caveiras_a_mais(main.day):
		falta.append("Lá os bichos são mais fortes que você. Se um deles tiver uma caveira em cima da cabeça, saia de onde o chão acender. Eu levo, mas fique perto do cais.")
	var traje: String = {"gelo": "traje_geada", "cinzas": "traje_brasa"}.get(id, "")
	if traje != "" and not who.trajes.has(traje):
		falta.append("Sem o %s, %s mata devagar: não vá longe da praia." % ["Traje de Geada" if id == "gelo" else "Traje de Brasa", "o frio" if id == "gelo" else "o calor"])
	return " ".join(falta)


func _nome_de(p) -> String:
	return String(p.nome_lobby) if String(p.nome_lobby) != "" else "Você" if p == main.player else "Jogador"


## Jogadores vivos em cima da barca.
func a_bordo(id: String) -> Array:
	var r: Array = []
	for p in main.get_tree().get_nodes_in_group("players"):
		if not p.dead and bordo_de(p) == id:
			r.append(p)
	return r


## Pediram para sair. Com alguém do grupo em terra, perto do cais, o barqueiro conta ESPERA segundos.
func zarpar(id: String) -> void:
	var c: Dictionary = ilhas[id]
	if c["viaja"] or float(c["conta"]) > 0.0 or not balsa_pronta(id):
		return
	if _ponte_no_caminho(id):
		main.hud.toast("Há um colosso atravessando: o barqueiro não sai até ele passar.")
		return
	var faltam := 0
	var cais: Node3D = c["cais_i" if int(c["lado"]) == 1 else "cais_c"]
	for p in main.get_tree().get_nodes_in_group("players"):
		if not p.dead and bordo_de(p) != id and Util.flat_dist(p.global_position, cais.global_position) < 60.0:
			faltam += 1
	if faltam == 0:
		_partir(id)
		return
	c["conta"] = ESPERA
	main.aviso_para_todos("A barca para %s sai em %d s. Subam a bordo!" % [_destino(id, int(c["lado"])), int(ESPERA)], false)
	_sinal("sino", id, int(c["lado"]))


func _ponte_no_caminho(id: String) -> bool:
	if not is_instance_valid(Efeitos.ponte):
		return false
	for p in (ilhas[id]["caminho"][0] as Curve3D).tessellate_even_length(5, 6.0):
		if _longe_da_linha(p, Efeitos.ponte.de, Efeitos.ponte.ate) < 14.0:
			return true
	return false


func _partir(id: String, vazia := false) -> void:
	var c: Dictionary = ilhas[id]
	c["conta"] = -1.0
	c["viaja"] = true
	c["t"] = 0.0
	c["vazia"] = vazia
	c["fez"] = false
	c["luta"] = 0.0
	c["acaso"] = "" if vazia else _sortear(id)
	if not vazia:
		main.pistas.prosa += 1
	if int(c["chamada"]) != int(c["lado"]):
		c["chamada"] = -1
	_tirar_bau(id)
	_sinal("parte", id)


## O acaso desta viagem. A primeira de cada barca é sempre tranquila.
func _sortear(id: String) -> String:
	if not Game.unlocks.has("barca:" + id):
		Game.unlocks["barca:" + id] = true
		return ""
	var d := randf()
	for k in ACASOS:
		d -= float(ACASOS[k])
		if d < 0.0:
			return k
	return ""


# ---------------------------------------------------------------- a viagem

func duracao(id: String, lado: int) -> float:
	return _no_caminho(id, lado) + VIRA + ENCOSTA


func _no_caminho(id: String, lado: int) -> float:
	return _tempo(ilhas[id]["caminho"][lado])


func _tempo(curva: Curve3D) -> float:
	return clampf(VIAGEM.x + (curva.get_baked_length() - PERTO) * VIAGEM.z, VIAGEM.x, VIAGEM.y)


## Onde a barca está a `t` segundos da partida do lado `lado`. A mesma conta no anfitrião e no convidado.
func pose(id: String, lado: int, t: float) -> Transform3D:
	return _pose(_berco(id, lado), _berco(id, 1 - lado), ilhas[id]["caminho"][lado], t)


func _pose(de: Transform3D, ate: Transform3D, curva: Curve3D, t: float) -> Transform3D:
	var comp := curva.get_baked_length()
	var d1 := _tempo(curva)
	var u := clampf(t / d1, 0.0, 1.0)
	var s := comp * lerpf(u, u * u * (3.0 - 2.0 * u), 0.8)
	var p := curva.sample_baked(s, true)
	var f := curva.sample_baked(minf(s + 6.5, comp), true) - curva.sample_baked(maxf(s - 6.5, 0.0), true)
	var giro := lerp_angle(de.basis.get_euler().y, Util.yaw_for(f.normalized()), smoothstep(0.2, 2.5, t))
	giro = lerp_angle(giro, ate.basis.get_euler().y, smoothstep(d1 - 1.2, d1 + VIRA, t))
	p = p.lerp(ate.origin, smoothstep(d1 + VIRA * 0.6, d1 + VIRA + ENCOSTA, t))
	return Transform3D(Basis(Vector3.UP, giro), p)


func _physics_process(delta: float) -> void:
	if main == null or main.relevo == null or main.no_lobby():
		return
	if _mar == null:
		_mar = main.get_node_or_null("Mar")
	for id in _ordem:
		_andar(id, delta)
	_juntar_monstros()
	if not Rede.cliente():
		for n in main.get_tree().get_nodes_in_group("bichos"):
			_bicho_a_bordo(n, delta)
	var p = main.player
	if p != null and is_instance_valid(p):
		if not p.dead:
			_prender(p)
		else:
			_soltar(p)
		_socorro(p, delta)
	for e in _perto:
		if is_instance_valid(e) and e.is_inside_tree():
			_prender(e)


func _andar(id: String, delta: float) -> void:
	var c: Dictionary = ilhas[id]
	var b: Node3D = c["barca"]
	var antes := b.global_transform
	var agora := antes
	b.quer_prancha = not c["viaja"]
	if c["viaja"]:
		var lado := int(c["lado"])
		var dura := duracao(id, lado)
		if not Rede.cliente():
			_acaso(id, delta)
		# a corda só solta depois que a prancha sobe
		if b.prancha < 0.35:
			c["t"] = minf(float(c["t"]) + delta * _ritmo(id), dura)
		agora = pose(id, lado, float(c["t"]))
		b.remando = _ritmo(id) > 0.0
		if float(c["t"]) >= dura and not Rede.cliente():
			_chegou(id)
	else:
		b.remando = false
		c["folga"] = float(c["folga"]) + delta
		agora = _berco(id, int(c["lado"]))
		if float(c["conta"]) > 0.0:
			c["conta"] = float(c["conta"]) - delta
			if float(c["conta"]) <= 0.0 and not Rede.cliente():
				_partir(id)
		elif not Rede.cliente() and int(c["chamada"]) >= 0:
			if int(c["chamada"]) == int(c["lado"]):
				c["chamada"] = -1
			elif float(c["folga"]) > DESCANSO and b.pronta() and a_bordo(id).is_empty() and not _ponte_no_caminho(id):
				_partir(id, true)
	if b.visible:
		agora.origin.y = RelevoScript.MAR_NIVEL + sin(_t * 1.1 + antes.origin.x) * 0.035
	if not agora.is_equal_approx(antes):
		b.global_transform = agora
		if b.visible:
			_levar(b, antes, agora)
		for q in main.remotos.values():
			if is_instance_valid(q) and q.bordo == id:
				q.alvo_pos = agora * (q.bordo_pos as Vector3)


## Velocidade da barca agora (1 = normal): vazia ela corre, na névoa vai devagar; com monstro a bordo ou o caminho fechado, para.
func _ritmo(id: String) -> float:
	var c: Dictionary = ilhas[id]
	if float(c["luta"]) > 0.0 or _fechado(id):
		return 0.0
	if c["vazia"]:
		return PRESSA
	return 0.6 if c["acaso"] in ["nevoa", "bau"] and _no_meio(id) else 1.0


## Tem outra barca passando na frente, ou a ponte de um colosso? Só para se parada ela ficar fora do caminho dele.
func _fechado(id: String) -> bool:
	var c: Dictionary = ilhas[id]
	var aqui: Vector3 = c["barca"].global_position
	var passo := PRESSA if c["vazia"] else 1.0
	var t := float(c["t"])
	if is_instance_valid(Efeitos.ponte) and Util.flat_dist(Efeitos.ponte.global_position, aqui) < 150.0:
		var de: Vector3 = Efeitos.ponte.de
		var ate: Vector3 = Efeitos.ponte.ate
		if _longe_da_linha(aqui, de, ate) > 13.5 and _longe_da_linha(pose(id, int(c["lado"]), t + 1.2 * passo).origin, de, ate) < 13.5:
			return true
	# quem tem a vez: o Tobias e, entre as outras, a que vem antes na lista
	var outras: Array = []
	var tobias: Node3D = main.caravana.barca
	if tobias != null and tobias.visible:
		outras.append([tobias, main.caravana.barca_daqui_a])
	for o in _ordem.slice(0, _ordem.find(id)):
		var b: Dictionary = ilhas[o]
		if b["viaja"]:
			outras.append([b["barca"], func(s: float) -> Vector3: return pose(o, int(b["lado"]), float(b["t"]) + s * (PRESSA if b["vazia"] else 1.0)).origin])
	for o in outras:
		if Util.flat_dist(o[0].global_position, aqui) > 110.0:
			continue
		var bate := false
		var parada := INF
		for k in 9:
			var dela: Vector3 = o[1].call(k * 0.7)
			bate = bate or Util.flat_dist(dela, pose(id, int(c["lado"]), t + k * 0.7 * passo).origin) < ENTRE_BARCAS
			parada = minf(parada, Util.flat_dist(dela, aqui))
		if bate and parada >= ENTRE_BARCAS:
			return true
	return false


static func _longe_da_linha(p: Vector3, a: Vector3, b: Vector3) -> float:
	var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
	return q.distance_to(Vector2(p.x, p.z))


## O trecho do caminho em que os acasos acontecem.
func _no_meio(id: String) -> bool:
	var u := float(ilhas[id]["t"]) / _no_caminho(id, int(ilhas[id]["lado"]))
	return u > 0.3 and u < 0.75


func _chegou(id: String) -> void:
	var c: Dictionary = ilhas[id]
	c["lado"] = 1 - int(c["lado"])
	c["viaja"] = false
	c["t"] = 0.0
	c["folga"] = 0.0
	c["acaso"] = ""
	c["luta"] = 0.0
	_sinal("chega", id, int(c["lado"]))


## Tudo o que está em cima do convés anda e gira com a barca.
func _levar(b: Node3D, antes: Transform3D, agora: Transform3D) -> void:
	var volta := antes.affine_inverse()
	var giro := wrapf(agora.basis.get_euler().y - antes.basis.get_euler().y, -PI, PI)
	var vira := Basis(Vector3.UP, giro)
	for n in _soltos():
		var l: Vector3 = volta * n.global_position
		if absf(l.x) > 2.6 or l.z < -5.0 or l.z > 8.2 or l.y < -1.5 or l.y > 5.0:
			continue
		n.global_position = agora * l
		if n.has_meta("alvo"):
			n.set_meta("alvo", agora * (volta * (n.get_meta("alvo") as Vector3)))
		# quem mede a própria velocidade pelo chão que andou não conta o que a barca andou
		for par in [[n, "_passo_ultimo"], [n, "_chao_cavaleiro"], [n.get("corpo"), "_pos_ant"], [n.get("modelo"), "_pos_ant"], [n.get("modelo"), "_chao_ant"]]:
			if par[0] is Object and par[1] in par[0] and par[0].get(par[1]) != Vector3.INF:
				par[0].set(par[1], agora * (volta * (par[0].get(par[1]) as Vector3)))
		if "facing" in n:
			n.facing = vira * (n.facing as Vector3)
		if n.get("visual") is Node3D:
			n.visual.rotation.y += giro
		else:
			n.rotation.y += giro


func _soltos() -> Array:
	var arv: SceneTree = main.get_tree()
	var r: Array = arv.get_nodes_in_group("players") + arv.get_nodes_in_group("bichos") + main.mascotes.nos.values().filter(func(n): return is_instance_valid(n))
	return r + (main.inimigos_rede.values().filter(func(e): return is_instance_valid(e)) if Rede.cliente() else _perto.filter(func(e): return is_instance_valid(e)))


# ---------------------------------------------------------------- quem está em cima

## Em que barca este jogador está ("" = nenhuma).
func bordo_de(p) -> String:
	if p.remoto:
		return p.bordo
	var e: Dictionary = _em.get(p.get_instance_id(), {})
	return String(e["id"]) if e.get("em", "") == "barca" else ""


## Para a rede: [barca, posição nela], ou [] em terra.
func foto_bordo(p) -> Array:
	var id := bordo_de(p)
	if p.remoto:
		return [] if id == "" else [id, p.bordo_pos]
	return [] if id == "" else [id, ilhas[id]["barca"].global_transform.affine_inverse() * p.global_position]


## Personagem de outro jogador: a posição que chegou vale no espaço da barca em que ele está.
func receber_bordo(p, b: Array) -> void:
	p.bordo = String(b[0]) if b.size() == 2 and ilhas.has(b[0]) else ""
	if p.bordo != "":
		p.bordo_pos = b[1]
		p.alvo_pos = ilhas[p.bordo]["barca"].global_transform * p.bordo_pos


## Altura do tablado de um cais ou do convés de uma barca em `p`, ou -INF. Chamado por main.altura.
func piso(p: Vector3) -> float:
	var melhor := -INF
	for n in _celulas.get(Vector2i(floori(p.x / CELULA), floori(p.z / CELULA)), []):
		var l: Vector3 = n.global_transform.affine_inverse() * p
		var rampa: Vector2 = n.get_meta("rampa", Vector2(0, 0.6))
		if absf(l.x) < 1.45 and l.z > -7.6 and l.z < rampa.y:
			melhor = RelevoScript.MAR_NIVEL + TABLADO + rampa.x * maxf(0.0, l.z + 2.5)
	for id in _ordem:
		var b: Node3D = ilhas[id]["barca"]
		if not b.quebrada and absf(b.position.x - p.x) < 9.0 and absf(b.position.z - p.z) < 9.0:
			melhor = maxf(melhor, b.position.y + b.piso(b.global_transform.affine_inverse() * p))
	return melhor


## Segura no cais e no convés quem está em cima deles: não há parede de física, a borda é esta conta. De um para o outro só se
## passa com a barca encostada e a prancha deitada.
func _prender(p) -> void:
	var k: int = p.get_instance_id()
	var pos: Vector3 = p.global_position
	var e: Dictionary = _em.get(k, {})
	if e.is_empty():
		e = _entrar(p, pos)
		if e.is_empty():
			return
		_em[k] = e
		if _mar != null:
			p.add_collision_exception_with(_mar)
	var id: String = e["id"]
	if not ilhas.has(id):
		# o Cais do Sal: só o tablado
		var cais: Node3D = e["cais"]
		var lc: Vector3 = cais.global_transform.affine_inverse() * pos
		var qc := Vector3(clampf(lc.x, CAIS.position.x, CAIS.end.x), lc.y, clampf(lc.z, CAIS.position.y, CAIS.end.y))
		if lc.distance_to(qc) > 5.0 or lc != qc and _seco(pos):
			_soltar(p)
		elif lc != qc:
			p.global_position = cais.global_transform * qc
		return
	var c: Dictionary = ilhas[id]
	var b: Node3D = c["barca"]
	var aberta: bool = balsa_pronta(id) and not c["viaja"] and b.pronta()
	var cais_dela := "cais_i" if int(c["lado"]) == 1 else "cais_c"
	# os retângulos por onde se pode andar agora: [onde, espaço, retângulo]
	var areas: Array = []
	if e["em"] == "barca" or (aberta and e["em"] == cais_dela):
		areas.append(["barca", b.global_transform, Barca.CONVES])
		if aberta:
			areas.append(["barca", b.global_transform, Barca.PASSAGEM])
	if e["em"] != "barca":
		areas.append([e["em"], c[e["em"]].global_transform, CAIS])
	elif aberta:
		areas.append([cais_dela, c[cais_dela].global_transform, CAIS])
	var perto := INF
	var alvo := pos
	var onde: String = e["em"]
	for a in areas:
		var l: Vector3 = (a[1] as Transform3D).affine_inverse() * pos
		var r: Rect2 = a[2]
		var q := Vector3(clampf(l.x, r.position.x, r.end.x), l.y, clampf(l.z, r.position.y, r.end.y))
		var d := l.distance_to(q)
		if d < perto:
			perto = d
			alvo = (a[1] as Transform3D) * q
			onde = a[0]
	if perto > 5.0 or (perto > 0.0 and onde != "barca" and _seco(pos)):
		# saiu pela praia, ou foi levado para longe (retorno, portal, renascer)
		_soltar(p)
		return
	e["em"] = onde
	if perto > 0.0:
		# quem a partida pegou na prancha é puxado para dentro em vez de saltar; os outros param na beira, por mais forte
		# que seja o empurrão
		var passo := (alvo - pos) * Vector3(1, 0, 1)
		var lb: Vector3 = b.global_transform.affine_inverse() * pos
		var na_prancha: bool = onde == "barca" and not aberta and Barca.PASSAGEM.grow(0.3).has_point(Vector2(lb.x, lb.z))
		pos += passo.limit_length(0.12) if na_prancha and perto > 0.6 else passo
	if onde == "barca" and not p.get("montado") == true:
		var l: Vector3 = b.global_transform.affine_inverse() * pos
		var chao: float = b.piso(l)
		if l.y < maxf(chao, Barca.CONVES_Y) - 0.05:
			pos.y = b.position.y + maxf(chao, Barca.CONVES_Y)
			p.velocity.y = 0.0
	elif onde != "barca" and not p.get("montado") == true and pos.y < RelevoScript.MAR_NIVEL + TABLADO - 0.25:
		# empurrado para fora da ponta: volta para cima do tablado, não para debaixo dele
		if c[onde].to_local(pos).z < 0.4:
			pos.y = RelevoScript.MAR_NIVEL + TABLADO
			p.velocity.y = 0.0
	p.global_position = pos


## O bicho que segue alguém a pé sobe na barca com ele e fica no convés (a pé, quem anda por ele é bicho.gd).
func _bicho_a_bordo(n, delta: float) -> void:
	if n.dono == 0 or n.cavaleiro() != 0:
		return
	var p = main.jogador_por_peer(n.dono)
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var id := bordo_de(p)
	if id == "":
		return
	var b: Node3D = ilhas[id]["barca"]
	var l: Vector3 = b.global_transform.affine_inverse() * n.global_position
	var r: Rect2 = Barca.CONVES.grow(-0.15)
	var q := Vector3(clampf(l.x, r.position.x, r.end.x), l.y, clampf(l.z, r.position.y, r.end.y))
	if ilhas[id]["viaja"] or absf(l.x) < 2.6 and l.z < 8.0:
		if l.distance_to(q) > 0.01:
			var longe := l.distance_to(q)
			# na beira ele para ali mesmo; de mais longe, vem andando
			l = q if longe < 0.5 else l.move_toward(q, delta * (6.0 if longe < 6.0 else 60.0))
		if l.z < 5.0:
			l.y = lerpf(l.y, maxf(b.piso(l), Barca.CONVES_Y), clampf(delta * 10.0, 0.0, 1.0))
		n.global_position = b.global_transform * l


func _soltar(p) -> void:
	if _em.erase(p.get_instance_id()) and _mar != null:
		p.remove_collision_exception_with(_mar)


func _seco(pos: Vector3) -> bool:
	return main.relevo.altura(pos) >= RelevoScript.MAR_NIVEL + 0.2


## Acabou de pisar num cais (ou apareceu em cima de uma barca)?
func _entrar(_p, pos: Vector3) -> Dictionary:
	if absf(pos.y - RelevoScript.MAR_NIVEL - TABLADO) > 2.2:
		return {}
	for n in _celulas.get(Vector2i(floori(pos.x / CELULA), floori(pos.z / CELULA)), []):
		var l: Vector3 = n.global_transform.affine_inverse() * pos
		if CAIS.has_point(Vector2(l.x, l.z)):
			return {"id": String(n.get_meta("ilha")), "em": String(n.get_meta("travessia")), "cais": n}
	for id in _ordem:
		var b: Node3D = ilhas[id]["barca"]
		if not balsa_pronta(id) or absf(b.position.x - pos.x) > 9.0 or absf(b.position.z - pos.z) > 9.0:
			continue
		var l: Vector3 = b.global_transform.affine_inverse() * pos
		if Barca.CONVES.has_point(Vector2(l.x, l.z)):
			return {"id": id, "em": "barca"}
	return {}


## Os monstros que podem pisar no cais ou no convés: só os que estão perto de alguém que está lá.
func _juntar_monstros() -> void:
	if Rede.cliente():
		return
	_conta_perto -= 1
	if _conta_perto > 0:
		return
	_conta_perto = 8
	var gente: Array = []
	for p in main.get_tree().get_nodes_in_group("players"):
		if bordo_de(p) != "" or _em.has(p.get_instance_id()):
			gente.append(p.global_position)
	var antes := _perto
	_perto = []
	for e in main.get_tree().get_nodes_in_group("enemies"):
		if e.is_colossus or e.voo > 0.0:
			continue
		for q in gente:
			if Util.flat_dist(e.global_position, q) < 22.0:
				_perto.append(e)
				break
	for e in antes:
		if is_instance_valid(e) and not e in _perto:
			_soltar(e)


## Rede de segurança: um jogador vivo dentro do mar, fora de cais, barca e ponte, volta para o cais mais perto.
func _socorro(p, delta: float) -> void:
	var pos: Vector3 = p.global_position
	if p.dead or _em.has(p.get_instance_id()) or pos.y > RelevoScript.MAR_NIVEL + 0.2 or main.masmorra.dentro(pos) or not main.relevo.no_mar(pos, 0.5):
		_na_agua = 0.0
		return
	_na_agua += delta
	if _na_agua < 1.2:
		return
	_na_agua = 0.0
	Agua.respingo(main, Vector3(pos.x, RelevoScript.MAR_NIVEL, pos.z), 1.6)
	p.ir_para(cais_perto(pos))
	main.hud.toast("O barqueiro puxou você da água.")


## Chão firme na entrada do cais mais perto de `pos`.
func cais_perto(pos: Vector3) -> Vector3:
	var melhor: Node3D = null
	for id in ilhas:
		for k in ["cais_c", "cais_i"]:
			var n: Node3D = ilhas[id][k]
			if melhor == null or Util.flat_dist(n.global_position, pos) < Util.flat_dist(melhor.global_position, pos):
				melhor = n
	return entrada(melhor) if melhor != null else Vector3.ZERO


func entrada(cais: Node3D) -> Vector3:
	var r: Vector3 = cais.global_position + cais.get_meta("terra") * 3.0
	r.y = main.altura(r) + 0.3
	return r


## Onde volta quem salvar agora: no meio da viagem, o cais de onde a barca saiu.
func lugar_para_salvar(p) -> Vector3:
	var e: Dictionary = _em.get(p.get_instance_id(), {})
	if e.is_empty():
		return p.global_position
	if not ilhas.has(e["id"]):
		return entrada(e["cais"])
	var c: Dictionary = ilhas[e["id"]]
	return entrada(c[("cais_i" if int(c["lado"]) == 1 else "cais_c") if e["em"] == "barca" else e["em"]])


# ---------------------------------------------------------------- acasos do caminho (anfitrião)

func _acaso(id: String, delta: float) -> void:
	var c: Dictionary = ilhas[id]
	if float(c["luta"]) > 0.0:
		c["luta"] = float(c["luta"]) + delta
		var vivos: Array = c["monstros"].filter(func(e): return is_instance_valid(e) and e.health > 0.0)
		if vivos.is_empty() or float(c["luta"]) > LUTA_MAX or a_bordo(id).is_empty():
			for e in vivos:
				Agua.respingo(main, Vector3(e.global_position.x, RelevoScript.MAR_NIVEL, e.global_position.z), 1.8)
				e.queue_free()
			c["luta"] = 0.0
			main.aviso_para_todos("O convés está limpo. A barca segue viagem." if vivos.is_empty() else "O que sobrou pulou de volta para a água. A barca segue viagem.", false)
		return
	if c["acaso"] == "" or c["fez"] or not _no_meio(id):
		return
	c["fez"] = true
	match String(c["acaso"]):
		"monstros":
			_abordagem(id)
		"nevoa":
			main.aviso_para_todos("A névoa fechou em volta da barca. O barqueiro segue devagar, no tato.", false)
		"bau":
			_sinal("bau", id)
			main.aviso_para_todos("Um baú passou boiando e o barqueiro o puxou para o convés!", false)


func _abordagem(id: String) -> void:
	var c: Dictionary = ilhas[id]
	var gente := a_bordo(id)
	if gente.is_empty():
		return
	var b: Node3D = c["barca"]
	c["monstros"] = []
	c["luta"] = 0.01
	main.aviso_para_todos("Algo subiu a bordo! A barca parou.", true, 3.0)
	var qtd := mini(1 + gente.size(), 5)
	for i in qtd:
		var l := Vector3(1.45 if i % 2 == 0 else -1.1, Barca.CONVES_Y + 0.1, lerpf(-2.4, 3.6, (i + 0.5) / qtd))
		var pos := b.to_global(l)
		Agua.respingo(main, Vector3(pos.x, RelevoScript.MAR_NIVEL, pos.z) + b.global_basis.x * signf(l.x) * 2.0, 1.8)
		var e = main._make_enemy(SOBE_A_BORDO[randi() % SOBE_A_BORDO.size()], pos)
		e.emboscada = true
		c["monstros"].append(e)
		_perto.append(e)
	_conta_perto = 8


## O baú que o barqueiro puxou: fica no convés até alguém abrir ou a barca sair de novo. Em cada máquina.
func _por_bau(id: String) -> void:
	_tirar_bau(id)
	var b: Node3D = ilhas[id]["barca"]
	var bau = ChestScript.new()
	bau.loot = BAU_BOIANDO
	b.add_child(bau)
	bau.remove_from_group("chests")  # não é dos que se enchem a cada manhã
	bau.set_meta("travessia", "bau")
	bau.set_meta("ilha", id)
	bau.rotation.y = -PI / 2.0
	ilhas[id]["bau"] = bau
	var de := Vector3(4.6, 0.0, -1.6)
	var ate := Vector3(1.25, Barca.CONVES_Y, -2.4)
	bau.position = de
	var p := b.to_global(de)
	Agua.respingo(main, Vector3(p.x, RelevoScript.MAR_NIVEL, p.z), 1.6)
	var tw: Tween = bau.create_tween()
	tw.tween_method(func(u: float): bau.position = de.lerp(ate, u) + Vector3(0, 2.2 * sin(u * PI), 0), 0.0, 1.0, 0.9)
	tw.tween_callback(func(): Fx.play_em("madeira_1", bau.global_position, -4.0))


func _tirar_bau(id: String) -> void:
	if is_instance_valid(ilhas[id].get("bau")):
		ilhas[id]["bau"].queue_free()
	ilhas[id].erase("bau")


# ---------------------------------------------------------------- avisos a todas as máquinas

func _sinal(o_que: String, id: String, valor := 0) -> void:
	main.comunicacao.difundir("barca", 1, [o_que, id, valor])


func sinal(args: Array) -> void:
	var id := String(args[1])
	if not ilhas.has(id):
		return
	var c: Dictionary = ilhas[id]
	var b: Node3D = c["barca"]
	match String(args[0]):
		"sino":
			var cais: Node3D = c["cais_i" if int(args[2]) == 1 else "cais_c"]
			Fx.play_em("sino", cais.global_position, 2.0, 0.0, 1.75)
			var s: Node3D = cais.get_meta("sino")
			var tw := s.create_tween()
			for k in [0.05, -0.04, 0.025, 0.0]:
				tw.tween_property(s, "rotation:z", k, 0.12)
		"parte":
			_tirar_bau(id)
			Fx.play_em("madeira_3", b.global_position, -3.0, 0.05, 0.75)
			Fx.play_em("agua", b.global_position, -5.0)
		"chega":
			Fx.play_em("bate_porta_1", b.global_position, -6.0, 0.05, 0.7)
			var popa := b.to_global(Vector3(0, 0, Barca.CASCO.z))
			Agua.respingo(main, Vector3(popa.x, RelevoScript.MAR_NIVEL, popa.z), 1.4)
			if Rede.cliente():
				c["lado"] = int(args[2])
				c["viaja"] = false
		"bau":
			_por_bau(id)
		"bau_aberto":
			if is_instance_valid(c.get("bau")):
				c["bau"].set_aberto(true)


## Anfitrião: o estado das barcas na foto rápida: [lado de cada uma (bits), as que estão andando ou contando].
func foto() -> Array:
	var lados := 0
	var ativas: Array = []
	for i in _ordem.size():
		var c: Dictionary = ilhas[_ordem[i]]
		lados |= int(c["lado"]) << i
		if c["viaja"] or float(c["conta"]) > 0.0 or int(c["chamada"]) >= 0:
			ativas.append([i, c["viaja"], c["t"], c["vazia"], c["conta"], c["chamada"], c["acaso"], c["luta"] > 0.0])
	return [lados, ativas]


func aplicar_rede(f: Array) -> void:
	if f.size() != 2:
		return
	var ativas := {}
	for a in f[1]:
		ativas[int(a[0])] = a
	for i in _ordem.size():
		var c: Dictionary = ilhas[_ordem[i]]
		c["lado"] = (int(f[0]) >> i) & 1
		var a: Array = ativas.get(i, [i, false, 0.0, false, -1.0, -1, "", false])
		var andava: bool = c["viaja"]
		c["viaja"] = a[1]
		if a[1]:
			# a diferença pequena se acerta aos poucos; a grande (entrou agora, travou) de uma vez
			var t := float(a[2])
			c["t"] = t if not andava or absf(t - float(c["t"])) > 1.0 else lerpf(float(c["t"]), t, 0.12)
		c["vazia"] = a[3]
		c["conta"] = float(a[4])
		c["chamada"] = int(a[5])
		c["acaso"] = String(a[6])
		c["luta"] = 1.0 if a[7] else 0.0


# ---------------------------------------------------------------- o que se vê

func _process(delta: float) -> void:
	_t += delta
	var meio: Vector3 = main.camera.global_position if main.camera != null else Vector3.ZERO
	for id in _ordem:
		var c: Dictionary = ilhas[id]
		var b: Node3D = c["barca"]
		b.visible = Util.flat_dist(b.position, meio) < 130.0 or c["viaja"]
		b.passo(delta)
		b.enevoar(c["viaja"] and c["acaso"] == "nevoa" and _no_meio(id))
	# no convidado o conserto chega pela rede: confere de vez em quando
	if int(_t * 2.0) != int((_t - delta) * 2.0):
		_atualizar()


func _atualizar() -> void:
	var e := ""
	for id in ilhas:
		e += "%s%s%s" % [id, balsa_pronta(id), portal_aceso(id)]
	if e == _estado:
		return
	var primeira := _estado == ""
	_estado = e
	for id in ilhas:
		var c: Dictionary = ilhas[id]
		c["barca"].mostrar(balsa_pronta(id))
		for k in ["portal_ilha", "portal_vila"]:
			if not c.has(k):
				continue
			c[k].get_node("Veu").abrir(portal_aceso(id), not primeira)
