## Assa os bigodes e adornos do personagem: lê as peças de tools/gerar_adornos.py e as pinturas de
## tools/pintar_rosto.py (as duas na mesma pasta) e grava em assets/modelos/tripo/adornos/:
## - "pecas": <corpo>__<peça>.res, com os ossos do corpo, e <corpo>__<peça>_leve.res, a da partida (o que não traz a
##   versão leve pronta é simplificado aqui). As que dão a volta na cabeça levam nos metadados a medida do encaixe no
##   cabelo (_encaixe) e as barbas compridas, a forma "peito", dobrada para a frente, com quanto dela cada armadura pede;
## - "rosto": <corpo>__rosto.res, a segunda pele do rosto, para as pinturas;
## - "volume": <corpo>__cabeca.res, a cabeça sem cabelo, e <corpo>__volume_<corte>.res, o tamanho de cada cabelo em
##   volta dela (adornos_cabelo.gd);
## - "texturas": as pinturas e os grãos, com mipmaps.
## ADORNOS=<pasta> [PECAS=bigode,cabeca_03] [PARTES=pecas,rosto,volume,texturas] \
##   godot --headless --path . res://tests/assar_adornos.tscn
## Mudou um corpo: tudo. Mudou um cabelo ou o encaixe dele: "volume" (depois de tests/assar_cabelos.tscn). Entrou ou mudou
## uma armadura com peitoral: PARTES=pecas PECAS=barba_02,barba_05 (depois de tests/assar_armaduras.tscn).
extends Node

const VJ = preload("res://scripts/visual_jogador.gd")
const Adornos = preload("res://scripts/adornos.gd")
const AdornosCabelo = preload("res://scripts/adornos_cabelo.gd")
const ArmaduraPele = preload("res://scripts/armadura_pele.gd")

const W := AdornosCabelo.MAPA_W
const H := AdornosCabelo.MAPA_H
## Quanto o cabelo pode abrir para fora a cada metro longe da peça que o aperta.
const ABRE := 1.0
## Partes da peça mais longe da pele que isto (a ponta do chifre, a pena) não apertam o cabelo (m).
const APERTA_ATE := 0.030
## Peças com partes em pé acima da faixa, que passam por cima do cabelo em vez de apertá-lo (a marca "deita" na malha):
## "junto", as pontas de uma chapa só, que se inclinam como um todo; "solto", cada pena e cada galhinho por si. E a partir de
## que altura acima do apoio elas não apertam mais o cabelo (m).
const DEITAM := {"cabeca_01": "junto", "cabeca_04": "solto", "cabeca_05": "solto"}
const EM_PE := {"junto": 0.0015, "solto": 0.008}
## Barbas que passam do queixo e podem cair no peitoral: a altura onde elas começam a dobrar para a frente (m, no corpo),
## quanto a ponta anda na forma "peito", o máximo que uma armadura pode pedir e quanto a frente fica acima do peitoral.
const PENDEM := ["barba_02", "barba_05"]
const DOBRA_Y := 1.553
const DOBRA := 0.06
const DOBRA_MAX := 0.075
const SOBRA_PEITO := 0.012
## Quanto a malha da partida pode mudar (m): menos de um pixel com a câmera a 11,8 m, o mais perto que ela chega.
const ERRO_LEVE := 0.0065

var pasta := ""


func _ready() -> void:
	pasta = OS.get_environment("ADORNOS")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Adornos.PASTA))
	var partes := OS.get_environment("PARTES").split(",", false)
	var so := OS.get_environment("PECAS").split(",", false)
	if partes.is_empty() or "texturas" in partes:
		_texturas(so)
	for sexo in VJ.SEXOS:
		var corpo := String(VJ.SEXOS[sexo]["arquivo"])
		var p := Node3D.new()
		add_child(p)
		var n := VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": ""}), 1.85)
		var b: Dictionary = VJ.corpo_na_pele(n)
		var d := ArmaduraPele.dados(b["mi"], b["para_corpo"])
		var raio := _raio_da_cabeca(d)
		if partes.is_empty() or "volume" in partes:
			_gravar(Image.create_from_data(W, H, false, Image.FORMAT_RF, raio.to_byte_array()), corpo + "__cabeca")
		if partes.is_empty() or "pecas" in partes:
			for arq in DirAccess.get_files_at(pasta):
				if not arq.begins_with(corpo + "__") or not arq.ends_with(".bin") or arq.ends_with("_leve.bin"):
					continue
				var id := arq.get_slice("__", 1).trim_suffix(".bin")
				if so.is_empty() or Array(so).any(func(x): return id.begins_with(x)):
					_peca(corpo, id, pasta.path_join(arq), d, b["para_corpo"], raio)
		if partes.is_empty() or "rosto" in partes:
			_rosto(corpo, b["mi"], d, b["para_corpo"])
		if partes.is_empty() or "volume" in partes:
			for cab in VJ.CABELOS:
				if cab != "":
					_volume(corpo, cab, b["para_corpo"], raio)
		p.queue_free()
	get_tree().quit()


