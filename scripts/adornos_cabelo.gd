## As peças que dão a volta na cabeça (tiaras, faixas, óculos de forja e a tira do tapa-olho) com o cabelo do personagem.
## Como numa faixa de verdade, a peça sobe só um pouco (`_folga`) e o cabelo debaixo dela fica apertado (`_apertar`): assim
## ela anda sempre junto da cabeça, sem flutuar onde o cabelo é ralo nem sumir dentro de uma mecha grossa. O rabo de
## cavalo e a trança, soltos atrás, passam por cima dela.
##
## Tudo é medido em volta do eixo da cabeça (a reta x = 0, z = 0 do corpo), num mapa de MAPA_W colunas (a volta inteira, a
## partir da testa para a esquerda do personagem) por MAPA_H alturas. tests/assar_adornos.gd (PARTES=pecas,volume) deixa pronto:
## - <corpo>__cabeca.res: raio da pele em cada ponto do mapa, sem as orelhas;
## - <corpo>__volume_<cabelo>.res: quanto o cabelo sai da pele (R) e a partir de que distância ele está solto (G; 0 = nunca);
## - na malha da peça, "aperto" (até onde o cabelo pode ir em cada ponto, com a peça encostada na pele), "linha" (de que
##   altura a que altura ela vai em cada coluna), "presa" (as colunas em que ela não pode sair do rosto), "grossura" e
##   "deita" (o que ela tem em pé passa por cima do cabelo: `_inclinar`, `_deitar`).
extends RefCounted

const MAPA_W := 120
const MAPA_H := 60
const MAPA_Y := 1.652
const PASSO := 0.004
## Nas últimas FIM alturas do mapa, em cima e embaixo, o aperto acaba aos poucos: sem isso o cabelo dobrava de uma vez ali,
## com um degrau escuro em volta da cabeça.
const FIM := 8
## Uma coluna do mapa, medida na cabeça (m).
const ARCO := 0.0055

## Até COLADO m de cabelo a peça passa por cima dele sem apertar; do que passa disso, ela sobe só a fração APERTO.
const COLADO := 0.006
const APERTO := 0.35
## Quanto a peça pode se afastar da pele por metro andado em volta da cabeça: ela sai da testa aos poucos.
const RAMPA := 0.25
## A touca (o couro cabeludo pintado, visual_jogador.TOUCA_FOLGA) fica a 3 mm da pele.
const TOUCA := 0.0036
## O cabelo começa a ceder nesta fração do limite, e chega nele só no infinito.
const CEDE := 0.55
## Onde cabem menos que isto (m), como em volta do tapa-olho, o cabelo entra na pele em vez de virar uma folha encostada
## nela, que cintilaria: MERGULHO é quanto ele afunda a mais para cada metro que falta.
const RENTE := 0.003
const MERGULHO := 1.4
## Muito apertado, quem estava por baixo de outra mecha continua por baixo dela: a fração da distância entre as duas.
const CAMADA := 0.35
## Encostados na peça, os triângulos do cabelo maiores que isto (m) são partidos, para ele dobrar rente a ela.
const LADO := 0.0065
## A tira do tapa-olho passa por baixo da faixa: quanto a faixa sobe ali (m).
const CRUZA := 0.0026
## O que passa por cima do cabelo fica a esta distância dele (m); as penas são medidas de DEITA_A em DEITA_A m a partir do
## apoio.
const DEITA_FOLGA := 0.003
const DEITA_A := 0.005
## O que passa menos que isto do alto da faixa (m) não conta para inclinar as pontas da tiara.
const PONTA := 0.008
## O ponto de apoio de cada vértice vai no CUSTOM0 (x, y, z; 1 no quarto número = parte rígida).
const FORMATO := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

static var _prontos := {}


