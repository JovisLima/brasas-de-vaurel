## O chão do lado de fora da muralha por onde a gente da vila anda: o anel de gramado em volta dela e as quatro estradas, até
## o fim da ponte. Dentro da vila quem sabe o caminho é multidao.gd; aqui a conta é a mesma (A* numa grade, com as retas
## esticadas), mas as formas vêm da física: tudo o que segura uma pessoa conta como obstáculo.
## Rocha não fecha o caminho, só o deixa caro: dá-se a volta sempre que há por onde, e sem outro jeito passa-se por cima
## (vigia_escala.gd). Árvore, muro, coluna e construção fecham.
extends RefCounted

const RelevoScript = preload("res://scripts/relevo.gd")

## Lado de cada célula (m) e quanto o caminho passa longe dos obstáculos.
const GRADE := 0.4
const FOLGA := 0.45
## O anel começa a esta distância (m) da muralha e vai até a beira do penhasco.
const DO_MURO := 0.95
const BEIRA := 1.6
## Meia largura livre da estrada, entre os muros baixos, e até onde ela vai (m do sino).
const ESTRADA := 2.0
const ATE := 56.0
## Chão mais íngreme que isto (0 = plano, 1 = parede) não é caminho.
const INGREME := 0.2
## Quantas vezes mais caro é cada metro por cima de uma rocha.
const PESO_ROCHA := 14.0
## Do chão (m): o que não passa de BAIXO se pula andando, e o que começa acima de ALTO fica por cima da cabeça.
const BAIXO := 0.3
const ALTO := 2.1
## Formas riscadas por quadro quando mede de novo com o jogo andando.
const POR_QUADRO := 10

enum { FECHADO, LIVRE, ROCHA }


## O caminho de quem anda: os pontos que faltam e o lugar para onde ele leva.
class Trilha:
	extends RefCounted
	var pontos: Array[Vector2] = []
	var fim := Vector2.INF
	var versao := -1


var main
var pronto := false
## Cada vez que a medida muda, este número sobe (quem guarda caminho joga o antigo fora).
var versao := 0
var _n := 0
var _chao := PackedByteArray()  # só o relevo: LIVRE ou FECHADO
var _abertas := PackedInt32Array()  # células LIVRE de _chao: as únicas que uma medida nova pode mudar
var _ocupa := PackedByteArray()  # com os obstáculos
var _nova := PackedByteArray()
var _fila: Array = []
var _alturas := {}
var _astar := AStarGrid2D.new()


func _init(m) -> void:
	main = m
	_n = int(ceil((ATE + 2.0) / GRADE)) * 2 + 1
	_chao.resize(_n * _n)
	_astar.region = Rect2i(0, 0, _n, _n)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	_astar.fill_solid_region(_astar.region, true)
	var dentro: float = main.MURO_RAIO + DO_MURO
	var beira: float = main.PLATEAU_RADIUS - BEIRA
	for z in _n:
		for x in _n:
			var p := _meio(x, z)
			var r := p.length()
			if r < dentro or r > ATE:
				continue
			if not na_estrada(p) and (r > beira or main.relevo.inclinacao(Vector3(p.x, 0, p.y)) > INGREME):
				continue
			_chao[z * _n + x] = LIVRE
			_abertas.append(z * _n + x)
	_ocupa = _chao.duplicate()


## Em cima de uma das quatro estradas dos portões?
func na_estrada(p: Vector2) -> bool:
	for ar in main.AREAS:
		var dir := Vector2.from_angle(deg_to_rad(float(ar["angulo"])))
		if p.dot(dir) > 0.0 and absf(p.cross(dir)) < ESTRADA:
			return true
	return false


# ---------------------------------------------------------------- medir

## Procura tudo o que é sólido e refaz a grade. `ja`: de uma vez (carregando a partida); senão, um pouco por quadro (passar).
func medir(ja: bool = false) -> void:
	_nova = _chao.duplicate()
	_fila = _formas()
	if ja:
		passar(_fila.size())


func medindo() -> bool:
	return not _fila.is_empty()


## Risca mais algumas formas da medida que está sendo feita; com a última, a grade nova entra no lugar da antiga.
func passar(quantas: int = POR_QUADRO) -> void:
	if _nova.is_empty():
		return
	for i in mini(quantas, _fila.size()):
		var f: Array = _fila.pop_back()
		_riscar(f[0], f[1], f[2], f[3])
	if not _fila.is_empty():
		return
	for i in _abertas:
		var v := _nova[i]
		if v == _ocupa[i] and pronto:
			continue
		var c := Vector2i(i % _n, i / _n)
		_astar.set_point_solid(c, v == FECHADO)
		_astar.set_point_weight_scale(c, PESO_ROCHA if v == ROCHA else 1.0)
	_ocupa = _nova
	_nova = PackedByteArray()
	pronto = true
	versao += 1