func _gravar(r: Resource, nome: String) -> void:
	var arq := Adornos.PASTA + nome + ".res"
	if FileAccess.file_exists(arq):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
	ResourceSaver.save(r, arq, ResourceSaver.FLAG_COMPRESS)


# ---------------------------------------------------------------- peças

func _peca(corpo: String, id: String, arq: String, d: Dictionary, para_corpo: Transform3D, raio: PackedFloat32Array) -> void:
	var cheia := _ler(arq, id, d, para_corpo)
	var leve := arq.trim_suffix(".bin") + "_leve.bin"
	var dados := {}
	if Array(Adornos.SOBRE_O_CABELO).any(func(c): return id.begins_with(c)):
		dados = _encaixe(cheia, para_corpo, raio, DEITAM.get(id, ""))
	elif id in PENDEM:
		dados = {"peito": _peitorais(corpo, cheia, para_corpo)}
	var tris := _malha(cheia, "%s__%s" % [corpo, id], dados, para_corpo)
	var poucos := _malha(_ler(leve, id, d, para_corpo) if FileAccess.file_exists(leve) else cheia.map(_aliviar), "%s__%s_leve" % [corpo, id], dados, para_corpo)
	print("peça ", corpo, " ", id, " ", tris, " triângulos, ", poucos, " na partida")


## As partes de um arquivo do gerar_adornos.py, já com os ossos: [[matéria, arrays], ...].
func _ler(arq: String, id: String, d: Dictionary, para_corpo: Transform3D) -> Array:
	var f := FileAccess.open(arq, FileAccess.READ)
	var cab: Array = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
	var de_corpo := para_corpo.affine_inverse()
	var pele: Array = Adornos.PELE_PESCOCO if id.begins_with("pescoco") else Adornos.PELE_CABECA
	var idx := ArmaduraPele.regiao(d, pele)
	var grade := ArmaduraPele._grade(d, ",".join(pele), idx)
	var permitidos := _binds(d, pele)
	var partes := []
	for c in cab:
		var nv := int(c["v"])
		var pos := f.get_buffer(nv * 12).to_float32_array()
		var nor := f.get_buffer(nv * 12).to_float32_array()
		var uvs := f.get_buffer(nv * 8).to_float32_array()
		var cor := f.get_buffer(nv * 16).to_float32_array()
		var apoio := f.get_buffer(nv * 12).to_float32_array()
		var ix := f.get_buffer(int(c["t"]) * 12).to_int32_array()
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		var uv := PackedVector2Array()
		var co := PackedColorArray()
		var ap := PackedFloat32Array()
		var ossos := PackedInt32Array()
		var pesos := PackedFloat32Array()
		var feitos := {}
		for i in nv:
			vs.append(de_corpo * Vector3(pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2]))
			ns.append((de_corpo.basis * Vector3(nor[i * 3], nor[i * 3 + 1], nor[i * 3 + 2])).normalized())
			uv.append(Vector2(uvs[i * 2], uvs[i * 2 + 1]))
			co.append(Color(cor[i * 4], cor[i * 4 + 1], cor[i * 4 + 2], cor[i * 4 + 3]))
			var a := Vector3(apoio[i * 3], apoio[i * 3 + 1], apoio[i * 3 + 2])
			ap.append_array([a.x, a.y, a.z, 0.0])
			var k := Vector3i((a * 2000.0).round())
			if not feitos.has(k):
				feitos[k] = _pesos(d, grade, idx, a, permitidos)
			for q in 4:
				ossos.append(feitos[k][0][q])
				pesos.append(feitos[k][1][q])
		_marcar_rigidas(ap)
		# a Godot usa a ordem contrária da do glTF
		for t in ix.size() / 3:
			var x := ix[t * 3 + 1]
			ix[t * 3 + 1] = ix[t * 3 + 2]
			ix[t * 3 + 2] = x
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_NORMAL] = ns
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_COLOR] = co
		arr[Mesh.ARRAY_CUSTOM0] = ap
		arr[Mesh.ARRAY_BONES] = ossos
		arr[Mesh.ARRAY_WEIGHTS] = pesos
		arr[Mesh.ARRAY_INDEX] = ix
		partes.append([String(c["materia"]), arr])
	return partes


