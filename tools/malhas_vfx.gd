## Malhas dos efeitos 3D (scripts/vfx_malhas.gd): pedras, cristais, lajes, sinos… facetadas, feitas por conta.
##   godot --headless --path . -s tools/malhas_vfx.gd        (antes: python3 tools/texturas_vfx.py, que sorteia as lajes)
## Grava assets/efeitos/malhas/*.res. Sempre o mesmo resultado (semente fixa).
## O que cada vértice leva, para os shaders vfx_*.gdshader:
##   COLOR.r distância até a quina da face (0 na quina: é onde a pedra fica mais clara) · COLOR.g sorteio da face ·
##   COLOR.b altura na peça (0 pé, 1 ponta) · COLOR.a sorteio da peça · CUSTOM0 pivô da laje (xyz) e sorteio dela
extends SceneTree

const DIR := "res://assets/efeitos/malhas/"
var rng := RandomNumberGenerator.new()


class Molde:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var piv := PackedFloat32Array()

	func tri(a: Array, b: Array, d: Array, pivo: Color) -> void:
		for k in [a, b, d]:
			v.append(k[0])
			n.append(k[1])
			c.append(k[2])
			uv.append(k[3] if k.size() > 3 else Vector2.ZERO)
			piv.append_array([pivo.r, pivo.g, pivo.b, pivo.a])

	func malha(com_pivo: bool) -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		var fmt := 0
		if com_pivo:
			a[Mesh.ARRAY_CUSTOM0] = piv
			fmt = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		var st := SurfaceTool.new()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, fmt)
		if com_pivo:
			return m
		# junta vértices iguais (o arquivo cai para um terço)
		st.create_from(m, 0)
		st.index()
		return st.commit()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	rng.seed = 26122026
	for i in 4:
		_gravar("espinho_%d" % i, _espinho(i))
	for i in 3:
		_gravar("cristal_%d" % i, _cristal(i))
	for i in 3:
		_gravar("lasca_%d" % i, _lasca(i))
	_gravar("pedregulho", _pedregulho())
	_gravar("bloco", _bloco())
	_gravar("lajes", _lajes())
	_gravar("tambor", _tambor())
	_gravar("placa", _placa())
	_gravar("chapa", _chapa())
	_gravar("sino", _torno([Vector2(0.0, 0.99), Vector2(0.13, 0.985), Vector2(0.2, 0.94), Vector2(0.225, 0.86), Vector2(0.22, 0.66), Vector2(0.245, 0.48), Vector2(0.3, 0.3),
			Vector2(0.385, 0.14), Vector2(0.47, 0.03), Vector2(0.5, 0.0), Vector2(0.455, -0.02), Vector2(0.36, 0.1), Vector2(0.27, 0.28), Vector2(0.2, 0.6), Vector2(0.0, 0.8)], 22, [6, 9]))
	_gravar("fuso", _torno([Vector2(0.0, 0.0), Vector2(0.03, 0.09), Vector2(0.062, 0.22), Vector2(0.1, 0.36), Vector2(0.13, 0.42), Vector2(0.118, 0.45), Vector2(0.14, 0.49), Vector2(0.125, 0.52),
			Vector2(0.142, 0.56), Vector2(0.12, 0.59), Vector2(0.128, 0.63), Vector2(0.075, 0.7), Vector2(0.038, 0.8), Vector2(0.034, 0.93), Vector2(0.06, 0.96), Vector2(0.045, 1.0), Vector2(0.0, 1.01)], 12, [4, 6, 8, 10, 14]))
	_gravar("gota", _gota())
	_gravar("garra", _garra())
	for i in 3:
		_gravar("caco_%d" % i, _caco(i))
	_gravar("aro", _aro())
	_gravar("ponte", _ponte())
	quit()


func _gravar(nome: String, m: ArrayMesh) -> void:
	var tris := m.surface_get_array_index_len(0) / 3 if m.surface_get_array_index_len(0) > 0 else m.surface_get_array_len(0) / 3
	var e := ResourceSaver.save(m, DIR + nome + ".res", ResourceSaver.FLAG_COMPRESS)
	print("%-12s %5d triângulos  %s  %s" % [nome, tris, m.get_aabb(), "ok" if e == OK else "ERRO %d" % e])


# ---------------------------------------------------------------- poliedro por planos

## Corpo convexo cortado por `planos` (normal para fora). `alt0`/`alt1`: alturas do pé e da ponta (COLOR.b).
func _poliedro(mol: Molde, planos: Array[Plane], alt0: float, alt1: float, centro := Vector3.ZERO, pivo := Color(0, 0, 0, 0), sorte := -1.0) -> void:
	var pts := Geometry3D.compute_convex_mesh_points(planos)
	var peca := rng.randf() if sorte < 0.0 else sorte
	for pl: Plane in planos:
		var face: Array[Vector3] = []
		for p in pts:
			if absf(pl.distance_to(p)) < 0.0004:
				var novo := true
				for q in face:
					if q.distance_to(p) < 0.0006:
						novo = false
				if novo:
					face.append(p)
		if face.size() < 3:
			continue
		var meio := Vector3.ZERO
		for p in face:
			meio += p
		meio /= face.size()
		var ex := (face[0] - meio).normalized()
		var ey := pl.normal.cross(ex)
		face.sort_custom(func(a, b): return atan2((a - meio).dot(ey), (a - meio).dot(ex)) < atan2((b - meio).dot(ey), (b - meio).dot(ex)))
		var quina := INF
		for i in face.size():
			var a := face[i]
			var b := face[(i + 1) % face.size()]
			quina = minf(quina, Geometry3D.get_closest_point_to_segment(meio, a, b).distance_to(meio))
		var sf := rng.randf()
		var cor := func(p: Vector3, d: float) -> Color:
			return Color(clampf(d, 0.0, 1.0), sf, clampf(inverse_lerp(alt0, alt1, p.y), 0.0, 1.0), peca)
		for i in face.size():
			var a := face[i]
			var b := face[(i + 1) % face.size()]
			if (b - a).cross(meio - a).length() < 1e-7:
				continue
			# a Godot mostra a face com os vértices no sentido do relógio
			mol.tri([meio + centro, pl.normal, cor.call(meio, quina)], [b + centro, pl.normal, cor.call(b, 0.0)], [a + centro, pl.normal, cor.call(a, 0.0)], pivo)


