## Cortes, estocadas, ondas e luz das armas no estilo novo (irmão do vfx_malhas.gd, que tem as pedras e os estouros).
## SÓ VISUAL: roda em cada máquina, não mexe em vida nem em dano. Todas começam por `raiz` (o main ou um nó dentro dele),
## recebem a paleta (Elementos.paleta) e `op`; cada uma é um nó só, anda pelo relógio `t` do shader e se apaga no fim.
##
##   do_golpe(raiz, base, golpe, comprimento, alcance, pal, op)  meia-lua no caminho que a arma faz naquele golpe
##   arco(raiz, onde, raio, de, ate, pal, op)     meia-lua num plano qualquer (habilidades)
##   estocada(raiz, de, ate, largura, pal, op)    agulha de luz que fura para a frente
##   aro(raiz, onde, de_raio, ate_raio, pal, op)  anel que abre num plano qualquer (onda de choque, roda, badalada)
##   voa(raiz, de, rumo, alcance, tempo, raio, pal, op)   meia-lua que voa rente ao chão
##   vaga(raiz, de, rumo, alcance, tempo, largura, altura, pal, op)  onda de água ou lodo que rola e desaba
##   mare(raiz, pos, de_raio, ate_raio, tempo, altura, pal, op)  a mesma onda em roda, para todos os lados
##   roda(raiz, de, rumo, alcance, tempo, raio, pal, op)  roda dentada que corre em pé pelo chão
##   raios(raiz, [[de, ate], ...], pal, op)       riscos quebrados entre dois pontos (raio), ou fios ("calmo")
##   linhas(raiz, onde, [[pontos], ...], pal, op) fios de luz ou corda por caminhos quaisquer (helice, espiral dão os pontos)
##   circulo(raiz, pos, raio, desenho, pal, op)   círculo riscado no chão, com o desenho da habilidade em volta
##   sino(pai, pos, altura, pal, op)              sino de luz (casco com a beira acesa)
##   gotas(raiz, pos, raio, altura, pal, op)      chuva fina dentro de um círculo
##   estrela(pai, pos, tam, pal, op)              clarão de quatro pontas (na ponta da arma ou no acerto)
##   junta(pai, pos, raio, dura, pal, op)         luz que se junta num ponto antes do golpe
##   acesa(no, pal, op) -> Luz                    a arma (ou o corpo) acesa por cima; `.forca(x)`, `.apagar()`
##   contorno(no, cor, dura, forca)               0,15 s de luz em volta de quem foi acertado
##
## op das meias-luas, estocadas e aros: "pontas" (chama; lasca, agulha, onda: o recorte da beira de dentro), "dentes",
##   "fundo" (0–1 quanto o recorte entra), "grosso" (0–1), "lambe" (beira de fora em línguas), "treme" (raio), "dupla"
##   (segunda linha), "segura" e "some" (s), "cresce" e "cai" (m), "riscos", "corpo", "brilho", "atraso".
extends RefCounted

