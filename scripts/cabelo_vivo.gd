## Cabelo comprido que balança: correntes de ossos com mola (SpringBoneSimulator3D) presas na cabeça.
## Assado (preparar): cada corrente ganha DEGRAUS ossos entre a raiz e a ponta da mecha; os vértices trocam os
## pesos do corpo pelos da corrente, aos poucos a partir da raiz. As juntas ficam no metadado "mechas" da malha e
## os ossos novos entram depois dos do corpo na lista da skin.
## No jogo (ligar): cria os ossos no esqueleto, uma skin própria para o cabelo e a mola, com cápsulas no pescoço,
## no tronco e nos braços para o cabelo não atravessar o corpo. É só visual: cada jogador simula o seu na tela.
extends SpringBoneSimulator3D

const ArmaduraPele = preload("res://scripts/armadura_pele.gd")
const DEGRAUS := 3
## Correntes do cabelo solto: ângulo em volta do pescoço (graus; 0 = nuca, ±180 = rosto).
const SOLTO := [-125.0, -62.0, 0.0, 62.0, 125.0]
## Jeito de cada tipo ("mechas" em visual_jogador.CABELOS): rigidez, arrasto, peso e grossura da mecha (m).
const JEITO := {
	"solto": {"rigidez": 1.8, "arrasto": 0.5, "peso": 1.4, "raio": 0.018},
	"rabo": {"rigidez": 1.4, "arrasto": 0.42, "peso": 1.6, "raio": 0.034},
	"trancas": {"rigidez": 1.2, "arrasto": 0.42, "peso": 1.8, "raio": 0.03},
}
## Cápsulas do corpo: osso, raio, altura, centro (m, no espaço do modelo, a partir do osso).
const CORPO := [
	["Neck", 0.055, 0.2, Vector3(0, 0.03, 0.0)],
	["Spine2", 0.14, 0.42, Vector3(0, 0.02, 0.0)],
	["LeftArm", 0.065, 0.2, Vector3.ZERO],
	["RightArm", 0.065, 0.2, Vector3.ZERO],
]
const PULO := 2.0  # andou mais que isso num quadro (teleporte): a mola recomeça parada

var _antes := Vector3.INF


