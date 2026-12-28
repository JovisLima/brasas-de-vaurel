## Acampamento-forte da Terra do Sino (Ruína do Sino Velho), montado com o kit acf_* (o modelo
## "acamps" enviado pelo usuário, separado em peças por tools/separar_forte.py).
##
## Por fora: portal de pedra e madeira com passarela, braseiros e estandartes; muralha de pedra
## antiga intercalada com paliçada; torres de vigia com lanterna; uma brecha nos fundos com um
## arco caído. Por dentro: fogueira com tripé, bancos de pedra, faíscas e luz quente; tendas;
## forja (bigorna, bancada, rack de armas); abrigo com caixas e barris; toras e monólitos.
## Chão de terra batida e caminho pisoteado do portão até a fogueira (decalques).
## Todas as peças usam o shader fosco res://shaders/camp_fort_painterly.gdshader (as do kit postas fora daqui, na vila e
## na beira da estrada, saem por Tripo.objeto com o mesmo atlas: ver `pintar`).
##
## Onde regular (com a partida rodando, aba Remoto da árvore de cena, nó do acampamento "ForteSino"):
##  - Luzes: os nós "LuzFogueira", "LuzBraseiro*" e "LuzLanterna*" (OmniLight3D): Energy e Range.
##    Os valores de partida estão em LUZ_FOGUEIRA, LUZ_BRASEIRO e LUZ_LANTERNA abaixo.
##  - Colisão: o StaticBody3D "ColisaoForte" tem um CollisionShape3D por trecho de muralha
##    ("Muralha_N"), um por torre do portal ("Portal_E"/"Portal_D"), por torre de vigia e pela
##    fogueira. Os tamanhos de partida estão em COL_* abaixo; a camada é a 64 (cenário: segura
##    jogadores e monstros, os colossos passam por cima).
extends RefCounted

const Tripo = preload("res://scripts/tripo.gd")
const Solido = preload("res://scripts/acampamento_solido.gd")
const ChaoScript = preload("res://scripts/chao.gd")
const SHADER := "res://shaders/camp_fort_painterly.gdshader"
const ATLAS_COR := "res://assets/texturas/acampamento_forte/acf_cor.jpg"
const ATLAS_NORMAL := "res://assets/texturas/acampamento_forte/acf_normal.jpg"

## [cor, energia, alcance]
const LUZ_FOGUEIRA := [Color(1.0, 0.56, 0.24), 2.4, 11.0]
const LUZ_BRASEIRO := [Color(1.0, 0.5, 0.2), 1.5, 7.0]
const LUZ_LANTERNA := [Color(1.0, 0.7, 0.38), 0.8, 5.0]
## Caixas de colisão (largura ao longo do muro, altura, espessura).
const COL_MURALHA := Vector3(6.2, 2.4, 0.9)
const COL_PORTAL_TORRE := Vector3(2.4, 4.2, 2.6)
const COL_TORRE := Vector3(2.4, 5.0, 2.4)
## Largura do vão do portão (m): o portal do kit tem 10 m, com a passagem no meio.
const PORTAL_LARGURA := 10.0
## Passagem entre as duas torres de pedra do portal (m) e onde fica o meio dela (ao longo do muro).
const PORTAL_VAO := 1.7
const PORTAL_MEIO := 0.2
## Altura da passarela do portal (m), onde ficam os dois fogos de cima.
const ALTURA_PASSARELA := 3.35
## As peças afundam um pouco no chão (o relevo não é plano).
const AFUNDA := 0.25
## Quanto as caixas de colisão descem abaixo do pé da peça (m).
const ENTERRA := 1.5
## Até onde as peças aparecem (m): grandes e miúdas.
const LONGE_GRANDE := 240.0
const LONGE_MIUDO := 90.0

static var _mat: ShaderMaterial = null
static var _cor: Texture2D = null
static var _normal: Texture2D = null
static var _tex_terra: Texture2D = null
static var _tex_trilha: Texture2D = null


## Lê o atlas uma vez só e com mipmaps: sem eles a casca e a lona saíam granuladas e chiavam com a câmera andando.
static func _ler_atlas() -> void:
	if _cor == null:
		_cor = ChaoScript.com_mipmaps(ATLAS_COR)
		_normal = ChaoScript.com_mipmaps(ATLAS_NORMAL)


