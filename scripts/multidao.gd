## Quem anda pela vila (moradores, vendedores, vigias, cachorro) não atravessa construção nem passa por dentro
## de outra pessoa. Aqui ficam as formas sólidas da vila vistas de cima, o caminho em volta delas (A* numa
## grade) e o passo de cada um: desvia para a direita de quem vem de frente, contorna quem está parado e, se
## mesmo assim encostar, os dois se afastam.
## As formas saem da semente do mundo (mais as obras dos jogadores), então os caminhos são iguais em todos os
## computadores do coop. O desvio de cada passo é conta de cada um: só muda alguns palmos do lugar da pessoa.
extends Node

const Util = preload("res://scripts/util.gd")

## Lado de cada célula do caminho (m) e quanto o caminho passa longe das construções.
const GRADE := 0.4
const FOLGA := 0.45
## Raio do corpo de um adulto (m), a sobra que cada um tenta deixar e quanto o corpo encosta na parede.
const CORPO := 0.34
const SOBRA := 0.12
const PAREDE := 0.3
## Até onde (m) e com quantos segundos de antecedência alguém é levado em conta para desviar.
const VER := 3.0
const ANTES := 1.6
## Lado das células que guardam quais formas ficam perto (m).
const CELULA := 3.0
## Até onde (m do sino) se anda sem sair da muralha.
const DENTRO := 1.5


## Alguém que ocupa lugar na vila.
class Pessoa:
	extends RefCounted
	var no: Node3D
	var raio := CORPO
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	## Onde estava no quadro anterior: é daqui que sai `vel` (quem anda já chega com `pos` no lugar novo).
	var antes := Vector2.ZERO
	## Está à vista (não está em casa, na Fenda nem longe).
	var aqui := false
	## Não cede lugar (trabalhando, sentado, jogador): quem passa é que desvia.
	var firme := true
	## Quem manda nela a tirou da rua (dentro de casa): não ocupa lugar.
	var fora := false
	var desvio := Vector2.ZERO
	var trilha: Array[Vector2] = []
	var fim := Vector2.INF
	var refaz := 0.0


var main
var pessoas: Array[Pessoa] = []
## Formas: centro, meia medida (y < 0 = redonda, com o raio em x) e giro (cosseno, seno).
var _centro := PackedVector2Array()
var _meia := PackedVector2Array()
var _giro := PackedVector2Array()
var _perto := {}
## As primeiras são do cenário; daqui em diante são obras dos jogadores.
var _fixas := 0
var _obras: Array = []
var _n := 0
var _ocupa := PackedByteArray()
var _ocupa_fixa := PackedByteArray()
var _astar: AStarGrid2D
var _relogio := 0.0


# ---------------------------------------------------------------- formas

## Mede tudo o que é sólido na vila. Chamado depois de o cenário e os postos de trabalho estarem no lugar.
func medir() -> void:
	_centro.clear()
	_meia.clear()
	_giro.clear()
	_perto.clear()
	_obras.clear()
	_montar_grade()
	if main.bell != null:
		# a base do sino é um degrau largo: os caminhos dão a volta, mas quem persegue um monstro sobe nela (degrau())
		_redonda(main.bell.global_position, float(main.bell.PATAMAR_RAIO) + 0.25)
		_redonda(main.bell.global_position, 1.7)
	for n in main.get_children():
		_medir_corpo(n)
	if main.vila_arte != null:
		for n in main.vila_arte.get_children():
			_medir_corpo(n)
			if String(n.name).begins_with("CasaVila"):
				# barril, caixote, lenha ou saco de sal do lado da porta
				for p in n.get_children():
					if String(p.name).begins_with("pr_"):
						_redonda((p as Node3D).global_position, 0.5)
	if main.moradores != null and main.moradores._cenario != null:
		for n in main.moradores._cenario.get_children():
			if n.has_meta("banco"):
				_caixa((n as Node3D).global_transform, n.get_meta("banco"))
			else:
				_medir_corpo(n)
	# o que se vê e não tem colisão, ou tem uma bem menor que o modelo
	var planta = main.PlantaVila
	for k in planta.PRODUTORAS:
		_redonda(planta.PRODUTORAS[k], planta.PRODUTORA_RAIO - 0.2)
	_redonda(planta.FOGUEIRA, 0.8)
	_redonda(planta.PIRA, 1.15)
	if main.missoes.quadro != null:
		_caixa(main.missoes.quadro.global_transform, Vector2(2.1, 0.7))
	if main.quadro != null:
		_caixa(main.quadro.global_transform, Vector2(2.1, 0.7))
	for b in bancas():
		_caixa(b[0], b[1])
	for b in get_tree().get_nodes_in_group("bases_torre"):
		_caixa(b.global_transform, Vector2(2.4, 2.4))
	# estandartes e postes que aparecem com o renome da conta: contam sempre, para o caminho ser igual em todos
	for i in 8:
		var a := TAU * i / 8.0 + 0.2
		_redonda(Vector3(cos(a), 0, sin(a)) * 10.0, 0.25)
	for graus in [33.0, 147.0, 213.0, 237.0, 303.0, 327.0]:
		_redonda(Vector3(cos(deg_to_rad(graus)), 0, sin(deg_to_rad(graus))) * 12.5, 0.3)
	_fixas = _centro.size()
	# quem tem lugar certo na vila: os caminhos passam ao largo (mas a pessoa pode sair dali)
	for n in _gente_de_lugar_certo():
		_riscar_redondo(_no_lugar(n).origin, 0.45)
	_ocupa_fixa = _ocupa.duplicate()
	_tapar_becos()


