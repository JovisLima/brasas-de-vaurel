## Armadura em peças vestida na pele do personagem criado (corpo animado do Meshy).
## Ideia (dica do usuário): cada vértice da peça copia os pesos da pele que está logo abaixo dela, então a
## peça usa os mesmos ossos do corpo e dobra junto (o joelho dobra a bota, o ombro leva a ombreira) em vez de
## ficar dura presa num osso só. Antes disso a peça é encaixada pelo tamanho da parte do corpo que cobre
## (cabeça, peito, cintura, ombro, mão, pé), medida nos vértices do próprio corpo, e o que ficar para dentro
## da pele é empurrado para fora.
##
## Tudo aqui é no "espaço do corpo": eixos do modelo (+X esquerda, +Y cima, +Z frente), na unidade do arquivo
## (o corpo tem 1,9 de altura). As malhas prontas ficam guardadas por corpo, armadura e peça.
extends RefCounted

## Folga entre a pele e a peça (unidade do arquivo, ~metros).
const FOLGA := 0.012
## Quantos vértices da pele dão os pesos de cada vértice da peça.
const VIZINHOS := 4
const CELULA := 0.035

static var _corpos := {}
static var _pecas := {}


## Dados do corpo: vértices e normais (espaço do corpo), ossos e pesos de cada vértice, osso principal.
## `para_corpo` leva da malha do corpo ao espaço do corpo.
static func dados(mi: MeshInstance3D, para_corpo: Transform3D) -> Dictionary:
	var chave := str(mi.mesh.get_rid().get_id())
	if _corpos.has(chave):
		return _corpos[chave]
	var arr := mi.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var por := bs.size() / maxi(vs.size(), 1)
	var nomes := []
	for i in mi.skin.get_bind_count():
		var nm := String(mi.skin.get_bind_name(i))
		nomes.append(nm.trim_prefix("mixamorig_").trim_prefix("mixamorig:"))
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var dom := PackedStringArray()
	pos.resize(vs.size())
	nor.resize(vs.size())
	dom.resize(vs.size())
	for i in vs.size():
		pos[i] = para_corpo * vs[i]
		nor[i] = (para_corpo.basis * ns[i]).normalized()
		var melhor := 0
		for k in por:
			if ws[i * por + k] > ws[i * por + melhor]:
				melhor = k
		var b := bs[i * por + melhor]
		dom[i] = String(nomes[b]) if b < nomes.size() else ""
	var d := {"pos": pos, "nor": nor, "ossos": bs, "pesos": ws, "por": por, "dom": dom, "grades": {}}
	_corpos[chave] = d
	return d


## Índices dos vértices cujo osso principal está em `ossos` (nomes sem o prefixo mixamorig).
static func regiao(d: Dictionary, ossos: Array) -> PackedInt32Array:
	var r := PackedInt32Array()
	var dom: PackedStringArray = d["dom"]
	for i in dom.size():
		if dom[i] in ossos:
			r.append(i)
	return r


static func _todos(d: Dictionary) -> PackedInt32Array:
	var r := PackedInt32Array()
	r.resize((d["pos"] as PackedVector3Array).size())
	for i in r.size():
		r[i] = i
	return r


static func caixa(d: Dictionary, idx: PackedInt32Array, filtro := Callable()) -> AABB:
	var pos: PackedVector3Array = d["pos"]
	var cx := AABB()
	var primeiro := true
	for i in idx:
		if filtro.is_valid() and not filtro.call(pos[i]):
			continue
		if primeiro:
			cx = AABB(pos[i], Vector3.ZERO)
			primeiro = false
		else:
			cx = cx.expand(pos[i])
	return cx