const M = preload("res://scripts/vfx_malhas.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const Coreografia = preload("res://scripts/coreografia.gd")
const Movimentos = preload("res://scripts/movimentos.gd")
const ACESA = preload("res://scripts/vfx/acesa.gdshader")

## Peito do jogador (m): de onde a meia-lua abre.
const CENTRO := Vector3(0.0, 1.12, 0.06)
const CIMA := Vector3.UP
const FATIAS := 34
const LUZ_PADRAO := {"beira": 2.2, "veios": 1.0, "brilho": 1.4, "incha": 0.004}
## Onde começa a parte de dentro da malha, como fração do raio.
const DENTRO := 0.42
## Desenhos do círculo no chão (a ordem é a do circulo.gdshader).
const DESENHOS := ["sino", "onda", "fio", "casco", "sol", "lua", "pauta", "sal", "alvo", "mira"]

static var _caminhos := {}
static var _formas := {}


# ---------------------------------------------------------------- meia-lua no caminho da arma

## `base`: pé do jogador, com +Z para a frente do golpe. `alcance`: até onde o golpe acerta (m). Chame quando a arma
## começa a parte rápida (`Coreografia.janela(golpe)[0]`); `ritmo` em op é a velocidade em que o movimento está tocando.
## op a mais: "raio" (m, no lugar do alcance), "abre" (m entre as duas folhas), "folhas" (1 ou 2), "esquerda" (true: o
## caminho é o da mão esquerda livre), "lado" ("esq": o da arma da mão esquerda).
static func do_golpe(raiz: Node, base: Transform3D, golpe: String, comprimento: float, alcance: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz) or not Movimentos.tem(golpe):
		return null
	var cam: Array = _caminho(golpe, comprimento, bool(op.get("esquerda", false)), String(op.get("lado", "")))
	if cam.size() < 3:
		return null
	var ritmo := maxf(0.2, float(op.get("ritmo", 1.0)))
	var j := Coreografia.janela(golpe)
	var acerto := float(Coreografia.feito(golpe)["acerto"])
	# inteira na hora do acerto: a cauda nasce com a arma e a cabeça chega um pouco antes dela
	var tempo := maxf(0.02, (acerto - float(j[0])) * 0.85) / ritmo
	var amostras: Array = []
	for a in cam:
		var ponta: Vector3 = a[1]
		var raio := (ponta - CENTRO).length()
		var quer := float(op.get("raio", clampf(alcance, raio * 1.12, raio * float(op.get("estica", 1.75)))))
		amostras.append([base * CENTRO, base * (CENTRO + (ponta - CENTRO).normalized() * maxf(raio, quer)), float(a[2]) * tempo])
	amostras = _no_chao(raiz, amostras, base.origin)
	var garras := int(op.get("garras", 1))
	if garras <= 1:
		return _meia_lua(raiz, base.origin, amostras, pal, op)
	# garras: meias-luas finas lado a lado, a do meio maior
	var normal := _normal(amostras)
	var no: Node3D = null
	for i in garras:
		var s := i - (garras - 1) * 0.5
		var minhas: Array = []
		for a in amostras:
			var de_lado := normal * s * float(op.get("vao", 0.34))
			minhas.append([(a[0] as Vector3) + de_lado, (a[0] as Vector3).lerp(a[1], 1.0 - absf(s) * 0.09) + de_lado, a[2]])
		no = _meia_lua(raiz, base.origin, minhas, pal, op)
	return no


## Mão, ponta e hora (0–1 da janela) em FATIAS pontos igualmente espaçados pelo caminho da ponta.
static func _caminho(golpe: String, comprimento: float, esquerda: bool, lado: String = "") -> Array:
	var chave := "%s|%.2f|%s" % [golpe, comprimento, lado]
	if _caminhos.has(chave):
		return _caminhos[chave]
	var j := Coreografia.janela(golpe)
	var fino: Array = []
	var andou := [0.0]
	for i in 121:
		var k := i / 120.0
		var h := lerpf(j[0], j[1], k)
		var a: Array = Coreografia.arma_em(golpe, h, comprimento, lado)
		if esquerda:
			a = [a[0], Coreografia.livre_em(golpe, h)]
		fino.append([a[0], a[1], k])
		if i > 0:
			andou.append(float(andou[-1]) + (a[1] as Vector3).distance_to(fino[i - 1][1]))
	var r: Array = []
	var total := float(andou[-1])
	var n := 0
	for i in FATIAS + 1:
		var quer := total * i / FATIAS
		while n < 119 and float(andou[n + 1]) < quer:
			n += 1
		var k := clampf((quer - float(andou[n])) / maxf(float(andou[n + 1]) - float(andou[n]), 0.0001), 0.0, 1.0)
		var a: Array = fino[n]
		var b: Array = fino[n + 1]
		r.append([(a[0] as Vector3).lerp(b[0], k), (a[1] as Vector3).lerp(b[1], k), lerpf(a[2], b[2], k)])
	_caminhos[chave] = r
	return r


## A beira nunca passa do chão: golpe que desce termina onde encosta, golpe que sobe começa onde sai, e a rasteira
## (que encosta e volta a subir) corre rente a ele.
static func _no_chao(raiz: Node, amostras: Array, pe: Vector3) -> Array:
	var terreno := Efeitos._terreno(raiz) if M._segue(raiz, pe) else null
	var alturas := PackedFloat32Array()
	var de := -1
	var ate := -1
	for i in amostras.size():
		var p: Vector3 = amostras[i][1]
		var h := (float(terreno.altura(p)) if terreno != null else pe.y) + 0.06
		alturas.append(h)
		if p.y >= h:
			de = i if de < 0 else de
			ate = i
	if ate - de < 4:  # o corte inteiro é rente ao chão
		de = 0
		ate = amostras.size() - 1
	var r: Array = []
	for i in range(maxi(0, de - 1), mini(amostras.size(), ate + 2)):
		var a: Array = amostras[i]
		var p: Vector3 = a[1]
		r.append([a[0], Vector3(p.x, maxf(p.y, alturas[i]), p.z), a[2]])
	return r


# ---------------------------------------------------------------- meias-luas, estocadas e aros soltos

## Meia-lua no plano XZ de `onde` (+Z para a frente, +Y para fora do plano), do ângulo `de` ao `ate` (rad; 0 = frente,
## + = para o +X). op: "tempo" (0,04 s até aparecer inteira) e as das meias-luas.
static func arco(raiz: Node, onde: Transform3D, raio: float, de: float, ate: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var tempo := float(op.get("tempo", 0.04))
	var amostras: Array = []
	for i in FATIAS + 1:
		var k := float(i) / FATIAS
		var a := lerpf(de, ate, k)
		amostras.append([onde.origin, onde * (Vector3(sin(a), 0, cos(a)) * raio), k * tempo])
	return _meia_lua(raiz, onde.origin, amostras, pal, op)


## Agulha de luz de `de` a `ate`, com a ponta em `ate`. op: "folhas" (3) e as das meias-luas ("grosso" 1).
static func estocada(raiz: Node, de: Vector3, ate: Vector3, largura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz) or de.distance_to(ate) < 0.05:
		return null
	var eixo := (ate - de).normalized()
	var lado := eixo.cross(Vector3.UP if absf(eixo.y) < 0.9 else Vector3.RIGHT).normalized()
	var cima := lado.cross(eixo)
	var comp := de.distance_to(ate)
	var tempo := float(op.get("tempo", 0.04))
	var n := 14
	var folhas := int(op.get("folhas", 3))
	var g := _Malha.new()
	for f in folhas:
		var a := PI * f / folhas + 0.3
		var d := (lado * cos(a) + cima * sin(a)) * largura
		for i in n + 1:
			var k := float(i) / n
			var p := eixo * comp * k
			g.par(p - d, p + d, -d.normalized() * 0.0, d.normalized() * 0.0, k, k * tempo, k * comp)
		g.fecha(n)
	return _solta(raiz, "Estocada", g.malha(), de, _mat(pal, _com({"modo": 1, "grosso": 1.0, "cresce": 0.0, "pontas": "agulha",
			"dentes": 1.0, "fundo": 0.4, "riscos": Vector2(1.2, 0.2), "corre": 3.0, "segura": 0.05, "some": 0.2}, op)), comp + largura, op)


## Anel no plano XZ de `onde`, que abre de `de_raio` a `ate_raio`. op: "largura" (m; 0,3 do raio final), "dentes" (6)
## e as das meias-luas.
static func aro(raiz: Node, onde: Transform3D, de_raio: float, ate_raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat(pal, _com({"modo": 2, "cresce": ate_raio - de_raio, "dentes": 3.0, "fundo": 0.5, "grosso": 1.0, "segura": 0.05,
			"some": 0.35, "riscos": Vector2(1.4, 1.0)}, op))
	var no := _solta(raiz, "Aro", _anel(de_raio, float(op.get("largura", ate_raio * 0.3)), float(op.get("abaula", 0.0))), onde.origin, m, ate_raio + 0.5, op)
	no.global_basis = onde.basis.orthonormalized()
	return no


## Meia-lua que voa rente ao chão, de `de` na direção `rumo`, por `alcance` m em `tempo` s. op: "tomba" (rad: 0 deitada,
## PI/2 em pé), "altura" (0,9 m), "arco" (rad de cada lado, 1,15), "chao" (true: acende e risca o chão por baixo),
## "solta" (Callable(pos) a cada "passo" m) e as das meias-luas.
static func voa(raiz: Node, de: Vector3, rumo: Vector3, alcance: float, tempo: float, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	rumo = _plano(rumo)
	var no := _corredor(raiz, de, rumo, alcance, tempo, op)
	no.name = "MeiaLuaVoa"
	var arc := float(op.get("arco", 1.15))
	var g := _Malha.new()
	var b := Basis(Vector3.BACK, float(op.get("tomba", 0.0)))
	for i in FATIAS + 1:
		var k := float(i) / FATIAS
		var a := lerpf(-arc, arc, k)
		var d := b * Vector3(sin(a), 0, cos(a))
		# o meio da meia-lua vai na frente
		var tras := Vector3(0, 0, -raio)
		g.par(d * raio * DENTRO * 1.25 + tras + b * Vector3(0, -0.12, 0), d * raio + tras, d, d, k, 0.0, (a + arc) * raio)
	g.fecha(FATIAS)
	var m := _mat(pal, _com({"segura": tempo * 0.8, "some": tempo * 0.35 + 0.12, "cresce": raio * 0.25, "riscos": Vector2(1.6, 0.14),
			"corre": 0.6, "grosso": 0.85}, op))
	var mi := MeshInstance3D.new()
	mi.mesh = g.malha()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -(raio + 2.0), Vector3.ONE * (raio + 2.0) * 2.0)
	no.add_child(mi)
	_anda(no, m, tempo * 1.15 + 0.12, op)
	return no


## Onda que rola para a frente: parede curva de água ou lodo, com a crista tombada. Sobe na saída e desaba no fim.
## op: "arco" (rad de cada lado, 1,0), "espuma" (1; 0 = lodo liso), "some" (s desabando, 0,32), "corpo", "brilho",
## "atraso", "solta" e "passo" (como em `voa`).
static func vaga(raiz: Node, de: Vector3, rumo: Vector3, alcance: float, tempo: float, largura: float, altura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	rumo = _plano(rumo)
	var arc := float(op.get("arco", 1.0))
	var some := float(op.get("some", 0.32))
	var no := _corredor(raiz, de, rumo, alcance, tempo, _com({"altura": 0.02, "freia": 0.4}, op))
	no.name = "Vaga"
	var m := M._mat("vaga", pal, op)
	m.set_shader_parameter("metros", largura * 2.0 * arc / sin(minf(arc, PI * 0.5)))
	m.set_shader_parameter("largura", largura)
	m.set_shader_parameter("altura", altura)
	m.set_shader_parameter("tempo", tempo)
	m.set_shader_parameter("some", some)
	m.set_shader_parameter("espuma", float(op.get("espuma", 1.0)))
	m.set_shader_parameter("corpo", float(op.get("corpo", 1.0)))
	m.set_shader_parameter("semente", randf())
	var mi := MeshInstance3D.new()
	mi.mesh = _parede(arc)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var r := largura * 1.4 + altura * 2.0
	mi.custom_aabb = AABB(Vector3.ONE * -r, Vector3.ONE * r * 2.0)
	mi.sorting_offset = 0.4
	no.add_child(mi)
	_anda(no, m, tempo + some + 0.05, op)
	return no


## A onda da `vaga` em roda: uma parede só, de água ou lodo, que abre de `de_raio` a `ate_raio`. op: as da `vaga`.
static func mare(raiz: Node, pos: Vector3, de_raio: float, ate_raio: float, tempo: float, altura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var some := float(op.get("some", 0.4))
	var m := M._mat("vaga", pal, op)
	m.set_shader_parameter("metros", maxf(de_raio, ate_raio) * 5.0)
	m.set_shader_parameter("altura", altura)
	m.set_shader_parameter("tempo", tempo)
	m.set_shader_parameter("some", some)
	m.set_shader_parameter("espuma", float(op.get("espuma", 1.0)))
	m.set_shader_parameter("corpo", float(op.get("corpo", 1.0)))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("roda", Vector2(de_raio, ate_raio))
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	var mi := M._peca(raiz, "Mare", _parede(0.0), m, pos, 0.0)
	var r := maxf(de_raio, ate_raio) + altura * 2.0
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0 + altura, r * 2.0))
	mi.sorting_offset = 0.4
	M._relogio(mi, m, tempo + some + 0.05, op)
	return mi


## Malha da onda: o corte dela (pé de trás, costa, crista, lábio, barriga, pé da frente) corrido num arco de largura 1,
## ou numa volta inteira de raio 1 (`arc` 0).
static func _parede(arc: float) -> Mesh:
	var chave := "onda|%.2f" % arc
	if _formas.has(chave):
		return _formas[chave]
	# [v, altura, avanço]
	var corte := [[0.0, 0.0, -1.5], [0.17, 0.2, -0.95], [0.34, 0.62, -0.42], [0.46, 0.93, -0.05], [0.55, 1.0, 0.2], [0.64, 0.86, 0.46], [0.72, 0.6, 0.42],
			[0.85, 0.25, 0.22], [1.0, 0.0, 0.2]]
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var n := 26 if arc > 0.0 else 96
	for i in n + 1:
		var k := float(i) / n
		var a := lerpf(-arc, arc, k) if arc > 0.0 else k * TAU + PI
		var pe := Vector3(sin(a), 0, cos(a))
		if arc > 0.0:
			pe = Vector3(pe.x, 0, (pe.z - 1.0) * 0.85) / sin(minf(arc, PI * 0.5))
		for c in corte:
			v.append(pe)
			uv.append(Vector2(k, c[0]))
			uv2.append(Vector2(c[1], c[2]))
	var q := corte.size()
	for i in n:
		for c in q - 1:
			var a := i * q + c
			ix.append_array([a, a + 1, a + q, a + 1, a + q + 1, a + q])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_formas[chave] = m
	return m


## Roda dentada em pé que corre pelo chão. op: "voltas" (por segundo, 3,5), "folhas" (2 rodas lado a lado) e as do aro.
static func roda(raiz: Node, de: Vector3, rumo: Vector3, alcance: float, tempo: float, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	rumo = _plano(rumo)
	var no := _corredor(raiz, de, rumo, alcance, tempo, _com({"altura": raio * 0.92}, op))
	no.name = "Roda"
	var m := _mat(pal, _com({"modo": 2, "pontas": "lasca", "dentes": 2.0, "fundo": 0.75, "lambe": 0.8, "grosso": 1.0, "segura": tempo * 0.9, "some": 0.25,
			"cresce": 0.12, "riscos": Vector2(1.4, 1.0), "corre": 2.0}, op))
	var gira := Node3D.new()
	gira.basis = Basis(Vector3.BACK, PI * 0.5)  # o plano do anel fica em pé, na direção do rumo
	no.add_child(gira)
	var folhas := int(op.get("folhas", 2))
	for f in folhas:
		var mi := MeshInstance3D.new()
		mi.mesh = _anel(raio, raio * 0.62, 0.16 * (1.0 if f == 0 else -1.0))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = 0.05 * (1.0 if f == 0 else -1.0)
		gira.add_child(mi)
	var voltas := float(op.get("voltas", 3.5)) * (tempo + 0.3)
	var tw := gira.create_tween()
	tw.tween_method(func(a: float) -> void: gira.basis = Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, a), 0.0, -voltas * TAU, tempo + 0.3)
	_anda(no, m, tempo + 0.3, op)
	return no


## Raios (ou fios) entre pares de pontos, todos num nó só. op: "largo" (0,09 m de meia largura), "torto" (0,2 do
## comprimento), "dura" (0,24), "calmo" (0 raio, 1 fio), "galhos" (0: riscos menores que saem de cada um), "corre"
## (0–1: fração da duração em que o risco sai do começo e chega ao fim), "intervalo" (s entre um e outro).
static func raios(raiz: Node, lista: Array, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz) or lista.is_empty():
		return null
	var todos: Array = []  # [de, vetor, largura, torto, atraso]
	var largo := float(op.get("largo", 0.09))
	var torto := float(op.get("torto", 0.2))
	var intervalo := float(op.get("intervalo", 0.0))
	var galhos := C.n(int(op.get("galhos", 0))) if int(op.get("galhos", 0)) > 0 else 0
	for i in lista.size():
		var de: Vector3 = lista[i][0]
		var v: Vector3 = (lista[i][1] as Vector3) - de
		if v.length() < 0.05:
			continue
		todos.append([de, v, largo, v.length() * torto, i * intervalo])
		for j in galhos:
			var k := randf_range(0.2, 0.75)
			var d := (v.normalized() + Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)) * 0.9).normalized()
			todos.append([de + v * k, d * v.length() * randf_range(0.18, 0.38), largo * 0.5, v.length() * torto * 0.35, i * intervalo + 0.02])
	if todos.is_empty():
		return null
	var dura := float(op.get("dura", 0.24))
	var m := M._mat("relampago", pal, op)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("calmo", float(op.get("calmo", 0.0)))
	m.set_shader_parameter("corre", float(op.get("corre", 0.0)))
	var o: Vector3 = todos[0][0]
	var no := Node3D.new()
	no.name = "Raios"
	raiz.add_child(no)
	no.global_transform = Transform3D(Basis.IDENTITY, o)
	var mm := M._multi(_fita_reta(), todos.size())
	var caixa := AABB(Vector3.ZERO, Vector3.ZERO)
	for i in todos.size():
		var de: Vector3 = (todos[i][0] as Vector3) - o
		var v: Vector3 = todos[i][1]
		var a := v.cross(Vector3.UP if absf(v.normalized().y) < 0.9 else Vector3.RIGHT).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(a, v.cross(a).normalized(), v), de))
		mm.set_instance_custom_data(i, Color(todos[i][4], randf(), todos[i][2], todos[i][3]))
		caixa = caixa.expand(de).expand(de + v)
	M._no_multi(no, mm, m, caixa.grow(1.0))
	M._relogio(no, m, dura + maxf(0.0, (lista.size() - 1) * intervalo) + 0.05, op)
	return no


