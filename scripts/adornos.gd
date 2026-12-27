## Barbas, bigodes e adornos do personagem criado: barba, bigode, cicatrizes, pintura de rosto, e peças de cabeça, olhos, orelhas e
## pescoço. As escolhas ficam junto das outras do personagem (visual_jogador.gd: conta, código do coop).
##
## As peças são feitas por código (tools/gerar_adornos.py), medidas na pele de cada corpo, e guardadas já com os ossos
## dele em assets/modelos/tripo/adornos/<corpo>__<peça>.res (tests/assar_adornos.tscn). Cada vértice guarda o ponto de
## apoio dele na pele (CUSTOM0): os ossos vêm de lá e, com cabelo, a peça de cabeça sai o tanto que o cabelo tem de
## volume naquele ponto (<corpo>__volume_<cabelo>.res), então a mesma tiara serve em todos os cortes.
## As marcas são pinturas (<marca>.res, de tools/pintar_rosto.py) numa segunda pele do rosto (<corpo>__rosto.res).
## Cada peça tem duas malhas: a cheia, para o lobby, as prévias e o modo foto, e a leve (<corpo>__<peça>_leve.res, um
## décimo dos triângulos), para a partida, onde a câmera nunca chega a menos de 11 m e a diferença não passa de um pixel.
##
## Peça nova: a função em tools/adornos_pecas.py (ou adornos_pelos.py), uma linha na tabela dela aqui, assar de novo, a
## miniatura (tests/miniaturas_adornos.tscn) e o nome no en.po.
extends RefCounted

const ArmaduraPele = preload("res://scripts/armadura_pele.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")

const PASTA := "res://assets/modelos/tripo/adornos/"
## Miniaturas da aba Personagem (tests/miniaturas_adornos.tscn): <sexo>_<peça>.res, e <sexo>_<campo>.res sem peça.
const MINIATURAS := PASTA + "mini/"

