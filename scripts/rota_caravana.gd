## O caminho da Caravana do Sal: o Cais do Sal na costa da Terra do Sino, a rota da barca do Tobias entre ele e o mar aberto e o
## caminho a pé do cais até o portão. O mar e o traçado saem só do relevo (iguais em todos os computadores do coop); o desvio
## dos obstáculos da terra (`a_pe`) é medido pela física no anfitrião, a cada viagem.
extends RefCounted

const RelevoScript = preload("res://scripts/relevo.gd")
const Util = preload("res://scripts/util.gd")
const VilaArteScript = preload("res://scripts/vila_arte.gd")

## Lado das células do mar (m) e quantas delas a barca passa longe do raso.
const MAR_GRADE := 8.0
const MAR_FOLGA := 1
## O mar aberto começa a esta distância da beira do mapa.
const BEIRA := 22.0
## Do cais das barcas até o Cais do Sal, pela costa (m).
const LONGE := [22.0, 28.0, 34.0, 40.0, 48.0]
## Chão mais íngreme que isto (0 = plano, 1 = parede) ele não atravessa entre o cais e a trilha.
const INGREME := 0.22
## Largura do corredor em volta da trilha em que ele procura passagem, lado das células e folga até os obstáculos (m).
const CORREDORES := [9, 16, 26]
const GRADE := 1.0
const CORPO := 0.75
## Procura em volta da ilha inteira (_pela_costa): até onde vai e o lado das células (m).
const COSTA := 200.0
const CHAO_GRADE := 4.0

var main
var travessia
## Entrada do cais e para onde ele aponta; o berço da barca.
var cais := Vector3.ZERO
var para_agua := Vector3.ZERO
var berco := Transform3D.IDENTITY
## Caminhos da barca: do berço ao mar aberto e do mar aberto até a virada perto do cais.
var sai: Curve3D
var entra: Curve3D
## Do cais até a frente do portão, pela trilha; e o rumo desse portão.
var terra: Array[Vector3] = []
var dir_portao := Vector3.ZERO
var raso := INF
var _mar: AStarGrid2D


func _init(m, tr) -> void:
	main = m
	travessia = tr


## `rotas`: as das barcas (travessia.planejar). Devolve se achou lugar.
func planejar(rotas: Array) -> bool:
	var mar := grade_do_mar()
	_desviar_das_barcas(mar, rotas)
	var melhor := {}
	for r in rotas:
		if r["dados"].get("bote", false) or r["de"].length() > main.MAPA_RAIO * 0.6:
			continue
		var tr := _trilha_da_vila(r["de"])
		if tr.is_empty():
			continue
		for longe in LONGE:
			for q in [1.0, -1.0]:
				var c := _tentar(r, rotas, tr, longe * q, mar)
				if not c.is_empty() and (melhor.is_empty() or c["nota"] < melhor["nota"]):
					melhor = c
	if melhor.is_empty():
		melhor = _pela_costa(rotas, mar)
	if melhor.is_empty():
		return false
	cais = melhor["cais"]
	para_agua = melhor["dir"]
	berco = melhor["berco"]
	sai = melhor["sai"]
	entra = melhor["entra"]
	terra = melhor["terra"]
	raso = melhor["raso"]
	dir_portao = melhor["portao"]
	return true


## A trilha que vai da vila até perto de `p` ({} = nenhuma: é um atalho ou a de outra ilha).
func _trilha_da_vila(p: Vector3) -> Dictionary:
	for t in main.relevo.trilhas_perto(Vector2(p.x, p.z)):
		if t["vila"] and main.relevo.proj_trilha(t, Vector2(p.x, p.z)).y < 30.0:
			return t
	return {}


