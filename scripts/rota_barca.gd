## A travessia comprida até uma ilha: a barca sai do cais ao lado da trilha e chega a outro ponto da costa da ilha, em volta da
## região de chegada, navegando pelo canal e pela baía. Tudo sai do relevo, igual em todos os computadores do coop.
extends RefCounted

const RelevoScript = preload("res://scripts/relevo.gd")
const Util = preload("res://scripts/util.gd")
const RotaCaravana = preload("res://scripts/rota_caravana.gd")

## Metros de mar que uma viagem deve ter: o melhor é ALVO, fora de FAIXA só se não houver outra.
const ALVO := 185.0
const FAIXA := Vector2(125.0, 235.0)
const ALVO_ILHOTA := 150.0
const FAIXA_ILHOTA := Vector2(100.0, 210.0)
## Até onde se procura costa para sair (as mais longas só servem se as perto forem paredão).
const VISTA := 330.0
## Da região de chegada até onde o novo cais pode ficar (m): mais longe que isto a pé cansa.
const A_PE := 165.0
## Lado das células do chão, metade do lado da grade (em células) e o que é íngreme demais para subir andando.
const CHAO := 4.0
const CHAO_N := 45
const INGREME := 0.25
## Quantos cais de chegada, dos melhores para os piores, vale a pena medir.
const TENTA := 60
## Quanto da trilha a pé de cada cais novo fica sem rocha em cima (m).
const LIVRE_A_PE := 60.0
## Uma barca passa a esta distância do caminho das outras (m).
const LONGE_DE_OUTRA := 17.0

var main
var travessia
var sal
var mar: AStarGrid2D
## região -> o chão em volta dela (_chao)
var _chaos := {}


## `s`: a rota da Caravana (dela vêm a grade do mar e as contas do caminho).
func _init(m, tr, s) -> void:
	main = m
	travessia = tr
	sal = s
	mar = s.grade_do_mar()


## A travessia até uma ilha. `saidas`: [[lugar do cais, para a água, custo]]; `meio`: a região de chegada; `outras`: as rotas
## já escolhidas. Devolve {"de", "ate", "dir_de", "dir_ate", "caminho", "raso"} ou {} se não couber nenhuma.
func ate_a_ilha(saidas: Array, meio: Vector3, terra: Dictionary, outras: Array) -> Dictionary:
	var r := _achar(saidas, _praias(meio, terra), outras, ALVO, FAIXA)
	if not r.is_empty():
		r["a_pe"] = _passos(r["ate"], r["dir_ate"], meio)
	return r


## A travessia até uma ilhota, saindo de qualquer costa que se veja dela.
func ate_a_ilhota(il: Dictionary, outras: Array) -> Dictionary:
	var relevo = main.relevo
	var centro: Vector3 = il["centro"]
	var praias: Array = []
	var saidas: Array = []
	for k in 48:
		var rumo := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 48.0)
		if k % 2 == 0:
			var d := 4.0
			while d < 60.0 and not relevo.no_mar(centro + rumo * d):
				d += 2.0
			_cais_bom(praias, travessia._beira(centro + rumo * (d + 6.0), rumo, 0.0, -1.0), rumo, 0.0)
		# a primeira terra para este lado, com o cais de frente para o mar
		var s: float = float(il["raio"]) + 45.0
		while s < VISTA and relevo.dist_costa(centro + rumo * s) > 0.0:
			s += 4.0
		var p := centro + rumo * s
		if s >= VISTA or Vector2(p.x, p.z).length() > main.MAPA_RAIO - 40.0 or relevo.dist_terra(p, relevo.terra_de(p)) > 1.0:
			continue
		var fora := Vector3(relevo.dist_costa(p + Vector3(6, 0, 0)) - relevo.dist_costa(p - Vector3(6, 0, 0)), 0,
			relevo.dist_costa(p + Vector3(0, 0, 6)) - relevo.dist_costa(p - Vector3(0, 0, 6))).normalized()
		if fora == Vector3.ZERO:
			continue
		var pe: Vector3 = travessia._beira(p + fora * 8.0, fora, 0.0, -1.0)
		var anda := _a_pe(pe, fora, _regiao(pe))
		# longe de qualquer região também serve, em último caso; de frente para um paredão, não
		if anda < INF or _ate_o_paredao(pe, fora) >= 40.0:
			_cais_bom(saidas, pe, fora, minf(anda * 0.15, 150.0))
	var r := _achar(saidas, praias, outras, ALVO_ILHOTA, FAIXA_ILHOTA)
	if not r.is_empty():
		r["a_pe"] = _passos(r["de"], r["dir_de"], _regiao(r["de"]))
	return r


