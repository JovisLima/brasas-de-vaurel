## Assa a malha dos conjuntos visuais (scripts/visuais.gd) por corpo em assets/modelos/tripo/pele/<corpo>__<id>.res:
## junta as peças já assadas das armaduras (tests/assar_armaduras.tscn, que roda antes se um corpo ou kit mudar) e faz os
## enfeites, medidos no elmo e na pele, com os ossos do corpo. SO=vigilia,silencio assa só esses. Uns 10 s.
## godot --headless --path . res://tests/assar_visuais.tscn
extends Node

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const ArmaduraPele = preload("res://scripts/armadura_pele.gd")
const Roupas = preload("res://scripts/roupas.gd")
const Visuais = preload("res://scripts/visuais.gd")

## Faixas da pintura dos enfeites (tools/pintar_conjuntos.py, enfeites): [de, até] em u.
const FAIXA_A := Vector2(0.02, 0.23)
const FAIXA_B := Vector2(0.27, 0.48)
const FAIXA_PANO := Vector2(0.52, 0.98)
const MAX_TRIS := 3200

var _d: Dictionary
var _de_corpo: Transform3D
var _skin: Skin
var _osso: Callable
## O elmo já vestido, no espaço do corpo (+X esquerda, +Y cima, +Z frente).
var _elmo: PackedVector3Array
var _meio: Vector3


func _ready() -> void:
	var so := OS.get_environment("SO").split(",", false)
	for sexo in VJ.SEXOS:
		var corpo := String(VJ.SEXOS[sexo]["arquivo"])
		var p := Node3D.new()
		add_child(p)
		var modelo := VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": ""}), 1.85)
		var mi := Roupas.malha_do_corpo(modelo)
		var sk := mi.get_parent() as Skeleton3D
		var giro := Equipamento._giro_esqueleto(modelo, sk)
		var para_corpo := Transform3D(giro, Vector3.ZERO) * mi.transform
		var pre := Equipamento._prefixo_tripo(sk)
		_de_corpo = para_corpo.affine_inverse()
		_skin = mi.skin
		_d = ArmaduraPele.dados(mi, para_corpo)
		_osso = func(nome: String) -> Vector3: return giro * sk.get_bone_global_rest(sk.find_bone(pre + nome)).origin
		for id in Visuais.CONJUNTOS:
			if not so.is_empty() and not id in so:
				continue
			var junta := ArrayMesh.new()
			_elmo = PackedVector3Array()
			for peca in Equipamento.KIT_PADRAO:
				if not Visuais.CONJUNTOS[id]["pecas"].has(peca):
					continue
				var fonte := ArmaduraPele.malha_do_kit(corpo, Visuais.CONJUNTOS[id]["pecas"][peca])
				for s in fonte.get_surface_count():
					if fonte.surface_get_name(s).get_slice("|", 0) != peca:
						continue
					var a := _leve(fonte.surface_get_arrays(s))
					if Visuais.CONJUNTOS[id]["pecas"][peca] == "manto_sal" and peca == "elmo":
						_sem_fecho(a, para_corpo)
					junta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
					junta.surface_set_name(junta.get_surface_count() - 1, fonte.surface_get_name(s))
					if peca == "elmo":
						for v in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array):
							_elmo.append(para_corpo * v)
			var cab := ArmaduraPele.caixa(_d, ArmaduraPele.regiao(_d, ["Head", "HeadTop_End"]))
			_meio = Vector3(0, cab.get_center().y + cab.size.y * 0.12, cab.get_center().z)
			for e in Visuais.CONJUNTOS[id]["enfeites"]:
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				call("_" + e, st)
				st.generate_normals()
				st.commit(junta)
				# o que nasce no elmo some com ele (Equipamento._sem_elmo olha o começo do nome)
				junta.surface_set_name(junta.get_surface_count() - 1, "%s||0" % (e if e == "tabardo" else "elmo_" + e))
			if Visuais.CONJUNTOS[id].get("panos", false):
				_panos(junta, "res://.godot/costura/%s__%s.json" % [corpo, id])
			var arq := ArmaduraPele.PASTA + "%s__%s.res" % [corpo, id]
			ResourceSaver.save(junta, arq, ResourceSaver.FLAG_COMPRESS)
			print("assado ", arq, " ", junta.get_surface_count(), " superfícies, ", FileAccess.get_file_as_bytes(arq).size() / 1024, " KB")
		p.queue_free()
	get_tree().quit()