## Lado inclinado: passa a `raio` do eixo na altura 0 e fecha `fecha` rad para dentro.
func _lado(a: float, raio: float, fecha: float) -> Plane:
	var nn := Vector3(cos(a) * cos(fecha), sin(fecha), sin(a) * cos(fecha))
	return Plane(nn, raio * cos(fecha))


# ---------------------------------------------------------------- peças

## Pedra pontuda, 1 m de altura do chão à ponta e mais 0,35 enterrada, largura ~0,55: uma lasca alta e duas ou três
## menores grudadas no pé, cada uma tombada para o seu lado.
func _espinho(tipo: int) -> ArrayMesh:
	var mol := Molde.new()
	var g := rng.randf() * TAU
	_lasca_em_pe(mol, Vector3.ZERO, Vector3(rng.randf_range(-0.05, 0.05), 1.0, rng.randf_range(-0.05, 0.05)), 0.21, [6, 5, 7, 5][tipo])
	var filhas: int = [2, 3, 2, 3][tipo]
	for i in filhas:
		var a := g + TAU * (i + rng.randf_range(-0.2, 0.2)) / filhas
		var d := Vector3(cos(a), 0, sin(a))
		var alt := rng.randf_range(0.32, 0.66)
		_lasca_em_pe(mol, d * rng.randf_range(0.1, 0.16), d * (0.13 + alt * rng.randf_range(0.18, 0.42)) + Vector3.UP * alt, rng.randf_range(0.11, 0.15), rng.randi_range(4, 6))
	return mol.malha(false)