func _achar(saidas: Array, praias: Array, outras: Array, alvo: float, faixa: Vector2) -> Dictionary:
	var lista: Array = []
	for s in saidas:
		var a: Transform3D = travessia._berco_de(s[0], s[1])
		var de := _agua(a.origin - a.basis.z * 7.0)
		if de == Vector2i.MAX or perto_de_outra(a.origin, outras):
			continue
		for pr in praias:
			var b: Transform3D = travessia._berco_de(pr[0], pr[1])
			var ate := _agua(b.origin - b.basis.z * 7.0)
			var reta := Util.flat_dist(a.origin, b.origin)
			if ate == Vector2i.MAX or reta < 45.0 or reta > VISTA or perto_de_outra(b.origin, outras):
				continue
			var cel := mar.get_id_path(de, ate)
			if cel.size() < 5:
				continue
			var comp := 14.0
			for i in cel.size() - 1:
				comp += Vector2(cel[i] - cel[i + 1]).length() * RotaCaravana.MAR_GRADE
			var nota: float = s[2] + pr[2] + absf(comp - alvo) * 0.5 + 3.0 * (maxf(0.0, faixa.x - comp) + maxf(0.0, comp - faixa.y))
			for i in range(0, cel.size(), 2):
				nota += 80.0 if perto_de_outra(sal.ponto(cel[i]), outras) else 0.0
			lista.append([nota, s, pr, a, b, cel])
	lista.sort_custom(func(x, y): return x[0] < y[0])
	for l in lista.slice(0, TENTA):
		var c := _medir(l[3], l[4], l[5])
		if not c.is_empty():
			return {"de": l[1][0], "ate": l[2][0], "dir_de": l[1][1], "dir_ate": l[2][1], "caminho": c, "raso": 0.0}
	return {}


func perto_de_outra(p: Vector3, outras: Array) -> bool:
	p.y = RelevoScript.MAR_NIVEL
	for o in outras:
		if p.distance_to((o["caminho"][0] as Curve3D).get_closest_point(p)) < LONGE_DE_OUTRA:
			return true
	return false


## As praias em volta de `meio`, com o quanto se anda dali até ele.
func _praias(meio: Vector3, terra: Dictionary) -> Array:
	var relevo = main.relevo
	var r: Array = []
	for k in 60:
		var rumo := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 60.0)
		var d := 40.0
		while d < A_PE and not relevo.no_mar(meio + rumo * d):
			d += 3.0
		if d >= A_PE:
			continue
		var pe: Vector3 = travessia._beira(meio + rumo * (d + 6.0), rumo, 0.0, -1.0)
		if relevo.terra_de(pe) != terra or Vector2(pe.x, pe.z).length() > main.MAPA_RAIO - 60.0:
			continue
		for giro in [0.0, 0.4, -0.4, 0.8, -0.8]:
			var dir := rumo.rotated(Vector3.UP, giro)
			var anda := _a_pe(pe, dir, meio)
			if anda < INF:
				_cais_bom(r, pe, dir, anda * 0.5 + absf(giro) * 10.0)
	return r


## Quanto custa andar do cais em `pe` até `meio`, a região (INF = não dá).
func _a_pe(pe: Vector3, dir: Vector3, meio: Vector3) -> float:
	if not _chaos.has(meio):
		_chaos[meio] = _chao(meio)
	var chao: AStarGrid2D = _chaos[meio]
	var d := minf(_ate_o_paredao(pe, dir) - 2.0, 24.0)
	var c := _pisa(chao, (pe - dir * d - meio) / CHAO)
	# se o paredão está no fim da subida aberta, ela vira um poço: só serve se o chão já era baixo ali
	if c == Vector2i.MAX or d < 24.0 and main.relevo.altura(pe - dir * d) - RelevoScript.MAR_NIVEL > 0.75 + 0.42 * d + 1.0:
		return INF
	var l := chao.get_id_path(c, Vector2i.ZERO)
	# as células são largas: confere o chão metro a metro entre uma e outra
	for i in range(1, l.size()):
		var a := meio + Vector3(l[i - 1].x, 0, l[i - 1].y) * CHAO
		var b := meio + Vector3(l[i].x, 0, l[i].y) * CHAO
		if a.distance_to(pe) < 21.0:
			continue
		var antes: float = main.relevo.altura(a)
		for k in range(1, 5):
			var h: float = main.relevo.altura(a.lerp(b, k / 4.0))
			if absf(h - antes) > a.distance_to(b) * 0.25 * 1.1:
				return INF
			antes = h
	return INF if l.is_empty() else l.size() * CHAO


## Por onde se anda do cais em `pe` para dentro da terra, na direção de `meio`: os primeiros LIVRE_A_PE metros, que
## nenhuma rocha pode fechar (travessia.chao_livre).
func _passos(pe: Vector3, dir: Vector3, meio: Vector3) -> Array[Vector3]:
	var r: Array[Vector3] = [pe - dir * 6.0]
	if _a_pe(pe, dir, meio) == INF:
		return r
	r.append(pe - dir * minf(_ate_o_paredao(pe, dir) - 2.0, 24.0))  # onde _a_pe entra na grade
	var l: Array = _chaos[meio].get_id_path(_pisa(_chaos[meio], (r[1] - meio) / CHAO), Vector2i.ZERO)
	for c in l.slice(0, int((LIVRE_A_PE - 24.0) / CHAO)):
		r.append(meio + Vector3(c.x, 0, c.y) * CHAO)
	return r