## Os panos que tools/costurar_roupas.py deixou caídos no corpo, já com ossos e pesos.
func _panos(junta: ArrayMesh, arq: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(arq))
	var ossos: Array = d["ossos"].map(func(o): return Roupas._indice(_skin, o))
	# as grades do pano que balança (scripts/pano_vivo.gd), uma embaixo da outra na textura dos desvios
	var grades: Array = []
	var linha := 0
	for g in d.get("balanco", []):
		var pts := PackedVector3Array()
		var b := PackedInt32Array()
		for i in g["P"].size() / 3:
			pts.append(Vector3(g["P"][i * 3], g["P"][i * 3 + 1], g["P"][i * 3 + 2]))
		for o in g["B"]:
			b.append(ossos[int(o)])
		var colunas := int(g["colunas"])
		grades.append({"colunas": colunas, "volta": g["volta"], "linha": linha, "pontos": pts, "ossos": b, "pesos": PackedFloat32Array(g["W"])})
		linha += pts.size() / colunas - 1  # a primeira fila é a presa: não tem desvio
	if not grades.is_empty():
		junta.set_meta("balanco", grades)
	for nome in d["sup"]:
		var s: Dictionary = d["sup"][nome]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if not grades.is_empty():
			st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_HALF)
		for i in s["tom"].size():
			var b := PackedInt32Array()
			var w := PackedFloat32Array()
			for k in 4:
				b.append(ossos[int(s["B"][i * 4 + k])])
				w.append(s["W"][i * 4 + k])
			var tom := float(s["tom"][i]) / 1.12  # o branco do vértice é a prega mais clara
			st.set_color(Color(tom, tom, tom))
			st.set_uv(Vector2(s["UV"][i * 2], s["UV"][i * 2 + 1]))
			st.set_bones(b)
			st.set_weights(w)
			st.set_smooth_group(0)
			if not grades.is_empty():
				# coluna, linha, começo da grade na textura, colunas (negativo: não dá a volta); linha 0 = não balança
				var g: Dictionary = grades[mini(int(s["C"][i * 3 + 2]), grades.size() - 1)]
				st.set_custom(0, Color(s["C"][i * 3], s["C"][i * 3 + 1], g["linha"], g["colunas"] if g["volta"] else -g["colunas"]))
			st.add_vertex(Vector3(s["P"][i * 3], s["P"][i * 3 + 1], s["P"][i * 3 + 2]))
		for t in range(0, s["F"].size(), 3):
			for k in [0, 2, 1]:
				st.add_index(int(s["F"][t + k]))
		st.generate_normals()
		st.commit(junta)
		junta.surface_set_name(junta.get_surface_count() - 1, "%s||0" % nome)


## As peças dos trajes têm até 18 mil triângulos: um conjunto fica no corpo a partida inteira, em até seis jogadores.
func _leve(a: Array) -> Array:
	if (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 <= MAX_TRIS:
		return a
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 60.0, [])
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		idx = im.get_surface_lod_indices(0, l)
		if idx.size() / 3 <= MAX_TRIS:
			break
	# só os vértices que sobraram
	var novo := {}
	var velhos := PackedInt32Array()
	for i in idx.size():
		if not novo.has(idx[i]):
			novo[idx[i]] = velhos.size()
			velhos.append(idx[i])
		idx[i] = novo[idx[i]]
	var total := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for k in a.size():
		if a[k] == null or k == Mesh.ARRAY_INDEX:
			continue
		var por: int = a[k].size() / total
		var r = a[k].duplicate()
		r.resize(velhos.size() * por)
		for i in velhos.size():
			for q in por:
				r[i * por + q] = a[k][velhos[i] * por + q]
		a[k] = r
	a[Mesh.ARRAY_INDEX] = idx
	return a


