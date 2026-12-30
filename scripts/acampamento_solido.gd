## Colisão das peças dos acampamentos (cercas, portões, torres, tendas, totens e caixotes), posta depois que o
## mapa todo está montado e assentado no chão. Tripo.objeto e forte_acampamento._peca marcam as peças no grupo
## "acamp_solidas"; o tipo de colisão de cada uma vem das listas abaixo.
## Só segura o jogador (camada Pedras.CAMADA): os guardas voltam para o posto em linha reta e ficariam presos
## na própria cerca. Sem a meta "escalavel": andar contra a cerca não faz o jogador subir por cima dela.
extends RefCounted

const Pedras = preload("res://scripts/pedras.gd")
const Tripo = preload("res://scripts/tripo.gd")

## Trechos retos: uma caixa do tamanho da peça (a malha é fina e cheia de frestas).
const CERCAS := ["acp_palicada", "cz_cerca_espinhos", "cz_muro_escuro", "cz_muro_ossos"]
## Peças com passagem: a própria malha, para o vão continuar livre.
const VAZADAS := ["acp_forte_portao", "cz_portao", "acp_torre", "acf_forja", "acf_abrigo"]
## O resto: o contorno convexo da peça.
const CHEIAS := ["acp_tenda_", "cz_tenda", "acf_tenda", "ag_barraca", "acp_totem", "cz_totem", "acp_caixotes",
	"ag_caixotes", "ag_muro_gelo", "acp_rack_armas", "acf_suprimentos", "acf_monolito"]
## A verga do portão não segura (faces acima desta altura, m): na ladeira o chão sobe debaixo dela e o jogador
## batia a cabeça na passagem.
const PORTOES := ["acp_forte_portao", "cz_portao"]
const VERGA := 2.0
## Espessura mínima da cerca e quanto ela desce no chão (m), para não abrir fresta embaixo na ladeira.
const GROSSURA := 0.5
const ENTERRA := 1.5

## Quantas peças ganharam colisão na última montagem, para os testes.
var solidas := 0


static func eh_solida(arquivo: String) -> bool:
	return arquivo in CERCAS or arquivo in VAZADAS or CHEIAS.any(func(p): return arquivo.begins_with(p))


static func marcar(no: Node3D, arquivo: String) -> void:
	no.set_meta("arquivo", arquivo)
	no.add_to_group("acamp_solidas")


## Peças marcadas do mapa: [{"no", "arquivo", "mi"}].
static func pecas(main: Node) -> Array:
	var saida: Array = []
	for no in main.get_tree().get_nodes_in_group("acamp_solidas"):
		var mi: MeshInstance3D = Tripo._malha(no)
		if mi != null and main.is_ancestor_of(no) and (no as Node3D).is_visible_in_tree():
			saida.append({"no": no, "arquivo": no.get_meta("arquivo"), "mi": mi})
	return saida


## Chão dos acampamentos que fica livre de pedra (pedras.gd): a fogueira do meio e o pé de cada tenda, caixote e totem.
## A laje do barranco saía por dentro da lona.
static func chao_livre(main: Node) -> Array:
	var r: Array = []
	for id in main.exploracao.terras:
		for c in main.exploracao.terras[id]["acampamentos"]:
			_pontos(main, AABB(c["pos"] - Vector3(1.5, 0, 1.5), Vector3(3, 0, 3)), r)
	for p in pecas(main):
		if not (p["arquivo"] in CERCAS or p["arquivo"] in VAZADAS):
			_pontos(main, p["mi"].global_transform * p["mi"].get_aabb(), r)
	return r


## Pontos do chão a cada ~0,6 m debaixo da caixa (menos os cantos dela, que a peça quase nunca enche).
static func _pontos(main: Node, caixa: AABB, r: Array) -> void:
	var nx := maxi(2, ceili(caixa.size.x / 0.6))
	var nz := maxi(2, ceili(caixa.size.z / 0.6))
	for i in nx:
		for k in nz:
			var d := Vector2((i + 0.5) / nx - 0.5, (k + 0.5) / nz - 0.5)
			if d.length() < 0.5:
				var q := caixa.get_center() + Vector3(d.x * caixa.size.x, 0, d.y * caixa.size.z)
				r.append(Vector3(q.x, main.altura(q), q.z))


