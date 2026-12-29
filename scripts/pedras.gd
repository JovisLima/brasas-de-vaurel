## Pedras do cenário, conferidas depois que o mapa todo está montado e assentado no chão:
## 1. nada de pedra saindo do chão no meio das estradas nem na reta por onde o colosso vem: a que invade
##    encolhe até sair do caminho e, se não der, some; o mesmo em cima do que abre portais e locais
##    (main.destaques: pilares, peças, portais, lumes, cais), que ficava coberto por rochedos, e nas tendas e fogueiras dos
##    acampamentos;
## 2. nenhuma com o pé no ar: na encosta ela desce até o lado mais solto encostar no chão e, na parede, entra no barranco;
## 3. toda pedra que chega à altura da perna segura o jogador, com a forma da própria pedra (o contorno
##    convexo da malha, na escala de cada cópia), e não mais um cilindro no meio dela.
## Vale para qualquer pedra posta por Modelos.multi (Modelos.eh_pedra) e para os paredões (lajes.gd): cada
## MultiMeshInstance3D de pedra guarda em "copias" os transforms dela (sem tela a Godot não os devolve).
## Só depende da semente: o mesmo resultado no anfitrião e nos convidados.
extends RefCounted

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const RelevoScript = preload("res://scripts/relevo.gd")

## Camada das pedras que só seguram o jogador. As que já tinham colisão continuam na 64 (jogador, vigias e
## Enfumados); as que ganharam agora ficam aqui, para nenhum Enfumado ficar preso num canto novo. Os
## colossos não batem em nenhuma das duas.
const CAMADA := 256
## Meia largura livre (m) no meio das estradas e na reta do colosso.
const LIVRE_TRILHA := 1.9
const LIVRE_ROTA := 4.0
## Quanto uma pedra pode sair do chão dentro do caminho (m).
const SOBRA := 0.15
## Daqui para baixo (m acima do chão) dá para passar por cima: não segura.
const ALTURA_MIN := 0.55
const LARGURA_MIN := 0.7
## Tentativas de encolher a pedra que invade o caminho.
const ENCOLHE := [0.8, 0.6, 0.45]
## Quanto a pedra pode descer para o pé encostar no chão (fração da altura dela): mais que isso ela sumia no barranco.
const DESCE_ATE := 0.45
## Vão (m) que ainda conta como pedra pendurada depois de descer.
const PENDE := 0.4
## Forro dos paredões (lajes.gd) e quinas do penhasco da vila: ficam na parede de propósito, com o pé enterrado nela.
const FORRO := ["/pen_", "/cliff_"]
const BLOCO := 64.0
## Pedras vazadas ou de copa larga: o contorno convexo delas viraria uma parede invisível, então a colisão é
## a própria malha.
const VAZADAS := ["kit_cogumelo", "pai_rocha_salinas", "kit_torre", "kit_lava_porosa", "kit_canion_a", "pai_agulha"]

## Contagem da última montagem, para os testes: seguras, encolhidas, tiradas.
var seguras := 0
var encolhidas := 0
var tiradas := 0
## O que mudou nos caminhos, para as fotos: [cópia, transform de antes, quanto saía do chão].
var mexidas: Array = []

static var _cascos := {}
static var _pontos := {}
static var _pes := {}
static var _amostras := {}
static var _faces := {}
static var _malhas_tri := {}


## Todas as cópias de pedra do mapa: {"modelo", "malha", "t" (no mundo), "mms": [MultiMesh...], "i", "no"}.
static func copias(main: Node) -> Array:
	var saida: Array = []
	for no in main.get_tree().get_nodes_in_group("pedras"):
		if not main.is_ancestor_of(no):
			continue
		var g: Transform3D = (no as Node3D).global_transform
		var ts: Array = no.get_meta("copias")
		for i in ts.size():
			saida.append({"modelo": no.get_meta("modelo"), "malha": no.get_meta("malha"), "t": g * (ts[i] as Transform3D),
				"mms": no.get_meta("mms"), "i": i, "no": no})
	return saida


