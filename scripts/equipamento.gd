## Equipamento visível: prende armas na mão e peças de armadura nos ossos do personagem.
## Todas as medidas aqui são em metros, já descontada a escala do modelo.
extends RefCounted

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Costas = preload("res://scripts/costas.gd")
const Tripo = preload("res://scripts/tripo.gd")
const ArmaduraPele = preload("res://scripts/armadura_pele.gd")
const MaoFechada = preload("res://scripts/mao_fechada.gd")
const Roupas = preload("res://scripts/roupas.gd")
const Adornos = preload("res://scripts/adornos.gd")
const PanoVivo = preload("res://scripts/pano_vivo.gd")
const Visuais = preload("res://scripts/visuais.gd")
## Pegada nas mãos com dedos (ver _punho_na_palma): onde o cabo passa, entre o pulso (0) e o nó do dedo médio (1);
## quanto entra para o lado da palma (fração do comprimento da palma); quanto o cabo se inclina para o pulso.
const PEGADA_AO_LONGO := 0.92
const PEGADA_FUNDO := 0.22
const PEGADA_INCLINA := 0.3
## Botas na pele: altura do pé da bota (fração da altura da peça) e folga sobre o sapato do corpo (largura, -, comprimento).
const BOTA_SOLA := 0.35
## Só o solado (fração da altura), para saber para onde a bota aponta.
const BOTA_SOLADO := 0.25
const BOTA_FOLGA := Vector3(1.22, 0, 1.34)
## A bota vai um pouco para trás (m): o calcanhar do sapato do corpo é mais saliente que o bico.
const BOTA_ATRAS := 0.008
## Capa cosmética do Tripo: tamanho nas costas (largura, comprimento, fundo) e onde o fecho fica no peito.
const CAPA_TAM := Vector3(0.66, 1.2, 0.0)
const CAPA_FECHO := Vector3(0, 0.34, -0.1)
const CAPA_GIRO := 0.0
## Escala das peças de armadura nos personagens do Tripo.
const ARMADURA_TRIPO := {"cabeca": 0.6, "tronco": 0.85, "ombro": 0.75}

## Cor do brilho de cada raridade.
const COR_RARIDADE := {"comum": Color(1, 1, 1), "raro": Color(0.4, 0.72, 1.0), "lendario": Color(1.0, 0.68, 0.18)}


## Nó preso a um osso do personagem. Dentro dele, 1 unidade = 1 metro e os eixos são os do osso:
## no tronco e na cabeça, +X é a esquerda do personagem, +Y é para cima e +Z é a frente.
static func anexo(modelo: Node3D, osso: String) -> Node3D:
	var sk := modelo.get_node_or_null("Root/Skeleton3D") as Skeleton3D
	var tripo := false
	if sk == null:
		# personagens do Tripo: esqueleto em outro caminho e ossos com prefixo ("mixamorig_RightHand")
		var achados := modelo.find_children("*", "Skeleton3D", true, false)
		if achados.is_empty():
			return null
		sk = achados[0]
		tripo = true
	var base := osso
	if tripo and sk.find_bone(osso) < 0:
		base = String(TRONCO_TRIPO.get(osso, osso))
		osso = _prefixo_tripo(sk) + base
	var nome := "Anexo_" + osso
	var ba := sk.get_node_or_null(nome) as BoneAttachment3D
	if ba == null:
		ba = BoneAttachment3D.new()
		ba.name = nome
		ba.bone_name = osso
		sk.add_child(ba)
		var pecas := Node3D.new()
		pecas.name = "Pecas"
		# desfaz a escala de tudo entre o modelo e o esqueleto: dentro, 1 unidade = 1 metro
		var esc := modelo.scale.x
		var n: Node = sk
		while n != null and n != modelo:
			if n is Node3D:
				esc *= (n as Node3D).scale.x
			n = n.get_parent()
		pecas.scale = Vector3.ONE / esc
		if tripo and base in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]:
			# Tripo: os eixos dos ossos do tronco são outros (e o esqueleto pode vir girado). Dentro do anexo
			# valem os eixos do modelo no descanso, iguais aos da Kenney: +X esquerda, +Y cima, +Z frente.
			var giro := (_giro_esqueleto(modelo, sk) * sk.get_bone_global_rest(sk.find_bone(osso)).basis).orthonormalized()
			pecas.transform = Transform3D(giro.inverse().scaled(Vector3.ONE / esc), Vector3.ZERO)
		ba.add_child(pecas)
	return ba.get_node("Pecas")


## Osso do tronco da Kenney -> osso do Tripo (mixamo).
const TRONCO_TRIPO := {"Chest": "Spine1", "UpperChest": "Spine2"}


## Rotação do esqueleto em relação ao nó do modelo (o Tripo às vezes entrega o esqueleto girado).
static func _giro_esqueleto(modelo: Node3D, sk: Skeleton3D) -> Basis:
	var b := Basis.IDENTITY
	var n: Node = sk
	while n != null and n != modelo:
		if n is Node3D:
			b = (n as Node3D).basis.orthonormalized() * b
		n = n.get_parent()
	return b


static func _prefixo_tripo(sk: Skeleton3D) -> String:
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("Hips"):
			return sk.get_bone_name(i).trim_suffix("Hips")
	return ""


## Empunhadura na mão direita: dentro dela, +Y corre pelo cabo (de onde a mão segura para a ponta)
## e +X é o lado dos nós dos dedos, para onde olha o fio do machado (-X é o lado do pulso). Nos corpos de reserva,
## sem dedos, a frente é o -X.
static func punho(modelo: Node3D) -> Node3D:
	var mao := anexo(modelo, "RightHand")
	var p := mao.get_node_or_null("Punho") as Node3D
	if p == null:
		p = Node3D.new()
		p.name = "Punho"
		# o cabo sai da mão fechada para cima e um pouco à frente; o fio fica virado para a frente
		var y := Vector3(-0.5, -0.85, 0).normalized()
		var x := Vector3(0.85, -0.5, 0).normalized()
		p.transform = Transform3D(Basis(x, y, x.cross(y)), Vector3(0, 0.07, 0))
		var ba := mao.get_parent() as BoneAttachment3D
		var sk := ba.get_parent() as Skeleton3D if ba != null else null
		if sk != null and String(ba.bone_name) != "RightHand":
			var feito := _punho_na_palma(modelo, sk, String(ba.bone_name))
			if feito != Transform3D():
				p.transform = feito
			else:
				# Tripo sem dedos: os eixos do osso da mão são outros. Monta o punho no espaço do modelo (olha para
				# +Z no arquivo): cabo para cima e um pouco à frente, fio para a frente, e passa para o espaço do osso.
				var i := sk.find_bone(ba.bone_name)
				var rest := Transform3D(_giro_esqueleto(modelo, sk), Vector3.ZERO) * sk.get_bone_global_rest(i)
				var cima := Vector3(0, 0.95, 0.3).normalized()
				var fio := Vector3(0, 0.3, -0.95).normalized()  # -X do punho aponta para a frente
				var desejo := Basis(fio, cima, fio.cross(cima))
				p.transform = Transform3D(rest.basis.orthonormalized().inverse() * desejo, Vector3(0, 0.08, 0.02))
			MaoFechada.prender(sk)
		mao.add_child(p)
	p.set_meta("modelo", modelo)
	return p


## Empunhadura na mão esquerda, com os mesmos eixos da direita: só existe para as armas que usam as duas mãos separadas
## (NA_ESQ). null nos corpos sem dedos.
static func punho_esq(modelo: Node3D) -> Node3D:
	var mao := anexo(modelo, "LeftHand")
	if mao == null:
		return null
	var p := mao.get_node_or_null("PunhoEsq") as Node3D
	if p == null:
		var ba := mao.get_parent() as BoneAttachment3D
		var sk := ba.get_parent() as Skeleton3D if ba != null else null
		if sk == null or String(ba.bone_name) == "LeftHand":
			return null
		var feito := _punho_na_palma(modelo, sk, String(ba.bone_name))
		if feito == Transform3D():
			return null
		p = Node3D.new()
		p.name = "PunhoEsq"
		p.transform = feito
		mao.add_child(p)
	return p


## Punho dentro da mão fechada, pelos ossos dos dedos (corpos com mão de dedos, como os do Meshy): o cabo passa
## pela palma, logo abaixo dos nós dos dedos, de través (do mindinho para o indicador, a lâmina sai do lado do
## polegar), um pouco inclinado para o pulso como numa pegada de verdade; o fio fica para o lado dos nós.
## Vale para a mão do osso dado (direita ou esquerda). Devolve Transform3D() se o esqueleto não tem os ossos dos dedos.
static func _punho_na_palma(modelo: Node3D, sk: Skeleton3D, osso_mao: String) -> Transform3D:
	var lado := "Left" if osso_mao.ends_with("LeftHand") else "Right"
	var pre := osso_mao.trim_suffix(lado + "Hand")
	var ids := {}
	for o in [lado + "Hand", lado + "HandMiddle1", lado + "HandIndex1", lado + "HandPinky1", "Hips"]:
		var i := sk.find_bone(pre + o)
		if i < 0:
			return Transform3D()
		ids[o] = i
	var em := func(o: String) -> Vector3: return sk.get_bone_global_rest(ids[o]).origin
	var mao: Vector3 = em.call(lado + "Hand")
	var meio: Vector3 = em.call(lado + "HandMiddle1")
	var dedos: Vector3 = (meio - mao).normalized()
	var palma := MaoFechada.palma(sk, pre, lado)
	# cabo: do mindinho para o indicador, de través na mão, puxado um pouco para o pulso
	var cabo: Vector3 = (em.call(lado + "HandIndex1") as Vector3) - (em.call(lado + "HandPinky1") as Vector3)
	cabo = (cabo - dedos * cabo.dot(dedos)).normalized()
	cabo = (cabo - dedos * PEGADA_INCLINA).normalized()
	var fio := (dedos - cabo * dedos.dot(cabo)).normalized()
	var x := fio
	var desejo := Basis(x, cabo, x.cross(cabo))
	var palmo := (meio - mao).length()
	var centro := mao.lerp(meio, PEGADA_AO_LONGO) + palma * palmo * PEGADA_FUNDO
	var esc := modelo.scale.x
	var n: Node = sk
	while n != null and n != modelo:
		if n is Node3D:
			esc *= (n as Node3D).scale.x
		n = n.get_parent()
	var r := sk.get_bone_global_rest(ids[lado + "Hand"]).basis.orthonormalized().inverse()
	return Transform3D(r * desejo, r * (centro - mao) * esc)


static func limpar(n: Node) -> void:
	if n == null:
		return
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## Malha com brilho próprio.
static func _brilho(parent: Node3D, m: Mesh, cor: Color, pos: Vector3, forca: float = 2.5) -> MeshInstance3D:
	return Util.mesh(parent, m, cor, pos, forca)


## Fagulhas da cor da raridade, subindo devagar em volta da arma (as de quatro pontas, dos portais e das orbes).
static func faiscas(parent: Node3D, pos: Vector3, cor: Color, raio: float = 0.25, qtd: int = 10) -> CPUParticles3D:
	var p: CPUParticles3D = load("res://scripts/vfx_basico.gd").fagulhas_sempre(cor, qtd, raio, 1.05)
	p.position = pos
	parent.add_child(p)
	return p


static func _luz(parent: Node3D, cor: Color, pos: Vector3, alcance: float = 2.2, energia: float = 0.9) -> void:
	var l := OmniLight3D.new()
	l.light_color = cor
	l.omni_range = alcance
	l.light_energy = energia
	l.position = pos
	parent.add_child(l)


static func _cabo(p: Node3D, comprimento: float, cor: Color = Color(0.45, 0.31, 0.19), grossura: float = 0.035, base: float = -0.18) -> void:
	Util.mesh(p, Util.cyl(grossura, grossura, comprimento, 8), cor, Vector3(0, base + comprimento * 0.5, 0))


## Metal das ferramentas da Kenney: a lâmina cinza-clara estourava em branco com a luz do jogo.
## Escurece um pouco, dá brilho de metal e tira o aspecto de peça sem textura.
static func _aco(n: Node, cor: Color) -> void:
	Modelos.tingir(n, cor)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for s in (mi as MeshInstance3D).mesh.get_surface_count():
			var m := (mi as MeshInstance3D).get_surface_override_material(s) as StandardMaterial3D
			if m != null:
				m.metallic = 0.45
				m.roughness = 0.42
				m.metallic_specular = 0.6


