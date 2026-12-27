## Símbolos facetados que giram dentro das orbes (scripts/orbe_vfx.gd): estrela da XP, cristais, cubos de vidro,
## gota, pedra, carne, pele... Um só por tipo de coisa que cai no chão, montado por código uma vez e guardado.
## Medida: a bolha da orbe tem raio 1. A cor vai nos vértices (clara nas pontas, escura na base) e o desenho da
## aresta acesa no UV (0 = aresta, 0,5 = meio da face); quem pinta e gira é orbe_miolo.gdshader.
extends RefCounted

static var _prontas := {}


static func de(tipo: String) -> ArrayMesh:
	if not _prontas.has(tipo):
		_prontas[tipo] = _montar(tipo)
	return _prontas[tipo]


static func _montar(tipo: String) -> ArrayMesh:
	var o := Obra.new()
	match tipo:
		"xp":
			o.estrela(0.9, 0.58, Color(0.08, 0.5, 0.95), Color(0.78, 1.0, 1.0))
		"brasa":
			o.trio(Color(0.62, 0.07, 0.02), Color(1.0, 0.62, 0.16))
		"enxofre":
			o.trio(Color(0.66, 0.4, 0.02), Color(1.0, 0.95, 0.35))
		"cristal_eco":
			o.trio(Color(0.32, 0.14, 0.66), Color(0.88, 0.74, 1.0))
		"gelo":
			o.cubos(3, 0.0, Color(0.1, 0.32, 0.7), Color(0.82, 0.95, 1.0))
		"sal":
			o.cubos(3, 0.38, Color(0.62, 0.66, 0.78), Color(1.0, 1.0, 1.0))
		"cristal_sal":
			o.cubos(3, 0.2, Color(0.78, 0.36, 0.4), Color(1.0, 0.92, 0.9))
		"obsidiana":
			o.cristal(Vector3(0, -0.72, 0), Vector3(0.1, 1.0, 0.0), 1.45, 0.3, Color(0.05, 0.03, 0.1), Color(0.5, 0.32, 0.8))
		"ambar":
			o.torno([Vector2(0.0, 0.78), Vector2(0.13, 0.42), Vector2(0.38, 0.0), Vector2(0.44, -0.26), Vector2(0.28, -0.54), Vector2(0.0, -0.64)], 8, Color(0.8, 0.28, 0.02), Color(1.0, 0.8, 0.3))
		"seiva_lodo":
			o.torno([Vector2(0.0, 0.78), Vector2(0.13, 0.42), Vector2(0.38, 0.0), Vector2(0.44, -0.26), Vector2(0.28, -0.54), Vector2(0.0, -0.64)], 8, Color(0.16, 0.3, 0.05), Color(0.72, 0.9, 0.3))
		"lume":
			o.torno([Vector2(0.0, 0.95), Vector2(0.1, 0.5), Vector2(0.3, 0.08), Vector2(0.4, -0.25), Vector2(0.28, -0.52), Vector2(0.0, -0.62)], 7, Color(0.9, 0.9, 0.9), Color(1.0, 1.0, 1.0))
		"cinza":
			o.pedra(7, [Color(0.4, 0.38, 0.42), Color(0.62, 0.6, 0.64), Color(0.4, 0.38, 0.42), Color(0.62, 0.3, 1.0)], 0.56)
		"ferro":
			o.pedra(3, [Color(0.36, 0.34, 0.35), Color(0.5, 0.47, 0.46), Color(0.72, 0.3, 0.14)], 0.58)
		"pedra":
			o.pedra(5, [Color(0.46, 0.44, 0.42), Color(0.62, 0.59, 0.55), Color(0.54, 0.51, 0.48)], 0.58)
		"madeira":
			o.tora(Vector3(-0.16, -0.2, 0.0), 0.2, 1.05, 0.5)
			o.tora(Vector3(0.18, -0.1, 0.08), 0.18, 0.95, 0.72)
			o.tora(Vector3(0.0, 0.18, -0.05), 0.18, 1.0, 0.35)
		"carne":
			o.relevo([Vector2(-0.52, 0.28), Vector2(-0.2, 0.52), Vector2(0.22, 0.56), Vector2(0.52, 0.34), Vector2(0.56, 0.0), Vector2(0.34, -0.18), Vector2(0.24, -0.5), Vector2(-0.02, -0.62), Vector2(-0.26, -0.44), Vector2(-0.34, -0.12), Vector2(-0.58, 0.02)], Vector2(0.0, 0.08), 0.16, 0.74, Color(0.96, 0.8, 0.68), Color(0.74, 0.13, 0.12))
			o.relevo([Vector2(-0.3, 0.2), Vector2(0.0, 0.26), Vector2(0.3, 0.2), Vector2(0.06, 0.12), Vector2(0.05, -0.36), Vector2(-0.05, -0.36), Vector2(-0.06, 0.12)], Vector2(0.0, 0.16), 0.2, 0.6, Color(1.0, 0.92, 0.82), Color(1.0, 0.96, 0.9))
		"la":
			o.novelo(0.34, 0.3, Color(0.78, 0.7, 0.56), Color(1.0, 0.97, 0.88))
		"couro":
			o.relevo(PELE, Vector2.ZERO, 0.09, 0.72, Color(0.36, 0.19, 0.1), Color(0.68, 0.42, 0.24))
		"pele_neve":
			o.relevo(PELE, Vector2.ZERO, 0.14, 0.62, Color(0.62, 0.72, 0.84), Color(0.98, 1.0, 1.0))
		"peixe", "enguia":
			var c1 := Color(0.2, 0.4, 0.52) if tipo == "peixe" else Color(0.08, 0.36, 0.3)
			var c2 := Color(0.78, 0.92, 0.95) if tipo == "peixe" else Color(1.0, 0.62, 0.25)
			o.relevo([Vector2(0.66, 0.02), Vector2(0.42, 0.2), Vector2(0.08, 0.3), Vector2(-0.24, 0.18), Vector2(-0.46, 0.05), Vector2(-0.46, -0.05), Vector2(-0.22, -0.2), Vector2(0.1, -0.26), Vector2(0.44, -0.16)], Vector2(0.12, 0.02), 0.18, 0.45, c1, c2)
			o.relevo([Vector2(-0.4, 0.04), Vector2(-0.74, 0.32), Vector2(-0.64, 0.0), Vector2(-0.74, -0.32), Vector2(-0.4, -0.04)], Vector2(-0.6, 0.0), 0.06, 0.4, c1, c2.darkened(0.2))
		"escama":
			o.relevo([Vector2(0.0, -0.7), Vector2(0.34, -0.3), Vector2(0.44, 0.16), Vector2(0.3, 0.5), Vector2(0.0, 0.62), Vector2(-0.3, 0.5), Vector2(-0.44, 0.16), Vector2(-0.34, -0.3)], Vector2(0.0, 0.14), 0.24, 0.0, Color(0.1, 0.32, 0.5), Color(0.8, 0.96, 1.0))
		"fio":
			o.torno([Vector2(0.0, 0.56), Vector2(0.4, 0.56), Vector2(0.4, 0.42), Vector2(0.24, 0.38), Vector2(0.3, 0.0), Vector2(0.24, -0.38), Vector2(0.4, -0.42), Vector2(0.4, -0.56), Vector2(0.0, -0.56)], 8, Color(0.6, 0.14, 0.03), Color(1.0, 0.56, 0.18))
		"junco":
			for lado in [-1.0, 0.0, 1.0]:
				o.relevo([Vector2(0.0, -0.68), Vector2(0.1 + 0.16 * lado, -0.1), Vector2(0.42 * lado, 0.72 - 0.18 * absf(lado)), Vector2(-0.1 + 0.16 * lado, 0.0)], Vector2(0.12 * lado, -0.05), 0.08, 0.0, Color(0.2, 0.36, 0.08), Color(0.74, 0.86, 0.36))
		_:
			# qualquer outra coisa: um saquinho amarrado
			o.torno([Vector2(0.0, 0.5), Vector2(0.26, 0.62), Vector2(0.1, 0.34), Vector2(0.36, 0.08), Vector2(0.46, -0.24), Vector2(0.32, -0.54), Vector2(0.0, -0.6)], 8, Color(0.42, 0.25, 0.12), Color(0.86, 0.64, 0.4))
	return o.pronta()