## Fita de 28 gomos: UV.x do começo ao fim, UV.y de um lado ao outro (o relampago.gdshader faz a forma).
static func _fita_reta() -> Mesh:
	if not _formas.has("fita"):
		var g := _Malha.new()
		for i in 29:
			var k := i / 28.0
			g.par(Vector3(0, 0, k), Vector3(0.01, 0, k), Vector3.UP, Vector3.UP, k, 0.0, 0.0)
		g.fecha(28)
		_formas["fita"] = g.malha()
	return _formas["fita"]


## Linhas por caminhos quaisquer, todas num nó só e viradas para a câmera. `onde`: origem dos pontos (Transform3D ou
## Vector3). `lista`: um Array de Vector3 por linha. op: "largo" (0,05 m de meia largura), "risca" (0,3 s do começo ao
## fim), "segura" (0,4), "some" (0,35), "rabo" (0; > 0: só um trecho corre por ela), "corda" (1: corda fosca), "afina"
## (0,16), "ondula" (m), "gira" (voltas/s em volta do nó), "fecha" (m para o meio), "sobe" (m), "intervalo" (s entre uma e
## outra), "segue" (true: riscada no chão, sobe e desce com o relevo). Para andar com alguém, `raiz` é ele.
static func linhas(raiz: Node, onde, lista: Array, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz) or lista.is_empty():
		return null
	var g := _Malha.new()
	var caixa := AABB()
	var intervalo := float(op.get("intervalo", 0.0))
	for j in lista.size():
		var p: Array = lista[j]
		var n := p.size() - 1
		if n < 1:
			continue
		var total := 0.0
		for i in n:
			total += (p[i] as Vector3).distance_to(p[i + 1])
		var metros := 0.0
		for i in n + 1:
			var d: Vector3 = ((p[mini(i + 1, n)] as Vector3) - (p[maxi(i - 1, 0)] as Vector3)).normalized()
			if i > 0:
				metros += (p[i] as Vector3).distance_to(p[i - 1])
			g.linha(p[i], d, metros / maxf(total, 0.001), metros, intervalo * j)
			caixa = caixa.expand(p[i])
		g.fecha(n)
	var m := M._mat("linha", pal, op)
	for k in ["largo", "rabo", "corda", "fita", "afina", "ondula", "gira", "fecha", "sobe", "corpo", "risca", "segura", "some"]:
		if op.has(k):
			m.set_shader_parameter("voltas" if k == "gira" else k, float(op[k]))
	if op.get("segue", false) and onde is Vector3 and M._segue(raiz, onde):
		m.set_shader_parameter("segue", 1.0)
	m.set_shader_parameter("semente", randf())
	var mi := MeshInstance3D.new()
	mi.name = "Linhas"
	mi.mesh = g.malha()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = caixa.grow(1.0 + float(op.get("sobe", 0.0)) + maxf(0.0, -float(op.get("fecha", 0.0))) + caixa.size.length() * 0.2 * signf(float(op.get("gira", 0.0))))
	mi.sorting_offset = float(op.get("ordem", 0.6))
	raiz.add_child(mi)
	if onde is Transform3D:
		mi.global_transform = onde
	else:
		mi.global_transform = Transform3D(Basis.IDENTITY, onde)
	M._relogio(mi, m, float(op.get("risca", 0.3)) + float(op.get("segura", 0.4)) + float(op.get("some", 0.35)) + intervalo * (lista.size() - 1) + 0.05, op)
	return mi