## Grade de busca dos vértices `idx` (guardada pelo conjunto de ossos).
static func _grade(d: Dictionary, chave: String, idx: PackedInt32Array) -> Dictionary:
	var gs: Dictionary = d["grades"]
	if gs.has(chave):
		return gs[chave]
	var pos: PackedVector3Array = d["pos"]
	var g := {}
	for i in idx:
		var c := Vector3i((pos[i] / CELULA).floor())
		if not g.has(c):
			g[c] = PackedInt32Array()
		g[c].append(i)  # direto: com "as PackedInt32Array" a lista vem copiada e a grade ficava vazia
	gs[chave] = g
	return g


## Os `n` vértices da grade mais perto de `p`: [[distância², índice], ...]. Procura em cascas de células
## cada vez maiores; longe demais (peça fora do corpo), procura em todos.
static func _perto(d: Dictionary, g: Dictionary, p: Vector3, n: int, idx := PackedInt32Array()) -> Array:
	var pos: PackedVector3Array = d["pos"]
	var c := Vector3i((p / CELULA).floor())
	var achados := []
	var achou_em := -1
	for anel in 7:
		for x in range(-anel, anel + 1):
			for y in range(-anel, anel + 1):
				for z in range(-anel, anel + 1):
					if maxi(absi(x), maxi(absi(y), absi(z))) != anel:
						continue  # só a casca nova
					var k := c + Vector3i(x, y, z)
					if g.has(k):
						for i in g[k]:
							achados.append([p.distance_squared_to(pos[i]), i])
		if achou_em < 0 and achados.size() >= n:
			achou_em = anel
		# uma casca a mais depois de achar: o mais perto pode estar na célula vizinha
		if achou_em >= 0 and anel > achou_em:
			break
	if achados.size() < n and not idx.is_empty():
		achados.clear()
		for i in idx:
			achados.append([p.distance_squared_to(pos[i]), i])
	achados.sort_custom(func(a, b): return a[0] < b[0])
	return achados.slice(0, n)