## Armas do Tripo (lote 7, assets/modelos/tripo/arm_<id>.glb): [comprimento total em metros, onde a mão
## direita segura (metros a partir do pé do cabo), giro em Y para o fio ficar em +X do punho, o lado dos dedos: é ele
## que olha para a frente com a arma em pé e que chega primeiro no golpe]. Tudo 18% menor que no lote 7 (pedido de 10/12: armas grandes demais na mão). Os de duas mãos seguram mais para baixo (a esquerda vai acima na lança e abaixo no martelo).
const ARMA_TRIPO := {
	"machado_madeira": [0.78, 0.10, 0.0],
	"machado_pedra": [0.86, 0.10, 0.0],
	"martelo_pedra": [1.11, 0.25, 0.0],
	"lanca_sal": [1.64, 0.37, 0.0],
	"racha_nevoa": [0.86, 0.10, 0.0],
	"lanca_mare": [1.80, 0.41, 0.0],
	"lamina_sino": [1.07, 0.11, 0.0],
	"espada_vigia": [1.0, 0.16, 0.0],  # tools/separar_kit_baluarte.py
	"espada_sal": [1.07, 0.165, 0.0],
	"tenaz_carapacu": [0.90, 0.11, 0.0],
	"malho_lodo": [1.11, 0.25, 0.0],
	"fuso_cinza": [1.56, 0.37, 0.0],
	"badalo_arauto": [0.82, 0.11, 0.0],
	"maca_fonte": [0.82, 0.11, 0.0],
	"cajado_aprendiz": [1.6, 0.77, 0.0],  # tools/separar_kit_cajados.py; a mão pega no couro, e o orbe da ponta é do jogo (vfx_mago.gd)
	"cajado_triade": [1.68, 0.96, 0.0],
	"lanca_vigia": [1.80, 0.49, 0.0],
	"lanca_vigia_brasa": [1.80, 0.49, 0.0],
	"cetro_brasa_negra": [1.56, 0.37, 0.0],  # malha própria (tools/gerar_cetro.gd); couro em 0,27–0,475 m do arquivo
	# elementais (tools/separar_kits_elementais.py); o quarto número é onde o cabo está, em x, a partir do meio da peça (m)
	"montante_caldeira": [1.62, 0.31, 0.0, 0.0],
	"foice_nevoa": [1.78, 0.52, 0.0, -0.064],
	"ancora_mare": [1.5, 0.6, 0.0, 0.0],
	"presas_eco": [0.86, 0.11, 0.0, -0.02],
	"punhos_rocha": [0.36, 0.24, 0.0, 0.0],
	"arco_sentinela": [1.42, 0.625, 0.0, -0.115],
	# de classe (tools/separar_kits_classe.py)
	"marreta_fornalha": [1.11, 0.25, 0.0, 0.013],
	"bastao_andarilho": [1.62, 0.42, 0.0, -0.045],
	"machado_gancho": [0.82, 0.11, 0.0, -0.046],
	"cetro_sal": [0.82, 0.12, 0.0, 0.0],
	"maca_sino": [0.84, 0.12, 0.0, 0.0],
	"arco_caca": [1.36, 0.676, -0.358, 0.07],
}
## Cor do brilho das lendárias e raras do Tripo (faíscas e luz por cima do modelo, que já vem pintado).
const BRILHO_TRIPO := {
	"racha_nevoa": Color(0.55, 0.8, 1.0), "lanca_mare": Color(0.45, 0.8, 1.0), "espada_sal": Color(0.72, 0.9, 1.0),
	"lamina_sino": Color(1.0, 0.55, 0.15), "tenaz_carapacu": Color(1.0, 0.6, 0.25), "malho_lodo": Color(1.0, 0.55, 0.15),
	"fuso_cinza": Color(0.75, 0.55, 1.0), "badalo_arauto": Color(1.0, 0.85, 0.4), "maca_fonte": Color(0.45, 1.0, 0.8),
	"lanca_vigia_brasa": Color(1.0, 0.6, 0.2), "cetro_brasa_negra": Color(0.6, 0.3, 0.88),
	"montante_caldeira": Color(1.0, 0.42, 0.12), "foice_nevoa": Color(0.62, 0.36, 0.95), "ancora_mare": Color(0.3, 0.85, 0.95),
	"presas_eco": Color(0.55, 0.75, 1.0), "punhos_rocha": Color(1.0, 0.66, 0.25),
}


## Armas que ocupam a mão esquerda também: "par" = uma lâmina em cada mão; "luva" = veste as duas mãos; "arco" = só na
## esquerda (a direita puxa a corda, ver arco_jogador.gd); "harpa" = a do Bardo, que a camada_harpa.gd põe na mão e nas costas.
const NA_ESQ := {"presas_eco": "par", "punhos_rocha": "luva", "arco_sentinela": "arco", "arco_caca": "arco", "harpa_bardo": "harpa"}
## Luva na mão, nos eixos da empunhadura: quanto o meio do punho de pedra fica à frente de onde a mão seguraria (m).
const LUVA_FRENTE := 0.02
const LUVA_FORRO := 0.06


## Monta a arma `id` dentro de `p` (uma empunhadura de `punho()`, ou um nó solto para mostrar a arma sozinha).
static func arma(p: Node3D, id: String) -> void:
	limpar(p)
	MaoFechada.segurar(p, id != "maos" and id != "")
	var modelo = p.get_meta("modelo") if p.has_meta("modelo") else null
	var na_mao: bool = modelo != null and is_instance_valid(modelo)
	var jeito := String(NA_ESQ.get(id, ""))
	var esq: Node3D = null
	if na_mao:
		if jeito != "":
			esq = punho_esq(modelo)
		else:
			for velho in (modelo as Node3D).find_children("PunhoEsq", "Node3D", true, false):
				limpar(velho)
		limpar(esq)
	if id == "maos":
		return
	match jeito:
		"par":
			_uma_arma(p, id)
			if esq != null:
				_uma_arma(esq, id)
			elif not na_mao:
				_uma_arma(_solto(p, Transform3D(Basis(Vector3.BACK, 0.62), Vector3(-0.1, 0.05, 0.06))), id)
		"luva":
			_uma_arma(_solto(p, _luva_na_mao(1.0) if na_mao else Transform3D(Basis.IDENTITY, Vector3(0.17, 0, 0))), id)
			if na_mao:
				_forro(p)
			if esq != null:
				_uma_arma(_solto(esq, _luva_na_mao(-1.0)), id)
				_forro(esq)
			elif not na_mao:
				_uma_arma(_solto(p, Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3(-0.17, 0, 0))), id)
		"arco":
			var a = load("res://scripts/arco_jogador.gd").new()
			(esq if esq != null else p).add_child(a)
			a.montar(id, p if esq != null else null)
		"harpa":
			if not na_mao:
				load("res://scripts/camada_harpa.gd").sozinha(p)
		_:
			_uma_arma(p, id)


static func _solto(p: Node3D, t: Transform3D) -> Node3D:
	var n := Node3D.new()
	n.transform = t
	p.add_child(n)
	return n


## Da empunhadura para a luva: no arquivo os nós dos dedos olham para +Y, as costas da mão para +Z e o polegar para +X.
## `s` = 1 na direita, -1 na esquerda (espelhada).
static func _luva_na_mao(s: float) -> Transform3D:
	return Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, s)), Vector3(LUVA_FRENTE, 0, 0))


## O escuro de dentro da luva: sem ele, com a palma para a câmera, os dedos do personagem apareciam no fundo.
static func _forro(p: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Forro"
	var bola := SphereMesh.new()
	bola.radius = LUVA_FORRO
	bola.height = LUVA_FORRO * 2.0
	bola.radial_segments = 12
	bola.rings = 6
	mi.mesh = bola
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.035, 0.028)
	mat.roughness = 1.0
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)