## `justas`: {"cabeca": malha, "olhos": malha}, encostadas na pele. Devolve {"pecas": as mesmas por cima do cabelo,
## "cabelo": o cabelo apertado}. `leve`: as malhas da partida (o cabelo não é partido em triângulos menores).
static func ajustar(corpo: String, cabelo: String, justas: Dictionary, solto: ArrayMesh, para_corpo: Transform3D, leve: bool) -> Dictionary:
	var pasta := "res://assets/modelos/tripo/adornos/"
	var chave := "%s|%s|%s" % [corpo, cabelo, leve]
	var linhas := {}
	for campo in justas:
		chave += "|" + (justas[campo] as ArrayMesh).resource_path
		if (justas[campo] as ArrayMesh).has_meta("aperto"):
			linhas[campo] = justas[campo]
	if _prontos.has(chave):
		return _prontos[chave]
	var r := {"pecas": justas.duplicate(), "cabelo": solto}
	var arq := pasta + "%s__volume_%s.res" % [corpo, cabelo]
	var arq_pele := pasta + "%s__cabeca.res" % corpo
	if linhas.is_empty() or not ResourceLoader.exists(arq) or not ResourceLoader.exists(arq_pele):
		return r
	var volume := (load(arq) as Image).get_data().to_float32_array()
	var pele := (load(arq_pele) as Image).get_data().to_float32_array()
	var folgas := {}
	for campo in linhas:
		folgas[campo] = _folga(volume, linhas[campo])
	var cruza := PackedFloat32Array()
	if linhas.has("cabeca") and linhas.has("olhos"):
		cruza = _cruzamento(linhas["cabeca"], linhas["olhos"], folgas)
	var limite := PackedFloat32Array()
	var fora := PackedFloat32Array()
	limite.resize(MAPA_W * MAPA_H)
	fora.resize(MAPA_W * MAPA_H)
	limite.fill(1.0)
	for campo in linhas:
		var aperto := ((linhas[campo] as ArrayMesh).get_meta("aperto") as Image).get_data().to_float32_array()
		var grossura := float((linhas[campo] as ArrayMesh).get_meta("grossura"))
		var f: PackedFloat32Array = folgas[campo]
		for i in limite.size():
			var sobe := f[i % MAPA_W]
			if campo == "cabeca" and not cruza.is_empty():
				sobe += cruza[i]
			limite[i] = minf(limite[i], aperto[i] + sobe)
			fora[i] = maxf(fora[i], sobe + grossura - aperto[i] * 0.5)
	for i in limite.size():
		var livre := smoothstep(0.0, FIM, minf(i / MAPA_W, MAPA_H - 1 - i / MAPA_W))
		limite[i] /= maxf(livre, 0.001)
	for campo in linhas:
		var topo := _topo(pele, volume, limite) if (linhas[campo] as ArrayMesh).has_meta("deita") else PackedFloat32Array()
		r["pecas"][campo] = _subir(linhas[campo], folgas[campo], cruza if campo == "cabeca" else PackedFloat32Array(), topo, para_corpo)
	if solto != null:
		r["cabelo"] = _apertar(solto, para_corpo, pele, volume, limite, fora, not leve)
	if _prontos.size() > 24:
		_prontos.erase(_prontos.keys()[0])
	_prontos[chave] = r
	return r


# ---------------------------------------------------------------- quanto a peça sobe

## Quanto a peça sai da pele em cada coluna do mapa (m).
static func _folga(volume: PackedFloat32Array, peca: ArrayMesh) -> PackedFloat32Array:
	var linha: PackedVector2Array = peca.get_meta("linha")
	var presa: PackedByteArray = peca.get_meta("presa")
	var alto := PackedFloat32Array()
	var touca := PackedFloat32Array()
	alto.resize(MAPA_W)
	touca.resize(MAPA_W)
	for x in MAPA_W:
		if linha[x].y < linha[x].x:
			continue
		var y0 := clampi(int(round((linha[x].x - MAPA_Y) / PASSO)), 0, MAPA_H - 1)
		var y1 := clampi(int(round((linha[x].y - MAPA_Y) / PASSO)), y0, MAPA_H - 1)
		var soma := 0.0
		for y in range(y0, y1 + 1):
			var v := volume[(y * MAPA_W + x) * 2]
			soma += v
			if v > 0.0:
				touca[x] = TOUCA
		var media := soma / (y1 - y0 + 1)
		alto[x] = media if media < COLADO else COLADO + (media - COLADO) * APERTO
	# um vão estreito entre duas mechas não puxa a peça para dentro
	alto = _estica(_estica(alto, 2, true), 2, false)
	# sai da testa (e do tapa-olho, preso no rosto) aos poucos
	for x in MAPA_W:
		if presa[x]:
			alto[x] = 0.0
			touca[x] = 0.0
	var r := alto.duplicate()
	for x in MAPA_W:
		for d in range(-MAPA_W / 2, MAPA_W / 2):
			r[x] = minf(r[x], alto[posmod(x + d, MAPA_W)] + absi(d) * ARCO * RAMPA)
	r = _macio(_macio(r))
	touca = _macio(_macio(_estica(touca, 2, true)))
	for x in MAPA_W:
		r[x] = 0.0 if presa[x] else maxf(r[x], touca[x])
	return r


