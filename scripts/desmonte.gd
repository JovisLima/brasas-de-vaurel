## Parte em pedaços o que estiver de pé (casas, muros, torres, bancas) e deixa tudo desabar, sem modelo quebrado feito antes
## e sem física: a malha é repartida aqui em blocos, e quem os faz voar, bater no chão e ficar é o vfx/desmonte.gdshader.
## SÓ VISUAL e sem volta: quem chama não vai mais precisar da construção inteira (queda_sino.gd, no fim da temporada).
##   preparar(malhas)   lê as malhas e reparte em segundo plano; chamar antes, com tempo (uma malha por quadro)
##   derrubar(...)      troca cada peça pela partida; `relogio(t)` a cada quadro faz a queda andar
extends RefCounted

const SHADER := preload("res://scripts/vfx/desmonte.gdshader")

## Tamanho (m) dos blocos.
const BLOCO := 0.95
## Malha com mais triângulos que isto não é repartida: some na poeira.
const TRIS_MAX := 40000

## [malha, escala] -> malha partida (null = ainda no forno).
var _prontas := {}
var _fila: Array = []
var _tarefas: Array = []
var _materiais := {}


## Escala da peça no mundo, arredondada: peças iguais do mesmo tamanho dividem a malha partida.
static func _escala(mi: MeshInstance3D) -> Vector3:
	return mi.global_transform.basis.get_scale().snapped(Vector3.ONE * 0.05).clamp(Vector3.ONE * 0.05, Vector3.ONE * 1000.0)


static func _chave(mi: MeshInstance3D, bloco: float) -> Array:
	return [mi.mesh.get_rid(), _escala(mi), bloco]


func preparar(malhas: Array, bloco: float = BLOCO) -> void:
	for mi: MeshInstance3D in malhas:
		var chave := _chave(mi, bloco)
		if not _prontas.has(chave):
			_prontas[chave] = null
			_fila.append([chave, mi.mesh, _escala(mi), bloco])


## Um passo da preparação: lê uma malha da placa de vídeo e recolhe as que ficaram prontas. true = acabou tudo.
func andar() -> bool:
	if not _fila.is_empty():
		var f: Array = _fila.pop_front()
		var dados: Array = []
		var malha: Mesh = f[1]
		var tris := 0
		for s in malha.get_surface_count():
			var a := malha.surface_get_arrays(s)
			dados.append(a)
			tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if a[Mesh.ARRAY_INDEX] != null else 0
		if tris > 0 and tris <= TRIS_MAX:
			var saida: Array = []
			var id := WorkerThreadPool.add_task(func() -> void:
				for a in dados:
					saida.append(repartir(a, f[2], f[3])))
			_tarefas.append([id, f[0], saida])
	for i in range(_tarefas.size() - 1, -1, -1):
		var tf: Array = _tarefas[i]
		if WorkerThreadPool.is_task_completed(tf[0]):
			_recolher(tf)
			_tarefas.remove_at(i)
	return _fila.is_empty() and _tarefas.is_empty()


func _recolher(tf: Array) -> void:
	WorkerThreadPool.wait_for_task_completion(tf[0])
	var malha := ArrayMesh.new()
	for a: Array in tf[2]:
		if a.is_empty():
			_prontas[tf[1]] = null
			return
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_prontas[tf[1]] = malha


## O jogo está fechando a cena: nenhuma tarefa pode ficar para trás.
func largar() -> void:
	_fila.clear()
	for tf in _tarefas:
		WorkerThreadPool.wait_for_task_completion(tf[0])
	_tarefas.clear()