## O Cais do Sal ao lado do cais da barca `r`, a `desvio` metros dele, entrando pela mesma trilha ({} = não dá).
func _tentar(r: Dictionary, rotas: Array, tr: Dictionary, desvio: float, mar: AStarGrid2D) -> Dictionary:
	var relevo = main.relevo
	var dir: Vector3 = r["dir_de"]
	var lado := Vector3(-dir.z, 0, dir.x)
	var pe := _beira(r["de"] + lado * desvio - dir * 24.0, dir, 50.0)
	if pe == Vector3.INF:
		return {}
	var c := _pelo_mar(pe, dir, rotas, mar)
	if c.is_empty():
		return {}
	# a terra: do cais, reto até a trilha, e por ela até a frente do portão
	var pr: Vector3 = relevo.proj_trilha(tr, Vector2(pe.x, pe.z))
	if pr.y == INF:
		pr = relevo.proj_trilha(tr, Vector2(r["de"].x, r["de"].z))
	var pes: Array[Vector3] = [pe - dir * 2.6]
	var melhor_ini := -1.0
	for recuo in [4.0, 9.0, 14.0, 20.0, 27.0]:
		var ini: float = pr.z - recuo
		if ini < 20.0:
			break
		if _suave(pes[0], relevo.ponto_trilha(tr, ini)[0]):
			melhor_ini = ini
			break
	if melhor_ini < 0.0:
		return {}
	var d := melhor_ini
	while d > 0.0:
		pes.append(relevo.ponto_trilha(tr, d)[0])
		d -= 6.0
	var rumo: Vector3 = (tr["de"] as Vector3).normalized()
	pes = pes.filter(func(p): return p.length() > main.MURO_RAIO + 7.0)
	pes.append(rumo * (main.MURO_RAIO + 5.0))
	for i in pes.size():
		pes[i].y = relevo.altura(pes[i])
	c["terra"] = pes
	c["portao"] = rumo
	c["nota"] = c["raso"] * 50.0 + c["sai"].get_baked_length() * 0.4 + melhor_ini + absf(desvio) + 12.0 * _cruza(c["sai"], rotas)
	return c


## O Tobias não passa por cima de uma barca encostada e evita o caminho delas.
func _desviar_das_barcas(mar: AStarGrid2D, rotas: Array) -> void:
	for o in rotas:
		for curva in o["caminho"]:
			for p in curva.tessellate_even_length(5, 4.0):
				var c := celula(p)
				for dz in range(-2, 3):
					for dx in range(-2, 3):
						if mar.is_in_boundsv(c + Vector2i(dx, dz)):
							mar.set_point_weight_scale(c + Vector2i(dx, dz), 5.0)
			var berco: Vector3 = curva.get_point_position(0)
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					var c := celula(berco) + Vector2i(dx, dz)
					if mar.is_in_boundsv(c) and ponto(c).distance_to(berco) < 21.0:
						mar.set_point_solid(c)


## Quantos trechos (de 8 m) do caminho `sai` passam pelo de alguma barca.
func _cruza(fora: Curve3D, rotas: Array) -> int:
	var n := 0
	var s := 0.0
	while s < fora.get_baked_length():
		var p := fora.sample_baked(s)
		for o in rotas:
			if p.distance_to((o["caminho"][0] as Curve3D).get_closest_point(p)) < 15.0:
				n += 1
				break
		s += 8.0
	return n


## A primeira beira de praia indo de `base` para `dir`, da terra para a água (INF = nenhuma, ou é um barranco).
func _beira(base: Vector3, dir: Vector3, ate: float) -> Vector3:
	for k in int(ate * 2.0):
		var p := base + dir * (k * 0.5)
		if main.relevo.altura(p) < RelevoScript.MAR_NIVEL + 0.5:
			var pe := p - dir * 0.5
			var h: float = main.relevo.altura(pe) - RelevoScript.MAR_NIVEL
			return pe if h <= 1.4 and h >= 0.2 else Vector3.INF
	return Vector3.INF


## O berço no cais `pe` e os caminhos da barca entre ele e o mar aberto ({} = não dá).
func _pelo_mar(pe: Vector3, dir: Vector3, rotas: Array, mar: AStarGrid2D) -> Dictionary:
	var b: Transform3D = travessia._berco_de(pe, dir)
	# longe das outras barcas
	for o in rotas:
		for curva in o["caminho"]:
			var s := 0.0
			while s < curva.get_baked_length():
				if Util.flat_dist(curva.sample_baked(s), b.origin) < 14.0:
					return {}
				s += 3.0
	# do berço até a beira do mapa
	var frente: Vector3 = b.origin + dir * 6.0
	var de := celula(frente)
	if not mar.is_in_boundsv(de) or mar.is_point_solid(de):
		return {}
	var ate := _saida(mar, de)
	if ate.is_empty():
		return {}
	var pts: Array[Vector3] = []
	for i in range(2, ate.size(), 2):
		pts.append(ponto(ate[i]))
	pts.append(pts[-1] * ((pts[-1].length() + 40.0) / pts[-1].length()))
	pts = alisar(pts)
	var fora: Curve3D = curva([b.origin, frente] + pts, dir)
	var volta := pts.duplicate()
	volta.reverse()
	var dentro: Curve3D = curva(volta + [b.origin + dir * 5.5], Vector3.ZERO)
	var raspa: float = travessia._raso(fora, main.MAPA_RAIO + 60.0) + travessia._raso(dentro, main.MAPA_RAIO + 60.0)
	return {"cais": pe, "dir": dir, "berco": b, "sai": fora, "entra": dentro, "raso": raspa}