## Pedras postas uma a uma (Tripo.objeto) que ainda não têm colisão própria: mesmo formato, sem "mms".
static func avulsas(main: Node) -> Array:
	var saida: Array = []
	for no in main.get_tree().get_nodes_in_group("pedras_avulsas"):
		if not main.is_ancestor_of(no) or not (no as Node3D).is_visible_in_tree():
			continue
		var pai: Node = no.get_parent()
		while pai != main and not pai is CollisionObject3D:
			pai = pai.get_parent()
		var mi: MeshInstance3D = Tripo._malha(no)
		if pai != main or mi == null:
			continue  # recurso, marco, arena: já segura
		var modelo := String(no.get_meta("modelo"))
		# as de Modelos.LEVES não aguentam o corte: a colisão sairia do que sobrou da pedra
		var malha := Modelos.leve(mi.mesh, 700) if Modelos.leve_de(modelo) == modelo else mi.mesh
		saida.append({"modelo": modelo, "malha": malha, "t": mi.global_transform, "mms": [], "i": 0, "no": no})
	return saida


## Contorno convexo da malha com poucos pontos: o vértice mais longe em cada uma de 38 direções (rápido, e
## nunca passa da pedra que se vê).
static func casco(malha: Mesh) -> PackedVector3Array:
	if not _cascos.has(malha):
		var vs := pontos(malha)
		var tam := malha.get_aabb().size
		var esc := Vector3(1.0 / maxf(tam.x, 0.001), 1.0 / maxf(tam.y, 0.001), 1.0 / maxf(tam.z, 0.001))
		var vistos := {}
		for alto in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for k in (1 if absf(alto) == 1.0 else 12):
				var d := Vector3(cos(TAU * k / 12.0), alto * 1.2, sin(TAU * k / 12.0)) if absf(alto) < 1.0 else Vector3(0, alto, 0)
				d *= esc
				var melhor := -INF
				var qual := Vector3.ZERO
				for v in vs:
					var x := v.dot(d)
					if x > melhor:
						melhor = x
						qual = v
				vistos[qual] = true
		# os mais altos primeiro: quase sempre o primeiro já responde em segura()
		var lista := vistos.keys()
		lista.sort_custom(func(p, q): return p.y > q.y)
		_cascos[malha] = PackedVector3Array(lista)
	return _cascos[malha]


## Vértices da malha sem repetição.
static func pontos(malha: Mesh) -> PackedVector3Array:
	if not _pontos.has(malha):
		var vistos := {}
		for s in malha.get_surface_count():
			var a := malha.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for i in a[Mesh.ARRAY_INDEX]:
				vistos[v[i]] = true
		_pontos[malha] = PackedVector3Array(vistos.keys())
	return _pontos[malha]


## Pontos da pedra para invade(): os vértices e, nas leves (Modelos.LEVES), também o meio de cada face. Elas têm poucos
## vértices: só com eles, a ponta que entra na estrada passava despercebida.
static func amostras(c: Dictionary) -> PackedVector3Array:
	var malha: Mesh = c["malha"]
	if not _amostras.has(malha):
		var pts := pontos(malha)
		var modelo := String(c["modelo"]).get_slice("#", 0)
		if Modelos.leve_de(modelo) != modelo:
			var f := malha.get_faces()
			for i in range(0, f.size(), 3):
				pts.append((f[i] + f[i + 1] + f[i + 2]) / 3.0)
		_amostras[malha] = pts
	return _amostras[malha]


## Retas por onde os colossos vêm: [[Vector2, Vector2], ...].
static func rotas(main: Node) -> Array:
	var r: Array = []
	for i in main.NINHOS.size():
		var rota: Array = main.rota_do_ninho(i)
		for k in rota.size() - 1:
			r.append([Vector2(rota[k].x, rota[k].z), Vector2(rota[k + 1].x, rota[k + 1].z)])
	return r


