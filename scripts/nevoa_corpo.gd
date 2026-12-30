## Corpo de fumaça de verdade dos monstros da névoa (Enfumado, Vulto, Rastejante e Brumeiro). A malha deles vem com a máscara de
## tools/blender/noite.py na cor dos vértices e aqui vira três:
##   a sólida: capuz, capa, garras, com o shader de sempre (inimigo_tripo.gdshader): é ela que pisca, acende e ganha contorno;
##   o miolo: a parte de fumaça encolhida, escura e roída (vfx/nevoa_miolo.gdshaderinc);
##   os tufos: este nó, dezenas de quadros de fumaça presos aos ossos, num desenho só (vfx/nevoa_tufos.gdshaderinc).
## Só visual. Quem chama é inimigo_tripo.gd: vestir() ao montar e seguir() a cada quadro.
extends MeshInstance3D

const SH_MIOLO := preload("res://scripts/vfx/nevoa_miolo.gdshader")
const SH_MIOLO_MORTE := preload("res://scripts/vfx/nevoa_miolo_morte.gdshader")
const SH_TUFOS := preload("res://scripts/vfx/nevoa_tufos.gdshader")
const SH_TUFOS_MORTE := preload("res://scripts/vfx/nevoa_tufos_morte.gdshader")
const RUIDOS := preload("res://assets/efeitos/vfx_ruidos.png")
const Camadas := preload("res://scripts/vfx_camadas.gd")
const Modelos := preload("res://scripts/modelos.gd")
## Na máscara: acima disto o triângulo é de pano ou garra.
const SOLIDO := 0.5
## O azul da máscara guarda o raio do tufo que nasce ali (fração disto, no tamanho do arquivo).
const RAIO_MAX := 0.25
## Um em cada tantos tufos é fiapo: se solta, sobe e fica para trás.
const FIAPOS := 3

static var _partes := {}

var solida: MeshInstance3D
var miolo: MeshInstance3D
var _ant := Vector3.INF
var _vel := Vector3.ZERO
var _luz := Vector2.ZERO


## Troca a malha de `corpo` pela parte sólida e põe o miolo e os tufos ao lado dela, no mesmo esqueleto.
## `op`: cor, cor_clara, cor_brasa, brasa, alfa, tam, encolhe, luar.
static func vestir(corpo: MeshInstance3D, op: Dictionary) -> MeshInstance3D:
	var partes := _separar(corpo.mesh)
	if partes.is_empty():
		return null
	var no: MeshInstance3D = new()
	no.solida = corpo
	no.miolo = MeshInstance3D.new()
	no.name = "Tufos"
	no.miolo.name = "Miolo"
	corpo.mesh = partes[0]
	no.miolo.mesh = partes[1]
	no.mesh = partes[2]
	for mi: MeshInstance3D in [no.miolo, no]:
		mi.material_override = _material(SH_MIOLO if mi == no.miolo else SH_TUFOS, SH_MIOLO_MORTE if mi == no.miolo else SH_TUFOS_MORTE, op)
		mi.transform = corpo.transform
		mi.skin = corpo.skin
		mi.add_to_group("sem_realce")
		corpo.add_sibling(mi)
		mi.skeleton = corpo.skeleton
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.extra_cull_margin = 0.6
	return no