## Uma lasca convexa do pé (enterrado) até `ponta`, com a beira de cima cortada torta.
func _lasca_em_pe(mol: Molde, pe: Vector3, ponta: Vector3, raio: float, lados: int) -> void:
	var eixo := (ponta - pe).normalized()
	var comp := pe.distance_to(ponta)
	var x := eixo.cross(Vector3.BACK if absf(eixo.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(eixo)
	var pl: Array[Plane] = [Plane(Vector3.DOWN, 0.35)]
	var g := rng.randf() * TAU
	for i in lados:
		var a := g + TAU * (i + rng.randf_range(-0.24, 0.24)) / lados
		var d := x * cos(a) + z * sin(a)
		# lado de baixo quase em pé e, a partir de uma altura sorteada, a água que fecha na ponta
		var r := raio * rng.randf_range(0.82, 1.18)
		var f0 := rng.randf_range(0.02, 0.1)
		var n0 := (d * cos(f0) + eixo * sin(f0)).normalized()
		pl.append(Plane(n0, (pe + d * r).dot(n0)))
		var h := comp * rng.randf_range(0.18, 0.5)
		var r1 := r - h * tan(f0)
		var p1 := pe + d * r1 + eixo * h
		var t1 := ponta + d * 0.012
		var ao_longo := (t1 - p1).normalized()
		var n1 := (d - ao_longo * d.dot(ao_longo)).normalized()
		pl.append(Plane(n1, p1.dot(n1)))
	# a ponta lascada
	var ap := rng.randf() * TAU
	var nt := (eixo * 0.6 + (x * cos(ap) + z * sin(ap)) * 0.8).normalized()
	pl.append(Plane(nt, (ponta - eixo * comp * 0.035).dot(nt)))
	_poliedro(mol, pl, 0.0, 1.0)


## Cristal: seis lados quase em pé e a ponta cortada torta. 1 m de altura, 0,35 enterrado.
func _cristal(tipo: int) -> ArrayMesh:
	var mol := Molde.new()
	var pl: Array[Plane] = [Plane(Vector3.DOWN, 0.35)]
	var g := rng.randf() * TAU
	var fino: float = [0.15, 0.12, 0.18][tipo]
	for i in 6:
		var a := g + TAU * (i + rng.randf_range(-0.12, 0.12)) / 6.0
		pl.append(_lado(a, fino * rng.randf_range(0.86, 1.14), -rng.randf_range(0.02, 0.09)))
	for i in 6:
		var a := g + TAU * (i + rng.randf_range(-0.1, 0.1)) / 6.0
		var f := rng.randf_range(0.32, 0.5)
		var topo := Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(0.98, 1.06), rng.randf_range(-0.03, 0.03))
		var nn := Vector3(cos(a) * cos(f), sin(f), sin(a) * cos(f))
		pl.append(Plane(nn, topo.dot(nn)))
	_poliedro(mol, pl, 0.0, 1.0)
	return mol.malha(false)


## Pedaço solto, ~1 m de ponta a ponta.
func _lasca(tipo: int) -> ArrayMesh:
	var mol := Molde.new()
	var pl: Array[Plane] = []
	var esc: Vector3 = [Vector3(1, 1, 1), Vector3(1.0, 0.55, 0.8), Vector3(0.6, 0.45, 1.15)][tipo]
	for i in 11:
		var y := 1.0 - 2.0 * (i + 0.5) / 11.0
		var a := i * 2.39996 + rng.randf_range(-0.4, 0.4)
		var q := sqrt(maxf(0.0, 1.0 - y * y))
		var nn := Vector3(q * cos(a), y, q * sin(a))
		var ponto := nn * esc * rng.randf_range(0.36, 0.52)
		nn = (nn / esc).normalized()
		pl.append(Plane(nn, ponto.dot(nn)))
	_poliedro(mol, pl, -0.5, 0.5)
	return mol.malha(false)


## Pedregulho para arremessar e rolar: ~1 m de raio, poucas faces grandes e tortas e muitas lascas pequenas (faces do
## mesmo tamanho viram bola de futebol).
func _pedregulho() -> ArrayMesh:
	var mol := Molde.new()
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var pl: Array[Plane] = []
	var grandes: Array[Vector3] = []
	while grandes.size() < 9:
		var nn := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
		var longe := true
		for g in grandes:
			longe = longe and nn.angle_to(g) > 0.62
		if longe:
			grandes.append(nn)
			pl.append(Plane(nn, r.randf_range(0.6, 0.88)))
	for i in 60:
		var y := 1.0 - 2.0 * (i + 0.5) / 60.0
		var a := i * 2.39996 + r.randf_range(-0.5, 0.5)
		var q := sqrt(maxf(0.0, 1.0 - y * y))
		pl.append(Plane(Vector3(q * cos(a), y, q * sin(a)).normalized(), r.randf_range(0.93, 1.14)))
	_poliedro(mol, pl, -1.0, 1.0)
	return mol.malha(false)


## Bloco lavrado (cantaria da Ruína): quinas chanfradas e lascadas, 1 m de lado.
func _bloco() -> ArrayMesh:
	var mol := Molde.new()
	var pl: Array[Plane] = []
	for e: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		pl.append(Plane(e, 0.5))
		pl.append(Plane(-e, 0.5))
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				var s: int = absi(x) + absi(y) + absi(z)
				if s < 2:
					continue
				var nn := Vector3(x, y, z).normalized()
				var canto := (Vector3(x, y, z) * 0.5).dot(nn)
				pl.append(Plane(nn, canto - (rng.randf_range(0.03, 0.05) if s == 2 else rng.randf_range(0.07, 0.19))))
	_poliedro(mol, pl, -0.5, 0.5)
	return mol.malha(false)


## Chão quebrado: as lajes de lajes.json (raio 1), com pivô próprio para o shader levantar cada uma.
## Espessura 1 (o shader escala: x e z pelo raio, y pela grossura em metros).
func _lajes() -> ArrayMesh:
	var dados: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "lajes.json"))
	var mol := Molde.new()
	for ped in dados["pedacos"]:
		var c := Vector2(ped["centro"][0], ped["centro"][1])
		var pts: Array = []
		for p in ped["pontos"]:
			pts.append(Vector2(p[0], p[1]))
		var pl: Array[Plane] = [Plane(Vector3.UP, 0.0), Plane(Vector3.DOWN, 1.0)]
		for i in pts.size():
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % pts.size()]
			var lado := (b - a).orthogonal().normalized()
			if lado.dot((a + b) * 0.5 - c) < 0.0:
				lado = -lado
			var nn := Vector3(lado.x, 0.0, lado.y)
			# quebrado para dentro embaixo, e uma folga em volta
			nn = (nn + Vector3.DOWN * rng.randf_range(0.02, 0.09)).normalized()
			var p3 := Vector3(a.x - c.x, 0.0, a.y - c.y)
			pl.append(Plane(nn, p3.dot(nn) - 0.006))
		_poliedro(mol, pl, -1.0, 0.0, Vector3(c.x, 0.0, c.y), Color(c.x, 0.0, c.y, rng.randf()), rng.randf())
	return mol.malha(true)


## Gomo de coluna (cantaria): dez lados, quinas chanfradas e uma lasca faltando. Pé em y = 0, 1 m de altura e de grossura.
func _tambor() -> ArrayMesh:
	var mol := Molde.new()
	var pl: Array[Plane] = [Plane(Vector3.UP, 1.0), Plane(Vector3.DOWN, 0.0)]
	for i in 10:
		var a := TAU * i / 10.0
		var d := Vector3(cos(a), 0, sin(a))
		pl.append(Plane(d, 0.5 * rng.randf_range(0.97, 1.0)))
		for y: float in [1.0, -1.0]:
			var nn := (d + Vector3.UP * y).normalized()
			pl.append(Plane(nn, (d * 0.5 + Vector3.UP * maxf(0.0, y)).dot(nn) - rng.randf_range(0.03, 0.06)))
	for i in 2:
		var a := rng.randf() * TAU
		var nn := (Vector3(cos(a), 0, sin(a)) + Vector3.UP * rng.randf_range(0.5, 1.1)).normalized()
		pl.append(Plane(nn, (Vector3(cos(a), 0, sin(a)) * 0.5 + Vector3.UP).dot(nn) - rng.randf_range(0.14, 0.24)))
	_poliedro(mol, pl, 0.0, 1.0)
	return mol.malha(false)