## Material único de todas as peças do forte.
static func material() -> ShaderMaterial:
	if _mat == null:
		_ler_atlas()
		_mat = ShaderMaterial.new()
		_mat.shader = load(SHADER)
		_mat.set_shader_parameter("atlas_cor", _cor)
		_mat.set_shader_parameter("atlas_normal", _normal)
	return _mat


## Pinta com o atlas o material comum de uma peça acf_* posta fora do forte (Tripo.objeto): o arquivo dela traz só uma
## cor lisa de 4x4. O shader do forte não serve ali: suja e escurece o primeiro metro, e um banco de 40 cm sai preto.
static func pintar(m: StandardMaterial3D) -> void:
	_ler_atlas()
	m.albedo_texture = _cor
	m.normal_enabled = true
	m.normal_texture = _normal
	m.normal_scale = 0.8


## Ângulo (rotation.y) que vira a frente de dentro (+Z) da peça para o centro, e o eixo X ao longo do muro.
static func _giro_para_dentro(a: float) -> float:
	return atan2(-cos(a), -sin(a))


## Monta o forte em `raiz` (já na árvore e no chão). `raio` é o raio final da muralha.
static func montar(main, raiz: Node3D, raio: float, n_tam: int, rng: RandomNumberGenerator, id: String) -> void:
	raiz.name = "ForteSino"
	var corpo := StaticBody3D.new()
	corpo.name = "ColisaoForte"
	corpo.collision_layer = 64
	corpo.collision_mask = 0
	raiz.add_child(corpo)

	_chao(raiz, raio)

	# --- portal fortificado (na direção +X, como o portão antigo) ---
	var a_portal := 0.0
	var g := _giro_para_dentro(a_portal)
	# o muro passa pelas torres do portal, um pouco para fora do meio da peça (a escada fica para dentro)
	var p_portal := Vector3(raio - 0.9, 0, 0)
	_peca(main, raiz, "acf_portal", p_portal, g, true)
	for lado in [-1.0, 1.0]:
		# torres de pedra do portal (a passagem fica no meio, PORTAL_VAO) e as alas de paliçada
		var p_torre := Vector3(raio, 0, PORTAL_MEIO + lado * (PORTAL_VAO * 0.5 + COL_PORTAL_TORRE.x * 0.5))
		_caixa(main, corpo, "Portal_%s" % ("E" if lado < 0.0 else "D"), p_torre, COL_PORTAL_TORRE, g)
		_caixa(main, corpo, "PortalAla_%s" % ("E" if lado < 0.0 else "D"), Vector3(raio, 0, lado * 4.2), Vector3(1.6, 2.4, 0.7), g)
		# braseiros no pé do portal, por dentro, e fogo nos dois braseiros da passarela
		var p_bras := Vector3(raio - 2.6, 0, lado * 2.3)
		var b := _peca(main, raiz, "acf_braseiro", p_bras, g)
		_fogo(raiz, b, Vector3(0, 0.62, 0), 0.75, LUZ_BRASEIRO, "LuzBraseiro%s" % ("E" if lado < 0.0 else "D"))
		# fogo em cima das duas torres de pedra (na passarela)
		var topo := Vector3(raio - 0.9, 0, PORTAL_MEIO + lado * (PORTAL_VAO * 0.5 + COL_PORTAL_TORRE.x * 0.5))
		var t := Node3D.new()
		raiz.add_child(t)
		t.position = topo
		t.position.y = _y(main, raiz, topo) - AFUNDA + ALTURA_PASSARELA
		Fx.fogo(t, Vector3.ZERO, 0.8, false)
		# estandartes do lado de fora, nas torres do portal
		var est := Tripo.peca(raiz, "acp_estandarte", 3.4, Vector3(raio + 1.6, 0, lado * 4.6), g + PI, 1500)
		est.position.y = _y(main, raiz, est.position) - AFUNDA

	# --- muralha: pedra antiga e paliçada, em trechos de ~6,4 m em volta, com uma brecha nos fundos ---
	var meio_portal := asin(clampf((PORTAL_LARGURA * 0.5 - 0.3) / raio, 0.0, 1.0))
	var brecha := PI  # fundos: arco caído no lugar de um trecho
	var meio_brecha := asin(clampf(2.6 / raio, 0.0, 1.0))
	var arcos := [[meio_portal, brecha - meio_brecha], [brecha + meio_brecha, TAU - meio_portal]]
	var k := 0
	for arco in arcos:
		var de: float = arco[0]
		var ate: float = arco[1]
		var comp := (ate - de) * raio
		var n := maxi(1, int(ceil(comp / 6.0)))
		var passo := (ate - de) / n
		for i in n:
			var a := de + passo * (i + 0.5)
			var pos := Vector3(cos(a), 0, sin(a)) * raio
			var giro := _giro_para_dentro(a) + (PI if (k % 2) == 1 else 0.0)
			var m := _peca(main, raiz, "acf_muralha", pos, giro, true)
			# trechos um pouco diferentes: comprimento ajustado ao arco, altura variando
			var corda := 2.0 * raio * sin(passo * 0.5) + 1.1
			m.scale = Vector3(corda / 6.43, rng.randf_range(1.12, 1.28), 1.15)
			_caixa(main, corpo, "Muralha_%d" % k, pos, Vector3(corda, COL_MURALHA.y, COL_MURALHA.z), _giro_para_dentro(a))
			k += 1
	# brecha dos fundos: arco de pedra caído atravessado e lajes soltas
	var pb := Vector3(cos(brecha), 0, sin(brecha)) * (raio + 0.4)
	_peca(main, raiz, "acf_arco", pb, _giro_para_dentro(brecha), true)
	_caixa(main, corpo, "Arco_E", pb + Vector3(0, 0, -2.3), Vector3(1.0, 3.0, 1.4), 0.0)
	_caixa(main, corpo, "Arco_D", pb + Vector3(0, 0, 2.3), Vector3(1.0, 3.0, 1.4), 0.0)
	_peca(main, raiz, "acf_laje", pb + Vector3(-2.6, 0, 1.6), rng.randf() * TAU)

	# --- torres de vigia por dentro, dos dois lados do portal (e nos fundos no grande) ---
	var torres := [0.95, -0.95]
	if n_tam >= 3:
		torres += [PI - 0.75, PI + 0.75]
	var ti := 0
	for a in torres:
		var pos := Vector3(cos(a), 0, sin(a)) * (raio - 2.4)
		var t := _peca(main, raiz, "acf_torre", pos, _giro_para_dentro(a) + PI, true)
		_caixa(main, corpo, "Torre_%d" % ti, pos, COL_TORRE, _giro_para_dentro(a))
		# lanterna pendurada no beiral, do lado de dentro
		var lp := pos + Vector3(-cos(a), 0, -sin(a)) * 1.9
		var ln := Node3D.new()
		raiz.add_child(ln)
		ln.position = Vector3(lp.x, t.position.y + 3.7, lp.z)
		_lanterna(ln, "LuzLanterna%d" % ti)
		ti += 1

	# --- fogueira de pedra com tripé, bancos de pedra, brasa e faíscas ---
	var f := _peca(main, raiz, "acf_fogueira", Vector3.ZERO, rng.randf() * TAU, true, 0.03)
	_fogo(raiz, f, Vector3(0, 0.25, 0), 1.25, LUZ_FOGUEIRA, "LuzFogueira")
	_faiscas(f, Vector3(0, 0.6, 0))
	var c := CylinderShape3D.new()
	c.radius = 0.95
	c.height = 0.8
	var cc := CollisionShape3D.new()
	cc.name = "Fogueira"
	cc.shape = c
	corpo.add_child(cc)
	cc.position = Vector3(0, f.position.y + 0.4, 0)
	var bancos := ["acf_banco_pedra", "acf_laje_b", "acf_banco_pedra_b", "acf_laje"]
	for i in bancos.size():
		var a := TAU * i / bancos.size() + 0.4
		var bp := Vector3(cos(a), 0, sin(a)) * 2.5
		_peca(main, raiz, bancos[i], bp, _giro_para_dentro(a) + PI / 2.0)

	# --- tendas de lona e couro remendado (mais quanto maior o forte) ---
	var n_tendas := n_tam + 1
	for i in n_tendas:
		var a := 2.35 + 1.6 * (i + 0.5) / n_tendas
		var tp := Vector3(cos(a), 0, sin(a)) * (raio - 4.3)
		_peca(main, raiz, "acf_tenda", tp, _giro_para_dentro(a), true).scale = Vector3.ONE * (0.85 if i % 2 == 1 else 0.95)
		# área de descanso na frente da tenda: esteira de couro e saco de dormir enrolado
		var dp := tp + Vector3(-cos(a), 0, -sin(a)) * 2.7 + Vector3(-sin(a), 0, cos(a)) * (1.3 if i % 2 == 0 else -1.3)
		_descanso(main, raiz, dp, _giro_para_dentro(a) + rng.randf_range(-0.4, 0.4), rng)

	# --- área da forja: abrigo coberto com fole, bigorna, bancada, rack de armas e banco ---
	var af := 1.65
	var pf := Vector3(cos(af), 0, sin(af)) * (raio - 3.6)
	var gf := _giro_para_dentro(af)
	_peca(main, raiz, "acf_forja", pf, gf, true)
	var frente := Vector3(-cos(af), 0, -sin(af))
	var lado_f := Vector3(-sin(af), 0, cos(af))
	_peca(main, raiz, "acf_bigorna", pf + frente * 2.3 - lado_f * 0.8, gf)
	_peca(main, raiz, "acf_bancada", pf + frente * 2.2 + lado_f * 1.5, gf)
	_peca(main, raiz, "acf_rack_armas", pf + lado_f * 3.2 + frente * 0.6, gf - PI / 2.0)
	_peca(main, raiz, "acf_banco", pf + frente * 3.6 + lado_f * 0.4, gf + 0.2)
	# brasa da forja
	var forja_fogo := Node3D.new()
	raiz.add_child(forja_fogo)
	forja_fogo.position = pf + lado_f * -1.3 + frente * 0.2
	forja_fogo.position.y = _y(main, raiz, forja_fogo.position) + 0.85
	Fx.fogo(forja_fogo, Vector3.ZERO, 0.45, false)

	# --- abrigo de suprimentos do outro lado: caixas, barris, fardos e cavalete ---
	var aa := -1.65
	var pa := Vector3(cos(aa), 0, sin(aa)) * (raio - 3.4)
	var ga := _giro_para_dentro(aa)
	_peca(main, raiz, "acf_abrigo", pa, ga, true)
	var frente_a := Vector3(-cos(aa), 0, -sin(aa))
	var lado_a := Vector3(-sin(aa), 0, cos(aa))
	_peca(main, raiz, "acf_suprimentos", pa + frente_a * 2.6 + lado_a * 1.6, ga + 0.4)
	_peca(main, raiz, "acf_cavalete", pa + frente_a * 2.4 - lado_a * 2.0, ga)
	if n_tam >= 2:
		_peca(main, raiz, "acf_suprimentos", Vector3(cos(0.5), 0, sin(0.5)) * (raio - 2.4), _giro_para_dentro(0.5))
	_peca(main, raiz, "acf_toras", Vector3(cos(-2.3), 0, sin(-2.3)) * (raio - 2.0), _giro_para_dentro(-2.3) + PI / 2.0)

	# --- o totem da terra guarda a entrada, por dentro ---
	var tot := Tripo.peca(raiz, "acp_totem_" + id, 2.2, Vector3(raio - 3.4, 0, -3.6), g, 0)
	tot.position.y = _y(main, raiz, tot.position) - AFUNDA

	# --- ruínas: monólitos erodidos e arcos caídos por dentro e por fora da muralha ---
	var mono := [[2.15, raio - 1.6, false], [PI * 1.35, raio + 4.0, true], [PI * 0.8, raio + 5.5, true]]
	for mm in mono:
		var a: float = mm[0]
		var p := Vector3(cos(a), 0, sin(a)) * float(mm[1])
		_peca(main, raiz, "acf_monolito", p, rng.randf() * TAU, false).scale = Vector3.ONE * rng.randf_range(0.8, 1.1)
	for a in [PI * 0.62, PI * 1.55]:
		var p := Vector3(cos(a), 0, sin(a)) * (raio + 6.0)
		_peca(main, raiz, "acf_arco", p, _giro_para_dentro(a) + rng.randf_range(-0.4, 0.4), true)
	for i in 4:
		var a := rng.randf() * TAU
		if absf(angle_difference(a, 0.0)) < 0.5:
			a += 1.0
		var p := Vector3(cos(a), 0, sin(a)) * (raio + rng.randf_range(2.5, 5.0))
		_peca(main, raiz, "acf_laje" if i % 2 == 0 else "acf_laje_b", p, rng.randf() * TAU)