## Mapa do que tem de ficar livre, em quadradinhos de PASSO m (1 = estrada ou reta do colosso), e os blocos
## de BLOCO_LIVRE m que têm algum: a conta por vértice vira uma leitura.
class Caminhos:
	const PASSO := 0.5
	const BLOCO_LIVRE := 6.0
	var lado := 0
	var meio := 0.0
	var mapa := PackedByteArray()
	var blocos := {}

	func _init(main: Node) -> void:
		meio = main.MAPA_RAIO + 20.0
		lado = int(meio * 2.0 / PASSO)
		mapa.resize(lado * lado)
		for t in main.relevo._trilhas:
			var pts: PackedVector2Array = t["pts"]
			for k in pts.size() - 1:
				_risco(pts[k], pts[k + 1], LIVRE_TRILHA)
		for r in load("res://scripts/pedras.gd").rotas(main):
			_risco(r[0], r[1], LIVRE_ROTA)
		for e in main.exploracao.entradas:
			_risco(e[0], e[1], LIVRE_TRILHA)

	func _risco(a: Vector2, b: Vector2, raio: float) -> void:
		var n := maxi(1, ceili(a.distance_to(b) / PASSO))
		var v := ceili(raio / PASSO)
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			var cx := int((p.x + meio) / PASSO)
			var cz := int((p.y + meio) / PASSO)
			for dz in range(-v, v + 1):
				for dx in range(-v, v + 1):
					var x := cx + dx
					var z := cz + dz
					if x < 0 or z < 0 or x >= lado or z >= lado or mapa[z * lado + x] == 1:
						continue
					var q := Vector2((x + 0.5) * PASSO - meio, (z + 0.5) * PASSO - meio)
					if q.distance_to(p) <= raio:
						mapa[z * lado + x] = 1
						blocos[Vector2i(floori(q.x / BLOCO_LIVRE), floori(q.y / BLOCO_LIVRE))] = true

	func perto(caixa: AABB) -> bool:
		for x in range(floori(caixa.position.x / BLOCO_LIVRE), floori(caixa.end.x / BLOCO_LIVRE) + 1):
			for z in range(floori(caixa.position.z / BLOCO_LIVRE), floori(caixa.end.z / BLOCO_LIVRE) + 1):
				if blocos.has(Vector2i(x, z)):
					return true
		return false

	## Os pontos da lista que caem num caminho.
	func dentro(pts: PackedVector3Array) -> PackedVector3Array:
		var r := PackedVector3Array()
		for p in pts:
			var x := int((p.x + meio) / PASSO)
			var z := int((p.z + meio) / PASSO)
			if x >= 0 and z >= 0 and x < lado and z < lado and mapa[z * lado + x] == 1:
				r.append(p)
		return r


## Quantos metros a pedra sai do chão dentro de um caminho (0 = não invade). Passou de `basta`, para de medir: quem só quer
## saber se ela cabe não precisa do resto.
static func invade(main: Node, c: Dictionary, caminhos: Caminhos, basta: float = INF) -> float:
	var malha: Mesh = c["malha"]
	var t: Transform3D = c["t"]
	if not caminhos.perto(t * malha.get_aabb()):
		return 0.0
	var sai := 0.0
	for p in caminhos.dentro(t * amostras(c)):
		var chao: float = main.altura(p)
		if chao > RelevoScript.MAR_NIVEL:
			sai = maxf(sai, p.y - chao)
			if sai > basta:
				break
	return sai


## Quantos metros a pedra sobe por cima de um lugar que tem de ficar à vista (0 = não cobre). `lugares` = grade
## de pontos do chão (_grade). Mede pela face, não pelo vértice: um rochedo largo pode cobrir sem ter vértice ali.
static func cobre(c: Dictionary, lugares: Dictionary) -> float:
	var t: Transform3D = c["t"]
	var malha: Mesh = c["malha"]
	var caixa: AABB = t * malha.get_aabb()
	var sai := 0.0
	for x in range(floori(caixa.position.x / 8.0), floori(caixa.end.x / 8.0) + 1):
		for z in range(floori(caixa.position.z / 8.0), floori(caixa.end.z / 8.0) + 1):
			for p in lugares.get(Vector2i(x, z), []):
				if p.x < caixa.position.x or p.x > caixa.end.x or p.z < caixa.position.z or p.z > caixa.end.z or caixa.end.y < p.y:
					continue
				if not _malhas_tri.has(malha):
					_malhas_tri[malha] = malha.generate_triangle_mesh()
				var inv := t.affine_inverse()
				var h: Dictionary = (_malhas_tri[malha] as TriangleMesh).intersect_segment(inv * Vector3(p.x, caixa.end.y + 1.0, p.z), inv * p)
				if not h.is_empty():
					sai = maxf(sai, (t * (h["position"] as Vector3)).y - p.y)
	return sai