## Uma peça só, com o brilho dela.
static func _uma_arma(p: Node3D, id: String) -> void:
	if id == "funda_batedor":
		var f = load("res://scripts/funda_viva.gd").new()
		var de_quem = p.get_meta("modelo") if p.has_meta("modelo") else null
		f.montar(p if is_instance_valid(de_quem) else null)
		p.add_child(f)
		return
	var raridade: String = Game.WEAPONS[id].get("raridade", "comum") if Game.WEAPONS.has(id) else "comum"
	var cor_r: Color = COR_RARIDADE[raridade]
	if ARMA_TRIPO.has(id) and ResourceLoader.exists(Tripo.RAIZ + "tripo/arm_%s.glb" % id):
		var t: Array = ARMA_TRIPO[id]
		var comp: float = t[0]
		var m := Tripo.objeto(p, "arm_" + id, Vector3(0, comp, 0), float(t[2]))
		m.position.y -= float(t[1])
		if t.size() > 3:
			m.position.x -= float(t[3])
		# na mão, a arma fica quase sempre de lado para a luz e escurecia: um pouco da própria cor acesa
		# deixa a pintura legível de cima, sem brilhar
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var mat := (mi as MeshInstance3D).material_override as StandardMaterial3D
			if mat != null and mat.albedo_texture != null:
				mat.emission_enabled = true
				mat.emission = Color.BLACK  # esta cor se soma à da textura: branca, ela desbotava a arma inteira
				mat.emission_texture = mat.albedo_texture
				mat.emission_energy_multiplier = 0.2
		if BRILHO_TRIPO.has(id):
			var cor: Color = BRILHO_TRIPO[id]
			# a cabeça da arma fica no último quarto do comprimento
			var topo := Vector3(0, comp * 0.82 - float(t[1]), 0)
			# uma em cada mão: metade para cada, e o par não brilha o dobro das outras
			var meia := 0.5 if String(NA_ESQ.get(id, "")) in ["par", "luva"] else 1.0
			faiscas(p, topo, cor, 0.12 + 0.1 * comp * 0.5, int((10 if raridade == "lendario" else 6) * meia))
			if raridade == "lendario":
				_luz(p, cor, topo, 2.2, 0.7 * meia)
		if id.begins_with("cajado_"):
			load("res://scripts/vfx_mago.gd").orbe(p, id)
		return
	match id:
		"machado_madeira":
			_aco(Modelos.add(p, "sobrevivencia/tool-axe", 3.8, Vector3(0, -0.15, 0)), Color(0.78, 0.74, 0.7))
		"machado_pedra":
			_aco(Modelos.add(p, "sobrevivencia/tool-axe-upgraded", 4.3, Vector3(0, -0.16, 0)), Color(0.74, 0.72, 0.7))
		"martelo_pedra":
			var martelo := Modelos.add(p, "sobrevivencia/tool-hammer-upgraded", 5.0, Vector3(0, -0.18, 0))
			_aco(martelo, Color(0.6, 0.56, 0.53))
			_brilho(p, Util.box(Vector3(0.16, 0.07, 0.16)), Color(1.0, 0.5, 0.15), Vector3(-0.07, 0.55, 0), 3.0)
		"lanca_sal":
			_cabo(p, 1.6, Color(0.5, 0.36, 0.22), 0.03, -0.45)
			_brilho(p, Util.cyl(0.0, 0.07, 0.32, 6), Color(0.86, 0.55, 0.72), Vector3(0, 1.31, 0), 0.45)
			Util.mesh(p, Util.cyl(0.06, 0.06, 0.06, 6), Color(0.85, 0.85, 0.9), Vector3(0, 1.13, 0))
		"racha_nevoa":
			var m := Modelos.add(p, "sobrevivencia/tool-axe-upgraded", 5.0, Vector3(0, -0.18, 0))
			_aco(m, Color(0.6, 0.68, 0.85))
			# fio de gelo-névoa
			_brilho(p, Util.box(Vector3(0.05, 0.42, 0.06)), Color(0.55, 0.8, 1.0), Vector3(-0.42, 0.95, 0), 2.5)
			faiscas(p, Vector3(-0.3, 0.95, 0), cor_r, 0.2, 8)
		"lanca_mare":
			_cabo(p, 1.75, Color(0.25, 0.32, 0.4), 0.032, -0.5)
			_brilho(p, Util.cyl(0.0, 0.085, 0.42, 6), Color(0.45, 0.8, 1.0), Vector3(0, 1.46, 0), 2.5)
			for i in 2:
				var anel := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = 0.06
				t.outer_radius = 0.085
				anel.mesh = t
				anel.material_override = Util.mat(Color(0.75, 0.88, 1.0), 1.5)
				anel.position = Vector3(0, 1.1 + 0.08 * i, 0)
				p.add_child(anel)
			faiscas(p, Vector3(0, 1.4, 0), cor_r, 0.15, 8)
		"tenaz_carapacu":
			_cabo(p, 1.0, Color(0.3, 0.38, 0.36), 0.04)
			# duas pinças da carapaça, abertas para os lados
			for s in [-1.0, 1.0]:
				var garra := _brilho(p, Util.cyl(0.0, 0.08, 0.5, 6), Color(0.35, 0.75, 0.68), Vector3(0, 0.95, 0.09 * s), 1.6)
				garra.rotation.x = 0.35 * s
			Util.mesh(p, Util.sphere(0.12), Color(0.3, 0.42, 0.4), Vector3(0, 0.72, 0))
			faiscas(p, Vector3(0, 0.9, 0), cor_r, 0.22, 10)
			_luz(p, cor_r, Vector3(0, 0.9, 0))
		"malho_lodo":
			_cabo(p, 1.05, Color(0.3, 0.22, 0.14), 0.045)
			Util.mesh(p, Util.box(Vector3(0.48, 0.3, 0.3)), Color(0.32, 0.24, 0.14), Vector3(-0.08, 0.86, 0))
			for i in 3:
				_brilho(p, Util.box(Vector3(0.5, 0.03, 0.31)), Color(1.0, 0.55, 0.15), Vector3(-0.08, 0.78 + 0.08 * i, 0), 3.0)
			faiscas(p, Vector3(-0.08, 0.9, 0), cor_r, 0.25, 12)
			_luz(p, cor_r, Vector3(0, 0.9, 0))
		"fuso_cinza":
			_cabo(p, 1.5, Color(0.28, 0.27, 0.3), 0.03, -0.4)
			# espiral de contas de cinza em volta de um fuso violeta
			for i in 8:
				var a := i * 0.9
				Util.mesh(p, Util.sphere(0.035), Color(0.55, 0.53, 0.58), Vector3(cos(a) * 0.07, 0.5 + 0.06 * i, sin(a) * 0.07))
			_brilho(p, Util.sphere(0.11), Color(0.7, 0.45, 1.0), Vector3(0, 1.15, 0), 3.0)
			faiscas(p, Vector3(0, 1.15, 0), Color(0.75, 0.55, 1.0), 0.18, 12)
			_luz(p, Color(0.7, 0.45, 1.0), Vector3(0, 1.15, 0))
		"badalo_arauto":
			_cabo(p, 0.95, Color(0.35, 0.25, 0.15), 0.04)
			var sino := _brilho(p, Util.cyl(0.11, 0.22, 0.32, 12), Color(0.95, 0.7, 0.25), Vector3(0, 0.88, 0), 1.2)
			sino.rotation.z = PI
			_brilho(p, Util.sphere(0.07), Color(1.0, 0.85, 0.4), Vector3(0, 0.68, 0), 3.0)
			faiscas(p, Vector3(0, 0.88, 0), cor_r, 0.25, 12)
			_luz(p, cor_r, Vector3(0, 0.9, 0))
		"lamina_sino":
			_cabo(p, 0.26, Color(0.25, 0.18, 0.12), 0.035, -0.12)
			Util.mesh(p, Util.box(Vector3(0.34, 0.05, 0.08)), Color(0.8, 0.6, 0.25), Vector3(0, 0.15, 0))
			Util.mesh(p, Util.box(Vector3(0.11, 0.95, 0.03)), Color(0.75, 0.72, 0.7), Vector3(0, 0.66, 0))
			_brilho(p, Util.box(Vector3(0.025, 0.9, 0.035)), Color(1.0, 0.5, 0.12), Vector3(-0.055, 0.66, 0), 3.5)
			_brilho(p, Util.cyl(0.0, 0.055, 0.14, 4), Color(1.0, 0.6, 0.2), Vector3(0, 1.2, 0), 2.0)
			faiscas(p, Vector3(0, 0.7, 0), cor_r, 0.3, 14)
			_luz(p, cor_r, Vector3(0, 0.7, 0))
		"maca_fonte":
			_cabo(p, 0.7, Color(0.35, 0.27, 0.2), 0.035, -0.2)
			Util.mesh(p, Util.cyl(0.07, 0.07, 0.1, 8), Color(0.75, 0.7, 0.55), Vector3(0, 0.5, 0))
			var cabeca := _brilho(p, Util.sphere(0.17), Color(0.35, 0.95, 0.75), Vector3(0, 0.68, 0), 1.6)
			cabeca.scale = Vector3(1.0, 1.15, 1.0)
			for i in 6:
				var a := TAU * i / 6.0
				var ponta := Util.mesh(p, Util.cyl(0.0, 0.05, 0.14, 5), Color(0.8, 0.78, 0.7), Vector3(cos(a) * 0.16, 0.68, sin(a) * 0.16))
				ponta.rotation = Vector3(sin(a) * 1.57, 0, -cos(a) * 1.57)
			_brilho(p, Util.sphere(0.05), Color(0.7, 1.0, 0.9), Vector3(0, 0.9, 0), 3.0)
			faiscas(p, Vector3(0, 0.7, 0), Color(0.45, 1.0, 0.8), 0.25, 12)
			_luz(p, Color(0.4, 1.0, 0.8), Vector3(0, 0.7, 0))
		"montante_caldeira":
			_cabo(p, 0.44, Color(0.2, 0.13, 0.1), 0.026, -0.31)
			Util.mesh(p, Util.box(Vector3(0.42, 0.06, 0.09)), Color(0.2, 0.18, 0.18), Vector3(0, 0.15, 0))
			Util.mesh(p, Util.box(Vector3(0.2, 1.05, 0.045)), Color(0.16, 0.14, 0.15), Vector3(0, 0.7, 0))
			_brilho(p, Util.box(Vector3(0.05, 0.95, 0.05)), Color(1.0, 0.42, 0.1), Vector3(0, 0.68, 0), 3.0)
		"foice_nevoa":
			_cabo(p, 1.75, Color(0.18, 0.14, 0.16), 0.026, -0.52)
			for i in 6:
				var f := Util.mesh(p, Util.box(Vector3(0.17, 0.13 - 0.018 * i, 0.03)), Color(0.24, 0.16, 0.32), Vector3(0.09 + 0.13 * i, 1.2 - 0.03 * i * i * 0.6, 0))
				f.rotation.z = -0.12 * i
		"ancora_mare":
			_cabo(p, 1.3, Color(0.3, 0.42, 0.4), 0.04, -0.33)
			for s: float in [-1.0, 1.0]:
				var g := Util.mesh(p, Util.box(Vector3(0.36, 0.09, 0.09)), Color(0.25, 0.5, 0.48), Vector3(0.16 * s, 0.93, 0))
				g.rotation.z = -0.5 * s
		"presas_eco":
			_cabo(p, 0.22, Color(0.2, 0.15, 0.13), 0.024, -0.11)
			var fio := _brilho(p, Util.box(Vector3(0.07, 0.6, 0.025)), Color(0.5, 0.72, 1.0), Vector3(0.02, 0.42, 0), 0.8)
			fio.rotation.z = -0.12
		"punhos_rocha":
			Util.mesh(p, Util.box(Vector3(0.2, 0.17, 0.19)), Color(0.42, 0.36, 0.3), Vector3(0, 0.05, 0))
			Util.mesh(p, Util.cyl(0.085, 0.11, 0.26, 8), Color(0.36, 0.31, 0.27), Vector3(0, -0.16, 0))
		"lanca_vigia":
			_cabo(p, 1.9, Color(0.45, 0.32, 0.2), 0.03, -0.6)
			Util.mesh(p, Util.cyl(0.0, 0.07, 0.3, 6), Color(0.75, 0.75, 0.8), Vector3(0, 1.45, 0))
		"lanca_vigia_brasa":
			_cabo(p, 1.9, Color(0.3, 0.22, 0.15), 0.032, -0.6)
			_brilho(p, Util.cyl(0.0, 0.08, 0.34, 6), Color(1.0, 0.55, 0.18), Vector3(0, 1.47, 0), 3.0)
			faiscas(p, Vector3(0, 1.45, 0), Color(1.0, 0.6, 0.2), 0.12, 6)
		_:
			_cabo(p, 1.0)


## Lugar dela no plano das costas, no ombro direito: para onde a ponta vai (graus a partir do prumo, para o lado dele),
## um ponto a partir do mesmo osso (m, +X esquerda, +Y cima) e que parte da arma fica nele (0 = pé do cabo, 1 = ponta).
const COSTAS_CABO := [211.0, Vector2(-0.31, 0.35), 0.15]  # as espadas: o cabo por cima do ombro
const COSTAS_CABECA := [35.0, Vector2(-0.345, 0.34), 0.85]  # as outras: a cabeça da arma por cima dele, longe do quadril
const COSTAS_HASTE := [29.0, Vector2(-0.12, 0.03), 0.5]
## Tipos com lugar próprio; os outros vão por COSTAS_HASTE (mais de 1,3 m) ou COSTAS_CABECA.
const COSTAS_DO_TIPO := {
	"lamina": COSTAS_CABO, "montante": COSTAS_CABO, "gemeas": COSTAS_CABO,
	"ancora": [211.0, Vector2(-0.31, 0.35), 0.1],  # os braços da âncora no quadril: em cima, bateriam na cabeça
	"arco": [29.0, Vector2(0.0, 0.0), 0.5],
	"funda": [206.0, Vector2(-0.18, 0.25), 0.12],  # as tiras por cima do ombro e a bolsa pendurada
	"manopla": [180.0, Vector2(-0.12, 0.14), 0.0],  # lado a lado, dedos para baixo; no cinto, a capa as atravessava
}
## Vão viradas um quarto de volta: o pino do cabo da lança de sal, contra as costas, a segurava longe delas.
const COSTAS_DE_LADO := ["lanca_sal"]


## Arma presa às costas, de chapa contra elas e assentada na roupa ou na armadura (costas.gd): no lobby (`vitrine`), a
## única, no ombro direito e por cima da capa; na partida, a do cinto, no esquerdo, porque o direito é da arma da mão,
## que passa por ele em quase todo golpe (e o martelo descansa nele). `espelha`: no outro ombro, cruzando por cima da que já estiver ali (a da mão, na escalada).
## Das que são um par (lâminas gêmeas, luvas) vai uma de cada lado, a segunda por cima da primeira.
static func nas_costas(corpo, id: String, pintura: String = "", espelha: bool = false, vitrine: bool = false) -> Node3D:
	var sk: Skeleton3D = corpo._sk
	if sk == null or corpo.punho == null or not Game.WEAPONS.has(id) or id == "maos" or NA_ESQ.get(id, "") == "harpa":
		return null
	var tipo := String(corpo.TIPO_ARMA.get(id, "machado"))
	var par: bool = NA_ESQ.get(id, "") in ["par", "luva"]
	var t: Array = ARMA_TRIPO.get(id, [1.0, 0.12, 0.0])
	var de_haste: bool = not COSTAS_DO_TIPO.has(tipo) and float(t[0]) > 1.3  # lança, foice, cetro, cajado
	var lugar: Array = COSTAS_DO_TIPO.get(tipo, COSTAS_HASTE if de_haste else COSTAS_CABECA)
	var ba := Node3D.new()
	ba.name = "ArmaGuardada"
	var lado := -1.0 if espelha == vitrine else 1.0  # -1 = ombro esquerdo
	ba.set_meta("arma", id)
	ba.set_meta("lado", lado)
	# as luvas são grossas por inteiro, não só na ponta: o que vai por cima (escudo, harpa) fica mais para fora
	ba.set_meta("grossa", tipo == "manopla")
	for n_da_vez in (2 if par else 1):
		var p := Node3D.new()
		if par:
			_uma_arma(p, id)
		else:
			arma(p, id)  # antes de entrar no esqueleto: a mão direita não se fecha por causa dela
		pintar(p, pintura)
		if not vitrine:
			for n in p.find_children("*", "", true, false):
				if n is CPUParticles3D or n is Light3D:
					n.queue_free()
		if n_da_vez == 1:
			lado = -lado
		var y := Vector3.UP.rotated(Vector3.BACK, deg_to_rad(lugar[0]) * lado)
		# o fio do machado e da foice e a curva do arco olham para fora: para dentro, a foice encostava na cabeça
		var z := Vector3(0, 0, 1 if tipo in ["machado", "foice", "arco"] and lado < 0.0 else -1)
		if id in COSTAS_DE_LADO:
			z = z.cross(y)
		var b := Basis(y.cross(z), y, z)
		if par and lado < 0.0:
			b.x = -b.x  # espelhada: o fio (ou o polegar) das duas olha para o mesmo lado do corpo
		p.set_meta("vira", b)
		p.set_meta("meio", Vector3(lugar[1].x * lado, lugar[1].y, 0))
		p.set_meta("cabo", float(t[0]) * float(lugar[2]) - float(t[1]))  # que ponto do cabo fica ali
		ba.add_child(p)
	Costas.de(corpo).guardar(ba)
	return ba