## Põe a peça `nome` (em metros, base em y = 0) em `pos` (local da raiz), no chão, com o shader fosco.
## As grandes afundam AFUNDA; as miúdas (bancos, lajes, caixas) só um pouco, ou somem no chão.
static func _peca(main, raiz: Node3D, nome: String, pos: Vector3, giro: float, grande: bool = false, afunda: float = -1.0) -> Node3D:
	var h := Node3D.new()
	h.name = nome
	raiz.add_child(h)
	if afunda < 0.0:
		afunda = AFUNDA if grande else 0.05
	h.position = Vector3(pos.x, _y(main, raiz, pos) - afunda, pos.z)
	h.rotation.y = giro
	var n: Node3D = load(Tripo.RAIZ + "tripo/" + nome + ".glb").instantiate()
	h.add_child(n)
	var mi := Tripo._malha(n)
	if mi != null:
		mi.material_override = material()
		if Solido.eh_solida(nome):
			Solido.marcar(n, nome)
		# camada 2: o decalque de terra batida (só camada 1, o chão) não pinta as peças
		mi.layers = 2
		mi.visibility_range_end = LONGE_GRANDE if grande else LONGE_MIUDO
		mi.visibility_range_end_margin = 10.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		if not grande:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.add_to_group("miudos")
	return h


