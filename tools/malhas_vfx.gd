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


## Pedregulho para arremessar: 1 m de raio, bem facetado.
func _pedregulho() -> ArrayMesh:
	var mol := Molde.new()
	var pl: Array[Plane] = []
	for i in 34:
		var y := 1.0 - 2.0 * (i + 0.5) / 34.0
		var a := i * 2.39996 + rng.randf_range(-0.35, 0.35)
		var q := sqrt(maxf(0.0, 1.0 - y * y))
		var nn := Vector3(q * cos(a), y + rng.randf_range(-0.1, 0.1), q * sin(a)).normalized()
		pl.append(Plane(nn, rng.randf_range(0.78, 0.98)))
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