## Pontos de uma hélice em pé: sobe `altura` m em `voltas`, com raio de `r0` a `r1`, a partir do ângulo `a0`.
static func helice(r0: float, r1: float, altura: float, voltas: float, a0: float = 0.0, y0: float = 0.05) -> Array:
	var r: Array = []
	# volta larga leva mais pontos: com 16 num raio de 4 m, o fio aparece quebrado em retas
	var n := int(ceilf(absf(voltas) * clampf(14.0 * sqrt(maxf(r0, r1)), 16.0, 40.0))) + 2
	for i in n + 1:
		var k := float(i) / n
		var a := a0 + voltas * TAU * k
		r.append(Vector3(sin(a) * lerpf(r0, r1, k), y0 + altura * k, cos(a) * lerpf(r0, r1, k)))
	return r


## Círculo riscado no chão. `desenho`: um de DESENHOS. op: "partes" (8), "traco" (0,045 m), "abre" (0,28 s), "segura"
## (0,6), "some" (0,45), "gira" (0,05 voltas/s), "pulsa" (batidas/s), "enche" (0,16). Para andar com alguém, `raiz` é ele.
static func circulo(raiz: Node, pos: Vector3, raio: float, desenho: String, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := M._mat("circulo", pal, op)
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("desenho", maxi(0, DESENHOS.find(desenho)))
	for k in ["partes", "traco", "abre", "segura", "some", "gira", "pulsa", "enche"]:
		if op.has(k):
			m.set_shader_parameter("voltas" if k == "gira" else k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	var mi := M._peca(raiz, "Circulo", M._grade(Vector2(raio, raio)), m, pos, 0.0)
	var r := maxf(raio * 1.2, raio + 0.3)
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0, r * 2.0))
	mi.sorting_offset = -1.5
	mi.set_meta("relogio", M._relogio(mi, m, float(op.get("abre", 0.28)) + float(op.get("segura", 0.6)) + float(op.get("some", 0.45)), op))
	return mi