static func _material(sh: Shader, morte: Shader, op: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_meta("morte", morte)
	m.set_shader_parameter("ruidos", RUIDOS)
	for p: String in ["cor", "cor_clara", "cor_brasa", "brasa", "alfa", "tam", "encolhe", "luar"]:
		if op.has(p):
			m.set_shader_parameter(p, op[p])
	m.set_shader_parameter("quantos", 0.55 if Camadas.baixa() else 1.0)
	return m


## A cada quadro: a fumaça fica para trás de quem anda, acende com o corpo e se vai com ele (`fim` 0 a 1, na morte).
func seguir(delta: float, fim: float = 0.0) -> void:
	var p := solida.global_position
	if _ant != Vector3.INF and delta > 0.0:
		var v := (p - _ant) / delta
		if v.length() < 30.0:  # o Vulto que some e reaparece não risca o mapa
			_vel = _vel.lerp(v.limit_length(7.0), minf(1.0, delta * 7.0))
	_ant = p
	var mat := material_override as ShaderMaterial
	var m := miolo.material_override as ShaderMaterial
	mat.set_shader_parameter("arrasto", -_vel)
	if fim > 0.0:
		mat.set_shader_parameter("fim", fim)
		m.set_shader_parameter("fim", fim)
	var corpo := solida.material_override as ShaderMaterial
	if corpo == null:
		return
	var b = corpo.get_shader_parameter("brilho")
	var q = corpo.get_shader_parameter("preparo")
	var luz := Vector2(b if b != null else 0.0, q if q != null else 0.0)
	if luz != _luz:
		_luz = luz
		for x: ShaderMaterial in [mat, m]:
			x.set_shader_parameter("brilho", luz.x)
			x.set_shader_parameter("preparo", luz.y)
			if luz.y > 0.0:
				x.set_shader_parameter("cor_preparo", corpo.get_shader_parameter("cor_preparo"))


## [sólida, miolo, tufos] de uma malha com a máscara. Uma conta só por malha.
static func _separar(malha: Mesh) -> Array:
	var chave = Modelos.chave_malha(malha)
	if _partes.has(chave):
		return _partes[chave]
	var a := malha.surface_get_arrays(0)
	if a[Mesh.ARRAY_COLOR] == null or a[Mesh.ARRAY_BONES] == null:
		_partes[chave] = []
		return []
	var cores: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var duros := PackedInt32Array()
	var moles := PackedInt32Array()
	for i in range(0, idx.size(), 3):
		var k := cores[idx[i]].r + cores[idx[i + 1]].r + cores[idx[i + 2]].r
		var tri := idx.slice(i, i + 3)
		if k >= 3.0 * SOLIDO:
			duros.append_array(tri)
		if k < 3.0 * (SOLIDO + 0.35):  # o miolo entra por baixo da beira do pano
			moles.append_array(tri)
	_partes[chave] = [_so(a, duros, malha), _so(a, moles, malha), _tufos(a, malha)]
	return _partes[chave]


## Malha só com estes triângulos, sem os vértices que sobram.
static func _so(a: Array, idx: PackedInt32Array, de: Mesh) -> ArrayMesh:
	var n: int = (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var novo := PackedInt32Array()
	novo.resize(n)
	novo.fill(-1)
	var quais := PackedInt32Array()
	for i in idx.size():
		var v := idx[i]
		if novo[v] < 0:
			novo[v] = quais.size()
			quais.append(v)
		idx[i] = novo[v]
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for t in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		if a[t] == null:
			continue
		var passo: int = a[t].size() / n
		var saida = a[t].duplicate()
		saida.resize(quais.size() * passo)
		for i in quais.size():
			for j in passo:
				saida[i * passo + j] = a[t][quais[i] * passo + j]
		b[t] = saida
	b[Mesh.ARRAY_INDEX] = idx
	return _malha(b, de)


static func _tufos(a: Array, de: Mesh) -> ArrayMesh:
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var cores: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var por := (a[Mesh.ARRAY_BONES] as PackedInt32Array).size() / pos.size()
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cs := PackedColorArray()
	var ossos := PackedInt32Array()
	var pesos := PackedFloat32Array()
	var idx := PackedInt32Array()
	var vistos := {}
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 7
	for v in pos.size():
		if cores[v].b < 0.02 or vistos.has(pos[v].snappedf(0.0005)):
			continue
		vistos[pos[v].snappedf(0.0005)] = true
		var raio := cores[v].b * RAIO_MAX
		var c := Color(1.0 if vistos.size() % FIAPOS == 0 else 0.0, cores[v].g, sorte.randf(), 1.0)
		var s := Vector2(raio, sorte.randf())
		var base := vs.size()
		for q in 4:
			vs.append(pos[v] - nor[v] * raio * 0.45)
			ns.append(nor[v])
			uv.append(Vector2(q & 1, q >> 1))
			uv2.append(s)
			cs.append(c)
			ossos.append_array((a[Mesh.ARRAY_BONES] as PackedInt32Array).slice(v * por, (v + 1) * por))
			pesos.append_array((a[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).slice(v * por, (v + 1) * por))
		idx.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])
	if vs.is_empty():
		return null
	b[Mesh.ARRAY_VERTEX] = vs
	b[Mesh.ARRAY_NORMAL] = ns
	b[Mesh.ARRAY_TEX_UV] = uv
	b[Mesh.ARRAY_TEX_UV2] = uv2
	b[Mesh.ARRAY_COLOR] = cs
	b[Mesh.ARRAY_BONES] = ossos
	b[Mesh.ARRAY_WEIGHTS] = pesos
	b[Mesh.ARRAY_INDEX] = idx
	return _malha(b, null)


static func _malha(b: Array, de: Mesh) -> ArrayMesh:
	var m := ArrayMesh.new()
	var bits := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if b[Mesh.ARRAY_BONES].size() == b[Mesh.ARRAY_VERTEX].size() * 8 else 0
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {}, bits)
	if de != null:
		m.surface_set_material(0, de.surface_get_material(0))
	return m