## Esteira de couro no chão e saco de dormir enrolado em cima (feitos aqui: o kit não tem).
static func _descanso(main, raiz: Node3D, pos: Vector3, giro: float, rng: RandomNumberGenerator) -> void:
	var no := Node3D.new()
	no.name = "Descanso"
	raiz.add_child(no)
	no.position = Vector3(pos.x, _y(main, raiz, pos) + 0.02, pos.z)
	no.rotation.y = giro
	var couro := StandardMaterial3D.new()
	couro.albedo_color = Color(0.45, 0.3, 0.2).lerp(Color(0.55, 0.45, 0.32), rng.randf())
	couro.roughness = 0.92
	couro.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var esteira := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 0.04, 1.9)
	esteira.mesh = bm
	esteira.material_override = couro
	esteira.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(esteira)
	var la := StandardMaterial3D.new()
	la.albedo_color = Color(0.62, 0.5, 0.36).lerp(Color(0.4, 0.42, 0.35), rng.randf())
	la.roughness = 0.95
	la.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var saco := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = 0.2
	cm.height = 0.85
	saco.mesh = cm
	saco.material_override = la
	saco.rotation.z = PI / 2.0
	saco.position = Vector3(0, 0.2, -0.6)
	saco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(saco)
	for n in [esteira, saco]:
		(n as GeometryInstance3D).visibility_range_end = LONGE_MIUDO
		(n as Node).add_to_group("miudos")