## As armas presas às costas deste esqueleto, da mais antiga para a mais nova. Com `escondidas`, também a do Bardo, que
## fica ali sem aparecer enquanto é a harpa que está guardada.
static func guardadas(sk: Skeleton3D, escondidas: bool = false) -> Array:
	var costas := sk.get_node_or_null(Costas.NOME)
	return costas.guardadas(escondidas) if costas != null else []


## Lugar, no nó das costas (Costas.de), de uma peça que vai por cima das armas guardadas (escudo, harpa): virada para
## trás, deitada como a mais de fora, a `onde` do cabo dela (m), tombada `giro` rad e do lado oposto ao da primeira, menos
## com um martelo, um espadão ou a âncora na mão, que descansam no ombro direito. Sem arma ali, fica em `sozinha`.
static func sobre_a_arma(corpo, onde: Vector3, giro: float, sozinha: Transform3D) -> Transform3D:
	var armas: Array = guardadas(corpo._sk) if corpo != null else []
	if armas.is_empty():
		return sozinha
	var lado: float = 1.0 if corpo.familia() == "martelo" else armas[0].get_meta("lado")
	var aqui := onde * Vector3(lado, 1, 0)
	var deita := Basis.IDENTITY
	for g in armas:
		var n: Vector3 = (g.get_meta("deita") as Basis).z
		var de: Vector3 = g.get_meta("onde")
		var z := de.z - (n.x * (aqui.x - de.x) + n.y * (aqui.y - de.y)) / n.z - (0.06 if g.get_meta("grossa") else 0.0)
		if z < aqui.z:
			aqui.z = z
			deita = g.get_meta("deita")
	return Transform3D(deita * Basis(Vector3.UP, PI) * Basis(Vector3.BACK, giro * lado), aqui + deita.z * onde.z)


## Caixa das malhas de `no`, nos eixos dele.
static func caixa(no: Node3D) -> AABB:
	var c := AABB()
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var a: AABB = Tripo._ate_raiz(mi, no) * (mi as MeshInstance3D).mesh.get_aabb()
		c = a if c.size == Vector3.ZERO else c.merge(a)
	return c


## Peças de armadura. `modelo` é o personagem; devolve os nós criados (para limpar depois). `id` também pode ser um
## conjunto visual (visuais.gd), que só o personagem criado veste: os outros corpos ficam com a armadura do peitoral dele.
static func armadura(modelo: Node3D, id: String) -> Array:
	var feitas: Array = []
	if Visuais.CONJUNTOS.has(id) and not modelo.has_meta("corpo"):
		id = Visuais.CONJUNTOS[id]["pecas"].get("peitoral", "nenhuma")
	modelo.set_meta("armadura", id)
	_uma_capa_so(modelo)
	Roupas.vestir(modelo, id)  # a roupa de baixo da armadura (ou a inicial)
	for c in modelo.find_children("Cabelo", "Node3D", true, false):
		(c as Node3D).visible = true  # o elmo do kit na pele esconde de novo
		if c.has_meta("sem_chapeu"):
			(c as MeshInstance3D).mesh = c.get_meta("sem_chapeu")
			c.remove_meta("sem_chapeu")
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta("malha_inteira"):  # e a bota e a luva, os pés e as mãos
			mi.mesh = mi.get_meta("malha_inteira")
	Adornos.com_armadura(modelo, false, "")
	var peito := _grupo(modelo, "Chest", feitas)
	var costas := _grupo(modelo, "UpperChest", feitas)
	var cabeca := _grupo(modelo, "Head", feitas)
	var omb_e := _grupo(modelo, "LeftArm", feitas)
	var omb_d := _grupo(modelo, "RightArm", feitas)
	var quadril := _grupo(modelo, "Hips", feitas)
	if modelo.get_node_or_null("Root/Skeleton3D") == null:
		# personagens do Tripo: cabeça bem menor e tronco mais fino que os da Kenney
		cabeca.scale = Vector3.ONE * ARMADURA_TRIPO["cabeca"]
		for g in [peito, costas, quadril]:
			g.scale = Vector3.ONE * ARMADURA_TRIPO["tronco"]
		for g in [omb_e, omb_d]:
			g.scale = Vector3.ONE * ARMADURA_TRIPO["ombro"]
		if _kit_tripo(modelo, id, feitas):
			# as raras ainda soltam fagulhas da cor delas, miúdas como as dos trajes (as grandes passavam da altura da cabeça)
			match id:
				"armadura_eco":
					_ar_do_traje(modelo, {"fagulha": Color(0.8, 0.6, 1.0)}, feitas)
				"couraca_brasa":
					_ar_do_traje(modelo, {"fagulha": Color(1.0, 0.55, 0.2), "brasa": true}, feitas)
			return feitas
	match id:
		"gibao_casca":
			Util.mesh(peito, Util.box(Vector3(0.4, 0.34, 0.27)), Color(0.46, 0.31, 0.18), Vector3(0, 0.07, 0.0))
			Util.mesh(peito, Util.box(Vector3(0.08, 0.34, 0.03)), Color(0.33, 0.22, 0.12), Vector3(0, 0.07, 0.14))
			Util.mesh(quadril, Util.box(Vector3(0.42, 0.07, 0.29)), Color(0.28, 0.19, 0.1), Vector3(0, 0.1, 0))
			Util.mesh(costas, Util.cyl(0.2, 0.26, 0.1, 10), Color(0.55, 0.45, 0.33), Vector3(0, 0.12, 0))  # gola de pelego
		"gibao_la":
			Util.mesh(peito, Util.box(Vector3(0.42, 0.36, 0.29)), Color(0.88, 0.85, 0.76), Vector3(0, 0.07, 0.0))
			Util.mesh(quadril, Util.box(Vector3(0.43, 0.08, 0.3)), Color(0.4, 0.3, 0.2), Vector3(0, 0.1, 0))
			Util.mesh(costas, Util.cyl(0.22, 0.28, 0.12, 10), Color(0.95, 0.93, 0.86), Vector3(0, 0.12, 0))
			for o in [omb_e, omb_d]:
				Util.mesh(o, Util.sphere(0.15), Color(0.92, 0.9, 0.82), Vector3(0, 0.04, 0)).scale = Vector3(1.0, 0.8, 1.0)
		"capa_charco":
			Util.mesh(peito, Util.box(Vector3(0.41, 0.35, 0.28)), Color(0.36, 0.38, 0.22), Vector3(0, 0.07, 0.0))
			var capa_j := Util.mesh(costas, Util.box(Vector3(0.5, 0.85, 0.05)), Color(0.5, 0.55, 0.3), Vector3(0, -0.32, -0.17))
			capa_j.rotation.x = 0.14
			for i in 6:
				Util.mesh(costas, Util.box(Vector3(0.025, 0.85, 0.06)), Color(0.4, 0.45, 0.22), Vector3(-0.22 + 0.088 * i, -0.32, -0.19)).rotation.x = 0.14
			Util.mesh(cabeca, Util.sphere(0.3), Color(0.5, 0.55, 0.3), Vector3(0, 0.22, -0.2)).scale = Vector3(1.1, 0.95, 0.75)
		"couraca_ferro":
			Util.mesh(peito, Util.box(Vector3(0.43, 0.37, 0.3)), Color(0.42, 0.42, 0.45), Vector3(0, 0.08, 0.0))
			for i in 3:
				Util.mesh(peito, Util.box(Vector3(0.4, 0.025, 0.02)), Color(0.6, 0.6, 0.64), Vector3(0, 0.2 - 0.11 * i, 0.155))
			Util.mesh(quadril, Util.box(Vector3(0.44, 0.09, 0.31)), Color(0.36, 0.25, 0.15), Vector3(0, 0.1, 0))
			for o in [omb_e, omb_d]:
				Util.mesh(o, Util.sphere(0.16), Color(0.46, 0.46, 0.5), Vector3(0, 0.04, 0)).scale = Vector3(1.0, 0.7, 1.0)
			Util.mesh(cabeca, Util.sphere(0.33), Color(0.45, 0.45, 0.48), Vector3(0, 0.32, 0)).scale = Vector3(1.0, 0.6, 1.0)
		"armadura_eco":
			Util.mesh(peito, Util.box(Vector3(0.43, 0.37, 0.3)), Color(0.5, 0.42, 0.36), Vector3(0, 0.08, 0.0))
			_brilho(peito, Util.box(Vector3(0.12, 0.16, 0.03)), Color(0.8, 0.55, 1.0), Vector3(0, 0.12, 0.16), 2.5)
			Util.mesh(quadril, Util.box(Vector3(0.44, 0.09, 0.31)), Color(0.34, 0.27, 0.22), Vector3(0, 0.1, 0))
			for o in [omb_e, omb_d]:
				var pedra := Util.mesh(o, Util.box(Vector3(0.24, 0.16, 0.22)), Color(0.55, 0.47, 0.4), Vector3(0, 0.06, 0))
				pedra.rotation.y = 0.4
				_brilho(o, Util.sphere(0.04), Color(0.8, 0.55, 1.0), Vector3(0, 0.16, 0), 3.0)
			faiscas(costas, Vector3(0, 0.1, -0.1), Color(0.8, 0.6, 1.0), 0.3, 8)
		"couraca_pedra":
			Util.mesh(peito, Util.box(Vector3(0.42, 0.36, 0.29)), Color(0.55, 0.56, 0.6), Vector3(0, 0.08, 0.0))
			Util.mesh(peito, Util.box(Vector3(0.24, 0.18, 0.03)), Color(0.68, 0.69, 0.72), Vector3(0, 0.12, 0.15))
			Util.mesh(quadril, Util.box(Vector3(0.43, 0.08, 0.3)), Color(0.3, 0.22, 0.14), Vector3(0, 0.1, 0))
			for o in [omb_e, omb_d]:
				var pad := Util.mesh(o, Util.sphere(0.14), Color(0.58, 0.59, 0.63), Vector3(0, 0.04, 0))
				pad.scale = Vector3(1.0, 0.75, 1.0)
		"manto_sal":
			Util.mesh(peito, Util.box(Vector3(0.41, 0.35, 0.28)), Color(0.8, 0.74, 0.78), Vector3(0, 0.07, 0.0))
			var capa := Util.mesh(costas, Util.box(Vector3(0.46, 0.8, 0.04)), Color(0.86, 0.8, 0.84), Vector3(0, -0.3, -0.17))
			capa.rotation.x = 0.12
			# capuz caído atrás da cabeça
			Util.mesh(cabeca, Util.sphere(0.3), Color(0.86, 0.8, 0.84), Vector3(0, 0.22, -0.2)).scale = Vector3(1.1, 0.95, 0.75)
			for o in [omb_e, omb_d]:
				for i in 3:
					var c := _brilho(o, Util.cyl(0.0, 0.035, 0.16, 5), Color(0.98, 0.75, 0.88), Vector3(-0.04 + 0.04 * i, 0.1, 0.03 * i), 1.2)
					c.rotation.z = -0.4 + 0.4 * i
		"carapaca":
			Util.mesh(peito, Util.box(Vector3(0.42, 0.36, 0.29)), Color(0.32, 0.44, 0.4), Vector3(0, 0.08, 0.0))
			var casco := Util.mesh(costas, Util.sphere(0.36), Color(0.38, 0.5, 0.45), Vector3(0, -0.02, -0.17))
			casco.scale = Vector3(0.9, 1.0, 0.5)
			for i in 3:
				Util.mesh(costas, Util.box(Vector3(0.42 - 0.08 * i, 0.03, 0.06)), Color(0.25, 0.33, 0.3), Vector3(0, 0.12 - 0.14 * i, -0.33))
			var elmo := Util.mesh(cabeca, Util.sphere(0.34), Color(0.36, 0.48, 0.44), Vector3(0, 0.34, 0))
			elmo.scale = Vector3(1.0, 0.72, 1.0)
			for s in [-1.0, 1.0]:
				var ponta := Util.mesh(cabeca, Util.cyl(0.0, 0.06, 0.26, 6), Color(0.45, 0.6, 0.55), Vector3(0.18 * s, 0.6, -0.02))
				ponta.rotation.z = -0.5 * s
			for o in [omb_e, omb_d]:
				var pad := Util.mesh(o, Util.sphere(0.16), Color(0.34, 0.46, 0.42), Vector3(0, 0.04, 0))
				pad.scale = Vector3(1.0, 0.8, 1.0)
		"couraca_brasa":
			Util.mesh(peito, Util.box(Vector3(0.43, 0.37, 0.3)), Color(0.2, 0.18, 0.18), Vector3(0, 0.08, 0.0))
			for i in 3:
				_brilho(peito, Util.box(Vector3(0.3 - 0.07 * i, 0.03, 0.02)), Color(1.0, 0.5, 0.15), Vector3(0, 0.2 - 0.09 * i, 0.155), 3.0)
			Util.mesh(quadril, Util.box(Vector3(0.44, 0.08, 0.31)), Color(0.15, 0.13, 0.12), Vector3(0, 0.1, 0))
			for o in [omb_e, omb_d]:
				var pad := Util.mesh(o, Util.sphere(0.15), Color(0.22, 0.2, 0.2), Vector3(0, 0.04, 0))
				pad.scale = Vector3(1.0, 0.8, 1.0)
				_brilho(o, Util.sphere(0.05), Color(1.0, 0.5, 0.15), Vector3(0, 0.15, 0), 3.0)
			faiscas(costas, Vector3(0, 0.1, -0.1), Color(1.0, 0.55, 0.2), 0.3, 10)
	return feitas