## Mapa raro (1 em 50) em que a costa perto dos cais é toda barranco: procura uma praia em volta da Terra do Sino inteira,
## e o caminho por terra se mede numa grade, pelas trilhas onde houver.
func _pela_costa(rotas: Array, mar: AStarGrid2D) -> Dictionary:
	var portas: Array[Vector3] = []
	for r in rotas:
		var tr := _trilha_da_vila(r["de"])
		if not r["dados"].get("bote", false) and not tr.is_empty():
			portas.append((tr["de"] as Vector3).normalized())
	var n := int(COSTA / CHAO_GRADE)
	var a := AStarGrid2D.new()
	a.region = Rect2i(-n, -n, n * 2 + 1, n * 2 + 1)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for z in range(-n, n + 1):
		for x in range(-n, n + 1):
			var p := Vector3(x, 0, z) * CHAO_GRADE
			var raio := p.length()
			var na_trilha: bool = main.relevo.dist_trilhas(Vector2(p.x, p.z)) < 3.0
			var alto: float = main.relevo.altura(p) - RelevoScript.MAR_NIVEL
			# em volta da muralha há o fosso: só se passa pelas pontes, que ficam nas trilhas
			var firme: bool = alto > 0.2 and (na_trilha or main.relevo.inclinacao(p) < INGREME) or na_trilha and raio < main.MURO_RAIO + 32.0
			a.set_point_solid(Vector2i(x, z), raio < main.MURO_RAIO + 4.0 or not firme)
			a.set_point_weight_scale(Vector2i(x, z), 1.0 if na_trilha else 1.8)
	var achados: Array = []
	for k in 120:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 120.0)
		var pe := _beira(dir * (main.MURO_RAIO + 25.0), dir, COSTA - main.MURO_RAIO - 25.0)
		if pe == Vector3.INF:
			continue
		var de := _no_chao(a, pe - dir * 2.6)
		for rumo in portas:
			var ate := _no_chao(a, rumo * (main.MURO_RAIO + 8.0))
			var l := a.get_id_path(de, ate)
			if l.size() > 4:
				achados.append([l.size() * CHAO_GRADE, pe, dir, rumo, l])
	achados.sort_custom(func(x, y): return x[0] < y[0])
	var melhor := {}
	var vistos := 0
	for f in achados:
		var c := _pelo_mar(f[1], f[2], rotas, mar)
		if c.is_empty() or c["raso"] > 0.0:
			continue
		c["nota"] = c["sai"].get_baked_length() * 0.4 + f[0] + 12.0 * _cruza(c["sai"], rotas)
		if melhor.is_empty() or c["nota"] < melhor["nota"]:
			var pes: Array[Vector3] = [f[1] - f[2] * 2.6]
			for i in range(1, f[4].size() - 1):
				pes.append(Vector3(f[4][i].x, 0, f[4][i].y) * CHAO_GRADE)
			pes.append(f[3] * (main.MURO_RAIO + 5.0))
			for i in pes.size():
				pes[i].y = main.relevo.altura(pes[i])
			c["terra"] = pes
			c["portao"] = f[3]
			melhor = c
		vistos += 1
		if vistos == 6:
			break
	return melhor


func _no_chao(a: AStarGrid2D, p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x / CHAO_GRADE), roundi(p.z / CHAO_GRADE))
	for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
		if a.is_in_boundsv(c + o) and not a.is_point_solid(c + o):
			return c + o
	return c


## Dá para ir a pé em linha reta de `a` até `b`, sem barranco nem água?
func _suave(a: Vector3, b: Vector3) -> bool:
	var comp := Util.flat_dist(a, b)
	var s := 0.0
	while s <= comp:
		var p := a.lerp(b, s / comp)
		if main.relevo.altura(p) < RelevoScript.MAR_NIVEL + 0.2 or main.relevo.inclinacao(p) > INGREME:
			return false
		s += 1.5
	return true


# ---------------------------------------------------------------- o mar