## Laje lavrada em pé: 1,25 de largura (x), 1 de altura (pé em y = 0) e 0,24 de grossura (z), um canto quebrado.
func _placa() -> ArrayMesh:
	var mol := Molde.new()
	var m := Vector3(0.625, 0.5, 0.12)
	var pl: Array[Plane] = []
	for e: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
		for sg: float in [1.0, -1.0]:
			pl.append(Plane(e * sg, (e * m).length() + (e.y * 0.5 * sg)))
	for x: float in [-1.0, 0.0, 1.0]:
		for y: float in [-1.0, 0.0, 1.0]:
			for z: float in [-1.0, 0.0, 1.0]:
				if absf(x) + absf(y) + absf(z) < 2.0:
					continue
				var nn := Vector3(x, y, z).normalized()
				var canto := (Vector3(x, y, z) * m + Vector3(0, 0.5, 0)).dot(nn)
				pl.append(Plane(nn, canto - rng.randf_range(0.015, 0.035)))
	var q := Vector3(0.7, 1.0, 0.0).normalized()
	pl.append(Plane(q, Vector3(0.625, 1.0, 0.0).dot(q) - 0.13))
	_poliedro(mol, pl, 0.0, 1.0)
	return mol.malha(false)


## Caco em pé: 1 de largura (x), 1 de altura (pé em y = 0), fino em cima e com a ponta fora do meio. Feito para muros de gelo.
func _caco(i: int) -> ArrayMesh:
	var mol := Molde.new()
	var pl: Array[Plane] = [Plane(Vector3.DOWN, 0.0)]
	for sg: float in [1.0, -1.0]:
		var lado := Vector3(sg, [0.1, 0.16, 0.06][i], 0.0).normalized()
		pl.append(Plane(lado, lado.dot(Vector3(0.5 * sg, 0.12, 0.0))))
		var cara := Vector3([0.1, -0.14, 0.05][i] * sg, 0.11, sg).normalized()
		pl.append(Plane(cara, cara.dot(Vector3(0.0, 0.0, 0.14 * sg))))
		# chanfro das quinas em pé: a face não sai lisa de ponta a ponta
		for x: float in [-1.0, 1.0]:
			var q := Vector3(0.62 * x, 0.1, sg).normalized()
			pl.append(Plane(q, q.dot(Vector3(0.3 * x, 0.2, 0.125 * sg)) - rng.randf_range(0.0, 0.012)))
	var ponta := Vector3([0.14, -0.2, 0.05][i], 1.0, 0.0)
	for c: Vector3 in [Vector3(0.92, 0.6, 0.12), Vector3(-0.72, 0.8, -0.1), Vector3(0.3, 0.8, 0.55), Vector3(-0.2, 0.8, -0.6)]:
		var nn := Vector3(c.x * (1.0 if i != 1 else -1.0), c.y, c.z).normalized()
		pl.append(Plane(nn, nn.dot(ponta)))
	_poliedro(mol, pl, 0.0, 1.0)
	return mol.malha(false)