## O círculo já riscado passa a durar `dura` s a partir de agora, sem se riscar outra vez. false: ele já está sumindo.
static func prolonga(no: Node3D, dura: float) -> bool:
	var m: ShaderMaterial = (no as MeshInstance3D).material_override
	var t := float(m.get_shader_parameter("t"))
	var abre := float(m.get_shader_parameter("abre"))
	if t > abre + float(m.get_shader_parameter("segura")):
		return false
	m.set_shader_parameter("segura", maxf(0.0, t + dura - abre - float(m.get_shader_parameter("some"))))
	(no.get_meta("relogio") as Tween).kill()
	var tw := no.create_tween()
	tw.tween_property(m, "shader_parameter/t", t + dura, dura)
	tw.tween_callback(no.queue_free)
	no.set_meta("relogio", tw)
	return true


## Redemoinho no chão que abre da beira para o meio, roda e some no buraco. op: "abre" (0,25 s), "segura" (0,7), "some" (0,4),
## "bracos" (4, par), "voltas" (0,9 por s), "torce" (1,7).
static func redemoinho(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := M._mat("redemoinho", pal, op)
	m.set_shader_parameter("raio", raio)
	for k in ["abre", "segura", "some", "bracos", "voltas", "torce", "corpo"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	var mi := M._peca(raiz, "Redemoinho", M._grade(Vector2(raio, raio)), m, pos, 0.0)
	var r := raio * 1.2
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0, r * 2.0))
	mi.sorting_offset = -1.4
	M._relogio(mi, m, float(op.get("abre", 0.25)) + float(op.get("segura", 0.7)) + float(op.get("some", 0.4)), op)
	return mi


