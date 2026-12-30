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

const AdornosCabelo = preload("res://scripts/adornos_cabelo.gd")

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
	var d := {"pos": pos, "nor": _normais_para_fora(pos, nor, arr[Mesh.ARRAY_INDEX]), "ossos": bs, "pesos": ws, "por": por, "dom": dom, "tri": arr[Mesh.ARRAY_INDEX], "grades": {}}
	_corpos[chave] = d
	return d


## Lascas de pele dobradas para dentro, que não aparecem, deixam pontos no mesmo lugar dos da pele com a normal ao contrário
## (têmpora e nuca do lado esquerdo do corpo masculino): o cabelo que caía num deles era empurrado para dentro da cabeça e
## rasgava. Eles ficam com a normal da pele ali: a soma das normais do lugar, cada uma pesando a área dos seus triângulos.
static func _normais_para_fora(pos: PackedVector3Array, nor: PackedVector3Array, tri: PackedInt32Array) -> PackedVector3Array:
	var soma := {}
	for t in range(0, tri.size(), 3):
		var area := (pos[tri[t + 1]] - pos[tri[t]]).cross(pos[tri[t + 2]] - pos[tri[t]]).length()
		for i in [tri[t], tri[t + 1], tri[t + 2]]:
			var k := Vector3i((pos[i] * 20000.0).round())
			soma[k] = soma.get(k, Vector3.ZERO) + nor[i] * area
	var certas := nor.duplicate()
	for i in pos.size():
		var n: Vector3 = (soma.get(Vector3i((pos[i] * 20000.0).round()), Vector3.ZERO) as Vector3).normalized()
		if n != Vector3.ZERO and nor[i].dot(n) < 0.5:
			certas[i] = n
	return certas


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


## Pontos espalhados pela pele dos ossos `ossos` (a menos de 1 cm um do outro): nas partes de face grande, só os vértices
## deixavam buracos na medida.
static func pontos_da_pele(d: Dictionary, ossos: Array) -> PackedVector3Array:
	var dom: PackedStringArray = d["dom"]
	var pos: PackedVector3Array = d["pos"]
	var tri: PackedInt32Array = d["tri"]
	var f := PackedVector3Array()
	for t in range(0, tri.size(), 3):
		if dom[tri[t]] in ossos and dom[tri[t + 1]] in ossos and dom[tri[t + 2]] in ossos:
			f.append_array([pos[tri[t]], pos[tri[t + 1]], pos[tri[t + 2]]])
	return pontos_das_faces(f, 0.01)