## O que fica em volta de quem atende e não tem colisão: o curtume e o mostruário da Nena (npc.gd; conta desde o
## nível 1, para o caminho não mudar quando a oficina sobe) e a banca da Dona Fia. [onde, tamanho no chão]
func bancas() -> Array:
	var r: Array = [[_no_lugar(main.nena).translated_local(Vector3(2.5, 0, 1.2)), Vector2(1.9, 1.9)]]
	for par in [[main.nena, "vil_curtume", Vector2(2.9, 2.4)], [main.resgates.nos["fia"], "vil_banca", Vector2(2.2, 1.7)]]:
		for f in par[0].visual.get_children():
			if String(f.name).begins_with(par[1]):
				r.append([_no_lugar(par[0]) * (f as Node3D).transform.orthonormalized(), par[2]])
	return r


## O ponto cai em cima de uma delas, com `folga` de sobra?
func na_banca(p: Vector3, folga: float) -> bool:
	return bancas().any(func(b):
		var q: Vector3 = (b[0] as Transform3D).affine_inverse() * p
		return absf(q.x) < b[1].x * 0.5 + folga and absf(q.z) < b[1].y * 0.5 + folga)


func _gente_de_lugar_certo() -> Array:
	return [main.ivo, main.nena, main.ilda, main.pipa] + main.resgates.nos.values()


## O lugar certo de um vendedor ou resgatado, mesmo se ele ainda não chegou à vila ou saiu para lutar.
func _no_lugar(n: Node3D) -> Transform3D:
	var id := String(n.kind)
	if main.resgates.PESSOAS.has(id):
		var pos: Vector3 = main.resgates.PESSOAS[id]["pos"]
		return Transform3D(Basis(Vector3.UP, main.PlantaVila.giro_de_quem_atende(pos)), pos)
	return n.global_transform


func _medir_corpo(n: Node) -> void:
	# gente não é construção; a muralha é o limite da vila; o chão não conta; as obras entram por _ver_obras
	if not n is StaticBody3D or n.is_in_group("npcs") or n.is_in_group("muralha") or n.is_in_group("structures") or n == main.bell:
		return
	for c in n.get_children():
		if not c is CollisionShape3D:
			continue
		var p: Vector3 = c.global_position
		if Vector2(p.x, p.z).length() > main.MURO_RAIO or p.y < -3.0:
			continue
		var s: Shape3D = c.shape
		if s is BoxShape3D:
			_caixa(c.global_transform, Vector2(s.size.x, s.size.z))
		elif s is CylinderShape3D or s is CapsuleShape3D:
			_redonda(p, s.radius)


func _redonda(p: Vector3, raio: float) -> void:
	_nova(Vector2(p.x, p.z), Vector2(raio, -1.0), 0.0)


func _caixa(t: Transform3D, tam: Vector2) -> void:
	_nova(Vector2(t.origin.x, t.origin.z), tam * 0.5, t.basis.orthonormalized().get_euler().y)


func _nova(c: Vector2, meia: Vector2, giro: float) -> void:
	var i := _centro.size()
	_centro.append(c)
	_meia.append(meia)
	_giro.append(Vector2(cos(giro), sin(giro)))
	var alcance := (meia.x if meia.y < 0.0 else meia.length()) + 1.0
	for x in range(floori((c.x - alcance) / CELULA), floori((c.x + alcance) / CELULA) + 1):
		for z in range(floori((c.y - alcance) / CELULA), floori((c.y + alcance) / CELULA) + 1):
			var k := Vector2i(x, z)
			var l: PackedInt32Array = _perto.get(k, PackedInt32Array())
			l.append(i)
			_perto[k] = l
	_riscar(i)