## [contorno visto de cima, é rocha?, de que altura, até que altura] de cada forma que segura uma pessoa de pé aqui fora.
func _formas() -> Array:
	var r: Array = []
	var q := PhysicsShapeQueryParameters3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = ATE
	cil.height = 16.0
	q.shape = cil
	q.transform.origin = Vector3(0, 0, 0)
	q.collision_mask = 1 | 16 | 64 | 256
	for a in (main as Node3D).get_world_3d().direct_space_state.intersect_shape(q, 4096):
		var corpo = a["collider"]
		# gente e bicho saem do lugar; a muralha é o limite de dentro (as portarias, não: as torres delas avançam)
		if not corpo is StaticBody3D or corpo.is_in_group("muralha") or corpo == main.corpo_chao or corpo == main.tobias:
			continue
		var dono: Node3D = corpo.shape_owner_get_owner(corpo.shape_find_owner(a["shape"]))
		if dono == null:
			continue
		var forma: Shape3D = corpo.shape_owner_get_shape(corpo.shape_find_owner(a["shape"]), 0)
		r.append_array(_contornos(forma, dono.global_transform, rocha(corpo)))
	return r


## Dá para passar por cima? Só pedra: nem árvore, nem muro, nem construção.
static func rocha(corpo) -> bool:
	if corpo == null or not corpo is Node:
		return false
	if corpo.is_in_group("recursos"):
		return String(corpo.kind) == "pedra"
	return corpo.has_meta("escalavel") and (corpo.collision_layer & 256 != 0 or String(corpo.name).begins_with("Rochas"))


func _contornos(s: Shape3D, t: Transform3D, pedra: bool) -> Array:
	var pontos := PackedVector3Array()
	if s is BoxShape3D:
		for i in 8:
			pontos.append(Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1) * s.size * 0.5)
	elif s is ConvexPolygonShape3D:
		pontos = s.points
	elif s is CylinderShape3D or s is CapsuleShape3D:
		for i in 12:
			for y in [-0.5, 0.5]:
				pontos.append(Vector3(cos(TAU * i / 12.0) * s.radius, y * s.height, sin(TAU * i / 12.0) * s.radius))
	elif s is SphereShape3D:
		for i in 12:
			pontos.append(Vector3(cos(TAU * i / 12.0) * s.radius, 0, sin(TAU * i / 12.0) * s.radius))
		pontos.append_array([Vector3.UP * s.radius, Vector3.DOWN * s.radius])
	elif s is ConcavePolygonShape3D:
		var r: Array = []
		var f: PackedVector3Array = s.get_faces()
		for i in range(0, f.size(), 3):
			r.append_array(_contorno(PackedVector3Array([t * f[i], t * f[i + 1], t * f[i + 2]]), pedra))
		return r
	return _contorno(t * pontos, pedra)


func _contorno(pontos: PackedVector3Array, pedra: bool) -> Array:
	if pontos.size() < 3:
		return []
	var plano := PackedVector2Array()
	var meio := Vector2.ZERO
	var baixo := INF
	var alto := -INF
	for p in pontos:
		plano.append(Vector2(p.x, p.z))
		meio += Vector2(p.x, p.z) / pontos.size()
		baixo = minf(baixo, p.y)
		alto = maxf(alto, p.y)
	if meio.length() < main.MURO_RAIO - 3.0 or meio.length() > ATE + 3.0:
		return []
	var c := Geometry2D.convex_hull(plano)
	if c.size() < 4:
		return []
	c.remove_at(c.size() - 1)  # o último repete o primeiro
	return [[c, pedra, baixo, alto]]


## Marca as células em que uma pessoa encostaria neste contorno. A altura se compara com o chão de cada célula: o penedo
## que sustenta a estrada por baixo não barra quem anda em cima dela.
func _riscar(c: PackedVector2Array, pedra: bool, baixo: float, alto: float) -> void:
	var caixa := Rect2(c[0], Vector2.ZERO)
	for p in c:
		caixa = caixa.expand(p)
	caixa = caixa.grow(FOLGA)
	var a := _cel(caixa.position)
	var b := _cel(caixa.end)
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var i := z * _n + x
			if _nova[i] == FECHADO or (pedra and _nova[i] == ROCHA):
				continue
			if _dist(c, _meio(x, z)) < FOLGA:
				var chao := _altura(i)
				if alto < chao + BAIXO or baixo > chao + ALTO:
					continue
				_nova[i] = ROCHA if pedra else FECHADO