## O fecho do capuz passa por cima do queixo e, nesta cor, parecia um cavanhaque azul: sai.
func _sem_fecho(a: Array, para_corpo: Transform3D) -> void:
	var cab := ArmaduraPele.caixa(_d, ArmaduraPele.regiao(_d, ["Head"]))
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var fica := PackedInt32Array()
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, idx.size(), 3):
		var c := para_corpo * ((vs[idx[t]] + vs[idx[t + 1]] + vs[idx[t + 2]]) / 3.0)
		if absf(c.x) < 0.052 and c.z > cab.get_center().z and c.y < cab.get_center().y - cab.size.y * 0.18:
			continue
		fica.append_array([idx[t], idx[t + 1], idx[t + 2]])
	print("fecho: ", (idx.size() - fica.size()) / 3, " triângulos")
	a[Mesh.ARRAY_INDEX] = fica


# ---------------------------------------------------------------- formas

func _vert(st: SurfaceTool, p: Vector3, uv: Vector2, ossos: Array = ["Head"], pesos: Array = [1.0]) -> void:
	var b := PackedInt32Array([0, 0, 0, 0])
	var w := PackedFloat32Array([0, 0, 0, 0])
	for i in ossos.size():
		b[i] = Roupas._indice(_skin, ossos[i])
		w[i] = pesos[i]
	st.set_uv(uv)
	st.set_bones(b)
	st.set_weights(w)
	st.set_smooth_group(0)
	st.add_vertex(_de_corpo * p)


var _n := 0


func _quadro(st: SurfaceTool, linhas: int, colunas: int, ao_contrario := false) -> void:
	for l in linhas - 1:
		for c in colunas - 1:
			var a := _n + l * colunas + c
			var q := [a, a + 1, a + colunas, a + 1, a + colunas + 1, a + colunas]
			if ao_contrario:
				q.reverse()
			for k in q:
				st.add_index(k)
	_n += linhas * colunas


func _curva(pontos: Array, n: int) -> PackedVector3Array:
	var c := Curve3D.new()
	for i in pontos.size():
		var antes: Vector3 = pontos[maxi(i - 1, 0)]
		var depois: Vector3 = pontos[mini(i + 1, pontos.size() - 1)]
		c.add_point(pontos[i], (antes - depois) / 6.0, (depois - antes) / 6.0)
	c.bake_interval = 0.004
	var r := PackedVector3Array()
	for i in n:
		r.append(c.sample_baked(c.get_baked_length() * i / (n - 1)))
	return r


## Tubo que afina: `raio` da base à ponta; `chato` achata na direção `lado`. A ponta fecha em bico.
func _tubo(st: SurfaceTool, pontos: Array, raio: Vector2, faixa: Vector2, lado := Vector3.RIGHT, chato := 1.0, gomos := 7, volta := 7, v := Vector2(1, 0), bojo := 0.0) -> void:
	var c := _curva(pontos, gomos)
	for i in gomos:
		var t := float(i) / (gomos - 1)
		var rumo := (c[mini(i + 1, gomos - 1)] - c[maxi(i - 1, 0)]).normalized()
		var x := (lado - rumo * lado.dot(rumo)).normalized()
		var y := rumo.cross(x)
		var r := lerpf(raio.x, raio.y, pow(t, 1.3)) * (1.0 + bojo * sin(PI * t))
		if i == gomos - 1:
			r = 0.0005
		for k in volta + 1:
			var a := TAU * k / volta
			_vert(st, c[i] + x * cos(a) * r * chato + y * sin(a) * r, Vector2(lerpf(faixa.x, faixa.y, absf(2.0 * k / volta - 1.0)), lerpf(v.x, v.y, t)))
	_quadro(st, gomos, volta + 1)


## O ponto mais de fora do elmo na direção `dir`, a partir do meio da cabeça.
func _no_elmo(dir: Vector3, abre := 0.94) -> Vector3:
	var melhor := 0.0
	for v in _elmo:
		var q := v - _meio
		if q.normalized().dot(dir) > abre:
			melhor = maxf(melhor, q.dot(dir))
	return _meio + dir * melhor


# ---------------------------------------------------------------- enfeites