## Monta a peça na pele. `vs`/`ns`: vértices e normais da peça já no espaço do corpo; `pele`: ossos que
## podem dar peso a ela; `espelho`: a peça foi espelhada (vira a ordem dos triângulos).
## Devolve a ArrayMesh com ossos e pesos, na malha do corpo (`de_corpo` leva do espaço do corpo para ela).
## `folga`: distância entre a pele e a peça; `alcance`: até que distância da pele a peça é empurrada para fora.
## `so_tira(j)`: onde a pele mais perto é o vértice j e isso der true, o que estiver dentro da pele não é
## empurrado: os triângulos todos dentro saem (os cabelos do kit "b" trazem uma cabeça de manequim, que não
## pode vir para fora no rosto).
static func vestir(fonte: Mesh, local: Transform3D, d: Dictionary, pele: Array, de_corpo: Transform3D, folga := FOLGA, alcance := 0.06, so_tira := Callable()) -> ArrayMesh:
	var espelho := local.basis.determinant() < 0.0
	var idx := regiao(d, pele)
	if idx.is_empty():
		return null
	var chave := ",".join(pele)
	var g := _grade(d, chave, idx)
	var todos := _grade(d, "*", _todos(d))
	var pos: PackedVector3Array = d["pos"]
	var nor: PackedVector3Array = d["nor"]
	var bs: PackedInt32Array = d["ossos"]
	var ws: PackedFloat32Array = d["pesos"]
	var por: int = d["por"]
	var nb := local.basis.inverse().transposed()
	var am := ArrayMesh.new()
	for s in fonte.get_surface_count():
		var arr := fonte.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] if arr[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT] if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		var novo_v := PackedVector3Array()
		var novo_n := PackedVector3Array()
		var ossos := PackedInt32Array()
		var pesos := PackedFloat32Array()
		novo_v.resize(vs.size())
		novo_n.resize(ns.size())
		ossos.resize(vs.size() * 4)
		pesos.resize(vs.size() * 4)
		var dentro := PackedByteArray()
		dentro.resize(vs.size())
		for i in vs.size():
			var p := local * vs[i]
			# não deixa a peça entrar na pele: empurra para fora pela normal da pele mais perto
			var viz := _perto(d, todos, p, 1)
			if not viz.is_empty():
				var j: int = viz[0][1]
				var fora := (p - pos[j]).dot(nor[j])
				if so_tira.is_valid() and so_tira.call(j):
					if fora < 0.0:
						dentro[i] = 1  # escondido dentro: fica onde está e o triângulo sai
				elif fora < folga and sqrt(float(viz[0][0])) < alcance:
					p += nor[j] * (folga - fora)
			novo_v[i] = de_corpo * p
			if i < ns.size():
				novo_n[i] = (de_corpo.basis * (nb * ns[i])).normalized()
			# pesos: os vizinhos da pele (dos ossos permitidos), mais perto pesa mais
			var soma := {}
			for par in _perto(d, g, p, VIZINHOS, idx):
				var j: int = par[1]
				var w := 1.0 / (float(par[0]) + 0.0001)
				for k in por:
					var peso := ws[j * por + k]
					if peso > 0.0:
						soma[bs[j * por + k]] = float(soma.get(bs[j * por + k], 0.0)) + peso * w
			var lista := soma.keys()
			lista.sort_custom(func(a, b): return soma[a] > soma[b])
			var total := 0.0
			for k in mini(4, lista.size()):
				total += float(soma[lista[k]])
			for k in 4:
				if k < lista.size() and total > 0.0:
					ossos[i * 4 + k] = int(lista[k])
					pesos[i * 4 + k] = float(soma[lista[k]]) / total
				else:
					ossos[i * 4 + k] = 0
					pesos[i * 4 + k] = 0.0
		arr[Mesh.ARRAY_VERTEX] = novo_v
		if ns.size() > 0:
			arr[Mesh.ARRAY_NORMAL] = novo_n
		if tg.size() > 0:
			var nt := PackedFloat32Array()
			nt.resize(tg.size())
			for i in tg.size() / 4:
				var t := (de_corpo.basis * (local.basis * Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2]))).normalized()
				nt[i * 4] = t.x
				nt[i * 4 + 1] = t.y
				nt[i * 4 + 2] = t.z
				nt[i * 4 + 3] = -tg[i * 4 + 3] if espelho else tg[i * 4 + 3]
			arr[Mesh.ARRAY_TANGENT] = nt
		if so_tira.is_valid() and arr[Mesh.ARRAY_INDEX] != null:
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var fica := PackedInt32Array()
			for t in ix.size() / 3:
				if dentro[ix[t * 3]] == 1 and dentro[ix[t * 3 + 1]] == 1 and dentro[ix[t * 3 + 2]] == 1:
					continue
				fica.append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
			if fica.is_empty():
				continue
			arr[Mesh.ARRAY_INDEX] = fica
		if espelho and arr[Mesh.ARRAY_INDEX] != null:
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in ix.size() / 3:
				var a := ix[t * 3 + 1]
				ix[t * 3 + 1] = ix[t * 3 + 2]
				ix[t * 3 + 2] = a
			arr[Mesh.ARRAY_INDEX] = ix
		arr[Mesh.ARRAY_BONES] = ossos
		arr[Mesh.ARRAY_WEIGHTS] = pesos
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


## Malhas prontas: na memória ou assadas em arquivo (mesmo corpo e mesma armadura dão sempre a mesma peça).
const PASTA := "res://assets/modelos/tripo/pele/"


static func malha_do_kit(corpo: String, id: String) -> ArrayMesh:
	var chave := corpo + "|" + id
	if _pecas.has(chave):
		return _pecas[chave]
	var arq := PASTA + "%s__%s.res" % [corpo, id]
	if ResourceLoader.exists(arq):
		_pecas[chave] = load(arq)
		return _pecas[chave]
	return null


static func guardar(chave: String, m: ArrayMesh) -> void:
	_pecas[chave] = m