## Pontos espalhados pelas faces `f` (três pontos cada), a no máximo `passo` um do outro.
static func pontos_das_faces(f: PackedVector3Array, passo: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	for i in range(0, f.size(), 3):
		var u := f[i + 1] - f[i]
		var v := f[i + 2] - f[i]
		var n := maxi(1, ceili(maxf(u.length(), maxf(v.length(), (v - u).length())) / passo))
		for a in n + 1:
			for b in n + 1 - a:
				r.append(f[i] + u * (float(a) / n) + v * (float(b) / n))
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


const FORRO := 0.02  # m


## Monta a peça na pele. `vs`/`ns`: vértices e normais da peça já no espaço do corpo; `pele`: ossos que
## podem dar peso a ela; `espelho`: a peça foi espelhada (vira a ordem dos triângulos).
## Devolve a ArrayMesh com ossos e pesos, na malha do corpo (`de_corpo` leva do espaço do corpo para ela).
## `folga`: distância entre a pele e a peça; `alcance`: até que distância da pele a peça é empurrada para fora.
## `so_tira(j)`: onde a pele mais perto é o vértice j e isso der true, o que estiver dentro da pele não é
## empurrado: os triângulos todos dentro saem (os cabelos do kit "b" trazem uma cabeça de manequim, que não
## pode vir para fora no rosto).
## `molda(p)`: muda a forma da peça antes de ela encostar na pele. `cobre`: os vértices da pele que nenhuma face da peça pode
## deixar para fora, se saírem menos de `furo_max` (_faces_para_fora).
static func vestir(fonte: Mesh, local: Transform3D, d: Dictionary, pele: Array, de_corpo: Transform3D, folga := FOLGA, alcance := 0.06, so_tira := Callable(), molda := Callable(), cobre := PackedInt32Array(), furo_max := FURO_MAX) -> ArrayMesh:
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
			if molda.is_valid():
				p = molda.call(p)
			# não deixa a peça entrar na pele: empurra para fora pela normal da pele mais perto
			var viz := _perto(d, todos, p, 1)
			if not viz.is_empty():
				var j: int = viz[0][1]
				var fora := (p - pos[j]).dot(nor[j])
				if so_tira.is_valid() and so_tira.call(j):
					var longe := sqrt(float(viz[0][0]))
					if not d["dom"][j] in ["Head", "HeadTop_End"]:
						# rente ao pescoço, o forro do cabelo sobra em fiapos: basta uma ponta para o triângulo sair
						if longe < 0.06 and fora < FORRO:
							dentro[i] = 2
					elif fora < -0.3 * longe:
						# escondido dentro: fica onde está e o triângulo sai. Longe da pele e quase de lado (o rabo
						# atrás da nuca) não é dentro
						dentro[i] = 1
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
		if not cobre.is_empty() and arr[Mesh.ARRAY_INDEX] != null:
			novo_v = _faces_para_fora(novo_v, novo_n, arr[Mesh.ARRAY_INDEX], d, cobre, de_corpo, furo_max)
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
				var q := [dentro[ix[t * 3]], dentro[ix[t * 3 + 1]], dentro[ix[t * 3 + 2]]]
				if not 0 in q or 2 in q:
					continue
				fica.append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
			fica = _sem_farpas(vs, fica)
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


const FOLGA_FACE := 0.004  # m
const FURO_MAX := 0.03  # além disso a pele não está furando a face: é outra parte da peça (m)


## Só as pontas de cada face saem da pele em vestir(): nas faces grandes, o meio cortava o corpo (o crânio furava o capuz da
## Capa do Charco). Empurra a face até toda ponta da pele de `cobre` debaixo dela ficar FOLGA_FACE para dentro. O forro fica
## onde está: empurrado junto, saía pelo lado de fora.
static func _faces_para_fora(vs: PackedVector3Array, ns: PackedVector3Array, ix: PackedInt32Array, d: Dictionary, cobre: PackedInt32Array, de_corpo: Transform3D, furo_max: float) -> PackedVector3Array:
	var pos: PackedVector3Array = de_corpo * (d["pos"] as PackedVector3Array)
	var esc := de_corpo.basis.get_scale().x
	var nor: PackedVector3Array = Transform3D(de_corpo.basis.orthonormalized()) * (d["nor"] as PackedVector3Array)
	var lugar := {}  # os vértices se repetem nas emendas da textura: andam juntos, pela posição
	for i in vs.size():
		var k := Vector3i((vs[i] / esc * 20000.0).round())
		if not lugar.has(k):
			lugar[k] = PackedInt32Array()
		lugar[k].append(i)
	var iguais := lugar.values()
	for volta in 3:
		var anda := {}
		for t in ix.size() / 3:
			var a := vs[ix[t * 3]]
			var u := vs[ix[t * 3 + 1]] - a
			var v := vs[ix[t * 3 + 2]] - a
			var w := u.cross(v)
			if w.is_zero_approx():
				continue
			var n := w.normalized() * signf(w.dot(ns[ix[t * 3]] + ns[ix[t * 3 + 1]] + ns[ix[t * 3 + 2]]))  # para onde a face olha
			var fora := 0.0
			for j in cobre:
				var q := pos[j] - a
				var h := q.dot(n)
				if h < fora - FOLGA_FACE * esc or h > furo_max * esc or n.dot(nor[j]) < 0.4:
					continue
				var b := u.cross(q).dot(w)
				var c := q.cross(v).dot(w)
				if b >= 0.0 and c >= 0.0 and b + c <= w.length_squared():
					fora = h + FOLGA_FACE * esc
			if fora > 0.0:
				for k in 3:
					var i := ix[t * 3 + k]
					if fora > (anda.get(i, Vector3.ZERO) as Vector3).length():
						anda[i] = n * fora
		if anda.is_empty():
			break
		for g: PackedInt32Array in iguais:
			var maior := Vector3.ZERO
			for i in g:
				if (anda.get(i, Vector3.ZERO) as Vector3).length() > maior.length():
					maior = anda[i]
			for i in g:
				vs[i] += maior
	return vs


## Tira os pedacinhos soltos (menos de FARPA triângulos) que sobram quando parte da peça sai.
const FARPA := 40


static func _sem_farpas(vs: PackedVector3Array, ix: PackedInt32Array) -> PackedInt32Array:
	# junta os vértices pela posição (eles se repetem nas emendas da textura) e depois os triângulos por eles
	var num := {}
	var pai := []
	var de := PackedInt32Array()
	de.resize(vs.size())
	for i in vs.size():
		var k := Vector3i((vs[i] * 20000.0).round())
		if not num.has(k):
			num[k] = pai.size()
			pai.append(pai.size())
		de[i] = num[k]
	# tiras de um triângulo só de largura: fica quem não toca a beira ou encosta em quem não toca
	var lados := {}
	for t in ix.size() / 3:
		for k in 3:
			var a := de[ix[t * 3 + k]]
			var b := de[ix[t * 3 + (k + 1) % 3]]
			var l := Vector2i(mini(a, b), maxi(a, b))
			lados[l] = int(lados.get(l, 0)) + 1
	var firme := PackedByteArray()
	firme.resize(pai.size())
	for t in ix.size() / 3:
		var beira := false
		for k in 3:
			var a := de[ix[t * 3 + k]]
			var b := de[ix[t * 3 + (k + 1) % 3]]
			beira = beira or int(lados[Vector2i(mini(a, b), maxi(a, b))]) == 1
		if not beira:
			for k in 3:
				firme[de[ix[t * 3 + k]]] = 1
	var sem_tiras := PackedInt32Array()
	for t in ix.size() / 3:
		if firme[de[ix[t * 3]]] + firme[de[ix[t * 3 + 1]]] + firme[de[ix[t * 3 + 2]]] >= 2:
			sem_tiras.append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
	ix = sem_tiras
	var raiz := func(a: int) -> int:
		while pai[a] != a:
			pai[a] = pai[pai[a]]
			a = pai[a]
		return a
	for t in ix.size() / 3:
		var a: int = raiz.call(de[ix[t * 3]])
		pai[raiz.call(de[ix[t * 3 + 1]])] = a
		pai[raiz.call(de[ix[t * 3 + 2]])] = raiz.call(a)
	var conta := {}
	for t in ix.size() / 3:
		var a: int = raiz.call(de[ix[t * 3]])
		conta[a] = int(conta.get(a, 0)) + 1
	var fica := PackedInt32Array()
	for t in ix.size() / 3:
		if conta[raiz.call(de[ix[t * 3]])] >= FARPA:
			fica.append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
	return fica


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


## Os ossos do tornozelo para baixo (pedaço do nome): a pele deles some dentro da bota. A da coxa, debaixo da saia comprida.
const SOB_A_PECA := {"bota": ["Foot", "Toe"], "saia": ["UpLeg"]}
static var _sem_pele := {}


## A malha do corpo sem os pés, as mãos ou as coxas, para usar debaixo de `pecas` (SOB_A_PECA): a peça dobra por conta própria e a
## sola e os dedos do corpo furavam a dela. Os vértices ficam (só os triângulos saem), e os níveis de detalhe também.
static func sem_pele(malha: ArrayMesh, skin: Skin, pecas: Array) -> ArrayMesh:
	var chave := [malha.get_rid(), pecas]
	if _sem_pele.has(chave):
		return _sem_pele[chave]
	var tampado := PackedByteArray()  # por osso da pele
	for i in skin.get_bind_count():
		var osso := String(skin.get_bind_name(i))
		tampado.append(1 if pecas.any(func(p): return SOB_A_PECA[p].any(func(o): return o in osso)) else 0)
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var ossos: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var pesos: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var n := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var por := ossos.size() / n
		var some := PackedByteArray()  # por vértice: quase todo do que a peça tampa
		for i in n:
			var peso := 0.0
			for k in por:
				peso += pesos[i * por + k] * tampado[ossos[i * por + k]]
			some.append(1 if peso > 0.5 else 0)
		var niveis := AdornosCabelo._niveis(malha, s)
		for nivel in niveis:
			niveis[nivel] = _sem_os_que_somem(niveis[nivel], some)
		arr[Mesh.ARRAY_INDEX] = _sem_os_que_somem(arr[Mesh.ARRAY_INDEX], some)
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], niveis)
		nova.surface_set_name(s, malha.surface_get_name(s))
		nova.surface_set_material(s, malha.surface_get_material(s))
	_sem_pele[chave] = nova
	return nova


