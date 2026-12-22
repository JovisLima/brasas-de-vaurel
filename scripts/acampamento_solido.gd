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
	"ag_caixotes", "acp_rack_armas", "acf_suprimentos", "acf_monolito"]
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


func montar(main: Node) -> void:
	solidas = 0
	_abrir_entradas(main)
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


## Tira as árvores do cenário que nasceram na passagem de um forte (as pedras saem em pedras.gd): com a cerca
## fechada, a entrada é o único caminho.
static func _abrir_entradas(main: Node) -> void:
	for it in main.coleta.itens:
		if it["tipo"] != "madeira" or it["refs"].is_empty():
			continue
		var p := Vector2(it["pos"].x, it["pos"].z)
		for e in main.exploracao.entradas:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, e[0], e[1])) > Pedras.LIVRE_TRILHA:
				continue
			for r in it["refs"]:
				var t: Transform3D = r[2]
				(r[0] as MultiMesh).set_instance_transform(int(r[1]), Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin))
			# sai também da coleta: não dá recurso nem volta
			it["golpes"] = 0
			it["refs"] = []
			if it["col"] != null:
				it["col"].queue_free()
				it["col"] = null
			break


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