func _n() -> int:
	return int(ceil((main.MAPA_RAIO + 8.0) / MAR_GRADE))


func celula(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x / MAR_GRADE), roundi(p.z / MAR_GRADE))


func ponto(c: Vector2i) -> Vector3:
	return Vector3(c.x * MAR_GRADE, RelevoScript.MAR_NIVEL, c.y * MAR_GRADE)


func grade_do_mar() -> AStarGrid2D:
	if _mar != null:
		return _mar
	var n := _n()
	var a := AStarGrid2D.new()
	a.region = Rect2i(-n, -n, n * 2 + 1, n * 2 + 1)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for z in range(-n, n + 1):
		for x in range(-n, n + 1):
			var p := ponto(Vector2i(x, z))
			var r := Vector2(p.x, p.z).length()
			if r > main.MAPA_RAIO:
				a.set_point_solid(Vector2i(x, z))
			elif main.relevo.altura(p) > RelevoScript.MAR_NIVEL - 0.6:
				for dz in range(-MAR_FOLGA, MAR_FOLGA + 1):
					for dx in range(-MAR_FOLGA, MAR_FOLGA + 1):
						var c := Vector2i(x + dx, z + dz)
						if a.is_in_boundsv(c):
							a.set_point_solid(c)
	_mar = a
	return a


## O caminho mais curto de `de` até a beira do mapa.
func _saida(mar: AStarGrid2D, de: Vector2i) -> Array:
	var melhor: Array = []
	for k in 40:
		var fora: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 40.0) * (main.MAPA_RAIO - BEIRA)
		var c := celula(fora)
		if mar.is_point_solid(c):
			continue
		var l := mar.get_id_path(de, c)
		if l.size() > 6 and (melhor.is_empty() or l.size() < melhor.size()):
			melhor = Array(l)
	return melhor


func alisar(pts: Array[Vector3]) -> Array[Vector3]:
	for volta in 3:
		var r: Array[Vector3] = [pts[0]]
		for i in range(1, pts.size() - 1):
			r.append((pts[i - 1] + pts[i] * 2.0 + pts[i + 1]) * 0.25)
		r.append(pts[-1])
		pts = r
	return pts


func curva(pts: Array, dir: Vector3) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 1.0
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]) * 0.5
		if i == 0 and dir != Vector3.ZERO:
			t = dir * 6.0
		var antes: float = pts[i].distance_to(pts[maxi(i - 1, 0)])
		var depois: float = pts[i].distance_to(pts[mini(i + 1, pts.size() - 1)])
		t = t.normalized()
		c.add_point(pts[i], -t * antes * 0.33, t * depois * 0.33)
	return c


# ---------------------------------------------------------------- a terra

## O caminho a pé de `de` até a frente do portão (ou, com `volta`, do portão até o cais), em volta de tudo o que é sólido
## perto da trilha. Uns 50 ms: chamado quando ele desembarca ou sai da vila.
func a_pe(volta: bool, de: Vector3) -> Array[Vector3]:
	var linha := terra.duplicate()
	if volta:
		linha.reverse()
	else:
		# retomado no meio do caminho: o que já ficou para trás não conta
		var k := 0
		for i in linha.size():
			if Util.flat_dist(linha[i], de) < Util.flat_dist(linha[k], de):
				k = i
		linha = linha.slice(k)
	if linha.is_empty() or Util.flat_dist(linha[0], de) > 1.0:
		linha.push_front(de)
	# se o corredor da trilha estiver fechado (rocha, mata), procura mais longe dela; por último, sobe até o barranco: melhor
	# uma ladeira feia do que atravessar uma rocha
	var a: AStarGrid2D
	var celulas: Array = []
	for tenta in CORREDORES + [-CORREDORES[-1]]:
		a = _medir(linha, absi(tenta), tenta < 0)
		celulas = Array(a.get_id_path(_livre(a, linha[0]), _livre(a, linha[-1])))
		if not celulas.is_empty():
			break
	if celulas.is_empty():
		push_warning("Caravana: sem passagem entre o cais e a vila; o Tobias segue reto pela trilha")
		linha.remove_at(0)
		return linha
	var r: Array[Vector3] = []
	for c in celulas:
		r.append(Vector3(c.x * GRADE, 0, c.y * GRADE))
	# corta as quinas da grade onde a reta está livre
	var reto: Array[Vector3] = []
	var i := 0
	while i < r.size():
		reto.append(r[i])
		var j := mini(i + 10, r.size() - 1)
		while j > i + 1 and not _ve(a, r[i], r[j]):
			j -= 1
		i = maxi(j, i + 1)
	reto.append(linha[-1])
	return reto