## Crista de crina por cima do elmo, da testa à nuca, numa calha de metal.
func _crista(st: SurfaceTool) -> void:
	_n = 0
	var base := []
	for i in 15:
		var a := deg_to_rad(lerpf(48.0, 176.0, i / 14.0))
		var dir := Vector3(0, sin(a), cos(a))
		base.append([_no_elmo(dir, 0.985), dir])
	_tubo(st, base.map(func(b): return b[0]), Vector2(0.019, 0.017), FAIXA_B, Vector3.RIGHT, 0.9, 15, 6)
	for i in 30:
		var t := i / 29.0
		var f := t * 14.0
		var k := mini(int(f), 13)
		var p: Vector3 = (base[k][0] as Vector3).lerp(base[k + 1][0], f - k)
		var dir: Vector3 = (base[k][1] as Vector3).lerp(base[k + 1][1], f - k).normalized()
		var tras := Vector3(0, dir.z, -dir.y)  # no rumo da nuca
		var alto := 0.092 * (0.62 + 0.38 * sin(PI * minf(t * 1.25, 1.0))) * (1.0 + 0.10 * sin(i * 2.4))
		var x := 0.007 * sin(i * 1.7)
		_tubo(st, [p - dir * 0.004, p + dir * alto * 0.55 + tras * 0.012 + Vector3(x, 0, 0), p + dir * alto + tras * (0.036 + 0.03 * t) + Vector3(x * 1.6, 0, 0)],
			Vector2(0.017, 0.007), FAIXA_A, Vector3.RIGHT, 0.85, 5, 5, Vector2(1, 0), 0.35)


## Galhada de cervo presa ao capuz.
func _galhada(st: SurfaceTool) -> void:
	_n = 0
	for s in [1.0, -1.0]:
		var e := Vector3(s, 1, 1)
		var dir := Vector3(0.50 * s, 0.86, 0.10).normalized()
		var p := _no_elmo(dir) - dir * 0.022
		var haste := [Vector3.ZERO, Vector3(0.045, 0.055, -0.018), Vector3(0.115, 0.115, -0.045), Vector3(0.160, 0.200, -0.040), Vector3(0.150, 0.300, 0.0)]
		var c := _curva(haste.map(func(q): return p + q * e), 21)
		_tubo(st, Array(c), Vector2(0.0185, 0.006), FAIXA_A, Vector3.BACK, 1.0, 12, 7)
		# roseta na base
		_tubo(st, [p - dir * 0.004, p + dir * 0.018, p + dir * 0.03], Vector2(0.028, 0.018), FAIXA_B, Vector3.BACK, 1.0, 4, 8)
		for g in [[4, Vector3(0.0, 0.045, 0.055), Vector3(0.012, 0.105, 0.075)], [9, Vector3(0.045, 0.030, 0.030), Vector3(0.075, 0.095, 0.045)], [14, Vector3(-0.035, 0.040, -0.020), Vector3(-0.055, 0.100, -0.015)]]:
			_tubo(st, [c[g[0]], c[g[0]] + (g[1] as Vector3) * e, c[g[0]] + (g[2] as Vector3) * e], Vector2(0.0125, 0.004), FAIXA_A, Vector3.BACK, 1.0, 6, 6, Vector2(0.7, 0))


## Dois chifres grossos, para os lados e para a frente.
func _chifres(st: SurfaceTool) -> void:
	_n = 0
	for s in [1.0, -1.0]:
		var e := Vector3(s, 1, 1)
		var dir := Vector3(0.86 * s, 0.50, 0.06).normalized()
		var p := _no_elmo(dir) - dir * 0.03
		var pontos := [Vector3.ZERO, Vector3(0.065, 0.022, -0.012), Vector3(0.125, 0.062, 0.004), Vector3(0.158, 0.130, 0.042), Vector3(0.140, 0.205, 0.085)]
		_tubo(st, pontos.map(func(q): return p + q * e), Vector2(0.040, 0.006), FAIXA_A, Vector3.BACK, 1.0, 14, 9)
		_tubo(st, [p + dir * 0.012, p + dir * 0.030, p + dir * 0.046], Vector2(0.050, 0.040), FAIXA_B, Vector3.BACK, 1.0, 4, 9)