## Armaduras do Tripo feitas de um kit: um .glb (assets/modelos/tripo/kit_<id>.glb) com um nó por peça,
## separado das peças soltas que o Tripo gerou numa imagem só. Peças com "par" vêm só do lado esquerdo
## e o lado direito é o espelho. Basta pôr o arquivo: vale KIT_PADRAO, ou KIT_TRIPO[id] se existir. Medidas em metros para um corpo de ombros com KIT_OMBROS de largura,
## nos eixos do modelo em descanso (+X esquerda, +Y cima, +Z frente), a partir do osso:
## "de"/"ate"/"t": a peça fica entre dois ossos (t = 0 no primeiro, 1 no segundo); "pos" soma a isso;
## A "luva" é a braçadeira do braço esquerdo, com o cotovelo para +Y, o polegar para +Z e as costas da mão para +X
## (tools/armaduras_do_tripo.py); a mão fica à mostra, pintada de luva (tools/pintar_roupas.py);
## "tam" é a maior medida da peça (segue a largura dos ombros, menos com "fixo"); "giro" em graus; "alinhar" deita o +Y da peça ao longo de de -> ate (invertido).
const KIT_OMBROS := 0.54
## Medidas de todo kit no formato padrão (6 peças); KIT_TRIPO troca as de uma armadura que precise.
const KIT_PADRAO := {
	"elmo": {"de": "Head", "ate": "Head", "t": 0.0, "pos": Vector3(0, 0.0, 0.01), "tam": 0.45, "fixo": true},
	"peitoral": {"de": "Spine1", "ate": "Neck", "t": 0.4, "pos": Vector3(0, 0.0, 0.03), "tam": 0.74},
	"cinto": {"de": "Hips", "ate": "Spine", "t": 0.0, "pos": Vector3(0, 0.02, 0.0), "tam": 0.6},
	"ombreira": {"de": "LeftArm", "ate": "LeftForeArm", "t": 0.0, "pos": Vector3(0.04, 0.07, 0.0), "tam": 0.38, "par": true},
	"luva": {"de": "LeftForeArm", "ate": "LeftHand", "t": 0.6, "pos": Vector3.ZERO, "tam": 0.2, "alinhar": true, "par": true},
	"bota": {"de": "LeftFoot", "ate": "LeftFoot", "t": 0.0, "pos": Vector3(0, 0.06, 0.05), "tam": 0.38, "giro": Vector3(0, 180, 0), "par": true,
		"giro_pele": Vector3.ZERO},
}
## Trocas por armadura (só o que muda em relação ao KIT_PADRAO). "cobre": a roupa e a pele furavam as faces grandes da peça;
## "mangas": o peitoral tem mangas, que acompanham o braço (_fazer_kit_na_pele); "anel": o quanto da altura do cinto é o
## cinto (o resto é a ponta da faixa ou a bolsa pendurada).
const KIT_TRIPO := {
	"gibao_casca": {"peitoral": {"cobre": true}},
	"gibao_la": {"peitoral": {"cobre": true}},
	"couraca_ferro": {"peitoral": {"cobre": true}},
	"couraca_pedra": {"peitoral": {"cobre": true}},
	"capa_charco": {"peitoral": {"cobre": true, "mangas": true}, "cinto": {"anel": 0.4}},
	"manto_sal": {"peitoral": {"cobre": true, "mangas": true}, "cinto": {"cobre": true, "anel": 0.42}},
	"armadura_eco": {"peitoral": {"cobre": true}},
	"carapaca": {"peitoral": {"cobre": true}},
	"couraca_brasa": {"peitoral": {"cobre": true}},
	"traje_geada": {"peitoral": {"cobre": true}},
	"traje_brasa": {"peitoral": {"cobre": true, "mangas": true}, "cinto": {"cobre": true, "anel": 0.42}},
}


## Personagem criado (corpo do Meshy): as peças vão na pele, encaixadas pelo tamanho de cada parte do corpo
## e com os pesos da pele de baixo (ver armadura_pele.gd). "pele": ossos que podem dar peso à peça (lado
## esquerdo; o direito é o espelho). O encaixe de cada peça está em _encaixe().
const NA_PELE := {
	"elmo": ["Head", "HeadTop_End", "Neck"],
	"peitoral": ["Hips", "Spine", "Spine1", "Spine2", "Neck", "LeftShoulder", "RightShoulder"],
	"cinto": ["Hips", "Spine"],
	"ombreira": ["LeftShoulder", "LeftArm", "Spine2"],
	"luva": ["LeftForeArm"],
	"bota": ["LeftFoot", "LeftToeBase", "LeftToe_End", "LeftLeg"],
}
## Os ossos vizinhos cuja pele a borda da peça também tampa ("cobre" em KIT_TRIPO).
const PELE_DA_BORDA := {"peitoral": ["LeftArm", "RightArm"], "cinto": ["LeftUpLeg", "RightUpLeg"]}
## Quanto a pele pode sair da face para a peça ir atrás dela (m): mais que isso, o pano solto virava aba.
const FURO_DA_PECA := 0.015


## O fio de fumaça e as fagulhas que saem dos ombros de alguns trajes. Só visual, pouca coisa, e fica para trás quando ele corre.
static func _ar_do_traje(modelo: Node3D, ar: Dictionary, feitas: Array) -> void:
	if ar.is_empty():
		return
	var basico = load("res://scripts/vfx_basico.gd")
	var no := _grupo(modelo, "UpperChest", feitas)
	if ar.has("fumo"):
		var cor: Color = ar["fumo"]
		var f: CPUParticles3D = basico.nuvem_sempre(cor, 7, 0.16, 0.15, 1.3, 0.35, cor.a, Vector3(0.26, 0.10, 0.10))
		f.position = Vector3(0, 0.05, -0.10)
		no.add_child(f)
	if ar.has("fagulha"):
		var g: CPUParticles3D = basico.fagulhas_sempre(ar["fagulha"], 7, 0.36, 0.16, 0.32, 1.6, ar.get("brasa", false))
		no.add_child(g)


## Veste a armadura `id` com as peças do kit, se o personagem for do Tripo e o kit existir.
static func _kit_tripo(modelo: Node3D, id: String, feitas: Array) -> bool:
	var arquivo := Tripo.RAIZ + "tripo/kit_%s.glb" % id
	if Visuais.CONJUNTOS.has(id):
		if not _kit_na_pele(modelo, id, "", feitas):
			return false
		_ar_do_traje(modelo, Visuais.CONJUNTOS[id].get("ar", {}), feitas)
		return true
	if not ResourceLoader.exists(arquivo):
		return false
	if modelo.has_meta("clipes") or (modelo.has_meta("personagem") and Tripo.tem_clipes(modelo)):
		if _kit_na_pele(modelo, id, arquivo, feitas):
			return true
	var achados := modelo.find_children("*", "Skeleton3D", true, false)
	if achados.is_empty():
		return false
	var sk: Skeleton3D = achados[0]
	var pre := _prefixo_tripo(sk)
	var giro_sk := _giro_esqueleto(modelo, sk)
	var esc := modelo.scale.x
	var n: Node = sk
	while n != null and n != modelo:
		if n is Node3D:
			esc *= (n as Node3D).scale.x
		n = n.get_parent()
	# posição de descanso de um osso, em metros e nos eixos do modelo
	var em := func(osso: String) -> Vector3:
		var i := sk.find_bone(pre + osso)
		return giro_sk * sk.get_bone_global_rest(i).origin * esc if i >= 0 else Vector3.ZERO
	var ombros: float = (em.call("LeftArm") - em.call("RightArm")).length()
	var k := ombros / KIT_OMBROS if ombros > 0.05 else 1.0
	var kit: Node3D = load(arquivo).instantiate()
	var trocas: Dictionary = KIT_TRIPO.get(id, {})
	for nome in KIT_PADRAO:
		var d: Dictionary = (KIT_PADRAO[nome] as Dictionary).merged(trocas.get(nome, {}), true)
		var fonte := Modelos.malha(kit.find_child(nome, true, false))
		if fonte == null:
			continue
		var de := String(d["de"])
		var ate := String(d["ate"])
		if sk.find_bone(pre + de) < 0:
			continue
		# onde a peça fica no corpo todo (lado esquerdo), em metros nos eixos do modelo
		var p0: Vector3 = em.call(de)
		var p1: Vector3 = em.call(ate) if sk.find_bone(pre + ate) >= 0 else p0
		var maior := fonte.mesh.get_aabb().size
		var kk := 1.0 if d.get("fixo", false) else k  # cabeças são parecidas em todos; o tronco muda muito
		var s := float(d["tam"]) * kk / maxf(maxf(maior.x, maior.y), maxf(maior.z, 0.001))
		var base := Basis.IDENTITY
		if d.get("alinhar", false) and (p1 - p0).length() > 0.001:
			base = Basis(Quaternion(Vector3.UP, (p0 - p1).normalized()))
		var gi: Vector3 = d.get("giro", Vector3.ZERO)
		base = base * Basis.from_euler(gi * PI / 180.0)
		var no_corpo := Transform3D(base.scaled_local(Vector3.ONE * s), p0 + (p1 - p0) * float(d["t"]) + (d["pos"] as Vector3) * kk)
		var lados := [de, de.replace("Left", "Right")] if d.get("par", false) else [de]
		for osso in lados:
			if sk.find_bone(pre + osso) < 0:
				continue
			var espelho: bool = osso != de
			var g := _grupo(modelo, osso, feitas)
			if not (osso in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]):
				# o anexo dos membros vem nos eixos do osso: passa para os eixos do modelo em descanso
				g.basis = (giro_sk * sk.get_bone_global_rest(sk.find_bone(pre + osso)).basis).orthonormalized().inverse()
			var t := no_corpo
			if espelho:
				t = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO) * t
			var mi := MeshInstance3D.new()
			mi.mesh = fonte.mesh
			var mat := fonte.get_active_material(0)
			if mat is StandardMaterial3D:
				var m := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				m.roughness = 0.85
				mi.material_override = m
			mi.transform = Transform3D(Basis.IDENTITY, -em.call(osso)) * t
			mi.name = nome + ("_d" if espelho else "")
			g.add_child(mi)
	kit.free()
	return true


