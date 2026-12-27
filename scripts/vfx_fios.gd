## Fios, cordas e teias da caixa de peças 3D (scripts/vfx_malhas.gd). SÓ VISUAL: roda em cada máquina, não mexe em vida
## nem em dano. Mesma regra das outras peças: estáticas, começam por `raiz`, recebem a paleta e um `op`, somem sozinhas.
##
##   fios(raiz, lista, pal, op)        fios esticados de um ponto a outro; as pontas podem seguir uma mão (Callable)
##   corda(raiz, mao, pal, op)         um fio comprido que pende e balança de verdade; .bater() estala como chicote
##   teia(raiz, pos, raio, pal, op)    rede que se abre no alto, cai, se molda ao chão, aperta e queima
extends RefCounted

const Malhas = preload("res://scripts/vfx_malhas.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const NOS := 28  # o mesmo de vfx/fio.gdshader

static var _cache := {}


## Cinza do fio apagado, tirada da paleta (na variante, puxa a cor do elemento).
static func _cor_fio(pal: Dictionary) -> Color:
	return Color(pal["fumaca"]).lerp(pal["nucleo"], 0.35).darkened(0.12)


## `lista`: Array de Dictionary com "de" e "ate" (Vector3, ou Callable que devolve um: a ponta acompanha), "atraso" (s),
##   "dura" (s inteiro depois de esticar; op "dura"), "larg" (× a largura), "barriga" (quanto ele se curva no meio: m para
##   baixo, ou um Vector3 em metros, ou um Callable que devolve o Vector3).
## op: "larg" (0,16 m de meia largura), "tiro" (0,12 s), "frouxo" (1), "vibra" (0,3 m), "dura" (1), "queima" (0,4 s),
##   "da_ponta" (true: queima de "ate" para "de"), "aceso" (1; 0 = fio de cinza), "pulso" (7 m/s), "esvai" (0; 1 = some
##   aos poucos perto de "ate", para o fio que vai para o céu).
## Devolve o nó: `queimar()` antecipa o fim, `acende(a, em)` muda o calor.
static func fios(raiz: Node, lista: Array, pal: Dictionary, op: Dictionary = {}) -> Fios:
	if not C.ok(raiz) or lista.is_empty():
		return null
	var no := Fios.new()
	no.name = "Fios"
	no.lista = lista
	no.tiro = float(op.get("tiro", 0.12))
	no.queima = float(op.get("queima", 0.4))
	no.m = _material(pal, op, raiz)
	no.m.set_shader_parameter("tiro", no.tiro)
	no.m.set_shader_parameter("queima", no.queima)
	no.m.set_shader_parameter("frouxo", float(op.get("frouxo", 1.0)))
	no.m.set_shader_parameter("vibra", float(op.get("vibra", 0.3)))
	no.m.set_shader_parameter("da_ponta", bool(op.get("da_ponta", true)))
	no.m.set_shader_parameter("esvai", float(op.get("esvai", 0.0)))
	var meio := Vector3.ZERO
	for i in lista.size():
		meio += _ponta(lista[i]["de"]) / lista.size()
	no.m.set_shader_parameter("segue", 1.0 if Malhas._segue(raiz, Malhas._no_chao(Efeitos._terreno(raiz), meio)) else 0.0)
	no.mm = Malhas._multi(_tira(20), lista.size())
	for i in lista.size():
		var f: Dictionary = lista[i]
		var fim := float(f.get("atraso", 0.0)) + no.tiro + float(f.get("dura", op.get("dura", 1.0)))
		f["_fim"] = fim
		f["_sem"] = randf()
		no.acaba = maxf(no.acaba, fim)
	raiz.add_child(no)
	no.global_transform = Transform3D.IDENTITY
	no._pintar(true)
	Malhas._no_multi(no, no.mm, no.m, AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0))
	return no


