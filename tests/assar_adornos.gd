## Assa os bigodes e adornos do personagem: lê as peças de tools/gerar_adornos.py e as pinturas de
## tools/pintar_rosto.py (as duas na mesma pasta) e grava em assets/modelos/tripo/adornos/ as malhas com os ossos do
## corpo, a segunda pele do rosto, o volume de cada cabelo e as texturas com mipmaps.
## Cada peça sai em duas malhas, a cheia e a "_leve" da partida (o que não traz a versão leve pronta é simplificado aqui).
## ADORNOS=<pasta> [PECAS=bigode,cabeca_03] [PARTES=pecas,rosto,volume,texturas] \
##   godot --headless --path . res://tests/assar_adornos.tscn
## "volume": refazer quando mudar um corpo, um cabelo ou o encaixe dele (depois de tests/assar_cabelos.tscn).
extends Node

const VJ = preload("res://scripts/visual_jogador.gd")
const Adornos = preload("res://scripts/adornos.gd")
const ArmaduraPele = preload("res://scripts/armadura_pele.gd")

## Quanto o cabelo pode sair da pele e ainda contar como volume (m): o que passa disso é rabo, coque ou mecha solta.
const VOLUME_MAX := 0.05
const FOLGA_CABELO := 0.0015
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
		if partes.is_empty() or "pecas" in partes:
			for arq in DirAccess.get_files_at(pasta):
				if not arq.begins_with(corpo + "__") or not arq.ends_with(".bin") or arq.ends_with("_leve.bin"):
					continue
				var id := arq.get_slice("__", 1).trim_suffix(".bin")
				if so.is_empty() or Array(so).any(func(x): return id.begins_with(x)):
					_peca(corpo, id, pasta.path_join(arq), d, b["para_corpo"])
		if partes.is_empty() or "rosto" in partes:
			_rosto(corpo, b["mi"], d, b["para_corpo"])
		if partes.is_empty() or "volume" in partes:
			for cab in VJ.CABELOS:
				if cab != "":
					_volume(corpo, cab, d, b["para_corpo"])
		p.queue_free()
	get_tree().quit()


func _gravar(r: Resource, nome: String) -> void:
	var arq := Adornos.PASTA + nome + ".res"
	if FileAccess.file_exists(arq):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
	ResourceSaver.save(r, arq, ResourceSaver.FLAG_COMPRESS)


# ---------------------------------------------------------------- peças

func _peca(corpo: String, id: String, arq: String, d: Dictionary, para_corpo: Transform3D) -> void:
	var cheia := _ler(arq, id, d, para_corpo)
	var leve := arq.trim_suffix(".bin") + "_leve.bin"
	var tris := _malha(cheia, "%s__%s" % [corpo, id])
	var poucos := _malha(_ler(leve, id, d, para_corpo) if FileAccess.file_exists(leve) else cheia.map(_aliviar), "%s__%s_leve" % [corpo, id])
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