## Altura do chão no ponto local `pos` da raiz, em coordenadas da raiz.
static func _y(main, raiz: Node3D, pos: Vector3) -> float:
	var g := raiz.to_global(Vector3(pos.x, 0, pos.z))
	return main.altura(g) - raiz.global_position.y


static func _caixa(main, corpo: StaticBody3D, nome: String, pos: Vector3, tam: Vector3, giro: float) -> void:
	var b := BoxShape3D.new()
	b.size = tam + Vector3(0, ENTERRA, 0)
	var c := CollisionShape3D.new()
	c.name = nome
	c.shape = b
	corpo.add_child(c)
	# no chão daquele ponto (o forte fica em terreno inclinado), descendo um pouco para não abrir fresta
	c.position = Vector3(pos.x, _y(main, corpo.get_parent(), pos) + tam.y * 0.5 - AFUNDA - ENTERRA * 0.5, pos.z)
	c.rotation.y = giro


## Chama pintada + luz quente que tremula (nome dado para achar no Inspector).
static func _fogo(raiz: Node3D, peca: Node3D, ofs: Vector3, tam: float, luz: Array, nome: String) -> void:
	var f = Fx.fogo(peca, ofs, tam, false)
	var l := OmniLight3D.new()
	l.name = nome
	l.light_color = luz[0]
	l.light_energy = luz[1]
	l.omni_range = luz[2]
	l.shadow_enabled = false
	l.position = ofs + Vector3(0, tam * 0.6, 0)
	l.set_script(preload("res://scripts/luz_fogo.gd"))
	peca.add_child(l)