## Chapa de ferro torta, 1 × 1 m (x, y com o pé em 0), com rebites nos cantos.
func _chapa() -> ArrayMesh:
	var mol := Molde.new()
	var n := 4
	var pt := func(i: int, j: int, z: float) -> Vector3:
		var x := float(i) / n - 0.5
		var y := float(j) / n
		var torto: float = 0.0 if j < n else [0.05, -0.09, 0.03, -0.05, 0.07][i]
		return Vector3(x, y + torto, z + 0.16 * (y - 0.5) * (y - 0.5) - 0.1 * x * x + 0.05 * sin(x * 9.0 + y * 5.0))
	for lado: float in [1.0, -1.0]:
		for i in n:
			for j in n:
				var a: Vector3 = pt.call(i, j, 0.03 * lado)
				var b: Vector3 = pt.call(i + 1, j, 0.03 * lado)
				var c: Vector3 = pt.call(i + 1, j + 1, 0.03 * lado)
				var d: Vector3 = pt.call(i, j + 1, 0.03 * lado)
				for tr in [[a, b, c], [a, c, d]]:
					var nn: Vector3 = ((tr[1] - tr[0]) as Vector3).cross(tr[2] - tr[0]).normalized() * lado
					var ks: Array = []
					for p: Vector3 in tr:
						ks.append([p, nn, Color(minf(0.5 - absf(p.x), minf(p.y, 1.0 - p.y)) * 1.2, 0.5, clampf(p.y, 0, 1), 0.4)])
					if lado > 0.0:
						mol.tri(ks[0], ks[2], ks[1], Color(0, 0, 0, 0))
					else:
						mol.tri(ks[0], ks[1], ks[2], Color(0, 0, 0, 0))
	for x: float in [-0.36, 0.36]:
		for y: float in [0.16, 0.5, 0.84]:
			var pl: Array[Plane] = []
			for e: Vector3 in [Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
				pl.append(Plane(e, 0.055))
				pl.append(Plane(-e, 0.055))
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					var nn := Vector3(sx, sy, 0).normalized()
					pl.append(Plane(nn, 0.06))
			_poliedro(mol, pl, -0.05, 0.05, Vector3(x, y, 0.16 * (y - 0.5) * (y - 0.5) - 0.1 * x * x))
	return mol.malha(false)


## Peça de torno (sino, fuso): `perfil` de (raio, altura) girado em `lados`. `aros`: pontos do perfil que são quina gasta.
func _torno(perfil: Array, lados: int, aros: Array) -> ArrayMesh:
	var mol := Molde.new()
	var fora: Array[Vector2] = []
	for i in perfil.size():
		var a: Vector2 = perfil[maxi(0, i - 1)]
		var b: Vector2 = perfil[mini(perfil.size() - 1, i + 1)]
		fora.append(Vector2(a.y - b.y, b.x - a.x).normalized())
	var pt := func(i: int, k: int) -> Array:
		var an := TAU * k / lados
		var p: Vector2 = perfil[i]
		var nn := fora[i]
		return [Vector3(cos(an) * p.x, p.y, sin(an) * p.x), Vector3(cos(an) * nn.x, nn.y, sin(an) * nn.x).normalized(), Color(0.0 if i in aros else 0.2, 0.5, clampf(p.y, 0.0, 1.0), 0.3)]
	for i in perfil.size() - 1:
		for k in lados:
			var a: Array = pt.call(i, k)
			var b: Array = pt.call(i, k + 1)
			var c: Array = pt.call(i + 1, k + 1)
			var d: Array = pt.call(i + 1, k)
			# o perfil do sino desce e o do fuso sobe: a face olha sempre para fora
			var frente := ((b[0] - a[0]) as Vector3).cross(c[0] - a[0]) if perfil[i].x > 0.001 else ((c[0] - a[0]) as Vector3).cross(d[0] - a[0])
			var vira := frente.dot(a[1] + c[1]) > 0.0
			for tr in [[a, b, c], [a, c, d]]:
				if ((tr[1][0] - tr[0][0]) as Vector3).cross(tr[2][0] - tr[0][0]).length() < 1e-7:
					continue
				if vira:
					mol.tri(tr[0], tr[2], tr[1], Color(0, 0, 0, 0))
				else:
					mol.tri(tr[0], tr[1], tr[2], Color(0, 0, 0, 0))
	return mol.malha(false)


## Bola mole (lodo, tinta): 1 m de diâmetro, amassada, normais lisas.
func _gota() -> ArrayMesh:
	var mol := Molde.new()
	var nu := 16
	var nv := 10
	var pt := func(i: int, j: int) -> Array:
		var a := TAU * i / nu
		var b := PI * j / nv
		var d := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
		var r := 0.5 * (1.0 + 0.09 * sin(d.x * 5.0 + 1.0) * cos(d.z * 4.0) + 0.07 * sin(d.y * 6.0 + d.x * 3.0))
		return [d * r, d, Color(0.3, 0.5, 0.5 + 0.5 * d.y, 0.4)]
	for j in nv:
		for i in nu:
			var a: Array = pt.call(i, j)
			var b: Array = pt.call(i + 1, j)
			var c: Array = pt.call(i + 1, j + 1)
			var d: Array = pt.call(i, j + 1)
			if j > 0:
				mol.tri(a, c, b, Color(0, 0, 0, 0))
			if j < nv - 1:
				mol.tri(a, d, c, Color(0, 0, 0, 0))
	return mol.malha(false)


## Garra curva (dedos das mãos de sombra): sobe 1 m do chão e verga para +x, grossa no pé e em ponta em cima.
func _garra() -> ArrayMesh:
	var mol := Molde.new()
	var n := 10
	var lados := 7
	var eixo := func(k: float) -> Vector3:
		return Vector3(-0.16 * sin(k * PI) + 0.42 * pow(k, 2.4), k * (1.0 - 0.12 * k), 0.0)
	var pt := func(i: int, l: int) -> Array:
		var k := float(i) / n
		var p: Vector3 = eixo.call(k)
		var t: Vector3 = ((eixo.call(minf(1.0, k + 0.02)) as Vector3) - (eixo.call(maxf(0.0, k - 0.02)) as Vector3)).normalized()
		var lado := Vector3.BACK
		var cima := lado.cross(t).normalized()
		var a := TAU * l / lados
		var d := cima * cos(a) + lado * sin(a)
		var junta := 1.0 + 0.16 * (exp(-pow((k - 0.38) * 14.0, 2.0)) + exp(-pow((k - 0.68) * 16.0, 2.0)))
		return [p + d * (0.1 * pow(1.0 - k, 0.75) + 0.002) * junta, d, Color(0.02 if l % 2 == 0 else 0.2, 0.5, k, 0.3)]
	for i in n:
		for l in lados:
			var a: Array = pt.call(i, l)
			var b: Array = pt.call(i, l + 1)
			var c: Array = pt.call(i + 1, l + 1)
			var d: Array = pt.call(i + 1, l)
			mol.tri(a, b, c, Color(0, 0, 0, 0))
			mol.tri(a, c, d, Color(0, 0, 0, 0))
	return mol.malha(false)


## Beiço de sino em 12 gomos, de raio 1. A forma sai do shader `aro`: UV = (volta, meio do gomo), UV2 = seção (fora, cima) em espessuras.
## O corte de cada gomo é torto, e o do vizinho é o mesmo: inteiro, não se vê emenda.
func _aro() -> ArrayMesh:
	var secao: Array[Vector2] = [Vector2(-0.42, -0.5), Vector2(0.38, -0.5), Vector2(0.62, -0.24), Vector2(0.3, 0.12), Vector2(0.08, 0.62), Vector2(-0.2, 0.66), Vector2(-0.4, 0.1)]
	var gomos := 12
	var passos := 4
	var corte: Array = []
	for g in gomos:
		var c: Array[float] = []
		for k in secao.size():
			c.append(rng.randf_range(-0.045, 0.045))
		corte.append(c)
	var v := PackedVector3Array()
	var cor := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var poe := func(a: float, meio: float, q: Vector2, sorte: float, quina: float) -> void:
		v.append(Vector3(cos(a) * (1.0 + q.x * 0.12), q.y * 0.12, sin(a) * (1.0 + q.x * 0.12)))
		cor.append(Color(quina, sorte, clampf(q.y + 0.5, 0.0, 1.0), 0.3))
		uv.append(Vector2(a / TAU, meio))
		uv2.append(q)
	for g in gomos:
		var meio := (g + 0.5) / gomos
		var sorte := rng.randf()
		var ang := func(p: int, k: int) -> float:
			var a := TAU * (g + float(p) / passos) / gomos
			if p == 0:
				a += corte[g][k]
			elif p == passos:
				a += corte[(g + 1) % gomos][k]
			return a
		for p in passos:
			for k in secao.size():
				var k2 := (k + 1) % secao.size()
				var q := [[ang.call(p, k), secao[k]], [ang.call(p + 1, k), secao[k]], [ang.call(p + 1, k2), secao[k2]], [ang.call(p, k2), secao[k2]]]
				for i: int in [0, 1, 2, 0, 2, 3]:
					poe.call(q[i][0], meio, q[i][1], sorte, 0.0 if k in [1, 2] else 0.22)
		for ponta in 2:
			var p := ponta * passos
			for k in range(1, secao.size() - 1):
				var tr := [0, k, k + 1] if ponta == 1 else [0, k + 1, k]
				for i: int in tr:
					poe.call(ang.call(p, i), meio, secao[i], sorte, 0.1)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = cor
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


# ---------------------------------------------------------------- ponte do colosso

## Um gomo da ponte (scripts/ponte_magica.gd): calçada de lajes enormes e tortas que corre para -z e emenda com outro gomo
## igual. O tampo fica em y = 0; cada bloco desce PONTE_FUNDO m. Na beira, entulho mais baixo e tombado e dois marcos.
##   COLOR.r distância até a beira do tampo (m / 2) · g sorteio da face · b 1 = lado que dá para uma fresta · a sorteio da laje
##   UV.x 0 tampo, 0,5 quina lascada, 1 lado · UV.y 0 calçada, 0,5 entulho, 1 marco · CUSTOM0 pivô (x, y do tampo, z) e sorteio da laje
const PONTE_GOMO := 24.0
const PONTE_MEIA := 5.0
const PONTE_FUNDO := 3.4

func _ponte() -> ArrayMesh:
	var mol := Molde.new()
	# pontos em fileiras tortas; alguns faltam, e a laje vizinha toma o lugar (umas ficam bem maiores que outras)
	var filas := 8
	var passo := PONTE_GOMO / filas
	var sitios: Array[Vector2] = []
	var fora: Array[Vector2] = []
	for r in filas:
		var n: int = 3 if r % 2 == 0 else 4
		var u := (r + 0.5) * passo
		var fila: Array[Vector2] = []
		for i in n:
			if i > 0 and i < n - 1 and rng.randf() < 0.2:
				continue
			fila.append(Vector2((i - (n - 1) * 0.5) * 2.0 * PONTE_MEIA / n + rng.randf_range(-0.55, 0.55), u + rng.randf_range(-0.75, 0.75)))
		sitios.append_array(fila)
		# o espelho dos dois da ponta corta a beira, cada um num ângulo e numa largura
		for k: int in [0, fila.size() - 1]:
			var p := fila[k]
			var beira := (PONTE_MEIA + rng.randf_range(-0.45, 0.6)) * signf(p.x)
			fora.append(Vector2(2.0 * beira - p.x, p.y + rng.randf_range(-0.9, 0.9)))
	for i in sitios.size():
		var c := sitios[i]
		var pol: Array = []
		for q: Vector2 in [Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]:
			pol.append([Vector2(q.x, c.y + q.y), false])
		for volta: float in [-PONTE_GOMO, 0.0, PONTE_GOMO]:
			for j in sitios.size():
				if j != i or volta != 0.0:
					pol = _aparar(pol, c, sitios[j] + Vector2(0, volta), true)
			for q in fora:
				pol = _aparar(pol, c, q + Vector2(0, volta), false)
		var s := rng.randf()
		_laje_da_ponte(mol, pol, Vector3(c.x, 0.0, -c.y), s, 0.0, 0.0, Vector2.ZERO)
	# entulho da beira: blocos menores que ficaram mais baixos, tombados para fora
	for i in 11:
		var lado := 1.0 if i % 2 == 0 else -1.0
		var u := (i + rng.randf_range(0.15, 0.85)) * PONTE_GOMO / 11.0
		var raio := rng.randf_range(0.55, 1.15)
		var c := Vector2(lado * (PONTE_MEIA + 0.75 + raio * 0.7), u)
		_laje_da_ponte(mol, _pedra_solta(c, raio), Vector3(c.x, -rng.randf_range(0.45, 0.95), -c.y), rng.randf(), 1.0, 0.0,
				Vector2(rng.randf_range(-0.2, 0.2), -lado * rng.randf_range(0.08, 0.3)))
	# marcos: um de cada lado, quebrados no alto e pendendo para fora
	for i in 2:
		var lado := 1.0 if i == 0 else -1.0
		var c := Vector2(lado * (PONTE_MEIA + 1.05), PONTE_GOMO * (0.27 + 0.5 * i))
		_laje_da_ponte(mol, _pedra_solta(c, 0.72), Vector3(c.x, 0.0, -c.y), rng.randf(), 2.0, rng.randf_range(1.9, 2.5),
				Vector2(rng.randf_range(-0.07, 0.07), -lado * rng.randf_range(0.07, 0.13)))
	return mol.malha(true)


## Corta o polígono `pol` ([[ponto, a aresta que sai dele dá para uma fresta?], ...]) pela metade do caminho entre `c` e `outro`.
func _aparar(pol: Array, c: Vector2, outro: Vector2, fresta: bool) -> Array:
	var n := (outro - c).normalized()
	var p0 := (c + outro) * 0.5
	var r := []
	for i in pol.size():
		var a: Array = pol[i]
		var b: Array = pol[(i + 1) % pol.size()]
		var da := ((a[0] as Vector2) - p0).dot(n)
		var db := ((b[0] as Vector2) - p0).dot(n)
		if da <= 0.0:
			r.append(a)
			if db > 0.0:
				r.append([(a[0] as Vector2).lerp(b[0], da / (da - db)), fresta])
		elif db <= 0.0:
			r.append([(a[0] as Vector2).lerp(b[0], da / (da - db)), a[1]])
	return r


func _pedra_solta(c: Vector2, raio: float) -> Array:
	var pol := []
	var n := rng.randi_range(5, 6)
	var g := rng.randf() * TAU
	for i in n:
		var a := g + TAU * (i + rng.randf_range(-0.22, 0.22)) / n
		pol.append([c + Vector2(cos(a), sin(a)) * raio * rng.randf_range(0.82, 1.15), false])
	return pol


## Um bloco: tampo, quina lascada e lados quebrados até o fundo. `pol` em (x, u); `alto` põe o tampo acima da calçada (marco),
## com o topo cortado torto; `tomba` (rad, em x e em z) inclina em volta do pivô.
func _laje_da_ponte(mol: Molde, pol: Array, pivo: Vector3, sorte: float, tipo: float, alto: float, tomba: Vector2) -> void:
	var calcada := tipo == 0.0
	# afasta cada aresta para dentro (a fresta) e junta os cantos de novo
	var linhas := []
	for i in pol.size():
		var a: Vector2 = pol[i][0]
		var b: Vector2 = pol[(i + 1) % pol.size()][0]
		if a.distance_to(b) < 0.05:
			continue
		var d := (b - a).normalized()
		var dentro := Vector2(-d.y, d.x)
		if dentro.dot(Vector2(pivo.x, -pivo.z) - a) < 0.0:
			dentro = -dentro
		linhas.append([a + dentro * (rng.randf_range(0.05, 0.12) if calcada else 0.0), d, pol[i][1]])
	var cantos := []
	for i in linhas.size():
		var l0: Array = linhas[(i - 1 + linhas.size()) % linhas.size()]
		var l1: Array = linhas[i]
		var x = Geometry2D.line_intersects_line(l0[0], l0[1], l1[0], l1[1])
		cantos.append([x if x != null else l1[0], l1[2]])
	# cantos lascados e arestas que não são de régua
	var centro := Vector2.ZERO
	for k in cantos:
		centro += k[0]
	centro /= cantos.size()
	var roda := []
	for i in cantos.size():
		var ant: Vector2 = cantos[(i - 1 + cantos.size()) % cantos.size()][0]
		var p: Vector2 = cantos[i][0]
		var prox: Vector2 = cantos[(i + 1) % cantos.size()][0]
		var antes: bool = cantos[(i - 1 + cantos.size()) % cantos.size()][1]
		var come := rng.randf_range(0.08, 0.26) if rng.randf() < 0.8 else rng.randf_range(0.3, 0.55)
		var ca := minf(come * rng.randf_range(0.6, 1.3), p.distance_to(ant) * 0.36)
		var cp := minf(come * rng.randf_range(0.6, 1.3), p.distance_to(prox) * 0.36)
		roda.append([p + (ant - p).normalized() * ca, antes and cantos[i][1]])
		var ini := p + (prox - p).normalized() * cp
		roda.append([ini, cantos[i][1]])
		var comp := p.distance_to(prox)
		var n := int(comp / 1.15)
		for k in range(1, n):
			var q := p.lerp(prox, (k + rng.randf_range(-0.22, 0.22)) / n)
			if q.distance_to(p) > cp + 0.2 and q.distance_to(prox) > comp * 0.36 + 0.1:
				roda.append([q + (centro - q).normalized() * rng.randf_range(0.0, 0.13), cantos[i][1]])
	# em sentido horário visto de cima (x para a direita, -z para cima): é o que a Godot mostra
	var area := 0.0
	for i in roda.size():
		area += (roda[i][0] as Vector2).cross(roda[(i + 1) % roda.size()][0])
	if area > 0.0:
		roda.reverse()
		var marcas := roda.map(func(k): return k[1])
		for i in roda.size():
			roda[i] = [roda[i][0], marcas[(i + 1) % roda.size()]]  # a aresta que sai agora é a que chegava
	var gira := Basis(Vector3.RIGHT, tomba.x) * Basis(Vector3.BACK, tomba.y)
	var corte := Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5)) if alto > 0.0 else Vector2(rng.randf_range(-0.008, 0.008), rng.randf_range(-0.008, 0.008))
	var ponto := func(q: Vector2, y: float, no_topo: bool) -> Vector3:
		var l := Vector3(q.x - pivo.x, y, -q.y - pivo.z)
		if no_topo:
			l.y += alto + l.x * corte.x + l.z * corte.y
		return pivo + gira * l
	var topo := []
	var quina := []
	var altura_q := []
	for i in roda.size():
		var p: Vector2 = roda[i][0]
		var a: Vector2 = roda[(i - 1 + roda.size()) % roda.size()][0]
		var b: Vector2 = roda[(i + 1) % roda.size()][0]
		var bis := ((p - a).normalized() + (p - b).normalized())
		var para := (centro - p).normalized()
		if bis.length() > 0.2:
			para = (-bis.normalized() if bis.dot(centro - p) < 0.0 else bis.normalized()).lerp(para, 0.4).normalized()
		var larg := rng.randf_range(0.07, 0.17)
		topo.append(p + para * larg)
		quina.append(p)
		altura_q.append(rng.randf_range(0.06, 0.2))
	var niveis: Array = [1.1, PONTE_FUNDO] if alto <= 0.0 else [-alto * 0.45, 1.2, PONTE_FUNDO]
	var baixo: Array = niveis.map(func(_n): return [])
	for i in roda.size():
		var p: Vector2 = roda[i][0]
		var para := (centro - p).normalized()
		for k in niveis.size():
			baixo[k].append([p + para * rng.randf_range(0.0, 0.1 + 0.07 * k), -float(niveis[k]) + (rng.randf_range(-0.25, 0.25) if k < niveis.size() - 1 else 0.0)])
	var piv := Color(pivo.x, pivo.y, pivo.z, sorte)
	# tampo em leque: a distância até a beira sai certa no meio e zero na borda
	var meio_d := INF
	for i in topo.size():
		meio_d = minf(meio_d, Geometry2D.get_closest_point_to_segment(centro, topo[i], topo[(i + 1) % topo.size()]).distance_to(centro))
	var sf := rng.randf()
	var m3: Vector3 = ponto.call(centro, 0.0, true)
	for i in topo.size():
		var a3: Vector3 = ponto.call(topo[i], 0.0, true)
		var b3: Vector3 = ponto.call(topo[(i + 1) % topo.size()], 0.0, true)
		_face(mol, [m3, a3, b3], [meio_d * 0.5, 0.0, 0.0], sf, 0.0, sorte, Vector2(0.0, tipo * 0.5), piv)
	for i in roda.size():
		var j := (i + 1) % roda.size()
		var fr := 1.0 if roda[i][1] and calcada else 0.0
		var t0: Vector3 = ponto.call(topo[i], 0.0, true)
		var t1: Vector3 = ponto.call(topo[j], 0.0, true)
		var q0: Vector3 = ponto.call(quina[i], -float(altura_q[i]), true)
		var q1: Vector3 = ponto.call(quina[j], -float(altura_q[j]), true)
		sf = rng.randf()
		_face(mol, [t0, q0, t1], [0.0, 0.05, 0.0], sf, fr, sorte, Vector2(0.5, tipo * 0.5), piv)
		_face(mol, [t1, q0, q1], [0.0, 0.05, 0.05], sf, fr, sorte, Vector2(0.5, tipo * 0.5), piv)
		var a0 := q0
		var a1 := q1
		for k in niveis.size():
			var b0: Vector3 = ponto.call(baixo[k][i][0], baixo[k][i][1], false)
			var b1: Vector3 = ponto.call(baixo[k][j][0], baixo[k][j][1], false)
			sf = rng.randf()
			_face(mol, [a0, b0, a1], [0.0, 0.5, 0.0], sf, fr, sorte, Vector2(1.0, tipo * 0.5), piv)
			_face(mol, [a1, b0, b1], [0.0, 0.5, 0.5], sf, fr, sorte, Vector2(1.0, tipo * 0.5), piv)
			a0 = b0
			a1 = b1


## Um triângulo de face chata (vértices no sentido do relógio visto de fora).
func _face(mol: Molde, p: Array, longe: Array, sorteio: float, fresta: float, laje: float, uv: Vector2, pivo: Color) -> void:
	var n: Vector3 = ((p[2] as Vector3) - p[0]).cross((p[1] as Vector3) - p[0]).normalized()
	var v := []
	for k in 3:
		v.append([p[k], n, Color(clampf(longe[k], 0.0, 1.0), sorteio, fresta, laje), uv])
	mol.tri(v[0], v[1], v[2], pivo)