## Distância (m) de um ponto até a forma `i`; negativa = dentro dela.
func _dist(i: int, p: Vector2) -> float:
	var q := p - _centro[i]
	var m := _meia[i]
	if m.y < 0.0:
		return q.length() - m.x
	var g := _giro[i]
	q = Vector2(absf(q.x * g.x - q.y * g.y), absf(q.x * g.y + q.y * g.x)) - m
	if q.x > 0.0 and q.y > 0.0:
		return q.length()
	return maxf(q.x, q.y)


## Para que lado se sai da forma `i` estando em `p`.
func _saida(i: int, p: Vector2) -> Vector2:
	var q := p - _centro[i]
	var m := _meia[i]
	if m.y < 0.0:
		return q.normalized() if q.length_squared() > 0.0001 else Vector2.RIGHT
	var g := _giro[i]
	var l := Vector2(q.x * g.x - q.y * g.y, q.x * g.y + q.y * g.x)
	var d := l.abs() - m
	var s := Vector2(signf(l.x) if l.x != 0.0 else 1.0, signf(l.y) if l.y != 0.0 else 1.0)
	var n := (d.normalized() * s) if d.x > 0.0 and d.y > 0.0 else (Vector2(s.x, 0) if d.x > d.y else Vector2(0, s.y))
	return Vector2(n.x * g.x + n.y * g.y, -n.x * g.y + n.y * g.x)


func _formas_perto(p: Vector2) -> PackedInt32Array:
	return _perto.get(Vector2i(floori(p.x / CELULA), floori(p.y / CELULA)), PackedInt32Array())


## Distância (m) até a construção mais próxima (no máximo 1 m: além disso não importa).
func vao(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	var d := 1.0
	for i in _formas_perto(q):
		d = minf(d, _dist(i, q))
	return d


## O ponto está dentro da vila, com `folga` metros livres em volta (até 1 m)?
func livre(p: Vector3, folga: float) -> bool:
	return Vector2(p.x, p.z).length() < main.MURO_RAIO - DENTRO and vao(p) >= minf(folga, 1.0)


# ---------------------------------------------------------------- caminho

func _montar_grade() -> void:
	_n = int(ceil(main.MURO_RAIO / GRADE)) * 2 + 1
	_ocupa.resize(_n * _n)
	_ocupa.fill(0)
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _n, _n)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	var lim: float = main.MURO_RAIO - DENTRO
	for z in _n:
		for x in _n:
			if _meio(x, z).length() > lim:
				_tapar(x, z)


func _tapar(x: int, z: int) -> void:
	_ocupa[z * _n + x] = 1
	_astar.set_point_solid(Vector2i(x, z), true)


func _meio(x: int, z: int) -> Vector2:
	var m := (_n - 1) / 2
	return Vector2((x - m) * GRADE, (z - m) * GRADE)


func _cel(p: Vector2) -> Vector2i:
	var m := (_n - 1) / 2
	return Vector2i(clampi(roundi(p.x / GRADE) + m, 0, _n - 1), clampi(roundi(p.y / GRADE) + m, 0, _n - 1))


## Tapa as células em que passar encostaria na forma `i`.
func _riscar(i: int) -> void:
	var m := _meia[i]
	var alcance := (m.x if m.y < 0.0 else m.length()) + FOLGA + GRADE
	var a := _cel(_centro[i] - Vector2(alcance, alcance))
	var b := _cel(_centro[i] + Vector2(alcance, alcance))
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _dist(i, _meio(x, z)) < FOLGA:
				_tapar(x, z)


## Canto sem saída (atrás das casas) não conta como chão livre: dali não há caminho para o resto da vila.
func _tapar_becos() -> void:
	var ini := _aberta_perto(_cel(Vector2(6.2, 6.2)))
	var visto := PackedByteArray()
	visto.resize(_ocupa.size())
	var fila := PackedInt32Array([ini.y * _n + ini.x])
	visto[fila[0]] = 1
	while not fila.is_empty():
		var c := fila[-1]
		fila.remove_at(fila.size() - 1)
		for d in [1, -1, _n, -_n]:
			var q: int = c + d
			if q >= 0 and q < visto.size() and visto[q] == 0 and _ocupa[q] == 0:
				visto[q] = 1
				fila.append(q)
	for q in visto.size():
		if visto[q] == 0 and _ocupa[q] == 0:
			_tapar(q % _n, q / _n)