static func _lanterna(no: Node3D, nome: String) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.75, 0.4)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.62, 0.25)
	m.emission_energy_multiplier = 3.0
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.14
	s.height = 0.3
	s.radial_segments = 16
	s.rings = 8
	mi.mesh = s
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(mi)
	var l := OmniLight3D.new()
	l.name = nome
	l.light_color = LUZ_LANTERNA[0]
	l.light_energy = LUZ_LANTERNA[1]
	l.omni_range = LUZ_LANTERNA[2]
	l.shadow_enabled = false
	l.set_script(preload("res://scripts/luz_fogo.gd"))
	no.add_child(l)


## Faíscas sutis subindo da fogueira.
static func _faiscas(peca: Node3D, ofs: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.name = "Faiscas"
	p.add_to_group("particulas_fixas")
	p.amount = 22
	p.lifetime = 1.8
	p.position = ofs
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.direction = Vector3.UP
	p.spread = 18.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, 0.4, 0)
	p.damping_min = 0.4
	p.damping_max = 0.8
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.0, 0.65, 0.25)
	# ponto redondo e macio (sem textura sai um quadradinho)
	var gt := GradientTexture2D.new()
	gt.width = 32
	gt.height = 32
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = gr
	m.albedo_texture = gt
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.8, 0.4, 1.0))
	ramp.set_color(1, Color(1.0, 0.3, 0.05, 0.0))
	p.color_ramp = ramp
	p.visibility_range_end = LONGE_MIUDO
	peca.add_child(p)


## Terra batida no meio do círculo e o caminho pisoteado do portão à fogueira (decalques no relevo).
static func _chao(raiz: Node3D, raio: float) -> void:
	if _tex_terra == null:
		_tex_terra = _textura_terra(false)
		_tex_trilha = _textura_terra(true)
	var d := Decal.new()
	d.name = "TerraBatida"
	d.texture_albedo = _tex_terra
	d.size = Vector3(raio * 2.0, 8.0, raio * 2.0)
	d.upper_fade = 0.3
	d.lower_fade = 0.3
	d.normal_fade = 0.6
	d.albedo_mix = 0.9
	d.cull_mask = 1
	raiz.add_child(d)
	var t := Decal.new()
	t.name = "CaminhoPisoteado"
	t.texture_albedo = _tex_trilha
	t.size = Vector3(raio + 6.0, 8.0, 3.6)
	t.position = Vector3(raio * 0.5 + 2.0, 0, 0)
	t.upper_fade = 0.3
	t.lower_fade = 0.3
	t.normal_fade = 0.6
	t.albedo_mix = 0.95
	t.cull_mask = 1
	raiz.add_child(t)


## Mancha de terra com bordas irregulares (ruído); `trilha` = faixa comprida em vez de círculo.
static func _textura_terra(trilha: bool) -> Texture2D:
	var lado := 256
	var ruido := FastNoiseLite.new()
	ruido.seed = 7 if trilha else 3
	ruido.frequency = 0.02
	ruido.fractal_octaves = 4
	var miudo := FastNoiseLite.new()
	miudo.seed = 11
	miudo.frequency = 0.12
	var img := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	var escura := Color(0.34, 0.26, 0.17)
	var clara := Color(0.55, 0.44, 0.3)
	for y in lado:
		for x in lado:
			var u := (x + 0.5) / lado * 2.0 - 1.0
			var v := (y + 0.5) / lado * 2.0 - 1.0
			var dist := absf(v) * 1.0 if trilha else sqrt(u * u + v * v)
			if trilha:
				dist = maxf(dist, smoothstep(0.75, 1.0, absf(u)))
			var n := ruido.get_noise_2d(x, y) * 0.5 + 0.5
			var borda := 0.62 + (n - 0.5) * 0.5
			var a := 1.0 - smoothstep(borda - 0.18, borda + 0.1, dist)
			# manchas de grama no meio da terra (não fica um disco liso)
			a *= smoothstep(0.18, 0.4, n + 0.15)
			var cor := escura.lerp(clara, clampf(miudo.get_noise_2d(x, y) * 0.5 + 0.5, 0.0, 1.0))
			img.set_pixel(x, y, Color(cor.r, cor.g, cor.b, clampf(a, 0.0, 1.0) * 0.85))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