static func _estica(v: PackedFloat32Array, n: int, maior: bool) -> PackedFloat32Array:
	var r := v.duplicate()
	for x in v.size():
		for d in range(-n, n + 1):
			var q := v[posmod(x + d, v.size())]
			r[x] = maxf(r[x], q) if maior else minf(r[x], q)
	return r


static func _macio(v: PackedFloat32Array) -> PackedFloat32Array:
	var r := v.duplicate()
	for x in v.size():
		r[x] = (v[posmod(x - 2, v.size())] + v[posmod(x - 1, v.size())] * 2.0 + v[x] * 3.0 + v[(x + 1) % v.size()] * 2.0 + v[(x + 2) % v.size()]) / 9.0
	return r


## Onde a tira do tapa-olho passa debaixo da peça da cabeça: quanto a peça sobe a mais em cada ponto do mapa.
static func _cruzamento(cabeca: ArrayMesh, olhos: ArrayMesh, folgas: Dictionary) -> PackedFloat32Array:
	var a: PackedVector2Array = cabeca.get_meta("linha")
	var b: PackedVector2Array = olhos.get_meta("linha")
	var fa: PackedFloat32Array = folgas["cabeca"]
	var fb: PackedFloat32Array = folgas["olhos"]
	var r := PackedFloat32Array()
	r.resize(MAPA_W * MAPA_H)
	for x in MAPA_W:
		if b[x].y < b[x].x or a[x].y < a[x].x or b[x].x > a[x].y + 0.012 or b[x].y < a[x].x - 0.012:
			continue
		var sobe := maxf(fb[x] - fa[x], 0.0) + CRUZA
		for y in MAPA_H:
			var alt := MAPA_Y + y * PASSO
			var longe := maxf(maxf(b[x].x - alt, alt - b[x].y), 0.0)
			r[y * MAPA_W + x] = sobe * (1.0 - smoothstep(0.002, 0.012, longe))
	return r


## A peça com cada vértice afastado, na horizontal, o que a folga pede no ponto em que ele se apoia. `topo` (só na que tem
## partes em pé): até onde o cabelo vai em cada ponto do mapa.
static func _subir(malha: ArrayMesh, folga: PackedFloat32Array, cruza: PackedFloat32Array, topo: PackedFloat32Array, para_corpo: Transform3D) -> ArrayMesh:
	var volta := para_corpo.basis.inverse()
	var partes := []
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ap: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
		var antes := Vector3.INF
		var move := Vector3.ZERO
		var pes := PackedVector3Array()
		for i in vs.size():
			var a := Vector3(ap[i * 4], ap[i * 4 + 1], ap[i * 4 + 2])
			if a != antes:
				antes = a
				var u := fposmod(atan2(a.x, a.z) / TAU, 1.0) * MAPA_W
				var x := int(u) % MAPA_W
				var x2 := (x + 1) % MAPA_W
				var f := lerpf(folga[x], folga[x2], u - floorf(u))
				if not cruza.is_empty():
					var h := clampf((a.y - MAPA_Y) / PASSO, 0.0, MAPA_H - 1.001)
					var y := int(h)
					f += lerpf(lerpf(cruza[y * MAPA_W + x], cruza[y * MAPA_W + x2], u - floorf(u)), lerpf(cruza[(y + 1) * MAPA_W + x], cruza[(y + 1) * MAPA_W + x2], u - floorf(u)), h - y)
				move = volta * (Vector3(a.x, 0.0, a.z).normalized() * f)
			vs[i] += move
			pes.append(a + para_corpo.basis * move)
		if not topo.is_empty() and malha.get_meta("deita") == "solto":
			_deitar(vs, arr, pes, topo, para_corpo)
		arr[Mesh.ARRAY_VERTEX] = vs
		partes.append(arr)
	if not topo.is_empty() and malha.get_meta("deita") == "junto":
		_inclinar(partes, malha.get_meta("linha"), topo, para_corpo)
	var nova := ArrayMesh.new()
	for s in partes.size():
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, partes[s], [], _niveis(malha, s), FORMATO)
		nova.surface_set_name(s, malha.surface_get_name(s))
	return nova