func _riscar_redondo(p: Vector3, raio: float) -> void:
	var c := Vector2(p.x, p.z)
	var r := raio + FOLGA
	var a := _cel(c - Vector2(r, r))
	var b := _cel(c + Vector2(r, r))
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if _meio(x, z).distance_to(c) < r:
				_tapar(x, z)


func _aberta(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < _n and c.y < _n and _ocupa[c.y * _n + c.x] == 0


## A célula aberta mais perto de `c` (ela mesma, se estiver aberta).
func _aberta_perto(c: Vector2i) -> Vector2i:
	if _aberta(c):
		return c
	var melhor := c
	var dist := INF
	for r in range(1, 16):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dz)) != r:
					continue
				var d := Vector2(dx, dz).length()
				if d < dist and _aberta(c + Vector2i(dx, dz)):
					dist = d
					melhor = c + Vector2i(dx, dz)
		if dist <= r:
			break
	return melhor


## Dá para ir em linha reta de `a` até `b` sem encostar em nada?
func ve(a: Vector2, b: Vector2) -> bool:
	var l := a.distance_to(b)
	var n := maxi(1, int(l / (GRADE * 0.45)))
	var m := (_n - 1) / 2
	var passo := (b - a) / (n * GRADE)
	var p := a / GRADE
	for k in n + 1:
		var x := roundi(p.x) + m
		var z := roundi(p.y) + m
		if x < 0 or z < 0 or x >= _n or z >= _n or _ocupa[z * _n + x] != 0:
			return false
		p += passo
	return true


## Caminho de `a` até `b` em volta das construções, já esticado (corta os cantos onde a reta está livre).
## Uma ponta encostada em algo (porta, bancada) entra e sai pela célula aberta mais próxima.
func caminho(a: Vector2, b: Vector2) -> Array[Vector2]:
	var reto: Array[Vector2] = [a, b]
	if _astar == null or ve(a, b):
		return reto
	var ca := _cel(a)
	var cb := _cel(b)
	var ids := _astar.get_id_path(_aberta_perto(ca), _aberta_perto(cb), true)
	if ids.is_empty():
		return reto
	var bruto: Array[Vector2] = [a]
	for k in range(0 if ids[0] != ca else 1, ids.size() if ids[-1] != cb else ids.size() - 1):
		bruto.append(_meio(ids[k].x, ids[k].y))
	bruto.append(b)
	# de cada ponto pula para o mais longe que se vê em linha reta
	var liso: Array[Vector2] = [a]
	var at := 0
	while at < bruto.size() - 1:
		var prox := at + 1
		for q in range(bruto.size() - 1, at + 1, -1):
			if ve(bruto[at], bruto[q]):
				prox = q
				break
		liso.append(bruto[prox])
		at = prox
	return liso


# ---------------------------------------------------------------- pessoas

func entrar(no: Node3D, raio: float = CORPO) -> Pessoa:
	for q in pessoas:
		if q.no == no:
			q.raio = raio
			return q
	var p := Pessoa.new()
	p.no = no
	p.raio = raio
	p.pos = Vector2(no.global_position.x, no.global_position.z)
	p.antes = p.pos
	pessoas.append(p)
	return p


func de(no: Node3D) -> Pessoa:
	for q in pessoas:
		if q.no == no:
			return q
	return null


## Vendedores, vigias e jogadores entram sozinhos na conta; quem saiu do jogo deixa de contar.
func _ver_gente() -> void:
	pessoas = pessoas.filter(func(p): return is_instance_valid(p.no))
	for n in get_tree().get_nodes_in_group("npcs"):
		if not String(n.kind) in ["quadro", "voz", "tobias"]:
			entrar(n, 0.42 if String(n.kind) == "ivo" else CORPO + 0.02)
	for n in get_tree().get_nodes_in_group("vigias"):
		entrar(n, 0.38)
	for n in get_tree().get_nodes_in_group("players"):
		entrar(n, 0.34)