## Pele esticada: pescoço, quatro patas e rabo.
const PELE: Array = [Vector2(0.0, 0.66), Vector2(0.14, 0.44), Vector2(0.5, 0.56), Vector2(0.56, 0.4), Vector2(0.32, 0.2), Vector2(0.3, -0.14), Vector2(0.54, -0.4),
	Vector2(0.44, -0.56), Vector2(0.14, -0.4), Vector2(0.0, -0.68), Vector2(-0.14, -0.4), Vector2(-0.44, -0.56), Vector2(-0.54, -0.4), Vector2(-0.3, -0.14),
	Vector2(-0.32, 0.2), Vector2(-0.56, 0.4), Vector2(-0.5, 0.56), Vector2(-0.14, 0.44)]


class Obra:
	var st := SurfaceTool.new()

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)

	func pronta() -> ArrayMesh:
		return st.commit()

	## Um triângulo de face lisa, virado para longe de `dentro`. `solto` = [centro do pedaço, sorteio]: pedaço que
	## o shader solta e leva embora (cubinhos).
	func tri(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, ua := 0.5, ub := 0.5, uc := 0.5, dentro := Vector3.ZERO, solto := Vector4.ZERO) -> void:
		var n := (b - a).cross(c - a)
		if n.length_squared() < 0.0000001:
			return
		n = -n.normalized()  # na Godot a frente é no sentido horário
		if n.dot((a + b + c) / 3.0 - dentro) < 0.0:
			tri(a, c, b, ca, cc, cb, ua, uc, ub, dentro, solto)
			return
		for v in [[a, ca, ua], [b, cb, ub], [c, cc, uc]]:
			st.set_normal(n)
			st.set_color((v[1] as Color).srgb_to_linear())
			st.set_uv(Vector2(v[2], 0.5))
			st.set_custom(0, Color(solto.x, solto.y, solto.z, solto.w))
			st.add_vertex(v[0])

	## Estrela de seis pontas em 3D: girando em pé, mostra sempre quatro.
	func estrela(alto: float, largo: float, cor: Color, clara: Color) -> void:
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var px := Vector3(largo * sx, 0, 0)
					var py := Vector3(0, alto * sy, 0)
					var pz := Vector3(0, 0, largo * sz)
					var xy := Vector3(0.13 * sx, 0.17 * sy, 0)
					var yz := Vector3(0, 0.17 * sy, 0.13 * sz)
					var zx := Vector3(0.13 * sx, 0, 0.13 * sz)
					var i := Vector3(0.14 * sx, 0.16 * sy, 0.14 * sz)
					for t in [[px, xy], [xy, py], [py, yz], [yz, pz], [pz, zx], [zx, px]]:
						var ponta0: bool = t[0] in [px, py, pz]
						tri(t[0], t[1], i, clara if ponta0 else cor, cor if ponta0 else clara, cor.lerp(clara, 0.35), 0.1, 0.1, 0.5)

	## Cristal de seis lados com ponta, da base `pe` no rumo `eixo`.
	func cristal(pe: Vector3, eixo: Vector3, alto: float, raio: float, cor: Color, clara: Color, lados := 6) -> void:
		eixo = eixo.normalized()
		var u := eixo.cross(Vector3(0.3, 0.1, 1.0)).normalized()
		var v := eixo.cross(u)
		var meio := pe + eixo * alto * 0.5
		var ponta := pe + eixo * alto
		for i in lados:
			var a := TAU * i / lados
			var b := TAU * (i + 1) / lados
			var r0 := raio * (0.86 + 0.2 * float(i % 2))
			var r1 := raio * (0.86 + 0.2 * float((i + 1) % 2))
			var da := u * cos(a) + v * sin(a)
			var db := u * cos(b) + v * sin(b)
			var a0 := pe + eixo * alto * 0.12 + da * r0 * 0.7
			var b0 := pe + eixo * alto * 0.12 + db * r1 * 0.7
			var a1 := pe + eixo * alto * 0.66 + da * r0
			var b1 := pe + eixo * alto * 0.66 + db * r1
			var m := cor.lerp(clara, 0.45)
			tri(a0, b0, b1, cor, cor, m, 0.5, 0.5, 0.18, meio)
			tri(a0, b1, a1, cor, m, m, 0.5, 0.18, 0.18, meio)
			tri(a1, b1, ponta, m, m, clara, 0.18, 0.18, 0.06, meio)
			tri(pe, b0, a0, cor, cor, cor, 0.5, 0.5, 0.5, meio)

	func trio(cor: Color, clara: Color) -> void:
		cristal(Vector3(0, -0.66, 0), Vector3(0.05, 1, 0), 1.46, 0.25, cor, clara)
		cristal(Vector3(0.08, -0.6, 0.06), Vector3(0.62, 1, 0.25), 0.94, 0.17, cor, clara)
		cristal(Vector3(-0.08, -0.6, -0.04), Vector3(-0.7, 1, 0.1), 0.8, 0.16, cor, clara)
		cristal(Vector3(0.0, -0.6, -0.06), Vector3(0.1, 1, -0.8), 0.72, 0.15, cor, clara)

	## Em pé numa quina: girando, o bloco mostra sempre três lados.
	const QUINA := Basis(Vector3(0.7071, 0.5774, -0.4082), Vector3(-0.7071, 0.5774, -0.4082), Vector3(0.0, 0.5774, 0.8165))

	func cubo(centro: Vector3, lado: float, cor: Color, clara: Color, solto := Vector4.ZERO) -> void:
		var h := lado * 0.5
		centro = QUINA * centro
		for eixo in 3:
			for s in [-1.0, 1.0]:
				var n := Vector3.ZERO
				n[eixo] = s
				var u := Vector3.ZERO
				u[(eixo + 1) % 3] = 1.0
				var v := Vector3.ZERO
				v[(eixo + 2) % 3] = 1.0
				n = QUINA * n
				u = QUINA * u
				v = QUINA * v
				var m := centro + n * h
				# quatro fatias por face: a aresta de fora fica em UV 0 e o meio em 0,5
				var c := [m - u * h - v * h, m + u * h - v * h, m + u * h + v * h, m - u * h + v * h]
				for i in 4:
					tri(c[i], c[(i + 1) % 4], m, clara, clara, cor, 0.0, 0.0, 0.5, centro, solto)

	## Cubo de cubinhos de vidro; `falta` = parte deles que não existe. Mais alguns miúdos que se soltam e vão embora.
	func cubos(n: int, falta: float, cor: Color, clara: Color) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var passo := 0.98 / float(n)
		for x in n:
			for y in n:
				for z in n:
					var p := (Vector3(x, y, z) - Vector3.ONE * float(n - 1) * 0.5) * passo
					var canto := absf(p.x) + absf(p.y) + absf(p.z) > passo * 1.5
					if canto and rng.randf() < falta:
						continue
					var k := rng.randf()
					# w = -(1 + sorteio): fica no lugar, mas pisca no seu tempo
					cubo(p, passo * 0.86, cor.lerp(clara, 0.12 * k), clara, _solto(QUINA * p, -1.0 - k))
		for i in 9:
			var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
			cubo(d * 0.6, 0.17, cor.lerp(clara, 0.25), clara, _solto(QUINA * d * 0.6, 1.0 + float(i) / 9.0))

	func _solto(p: Vector3, w: float) -> Vector4:
		return Vector4(p.x, p.y, p.z, w)

	## Perfil (raio, altura) de cima para baixo, girado em volta do eixo em pé.
	func torno(perfil: Array, lados: int, cor: Color, clara: Color) -> void:
		var topo: float = perfil[0].y
		var baixo: float = perfil[perfil.size() - 1].y
		for i in perfil.size() - 1:
			var p: Vector2 = perfil[i]
			var q: Vector2 = perfil[i + 1]
			var cp := cor.lerp(clara, clampf((p.y - baixo) / (topo - baixo), 0.0, 1.0))
			var cq := cor.lerp(clara, clampf((q.y - baixo) / (topo - baixo), 0.0, 1.0))
			for k in lados:
				var a := TAU * k / lados
				var b := TAU * (k + 1) / lados
				var pa := Vector3(cos(a) * p.x, p.y, sin(a) * p.x)
				var pb := Vector3(cos(b) * p.x, p.y, sin(b) * p.x)
				var qa := Vector3(cos(a) * q.x, q.y, sin(a) * q.x)
				var qb := Vector3(cos(b) * q.x, q.y, sin(b) * q.x)
				var dentro := Vector3(0, (p.y + q.y) * 0.5, 0)
				tri(pa, pb, qb, cp, cp, cq, 0.3, 0.3, 0.3, dentro)
				tri(pa, qb, qa, cp, cq, cq, 0.3, 0.3, 0.3, dentro)

	## Silhueta com relevo dos dois lados: da beira sobe até o `topo` (parte da largura que fica plana; 0 = ponta).
	func relevo(contorno: Array, centro: Vector2, alto: float, topo: float, beira: Color, cor: Color) -> void:
		for s in [-1.0, 1.0]:
			var c := Vector3(centro.x, centro.y, alto * s)
			for i in contorno.size():
				var p: Vector2 = contorno[i]
				var q: Vector2 = contorno[(i + 1) % contorno.size()]
				var a := Vector3(p.x, p.y, 0)
				var b := Vector3(q.x, q.y, 0)
				var fundo := Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, -s)
				if topo <= 0.0:
					tri(a, b, c, beira, beira, cor, 0.08, 0.08, 0.5, fundo)
					continue
				var a1 := Vector3(lerpf(centro.x, p.x, topo), lerpf(centro.y, p.y, topo), alto * s)
				var b1 := Vector3(lerpf(centro.x, q.x, topo), lerpf(centro.y, q.y, topo), alto * s)
				tri(a, b, b1, beira, beira, beira, 0.08, 0.08, 0.4, fundo)
				tri(a, b1, a1, beira, beira, beira, 0.08, 0.4, 0.4, fundo)
				tri(a1, b1, c, cor, cor, cor.lightened(0.08), 0.5, 0.5, 0.5, fundo)

	## Icosaedro partido uma vez: [vértices, triângulos].
	func _bola() -> Array:
		var f := (1.0 + sqrt(5.0)) * 0.5
		var v: Array = [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f),
			Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)].map(func(p): return p.normalized())
		var t: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
			[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
		return [v, t]

	## Pedra bruta: bola facetada e amassada, cada face numa das `cores`.
	func pedra(semente: int, cores: Array, raio: float) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = semente
		var b := _bola()
		var v: Array = b[0].map(func(p): return p * raio * rng.randf_range(0.8, 1.16) * Vector3(1.05, 0.9, 1.0))
		for t in b[1]:
			var p0: Vector3 = v[t[0]]
			var p1: Vector3 = v[t[1]]
			var p2: Vector3 = v[t[2]]
			var m := (p0 + p1 + p2) / 3.0
			m += m.normalized() * raio * rng.randf_range(0.02, 0.16)
			for par in [[p0, p1], [p1, p2], [p2, p0]]:
				var c: Color = cores[rng.randi() % cores.size()]
				tri(par[0], par[1], m, c.darkened(0.12), c.darkened(0.12), c, 0.3, 0.3, 0.5)

	## Monte de bolas fofas (lã).
	func novelo(afasta: float, raio: float, cor: Color, clara: Color) -> void:
		var b := _bola()
		var centros: Array = [Vector3.ZERO]
		for i in 6:
			var a := TAU * i / 6.0
			centros.append(Vector3(cos(a), 0.35 * sin(a * 3.0), sin(a)) * afasta)
		centros.append(Vector3(0.05, afasta, 0.02))
		centros.append(Vector3(-0.04, -afasta * 0.9, 0.0))
		for c in centros:
			for t in b[1]:
				var p: Array = t.map(func(i): return c + b[0][i] * raio)
				var alto: float = clampf((p[0].y + p[1].y + p[2].y) / 3.0 + 0.5, 0.0, 1.0)
				var cc := cor.lerp(clara, alto)
				tri(p[0], p[1], p[2], cc, cc, cc, 0.4, 0.4, 0.4, c)

	## Tora de lenha deitada, com o miolo claro nas pontas.
	func tora(centro: Vector3, raio: float, compr: float, giro: float) -> void:
		var eixo := Vector3(cos(giro), 0.12, sin(giro)).normalized()
		var u := eixo.cross(Vector3.UP).normalized()
		var v := eixo.cross(u)
		var p := centro - eixo * compr * 0.5
		var q := centro + eixo * compr * 0.5
		var casca := Color(0.42, 0.25, 0.13)
		var miolo := Color(0.93, 0.74, 0.46)
		for i in 8:
			var a := TAU * i / 8.0
			var b := TAU * (i + 1) / 8.0
			var da := (u * cos(a) + v * sin(a)) * raio
			var db := (u * cos(b) + v * sin(b)) * raio
			tri(p + da, p + db, q + db, casca, casca, casca.lightened(0.12), 0.4, 0.4, 0.4, centro)
			tri(p + da, q + db, q + da, casca, casca.lightened(0.12), casca.lightened(0.12), 0.4, 0.4, 0.4, centro)
			tri(p + da, p + db, p, casca.lightened(0.2), casca.lightened(0.2), miolo, 0.5, 0.5, 0.5, centro)
			tri(q + da, q + db, q, casca.lightened(0.2), casca.lightened(0.2), miolo, 0.5, 0.5, 0.5, centro)