## Uma peça solta do kit de uma armadura ("peitoral", "bota"...) com `tam` metros na maior medida e o pé em `pos`, para
## o mostruário das bancas da vila (npc.gd). A frente da peça é o +Z.
static func peca_do_kit(pai: Node3D, id: String, nome: String, tam: float, pos: Vector3, giro: float = 0.0) -> MeshInstance3D:
	var kit: Node3D = load(Tripo.RAIZ + "tripo/kit_%s.glb" % id).instantiate()
	var fonte := Modelos.malha(kit.find_child(nome, true, false))
	var caixa := fonte.mesh.get_aabb()
	var s := tam / maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
	var m := (fonte.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
	Tripo.ArteFosca.foscar(m)
	var mi := MeshInstance3D.new()
	mi.mesh = fonte.mesh
	mi.material_override = m
	mi.scale = Vector3.ONE * s
	mi.rotation.y = giro
	mi.position = pos - Vector3(0, caixa.position.y * s, 0)
	pai.add_child(mi)
	kit.free()
	return mi


## Veste o kit na pele do personagem criado: todas as peças (e os espelhos) numa malha só com os ossos do
## corpo, uma superfície por peça ("<peça>|<lado>"). A malha vem pronta de assets/modelos/tripo/pele/
## (tests/assar_armaduras.tscn) ou é feita na hora (lento: ~10 s por armadura) e guardada na memória.
static func _kit_na_pele(modelo: Node3D, id: String, arquivo: String, feitas: Array) -> bool:
	var achados := modelo.find_children("*", "Skeleton3D", true, false)
	if achados.is_empty():
		return false
	var sk: Skeleton3D = achados[0]
	var corpo_mi: MeshInstance3D = null
	for c in sk.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).skin != null and not (String(c.name).begins_with("Pele") or String(c.name).begins_with("Roupa") or String(c.name).begins_with("Adorno")):
			corpo_mi = c
			break
	if corpo_mi == null:
		return false
	var corpo := String(modelo.get_meta("corpo", "corpo%d" % corpo_mi.mesh.get_rid().get_id()))
	var visual := arquivo == ""  # conjunto visual: a malha vem sempre pronta e a pintura é a dele
	var malha := ArmaduraPele.malha_do_kit(corpo, id)
	if malha == null and visual:
		return false
	var kit: Node3D = Node3D.new() if visual else load(arquivo).instantiate()
	if malha == null:
		malha = _fazer_kit_na_pele(modelo, sk, corpo_mi, id, kit)
		ArmaduraPele.guardar(corpo + "|" + id, malha)
	if Adornos.esconde_elmo(modelo):
		malha = _sem_elmo(malha)
	var mi: MeshInstance3D = PanoVivo.new() if malha.has_meta("balanco") else MeshInstance3D.new()
	mi.name = "Pele_" + id
	mi.mesh = malha
	sk.add_child(mi)
	mi.transform = corpo_mi.transform
	mi.skin = corpo_mi.skin
	mi.skeleton = mi.get_path_to(sk)
	var tem_elmo := false
	var tem_peitoral := false
	var tampam: Array = Visuais.CONJUNTOS[id].get("tampa", []).duplicate() if visual else []  # as peças que escondem a pele de baixo
	for s in malha.get_surface_count():
		var peca := malha.surface_get_name(s).get_slice("|", 0)
		if peca in ArmaduraPele.SOB_A_PECA and not peca in tampam:
			tampam.append(peca)
		tem_elmo = tem_elmo or peca == "elmo"
		tem_peitoral = tem_peitoral or peca == "peitoral"
		var fonte := Modelos.malha(kit.find_child(peca, true, false)) if not visual else null
		var base_mat := fonte.get_active_material(0) if fonte != null else null
		if base_mat is StandardMaterial3D:
			var m := (base_mat as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.roughness = 0.85
			mi.set_surface_override_material(s, m)
		elif visual:
			var m := StandardMaterial3D.new()
			m.albedo_texture = Visuais.textura_da_peca(id, peca)
			m.roughness = 0.85
			var pano: bool = Visuais.CONJUNTOS[id].get("panos", false) and not Visuais.CONJUNTOS[id]["pecas"].has(peca)
			if peca == "tabardo" or pano:
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.vertex_color_use_as_albedo = pano  # o claro-escuro das pregas
			m.vertex_color_is_srgb = true
			var brilho := Visuais.brilho_do_traje(id) if pano else null
			if brilho != null:  # a cor `emission` soma à textura: preta, só acende o que está pintado
				m.emission_enabled = true
				m.emission = Color.BLACK
				m.emission_texture = brilho
				m.emission_energy_multiplier = Visuais.LUZ_DO_TRAJE
			mi.set_surface_override_material(s, m)
	if mi is PanoVivo:
		mi.preparar(sk)
	feitas.append(mi)
	kit.free()
	# cabelo some debaixo do elmo, e os pés e as mãos dentro da bota e da luva
	var corte: Array = Visuais.CONJUNTOS[id].get("corte", []) if visual else []
	for c in modelo.find_children("Cabelo", "Node3D", true, false):
		(c as Node3D).visible = not tem_elmo or not corte.is_empty()
		if tem_elmo and not corte.is_empty() and c is MeshInstance3D:
			c.set_meta("sem_chapeu", c.mesh)
			c.mesh = ArmaduraPele.cabelo_sob(c.mesh, corte, Transform3D(_giro_esqueleto(modelo, sk), Vector3.ZERO) * (c as MeshInstance3D).transform)
	if not tampam.is_empty():
		corpo_mi.set_meta("malha_inteira", corpo_mi.mesh)
		corpo_mi.mesh = ArmaduraPele.sem_pele(corpo_mi.mesh, corpo_mi.skin, tampam)
	var panos: bool = visual and Visuais.CONJUNTOS[id].get("panos", false)
	Adornos.com_armadura(modelo, tem_elmo, id if tem_peitoral or panos else "")
	return true


static var _sem_elmos := {}


## A armadura sem o elmo, para quem prefere mostrar o rosto e os adornos (aba Personagem).
static func _sem_elmo(malha: ArrayMesh) -> ArrayMesh:
	var chave := malha.get_rid()
	if not _sem_elmos.has(chave):
		var nova := malha.duplicate() as ArrayMesh
		for s in range(nova.get_surface_count() - 1, -1, -1):
			if nova.surface_get_name(s).begins_with("elmo"):
				nova.surface_remove(s)
		_sem_elmos[chave] = nova
	return _sem_elmos[chave]


static func _fazer_kit_na_pele(modelo: Node3D, sk: Skeleton3D, corpo_mi: MeshInstance3D, id: String, kit: Node3D) -> ArrayMesh:
	var pre := _prefixo_tripo(sk)
	var giro_sk := _giro_esqueleto(modelo, sk)
	# espaço do corpo: eixos do modelo (+X esquerda, +Z frente), unidade do arquivo
	var para_corpo := Transform3D(giro_sk, Vector3.ZERO) * corpo_mi.transform
	var de_corpo := para_corpo.affine_inverse()
	var d := ArmaduraPele.dados(corpo_mi, para_corpo)
	var osso := func(nome: String) -> Vector3:
		var i := sk.find_bone(pre + nome)
		return giro_sk * sk.get_bone_global_rest(i).origin if i >= 0 else Vector3.ZERO
	var trocas: Dictionary = KIT_TRIPO.get(id, {})
	var junta := ArrayMesh.new()
	for nome in KIT_PADRAO:
		var dd: Dictionary = (KIT_PADRAO[nome] as Dictionary).merged(trocas.get(nome, {}), true)
		var fonte := Modelos.malha(kit.find_child(nome, true, false))
		if fonte == null:
			continue
		var local := _encaixe(nome, dd, fonte.mesh, d, osso)
		var molda := Callable()
		var cobre := PackedInt32Array()
		if nome == "elmo":
			var cab := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["Head"]))
			if dd.has("cobre"):
				# o crânio, as têmporas e as orelhas ficam dentro do elmo; o rosto não, que aparece na abertura
				for i in ArmaduraPele.regiao(d, ["Head", "HeadTop_End"]):
					var p: Vector3 = ((d["pos"] as PackedVector3Array)[i] - cab.get_center()) / (cab.size * 0.5)
					if p.y > 0.4 or p.z < 0.3:
						cobre.append(i)
			molda = _abracar(nome, fonte.mesh, local, d, osso)
		elif nome != "ombreira":
			molda = _abracar(nome, fonte.mesh, local, d, osso, float(dd.get("anel", 1.0)))
		var lados := ["Left", "Right"] if dd.get("par", false) else [""]
		for lado in lados:
			var espelhada := molda
			if lado == "Right" and molda.is_valid():
				espelhada = func(p: Vector3) -> Vector3: return (molda.call(p * Vector3(-1, 1, 1)) as Vector3) * Vector3(-1, 1, 1)
			var pele: Array = NA_PELE[nome].duplicate()
			var t := local
			if lado == "Right":
				t = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO) * local
				pele = pele.map(func(o): return String(o).replace("Left", "Right"))
			if dd.has("mangas"):
				pele += ["LeftArm", "RightArm"]
			var furo := ArmaduraPele.FURO_MAX
			if dd.has("cobre") and nome != "elmo":
				cobre = ArmaduraPele.regiao(d, pele + PELE_DA_BORDA.get(nome, []))
				furo = FURO_DA_PECA
			var m := ArmaduraPele.vestir(fonte.mesh, t, d, pele, de_corpo, ArmaduraPele.FOLGA, 0.06, Callable(), espelhada, cobre, furo)
			if m == null:
				continue
			for s in m.get_surface_count():
				junta.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(s))
				junta.surface_set_name(junta.get_surface_count() - 1, "%s|%s|%d" % [nome, lado, s])
	return junta


const ABRACO := Vector2i(36, 26)  # voltas (ângulo) e andares (altura) da tabela de _abracar
const SEM_PONTO := -9.0
const ABRACO_FOLGA := {"peitoral": 0.016, "cinto": 0.017, "luva": 0.012, "bota": 0.012, "elmo": 0.022}