## O ponto mais baixo da pedra em cada oitavo da volta (na malha): por onde o pé dela toca o chão. `cima` é o lado da
## malha virado para o céu (há pedra deitada de lado no arquivo).
static func pe(malha: Mesh, cima: Vector3) -> PackedVector3Array:
	var e := cima.abs().max_axis_index()
	var chave := [malha, e, cima[e] > 0.0]
	if not _pes.has(chave):
		var caixa := malha.get_aabb()
		var meio := caixa.get_center()
		var x := (e + 1) % 3
		var z := (e + 2) % 3
		var baixo := {}
		for v in pontos(malha):
			var d := Vector2(v[x] - meio[x], v[z] - meio[z])
			if d.length() < minf(caixa.size[x], caixa.size[z]) * 0.12:
				continue  # rente ao meio não diz de que lado é
			var k := int(fposmod(d.angle(), TAU) / TAU * 8.0) % 8
			if not baixo.has(k) or v[e] * signf(cima[e]) < (baixo[k] as Vector3)[e] * signf(cima[e]):
				baixo[k] = v
		_pes[chave] = PackedVector3Array(baixo.values())
	return _pes[chave]


## Maior vão (m) entre o pé da pedra e o chão em volta dela, e para que lado ela está solta: [vão, direção].
static func vao(main: Node, c: Dictionary) -> Array:
	var t: Transform3D = c["t"]
	var pontos_pe := pe(c["malha"], t.basis.inverse() * Vector3.UP)
	var meio := Vector3.ZERO
	for v in pontos_pe:
		meio += t * v / pontos_pe.size()
	var maior := 0.0
	var lado := Vector3.ZERO
	for v in pontos_pe:
		var p := t * v
		var ar: float = p.y - main.altura(p)
		if ar > 0.05:
			maior = maxf(maior, ar)
			lado += Vector3(p.x - meio.x, 0, p.z - meio.z).normalized() * ar
	return [maior, lado.normalized()]


## Põe o pé da pedra no chão: ela desce até o lado mais solto encostar. Na parede e na beira do penhasco isso não basta
## (a pedra pendia sobre o vazio, oca por baixo): ela entra no barranco até o pé sumir nele. Devolve se mexeu.
static func assentar(main: Node, c: Dictionary) -> bool:
	var solto := vao(main, c)
	if solto[0] <= 0.05:
		return false
	var t: Transform3D = c["t"]
	var caixa: AABB = t * (c["malha"] as Mesh).get_aabb()
	t.origin.y -= minf(solto[0], caixa.size.y * DESCE_ATE)
	c["t"] = t
	var passo := minf(caixa.size.x, caixa.size.z) * 0.1
	for k in 10:
		solto = vao(main, c)
		if solto[0] < PENDE:
			break
		t.origin -= solto[1] * passo
		c["t"] = t
	return true


## A pedra é alta e larga o bastante para segurar o jogador?
static func segura(main: Node, c: Dictionary) -> bool:
	var t: Transform3D = c["t"]
	var caixa: AABB = t * (c["malha"] as Mesh).get_aabb()
	if maxf(caixa.size.x, caixa.size.z) < LARGURA_MIN or caixa.size.y < ALTURA_MIN:
		return false
	for v in casco(c["malha"]):
		var p := t * v
		if p.y - main.altura(p) > ALTURA_MIN:
			return true
	return false