## Sino de luz, com a boca em `pos` (local de `pai`). op: "nasce" (0,18), "segura" (0,8), "some" (0,5), "corpo" (0,55),
## "balanca" (rad para cada lado, 0) e "toques" (quantas batidas: a cada uma ele acende e volta).
static func sino(pai: Node, pos: Vector3, altura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(pai):
		return null
	var m := M._mat("espectro", pal, op)
	for k in ["nasce", "segura", "some", "corpo"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	var no := Node3D.new()
	no.name = "SinoDeLuz"
	pai.add_child(no)
	no.position = pos + Vector3(0, altura * 1.12, 0)  # balança pela coroa
	var mi := MeshInstance3D.new()
	mi.mesh = _malha_sino()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * altura
	mi.position.y = -altura * 1.12
	mi.sorting_offset = 0.8
	no.add_child(mi)
	var dura := float(op.get("nasce", 0.18)) + float(op.get("segura", 0.8)) + float(op.get("some", 0.5))
	var toques := int(op.get("toques", 0))
	if toques > 0:
		var lado := float(op.get("balanca", 0.3))
		var nasce := float(op.get("nasce", 0.18))
		var passo := (dura - nasce - float(op.get("some", 0.5)) * 0.5) / toques
		var bate := func(t: float) -> void:
			var k := maxf(0.0, t - nasce) / passo
			no.rotation.z = lado * cos(k * PI) * minf(1.0, t / nasce)
			m.set_shader_parameter("bate", exp(-fposmod(k, 1.0) * passo / 0.16) if t >= nasce and k < toques else 0.0)
		var tw := no.create_tween()
		if op.has("atraso"):
			tw.tween_interval(float(op["atraso"]))
		tw.tween_method(bate, 0.0, dura, dura)
	M._relogio(no, m, dura + 0.05, op)
	return no


## Escudo de luz: meio sino em pé, com o pé em `onde` (local de `pai`) e a frente para +Z. op: as do `sino`, mais
## "sobe" (s saindo do chão, 0,16). Quem chama pode mexer no nó (girar, tombar) e na batida (parâmetro "bate").
static func escudo(pai: Node, onde: Transform3D, altura: float, pal: Dictionary, op: Dictionary = {}) -> MeshInstance3D:
	if not C.ok(pai):
		return null
	var m: ShaderMaterial = op["material"] if op.has("material") else material_escudo(pal, op)
	var mi := MeshInstance3D.new()
	mi.name = "EscudoDeLuz"
	mi.mesh = _malha_sino(true)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.sorting_offset = 0.6
	pai.add_child(mi)
	mi.transform = onde.scaled_local(Vector3(1.0, 0.02, 1.0) * altura)
	var tw := mi.create_tween()
	if op.has("atraso"):
		mi.visible = false
		tw.tween_interval(float(op["atraso"]))
		tw.tween_callback(mi.show)
	tw.tween_property(mi, "scale", Vector3.ONE * altura, float(op.get("sobe", 0.16))).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return mi


## Material do escudo de luz, para vários em roda usarem o mesmo (e baterem juntos).
static func material_escudo(pal: Dictionary, op: Dictionary = {}) -> ShaderMaterial:
	var m := M._mat("espectro", pal, op)
	for k in ["nasce", "segura", "some", "corpo"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	return m


## Casco do sino, altura 1, boca em y = 0: perfil torneado, com a coroa no alto e o badalo por dentro. `meio`: só a
## metade da frente (+Z), sem badalo.
static func _malha_sino(meio: bool = false) -> Mesh:
	var chave := "meio_sino" if meio else "sino"
	if _formas.has(chave):
		return _formas[chave]
	var perfil := [Vector2(0.56, 0.0), Vector2(0.5, 0.05), Vector2(0.43, 0.15), Vector2(0.375, 0.3), Vector2(0.345, 0.5), Vector2(0.325, 0.68),
			Vector2(0.28, 0.82), Vector2(0.19, 0.92), Vector2(0.08, 0.96), Vector2(0.075, 1.05), Vector2(0.12, 1.1), Vector2(0.06, 1.16)]
	var badalo := [Vector2(0.005, -0.12), Vector2(0.085, -0.07), Vector2(0.1, 0.0), Vector2(0.07, 0.07), Vector2(0.025, 0.12), Vector2(0.02, 0.6)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for p: Array in ([perfil] if meio else [perfil, badalo]):
		var n := 12 if p == badalo else (18 if meio else 32)
		for j in p.size():
			for i in n + 1:
				var a := (PI if meio else TAU) * i / n
				st.set_uv(Vector2(float(i) / n, clampf(p[j].y, 0.0, 1.0)))
				st.add_vertex(Vector3(cos(a) * p[j].x, p[j].y, sin(a) * p[j].x))
		for j in p.size() - 1:
			for i in n:
				var a := base + j * (n + 1) + i
				for x in [a, a + n + 1, a + 1, a + 1, a + n + 1, a + n + 2]:
					st.add_index(x)
		base += p.size() * (n + 1)
	st.generate_normals()
	_formas[chave] = st.commit()
	return _formas[chave]


## Chuva fina: riscos que caem inclinados dentro de `raio`, por "dura" s. op: "qtd" (40), "queda" (0,35 s cada um),
## "comprida" (0,9 m), "largo" (0,025 m), "sobe" (true: sobem do chão em vez de cair).
static func gotas(raiz: Node, pos: Vector3, raio: float, altura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var qtd := C.n(int(op.get("qtd", 40)))
	var dura := float(op.get("dura", 1.0))
	var queda := float(op.get("queda", 0.35))
	var comp := float(op.get("comprida", 0.9))
	var repete := float(op.get("repete", 0.0))
	var tomba := Vector3(0.12, -1.0, 0.05).normalized() * (-1.0 if bool(op.get("sobe", false)) else 1.0)
	var no := Node3D.new()
	no.name = "Gotas"
	raiz.add_child(no)
	no.global_position = pos
	var m := M._mat("relampago", pal, op)
	m.set_shader_parameter("dura", queda)
	m.set_shader_parameter("calmo", 1.0)
	m.set_shader_parameter("corre", 0.0)
	m.set_shader_parameter("anda", altura)
	m.set_shader_parameter("repete", repete)
	m.set_shader_parameter("ate", dura)
	var mm := M._multi(_fita_reta(), qtd)
	for i in qtd:
		var a := randf() * TAU
		var r := raio * sqrt(randf())
		var de := Vector3(sin(a) * r, 0, cos(a) * r) - tomba * (altura if tomba.y < 0.0 else 0.0)
		var v := tomba * comp * randf_range(0.7, 1.2)
		var x := v.cross(Vector3.RIGHT).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(x, v.cross(x).normalized(), v), de))
		mm.set_instance_custom_data(i, Color((dura if repete <= 0.0 else repete) * float(i) / qtd, randf(), float(op.get("largo", 0.025)), 0.0))
	M._no_multi(no, mm, m, AABB(Vector3(-raio, -1.0, -raio), Vector3(raio * 2.0, altura + 2.0, raio * 2.0)).grow(1.0))
	M._relogio(no, m, dura + queda + 0.05, op)
	return no


## Transform de um aro virado de frente para `rumo` (o plano dele fica atravessado no caminho).
static func de_frente(pos: Vector3, rumo: Vector3) -> Transform3D:
	var y := rumo.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), pos)


# ---------------------------------------------------------------- luz na arma e no alvo

## Clarão de quatro pontas em `pos` (local de `pai`, e anda junto com ele). op: "dura" (0,2), "abre" (0,05), "comprida"
## (1), "giro" (rad), "brilho", "atraso", "cheia" (true: estrela pintada, sem luz, para o que dura segundos).
static func estrela(pai: Node, pos: Vector3, tam: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(pai):
		return null
	var dura := float(op.get("dura", 0.2))
	var m := M._mat("estrela", pal, op)
	m.set_shader_parameter("tam", tam)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("abre", float(op.get("abre", minf(0.05, dura * 0.3))))
	m.set_shader_parameter("comprida", float(op.get("comprida", 1.0)))
	m.set_shader_parameter("giro", float(op.get("giro", 0.0)))
	m.set_shader_parameter("cheia", bool(op.get("cheia", false)))
	var mi := MeshInstance3D.new()
	mi.name = "Estrela"
	mi.mesh = M._quadro()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -tam * 1.5, Vector3.ONE * tam * 3.0)
	mi.sorting_offset = 1.0
	pai.add_child(mi)
	mi.position = pos
	M._relogio(mi, m, dura, op)
	return mi


## Riscos de luz que caem para `pos` (local de `pai`) durante `dura` s, com uma bola de luz que cresce no meio.
## op: "qtd" (18), "viagem" (0,28 s cada risco), "largo" (0,05 m), "bola" (true), "brilho", "atraso".
static func junta(pai: Node, pos: Vector3, raio: float, dura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(pai):
		return null
	var qtd := C.n(int(op.get("qtd", 18)))
	var viagem := minf(float(op.get("viagem", 0.28)), dura)
	var m := M._mat("junta", pal, op)
	m.set_shader_parameter("viagem", viagem)
	var mm := M._multi(M._quadro(), qtd)
	for i in qtd:
		var d := Vector3(randf_range(-1, 1), randf_range(-0.75, 1), randf_range(-1, 1)).normalized()
		var l := d.cross(Vector3(0.3, 1.0, 0.2)).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(d, l, d.cross(l)), Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(maxf(0.0, dura - viagem) * pow(float(i) / qtd, 0.8), randf_range(0.5, 1.3), raio * randf_range(0.6, 1.2),
				float(op.get("largo", 0.05)) * randf_range(0.6, 1.3)))
	var no := Node3D.new()
	no.name = "Junta"
	pai.add_child(no)
	no.position = pos
	M._no_multi(no, mm, m, AABB(Vector3.ONE * -raio * 1.3, Vector3.ONE * raio * 2.6))
	if bool(op.get("bola", true)):
		estrela(no, Vector3.ZERO, raio * 0.42, pal, _com(op, {"dura": dura * 1.05, "abre": dura}))
	M._relogio(no, m, dura + 0.05, op)
	return no


## Põe luz por cima das malhas de `no` (material_overlay). Começa apagada: `.forca(x)` acende, `.apagar(s)` tira.
## op: "beira" (2,2), "veios" (1), "brilho" (1,4), "incha" (0,004).
static func acesa(no: Node, pal: Dictionary, op: Dictionary = {}) -> Luz:
	if no == null or not is_instance_valid(no):
		return null
	var m := ShaderMaterial.new()
	m.shader = ACESA
	m.render_priority = 2
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
	m.set_shader_parameter("cor_luz", pal["energia"])
	m.set_shader_parameter("cor_miolo", pal["nucleo"])
	for k in LUZ_PADRAO:
		m.set_shader_parameter(k, float(op.get(k, LUZ_PADRAO[k])))
	m.set_shader_parameter("forca", 0.0)
	var l := Luz.new()
	l.name = "Acesa"
	l.m = m
	l.junto = bool(op.get("junto", false))
	no.add_child(l)
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).mesh == null or mi.is_in_group("sem_realce") or _de_efeito(mi):
			continue
		l.vestir(mi)
	return l