## Peça que o corpo atravessa (elmo, peitoral, cinto, braçadeira, cano da bota): cada andar dela fica no meio do mesmo andar do
## corpo e abre para fora, por igual em volta, onde a pele passaria. Empurrada ponto a ponto (ArmaduraPele.vestir), a borda
## saía rasgada e a perna furava o cano. Devolve a função que move um ponto do espaço do corpo.
## `anel`: do cinto, quanto da altura dele é cinto (KIT_TRIPO); a bolsa e a ponta da faixa vão junto com o trecho de cima delas.
static func _abracar(nome: String, m: Mesh, local: Transform3D, d: Dictionary, osso: Callable, anel := 1.0) -> Callable:
	var ossos: Array = {"peitoral": ["Hips", "Spine", "Spine1", "Spine2", "LeftShoulder", "RightShoulder"], "cinto": ["Hips", "Spine", "LeftUpLeg", "RightUpLeg"],
		"luva": ["LeftForeArm"], "bota": ["LeftLeg", "LeftFoot"], "elmo": ["Head", "HeadTop_End"]}[nome]
	# a casa da peça: o eixo dela é o Y
	var casa := Transform3D.IDENTITY
	if nome == "luva":
		casa = Transform3D(local.basis.orthonormalized(), osso.call("LeftHand"))
	var volta := casa.affine_inverse()
	var pele := volta * ArmaduraPele.pontos_da_pele(d, ossos)
	var peca := ArmaduraPele.pontos_das_faces(volta * local * m.get_faces(), 0.012)
	var cx := _caixa_de(peca, Basis.IDENTITY)
	var y0 := cx.position.y
	var y1 := cx.end.y
	if nome == "bota":  # só o cano: o pé fica como está (o do corpo some dentro dele)
		y0 = (osso.call("LeftFoot") as Vector3).y
	y0 = lerpf(y1, y0, anel)
	var alto := (y1 - y0) / ABRACO.y
	# o cano da bota para antes do joelho
	var curto := 1.0 if nome != "bota" else minf(1.0, ((osso.call("LeftLeg") as Vector3).y - 0.07 - y0) / (y1 - y0))
	for i in peca.size() if curto < 1.0 else 0:
		if peca[i].y > y0:
			peca[i].y = y0 + (peca[i].y - y0) * curto
	alto *= curto
	var meio_c := _meios(pele, y0, alto)
	var meio_p := _meios(peca, y0, alto)
	# o quanto falta em cada casa da tabela para a peça passar por fora da pele
	var raio_c := _raios(pele, meio_c, y0, alto, false)
	var raio_p := _raios(peca, meio_p, y0, alto, true)
	var falta := PackedFloat32Array()
	for i in raio_c.size():
		falta.append(clampf(raio_c[i] + float(ABRACO_FOLGA[nome]) - raio_p[i], -0.08 if nome == "cinto" else 0.0, 0.07) if raio_c[i] > 0.0 and raio_p[i] > 0.0 else SEM_PONTO)
	if nome == "cinto":  # o cinto abre e fecha por inteiro: com a barra mais aberta que o alto, as placas dele entortavam
		for a in ABRACO.x:
			var maior := SEM_PONTO
			for k in range(ABRACO.y / 3, ABRACO.y * 2 / 3):  # a beirada de baixo já pega a curva do quadril, e ele ficava solto atrás
				maior = maxf(maior, falta[k * ABRACO.x + a])
			for k in ABRACO.y:
				falta[k * ABRACO.x + a] = maior
	# alisada, a tabela perde a ponta (a orelha furava o capuz): o que faltou entra numa segunda volta
	var lisa := _alisar(falta)
	for vez in 2:
		var resto := falta.duplicate()
		for i in resto.size():
			resto[i] = SEM_PONTO if falta[i] == SEM_PONTO else maxf(falta[i] - lisa[i], 0.0)
		resto = _alisar(resto)
		for i in lisa.size():
			lisa[i] += resto[i]
	falta = lisa
	var anda := []
	for k in ABRACO.y:
		var v: Vector2 = meio_c[k] - meio_p[k]
		anda.append(v)
	if nome == "elmo":  # a cabeça não é um tubo: seguindo o queixo, a barra do capuz virava um bico
		anda.fill(Vector2.ZERO)
	if nome == "cinto":
		var todo: Vector2 = anda.reduce(func(s, v): return s + v, Vector2.ZERO) / ABRACO.y
		anda.fill(todo)
	for vez in 3:  # o eixo muda devagar de um andar para o outro
		var a := anda.duplicate()
		for k in ABRACO.y:
			anda[k] = ((a[maxi(k - 1, 0)] as Vector2) + a[k] * 2.0 + a[mini(k + 1, ABRACO.y - 1)]) * 0.25
	return func(p: Vector3) -> Vector3:
		var q := volta * p
		if q.y > y0:
			q.y = y0 + (q.y - y0) * curto
		var f := (q.y - y0) / alto - 0.5
		var entra := 1.0
		if nome == "bota":
			entra = smoothstep(-1.0, 6.0, f)
		f = clampf(f, 0.0, ABRACO.y - 1.001)
		var k := int(f)
		var meio: Vector2 = (meio_p[k] as Vector2).lerp(meio_p[k + 1], f - k)
		var r := Vector2(q.x, q.z) - meio
		var g := fposmod(r.angle() / TAU, 1.0) * ABRACO.x - 0.5
		var gi := posmod(floori(g), ABRACO.x)
		var gj := (gi + 1) % ABRACO.x
		var fg := g - floorf(g)
		var mais := lerpf(lerpf(falta[k * ABRACO.x + gi], falta[k * ABRACO.x + gj], fg), lerpf(falta[(k + 1) * ABRACO.x + gi], falta[(k + 1) * ABRACO.x + gj], fg), f - k)
		var s := meio + (anda[k] as Vector2).lerp(anda[k + 1], f - k) * entra + r + r.normalized() * mais * entra
		return casa * Vector3(s.x, q.y, s.y)


## O meio (x, z) de cada andar de uma nuvem de pontos em volta do eixo Y.
static func _meios(pts: PackedVector3Array, y0: float, alto: float) -> Array:
	var de := []
	var ate := []
	for k in ABRACO.y:
		de.append(Vector2(INF, INF))
		ate.append(Vector2(-INF, -INF))
	for p in pts:
		var f := (p.y - y0) / alto
		for k in [int(floorf(f - 0.5)), int(floorf(f + 0.5))]:
			if k >= 0 and k < ABRACO.y:
				de[k] = (de[k] as Vector2).min(Vector2(p.x, p.z))
				ate[k] = (ate[k] as Vector2).max(Vector2(p.x, p.z))
	var meios := []
	var ultimo := Vector2.INF
	for k in ABRACO.y:
		if (de[k] as Vector2).x < INF:
			ultimo = ((de[k] as Vector2) + ate[k]) * 0.5
		meios.append(ultimo)
	for k in range(ABRACO.y - 1, -1, -1):  # os andares vazios de baixo copiam o primeiro cheio
		if meios[k] == Vector2.INF:
			meios[k] = meios[k + 1] if k + 1 < ABRACO.y else Vector2.ZERO
	return meios


## A maior distância do eixo em cada casa da tabela (ou a média, com `media`: a peça tem forro, e o que sobra dele por
## dentro contava como parede); -1 onde não há ponto.
static func _raios(pts: PackedVector3Array, meios: Array, y0: float, alto: float, media: bool) -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(ABRACO.x * ABRACO.y)
	r.fill(-1.0)
	var quantos := PackedInt32Array()
	quantos.resize(r.size())
	for p in pts:
		var k := floori((p.y - y0) / alto)
		if k < 0 or k >= ABRACO.y:
			continue
		var v: Vector2 = Vector2(p.x, p.z) - meios[k]
		var c := k * ABRACO.x + mini(int(fposmod(v.angle() / TAU, 1.0) * ABRACO.x), ABRACO.x - 1)
		var l := v.length()
		if media:
			r[c] = (maxf(r[c], 0.0) * quantos[c] + l) / (quantos[c] + 1)
			quantos[c] += 1
		else:
			r[c] = maxf(r[c], l)
	return r


## Cada casa fica com a maior das vizinhas (a pele não pode passar) e depois a média delas; casa vazia copia as do lado.
static func _alisar(t: PackedFloat32Array) -> PackedFloat32Array:
	for vez in 5:
		var n := t.duplicate()
		for k in ABRACO.y:
			for a in ABRACO.x:
				var maior := SEM_PONTO
				var soma := 0.0
				var peso := 0.0
				for dk in [-1, 0, 1]:
					for da in [-1, 0, 1]:
						if k + dk < 0 or k + dk >= ABRACO.y:
							continue
						var v := t[(k + dk) * ABRACO.x + posmod(a + da, ABRACO.x)]
						if v == SEM_PONTO:
							continue
						maior = maxf(maior, v)
						var w := 1.0 / (1.0 + absi(dk) + absi(da))
						soma += v * w
						peso += w
				if peso > 0.0:
					n[k * ABRACO.x + a] = maior if vez == 0 else soma / peso
		t = n
	for i in t.size():
		if t[i] == SEM_PONTO:
			t[i] = 0.0
	return t