func _medir(linha: Array, largura: int, barranco: bool) -> AStarGrid2D:
	var caixa := Rect2(linha[0].x, linha[0].z, 0, 0)
	for p in linha:
		caixa = caixa.expand(Vector2(p.x, p.z))
	caixa = caixa.grow(largura + 2.0)
	var a := AStarGrid2D.new()
	a.region = Rect2i(Vector2i(floor(caixa.position)), Vector2i(ceil(caixa.size)) + Vector2i.ONE)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	a.fill_solid_region(a.region, true)
	var q := PhysicsShapeQueryParameters3D.new()
	var forma := CylinderShape3D.new()
	forma.radius = CORPO
	forma.height = 1.6
	q.shape = forma
	q.collision_mask = 1 | 16 | 64 | 256
	var fora: Array[RID] = travessia.corpos_dos_cais()
	fora.append(main.corpo_chao.get_rid())
	if main.has_node("Mar"):
		fora.append(main.get_node("Mar").get_rid())
	for g in main.get_tree().get_nodes_in_group("portoes") + main.get_tree().get_nodes_in_group("players"):
		if g is CollisionObject3D:
			fora.append(g.get_rid())
	q.exclude = fora
	var esp: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var visto := {}  # célula -> distância até a trilha
	var ladeira := {}
	for i in linha.size():
		var de: Vector3 = linha[i]
		var ate: Vector3 = linha[mini(i + 1, linha.size() - 1)]
		var n := maxi(1, int(Util.flat_dist(de, ate) / 3.0))
		for k in n:
			var m := de.lerp(ate, float(k) / n)
			for dz in range(-largura, largura + 1):
				for dx in range(-largura, largura + 1):
					var c := Vector2i(roundi(m.x) + dx, roundi(m.z) + dz)
					var longe := Vector2(c.x - m.x, c.y - m.z).length()
					if longe > largura or not a.is_in_boundsv(c):
						continue
					if not visto.has(c):
						var p := Vector3(c.x, 0, c.y)
						p.y = main.altura(p)
						q.transform.origin = p + Vector3(0, 1.25, 0)
						if p.y < RelevoScript.MAR_NIVEL + 0.2 or not esp.intersect_shape(q, 1).is_empty():
							visto[c] = -1.0  # água ou coisa sólida
							continue
						visto[c] = INF
						ladeira[c] = main.relevo.inclinacao(p) > INGREME * 1.4
					if longe < visto[c]:
						visto[c] = longe
						# o barranco também não serve, a não ser na própria trilha (e na ponte)
						var feia: bool = ladeira[c] and longe >= 1.6
						a.set_point_solid(c, feia and not barranco)
						a.set_point_weight_scale(c, 1.0 + longe * 0.12 + (8.0 if feia else 0.0))
	# o meio da ponte está sempre livre; a grade de 1 m é larga demais para passar pelo arco dela
	for r in range(int(main.MURO_RAIO) + 4, int(VilaArteScript.ESTRADA_FIM)):
		for x in [-0.7, 0.0, 0.7]:
			var meio: Vector3 = dir_portao * r + Vector3(-dir_portao.z, 0, dir_portao.x) * float(x)
			var c := Vector2i(roundi(meio.x), roundi(meio.z))
			if a.is_in_boundsv(c):
				a.set_point_solid(c, false)
	return a


func _livre(a: AStarGrid2D, p: Vector3) -> Vector2i:
	var c := Vector2i(roundi(p.x), roundi(p.z))
	for raio in 8:
		for dz in range(-raio, raio + 1):
			for dx in range(-raio, raio + 1):
				var o := c + Vector2i(dx, dz)
				if maxi(absi(dx), absi(dz)) == raio and a.is_in_boundsv(o) and not a.is_point_solid(o):
					return o
	return c


func _ve(a: AStarGrid2D, de: Vector3, ate: Vector3) -> bool:
	var comp := Util.flat_dist(de, ate)
	var s := 0.0
	while s <= comp:
		var p := de.lerp(ate, s / maxf(comp, 0.01))
		var c := Vector2i(roundi(p.x), roundi(p.z))
		if not a.is_in_boundsv(c) or a.is_point_solid(c):
			return false
		s += 0.4
	return true
