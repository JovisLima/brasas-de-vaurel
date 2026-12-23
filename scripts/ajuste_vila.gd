## Partidas salvas antes de a vila crescer (muralha a 20 m do sino, em vez de main.MURO_RAIO): leva o que
## foi salvo perto da muralha antiga para o lugar equivalente na vila de agora. Torres das bases vão para as
## bases novas; muros e armadilhas acompanham a muralha; o que cairia em cima do poço, de uma casa ou de
## uma banca vai para o lugar livre mais perto. Só mexe nos dados lidos, antes de main montar a temporada.
extends RefCounted

const Util = preload("res://scripts/util.gd")

const RAIO_ANTIGO := 20.0
## Bases de torre antigas: distância ao longo do eixo do portão e para o lado.
const BASE_ANTIGA := Vector2(17.2, 5.0)


static func converter(main, data: Dictionary) -> void:
	if float(data.get("vila_raio", RAIO_ANTIGO)) >= main.MURO_RAIO:
		return
	data["vila_raio"] = main.MURO_RAIO
	var postas: Array = []
	var resto: Array = []
	# as torres das bases primeiro: elas têm lugar certo
	for c in data.get("construcoes", []):
		var base := base_nova(main, Vector3(float(c["x"]), 0, float(c["z"]))) if String(c["tipo"]) == "torre" else Vector3.INF
		if base == Vector3.INF:
			resto.append(c)
			continue
		c["x"] = base.x
		c["z"] = base.z
		postas.append(base)
	for c in resto:
		var q := _livre_perto(main, Vector3(float(c["x"]), 0, float(c["z"])), postas)
		c["x"] = q.x
		c["z"] = q.z
		postas.append(q)
	var pos: Array = data.get("pos", [])
	if pos.size() == 2:
		var q := _livre_perto(main, Vector3(float(pos[0]), 0, float(pos[1])), postas)
		data["pos"] = [q.x, q.z]
	for d in data.get("inimigos", []):
		if d is Array and d.size() >= 4:
			var q := ponto(main, Vector3(float(d[1]), 0, float(d[2])))
			d[1] = q.x
			d[2] = q.z
	var col: Dictionary = data.get("colosso", {})
	if not col.is_empty():
		var q := ponto(main, Vector3(float(col["x"]), 0, float(col["z"])))
		col["x"] = q.x
		col["z"] = q.z


## A base de torre de agora no lugar da antiga em `p` (INF se `p` não era uma base).
static func base_nova(main, p: Vector3) -> Vector3:
	for ar in main.AREAS:
		var a := deg_to_rad(float(ar["angulo"]))
		var dir := Vector3(cos(a), 0, sin(a))
		var lado := dir.cross(Vector3.UP)
		for s in [-1.0, 1.0]:
			if Util.flat_dist(p, dir * BASE_ANTIGA.x + lado * BASE_ANTIGA.y * s) < 1.0:
				return main.lugar_base_torre(dir, s)
	return Vector3.INF


## O ponto equivalente: o miolo da vila não muda, a faixa da muralha vai para fora com ela e o terreno
## entre a muralha e a beira da chapada se aperta. Perto de um portão anda ao longo do eixo dele.
static func ponto(main, p: Vector3) -> Vector3:
	var r := Vector2(p.x, p.z).length()
	var cresce: float = main.MURO_RAIO - RAIO_ANTIGO
	var beira: float = main.PLATEAU_RADIUS - 2.0
	var d := 0.0
	if r < RAIO_ANTIGO + 2.0:
		d = cresce * clampf((r - 14.0) / 3.0, 0.0, 1.0)
	elif r < beira:
		d = cresce * (1.0 - (r - RAIO_ANTIGO - 2.0) / (beira - RAIO_ANTIGO - 2.0))
	if d <= 0.0:
		return p
	for ar in main.AREAS:
		var a := deg_to_rad(float(ar["angulo"]))
		var dir := Vector3(cos(a), 0, sin(a))
		if dir.dot(p) > 0.0 and absf(dir.cross(p).y) < 6.0:
			return p + dir * d
	return p + Vector3(p.x, 0, p.z).normalized() * d


## O ponto equivalente a `antigo` ou, se estiver ocupado, o livre mais perto do mesmo lado da muralha.
static func _livre_perto(main, antigo: Vector3, postas: Array) -> Vector3:
	var p := ponto(main, antigo)
	var dentro := Vector2(antigo.x, antigo.z).length() < RAIO_ANTIGO
	for k in 40:
		for j in (16 if k > 0 else 1):
			var q := p + Vector3(cos(TAU * j / 16.0), 0, sin(TAU * j / 16.0)) * 0.4 * k
			if dentro == (Vector2(q.x, q.z).length() < main.MURO_RAIO) and _livre(main, q, postas):
				return q
	return p


static func _livre(main, p: Vector3, postas: Array) -> bool:
	for q in postas:
		if Util.flat_dist(p, q) < 1.2:
			return false
	var r := Vector2(p.x, p.z).length()
	if r > main.PLATEAU_RADIUS:
		return true
	if absf(r - main.MURO_RAIO) < 1.3:
		return false
	if main.vila_arte.poco != null and Util.flat_dist(p, main.vila_arte.poco.position) < 2.6:
		return false
	for c in main.vila_arte.casas:
		if Util.flat_dist(p, c["pos"]) < main.vila_arte.raio_de(c) + 0.9:
			return false
	for k in main.resgates.PESSOAS:
		if Util.flat_dist(p, main.resgates.PESSOAS[k]["pos"]) < 1.8:
			return false
	return true