## Torres e muros que os jogadores erguem (ou perdem) dentro da vila também entram no caminho.
func _ver_obras() -> void:
	if _astar == null:
		return
	var agora: Array = []
	for s in get_tree().get_nodes_in_group("structures"):
		if s.kind in ["torre", "muro"] and Util.flat_dist(s.global_position, Vector3.ZERO) < main.MURO_RAIO:
			agora.append(s.get_instance_id())
	if agora == _obras:
		return
	_obras = agora
	# volta ao cenário puro e põe as obras de agora por cima
	_centro.resize(_fixas)
	_meia.resize(_fixas)
	_giro.resize(_fixas)
	for k in _perto:
		var l: PackedInt32Array = _perto[k]
		while not l.is_empty() and l[-1] >= _fixas:
			l.remove_at(l.size() - 1)
		_perto[k] = l
	for i in _ocupa.size():
		if _ocupa[i] != _ocupa_fixa[i]:
			_astar.set_point_solid(Vector2i(i % _n, i / _n), false)
	_ocupa = _ocupa_fixa.duplicate()
	for id in agora:
		var s = instance_from_id(id)
		if s.kind == "torre":
			_redonda(s.global_position, 1.0)
		else:
			_caixa(Transform3D(Basis(Vector3.UP, s.rotation.y), s.global_position), Vector2(2.4, 0.6))
	_tapar_becos()
	for p in pessoas:
		p.trilha.clear()
	if main.moradores != null:
		main.moradores.esquecer_caminhos()


func _process(delta: float) -> void:
	if main == null:
		return
	_relogio -= delta
	if _relogio <= 0.0:
		_relogio = 1.0
		_ver_gente()
		_ver_obras()
	var d := maxf(delta, 0.001)
	var k := minf(delta * 12.0, 1.0)
	for p in pessoas:
		if not is_instance_valid(p.no):
			p.aqui = false
			continue
		p.aqui = p.no.visible and not p.fora
		var g: Vector3 = p.no.global_position
		var q := Vector2(g.x, g.z)
		var v := (q - p.antes) / d
		p.vel = p.vel.lerp(v if v.length_squared() < 100.0 else Vector2.ZERO, k)
		p.pos = q
		p.antes = q


## Alguém parado já ocupa este lugar?
func ocupado(p: Pessoa, alvo: Vector3) -> bool:
	var ate := Vector2(alvo.x, alvo.z)
	for o in pessoas:
		if o != p and o.aqui and o.vel.length_squared() < 0.04 and o.pos.distance_to(ate) < p.raio + o.raio:
			return true
	return false


## Velocidade (m/s) para ir até `alvo` contornando as construções e as pessoas do caminho. `direto`: em linha
## reta, só desviando das pessoas (fora da muralha não há grade).
func rumo(p: Pessoa, alvo: Vector3, vel: float, delta: float, direto: bool = false) -> Vector2:
	var ate := Vector2(alvo.x, alvo.z)
	var ponto := ate if direto else _proximo(p, ate, delta)
	var para := ponto - p.pos
	var falta := para.length()
	if falta < 0.01:
		p.desvio = Vector2.ZERO
		return Vector2.ZERO
	var quer := para / falta * vel
	if ponto == ate:
		quer = quer.limit_length(falta / maxf(delta, 0.001))
	p.desvio = p.desvio.lerp(_desvio(p, quer, vel), minf(delta * 9.0, 1.0))
	return (quer + p.desvio).limit_length(vel * 1.1)


## O próximo ponto a mirar: o alvo, se dá para vê-lo; senão a próxima quina do caminho.
func _proximo(p: Pessoa, ate: Vector2, delta: float) -> Vector2:
	if _astar == null or p.pos.distance_squared_to(ate) < 0.3 or ve(p.pos, ate):
		p.trilha.clear()
		return ate
	p.refaz -= delta
	if p.trilha.is_empty() or p.refaz <= 0.0 or p.fim.distance_squared_to(ate) > 1.0:
		p.refaz = 0.7
		p.fim = ate
		p.trilha = caminho(p.pos, ate)
		p.trilha.pop_front()
	while p.trilha.size() > 1 and (p.pos.distance_squared_to(p.trilha[0]) < 0.09 or ve(p.pos, p.trilha[1])):
		p.trilha.pop_front()
	return p.trilha[0] if not p.trilha.is_empty() else ate


