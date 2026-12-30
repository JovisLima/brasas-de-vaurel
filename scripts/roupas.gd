## Roupa do personagem criado (corpos do Meshy): a roupa inicial e a roupa de baixo de cada armadura.
##
## São duas partes:
## - a pintura (assets/modelos/tripo/roupas/<corpo>__<roupa>.webp, feita por tools/pintar_roupas.py): uma camada
##   com transparência no detail_albedo do material do corpo, por cima do tom de pele. Cobre a camiseta e a calça
##   do modelo original e desenha camisa, mangas, calça, cinto e botas;
## - a barra da túnica ("RoupaSaia"): malha com volume da cintura à coxa, com os ossos do corpo, assada por
##   corpo em roupas/<corpo>__saia.res, e __saia_cinto.res para as armaduras, que têm cinto próprio (tests/assar_roupas.tscn; rodar de novo se mudar o corpo ou as medidas
##   abaixo) e pintada com roupas/saia__<roupa>.webp.
##
## Roupa nova: item em ROUPAS de tools/pintar_roupas.py com o id da armadura (ou do traje) e rodar o script.
extends RefCounted

const ArmaduraPele = preload("res://scripts/armadura_pele.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")

const PASTA := "res://assets/modelos/tripo/roupas/"
const INICIAL := "inicial"

## Pinturas e malhas já lidas: sem isto o disco é lido de novo a cada troca de armadura (uns 50 ms de travada).
## Guarda só as últimas, porque cada pintura sem compressão ocupa uns 16 MB de vídeo.
const GUARDA_MAX := 8
static var _guarda := {}

## Barra da túnica (unidade do arquivo: o corpo tem 1,9 de altura).
const SAIA_LADOS := 48
const SAIA_NIVEIS := 9
## Começa pouco abaixo do osso Spine (na borda de baixo do cinto) e desce esta fração da coxa.
const SAIA_TOPO := -0.035
const SAIA_COXA := 0.46
## Meia altura do cinto do kit.
const SAIA_CINTO := 0.022
const SAIA_FOLGA := 0.018
## Quanto a barra abre para fora embaixo e a fundura das pregas.
const SAIA_ABRE := 0.05
const SAIA_PREGA := 0.007
const SAIA_PREGAS := 12
## Quanto a barra acompanha as coxas (0 = dura no quadril, 1 = colada na perna).
const SAIA_SEGUE := 0.9


## Veste a roupa `id` (armadura ou traje) no modelo; sem pintura própria, vai a roupa inicial.
## Só mexe nos corpos do Meshy; nos outros modelos não faz nada.
static func vestir(modelo: Node3D, id: String) -> void:
	if modelo == null or not modelo.has_meta("corpo"):
		return
	var corpo := String(modelo.get_meta("corpo"))
	if not ResourceLoader.exists(_pintura(corpo, id)):
		id = INICIAL
	if not ResourceLoader.exists(_pintura(corpo, id)):
		return
	var mi := malha_do_corpo(modelo)
	if mi == null:
		return
	var m := mi.material_override as StandardMaterial3D
	if m != null:
		m.detail_enabled = true
		m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
		m.detail_albedo = _ler(_pintura(corpo, id))
	_vestir_saia(mi, corpo, id)


## Lê com memória das últimas usadas (a mais antiga sai primeiro).
static func _ler(arq: String) -> Resource:
	var r: Resource = _guarda.get(arq)
	if r == null:
		r = load(arq)
	_guarda.erase(arq)
	_guarda[arq] = r
	if _guarda.size() > GUARDA_MAX:
		_guarda.erase(_guarda.keys()[0])
	return r


static func _pintura(corpo: String, id: String) -> String:
	return PASTA + "%s__%s.webp" % [corpo, id]


## A malha do corpo (sem as armaduras, o cabelo, a barba, os adornos e a própria roupa, que ficam no mesmo esqueleto).
static func malha_do_corpo(modelo: Node3D) -> MeshInstance3D:
	for c in modelo.find_children("*", "MeshInstance3D", true, false):
		var nome := String(c.name)
		if (c as MeshInstance3D).skin != null and not (nome.begins_with("Pele") or nome.begins_with("Roupa") or nome.begins_with("Adorno") or nome in ["Cabelo", "Barba"]):
			return c
	return null