func montar(main: Node) -> void:
	var de_coleta := {}  # MultiMesh -> {i: id na coleta}
	var itens: Array = main.coleta.itens
	for id in itens.size():
		for r in itens[id]["refs"]:
			if not de_coleta.has(r[0]):
				de_coleta[r[0]] = {}
			de_coleta[r[0]][int(r[1])] = id
	var caminhos := Caminhos.new(main)
	var a_vista := _grade(main.destaques.chao_livre() + load("res://scripts/acampamento_solido.gd").chao_livre(main) + main.travessia.chao_livre())
	# baús, recursos e pontos de interesse não podem ficar dentro de uma colisão nova
	var soltos: Array = []
	for n in main.get_tree().get_nodes_in_group("hittable") + main.chests:
		if main.is_ancestor_of(n):
			soltos.append((n as Node3D).global_position)
	var livres := _grade(soltos + main.travessia.pontos_ocupados() + main.ruinas.pontos_ocupados() + main.exploracao.pontos_ocupados())
	var corpos := {}
	var fora := _tirar_da_fisica(main, itens)
	var todas := copias(main)
	var feitas := 0
	for c in todas:
		if feitas % 1000 == 0:
			main._andou(float(feitas) / todas.size())
		feitas += 1
		var t: Transform3D = c["t"]
		if not FORRO.any(func(n): return String(c["modelo"]).contains(n)) and assentar(main, c):
			t = c["t"]
			_trocar(c, t)
		var id: int = de_coleta[c["mms"][0]].get(c["i"], -1) if de_coleta.has(c["mms"][0]) else -1
		var col: CollisionShape3D = itens[id]["col"] if id >= 0 else null
		var sai := maxf(invade(main, c, caminhos), cobre(c, a_vista))
		if sai > SOBRA:
			mexidas.append([c, t, sai])
			var coube := false
			var caixa: AABB = t * (c["malha"] as Mesh).get_aabb()
			var pe := Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
			for e in ENCOLHE:
				# encolhe em volta do meio do pé, para não descolar do chão
				c["t"] = Transform3D(t.basis.scaled(Vector3.ONE * e), pe + (t.origin - pe) * e)
				if invade(main, c, caminhos, SOBRA) <= SOBRA and cobre(c, a_vista) <= SOBRA:
					coube = true
					break
			if not coube:
				_trocar(c, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin))
				if id >= 0:
					# sai também da coleta: não dá recurso nem volta
					itens[id]["golpes"] = 0
					itens[id]["refs"] = []
					itens[id]["col"] = null
				if col != null:
					col.queue_free()
				tiradas += 1
				continue
			t = c["t"]
			_trocar(c, t)
			encolhidas += 1
		if main.altura(t.origin) < RelevoScript.MAR_NIVEL - 0.5 or not segura(main, c):
			# dentro do mar (ninguém chega) ou baixa: não segura ninguém. A que se colhe nasce dentro de um cilindro
			# provisório de 3 m (main), que ficava em volta dela como uma parede que não se vê
			if col != null:
				col.queue_free()
				itens[id]["col"] = null
			continue
		if col == null and _tapa(c, livres):
			continue
		var forma := _forma(c)
		if col == null:
			var k := Vector2i(floori(t.origin.x / BLOCO), floori(t.origin.z / BLOCO))
			if not corpos.has(k):
				var corpo := StaticBody3D.new()
				corpo.name = "Pedras_%d_%d" % [k.x, k.y]
				corpo.collision_layer = CAMADA
				corpo.collision_mask = 0
				corpo.set_meta("relevo", true)
				corpo.set_meta("escalavel", true)
				corpos[k] = corpo
			col = CollisionShape3D.new()
			corpos[k].add_child(col)
			col.shape = forma
			col.position = t.origin
			if id >= 0:
				itens[id]["col"] = col
		else:
			col.shape = forma
			if fora.has(col.get_parent()):
				col.position = t.origin
			else:
				col.global_position = t.origin
		_marcar(col, c)
		seguras += 1
	var volta := fora.keys()
	volta.sort_custom(func(a, b): return fora[a] < fora[b])  # na ordem, cada um cai no lugar de onde saiu
	for corpo in volta:
		main.add_child(corpo)
		main.move_child(corpo, fora[corpo])
	# as avulsas são do próprio acampamento ou ruína (lugar "ocupado"): só baú e recurso contam
	livres = _grade(soltos)
	for c in avulsas(main):
		if not segura(main, c) or _tapa(c, livres):
			continue
		# presa ao lugar da peça: some junto com o acampamento
		var corpo := StaticBody3D.new()
		corpo.collision_layer = CAMADA
		corpo.collision_mask = 0
		corpo.set_meta("relevo", true)
		corpo.set_meta("escalavel", true)
		Util.collider(corpo, _forma(c))
		(c["no"] as Node).get_parent().add_child(corpo)
		corpo.global_transform = Transform3D(Basis.IDENTITY, (c["t"] as Transform3D).origin)
		_marcar(corpo.get_child(0), c)
		seguras += 1
	for k in corpos:
		main.add_child(corpos[k])
	main.coleta.fixar_transforms()