func _malha(partes: Array, nome: String) -> int:
	var malha := ArrayMesh.new()
	var tris := 0
	for p in partes:
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p[1], [], _de_longe(p[1]), Adornos.FORMATO)
		malha.surface_set_name(malha.get_surface_count() - 1, p[0])
		tris += (p[1][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	_gravar(malha, nome)
	return tris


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
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, null, "", Adornos.FORMATO)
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


## A pele do rosto de novo, com UV de frente (a pintura é a mesma nos dois corpos: olhos, nariz, boca e queixo de cada
## um caem no mesmo lugar dela).
func _rosto(corpo: String, mi: MeshInstance3D, d: Dictionary, para_corpo: Transform3D) -> void:
	var pos: PackedVector3Array = d["pos"]
	var dom: PackedStringArray = d["dom"]
	var arr := mi.mesh.surface_get_arrays(0)
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var meio: Vector3 = Adornos.MEIO[corpo]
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
		var ok := true
		for i in q:
			ok = ok and dom[i] in ["Head", "HeadTop_End", "Neck"] and uv[i].x > 0.0 and uv[i].x < 1.0 and uv[i].y > 0.0 and uv[i].y < 1.0
		if not ok:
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


# ---------------------------------------------------------------- volume dos cabelos

## Raio de fora de uma malha em cada direção do mapa (0 onde não há nada). `teto`: ignora o que passa dele.
func _raios(vs: PackedVector3Array, ix: PackedInt32Array, t: Transform3D, meio: Vector3, teto := PackedFloat32Array()) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(Adornos.MAPA_W * Adornos.MAPA_H)
	for k in ix.size() / 3:
		var a := t * vs[ix[k * 3]] - meio
		var b := t * vs[ix[k * 3 + 1]] - meio
		var c := t * vs[ix[k * 3 + 2]] - meio
		var lado := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
		var n := clampi(int(lado / 0.004), 1, 40)
		for u in n + 1:
			for v in n + 1 - u:
				var p := a + (b - a) * (float(u) / n) + (c - a) * (float(v) / n)
				var q := Adornos._no_mapa(p)
				var o := (int(round(q.y)) * Adornos.MAPA_W) + int(round(q.x)) % Adornos.MAPA_W
				var alto := p.length()
				if (teto.is_empty() or alto < teto[o]) and alto > r[o]:
					r[o] = alto
	return r


func _volume(corpo: String, cab: String, d: Dictionary, para_corpo: Transform3D) -> void:
	var malha := ArmaduraPele.malha_do_kit(corpo, cab)
	if malha == null:
		return
	var w := Adornos.MAPA_W
	var h := Adornos.MAPA_H
	var meio: Vector3 = Adornos.MEIO[corpo]
	if not d.has("raio_da_pele"):
		d["raio_da_pele"] = _pele_em_volta(d, meio)
	var pele: PackedFloat32Array = d["raio_da_pele"]
	var teto := PackedFloat32Array()
	for x in pele:
		teto.append(x + VOLUME_MAX)
	var fora := PackedFloat32Array()
	fora.resize(w * h)
	for s in malha.get_surface_count():
		if malha.surface_get_name(s) == "touca":
			continue
		var arr := malha.surface_get_arrays(s)
		var r := _raios(arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_INDEX], para_corpo, meio, teto)
		for i in r.size():
			if r[i] > 0.0:
				fora[i] = maxf(fora[i], r[i] - pele[i] + FOLGA_CABELO)
	fora = _sem_pontas(fora)
	# a peça é dura: vale o maior volume em volta, e a passagem de um ponto ao outro é macia
	fora = _dilatar(fora, 1)
	for k in 2:
		fora = _borrar(fora)
	var img := Image.create(w, h, false, Image.FORMAT_RF)
	var maior := 0.0
	for i in fora.size():
		img.set_pixel(i % w, i / w, Color(fora[i], 0, 0))
		maior = maxf(maior, fora[i])
	_gravar(img, "%s__volume_%s" % [corpo, cab])
	print("volume ", corpo, " ", cab, " até ", snappedf(maior, 0.001), " m")


## Raio da pele da cabeça em cada direção, sem as orelhas (a faixa passa por fora delas).
func _pele_em_volta(d: Dictionary, meio: Vector3) -> PackedFloat32Array:
	var pos: PackedVector3Array = d["pos"]
	var mi_ix: PackedInt32Array = d["tri"]
	var ix := PackedInt32Array()
	for t in mi_ix.size() / 3:
		var c := (pos[mi_ix[t * 3]] + pos[mi_ix[t * 3 + 1]] + pos[mi_ix[t * 3 + 2]]) / 3.0
		if c.y > 1.45 and not (absf(c.x) > 0.104 and c.y > 1.675 and c.y < 1.768 and c.z < 0.03):
			ix.append_array([mi_ix[t * 3], mi_ix[t * 3 + 1], mi_ix[t * 3 + 2]])
	return _raios(pos, ix, Transform3D.IDENTITY, meio)


## Uma ponta de cabelo sozinha não empurra a faixa inteira (ela fica por cima da faixa, como no cabelo de verdade).
func _sem_pontas(m: PackedFloat32Array) -> PackedFloat32Array:
	var w := Adornos.MAPA_W
	var h := Adornos.MAPA_H
	var r := m.duplicate()
	for y in h:
		for x in w:
			var soma := 0.0
			for dy in range(-1, 2):
				for dx in range(-4, 5):
					soma += m[clampi(y + dy, 0, h - 1) * w + posmod(x + dx, w)]
			r[y * w + x] = minf(m[y * w + x], soma / 27.0 * 1.1 + 0.003)
	return r


func _dilatar(m: PackedFloat32Array, n: int) -> PackedFloat32Array:
	var w := Adornos.MAPA_W
	var h := Adornos.MAPA_H
	var r := m.duplicate()
	for y in h:
		for x in w:
			for dy in range(-n, n + 1):
				for dx in range(-n, n + 1):
					r[y * w + x] = maxf(r[y * w + x], m[clampi(y + dy, 0, h - 1) * w + posmod(x + dx, w)])
	return r


func _borrar(m: PackedFloat32Array) -> PackedFloat32Array:
	var w := Adornos.MAPA_W
	var h := Adornos.MAPA_H
	var r := m.duplicate()
	for y in h:
		for x in w:
			var s := 0.0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					s += m[clampi(y + dy, 0, h - 1) * w + posmod(x + dx, w)]
			r[y * w + x] = s / 9.0
	return r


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