## O aro partido do Sino-Mãe, em pé atrás da cabeça.
func _aro(st: SurfaceTool) -> void:
	_n = 0
	var c := _meio + Vector3(0, 0.0, -0.13)
	for arco in [[-58.0, 34.0, 0.0], [40.0, 66.0, 0.012], [73.0, 141.0, 0.0], [147.0, 238.0, -0.006]]:
		var passos := maxi(3, int((arco[1] - arco[0]) / 7.0) + 1)
		# as pontas quebradas, uma mais comprida que a outra
		for i in passos:
			var t := float(i) / (passos - 1)
			var a := deg_to_rad(lerpf(arco[0], arco[1], t))
			var dir := Vector3(cos(a), sin(a), 0)
			var ponta := 0.35 if i == 0 or i == passos - 1 else 1.0
			var r0: float = 0.205 + arco[2]
			var perfil := [Vector2(-0.022, 0.010), Vector2(0.012, 0.018), Vector2(0.046, 0.012), Vector2(0.046, -0.012), Vector2(0.012, -0.018), Vector2(-0.022, -0.010), Vector2(-0.022, 0.010)]
			for k in 7:
				var q: Vector2 = perfil[k]
				_vert(st, c + dir * (r0 + q.x * ponta) + Vector3(0, 0, q.y * ponta), Vector2(lerpf(FAIXA_A.x, FAIXA_A.y, [0.0, 0.5, 1.0, 1.0, 0.5, 0.0, 0.0][k]), lerpf(0.03, 0.97, fposmod(a / PI, 1.0))))
		_quadro(st, passos, 7)


## Panos na frente e atrás, do cinto a quase o joelho, por fora da barra da túnica. Dobram com as pernas como ela.
func _tabardo(st: SurfaceTool) -> void:
	_n = 0
	const NIVEIS := 9
	const COLUNAS := 7
	var quadril: Vector3 = _osso.call("LeftUpLeg")
	var joelho: Vector3 = _osso.call("LeftLeg")
	var y_quadril := (_osso.call("Hips") as Vector3).y
	var y0 := lerpf(y_quadril, (_osso.call("Spine") as Vector3).y, 0.25) - Roupas.SAIA_CINTO + 0.012
	var y_barra := lerpf(quadril.y, joelho.y, Roupas.SAIA_COXA)
	var y1 := lerpf(quadril.y, joelho.y, 0.74)
	var idx := ArmaduraPele.regiao(_d, ["Hips", "Spine", "LeftUpLeg", "RightUpLeg"])
	var cz := ArmaduraPele.caixa(_d, idx).get_center().z
	var pos: PackedVector3Array = _d["pos"]
	for s in [1.0, -1.0]:
		var antes := []
		antes.resize(COLUNAS)
		antes.fill(0.0)
		for n in NIVEIS:
			var f := float(n) / (NIVEIS - 1)
			var y := lerpf(y0, y1, f)
			var t := clampf((y0 - y) / (y0 - y_barra), 0.0, 1.35)
			var meia := lerpf(0.078, 0.108, f)
			for c in COLUNAS:
				var k := 2.0 * c / (COLUNAS - 1) - 1.0
				var ang := k * meia / 0.15
				var dir := Vector2(sin(ang), cos(ang) * s)
				var r := 0.0
				for i in idx:
					if absf(pos[i].y - y) < 0.02:
						r = maxf(r, Vector2(pos[i].x, pos[i].z - cz).dot(dir))
				r = maxf(r, antes[c])
				antes[c] = r
				var fora := r + 0.016 + 0.018 * smoothstep(0.0, 0.4, t) + Roupas.SAIA_ABRE * t * t + 0.005 * cos(k * 5.0) * t
				# a ponta de baixo desce em bico
				var p := Vector3(dir.x * fora, y - 0.045 * (1.0 - absf(k)) * smoothstep(0.7, 1.0, f), cz + dir.y * fora)
				var perna := Roupas.SAIA_SEGUE * smoothstep(0.0, 0.8, t)
				var esq := perna * smoothstep(-0.11, 0.11, p.x)
				_vert(st, p, Vector2(lerpf(FAIXA_PANO.x, FAIXA_PANO.y, k * s * 0.5 + 0.5), lerpf(0.01, 0.99, f)), ["Hips", "LeftUpLeg", "RightUpLeg"], [1.0 - perna, esq, perna - esq])
		_quadro(st, NIVEIS, COLUNAS, s < 0.0)