## Onde a peça `nome` fica no corpo (transformação do arquivo do kit para o espaço do corpo, lado esquerdo).
## A peça é girada como no encaixe por ossos (KIT_PADRAO) e depois medida e encaixada na parte do corpo que
## cobre: elmo em volta da cabeça, peitoral no peito, cinto na cintura, ombreira no ombro, luva no antebraço e bota no pé.
static func _encaixe(nome: String, dd: Dictionary, m: Mesh, d: Dictionary, osso: Callable) -> Transform3D:
	var base := Basis.IDENTITY
	var p0: Vector3 = osso.call(String(dd["de"]))
	var p1: Vector3 = osso.call(String(dd["ate"]))
	if dd.get("alinhar", false) and (p1 - p0).length() > 0.001:
		base = Basis(Quaternion(Vector3.UP, (p0 - p1).normalized()))
	# "giro_pele": giro próprio do encaixe na pele (as botas do kit já vêm de bico para a frente do corpo do
	# Meshy; o giro de 180° do encaixe por ossos deixava o bico para trás)
	var gi: Vector3 = dd.get("giro_pele", dd.get("giro", Vector3.ZERO))
	base = base * Basis.from_euler(gi * PI / 180.0)
	if nome == "luva":
		# em pé no antebraço, com o polegar para onde aponta o do corpo
		var y := (p0 - p1).normalized()
		var polegar: Vector3 = osso.call("LeftHandThumb1") - p1
		var z := (polegar - y * polegar.dot(y)).normalized()
		base = Basis(y.cross(z), y, z)
	# caixa da peça já girada
	var q := AABB()
	var primeiro := true
	for s in m.get_surface_count():
		for v in (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var w := base * v
			if primeiro:
				q = AABB(w, Vector3.ZERO)
				primeiro = false
			else:
				q = q.expand(w)
	var qc := q.get_center()
	var esc := 1.0
	var centro := Vector3.ZERO
	match nome:
		"elmo":
			var r := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["Head", "HeadTop_End"]))
			esc = maxf(r.size.x * 1.22 / q.size.x, r.size.z * 1.2 / q.size.z)
			# topo do elmo acima do topo da cabeça (a cabeça careca não pode aparecer por cima)
			centro = Vector3(r.get_center().x, r.end.y + 0.045 - esc * (q.end.y - qc.y), r.get_center().z - 0.01)
		"peitoral":
			# da cintura ao ombro na altura; na largura e na fundura, o meio do peitoral (sem a ombreira do pano) contra o
			# mesmo trecho do tronco. As três medidas mudam pouco uma da outra, para o desenho não esticar.
			var tronco := ArmaduraPele.regiao(d, ["Hips", "Spine", "Spine1", "Spine2"])
			var ombro := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["Spine2", "LeftShoulder", "LeftArm"]), func(p): return p.x > 0.10 and p.x < 0.14)
			var de := lerpf((osso.call("Hips") as Vector3).y, (osso.call("Spine") as Vector3).y, 0.5)
			var ate := ombro.end.y + 0.018
			var alto := (ate - de) / q.size.y
			var faixa := func(p: Vector3, y0: float, h: float) -> bool: return p.y > y0 + h * 0.2 and p.y < y0 + h * 0.6
			var r := ArmaduraPele.caixa(d, tronco, func(p): return faixa.call(p, de, ate - de))
			var c := _caixa_dos(m, base, func(p): return faixa.call(p, q.position.y, q.size.y))
			var tres := Vector3((r.size.x + 0.035) / c.size.x, alto, (r.size.z + 0.045) / c.size.z)
			var medio := (tres.x + tres.y + tres.z) / 3.0
			tres = tres.clamp(Vector3.ONE * medio * 0.9, Vector3.ONE * medio * 1.12)
			var meio := Vector3(r.get_center().x, (de + ate) * 0.5, r.get_center().z)
			return Transform3D(Basis.from_scale(tres) * base, meio - tres * Vector3(c.get_center().x, qc.y, c.get_center().z))
		"cinto":
			var quadril: Vector3 = osso.call("Hips")
			var y := lerpf(quadril.y, (osso.call("Spine") as Vector3).y, 0.25)
			var r := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["Hips", "Spine", "LeftUpLeg", "RightUpLeg"]), func(p): return absf(p.y - y) < 0.04)
			# "anel": o que passa dele para baixo é a ponta da faixa ou a bolsa, que não conta na medida
			var pe_do_anel := q.end.y - q.size.y * float(dd.get("anel", 1.0))
			var c := _caixa_dos(m, base, func(p): return p.y >= pe_do_anel - 0.001)
			var tres := Vector3((r.size.x + 0.03) / c.size.x, 1.0, (r.size.z + 0.035) / c.size.z)
			tres.y = (tres.x + tres.z) * 0.5
			return Transform3D(Basis.from_scale(tres) * base, Vector3(r.get_center().x, y, r.get_center().z) - tres * Vector3(c.get_center().x, (pe_do_anel + q.end.y) * 0.5, c.get_center().z))
		"ombreira":
			var braco: Vector3 = osso.call("LeftArm")
			var r := ArmaduraPele.caixa(d, ArmaduraPele.regiao(d, ["LeftShoulder", "LeftArm"]), func(p): return p.y > braco.y - 0.12 and absf(p.x - braco.x) < 0.05)
			# pousada no ombro: a borda de dentro fica do lado do pescoço e o alto dela, logo acima da pele
			esc = r.size.z * float(dd.get("larga", 0.94)) / q.size.z
			centro = Vector3(braco.x - 0.055 + esc * q.size.x * 0.5, r.end.y + 0.028 - esc * q.size.y * 0.5, r.get_center().z)
		"luva":
			# a braçadeira vai do punho para cima e tem a grossura do antebraço
			var ante := ArmaduraPele.regiao(d, ["LeftForeArm"])
			var deita := base.inverse()
			var braco := (p0 - p1).length()
			var pos_a: PackedVector3Array = d["pos"]
			var pts := PackedVector3Array()
			for i in ante:
				var w := deita * (pos_a[i] - p1)
				if w.y > 0.0 and w.y < braco * 0.7:
					pts.append(w)
			var r := _caixa_de(pts, Basis.IDENTITY)
			var c := m.get_aabb()
			var grosso := maxf((r.size.x + 0.026) / c.size.x, (r.size.z + 0.026) / c.size.z)
			var longo := clampf(grosso, braco * 0.5 / c.size.y, braco * 0.8 / c.size.y)
			var tres := Vector3(grosso, longo, grosso)
			var alvo := Vector3(r.get_center().x, 0.004 + longo * c.size.y * 0.5, r.get_center().z)
			return Transform3D(base * Basis.from_scale(tres), p1 + base * (alvo - tres * c.get_center()))
		"bota":
			var pe: Vector3 = osso.call("LeftFoot")
			var pos_d: PackedVector3Array = d["pos"]
			var pe_pts := PackedVector3Array()
			for i in ArmaduraPele.regiao(d, ["LeftFoot", "LeftToeBase", "LeftToe_End", "LeftLeg"]):
				if pos_d[i].y < pe.y + 0.1:
					pe_pts.append(pos_d[i])
			# mede só a parte de baixo da bota (o pé, sem o cano): o cano fica atrás e deixava o sapato do corpo
			# aparecer no bico e no calcanhar
			var sola := PackedVector3Array()
			var solado := PackedVector3Array()
			for sf in m.get_surface_count():
				for v in (m.surface_get_arrays(sf)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
					var w := base * v
					if w.y <= q.position.y + q.size.y * BOTA_SOLA:
						sola.append(w)
					if w.y <= q.position.y + q.size.y * BOTA_SOLADO:
						solado.append(w)
			# cada kit desenha a bota virada para um lado (de 50° para dentro a 30° para fora): ela gira até o bico
			# apontar para onde aponta o pé do corpo, e é medida nessa direção
			var ang_pe := _rumo_do_pe(pe_pts)
			var giro_bota := Basis(Vector3.UP, ang_pe - _rumo_do_pe(solado))
			var reto := Basis(Vector3.UP, -ang_pe)
			var r := _caixa_de(pe_pts, reto)
			var c := _caixa_de(sola, reto * giro_bota)
			base = giro_bota * base
			esc = maxf(r.size.x * BOTA_FOLGA.x / c.size.x, r.size.z * BOTA_FOLGA.z / c.size.z)
			var alvo := Vector3(r.get_center().x, r.position.y - 0.004, r.get_center().z - BOTA_ATRAS)
			return Transform3D(base.scaled_local(Vector3.ONE * esc), reto.inverse() * (alvo - esc * Vector3(c.get_center().x, c.position.y, c.get_center().z)))
	return Transform3D(base.scaled_local(Vector3.ONE * esc), centro - base.scaled_local(Vector3.ONE * esc) * (base.inverse() * qc))


## Para onde aponta um pé ou uma bota visto de cima (radianos, giro em Y a partir de +Z): a direção em que ele é
## mais estreito de lado a lado.
static func _rumo_do_pe(pontos: PackedVector3Array) -> float:
	var melhor := 0.0
	var menor := INF
	for g in range(-70, 71):
		var a := deg_to_rad(g)
		var lado := Vector3(cos(a), 0.0, -sin(a))
		var de := INF
		var ate := -INF
		for p in pontos:
			var k := lado.dot(p)
			de = minf(de, k)
			ate = maxf(ate, k)
		if ate - de < menor:
			menor = ate - de
			melhor = a
	return melhor


## A caixa dos vértices de uma peça, já girada por `base`, que passam em `vale(ponto)`.
static func _caixa_dos(m: Mesh, base: Basis, vale: Callable) -> AABB:
	var pts := PackedVector3Array()
	for s in m.get_surface_count():
		for v in (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			var w := base * v
			if vale.call(w):
				pts.append(w)
	return _caixa_de(pts, Basis.IDENTITY)


static func _caixa_de(pontos: PackedVector3Array, giro: Basis) -> AABB:
	var c := AABB(giro * pontos[0], Vector3.ZERO)
	for p in pontos:
		c = c.expand(giro * p)
	return c


## Capa cosmética (Game.CAPAS) presa às costas. Devolve os nós feitos (para apagar na troca).
static func capa(modelo: Node3D, id: String) -> Array:
	var feitas := _fazer_capa(modelo, id)
	modelo.set_meta("capa_da_conta", feitas)
	_uma_capa_so(modelo)
	return feitas


## O traje que já vem com a capa esconde a que o jogador escolheu.
static func _uma_capa_so(modelo: Node3D) -> void:
	for n in modelo.get_meta("capa_da_conta", []):
		if is_instance_valid(n):
			n.visible = not Costas.COM_CAPA.has(String(modelo.get_meta("armadura", "")))


static func _fazer_capa(modelo: Node3D, id: String) -> Array:
	var feitas: Array = []
	if not Game.CAPAS.has(id):
		return feitas
	var c: Dictionary = Game.CAPAS[id]
	var costas := _grupo(modelo, "UpperChest", feitas)
	var cor: Color = c["cor"]
	var brilho := float(c["brilho"])
	# capa de tecido que se mexe ao vivo (capa_viva.gd)
	var viva: MeshInstance3D = load("res://scripts/capa_viva.gd").vestir(modelo, cor.lightened(0.1), brilho)
	if viva != null:
		feitas.append(viva)
		viva.gola(costas)
		if brilho > 0.0:
			faiscas(costas, Vector3(0, CAPA_FECHO.y - CAPA_TAM.y * 0.8, CAPA_FECHO.z - 0.12), cor.lightened(0.2), 0.25, 8)
		return feitas
	if ResourceLoader.exists(Tripo.RAIZ + "tripo/cos_capa.glb"):
		# modelo do Tripo, cinza-claro, tingido com a cor da capa
		var pe := Node3D.new()
		pe.position = CAPA_FECHO - Vector3(0, CAPA_TAM.y, 0)
		pe.rotation.x = 0.1
		costas.add_child(pe)
		var o := Tripo.objeto(pe, "cos_capa", CAPA_TAM, CAPA_GIRO)
		o.name = "Capa"
		var mi := Modelos.malha(o)
		var m := mi.material_override as StandardMaterial3D
		m.albedo_color = cor.lightened(0.1)
		if brilho > 0.0:
			m.emission_enabled = true
			m.emission = cor
			m.emission_energy_multiplier = brilho * 0.35
			m.set_meta("brilho_base", brilho * 0.35)
			faiscas(costas, Vector3(0, CAPA_FECHO.y - CAPA_TAM.y * 0.8, CAPA_FECHO.z - 0.12), cor.lightened(0.2), 0.25, 8)
		return feitas
	var pano := Util.mesh(costas, Util.box(Vector3(0.5, 0.86, 0.035)), cor, Vector3(0, -0.34, -0.2), brilho * 0.25)
	pano.rotation.x = 0.16
	pano.name = "Capa"
	# barra de baixo mais escura (ou brilhante) e o fecho no peito
	var barra := Util.mesh(costas, Util.box(Vector3(0.52, 0.07, 0.04)), cor.darkened(0.35) if brilho <= 0.0 else cor.lightened(0.3), Vector3(0, -0.76, -0.27), brilho)
	barra.rotation.x = 0.16
	Util.mesh(costas, Util.cyl(0.21, 0.24, 0.07, 10), cor.darkened(0.15), Vector3(0, 0.12, -0.02))
	if brilho > 0.0:
		faiscas(costas, Vector3(0, -0.6, -0.28), cor.lightened(0.2), 0.25, 8)
	return feitas


## Pintura cosmética (Game.PINTURAS) ou visual das armas (Visuais.ARMAS) em todas as peças da arma em `p`.
static func pintar(p: Node3D, id: String) -> void:
	if not (Game.PINTURAS.has(id) or Visuais.ARMAS.has(id)):
		return
	var c: Dictionary = Game.PINTURAS.get(id, {})
	var malhas := p.find_children("*", "MeshInstance3D", true, false)
	# a arma da mão esquerda (NA_ESQ) fica noutro osso e leva a mesma pintura
	if p.has_meta("modelo") and is_instance_valid(p.get_meta("modelo")):
		for esq in (p.get_meta("modelo") as Node3D).find_children("PunhoEsq", "Node3D", true, false):
			malhas.append_array(esq.find_children("*", "MeshInstance3D", true, false))
	if c.is_empty():
		Visuais.pintar_arma(malhas, id)
		return
	for n in malhas:
		var mi := n as MeshInstance3D
		if mi.name == "Forro":
			continue
		if mi.material_override is StandardMaterial3D:
			mi.material_override = _pintado(mi.material_override, c)
		elif mi.mesh != null:
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i)
				if m is BaseMaterial3D:
					mi.set_surface_override_material(i, _pintado(m, c))


static func _pintado(m: BaseMaterial3D, c: Dictionary) -> BaseMaterial3D:
	var cor: Color = c["cor"]
	var nova := m.duplicate() as BaseMaterial3D
	nova.albedo_color = m.albedo_color.lerp(cor, 0.65)
	if float(c["brilho"]) > 0.0:
		nova.emission_enabled = true
		nova.emission = cor * cor  # mais viva: o brilho se soma ao que a luz mostra, e a cor clara desbotava a arma
		nova.emission_texture = null
		var ja := m.emission_energy_multiplier if m.emission_enabled and m.emission_texture == null else 0.0  # peça que já brilhava
		nova.emission_energy_multiplier = maxf(ja, float(c["brilho"]) * 0.2)
	return nova


## Um nó novo dentro do anexo do osso, guardado em `feitas` para ser apagado na troca.
static func _grupo(modelo: Node3D, osso: String, feitas: Array) -> Node3D:
	var n := Node3D.new()
	anexo(modelo, osso).add_child(n)
	feitas.append(n)
	return n


## Peças dos vigias conforme o treino (1 a 3).
static func vigia(modelo: Node3D, nivel: int) -> Array:
	var feitas: Array = []
	var peito := _grupo(modelo, "Chest", feitas)
	var cabeca := _grupo(modelo, "Head", feitas)
	var costas := _grupo(modelo, "UpperChest", feitas)
	var omb_e := _grupo(modelo, "LeftArm", feitas)
	var omb_d := _grupo(modelo, "RightArm", feitas)
	var braco := _grupo(modelo, "LeftForeArm", feitas)
	# escudo redondo no antebraço esquerdo
	var escudo := Util.mesh(braco, Util.cyl(0.3, 0.3, 0.06, 14), Color(0.55, 0.3, 0.15) if nivel < 2 else Color(0.5, 0.52, 0.56), Vector3(0.0, 0.12, 0.0))
	escudo.rotation.z = PI / 2.0
	if nivel >= 3:
		_brilho(braco, Util.sphere(0.07), Color(1.0, 0.55, 0.15), Vector3(-0.04, 0.12, 0.0), 3.0)
	# gibão de couro sempre
	Util.mesh(peito, Util.box(Vector3(0.4, 0.34, 0.27)), Color(0.4, 0.3, 0.2) if nivel < 3 else Color(0.25, 0.22, 0.22), Vector3(0, 0.07, 0))
	if nivel >= 2:
		# elmo de ferro com crista e ombreiras
		var elmo := Util.mesh(cabeca, Util.sphere(0.33), Color(0.5, 0.52, 0.56), Vector3(0, 0.36, 0))
		elmo.scale = Vector3(1.0, 0.7, 1.0)
		Util.mesh(cabeca, Util.box(Vector3(0.05, 0.12, 0.45)), Color(0.75, 0.25, 0.18) if nivel >= 3 else Color(0.55, 0.45, 0.3), Vector3(0, 0.6, 0))
		for o in [omb_e, omb_d]:
			Util.mesh(o, Util.sphere(0.13), Color(0.5, 0.52, 0.56), Vector3(0, 0.04, 0)).scale = Vector3(1.0, 0.75, 1.0)
	if nivel >= 3:
		var capa := Util.mesh(costas, Util.box(Vector3(0.44, 0.8, 0.04)), Color(0.6, 0.15, 0.12), Vector3(0, -0.3, -0.17))
		capa.rotation.x = 0.12
	return feitas