## Peça de efeito pendurada em alguém: a forma dela vem do shader, então luz por cima mostraria a malha crua.
static func _de_efeito(mi: MeshInstance3D) -> bool:
	var m := mi.material_override as ShaderMaterial
	if m == null or m.shader == null:
		return false
	# a pele dos colossos elementais mora na mesma pasta, mas é corpo
	return m.shader.resource_path.begins_with(M.DIR) and not m.shader.resource_path.contains("colosso_corpo")


## Quem foi acertado fica contornado de luz por `dura` s.
static func contorno(no: Node, pal: Dictionary, dura: float = 0.15, forca: float = 1.0) -> void:
	if not C.ok(no) or C.baixa():
		return
	var velha := no.get_node_or_null("Acesa")
	var l: Luz = velha if velha is Luz else acesa(no, pal, {"veios": 0.0, "beira": 1.5, "brilho": 1.7, "incha": 0.012, "junto": true})
	if l != null:
		l.piscar(forca, dura)


class Luz extends Node:
	var m: ShaderMaterial
	## O corpo inteiro acende (o contorno dele é um material só para todas as malhas): a luz entra no fim da fila dele.
	## Senão (a arma, que divide a marca da silhueta com a outra mão) ela entra na frente, com um passe para cada fila.
	var junto := false
	var _malhas: Array = []
	var _filas: Array = []  # onde começa cada fila em que ela entrou
	var _passes := {}  # fila -> o passe desta luz posto na frente dela
	var _tw: Tween

	func vestir(mi: MeshInstance3D) -> void:
		var fila := mi.material_overlay
		if _meu(fila):
			return
		_malhas.append(mi)
		if fila == null:
			mi.material_overlay = m
			return
		if fila not in _filas:
			_filas.append(fila)
		if not junto:
			if not _passes.has(fila):
				_passes[fila] = m.duplicate()
				_passes[fila].next_pass = fila
			mi.material_overlay = _passes[fila]
			return
		while fila.next_pass != null and fila != m:
			fila = fila.next_pass
		if fila != m:
			fila.next_pass = m

	func forca(x: float) -> void:
		m.set_shader_parameter("forca", x)
		for f in _passes:
			_passes[f].set_shader_parameter("forca", x)

	func piscar(x: float, dura: float) -> void:
		if _tw != null and _tw.is_valid():
			_tw.kill()
		forca(x)
		_tw = create_tween()
		_tw.tween_interval(dura * 0.45)
		_tw.tween_method(forca, x, 0.0, dura * 0.55)
		_tw.tween_callback(apagar)

	func apagar(s: float = 0.0) -> void:
		if s > 0.0:
			var tw := create_tween()
			tw.tween_method(forca, float(m.get_shader_parameter("forca")), 0.0, s)
			tw.tween_callback(apagar)
			return
		for mi in _malhas:
			if is_instance_valid(mi):
				(mi as MeshInstance3D).material_overlay = _sem((mi as MeshInstance3D).material_overlay)
		for f in _filas:
			_sem(f)
		_malhas.clear()
		_filas.clear()
		_passes.clear()
		name = "Apagada"
		queue_free()

	## A fila que começa em `f` sem os passes desta luz. Outra luz pode ter entrado antes ou depois dela, em qualquer ponto.
	func _sem(f: Material) -> Material:
		while _meu(f):
			f = f.next_pass
		var g := f
		while g != null and g.next_pass != null:
			if _meu(g.next_pass):
				g.next_pass = g.next_pass.next_pass
			else:
				g = g.next_pass
		return f

	func _meu(f: Material) -> bool:
		return f != null and (f == m or f in _passes.values())


# ---------------------------------------------------------------- ajudantes

static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	return M._com(a, b)


static func _plano(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.FORWARD


## Giro que leva o +Z para `rumo`.
static func virado(rumo: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(rumo.x, rumo.z))


static func _mat(pal: Dictionary, op: Dictionary) -> ShaderMaterial:
	var m := M._mat("corte", pal, op)
	m.set_shader_parameter("pontas", M._tex("vfx_petalas", false))
	m.set_shader_parameter("qual", M.PONTAS.get(String(op.get("pontas", "chama")), M.PONTAS["chama"]))
	m.set_shader_parameter("modo", int(op.get("modo", 0)))
	m.set_shader_parameter("semente", float(op.get("semente", randf())))
	# o corte passa por cima de quem ele acerta; o aro fica atrás dos corpos, que é o que dá a volta
	m.set_shader_parameter("puxa", float(op.get("puxa", 0.0 if int(op.get("modo", 0)) == 2 else 0.9)))
	for k in ["grosso", "dentes", "fundo", "inclina", "lambe", "treme", "segura", "some", "cresce", "cai", "corre", "riscos", "dupla", "corpo"]:
		if op.has(k):
			m.set_shader_parameter(k, op[k])
	return m


static func _meia_lua(raiz: Node, origem: Vector3, amostras: Array, pal: Dictionary, op: Dictionary) -> Node3D:
	if amostras.size() < 3:
		return null
	amostras = _alisa(amostras)
	var n := amostras.size() - 1
	# plano médio do corte: a folha em pé vista de cima viraria um risco, então ela abre em duas
	var normal := _normal(amostras)
	var em_pe := 1.0 - absf(normal.y)
	var folhas := int(op.get("folhas", 2 if em_pe > 0.45 else 1))
	var abre := float(op.get("abre", lerpf(0.1, 0.42, em_pe)))
	var g := _Malha.new()
	var alcance := 0.0
	for f in folhas:
		var s := 1.0 if f == 0 else -1.0
		var metros := 0.0
		for i in n + 1:
			var c: Vector3 = amostras[i][0]
			var p: Vector3 = amostras[i][1]
			var fora := (p - c).normalized()
			if i > 0:
				metros += p.distance_to(amostras[i - 1][1])
			var dentro := c.lerp(p, float(op.get("dentro", DENTRO))) + normal * abre * s
			g.par(dentro - origem, p - origem, fora, fora, float(i) / n, amostras[i][2], metros)
			alcance = maxf(alcance, (p - origem).length())
		g.fecha(n)
	return _solta(raiz, "MeiaLua", g.malha(), origem, _mat(pal, op), alcance + 0.6, op)


## Volta comprida em poucos pontos mostra as retas: a curva ganha pontos no meio até a dobra não aparecer.
static func _alisa(amostras: Array) -> Array:
	var dobra := 0.0
	for i in range(1, amostras.size() - 1):
		var antes: Vector3 = (amostras[i][1] as Vector3) - (amostras[i - 1][1] as Vector3)
		var depois: Vector3 = (amostras[i + 1][1] as Vector3) - (amostras[i][1] as Vector3)
		if antes.length_squared() > 0.0001 and depois.length_squared() > 0.0001:
			dobra = maxf(dobra, antes.angle_to(depois))
	var cada := clampi(ceili(dobra / 0.07), 1, 5)
	if cada == 1:
		return amostras
	var r: Array = []
	var fim := amostras.size() - 1
	for i in fim:
		var a: Array = amostras[maxi(0, i - 1)]
		var b: Array = amostras[i]
		var c: Array = amostras[i + 1]
		var d: Array = amostras[mini(fim, i + 2)]
		for q in cada:
			var k := float(q) / cada
			r.append([(b[0] as Vector3).lerp(c[0], k), (b[1] as Vector3).cubic_interpolate(c[1], a[1], d[1], k), lerpf(b[2], c[2], k)])
	r.append(amostras[fim])
	return r


## Normal do plano médio de um corte.
static func _normal(amostras: Array) -> Vector3:
	var r := Vector3.ZERO
	for i in amostras.size() - 1:
		r += ((amostras[i][1] as Vector3) - (amostras[i][0] as Vector3)).cross((amostras[i + 1][1] as Vector3) - (amostras[i + 1][0] as Vector3))
	return r.normalized() if r.length() > 0.001 else Vector3.UP


static func _solta(raiz: Node, nome: String, malha: Mesh, pos: Vector3, m: ShaderMaterial, raio: float, op: Dictionary) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -raio, Vector3.ONE * raio * 2.0)
	mi.sorting_offset = float(op.get("ordem", 0.4))
	raiz.add_child(mi)
	mi.global_position = pos
	var segura := float(m.get_shader_parameter("segura")) if m.get_shader_parameter("segura") != null else 0.07
	var some := float(m.get_shader_parameter("some")) if m.get_shader_parameter("some") != null else 0.28
	M._relogio(mi, m, segura + some + 0.25, op)
	return mi