## Fio comprido preso a uma mão. `mao`: Callable que devolve a posição dela. Pende, arrasta e balança; chame `.bater(de,
## rumo, alcance, vel)` para estalar no chão, `.queimar(em)` para acabar.
## op: "comp" (11 m), "larg" (0,26), "sai" (0,5 s até desenrolar), "aceso" (0,35), "peso" (16 m/s²), "pe" (altura em que o dono
## pisa: fora do relevo, na Arena, é ela o chão).
static func corda(raiz: Node, mao: Callable, pal: Dictionary, op: Dictionary = {}) -> Corda:
	if not C.ok(raiz):
		return null
	var no := Corda.new()
	no.name = "Corda"
	no.mao = mao
	no.comp = float(op.get("comp", 11.0))
	no.sai = maxf(0.01, float(op.get("sai", 0.5)))
	no.peso = float(op.get("peso", 16.0))
	no.terreno = Efeitos._terreno(raiz)
	no.pe = float(op.get("pe", 0.0))
	no.m = _material(pal, Malhas._com({"larg": 0.26, "aceso": 0.35}, op), raiz)
	no.m.set_shader_parameter("corda", true)
	no.mesh = _tira(110)
	no.material_override = no.m
	no.custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.sorting_offset = 6.0  # por cima da rachadura que ele mesmo abre
	no.comeca()
	raiz.add_child(no)
	no.global_transform = Transform3D.IDENTITY
	return no


## Rede que se abre `alto` m acima de `pos`, cai em `cai` s, aperta e queima da beira para o meio.
## op: "alto" (14), "abre" (0,35), "cai" (1,0 s até o chão), "dura" (0,7 s no chão antes de arder), "queima" (0,7),
##   "raios" (15), "voltas" (raio · 0,85), "larg" (0,085).
static func teia(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := Malhas._mat("teia", pal, op)
	var cai := float(op.get("cai", 1.0))
	var arde := cai + float(op.get("dura", 0.7))
	var queima := float(op.get("queima", 0.7))
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("alto", float(op.get("alto", 14.0)))
	m.set_shader_parameter("abre", float(op.get("abre", 0.35)))
	m.set_shader_parameter("cai", cai)
	m.set_shader_parameter("queima_em", arde)
	m.set_shader_parameter("queima", queima)
	m.set_shader_parameter("raios", float(op.get("raios", 15.0)))
	m.set_shader_parameter("voltas", float(op.get("voltas", maxf(4.0, roundf(raio * 0.85)))))
	m.set_shader_parameter("larg", float(op.get("larg", 0.085)))
	m.set_shader_parameter("semente", randf() * 20.0)
	m.set_shader_parameter("cor_fio", op.get("cor_fio", _cor_fio(pal).lightened(0.25)))
	m.set_shader_parameter("segue", 1.0 if Malhas._segue(raiz, pos) else 0.0)
	var mi := Malhas._peca(raiz, "Teia", _disco(), m, pos, randf() * TAU)
	mi.custom_aabb = AABB(Vector3(-raio, -6.0, -raio) * 1.1, Vector3(raio * 2.2, float(op.get("alto", 14.0)) + raio + 8.0, raio * 2.2))
	mi.sorting_offset = 2.0
	Malhas._relogio(mi, m, arde + queima, op)
	return mi


# ---------------------------------------------------------------- por dentro

static func _ponta(p) -> Vector3:
	return p.call() if p is Callable else p


static func _material(pal: Dictionary, op: Dictionary, _raiz: Node) -> ShaderMaterial:
	var m := Malhas._mat("fio", pal, op)
	m.set_shader_parameter("cor_fio", op.get("cor_fio", _cor_fio(pal)))
	m.set_shader_parameter("larg", float(op.get("larg", 0.16)))
	m.set_shader_parameter("aceso", float(op.get("aceso", 1.0)))
	m.set_shader_parameter("pulso", float(op.get("pulso", 7.0)))
	# por cima dos desenhos do chão, que também são transparentes: o fio passa no ar, na frente deles
	m.render_priority = 1
	return m


## Tira de `n` gomos: x de 0 a 1 ao longo, y −1 ou 1 de lado (a curva sai do shader).
static func _tira(n: int) -> Mesh:
	var k := "tira|%d" % n
	if not _cache.has(k):
		var v := PackedVector3Array()
		for i in n + 1:
			v.append(Vector3(float(i) / n, -1, 0))
			v.append(Vector3(float(i) / n, 1, 0))
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)
		_cache[k] = m
	return _cache[k]