const BIGODES := {
	"": {"nome": "Sem bigode"},
	"bigode_01": {"nome": "Fino"},
	"bigode_02": {"nome": "Cheio"},
	"bigode_03": {"nome": "Guidão"},
	"bigode_04": {"nome": "Morsa"},
	"bigode_05": {"nome": "Ferradura"},
	"bigode_06": {"nome": "Pontas longas"},
	"bigode_07": {"nome": "Imperial"},
	"bigode_08": {"nome": "Trançado"},
}
const MARCAS := {
	"": {"nome": "Nenhuma"},
	"marca_01": {"nome": "Sardas"},
	"marca_02": {"nome": "Corte no olho"},
	"marca_03": {"nome": "Corte no rosto"},
	"marca_04": {"nome": "Garras"},
	"marca_05": {"nome": "Corte no nariz"},
	"marca_06": {"nome": "Queimadura"},
}
const PINTURAS := {
	"": {"nome": "Sem pintura"},
	"rosto_01": {"nome": "Faixa nos olhos"},
	"rosto_02": {"nome": "Três riscos"},
	"rosto_03": {"nome": "Marca do Sino"},
	"rosto_04": {"nome": "Meia face"},
	"rosto_05": {"nome": "Lágrimas"},
	"rosto_06": {"nome": "Queixo riscado"},
	"rosto_07": {"nome": "Mão no rosto"},
	"rosto_08": {"nome": "Espirais"},
}
const CABECA := {
	"": {"nome": "Nada"},
	"cabeca_01": {"nome": "Tiara do Sino"},
	"cabeca_02": {"nome": "Diadema de âmbar"},
	"cabeca_03": {"nome": "Faixa de pano"},
	"cabeca_04": {"nome": "Coroa de galhos"},
	"cabeca_05": {"nome": "Faixa com penas"},
	"cabeca_06": {"nome": "Tiara de chifres"},
	"cabeca_07": {"nome": "Óculos de forja"},
}
const OLHOS := {
	"": {"nome": "Nada"},
	"olhos_01": {"nome": "Tapa-olho esquerdo"},
	"olhos_02": {"nome": "Tapa-olho direito"},
	"olhos_03": {"nome": "Tapa-olho de metal"},
	"olhos_04": {"nome": "Óculos redondos"},
	"olhos_05": {"nome": "Monóculo"},
}
const ORELHAS := {
	"": {"nome": "Nada"},
	"orelhas_01": {"nome": "Argolas"},
	"orelhas_02": {"nome": "Sininhos"},
	"orelhas_03": {"nome": "Gotas de âmbar"},
	"orelhas_04": {"nome": "Penas"},
	"orelhas_05": {"nome": "Presas"},
	"orelhas_06": {"nome": "Anéis na orelha"},
}
const PESCOCO := {
	"": {"nome": "Nada"},
	"pescoco_01": {"nome": "Cordão do Sino"},
	"pescoco_02": {"nome": "Colar de contas"},
	"pescoco_03": {"nome": "Colar de presas"},
	"pescoco_04": {"nome": "Torque"},
}
## Cor da pintura do rosto e dos panos.
const TINTAS := {
	"carvao": {"nome": "Carvão", "cor": Color(0.13, 0.12, 0.13)},
	"osso": {"nome": "Branco-osso", "cor": Color(0.93, 0.9, 0.82)},
	"ocre": {"nome": "Vermelho-ocre", "cor": Color(0.66, 0.17, 0.11)},
	"brasa": {"nome": "Brasa", "cor": Color(0.93, 0.45, 0.13)},
	"musgo": {"nome": "Verde-musgo", "cor": Color(0.32, 0.45, 0.2)},
	"nevoa": {"nome": "Azul-névoa", "cor": Color(0.24, 0.45, 0.66)},
	"ametista": {"nome": "Ametista", "cor": Color(0.45, 0.25, 0.58)},
}
const METAIS := {
	"ouro": {"nome": "Ouro", "cor": Color(1.0, 0.74, 0.3)},
	"prata": {"nome": "Prata", "cor": Color(0.88, 0.9, 0.95)},
	"bronze": {"nome": "Bronze", "cor": Color(0.8, 0.5, 0.28)},
	"ferro": {"nome": "Ferro escuro", "cor": Color(0.42, 0.42, 0.46)},
}
## Com o elmo escondido, as armaduras deixam à mostra o cabelo, a peça de cabeça e os brincos (Equipamento._kit_na_pele).
const ELMO := {
	"": {"nome": "Mostrar"},
	"escondido": {"nome": "Esconder"},
}
## Campo do personagem -> tabela, na ordem do código do coop. O primeiro de cada tabela é o padrão.
const CAMPOS := {
	"bigode": BIGODES, "marca": MARCAS, "rosto": PINTURAS, "cabeca": CABECA, "olhos": OLHOS, "orelhas": ORELHAS,
	"pescoco": PESCOCO, "tinta": TINTAS, "metal": METAIS, "elmo": ELMO,
}
## Só estes viram malha (tinta e metal são cores). As barbas estão em visual_jogador.gd (BARBAS).
const PECAS := ["barba", "bigode", "cabeca", "olhos", "orelhas", "pescoco"]
## Peças que dão a volta na cabeça e por isso passam por cima do cabelo.
const SOBRE_O_CABELO := ["cabeca", "olhos"]
## Somem debaixo do elmo e o colar some debaixo de qualquer peitoral (Equipamento.armadura).
const SOB_O_ELMO := ["cabeca", "orelhas"]
const SOB_O_PEITORAL := ["pescoco"]
## As outras são pequenas demais para a sombra delas aparecer na partida.
const COM_SOMBRA := ["barba", "cabeca"]
## Ossos que podem levar cada peça.
const PELE_CABECA := ["Head", "HeadTop_End", "Neck"]
const PELE_PESCOCO := ["Neck", "Spine2", "Spine1", "LeftShoulder", "RightShoulder", "LeftArm", "RightArm"]
## Mapa do volume do cabelo: volta inteira (colunas) por alturas (linhas), visto do meio da cabeça.
const MAPA_W := 72
const MAPA_H := 36
const MEIO := {"jog_base_masculino": Vector3(0, 1.775, -0.01), "jog_base_feminino": Vector3(0, 1.775, -0.027)}
## Quanto a pintura e as cicatrizes ficam para fora da pele (m).
const FORA_MARCA := 0.0010
const FORA_PINTURA := 0.0016