## Até onde o cabelo, já apertado, vai em cada ponto do mapa: a distância até o eixo da cabeça (m).
static func _topo(pele: PackedFloat32Array, volume: PackedFloat32Array, limite: PackedFloat32Array) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(pele.size())
	for i in r.size():
		var q := volume[i * 2] / limite[i]
		r[i] = pele[i] + (volume[i * 2] if q <= CEDE else limite[i] * (1.0 - (1.0 - CEDE) * exp(-(q - CEDE) / (1.0 - CEDE))))
	return r


## O raio de `topo` em `p` (acima do mapa o cabelo vai fechando no alto da cabeça).
static func _no_topo(topo: PackedFloat32Array, p: Vector3) -> float:
	var h := (p.y - MAPA_Y) / PASSO
	var x := int(round(fposmod(atan2(p.x, p.z) / TAU, 1.0) * MAPA_W)) % MAPA_W
	return topo[clampi(int(round(h)), 0, MAPA_H - 1) * MAPA_W + x] - maxf(h - MAPA_H + 1, 0.0) * PASSO


## As pontas da tiara, que são uma chapa só com as contas e as pedras, se inclinam juntas para fora, a partir da faixa, o
## bastante para passar por cima do cabelo.
static func _inclinar(partes: Array, linha: PackedVector2Array, topo: PackedFloat32Array, para_corpo: Transform3D) -> void:
	var volta := para_corpo.basis.inverse()
	var sai := PackedFloat32Array()  # em cada coluna do mapa, quanto elas vão para fora por metro acima da faixa
	sai.resize(MAPA_W)
	for arr in partes:
		for v in arr[Mesh.ARRAY_VERTEX]:
			var p: Vector3 = para_corpo * v
			var x := int(round(fposmod(atan2(p.x, p.z) / TAU, 1.0) * MAPA_W)) % MAPA_W
			var h := p.y - linha[x].y
			if h > PONTA:
				sai[x] = maxf(sai[x], (_no_topo(topo, p) + DEITA_FOLGA - Vector2(p.x, p.z).length()) / h)
	sai = _macio(_macio(_macio(_estica(sai, 5, true))))
	for arr in partes:
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in vs.size():
			var p := para_corpo * vs[i]
			var u := fposmod(atan2(p.x, p.z) / TAU, 1.0) * MAPA_W
			var x := int(u) % MAPA_W
			var x2 := (x + 1) % MAPA_W
			var h := p.y - lerpf(linha[x].y, linha[x2].y, u - floorf(u))
			if h <= 0.0:
				continue
			var s := lerpf(sai[x], sai[x2], u - floorf(u))
			var fora := Vector3(p.x, 0.0, p.z).normalized()
			vs[i] += volta * (fora * s * h)
			var n := para_corpo.basis * ns[i]
			ns[i] = (volta * (n - Vector3(0.0, s * n.dot(fora), 0.0))).normalized()
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns


## Cada pena ou galhinho (os vértices seguidos com o mesmo apoio, que está em `pes`) se abre a partir da faixa o bastante
## para passar por cima do cabelo. O quanto anda para fora só cresce, e cada vez menos, até a ponta: uma curva só.
static func _deitar(vs: PackedVector3Array, arr: Array, pes: PackedVector3Array, topo: PackedFloat32Array, para_corpo: Transform3D) -> void:
	var rigida: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var volta := para_corpo.basis.inverse()
	var i := 0
	while i < vs.size():
		var pe := pes[i]
		var fim := i + 1
		while fim < vs.size() and pes[fim] == pe:
			fim += 1
		if rigida[i * 4 + 3] > 0.5:
			var fora := Vector3(pe.x, 0.0, pe.z).normalized()
			var falta := PackedFloat32Array([0.0])
			for k in range(i, fim):
				var p := para_corpo * vs[k]
				if p.y < pe.y + 2.0 * DEITA_A:
					continue  # em cima da própria faixa, ou pendurado nela
				var n := int(p.distance_to(pe) / DEITA_A)
				while falta.size() <= n:
					falta.append(0.0)
				var r := Vector3(p.x, 0.0, p.z)
				falta[n] = maxf(falta[n], (_no_topo(topo, p) + DEITA_FOLGA - r.length()) / maxf(r.normalized().dot(fora), 0.5))
			var anda := _curva(falta)
			for k in range(i, fim if anda[-1] > 0.0 else i):
				var d := para_corpo * vs[k] - pe
				var s := d.length() / DEITA_A
				var n := mini(int(s), anda.size() - 2)
				vs[k] += volta * (fora * lerpf(anda[n], anda[n + 1], s - n))
				var nor := para_corpo.basis * ns[k]
				ns[k] = (volta * (nor - d.normalized() * ((anda[n + 1] - anda[n]) / DEITA_A * nor.dot(fora)))).normalized()
		i = fim
	arr[Mesh.ARRAY_NORMAL] = ns


## A menor curva que passa por cima dos valores de `v` sem nunca descer nem fazer barriga (um valor a mais no fim).
static func _curva(v: PackedFloat32Array) -> PackedFloat32Array:
	var cantos: Array[Vector2] = [Vector2.ZERO]
	var maior := 0.0
	for k in range(1, v.size()):
		maior = maxf(maior, v[k])
		var q := Vector2(k, maior)
		while cantos.size() > 1 and (cantos[-1] - cantos[-2]).cross(q - cantos[-2]) >= 0.0:
			cantos.pop_back()
		cantos.append(q)
	var r := PackedFloat32Array()
	for c in range(1, cantos.size()):
		for k in range(int(cantos[c - 1].x), int(cantos[c].x)):
			r.append(remap(k, cantos[c - 1].x, cantos[c].x, cantos[c - 1].y, cantos[c].y))
	r.append_array([maior, maior])
	return r


## Os níveis de detalhe gravados na malha, do jeito que add_surface_from_arrays os recebe.
static func _niveis(malha: ArrayMesh, s: int) -> Dictionary:
	var r := {}
	var sup := RenderingServer.mesh_get_surface(malha.get_rid(), s)
	for nivel in sup.get("lods", []):
		var dados: PackedByteArray = nivel["index_data"]
		var ix := PackedInt32Array()
		if int(sup["vertex_count"]) > 65535:
			ix = dados.to_int32_array()
		else:
			ix.resize(dados.size() / 2)
			for i in ix.size():
				ix[i] = dados.decode_u16(i * 2)
		r[float(nivel["edge_length"])] = ix
	return r


# ---------------------------------------------------------------- o cabelo apertado