## Os corpos com as colisões do cenário inteiro (main._decorate) saem da árvore enquanto as formas são trocadas: dentro dela,
## cada troca refaz a conta do corpo todo, com milhares de formas. Devolve {corpo: lugar dele entre os filhos de `main`}.
static func _tirar_da_fisica(main: Node, itens: Array) -> Dictionary:
	var fora := {}
	for item in itens:
		var corpo: Node = item["col"].get_parent() if item["col"] != null else null
		if corpo != null and not fora.has(corpo) and corpo.get_parent() == main and (corpo as Node3D).transform == Transform3D.IDENTITY:
			fora[corpo] = corpo.get_index()
	for corpo in fora:
		main.remove_child(corpo)
	return fora


## Guarda na colisão a pedra que se vê: na escalada, mãos e pés tocam a malha, não o contorno (contato_escalada.gd).
static func _marcar(col: Node, c: Dictionary) -> void:
	col.set_meta("malha", c["malha"])
	col.set_meta("copia", c["t"])


## Forma da pedra na escala da cópia (a colisão não aceita escala no nó: vai nos próprios pontos).
static func _forma(c: Dictionary) -> Shape3D:
	var b: Basis = (c["t"] as Transform3D).basis
	var malha: Mesh = c["malha"]
	var vazada := VAZADAS.any(func(n): return String(c["modelo"]).contains(n))
	var pts := casco(malha)
	if vazada:
		if not _faces.has(malha):
			_faces[malha] = malha.get_faces()
		pts = _faces[malha]
	pts = Transform3D(b, Vector3.ZERO) * pts
	if vazada:
		var f := ConcavePolygonShape3D.new()
		f.backface_collision = true
		f.set_faces(pts)
		return f
	var f := ConvexPolygonShape3D.new()
	f.points = pts
	return f


## Põe a cópia noutro transform (do mundo) em todos os níveis de detalhe.
static func _trocar(c: Dictionary, t: Transform3D) -> void:
	var no: Node3D = c["no"]
	var local := no.global_transform.affine_inverse() * t
	(no.get_meta("copias") as Array)[c["i"]] = local
	for mm in c["mms"]:
		(mm as MultiMesh).set_instance_transform(c["i"], local)


## Pontos separados em quadrados de 8 m, para _tapa.
static func _grade(lista: Array) -> Dictionary:
	var g := {}
	for p in lista:
		var k := Vector2i(floori(p.x / 8.0), floori(p.z / 8.0))
		if not g.has(k):
			g[k] = []
		g[k].append(p)
	return g


static func _tapa(c: Dictionary, livres: Dictionary) -> bool:
	var caixa: AABB = (c["t"] as Transform3D) * (c["malha"] as Mesh).get_aabb()
	var a := Vector2i(floori(caixa.position.x / 8.0), floori(caixa.position.z / 8.0))
	var b := Vector2i(floori(caixa.end.x / 8.0), floori(caixa.end.z / 8.0))
	for x in range(a.x, b.x + 1):
		for z in range(a.y, b.y + 1):
			for p in livres.get(Vector2i(x, z), []):
				if p.x > caixa.position.x and p.x < caixa.end.x and p.z > caixa.position.z and p.z < caixa.end.z:
					return true
	return false