static var _vestidas := {}
static var _materiais := {}


## Preenche `r` com os adornos de `d` que existem (o resto fica no padrão).
static func normalizar(d: Dictionary, r: Dictionary) -> void:
	for campo in CAMPOS:
		var id := String(d.get(campo, ""))
		r[campo] = id if CAMPOS[campo].has(id) else String(CAMPOS[campo].keys()[0])


## Os adornos no código do personagem (";bigode;marca;..."). Os padrões vão vazios.
static func codigo(d: Dictionary) -> String:
	var c := ""
	for campo in CAMPOS:
		var id := String(d.get(campo, ""))
		c += ";" + ("" if id == String(CAMPOS[campo].keys()[0]) else id)
	return c


## Só os campos que vieram no código (nos de antes dos bigodes não havia nenhum).
static func de_codigo(p: PackedStringArray, desde: int, d: Dictionary) -> void:
	var i := desde
	for campo in CAMPOS:
		if i < p.size():
			d[campo] = p[i]
		i += 1


## As matérias da peça ("pelo", "metal", "pano"...): dizem quais cores valem para ela.
static func materias(sexo_arquivo: String, id: String) -> Array:
	var malha := _malha(sexo_arquivo, id, true)
	return range(malha.get_surface_count()).map(func(s): return malha.surface_get_name(s)) if malha != null else []


static func miniatura(sexo: String, campo: String, id: String) -> Texture2D:
	var arq := MINIATURAS + "%s_%s.res" % [sexo, campo if id == "" else id]
	return load(arq) if ResourceLoader.exists(arq) else null


## Põe os adornos no personagem já montado, no lugar dos que ele tiver. `corpo_mi`: a malha do corpo; `cor_pelo` e
## `cor_pele`: cores de verdade; `leve`: as malhas da partida.
static func vestir(n: Node3D, skel: Skeleton3D, corpo_mi: MeshInstance3D, para_corpo: Transform3D, d: Dictionary, cor_pelo: Color, cor_pele: Color, leve := false) -> void:
	var corpo := String(n.get_meta("corpo", ""))
	for velho in skel.find_children("Adorno_*", "MeshInstance3D", false, false):
		velho.free()
	for campo in ["marca", "rosto"]:
		var id := String(d.get(campo, ""))
		if id != "" and ResourceLoader.exists(PASTA + id + ".res") and ResourceLoader.exists(PASTA + corpo + "__rosto.res"):
			var mi := _por(skel, corpo_mi, campo, load(PASTA + corpo + "__rosto.res"))
			mi.material_override = _tinta(id, campo, cor_pele if campo == "marca" else Color(TINTAS[d["tinta"]]["cor"]))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for campo in PECAS:
		var id := String(d.get(campo, ""))
		var justa := _malha(corpo, id, leve)
		if justa == null:
			continue
		var malha := justa
		if campo in SOBRE_O_CABELO and String(d.get("cabelo", "")) != "":
			malha = _sobre_o_cabelo(justa, corpo, String(d["cabelo"]), para_corpo)
		var mi := _por(skel, corpo_mi, campo, malha)
		mi.set_meta("malhas", [malha, justa])
		if leve and campo not in COM_SOMBRA:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in malha.get_surface_count():
			mi.set_surface_override_material(s, _material(malha.surface_get_name(s), cor_pelo, String(d["metal"]), String(d["tinta"])))
	var tampa: Array = n.get_meta("tampa_adornos", [false, false])
	com_armadura(n, tampa[0], tampa[1])