## O cabelo com o que passa do `limite` (m para fora da pele, em cada ponto do mapa) empurrado para dentro dele, e o que é
## solto empurrado para fora de `fora`.
static func _apertar(malha: ArrayMesh, para_corpo: Transform3D, pele: PackedFloat32Array, volume: PackedFloat32Array, limite: PackedFloat32Array, fora: PackedFloat32Array, partir: bool) -> ArrayMesh:
	var de_corpo := para_corpo.affine_inverse()
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		if malha.surface_get_name(s) != "touca":  # a touca já cabe debaixo da peça (TOUCA)
			if partir:
				arr = _partir(arr, para_corpo, pele, limite)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in vs.size():
				var p := para_corpo * vs[i]
				var h := (p.y - MAPA_Y) / PASSO
				if h < 0.0 or h > MAPA_H - 1.001:
					continue
				var raio := sqrt(p.x * p.x + p.z * p.z)
				if raio < 0.02:
					continue
				var u := fposmod(atan2(p.x, p.z) / TAU, 1.0) * MAPA_W
				var x := int(u) % MAPA_W
				var y := int(h)
				var fx := u - floorf(u)
				var fy := h - y
				var a := y * MAPA_W + x
				var b := y * MAPA_W + (x + 1) % MAPA_W
				var c := a + MAPA_W
				var e := b + MAPA_W
				var da_pele := lerpf(lerpf(pele[a], pele[b], fx), lerpf(pele[c], pele[e], fx), fy)
				var alto := raio - da_pele
				if alto <= 0.0005:
					continue
				var radial := Vector3(p.x / raio, 0.0, p.z / raio)
				var solta := volume[a * 2 + 1]
				if solta > 0.0 and alto > solta:
					var minimo := lerpf(lerpf(fora[a], fora[b], fx), lerpf(fora[c], fora[e], fx), fy)
					if alto < minimo:
						vs[i] = de_corpo * (p + radial * (minimo - alto))
					continue
				var lim := maxf(lerpf(lerpf(limite[a], limite[b], fx), lerpf(limite[c], limite[e], fx), fy), 0.0006)
				var q := alto / lim
				if q <= CEDE:
					continue
				var k := exp(-(q - CEDE) / (1.0 - CEDE))
				var g := CEDE + (1.0 - CEDE) * (1.0 - k)
				var topo := maxf(lerpf(lerpf(volume[a * 2], volume[b * 2], fx), lerpf(volume[c * 2], volume[e * 2], fx), fy), alto)
				var baixa := maxf(RENTE - lim, 0.0) * MERGULHO + (topo - alto) * CAMADA * smoothstep(0.45, 0.8, 1.0 - lim / topo)
				vs[i] = de_corpo * (radial * (da_pele + lim * g - baixa * (1.0 - k)) + Vector3(0.0, p.y, 0.0))
				# a normal acompanha a dobra (o quanto o limite e a pele mudam em volta do ponto)
				var pesa := g - q * k + (MERGULHO * (1.0 - k) if lim < RENTE else 0.0)
				var sobe := lerpf(limite[c] - limite[a], limite[e] - limite[b], fx) / PASSO * pesa + lerpf(pele[c] - pele[a], pele[e] - pele[b], fx) / PASSO * (1.0 - k)
				var anda := lerpf(limite[b] - limite[a], limite[e] - limite[c], fy) / ARCO * pesa + lerpf(pele[b] - pele[a], pele[e] - pele[c], fy) / ARCO * (1.0 - k)
				var lado := Vector3(radial.z, 0.0, -radial.x)
				var n := para_corpo.basis * ns[i]
				var nr := n.dot(radial)
				ns[i] = (de_corpo.basis * (radial * nr + Vector3(0.0, k * n.y - sobe * nr, 0.0) + lado * (k * n.dot(lado) - anda * nr))).normalized()
			arr[Mesh.ARRAY_VERTEX] = vs
			arr[Mesh.ARRAY_NORMAL] = ns
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		nova.surface_set_name(s, malha.surface_get_name(s))
	for m in malha.get_meta_list():
		nova.set_meta(m, malha.get_meta(m))
	return nova


