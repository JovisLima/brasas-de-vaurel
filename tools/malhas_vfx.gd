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