## Troca os pesos do cabelo assado (malha no espaço do corpo^-1, `para_corpo` leva para o espaço do corpo).
static func preparar(malha: ArrayMesh, tipo: String, d: Dictionary, para_corpo: Transform3D, ossos_da_skin: int, osso_cabeca: int) -> void:
	var cx := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["Head", "HeadTop_End"]))
	var centro := cx.get_center()
	var idx := ArmaduraPele.regiao(d, ["Head", "HeadTop_End", "Neck"])
	var grade: Dictionary = ArmaduraPele._grade(d, "Head,HeadTop_End,Neck", idx)
	var pos: PackedVector3Array = d["pos"]
	var nor: PackedVector3Array = d["nor"]
	# raiz: o solto e as tranças do lado começam na altura da orelha; o rabo, onde sai da cabeça
	var raiz := cx.end.y - cx.size.y * 0.45
	var nuca := cx.end.y - cx.size.y * 0.72
	var angulos: Array = SOLTO if tipo == "solto" else ([-90.0, 90.0] if tipo == "trancas" else [0.0])
	var superficies := []
	var pontos := []
	for i in angulos.size():
		pontos.append(PackedVector3Array())
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var usado := PackedByteArray()
		usado.resize(vs.size())
		for j in ix:
			usado[j] = 1
		var corpo := PackedVector3Array()
		corpo.resize(vs.size())
		var solto := PackedByteArray()
		solto.resize(vs.size())
		var soltura := PackedFloat32Array()
		soltura.resize(vs.size())
		soltura.fill(1.0)
		for i in vs.size():
			var p := para_corpo * vs[i]
			corpo[i] = p
			if usado[i] == 0:
				continue
			var preso := false
			if tipo == "rabo":
				# só balança o rabo: atrás, da altura da orelha para baixo e fora da pele, ou abaixo da nuca. O alto da
				# cabeça, mesmo grosso, fica com ela
				var viz := ArmaduraPele._perto(d, grade, p, 1, idx)
				var h := p.distance_to(pos[viz[0][1]]) if not viz.is_empty() else 1.0
				soltura[i] = maxf(smoothstep(0.012, 0.03, h) * smoothstep(raiz + 0.05, raiz - 0.03, p.y), smoothstep(nuca + 0.02, nuca - 0.02, p.y))
				preso = p.z > centro.z or soltura[i] <= 0.0
			elif tipo == "trancas":
				preso = p.y > raiz or absf(p.x - centro.x) < cx.size.x * 0.3
			else:
				preso = p.y > raiz
			if preso:
				continue
			solto[i] = 1
			var m := _corrente(p - centro, angulos)
			if soltura[i] >= 1.0:
				pontos[m[0]].append(p)
		superficies.append([malha.surface_get_name(s), arr, corpo, solto, soltura])
	# juntas: da raiz à ponta, no meio da mecha em cada altura
	var juntas := []
	for lista in pontos:
		var alto := -INF
		var baixo := INF
		for p in lista:
			alto = maxf(alto, p.y)
			baixo = minf(baixo, p.y)
		var js := PackedVector3Array()
		if lista.size() < 12 or alto - baixo < 0.06:
			juntas.append(js)
			continue
		for k in DEGRAUS + 1:
			var y := lerpf(alto, baixo, float(k) / DEGRAUS)
			var soma := Vector3.ZERO
			var n := 0
			var faixa := (alto - baixo) * 0.12
			for p in lista:
				if absf(p.y - y) <= faixa:
					soma += p
					n += 1
			var j := soma / maxf(n, 1)
			js.append(Vector3(j.x, y, j.z) if n > 0 else Vector3(js[-1].x, y, js[-1].z))
		juntas.append(js)
	var numero := []
	var guardar := []
	for js in juntas:
		numero.append(guardar.size() if not js.is_empty() else -1)
		if not js.is_empty():
			var de_volta := PackedVector3Array()
			for j in js:
				de_volta.append(para_corpo.affine_inverse() * j)
			guardar.append(de_volta)
	if guardar.is_empty():
		return
	malha.clear_surfaces()
	for sup in superficies:
		var arr: Array = sup[1]
		var corpo: PackedVector3Array = sup[2]
		var solto: PackedByteArray = sup[3]
		var soltura: PackedFloat32Array = sup[4]
		var ossos: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var pesos: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		for i in corpo.size():
			var soma := {}
			if solto[i] == 0:
				# o que fica preso segue só a cabeça (os pesos do ombro puxavam a mecha)
				if tipo == "solto" and corpo[i].y < raiz + 0.02 or tipo != "solto":
					soma[osso_cabeca] = 1.0
				else:
					continue
			else:
				var m := _corrente(corpo[i] - centro, angulos)
				for par in [[m[0], 1.0 - float(m[2])], [m[1], float(m[2])]]:
					var c: int = numero[par[0]]
					if c < 0 or float(par[1]) <= 0.0:
						continue
					var js: PackedVector3Array = juntas[par[0]]
					var u := clampf((js[0].y - corpo[i].y) / (js[0].y - js[DEGRAUS].y), 0.0, 1.0) * DEGRAUS
					if soltura[i] < 1.0:
						soma[osso_cabeca] = float(soma.get(osso_cabeca, 0.0)) + 1.0 - soltura[i]
						par[1] = soltura[i]
					# cada osso manda no meio do seu trecho; antes do meio do primeiro, divide com a cabeça
					var base := ossos_da_skin + c * DEGRAUS
					if u < 0.5:
						soma[osso_cabeca] = float(soma.get(osso_cabeca, 0.0)) + (1.0 - u * 2.0) * float(par[1])
						soma[base] = float(soma.get(base, 0.0)) + u * 2.0 * float(par[1])
					else:
						var k := mini(int(u - 0.5), DEGRAUS - 1)
						var f := clampf(u - 0.5 - k, 0.0, 1.0) if k < DEGRAUS - 1 else 0.0
						soma[base + k] = float(soma.get(base + k, 0.0)) + (1.0 - f) * float(par[1])
						if f > 0.0:
							soma[base + k + 1] = float(soma.get(base + k + 1, 0.0)) + f * float(par[1])
			if soma.is_empty():
				soma[osso_cabeca] = 1.0
			var lista := soma.keys()
			lista.sort_custom(func(a, b): return soma[a] > soma[b])
			var total := 0.0
			for k in mini(4, lista.size()):
				total += float(soma[lista[k]])
			for k in 4:
				ossos[i * 4 + k] = int(lista[k]) if k < lista.size() else 0
				pesos[i * 4 + k] = float(soma[lista[k]]) / total if k < lista.size() else 0.0
		arr[Mesh.ARRAY_BONES] = ossos
		arr[Mesh.ARRAY_WEIGHTS] = pesos
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		malha.surface_set_name(malha.get_surface_count() - 1, sup[0])
	malha.set_meta("mechas", guardar)
	malha.set_meta("mechas_tipo", tipo)