## O cabelo debaixo de um chapéu: some o que passa da linha dele, que vai de `corte`[0] (na testa) a `corte`[1] (na nuca),
## em metros do chão.
static func cabelo_sob(malha: ArrayMesh, corte: Array, para_corpo: Transform3D) -> ArrayMesh:
	var chave := [malha.get_rid(), corte]
	if _sem_pele.has(chave):
		return _sem_pele[chave]
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var some := PackedByteArray()
		for v in arr[Mesh.ARRAY_VERTEX]:
			var p := para_corpo * (v as Vector3)
			some.append(1 if p.y > lerpf(corte[1], corte[0], clampf((p.z + 0.11) / 0.21, 0.0, 1.0)) else 0)
		var niveis := AdornosCabelo._niveis(malha, s)
		for nivel in niveis:
			niveis[nivel] = _sem_os_que_somem(niveis[nivel], some)
		arr[Mesh.ARRAY_INDEX] = _sem_os_que_somem(arr[Mesh.ARRAY_INDEX], some)
		if arr[Mesh.ARRAY_INDEX].is_empty():
			continue
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], niveis)
		nova.surface_set_name(nova.get_surface_count() - 1, malha.surface_get_name(s))
		nova.surface_set_material(nova.get_surface_count() - 1, malha.surface_get_material(s))
	_sem_pele[chave] = nova
	return nova


static func _sem_os_que_somem(ix: PackedInt32Array, some: PackedByteArray) -> PackedInt32Array:
	var fica := PackedInt32Array()
	for t in range(0, ix.size(), 3):
		if some[ix[t]] + some[ix[t + 1]] + some[ix[t + 2]] < 3:
			fica.append_array([ix[t], ix[t + 1], ix[t + 2]])
	return fica