## Disco de raio 1 com gomos bastantes para se moldar ao relevo.
static func _disco() -> Mesh:
	if not _cache.has("disco"):
		var voltas := 56
		var aneis := 14
		var v := PackedVector3Array([Vector3.ZERO])
		var ix := PackedInt32Array()
		for j in range(1, aneis + 1):
			for i in voltas:
				var a := TAU * i / voltas
				v.append(Vector3(cos(a), 0, sin(a)) * (float(j) / aneis))
		for i in voltas:
			ix.append_array([0, 1 + i, 1 + (i + 1) % voltas])
		for j in aneis - 1:
			for i in voltas:
				var p := 1 + j * voltas + i
				var q := 1 + j * voltas + (i + 1) % voltas
				ix.append_array([p, p + voltas, q, q, p + voltas, q + voltas])
		var ar := []
		ar.resize(Mesh.ARRAY_MAX)
		ar[Mesh.ARRAY_VERTEX] = v
		ar[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
		_cache["disco"] = m
	return _cache["disco"]


class Fios extends Node3D:
	var lista: Array
	var mm: MultiMesh
	var m: ShaderMaterial
	var tiro := 0.12
	var queima := 0.4
	var acaba := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		m.set_shader_parameter("t", _t)
		if _t > acaba + queima + 0.05:
			queue_free()
			return
		_pintar(false)

	## Todos pegam fogo agora (ou daqui a `em` s).
	func queimar(em: float = 0.0) -> void:
		acaba = _t + em
		for f in lista:
			f["_fim"] = minf(f["_fim"], acaba)
		_pintar(true)

	func acende(a: float, em: float = 0.2) -> void:
		create_tween().tween_property(m, "shader_parameter/aceso", a, em)

	func _pintar(tudo: bool) -> void:
		for i in lista.size():
			var f: Dictionary = lista[i]
			var vivo: bool = f["de"] is Callable or f["ate"] is Callable
			if tudo or (vivo and _t < f["_fim"]):
				var a: Vector3 = f["de"].call() if f["de"] is Callable else f["de"]
				var b: Vector3 = f["ate"].call() if f["ate"] is Callable else f["ate"]
				var c = f.get("barriga", 0.0)
				if c is Callable:
					c = c.call()
				mm.set_instance_transform(i, Transform3D(b - a, c if c is Vector3 else Vector3(0, -float(c), 0), Vector3(0, 0, 1), a))
			if tudo:
				mm.set_instance_custom_data(i, Color(float(f.get("atraso", 0.0)), f["_fim"], float(f.get("larg", 1.0)), f["_sem"]))


class Corda extends MeshInstance3D:
	var mao: Callable
	var m: ShaderMaterial
	var comp := 11.0
	var sai := 0.5
	var peso := 16.0
	var terreno: Node
	var p := PackedVector3Array()
	var _antes := PackedVector3Array()
	var _t := 0.0
	var _resto := 0.0
	# golpe
	var _golpe := -1.0
	var pe := 0.0
	var _de := Vector3.ZERO
	var _rumo := Vector3.FORWARD
	var _alcance := 10.0
	var _vel := 30.0
	var _fica := 0.3
	var _deita := 0.8
	var _acaba := 1e9

	func comeca() -> void:
		p.resize(NOS)
		p.fill(mao.call())
		_antes = p.duplicate()

	## Estala: a dobra corre pelo chão de `de` até `de + rumo · alcance` a `vel` m/s, e o fio fica esticado `fica` s.
	## `deita`: quanto a volta da dobra cai para o lado (senão, vista de frente, ela vira um risco).
	func bater(de: Vector3, rumo: Vector3, alcance: float, vel: float, fica: float = 0.3, deita: float = 0.8) -> void:
		_deita = deita
		_golpe = 0.0
		_de = de
		_rumo = rumo
		_alcance = alcance
		_vel = vel
		_fica = fica
		_t = maxf(_t, sai)

	## Pega fogo daqui a `em` s, da ponta para a mão, e some.
	func queimar(em: float = 0.0, dura: float = 0.45) -> void:
		_acaba = _t + em + dura
		m.set_shader_parameter("corda_queima", _t + em)
		m.set_shader_parameter("queima", dura)

	func acende(a: float, em: float = 0.2) -> void:
		create_tween().tween_property(m, "shader_parameter/aceso", a, em)

	## A ponta do fio, no mundo.
	func fim() -> Vector3:
		return p[NOS - 1]

	func _process(delta: float) -> void:
		_t += delta
		if _t > _acaba or not mao.is_valid():
			queue_free()
			return
		var h: Vector3 = mao.call()
		var antes_do_golpe := _golpe
		if _golpe >= 0.0:
			_golpe += delta
			if _golpe > _alcance / _vel + _fica:
				_golpe = -1.0
				_antes = p.duplicate()
		if _golpe >= 0.0:
			_estala(h, 1.0 if antes_do_golpe > 0.07 else clampf(_golpe / 0.08, 0.35, 1.0))
		else:
			_resto = minf(_resto + delta, 0.1)
			while _resto >= 1.0 / 60.0:
				_resto -= 1.0 / 60.0
				_pende(h, 1.0 / 60.0)
			p[0] = h
		var l := comp * clampf(_t / sai, 0.02, 1.0)
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("comprido", l)
		m.set_shader_parameter("nos", p)

	func _chao(q: Vector3) -> float:
		return Malhas._no_chao(terreno, Vector3(q.x, pe, q.z)).y

	func _pende(h: Vector3, dt: float) -> void:
		var gomo := comp * clampf(_t / sai, 0.02, 1.0) / (NOS - 1)
		for i in range(1, NOS):
			var v := (p[i] - _antes[i]) * 0.985
			_antes[i] = p[i]
			p[i] += v.limit_length(1.6) + Vector3(0, -peso * dt * dt, 0)
		for k in 9:
			p[0] = h
			for i in NOS - 1:
				var d := p[i + 1] - p[i]
				var c := d.length()
				if c <= gomo:  # fio não empurra: só puxa quando estica
					continue
				var e := d * ((c - gomo) / c)
				if i == 0:
					p[1] -= e
				else:
					p[i] += e * 0.5
					p[i + 1] -= e * 0.5
		for i in range(1, NOS - 1):  # um pouco de rigidez: dobra em curva, não em quina
			p[i] = p[i].lerp((p[i - 1] + p[i + 1]) * 0.5, 0.35)
		for i in range(1, NOS):
			var y := _chao(p[i]) + 0.14
			if p[i].y < y:
				p[i].y = y
				_antes[i] = _antes[i].lerp(p[i], 0.3)

	## Ponto a `s` m da mão com o fio esticado: desce até o começo do golpe e segue rente ao chão.
	func _deitado(h: Vector3, s: float, desce: float) -> Vector3:
		var volta := minf(3.2, desce * 0.45)  # a quina vira um arco deste tamanho de cada lado
		if s > desce - volta and s < desce + volta:
			var k := (s - desce + volta) / (2.0 * volta)
			var a := _de + (h - _de) * (volta / desce)
			var b := _de + _rumo * volta
			var q := a.lerp(_de, k).lerp(_de.lerp(b, k), k)
			q.y = maxf(q.y, _chao(q) + 0.16)
			return q
		if s < desce:
			return h.lerp(_de, s / desce)
		var q := _de + _rumo * (s - desce)
		q.y = _chao(q) + 0.16
		return q

	func _estala(h: Vector3, quanto: float) -> void:
		var desce := h.distance_to(_de)
		var total := desce + _alcance
		comp = lerpf(comp, total, 0.5)
		var foi := minf(total, desce + _golpe * _vel)
		var falta := 1.0 - (foi - desce) / _alcance
		var r := lerpf(0.5, 1.7, falta)
		var f := _deitado(h, foi, desce)
		var cima := (Vector3.UP + _rumo.cross(Vector3.UP) * _deita).normalized()
		for i in NOS:
			var s := total * i / (NOS - 1)
			var q: Vector3
			if s <= foi:
				q = _deitado(h, s, desce)
				# depois do estalo, uma onda volta pelo fio
				var tempo := _golpe - _alcance / _vel
				if tempo > 0.0 and s > desce:
					q.y += 0.55 * exp(-tempo * 7.0) * maxf(0.0, sin((s - desce) * 1.3 + tempo * 30.0)) * (1.0 - (s - desce) / _alcance * 0.5)
			else:
				# a dobra: meia volta de raio r e o resto do fio voltando por cima
				var a := (s - foi) / r
				if a < PI:
					q = f + _rumo * sin(a) * r + cima * (1.0 - cos(a)) * r
				else:
					var volta := s - foi - PI * r
					q = f - _rumo * volta + cima * (2.0 * r + minf(volta, 6.0) * 0.32 + 0.3 * sin(volta * 1.4 - _golpe * 20.0))
			p[i] = p[i].lerp(q, quanto)
		p[0] = h