static func _vestir_saia(corpo_mi: MeshInstance3D, corpo: String, id: String) -> void:
	var sk := corpo_mi.get_parent()
	var arq := PASTA + "%s__%s.res" % [corpo, "saia" if id == INICIAL else "saia_cinto"]
	var tex := PASTA + "saia__%s.webp" % id
	if sk == null:
		return
	var saia := sk.get_node_or_null("RoupaSaia") as MeshInstance3D
	if saia != null:
		saia.visible = ResourceLoader.exists(tex)  # as roupas de tecido das classes têm a saia delas
	if not ResourceLoader.exists(arq) or not ResourceLoader.exists(tex):
		return
	if saia == null:
		saia = MeshInstance3D.new()
		saia.name = "RoupaSaia"
		sk.add_child(saia)
		saia.transform = corpo_mi.transform
		saia.skin = corpo_mi.skin
		saia.skeleton = saia.get_path_to(sk)
		var m := StandardMaterial3D.new()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		ArteFosca.foscar(m, true)
		saia.material_override = m
	saia.mesh = _ler(arq)
	(saia.material_override as StandardMaterial3D).albedo_texture = _ler(tex)


## Faz a malha da barra da túnica para um corpo: em cada altura mede a volta do quadril e das coxas, afasta um
## pouco da pele, abre em direção à barra e divide o peso entre o quadril e as duas coxas.
## `cinto`: começa na borda de baixo do cinto do kit das armaduras (Equipamento._encaixe), para não cobri-lo.
static func fazer_saia(corpo_mi: MeshInstance3D, para_corpo: Transform3D, osso: Callable, cinto := false) -> ArrayMesh:
	var d := ArmaduraPele.dados(corpo_mi, para_corpo)
	var pos: PackedVector3Array = d["pos"]
	var idx := ArmaduraPele.regiao(d, ["Hips", "Spine", "LeftUpLeg", "RightUpLeg"])
	var quadril: Vector3 = osso.call("LeftUpLeg")
	var joelho: Vector3 = osso.call("LeftLeg")
	var y_quadril := (osso.call("Hips") as Vector3).y
	var y0 := (osso.call("Spine") as Vector3).y + SAIA_TOPO
	if cinto:
		y0 = lerpf(y_quadril, (osso.call("Spine") as Vector3).y, 0.25) - SAIA_CINTO
	var y1 := lerpf(quadril.y, joelho.y, SAIA_COXA)
	var cz := ArmaduraPele.caixa(d, idx).get_center().z
	# raio da pele em cada altura e direção
	var raios := []
	for n in SAIA_NIVEIS:
		var y := lerpf(y0, y1, float(n) / (SAIA_NIVEIS - 1))
		var linha := PackedFloat32Array()
		linha.resize(SAIA_LADOS)
		for i in idx:
			var p := pos[i]
			if absf(p.y - y) > 0.028:
				continue
			var v := Vector2(p.x, p.z - cz)
			for l in SAIA_LADOS:
				var a := TAU * l / SAIA_LADOS
				linha[l] = maxf(linha[l], v.dot(Vector2(sin(a), cos(a))))
		if n > 0:
			for l in SAIA_LADOS:  # o pano cai reto: nunca volta para dentro
				linha[l] = maxf(linha[l], raios[n - 1][l])
		raios.append(linha)
	var b_quadril := _indice(corpo_mi.skin, "Hips")
	var b_esq := _indice(corpo_mi.skin, "LeftUpLeg")
	var b_dir := _indice(corpo_mi.skin, "RightUpLeg")
	var de_corpo := para_corpo.affine_inverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in SAIA_NIVEIS:
		var t := float(n) / (SAIA_NIVEIS - 1)
		# justa debaixo do cinto (o das armaduras fica por cima, na altura do quadril) e solta abaixo dele
		var folga := lerpf(0.009, SAIA_FOLGA + 0.004, smoothstep(0.0, 0.07, y_quadril - lerpf(y0, y1, t)))
		for l in SAIA_LADOS + 1:
			var a := TAU * l / SAIA_LADOS
			var r: float = raios[n][l % SAIA_LADOS] + folga + SAIA_ABRE * t * t + SAIA_PREGA * t * cos(a * SAIA_PREGAS)
			var p := Vector3(sin(a) * r, lerpf(y0, y1, t), cz + cos(a) * r)
			var perna := SAIA_SEGUE * smoothstep(0.0, 0.8, t)
			var esq := perna * smoothstep(-0.11, 0.11, p.x)
			st.set_uv(Vector2(float(l) / SAIA_LADOS, t))
			st.set_bones(PackedInt32Array([b_quadril, b_esq, b_dir, 0]))
			st.set_weights(PackedFloat32Array([1.0 - perna, esq, perna - esq, 0.0]))
			st.set_smooth_group(0)
			st.add_vertex(de_corpo * p)
	var w := SAIA_LADOS + 1
	for n in SAIA_NIVEIS - 1:
		for l in SAIA_LADOS:
			var a := n * w + l
			for k in [a, a + w, a + 1, a + 1, a + w, a + w + 1]:
				st.add_index(k)
	st.generate_normals()
	return st.commit()


static func _indice(skin: Skin, osso: String) -> int:
	for i in skin.get_bind_count():
		if String(skin.get_bind_name(i)).trim_prefix("mixamorig_").trim_prefix("mixamorig:") == osso:
			return i
	return 0