## Empurrão de lado (m/s) para não trombar com ninguém no próximo segundo e meio.
func _desvio(p: Pessoa, quer: Vector2, vel: float) -> Vector2:
	var v := quer.length()
	if v < 0.05:
		return Vector2.ZERO
	var frente := quer / v
	var direita := Vector2(-frente.y, frente.x)
	var soma := Vector2.ZERO
	for o in pessoas:
		if o == p or not o.aqui:
			continue
		var rel := o.pos - p.pos
		if rel.length_squared() > VER * VER:
			continue
		var vr := quer - o.vel
		var vr2 := vr.length_squared()
		if vr2 < 0.01:
			continue
		var t := rel.dot(vr) / vr2
		if t <= 0.0 or t > ANTES:
			continue
		# onde o outro vai estar, visto por mim, quando os dois passarem mais perto
		var passa := rel - vr * t
		var perto := passa.length()
		var folga := p.raio + o.raio + SOBRA
		if perto >= folga:
			continue
		# de frente, cada um vai para a sua direita (os dois se livram); senão foge do lado em que ele passa
		var foge := direita if perto < 0.15 or absf(passa.dot(direita)) < 0.08 else direita * -signf(passa.dot(direita))
		var forca := (0.35 + (folga - perto) / folga) * (1.15 - t / ANTES)
		soma += foge * forca
		# em cima da hora também tira o pé
		if t < 0.5 and rel.dot(frente) > 0.0:
			soma -= frente * forca * 0.35
	return soma.limit_length(1.2) * vel


## Anda até `alvo`. Quem encosta em alguém ou numa parede é posto para fora na hora.
func andar(p: Pessoa, alvo: Vector3, vel: float, delta: float) -> void:
	var g: Vector3 = p.no.global_position
	p.pos = Vector2(g.x, g.z)
	var ate := Vector2(alvo.x, alvo.z)
	var novo := _afastar(p, p.pos + rumo(p, alvo, vel, delta) * delta, ate)
	p.no.global_position = Vector3(novo.x, lerpf(g.y, alvo.y + degrau(novo), minf(delta * 8.0, 1.0)), novo.y)
	p.pos = novo


## Altura (m) da base do sino num ponto: a mesma rampa da colisão dela (bell.gd).
func degrau(q: Vector2) -> float:
	if main.bell == null:
		return 0.0
	var r := q.distance_to(Vector2(main.bell.global_position.x, main.bell.global_position.z))
	return main.bell.BASE_ALTURA * clampf((main.bell.PATAMAR_RAIO - r) / (main.bell.PATAMAR_RAIO - main.bell.BASE_TOPO_RAIO), 0.0, 1.0)


## Tira um ponto de dentro das pessoas e das construções. `ate` é o lugar para onde ela vai: se ele mesmo encosta
## em algo (o banco, a bancada, a porta), pode chegar tão perto quanto ele.
func _afastar(p: Pessoa, novo: Vector2, ate: Vector2) -> Vector2:
	for volta in 2:
		for o in pessoas:
			if o == p or not o.aqui or p.firme:
				continue
			var rel := novo - o.pos
			var junto := p.raio + o.raio
			var d2 := rel.length_squared()
			if d2 >= junto * junto:
				continue
			var d := sqrt(d2)
			var para := rel / d if d > 0.02 else Vector2(-p.vel.y, p.vel.x).normalized() + Vector2(0.01, 0)
			novo += para * (junto - d) * (1.0 if o.firme else 0.55)
		for i in _formas_perto(novo):
			var d := _dist(i, novo)
			if d >= PAREDE:
				continue
			var pode := minf(PAREDE, _dist(i, ate))
			if d < pode:
				novo += _saida(i, novo) * (pode - d)
	var lim: float = main.MURO_RAIO - DENTRO + 0.4
	return novo if novo.length() < lim or ate.length() >= lim else novo.limit_length(lim)


## Põe a pessoa em `pos` de uma vez, sem cair em cima de outra.
func largar(p: Pessoa, pos: Vector3) -> void:
	var q := _afastar(p, Vector2(pos.x, pos.z), Vector2(pos.x, pos.z))
	p.no.global_position = Vector3(q.x, pos.y, q.y)
	p.pos = q
	p.antes = q
	p.vel = Vector2.ZERO
	p.desvio = Vector2.ZERO
	p.trilha.clear()


## Para os bichos: o ponto mais perto de `pos` que não fica dentro de ninguém.
func fora_das_pessoas(pos: Vector3, raio: float) -> Vector3:
	var q := Vector2(pos.x, pos.z)
	for o in pessoas:
		if not o.aqui:
			continue
		var rel := q - o.pos
		var junto := o.raio * 0.8 + raio
		var d := rel.length()
		if d < junto and d > 0.02:
			q += rel / d * (junto - d)
	return Vector3(q.x, pos.y, q.y)