## Parte ao meio, duas vezes, as arestas compridas do cabelo que a peça aperta. A marca de cada aresta só depende de onde ela
## está, então os triângulos vizinhos partem no mesmo ponto e não abre fresta.
static func _partir(arr: Array, para_corpo: Transform3D, pele: PackedFloat32Array, limite: PackedFloat32Array) -> Array:
	var vs: PackedVector3Array = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var ns: PackedVector3Array = (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var uv: PackedVector2Array = (arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array).duplicate()
	var tg: PackedFloat32Array = arr[Mesh.ARRAY_TANGENT].duplicate() if arr[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
	var bs: PackedInt32Array = (arr[Mesh.ARRAY_BONES] as PackedInt32Array).duplicate()
	var ws: PackedFloat32Array = (arr[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).duplicate()
	var por := bs.size() / maxi(vs.size(), 1)
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var lado := PackedFloat32Array()
	for v in vs:
		lado.append(_lado(para_corpo * v, pele, limite))
	for vez in 2:
		var meio := {}
		var sai := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var q := [ix[t], ix[t + 1], ix[t + 2]]
			if minf(lado[q[0]], minf(lado[q[1]], lado[q[2]])) >= 1.0:
				sai.append_array(q)
				continue
			var m := [-1, -1, -1]
			var n := 0
			for k in 3:
				var i: int = q[k]
				var j: int = q[(k + 1) % 3]
				var chave := Vector2i(mini(i, j), maxi(i, j))
				if not meio.has(chave):
					meio[chave] = -1
					if vs[i].distance_to(vs[j]) > minf(lado[i], lado[j]):
						meio[chave] = vs.size()
						vs.append((vs[i] + vs[j]) * 0.5)
						lado.append(_lado(para_corpo * vs[-1], pele, limite))
						ns.append((ns[i] + ns[j]).normalized())
						uv.append((uv[i] + uv[j]) * 0.5)
						if not tg.is_empty():
							var ta := Vector3(tg[i * 4] + tg[j * 4], tg[i * 4 + 1] + tg[j * 4 + 1], tg[i * 4 + 2] + tg[j * 4 + 2]).normalized()
							tg.append_array([ta.x, ta.y, ta.z, tg[i * 4 + 3]])
						_somar_ossos(bs, ws, por, i, j)
				m[k] = meio[chave]
				if m[k] >= 0:
					n += 1
			match n:
				0:
					sai.append_array(q)
				3:
					sai.append_array([q[0], m[0], m[2], m[0], q[1], m[1], m[2], m[1], q[2], m[0], m[1], m[2]])
				1:
					var k := 0 if m[0] >= 0 else (1 if m[1] >= 0 else 2)
					sai.append_array([q[k], m[k], q[(k + 2) % 3], m[k], q[(k + 1) % 3], q[(k + 2) % 3]])
				2:
					var k := 0 if m[0] < 0 else (1 if m[1] < 0 else 2)  # a aresta inteira
					var a: int = q[k]
					var b: int = q[(k + 1) % 3]
					var mb: int = m[(k + 1) % 3]
					var mc: int = m[(k + 2) % 3]
					sai.append_array([a, b, mb, a, mb, mc, mc, mb, q[(k + 2) % 3]])
		ix = sai
		if meio.is_empty():
			break
	var r := arr.duplicate()
	r[Mesh.ARRAY_VERTEX] = vs
	r[Mesh.ARRAY_NORMAL] = ns
	r[Mesh.ARRAY_TEX_UV] = uv
	if not tg.is_empty():
		r[Mesh.ARRAY_TANGENT] = tg
	r[Mesh.ARRAY_BONES] = bs
	r[Mesh.ARRAY_WEIGHTS] = ws
	r[Mesh.ARRAY_INDEX] = ix
	return r


## O maior lado que um triângulo do cabelo pode ter em `p`: LADO encostado na peça, mais longe dela; 1 m onde ela não o
## empurra.
static func _lado(p: Vector3, pele: PackedFloat32Array, limite: PackedFloat32Array) -> float:
	var y := int(round((p.y - MAPA_Y) / PASSO))
	if y < 0 or y >= MAPA_H:
		return 1.0
	var i := y * MAPA_W + int(round(fposmod(atan2(p.x, p.z) / TAU, 1.0) * MAPA_W)) % MAPA_W
	return maxf(LADO, limite[i] * 0.8) if sqrt(p.x * p.x + p.z * p.z) - pele[i] > limite[i] * CEDE else 1.0


## Os ossos do ponto no meio de `i` e `j`: os que mais pesam nos dois.
static func _somar_ossos(bs: PackedInt32Array, ws: PackedFloat32Array, por: int, i: int, j: int) -> void:
	var soma := {}
	for k in por:
		soma[bs[i * por + k]] = float(soma.get(bs[i * por + k], 0.0)) + ws[i * por + k]
		soma[bs[j * por + k]] = float(soma.get(bs[j * por + k], 0.0)) + ws[j * por + k]
	var lista := soma.keys()
	if lista.size() > por:
		lista.sort_custom(func(a, b): return soma[a] > soma[b])
	var total := 0.0
	for k in mini(por, lista.size()):
		total += float(soma[lista[k]])
	for k in por:
		bs.append(int(lista[k]) if k < lista.size() else 0)
		ws.append(float(soma[lista[k]]) / total if k < lista.size() and total > 0.0 else 0.0)