## Quantos metros se anda reto do cais em `pe` para dentro da terra até um paredão (no máximo 40), já com a subida que
## relevo.abrir_saida vai abrir no barranco.
func _ate_o_paredao(pe: Vector3, dir: Vector3) -> float:
	var antes := 1.2
	var d := 2.0
	while d < 40.0:
		var h: float = main.relevo.altura(pe - dir * d) - RelevoScript.MAR_NIVEL
		if d <= 22.0:
			h = clampf(h, 0.55, 0.75 + 0.42 * d)
		if h - antes > 1.3 or h < 0.4:
			return d
		antes = h
		d += 2.0
	return d


## A região mais perto de `p` na mesma terra, até onde se vai a pé.
func _regiao(p: Vector3) -> Vector3:
	var melhor := Vector3.INF
	for i in main.relevo.terra_de(p)["regioes"]:
		var c: Vector3 = main.regioes[i]["centro"]
		if melhor == Vector3.INF or Util.flat_dist(c, p) < Util.flat_dist(melhor, p):
			melhor = c
	return melhor


## Guarda em `r` o cais em `pe`, [lugar, para a água, custo], se a barca couber encostada nele.
func _cais_bom(r: Array, pe: Vector3, dir: Vector3, custo: float) -> void:
	var berco: Transform3D = travessia._berco_de(pe, dir)
	if travessia._aperto(berco) == 0.0:
		r.append([pe, dir, custo + subida(pe, dir)])


## O custo da ladeira na saída de um cais.
func subida(pe: Vector3, dir: Vector3) -> float:
	var l: float = travessia.ladeira(pe, -dir)
	return 40.0 * clampf(l - 0.45, 0.0, 1.0)


## O chão em que se anda em volta de `meio`.
func _chao(meio: Vector3) -> AStarGrid2D:
	var a := AStarGrid2D.new()
	a.region = Rect2i(-CHAO_N, -CHAO_N, CHAO_N * 2 + 1, CHAO_N * 2 + 1)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	var fila := CHAO_N * 2 + 1
	var alturas := PackedFloat32Array()
	alturas.resize(fila * fila)
	for z in range(-CHAO_N, CHAO_N + 1):
		for x in range(-CHAO_N, CHAO_N + 1):
			var p := meio + Vector3(x, 0, z) * CHAO
			var h: float = main.relevo.altura(p) - RelevoScript.MAR_NIVEL
			var i := (z + CHAO_N) * fila + x + CHAO_N
			alturas[i] = h
			if h < 0.4 or main.relevo.inclinacao(p) > INGREME:
				a.set_point_solid(Vector2i(x, z))
			# um degrau entre duas células também fecha
			for v in [[x > -CHAO_N, i - 1, Vector2i(x - 1, z)], [z > -CHAO_N, i - fila, Vector2i(x, z - 1)]]:
				if v[0] and absf(alturas[v[1]] - h) > CHAO * 0.85:
					a.set_point_solid(Vector2i(x, z) if h > alturas[v[1]] else v[2])
	a.set_point_solid(Vector2i.ZERO, false)
	return a


func _pisa(a: AStarGrid2D, p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x), roundi(p.z))
	for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if a.is_in_boundsv(c + o) and not a.is_point_solid(c + o):
			return c + o
	return Vector2i.MAX


## A célula de mar livre mais perto de `p`.
func _agua(p: Vector3) -> Vector2i:
	var c: Vector2i = sal.celula(p)
	var melhor := Vector2i.MAX
	var perto := 20.0
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			var q := c + Vector2i(dx, dz)
			if mar.is_in_boundsv(q) and not mar.is_point_solid(q):
				var d: float = Util.flat_dist(sal.ponto(q), p)
				if d < perto:
					perto = d
					melhor = q
	return melhor


## A ida e a volta pelas células, se o casco inteiro couber na água da saída à chegada ([] = não cabe).
func _medir(a: Transform3D, b: Transform3D, cel: Array) -> Array:
	var meio: Array[Vector3] = []
	for c in cel:
		meio.append(sal.ponto(c))
	var volta := meio.duplicate()
	volta.reverse()
	var ida := _melhor(a, b, meio)
	if ida == null:
		return []
	var vem := _melhor(b, a, volta)
	return [] if vem == null else [ida, vem]


func _melhor(a: Transform3D, b: Transform3D, meio: Array[Vector3]) -> Curve3D:
	for vira in [7.0, 5.0, 3.5]:
		for solta in [14.0, 9.0, 20.0]:
			var fim: Vector3 = b.origin - b.basis.z * vira
			var pts: Array[Vector3] = [a.origin]
			for p in meio:
				if Util.flat_dist(p, a.origin) > solta and Util.flat_dist(p, fim) > 12.0:
					pts.append(p)
			pts.append(fim)
			if pts.size() < 4:
				continue
			var c: Curve3D = sal.curva(sal.alisar(pts), -a.basis.z)
			if travessia.aperto_da_viagem(a, b, c) == 0.0:
				return c
	return null