## Reparte os triângulos em blocos de `bloco` metros e anota em cada vértice o centro (na malha) e o raio (m) do bloco dele.
## Cada bloco ganha um miolo de pedra (`_miolo`), senão a casca da malha, que é oca, voa como folha seca.
## O corte entre os blocos é torto (o lugar do triângulo é entortado antes de escolher o bloco), senão viram dados.
static func repartir(dados: Array, escala: Vector3, bloco: float) -> Array:
	if dados[Mesh.ARRAY_INDEX] == null or dados[Mesh.ARRAY_NORMAL] == null:
		return []
	var pontos: PackedVector3Array = dados[Mesh.ARRAY_VERTEX]
	var normais: PackedVector3Array = dados[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
	var tem_uv: bool = dados[Mesh.ARRAY_TEX_UV] != null
	var tem_cor: bool = dados[Mesh.ARRAY_COLOR] != null
	var uv: PackedVector2Array = dados[Mesh.ARRAY_TEX_UV] if tem_uv else PackedVector2Array()
	var cor: PackedColorArray = dados[Mesh.ARRAY_COLOR] if tem_cor else PackedColorArray()
	var n := indices.size()
	var de := {}  # bloco -> [soma dos centros, quantos, raio, canto menor e maior (m), soma das normais, um vértice dele]
	var do_tri: Array[Vector3i] = []
	do_tri.resize(n / 3)
	for i in range(0, n, 3):
		var c := (pontos[indices[i]] + pontos[indices[i + 1]] + pontos[indices[i + 2]]) / 3.0
		var p := c * escala / bloco
		var q := p + Vector3(sin(p.y * 3.1 + p.z * 1.7), sin(p.z * 2.7 + p.x * 2.1), sin(p.x * 3.3 + p.y * 1.9)) * 0.3
		var b := Vector3i(q.floor())
		do_tri[i / 3] = b
		if de.has(b):
			var v: Array = de[b]
			v[0] += c
			v[1] += 1
		else:
			de[b] = [c, 1, 0.0, Vector3.INF, -Vector3.INF, Vector3.ZERO, indices[i]]
	for b in de:
		de[b][0] /= float(de[b][1])
	for i in range(0, n, 3):
		var v: Array = de[do_tri[i / 3]]
		for k in 3:
			var p := pontos[indices[i + k]] * escala
			v[3] = (v[3] as Vector3).min(p)
			v[4] = (v[4] as Vector3).max(p)
			v[5] += normais[indices[i + k]]
		v[2] = maxf(v[2], ((pontos[indices[i]] - v[0]) * escala).length())
	var s_pontos := PackedVector3Array()
	var s_normais := PackedVector3Array()
	var s_uv := PackedVector2Array()
	var s_cor := PackedColorArray()
	var s_bloco := PackedFloat32Array()
	s_pontos.resize(n)
	s_normais.resize(n)
	s_bloco.resize(n * 4)
	if tem_uv:
		s_uv.resize(n)
	if tem_cor:
		s_cor.resize(n)
	for i in n:
		var k := indices[i]
		s_pontos[i] = pontos[k]
		s_normais[i] = normais[k]
		if tem_uv:
			s_uv[i] = uv[k]
		if tem_cor:
			s_cor[i] = cor[k]
		var v: Array = de[do_tri[i / 3]]
		var c: Vector3 = v[0]
		s_bloco[i * 4] = c.x
		s_bloco[i * 4 + 1] = c.y
		s_bloco[i * 4 + 2] = c.z
		s_bloco[i * 4 + 3] = v[2]
	for b in de:
		_miolo(de[b], escala, bloco, s_pontos, s_normais, s_bloco)
		for i in 36:
			if tem_uv:
				s_uv.append(uv[de[b][6]])
			if tem_cor:
				s_cor.append(cor[de[b][6]])
	var r: Array = []
	r.resize(Mesh.ARRAY_MAX)
	r[Mesh.ARRAY_VERTEX] = s_pontos
	r[Mesh.ARRAY_NORMAL] = s_normais
	if tem_uv:
		r[Mesh.ARRAY_TEX_UV] = s_uv
	if tem_cor:
		r[Mesh.ARRAY_COLOR] = s_cor
	r[Mesh.ARRAY_CUSTOM0] = s_bloco
	return r


## O miolo de um bloco: uma pedra de seis lados do tamanho dele, encostada por dentro da casca. O raio vai negativo em CUSTOM0,
## que é como o shader sabe que ela só aparece depois de partir.
static func _miolo(v: Array, escala: Vector3, bloco: float, pontos: PackedVector3Array, normais: PackedVector3Array, blocos: PackedFloat32Array) -> void:
	var meia: Vector3 = ((v[4] - v[3]) * 0.36).max(Vector3.ONE * bloco * 0.09)
	var meio: Vector3 = (v[3] + v[4]) * 0.5
	var n: Vector3 = (v[5] as Vector3).normalized()
	meio -= n * absf(n.dot(meia)) * 0.8
	var c: Vector3 = v[0]
	var cantos: Array[Vector3] = []
	for i in 8:
		var s := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		var torto := 0.72 + 0.28 * absf(sin(meio.x * 7.0 + meio.y * 13.0 + i * 2.4))
		cantos.append(meio + s * meia * torto)
	for f in [[0, 2, 3, 1], [4, 5, 7, 6], [0, 1, 5, 4], [2, 6, 7, 3], [0, 4, 6, 2], [1, 3, 7, 5]]:
		var fora := (cantos[f[1]] - cantos[f[0]]).cross(cantos[f[3]] - cantos[f[0]]).normalized()
		if fora.dot((cantos[f[0]] + cantos[f[2]]) * 0.5 - meio) < 0.0:
			fora = -fora
		for k in [0, 1, 2, 0, 2, 3]:
			pontos.append(cantos[f[k]] / escala)
			normais.append((fora * escala).normalized())
			blocos.append_array([c.x, c.y, c.z, -v[2]])


## Troca a peça pela partida. `op`: "atraso" (s até a onda chegar), "chao" (y), "topo" (altura, m), "forca", "toco", "bloco".
## false = não deu (malha que não ficou pronta, material sem textura simples): quem chama a esconde.
func derrubar(mi: MeshInstance3D, origem: Vector3, op: Dictionary) -> bool:
	var malha = _prontas.get(_chave(mi, float(op.get("bloco", BLOCO))))
	if malha == null:
		return false
	var mats: Array = []
	for s in mi.mesh.get_surface_count():
		var base := mi.get_active_material(s) as BaseMaterial3D
		if base == null or (base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and base.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR):
			return false
		mats.append(_material(base, origem))
	mi.material_override = null
	mi.material_overlay = null
	mi.mesh = malha
	for s in mats.size():
		mi.set_surface_override_material(s, mats[s])
	mi.visibility_range_end = 0.0
	mi.extra_cull_margin = 10.0
	for k in ["atraso", "chao", "topo", "forca", "toco"]:
		if op.has(k):
			mi.set_instance_shader_parameter(k, float(op[k]))
	return true


## O relógio de tudo o que caiu: segundos desde a quebra.
func relogio(t: float) -> void:
	for k in _materiais:
		_materiais[k].set_shader_parameter("t", t)


func _material(base: BaseMaterial3D, origem: Vector3) -> ShaderMaterial:
	var corte := base.alpha_scissor_threshold if base.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.0
	var chave := [base.albedo_texture, base.albedo_color, base.uv1_scale, base.uv1_offset, base.vertex_color_use_as_albedo, corte]
	if _materiais.has(chave):
		return _materiais[chave]
	var m := ShaderMaterial.new()
	m.shader = SHADER
	if base.albedo_texture != null:
		m.set_shader_parameter("textura", base.albedo_texture)
	m.set_shader_parameter("cor", base.albedo_color)
	m.set_shader_parameter("cor_vertice", base.vertex_color_use_as_albedo)
	m.set_shader_parameter("uv_escala", base.uv1_scale)
	m.set_shader_parameter("uv_desloc", base.uv1_offset)
	m.set_shader_parameter("corte_alfa", corte)
	m.set_shader_parameter("origem", origem)
	_materiais[chave] = m
	return m