## [corrente mais perto, segunda, quanto da segunda (0 a 0,5)] pelo ângulo em volta do pescoço.
static func _corrente(p: Vector3, angulos: Array) -> Array:
	if angulos.size() == 1:
		return [0, 0, 0.0]
	if angulos.size() == 2:
		return [0 if p.x < 0.0 else 1, 0, 0.0]
	var a := rad_to_deg(atan2(p.x, -p.z))
	if a <= angulos[0]:
		return [0, 0, 0.0]
	if a >= angulos[-1]:
		return [angulos.size() - 1, 0, 0.0]
	for i in angulos.size() - 1:
		if a <= angulos[i + 1]:
			var f: float = (a - angulos[i]) / (angulos[i + 1] - angulos[i])
			return [i, i + 1, f] if f <= 0.5 else [i + 1, i, 1.0 - f]
	return [0, 0, 0.0]


## Cria os ossos e a mola da malha `mi` (já filha de `sk`).
static func ligar(sk: Skeleton3D, mi: MeshInstance3D) -> void:
	if not mi.mesh.has_meta("mechas"):
		return
	var cabeca := sk.find_bone("mixamorig_Head")
	var skin: Skin = mi.skin.duplicate()
	var bind := -1
	for i in skin.get_bind_count():
		if skin.get_bind_bone(i) == cabeca or skin.get_bind_name(i) == "mixamorig_Head":
			bind = i
	if cabeca < 0 or bind < 0:
		return
	# malha -> esqueleto na pose de descanso
	var descanso := sk.get_bone_global_rest(cabeca)
	var no_sk := descanso * skin.get_bind_pose(bind)
	var tipo := String(mi.mesh.get_meta("mechas_tipo"))
	var mechas: Array = mi.mesh.get_meta("mechas")
	var mola = load("res://scripts/cabelo_vivo.gd").new()
	mola.name = "CabeloVivo"
	var metro := 1.0 / maxf(sk.global_transform.basis.get_scale().y, 0.0001) if sk.is_inside_tree() else 1.0
	var jeito: Dictionary = JEITO[tipo]
	var pontas := []
	for c in mechas.size():
		var pai := cabeca
		var g_pai := descanso
		var js: PackedVector3Array = mechas[c]
		var primeiro := -1
		for i in DEGRAUS:
			var osso := sk.get_bone_count()
			sk.add_bone("cabelo_%d_%d" % [c, i])
			sk.set_bone_parent(osso, pai)
			var g := Transform3D(Basis.IDENTITY, no_sk * js[i])
			var r := g_pai.affine_inverse() * g
			sk.set_bone_rest(osso, r)
			sk.set_bone_pose(osso, r)
			skin.add_bind(osso, g.affine_inverse() * no_sk)
			pai = osso
			g_pai = g
			if primeiro < 0:
				primeiro = osso
		pontas.append([primeiro, pai, no_sk * js[DEGRAUS] - no_sk * js[DEGRAUS - 1]])
	mi.skin = skin
	mola.setting_count = mechas.size()
	for c in mechas.size():
		mola.set_root_bone(c, pontas[c][0])
		mola.set_end_bone(c, pontas[c][1])
		mola.set_extend_end_bone(c, true)
		mola.set_end_bone_direction(c, SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
		mola.set_end_bone_length(c, (pontas[c][2] as Vector3).length())
		mola.set_radius(c, float(jeito["raio"]) * metro)
		mola.set_stiffness(c, jeito["rigidez"])
		mola.set_drag(c, jeito["arrasto"])
		mola.set_gravity(c, jeito["peso"])
	sk.add_child(mola)
	for par in CORPO:
		var b := sk.find_bone("mixamorig_" + String(par[0]))
		if b < 0:
			continue
		var cap := SpringBoneCollisionCapsule3D.new()
		mola.add_child(cap)
		cap.bone = b
		cap.radius = float(par[1]) * metro
		cap.height = float(par[2]) * metro
		cap.position_offset = sk.get_bone_global_rest(b).basis.orthonormalized().inverse() * ((par[3] as Vector3) * metro)
	sk.child_order_changed.connect(mola._por_ultimo, CONNECT_DEFERRED)
	mola._por_ultimo()


## A mola é a última: roda por cima da pose pronta (andar, golpes, pés).
func _por_ultimo() -> void:
	var sk := get_parent()
	if sk == null or not is_inside_tree():
		return
	for i in range(get_index() + 1, sk.get_child_count()):
		if sk.get_child(i) is SkeletonModifier3D:
			sk.move_child(self, -1)
			return


func _process(_delta: float) -> void:
	var p := (get_parent() as Node3D).global_position
	if _antes != Vector3.INF and p.distance_squared_to(_antes) > PULO * PULO:
		reset()
	_antes = p