## Os vértices seguidos com o mesmo apoio são uma parte rígida (pedra, chifre, lente): 1 no quarto número do apoio.
func _marcar_rigidas(ap: PackedFloat32Array) -> void:
	var i := 0
	while i < ap.size():
		var fim := i + 4
		while fim < ap.size() and ap[fim] == ap[i] and ap[fim + 1] == ap[i + 1] and ap[fim + 2] == ap[i + 2]:
			fim += 4
		if fim - i >= 12 * 4:
			for k in range(i, fim, 4):
				ap[k + 3] = 1.0
		i = fim


func _malha(partes: Array, nome: String, dados: Dictionary, para_corpo: Transform3D) -> int:
	var malha := ArrayMesh.new()
	for k in dados:
		malha.set_meta(k, dados[k])
	if dados.has("peito"):
		malha.add_blend_shape("peito")
		malha.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var tris := 0
	for p in partes:
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p[1], [_para_a_frente(p[1], para_corpo)] if dados.has("peito") else [], _de_longe(p[1]), AdornosCabelo.FORMATO)
		malha.surface_set_name(malha.get_surface_count() - 1, p[0])
		tris += (p[1][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	_gravar(malha, nome)
	return tris


## A barba dobrada para a frente a partir do queixo (a forma "peito" da malha), para cair por cima do peitoral.
func _para_a_frente(arr: Array, para_corpo: Transform3D) -> Array:
	var vs := (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var ns := (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var de_corpo := para_corpo.affine_inverse()
	for i in vs.size():
		var p := para_corpo * vs[i]
		var incl := (_dobra(p.y - 0.001) - _dobra(p.y + 0.001)) / 0.002 * DOBRA
		vs[i] = de_corpo * (p + Vector3(0, 0, _dobra(p.y) * DOBRA))
		var n := para_corpo.basis * ns[i]
		ns[i] = (de_corpo.basis * Vector3(n.x, n.y + incl * n.z, n.z)).normalized()
	var r := []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = vs
	r[Mesh.ARRAY_NORMAL] = ns
	return r


func _dobra(y: float) -> float:
	return smoothstep(DOBRA_Y, DOBRA_Y - 0.09, y)


## Quanto da forma "peito" a barba precisa em cada armadura, para a frente dela não entrar no peitoral.
func _peitorais(corpo: String, partes: Array, para_corpo: Transform3D) -> Dictionary:
	var frente := {}  # altura (de 8 em 8 mm) -> a frente da barba, no meio
	for p in partes:
		for v in p[1][Mesh.ARRAY_VERTEX]:
			var q: Vector3 = para_corpo * v
			if absf(q.x) < 0.02 and q.y < DOBRA_Y:
				var y := roundi(q.y / 0.008)
				frente[y] = maxf(float(frente.get(y, -1.0)), q.z)
	var r := {}
	for arq in DirAccess.get_files_at(ArmaduraPele.PASTA):
		var id := arq.get_slice("__", 1).trim_suffix(".res")
		if not arq.begins_with(corpo + "__") or not arq.ends_with(".res") or id.begins_with("cabelo") or id.begins_with("barba"):
			continue
		var malha := ArmaduraPele.malha_do_kit(corpo, id)
		var falta := 0.0
		for s in malha.get_surface_count():
			if not malha.surface_get_name(s).begins_with("peitoral"):
				continue
			var tri := malha.surface_get_arrays(s)
			var vs: PackedVector3Array = tri[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = tri[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):
				var a := para_corpo * vs[ix[t]]
				var b := para_corpo * vs[ix[t + 1]]
				var c := para_corpo * vs[ix[t + 2]]
				if minf(a.y, minf(b.y, c.y)) > DOBRA_Y or minf(a.x, minf(b.x, c.x)) > 0.02 or maxf(a.x, maxf(b.x, c.x)) < -0.02:
					continue
				for y in range(ceili(minf(a.y, minf(b.y, c.y)) / 0.008), floori(maxf(a.y, maxf(b.y, c.y)) / 0.008) + 1):
					if not frente.has(y) or _dobra(y * 0.008) < 0.15:
						continue
					for x in [-0.012, 0.0, 0.012]:
						var bate = Geometry3D.ray_intersects_triangle(Vector3(x, y * 0.008, 1.0), Vector3(0, 0, -1), a, b, c)
						if bate != null:
							falta = maxf(falta, ((bate as Vector3).z + SOBRA_PEITO - float(frente[y])) / _dobra(y * 0.008))
		if falta > 0.0:
			r[id] = snappedf(minf(falta, DOBRA_MAX) / DOBRA, 0.01)
	print("peitorais ", corpo, " ", r)
	return r


## A parte para a partida: o nível mais leve que muda menos de ERRO_LEVE, só com os vértices que ele usa.
func _aliviar(parte: Array) -> Array:
	var arr: Array = parte[1]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var niveis := _de_longe(arr)
	for erro in niveis:
		if erro <= ERRO_LEVE and (niveis[erro] as PackedInt32Array).size() < ix.size():
			ix = niveis[erro]
	var usados := {}
	for i in ix:
		usados[i] = true
	var fica := usados.keys()
	fica.sort()
	var novo := {}
	for i in fica:
		novo[i] = novo.size()
	var sai := []
	sai.resize(Mesh.ARRAY_MAX)
	for canal in [[Mesh.ARRAY_VERTEX, 1], [Mesh.ARRAY_NORMAL, 1], [Mesh.ARRAY_TEX_UV, 1], [Mesh.ARRAY_COLOR, 1], [Mesh.ARRAY_CUSTOM0, 4], [Mesh.ARRAY_BONES, 4], [Mesh.ARRAY_WEIGHTS, 4]]:
		var de = arr[canal[0]]
		var para = de.duplicate()
		para.resize(fica.size() * int(canal[1]))
		for i in fica.size():
			for k in int(canal[1]):
				para[i * int(canal[1]) + k] = de[int(fica[i]) * int(canal[1]) + k]
		sai[canal[0]] = para
	var ordem := PackedInt32Array()
	for i in ix:
		ordem.append(novo[i])
	sai[Mesh.ARRAY_INDEX] = ordem
	return [parte[0], sai]


## As versões com menos triângulos que a Godot escolhe sozinha conforme a distância, como nos modelos importados.
func _de_longe(arr: Array) -> Dictionary:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", AdornosCabelo.FORMATO)
	im.generate_lods(60.0, 25.0, [])
	var r := {}
	for i in im.get_surface_lod_count(0):
		r[im.get_surface_lod_size(0, i)] = im.get_surface_lod_indices(0, i)
	return r


func _binds(d: Dictionary, pele: Array) -> Dictionary:
	# números dos ossos (na skin) que mandam em algum vértice das partes permitidas
	var r := {}
	var bs: PackedInt32Array = d["ossos"]
	var ws: PackedFloat32Array = d["pesos"]
	var por: int = d["por"]
	for i in ArmaduraPele.regiao(d, pele):
		var m := 0
		for k in por:
			if ws[i * por + k] > ws[i * por + m]:
				m = k
		r[bs[i * por + m]] = true
	return r


## Ossos e pesos da pele em volta de `p` (média dos vértices mais perto), só com os ossos permitidos.
func _pesos(d: Dictionary, grade: Dictionary, idx: PackedInt32Array, p: Vector3, permitidos: Dictionary) -> Array:
	var bs: PackedInt32Array = d["ossos"]
	var ws: PackedFloat32Array = d["pesos"]
	var por: int = d["por"]
	var soma := {}
	for par in ArmaduraPele._perto(d, grade, p, 6, idx):
		var w := 1.0 / (float(par[0]) + 0.0001)
		for k in por:
			var o := bs[int(par[1]) * por + k]
			if permitidos.has(o):
				soma[o] = float(soma.get(o, 0.0)) + ws[int(par[1]) * por + k] * w
	var lista := soma.keys()
	lista.sort_custom(func(a, b): return soma[a] > soma[b])
	var total := 0.0
	for k in mini(4, lista.size()):
		total += float(soma[lista[k]])
	var ob := []
	var pe := []
	for k in 4:
		ob.append(int(lista[k]) if k < lista.size() else 0)
		pe.append(float(soma[lista[k]]) / total if k < lista.size() and total > 0.0 else 0.0)
	return [ob, pe]


# ---------------------------------------------------------------- rosto

## Marcos do rosto (iguais aos de tools/gerar_adornos.py) e onde cada um cai na pintura (tools/pintar_rosto.py).
const ALTURAS := {
	"jog_base_masculino": [1.90, 1.742, 1.679, 1.652, 1.588],
	"jog_base_feminino": [1.90, 1.745, 1.683, 1.657, 1.597],
}
const NA_PINTURA := [0.0, 0.5, 0.7, 0.785, 0.985]
const OLHO_X := {"jog_base_masculino": 0.048, "jog_base_feminino": 0.0475}
const OLHO_U := 0.15


## Meio da cabeça: o ângulo da pintura é contado dele.
const MEIO := {"jog_base_masculino": Vector3(0, 1.775, -0.01), "jog_base_feminino": Vector3(0, 1.775, -0.027)}


## A pele do rosto de novo, com UV de frente (a pintura é a mesma nos dois corpos: olhos, nariz, boca e queixo de cada
## um caem no mesmo lugar dela).
func _rosto(corpo: String, mi: MeshInstance3D, d: Dictionary, para_corpo: Transform3D) -> void:
	var pos: PackedVector3Array = d["pos"]
	var dom: PackedStringArray = d["dom"]
	var arr := mi.mesh.surface_get_arrays(0)
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var meio: Vector3 = MEIO[corpo]
	var alt: Array = ALTURAS[corpo]
	var olho_z := 0.0
	for p in pos:  # a pele na altura do olho
		if absf(p.y - alt[1]) < 0.008 and absf(p.x - OLHO_X[corpo]) < 0.012:
			olho_z = maxf(olho_z, p.z)
	var ang := atan2(OLHO_X[corpo], olho_z - meio.z)
	var uv := PackedVector2Array()
	uv.resize(pos.size())
	for i in pos.size():
		var p := pos[i]
		var u := 0.5 + atan2(p.x, p.z - meio.z) / ang * OLHO_U
		var v := 0.0
		for k in 4:
			if p.y <= alt[k] or k == 0:
				v = lerpf(NA_PINTURA[k], NA_PINTURA[k + 1], (alt[k] - p.y) / (alt[k] - alt[k + 1]))
		uv[i] = Vector2(u, v)
	var novo := {}
	var fica := PackedInt32Array()
	for t in ix.size() / 3:
		var q := [ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]]
		# o triângulo da beira entra inteiro: a pintura acaba antes dela (pintar_rosto.py) e a textura não se repete
		if not q.all(func(i): return dom[i] in ["Head", "HeadTop_End", "Neck"]) or not q.any(func(i): return Rect2(0, 0, 1, 1).has_point(uv[i])):
			continue
		for i in q:
			if not novo.has(i):
				novo[i] = novo.size()
			fica.append(novo[i])
	var sai := []
	sai.resize(Mesh.ARRAY_MAX)
	var por: int = d["por"]
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var u2 := PackedVector2Array()
	var ob := PackedInt32Array()
	var pe := PackedFloat32Array()
	for i in novo:
		vs.append(arr[Mesh.ARRAY_VERTEX][i])
		ns.append(arr[Mesh.ARRAY_NORMAL][i])
		u2.append(uv[i])
		for k in por:
			ob.append(arr[Mesh.ARRAY_BONES][i * por + k])
			pe.append(arr[Mesh.ARRAY_WEIGHTS][i * por + k])
	sai[Mesh.ARRAY_VERTEX] = vs
	sai[Mesh.ARRAY_NORMAL] = ns
	sai[Mesh.ARRAY_TEX_UV] = u2
	sai[Mesh.ARRAY_BONES] = ob
	sai[Mesh.ARRAY_WEIGHTS] = pe
	sai[Mesh.ARRAY_INDEX] = fica
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sai, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if por == 8 else 0)
	malha.surface_set_name(0, "rosto")
	_gravar(malha, corpo + "__rosto")
	print("rosto ", corpo, " ", fica.size() / 3, " triângulos, olho a ", rad_to_deg(ang), " graus")


# ---------------------------------------------------------------- mapas em volta da cabeça (adornos_cabelo.gd)

## Passa por cada ponto do mapa que um raio na horizontal, saindo do eixo da cabeça, vê através de cada triângulo:
## `f(ponto do mapa, raio)`.
func _varrer(vs: PackedVector3Array, ix: PackedInt32Array, f: Callable) -> void:
	for t in range(0, ix.size(), 3):
		var a := vs[ix[t]]
		var b := vs[ix[t + 1]]
		var c := vs[ix[t + 2]]
		var y0 := maxi(int(ceil((minf(a.y, minf(b.y, c.y)) - AdornosCabelo.MAPA_Y) / AdornosCabelo.PASSO)), 0)
		var y1 := mini(int(floor((maxf(a.y, maxf(b.y, c.y)) - AdornosCabelo.MAPA_Y) / AdornosCabelo.PASSO)), H - 1)
		if y1 < y0:
			continue
		var g := atan2(a.x, a.z)
		var gb := g + wrapf(atan2(b.x, b.z) - g, -PI, PI)
		var gc := g + wrapf(atan2(c.x, c.z) - g, -PI, PI)
		var x0 := int(ceil(minf(g, minf(gb, gc)) / TAU * W))
		var x1 := int(floor(maxf(g, maxf(gb, gc)) / TAU * W))
		if x1 - x0 > W / 3:
			continue  # triângulo no topo da cabeça, em volta do eixo
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var ang := float(x) / W * TAU
				var de := Vector3(0.0, AdornosCabelo.MAPA_Y + y * AdornosCabelo.PASSO, 0.0)
				var bate = Geometry3D.ray_intersects_triangle(de, Vector3(sin(ang), 0.0, cos(ang)), a, b, c)
				if bate != null:
					f.call(y * W + posmod(x, W), (bate as Vector3).distance_to(de))


## Raio da pele em cada ponto do mapa, sem as orelhas (a faixa passa por fora delas).
func _raio_da_cabeca(d: Dictionary) -> PackedFloat32Array:
	var pos: PackedVector3Array = d["pos"]
	var tri: PackedInt32Array = d["tri"]
	var ix := PackedInt32Array()
	for t in range(0, tri.size(), 3):
		var c := (pos[tri[t]] + pos[tri[t + 1]] + pos[tri[t + 2]]) / 3.0
		if c.y > 1.6 and not (absf(c.x) > 0.104 and c.y > 1.675 and c.y < 1.768 and c.z < 0.03):
			ix.append_array([tri[t], tri[t + 1], tri[t + 2]])
	var r := PackedFloat32Array()
	r.resize(W * H)
	_varrer(pos, ix, func(i: int, q: float) -> void: r[i] = maxf(r[i], q))
	# os buracos das orelhas, com a pele dos dois lados
	for y in H:
		for x in W:
			if r[y * W + x] > 0.0:
				continue
			var e := 1
			while e < W / 2 and r[y * W + posmod(x - e, W)] <= 0.0:
				e += 1
			var s := 1
			while s < W / 2 and r[y * W + (x + s) % W] <= 0.0:
				s += 1
			r[y * W + x] = -lerpf(absf(r[y * W + posmod(x - e, W)]), absf(r[y * W + (x + s) % W]), float(e) / (e + s))
	for i in r.size():
		r[i] = absf(r[i])
	return r


func _do_raio(raio: PackedFloat32Array, p: Vector3) -> float:
	var h := clampf((p.y - AdornosCabelo.MAPA_Y) / AdornosCabelo.PASSO, 0.0, H - 1.001)
	var u := fposmod(atan2(p.x, p.z) / TAU, 1.0) * W
	var x := int(u) % W
	var x2 := (x + 1) % W
	var y := int(h)
	return lerpf(lerpf(raio[y * W + x], raio[y * W + x2], u - floorf(u)), lerpf(raio[(y + 1) * W + x], raio[(y + 1) * W + x2], u - floorf(u)), h - y)


## O que o jogo precisa saber de uma peça que dá a volta na cabeça (metadados da malha, adornos_cabelo.gd). Vazio para as
## que ficam só no rosto (óculos, monóculo).
func _encaixe(partes: Array, para_corpo: Transform3D, raio: PackedFloat32Array, deita: String) -> Dictionary:
	var dentro := PackedFloat32Array()
	dentro.resize(W * H)
	dentro.fill(1.0)
	var linha := PackedVector2Array()
	linha.resize(W)
	linha.fill(Vector2(INF, -INF))
	var presa := PackedByteArray()
	presa.resize(W)
	var longe := []
	var em_pe: float = EM_PE.get(deita, INF)
	for parte in partes:
		var arr: Array = parte[1]
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ap: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in vs.size():
			var p := para_corpo * vs[i]
			var x := int(round(fposmod(atan2(p.x, p.z) / TAU, 1.0) * W)) % W
			if ap[i * 4 + 3] > 0.5:
				if ap[i * 4 + 1] < 1.72 and p.z > 0.0:  # apoiado no nariz: o tapa-olho
					presa[x] = 1
				continue
			if p.y > ap[i * 4 + 1] + em_pe:
				continue
			linha[x] = Vector2(minf(linha[x].x, p.y), maxf(linha[x].y, p.y))
			longe.append(Vector2(p.x, p.z).length() - _do_raio(raio, p))
		for t in range(0, ix.size(), 3):
			var a := para_corpo * vs[ix[t]]
			var b := para_corpo * vs[ix[t + 1]]
			var c := para_corpo * vs[ix[t + 2]]
			if minf(a.y, minf(b.y, c.y)) > ap[ix[t] * 4 + 1] + em_pe:
				continue
			var n := clampi(int(ceil(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.0025)), 1, 24)
			for u in n + 1:
				for v in n + 1 - u:
					var p := a + (b - a) * (float(u) / n) + (c - a) * (float(v) / n)
					var y := int(round((p.y - AdornosCabelo.MAPA_Y) / AdornosCabelo.PASSO))
					if y < 0 or y >= H:
						continue
					var fora := Vector2(p.x, p.z).length() - _do_raio(raio, p)
					if fora < APERTA_ATE:
						var i := y * W + int(round(fposmod(atan2(p.x, p.z) / TAU, 1.0) * W)) % W
						dentro[i] = minf(dentro[i], maxf(fora - 0.0010, 0.0002))
	var cheias := 0
	for x in W:
		cheias += int(linha[x].y >= linha[x].x)
	if cheias < W * 0.7:
		return {}
	for x in W:  # colunas em que não caiu nenhum vértice
		var e := 1
		while linha[x].y < linha[x].x and e < 8:
			linha[x] = linha[posmod(x - e, W)] if linha[posmod(x - e, W)].y >= linha[posmod(x - e, W)].x else linha[(x + e) % W]
			e += 1
	longe.sort()
	var r := {
		"aperto": Image.create_from_data(W, H, false, Image.FORMAT_RF, _abrir(dentro, raio).to_byte_array()),
		"linha": linha, "presa": presa, "grossura": float(longe[int(longe.size() * 0.9)]),
	}
	if deita != "":
		r["deita"] = deita
	return r


## Longe da peça o cabelo pode ir abrindo (ABRE): o menor valor em volta, mais a distância até ele e o quanto a cabeça
## recua no caminho (no alto dela a pele foge do cabelo, e ele não precisa ir atrás). Um ponto do mapa em volta da peça
## ainda fica apertado, senão os triângulos do cabelo atravessariam uma corrente fina.
func _abrir(m: PackedFloat32Array, raio: PackedFloat32Array) -> PackedFloat32Array:
	var r := m.duplicate()
	for i in W * H:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var y := i / W + dy
				if y >= 0 and y < H:
					r[i] = minf(r[i], m[y * W + posmod(i % W + dx, W)])
	var passos := []
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			if dx != 0 or dy != 0:
				passos.append([dx, dy, Vector2(dx * AdornosCabelo.ARCO, dy * AdornosCabelo.PASSO).length() * ABRE])
	for vez in 3:
		for ida in 2:
			for k in W * H:
				var i := k if ida == 0 else W * H - 1 - k
				var x := i % W
				var y := i / W
				for q in passos:
					var y2: int = y + q[1]
					if y2 >= 0 and y2 < H:
						r[i] = minf(r[i], r[y2 * W + posmod(x + q[0], W)] + q[2] + maxf(raio[y2 * W + x] - raio[i], 0.0))
	return r


## Quanto o cabelo sai da pele em cada ponto do mapa (R) e, atrás do rabo de cavalo e da trança, a distância que separa o
## cabelo da cabeça do que está solto por cima dele (G; 0 = nada solto).
func _volume(corpo: String, cab: String, para_corpo: Transform3D, raio: PackedFloat32Array) -> void:
	var malha := ArmaduraPele.malha_do_kit(corpo, cab)
	if malha == null:
		return
	var rabo := String(VJ.CABELOS[cab].get("mechas", "")) == "rabo"
	var alto := PackedFloat32Array()
	var solto := PackedFloat32Array()
	var touca := PackedByteArray()
	alto.resize(W * H)
	solto.resize(W * H)
	touca.resize(W * H)
	var camadas := []
	camadas.resize(W * H)
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var vs := PackedVector3Array()
		for v in arr[Mesh.ARRAY_VERTEX]:
			vs.append(para_corpo * v)
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if malha.surface_get_name(s) == "touca":
			var cor: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			var opaca := PackedInt32Array()
			for t in range(0, ix.size(), 3):
				if maxf(cor[ix[t]].a, maxf(cor[ix[t + 1]].a, cor[ix[t + 2]].a)) > 0.3:
					opaca.append_array([ix[t], ix[t + 1], ix[t + 2]])
			_varrer(vs, opaca, func(i: int, _q: float) -> void: touca[i] = 1)
			continue
		_varrer(vs, ix, func(i: int, q: float) -> void:
			if q > raio[i]:
				if camadas[i] == null:
					camadas[i] = []
				camadas[i].append(q - raio[i]))
	for i in W * H:
		if camadas[i] == null:
			continue
		var c: Array = camadas[i]
		c.sort()
		alto[i] = c[-1]
		if rabo and absi(i % W - W / 2) < W / 5 and c.size() > 1:
			for k in range(1, c.size()):
				if c[k] - c[k - 1] > 0.002:
					alto[i] = c[k - 1]
					solto[i] = (c[k] + c[k - 1]) * 0.5
					break
	# os lados do rabo também são soltos
	for vez in 4:
		var antes := solto.duplicate()
		for i in W * H:
			if antes[i] > 0.0:
				continue
			var soma := 0.0
			var n := 0
			for q in [-1, 1, -W, W]:
				var j: int = i + q if absi(q) == W else (i / W) * W + posmod(i % W + q, W)
				if j >= 0 and j < W * H and antes[j] > 0.0:
					soma += antes[j]
					n += 1
			if n > 0:
				solto[i] = maxf(soma / n, alto[i] + 0.0015)
	var maior := 0.0
	var dados := PackedFloat32Array()
	for i in W * H:
		if touca[i]:
			alto[i] = maxf(alto[i], AdornosCabelo.TOUCA)
		maior = maxf(maior, alto[i])
		dados.append_array([alto[i], solto[i]])
	_gravar(Image.create_from_data(W, H, false, Image.FORMAT_RGF, dados.to_byte_array()), "%s__volume_%s" % [corpo, cab])
	print("volume ", corpo, " ", cab, " até ", snappedf(maior, 0.001), " m")


# ---------------------------------------------------------------- texturas

func _texturas(so: PackedStringArray) -> void:
	for arq in DirAccess.get_files_at(pasta):
		if not arq.ends_with(".png"):
			continue
		var id := arq.trim_suffix(".png")
		if not so.is_empty() and not Array(so).any(func(x): return id.begins_with(x)):
			continue
		var img := Image.load_from_file(pasta.path_join(arq))
		img.generate_mipmaps()
		img.compress(Image.COMPRESS_S3TC)
		_gravar(ImageTexture.create_from_image(img), id)
		print("textura ", id, " ", img.get_size(), " formato ", img.get_format())