func montar(main: Node) -> void:
	solidas = 0
	_tirar_arvores(main)
	# baú e recurso não podem ficar dentro de uma tenda fechada
	var soltos: Array = []
	for n in main.get_tree().get_nodes_in_group("hittable") + main.chests:
		if main.is_ancestor_of(n):
			soltos.append((n as Node3D).global_position)
	var livres: Dictionary = Pedras._grade(soltos)
	for p in pecas(main):
		var arquivo: String = p["arquivo"]
		var malha: Mesh = p["mi"].mesh
		var t: Transform3D = p["mi"].global_transform
		var cheia := not arquivo in CERCAS and not arquivo in VAZADAS
		if cheia and Pedras._tapa({"malha": malha, "t": t}, livres):
			continue
		var corpo := StaticBody3D.new()
		corpo.name = "Solido_" + arquivo
		corpo.collision_layer = Pedras.CAMADA
		corpo.collision_mask = 0
		corpo.set_meta("relevo", true)
		var c := CollisionShape3D.new()
		corpo.add_child(c)
		var onde := Transform3D(Basis.IDENTITY, t.origin)
		if arquivo in CERCAS:
			var caixa := malha.get_aabb()
			var tam := caixa.size * t.basis.get_scale()
			var b := BoxShape3D.new()
			b.size = Vector3(maxf(tam.x, GROSSURA), tam.y + ENTERRA, maxf(tam.z, GROSSURA))
			c.shape = b
			onde = Transform3D(t.basis.orthonormalized(), t * caixa.get_center() - Vector3(0, ENTERRA * 0.5, 0))
		else:
			c.shape = _forma(malha, t.basis, cheia, t.origin.y - (t * malha.get_aabb()).position.y, arquivo in PORTOES)
		(p["no"] as Node).get_parent().add_child(corpo)  # some junto com o acampamento
		corpo.global_transform = onde
		solidas += 1


## Tira as árvores do cenário que nasceram na passagem de um forte (com a cerca fechada, a entrada é o único caminho) ou
## com o tronco dentro de uma tenda, de um caixote ou da fogueira. As pedras saem em pedras.gd.
static func _tirar_arvores(main: Node) -> void:
	var livre := Pedras._grade(chao_livre(main))
	for it in main.coleta.itens:
		if it["tipo"] != "madeira" or it["refs"].is_empty():
			continue
		var p := Vector2(it["pos"].x, it["pos"].z)
		var na_peca: bool = livre.get(Vector2i((p / 8.0).floor()), []).any(func(q): return p.distance_to(Vector2(q.x, q.z)) < 0.6)
		if na_peca or main.exploracao.entradas.any(func(e): return p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])) <= Pedras.LIVRE_TRILHA):
			main.coleta.tirar(it)


## `pe`: distância da origem da peça até o pé dela (m).
static func _forma(malha: Mesh, b: Basis, cheia: bool, pe: float, portao: bool) -> Shape3D:
	var pts: PackedVector3Array = Pedras.casco(malha).duplicate() if cheia else malha.get_faces()
	for i in pts.size():
		pts[i] = b * pts[i]
	if cheia:
		var f := ConvexPolygonShape3D.new()
		f.points = pts
		return f
	if portao:
		var baixas := PackedVector3Array()
		for i in range(0, pts.size(), 3):
			if minf(pts[i].y, minf(pts[i + 1].y, pts[i + 2].y)) + pe < VERGA:
				baixas.append_array(pts.slice(i, i + 3))
		pts = baixas
	var f := ConcavePolygonShape3D.new()
	f.backface_collision = true
	f.set_faces(pts)
	return f