static func _malha(corpo: String, id: String, leve: bool) -> ArrayMesh:
	var arq := PASTA + "%s__%s%s.res" % [corpo, id, "_leve" if leve else ""]
	return load(arq) if id != "" and ResourceLoader.exists(arq) else null


static func _por(skel: Skeleton3D, corpo_mi: MeshInstance3D, campo: String, malha: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Adorno_" + campo
	mi.mesh = malha
	skel.add_child(mi)
	mi.transform = corpo_mi.transform
	mi.skin = corpo_mi.skin
	mi.skeleton = mi.get_path_to(skel)
	mi.layers = corpo_mi.layers
	mi.add_to_group("sem_realce")
	return mi


static func esconde_elmo(modelo: Node) -> bool:
	return bool(modelo.get_meta("esconde_elmo", false))


## Com armadura: o elmo esconde o que vai na cabeça e o peitoral, o colar. O elmo também esconde o cabelo: a peça dos
## olhos volta a ser a justa na pele, senão a tira sairia para fora dele.
static func com_armadura(modelo: Node, elmo: bool, peitoral: bool) -> void:
	modelo.set_meta("tampa_adornos", [elmo, peitoral])  # para os que forem trocados depois (vestir)
	for mi in modelo.find_children("Adorno_*", "MeshInstance3D", true, false):
		var campo := String(mi.name).trim_prefix("Adorno_")
		(mi as MeshInstance3D).visible = not (elmo and campo in SOB_O_ELMO) and not (peitoral and campo in SOB_O_PEITORAL)
		if mi.has_meta("malhas"):
			(mi as MeshInstance3D).mesh = mi.get_meta("malhas")[1 if elmo else 0]


# ---------------------------------------------------------------- materiais

static func _material(materia: String, cor_pelo: Color, metal: String, tinta: String) -> StandardMaterial3D:
	var cor := Color.WHITE
	match materia:
		"pelo":
			cor = cor_pelo
		"metal":
			cor = METAIS[metal]["cor"]
		"pano":
			cor = TINTAS[tinta]["cor"]
	var chave := "%s|%s" % [materia, cor]
	if _materiais.has(chave):
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	ArteFosca.foscar(m, true)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_color = Color(cor, 1.0)
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.75
	match materia:
		"pelo":
			m.albedo_texture = load(PASTA + "fios.res")
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"metal":
			m.albedo_texture = load(PASTA + "grao.res")
			m.metallic = 0.35
			m.metallic_specular = 0.7
			m.roughness = 0.42
		"gema":
			m.roughness = 0.12
			m.metallic_specular = 0.8
			m.emission_enabled = true
			m.emission = Color(0.9, 0.42, 0.08)
			m.emission_energy_multiplier = 0.35
		"vidro":
			m.roughness = 0.08
			m.metallic_specular = 0.9
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_:
			m.albedo_texture = load(PASTA + "grao.res")
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materiais[chave] = m
	return m


static func _tinta(id: String, campo: String, cor: Color) -> StandardMaterial3D:
	var chave := "%s|%s" % [id, cor]
	if _materiais.has(chave):
		return _materiais[chave]
	var m := StandardMaterial3D.new()
	ArteFosca.foscar(m, true)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = load(PASTA + id + ".res")
	m.albedo_color = Color(cor, 1.0)
	m.grow = true
	m.grow_amount = FORA_MARCA if campo == "marca" else FORA_PINTURA
	# a pintura por cima da cicatriz, e as duas antes de tudo o que é transparente: não escrevem profundidade, e depois
	# da fumaça, da névoa ou das lentes sairiam por cima delas
	m.render_priority = -2 if campo == "marca" else -1
	_materiais[chave] = m
	return m


# ---------------------------------------------------------------- por cima do cabelo

## Direção (a partir do meio da cabeça) -> coluna e linha do mapa.
static func _no_mapa(v: Vector3) -> Vector2:
	var u := fposmod(atan2(v.x, v.z) / TAU, 1.0) * MAPA_W
	return Vector2(u, clampf(acos(clampf(v.normalized().y, -1.0, 1.0)) / PI, 0.0, 1.0) * (MAPA_H - 1))


static func _ler_mapa(img: Image, v: Vector3) -> float:
	var q := _no_mapa(v)
	var x := int(q.x) % MAPA_W
	var y := mini(int(q.y), MAPA_H - 2)
	var f := q - Vector2(floorf(q.x), y)
	var x2 := (x + 1) % MAPA_W
	return lerpf(lerpf(img.get_pixel(x, y).r, img.get_pixel(x2, y).r, f.x), lerpf(img.get_pixel(x, y + 1).r, img.get_pixel(x2, y + 1).r, f.x), f.y)


## O maior volume em volta do ponto (uns 5 graus para cada lado): a peça rígida não pode ficar atrás de uma mecha.
static func _maior_do_mapa(img: Image, v: Vector3) -> float:
	var q := _no_mapa(v)
	var r := 0.0
	for dx in [-1.0, 0.0, 1.0]:
		for dy in [-1.0, 0.0, 1.0]:
			var x := posmod(int(q.x + dx), MAPA_W)
			var y := clampi(int(q.y + dy + 0.5), 0, MAPA_H - 1)
			r = maxf(r, img.get_pixel(x, y).r)
	return r


## A peça com cada vértice afastado o volume que o cabelo tem no ponto em que ele se apoia. As partes rígidas (pedra,
## chifre, lente: o quarto número do apoio é 1) saem inteiras, com o maior volume em volta.
static func _sobre_o_cabelo(malha: ArrayMesh, corpo: String, cabelo: String, para_corpo: Transform3D) -> ArrayMesh:
	var chave := "%s|%s" % [malha.resource_path, cabelo]
	if _vestidas.has(chave):
		return _vestidas[chave]
	var arq := PASTA + "%s__volume_%s.res" % [corpo, cabelo]
	if not ResourceLoader.exists(arq) or not MEIO.has(corpo):
		return malha
	var mapa: Image = load(arq)
	var meio: Vector3 = MEIO[corpo]
	var volta := para_corpo.basis.inverse()
	var nova := ArrayMesh.new()
	for s in malha.get_surface_count():
		var arr := malha.surface_get_arrays(s)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ap: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
		var antes := Vector4(INF, INF, INF, INF)
		var move := Vector3.ZERO
		for i in vs.size():
			var p := Vector4(ap[i * 4], ap[i * 4 + 1], ap[i * 4 + 2], ap[i * 4 + 3])
			if p != antes:
				antes = p
				var a := Vector3(p.x, p.y, p.z) - meio
				move = volta * (a.normalized() * (_maior_do_mapa(mapa, a) if p.w > 0.5 else _ler_mapa(mapa, a)))
			vs[i] += move
		arr[Mesh.ARRAY_VERTEX] = vs
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], _niveis(malha, s), FORMATO)
		nova.surface_set_name(s, malha.surface_get_name(s))
	if _vestidas.size() > 24:
		_vestidas.erase(_vestidas.keys()[0])
	_vestidas[chave] = nova
	return nova


## Os níveis de detalhe gravados na malha, do jeito que add_surface_from_arrays os recebe.
static func _niveis(malha: ArrayMesh, s: int) -> Dictionary:
	var r := {}
	var sup := RenderingServer.mesh_get_surface(malha.get_rid(), s)
	for nivel in sup.get("lods", []):
		var dados: PackedByteArray = nivel["index_data"]
		var ix := PackedInt32Array()
		if int(sup["vertex_count"]) > 65535:
			ix = dados.to_int32_array()
		else:
			ix.resize(dados.size() / 2)
			for i in ix.size():
				ix[i] = dados.decode_u16(i * 2)
		r[float(nivel["edge_length"])] = ix
	return r


const FORMATO := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