## A altura do chão no meio da célula `i`, lida do relevo uma vez só.
func _altura(i: int) -> float:
	if not _alturas.has(i):
		var p := _meio(i % _n, i / _n)
		_alturas[i] = main.relevo.altura_malha(Vector3(p.x, 0, p.y))
	return _alturas[i]


static func _dist(c: PackedVector2Array, p: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(p, c):
		return 0.0
	var d := INF
	for i in c.size():
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, c[i], c[(i + 1) % c.size()])))
	return d


# ---------------------------------------------------------------- caminho

func _meio(x: int, z: int) -> Vector2:
	var m := (_n - 1) / 2
	return Vector2((x - m) * GRADE, (z - m) * GRADE)


func _cel(p: Vector2) -> Vector2i:
	var m := (_n - 1) / 2
	return Vector2i(clampi(roundi(p.x / GRADE) + m, 0, _n - 1), clampi(roundi(p.y / GRADE) + m, 0, _n - 1))


## O que há neste ponto: FECHADO, LIVRE ou ROCHA.
func em(p: Vector2) -> int:
	var c := _cel(p)
	return _ocupa[c.y * _n + c.x]


## A célula livre mais perto de `c`, até `raio` células dela (Vector2i(-1, -1) = nenhuma).
func _livre_perto(c: Vector2i, raio: int) -> Vector2i:
	if _ocupa[c.y * _n + c.x] == LIVRE:
		return c
	var melhor := Vector2i(-1, -1)
	var dist := INF
	for r in range(1, raio + 1):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var q := c + Vector2i(dx, dz)
				var d := Vector2(dx, dz).length()
				if d < dist and q.x >= 0 and q.y >= 0 and q.x < _n and q.y < _n and _ocupa[q.y * _n + q.x] == LIVRE:
					dist = d
					melhor = q
		if dist <= r:
			break
	return melhor


## O chão livre mais perto de `p`, a no máximo `raio` metros (Vector2.INF = não há).
func livre_perto(p: Vector2, raio: float) -> Vector2:
	var c := _livre_perto(_cel(p), int(raio / GRADE))
	return Vector2.INF if c.x < 0 else (p if c == _cel(p) else _meio(c.x, c.y))


## Dá para ir em linha reta, sem encostar em nada nem subir em rocha?
func ve(a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, int(a.distance_to(b) / (GRADE * 0.45)))
	for k in n + 1:
		if em(a.lerp(b, float(k) / n)) != LIVRE:
			return false
	return true


## Caminho de `a` até `b` em volta dos obstáculos, com as retas esticadas (sem o ponto de partida). Vazio: não há por onde.
func caminho(a: Vector2, b: Vector2) -> Array[Vector2]:
	var r: Array[Vector2] = []
	if ve(a, b):
		r.append(b)
		return r
	var ca := _livre_perto(_cel(a), 12)
	var cb := _livre_perto(_cel(b), 12)
	if ca.x < 0 or cb.x < 0:
		return r
	var ids := _astar.get_id_path(ca, cb)
	if ids.is_empty():
		return r
	var bruto: Array[Vector2] = [a]
	for c in ids:
		bruto.append(_meio(c.x, c.y))
	if cb == _cel(b):
		bruto.append(b)
	var at := 0
	while at < bruto.size() - 1:
		var prox := at + 1
		# pula para o mais longe que se vê; procurar de trás para a frente custaria demais num caminho de volta inteira
		while prox < bruto.size() - 1 and ve(bruto[at], bruto[prox + 1]):
			prox += 1
		r.append(bruto[prox])
		at = prox
	return r


## Metros a andar de `a` até `b` (INF = não há caminho).
func distancia(a: Vector2, b: Vector2) -> float:
	var soma := 0.0
	var de := a
	var l := caminho(a, b)
	if l.is_empty():
		return INF
	for p in l:
		soma += de.distance_to(p)
		de = p
	return soma


## O próximo ponto a mirar, de `de` até `ate`. Guarda o caminho em `t`.
func proximo(t: Trilha, de: Vector2, ate: Vector2) -> Vector2:
	if t.pontos.is_empty() or t.versao != versao or t.fim.distance_squared_to(ate) > 1.0:
		t.versao = versao
		t.fim = ate
		t.pontos = caminho(de, ate)
		if t.pontos.is_empty():
			return ate
	while t.pontos.size() > 1 and (de.distance_squared_to(t.pontos[0]) < 0.06 or ve(de, t.pontos[1])):
		t.pontos.pop_front()
	# o lugar fica encostado num obstáculo: do último ponto livre em diante vai reto, e a física segura o corpo
	if t.pontos.size() == 1 and de.distance_squared_to(t.pontos[0]) < 0.12:
		return ate
	return t.pontos[0]