## Anel no plano XZ com `raio` por fora e `largura` para dentro; `abaula` levanta a beira de dentro (cone raso).
static func _anel(raio: float, largura: float, abaula: float) -> Mesh:
	var g := _Malha.new()
	var n := 56
	for i in n + 1:
		var k := float(i) / n
		var d := Vector3(sin(k * TAU), 0, cos(k * TAU))
		g.par(d * maxf(0.02, raio - largura) + Vector3(0, abaula, 0), d * raio, d, d, k, 0.0, k * 3.0)
	g.fecha(n)
	return g.malha()


static func _corredor(raiz: Node, de: Vector3, rumo: Vector3, alcance: float, tempo: float, op: Dictionary) -> Corredor:
	var no := Corredor.new()
	no.de = de
	no.rumo = rumo
	no.alcance = alcance
	no.tempo = maxf(0.05, tempo)
	no.altura = float(op.get("altura", 0.9))
	no.terreno = Efeitos._terreno(raiz) if M._segue(raiz, de) else null
	no.solta = op.get("solta", Callable())
	no.passo = float(op.get("passo", 0.9))
	no.espera = float(op.get("atraso", 0.0))
	no.freia = float(op.get("freia", 0.0))
	raiz.add_child(no)
	no.global_transform = Transform3D(virado(rumo), de + Vector3(0, no.altura, 0))
	return no


## Liga o relógio do shader a um nó que anda sozinho.
static func _anda(no: Node3D, m: ShaderMaterial, dura: float, op: Dictionary) -> void:
	M._relogio(no, m, dura, op)


## Anda rente ao chão e avisa a cada passo (para deixar poeira, brasas, pedras...).
class Corredor extends Node3D:
	var de := Vector3.ZERO
	var rumo := Vector3.FORWARD
	var alcance := 5.0
	var tempo := 0.4
	var altura := 0.9
	var freia := 0.0
	var espera := 0.0
	var passo := 0.9
	var solta := Callable()
	var terreno: Node = null
	var _t := 0.0
	var _dado := 0.0

	func chao(p: Vector3) -> float:
		return float(terreno.altura(p)) if terreno != null else de.y

	func _process(delta: float) -> void:
		espera -= delta
		if espera > 0.0:
			return
		_t += delta
		var k := minf(1.0, _t / tempo)
		var u := lerpf(k, 1.0 - pow(1.0 - k, 2.0), freia)
		var p := de + rumo * alcance * u
		p.y = chao(p)
		global_position = p + Vector3(0, altura, 0)
		while solta.is_valid() and _dado <= alcance * u and _dado <= alcance:
			var q := de + rumo * _dado
			q.y = chao(q)
			solta.call(q, _dado / alcance)
			_dado += passo


## Monta fitas de duas beiras (dentro/fora) com os canais que o corte.gdshader lê.
class _Malha extends RefCounted:
	var _v := PackedVector3Array()
	var _n := PackedVector3Array()
	var _uv := PackedVector2Array()
	var _uv2 := PackedVector2Array()
	var _ix := PackedInt32Array()

	func par(dentro: Vector3, fora: Vector3, nd: Vector3, nf: Vector3, u: float, nasce: float, metros: float) -> void:
		_v.append(dentro)
		_v.append(fora)
		_n.append(nd)
		_n.append(nf)
		_uv.append(Vector2(u, 0.0))
		_uv.append(Vector2(u, 1.0))
		_uv2.append(Vector2(nasce, metros))
		_uv2.append(Vector2(nasce, metros))

	## Ponto de uma linha que o shader engrossa: os dois lados no mesmo lugar, a direção no lugar da normal.
	func linha(p: Vector3, dir: Vector3, u: float, metros: float, nasce: float) -> void:
		for s in 2:
			_v.append(p)
			_n.append(dir)
			_uv.append(Vector2(u, s))
			_uv2.append(Vector2(metros, nasce))

	## Fecha a fita com os últimos `n` + 1 pares.
	func fecha(n: int) -> void:
		var i0 := _v.size() - (n + 1) * 2
		for i in n:
			var a := i0 + i * 2
			_ix.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])

	func malha() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v
		a[Mesh.ARRAY_NORMAL] = _n
		a[Mesh.ARRAY_TEX_UV] = _uv
		a[Mesh.ARRAY_TEX_UV2] = _uv2
		a[Mesh.ARRAY_INDEX] = _ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m
