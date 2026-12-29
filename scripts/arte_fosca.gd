## Direção de arte fosca e pictórica do jogo: um lugar só para os números de acabamento.
##
## Os valores ficam em assets/arte/arte_fosca.tres (abra no Inspector da Godot para ajustar):
## - Global: rugosidade/especular padrão, oclusão na base (escurece onde o objeto encosta no chão),
##   quebra de repetição (manchas pelo mundo), fissuras nas pedras, borda clara (rim).
## - Biomas: um item por bioma (rugosidade, especular, cor e força da cobertura, variação, claridade).
## - Composição: folgas das trilhas e dos pontos de interesse, quanto as miudezas se agrupam.
##
## Na montagem do mapa, `aplicar_mapa(conta_do_mapa(main))` grava duas texturas que os shaders leem por world_pos.xz
## (variáveis globais de shader, ver [shader_globals] em project.godot):
## - fosco_altura: R = altura do chão na grade do relevo (2 m), para a oclusão na base; G = Campo de Cinzas;
## - fosco_bioma: RGB = cor da cobertura do bioma, A = força; fosco_acabamento: R = rugosidade,
##   G = especular, B = variação. As divisas entre biomas saem misturadas como as do chão.
## Os shaders: scripts/fosco.gdshaderinc (funções), fosco.gdshader / fosco_duplo.gdshader (enfeites
## em MultiMesh), fosco_camada.gdshader (passe extra por cima dos objetos soltos do Tripo).
@tool
extends Resource

const Bioma = preload("res://scripts/arte_fosca_bioma.gd")
const CAMINHO := "res://assets/arte/arte_fosca.tres"

@export_group("Acabamento global")
## Liga a luz difusa Burley (mais suave e "pintada") no lugar da luz em faixas (toon).
@export var difuso_burley := true
## Rugosidade padrão (fora do mapa: menus, prévias, criação de personagem).
@export_range(0.5, 1.0, 0.01) var rugosidade := 0.9
## Especular padrão.
@export_range(0.0, 0.5, 0.01) var especular := 0.12
## Rugosidade dos personagens, monstros e equipamentos (um pouco menos fosco que o cenário).
@export_range(0.5, 1.0, 0.01) var rugosidade_personagens := 0.86
## Especular dos personagens, monstros e equipamentos.
@export_range(0.0, 0.5, 0.01) var especular_personagens := 0.16
## Borda clara contra a luz (rim) nos modelos antigos da Kenney/Quaternius. 0 = sem.
@export_range(0.0, 1.0, 0.01) var borda_clara := 0.1

@export_group("Quebra de repetição (world_pos.xz)")
## Tamanho das manchas de tom pelo mundo: menor = manchas maiores (1/metros).
@export_range(0.002, 0.2, 0.001) var variacao_escala := 0.035
## Fissuras e veios escuros nas pedras, ruínas e penhascos.
@export_range(0.0, 0.5, 0.01) var fissura_forca := 0.14
## Tamanho das fissuras (1/metros).
@export_range(0.05, 2.0, 0.01) var fissura_escala := 0.45

## Rochedos e paredões: quanto do claro e escuro pintado da textura fica (1 = tudo). Menos = a pedra vira fundo.
@export_range(0.2, 1.0, 0.01) var rochedo_contraste := 0.6
## Rochedos e paredões: força do relevo (normal). 1 = o do arquivo.
@export_range(0.0, 1.5, 0.01) var rochedo_relevo := 0.55

@export_group("Oclusão na base")
## Liga o escurecimento de contato onde pedras, troncos e construções encostam no chão.
@export var oclusao_ativa := true
## Até que altura acima do chão o escuro sobe (metros).
@export_range(0.05, 3.0, 0.01) var oclusao_altura := 0.7
## Quanto escurece bem no pé (0 = nada, 1 = preto).
@export_range(0.0, 1.0, 0.01) var oclusao_forca := 0.42
## Cor do escuro do pé (pictórico: marrom-arroxeado em vez de preto).
@export var oclusao_cor := Color(0.32, 0.26, 0.28)

@export_group("Composição")
## Folga extra (m) entre as trilhas e árvores/rochas grandes: deixa as rotas legíveis de cima.
@export_range(0.0, 10.0, 0.1) var respiro_trilha := 3.0
## Raio (m) sem árvores/rochas grandes em volta do centro de cada região (acampamento, baú, ninho).
@export_range(0.0, 40.0, 0.5) var raio_foco := 16.0
## Quanto capim, flores e pedrinhas se juntam em moitas (0 = espalhados, 1 = só nas manchas).
@export_range(0.0, 1.0, 0.01) var agrupar_miudos := 0.65
## Miudezas que nascem no pé de cada árvore ou rocha grande (formam o conjunto).
@export_range(0, 8) var miudos_no_pe := 3
## Multiplica a quantidade de miudezas espalhadas.
@export_range(0.0, 2.0, 0.05) var densidade_miudos := 0.85

@export_group("Biomas")
## Um item por bioma. Bioma sem item usa os valores globais.
@export var biomas: Array[Bioma] = []

static var _atual = null


## A configuração carregada (uma vez só).
static func atual():
	if _atual == null:
		_atual = load(CAMINHO) if ResourceLoader.exists(CAMINHO) else null
		if _atual == null:
			_atual = (load("res://scripts/arte_fosca.gd") as GDScript).new()
	return _atual


func do_bioma(nome: String):
	for b in biomas:
		if b != null and b.bioma == nome:
			return b
	return null


## Ruído de tom/fissura compartilhado pelos shaders foscos (o mesmo para todos: é uma textura só).
static var _ruido: NoiseTexture2D = null


static func ruido() -> NoiseTexture2D:
	if _ruido == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.012
		fn.fractal_octaves = 4
		_ruido = NoiseTexture2D.new()
		_ruido.width = 256
		_ruido.height = 256
		_ruido.seamless = true
		_ruido.generate_mipmaps = true
		_ruido.noise = fn
	return _ruido


## Valores globais para os shaders (chamado ao abrir o jogo e de novo ao assar o mapa).
static func aplicar_globais() -> void:
	var c = atual()
	RenderingServer.global_shader_parameter_set("fosco_global", Vector4(c.rugosidade, c.especular, c.variacao_escala, c.fissura_forca))
	RenderingServer.global_shader_parameter_set("fosco_oclusao", Vector4(c.oclusao_altura, c.oclusao_forca if c.oclusao_ativa else 0.0, c.fissura_escala, c.rochedo_contraste))
	RenderingServer.global_shader_parameter_set("fosco_oclusao_cor", Vector4(c.oclusao_cor.r, c.oclusao_cor.g, c.oclusao_cor.b, c.rochedo_relevo))
	RenderingServer.global_shader_parameter_set("fosco_ruido", ruido())


## Sem mapa (menu, criação de personagem): tira as texturas do mapa anterior dos shaders.
static func limpar_mapa() -> void:
	RenderingServer.global_shader_parameter_set("fosco_area_altura", Vector4(0, 0, 0, 0))
	RenderingServer.global_shader_parameter_set("fosco_area_bioma", Vector4(0, 0, 0, 0))


## Grava as texturas de altura e de bioma do mapa montado (relevo pronto) nos globais dos shaders.
## A altura é a grade do relevo inteira (sem laço); o bioma é lido de 3 em 3 células (6 m), o que
## basta porque as divisas já são misturadas em ~9 m.
static func aplicar_mapa(conta: Dictionary) -> void:
	aplicar_globais()
	if conta.is_empty():
		limpar_mapa()
		return
	RenderingServer.global_shader_parameter_set("fosco_altura", ImageTexture.create_from_image(conta["altura"]))
	RenderingServer.global_shader_parameter_set("fosco_area_altura", conta["area_altura"])
	RenderingServer.global_shader_parameter_set("fosco_bioma", ImageTexture.create_from_image(conta["bioma"]))
	RenderingServer.global_shader_parameter_set("fosco_acabamento", ImageTexture.create_from_image(conta["acabamento"]))
	RenderingServer.global_shader_parameter_set("fosco_area_bioma", conta["area_bioma"])


## As imagens de aplicar_mapa. Só conta: costuma rodar noutra linha de execução (main.planejar).
static func conta_do_mapa(main) -> Dictionary:
	var rv = main.relevo
	if rv == null or not rv.pronto or rv.lado <= 0:
		return {}
	var c = atual()
	var lado: int = rv.lado
	var passo: float = rv.PASSO
	var x0: float = -rv.n * passo
	# altura: R float, um texel por célula da grade (o centro do texel i fica em x0 + i*passo)
	# G = quanto o ponto é do Campo de Cinzas (o clarão da lava no pé das coisas, fosco_base)
	var cam_cinzas: Array = []
	for i in range(1, main.plateaus.size()):
		cam_cinzas.append(String(main.plateaus[i]["bioma"]) == "cinzas")
	var alt_lava := PackedFloat32Array()
	alt_lava.resize(lado * lado * 2)
	for cel in lado * lado:
		alt_lava[cel * 2] = rv.alturas[cel]
		var perto := INF
		var perto_cz := INF
		for k in rv.cache_passo:
			var dk: float = rv.cache_dists[cel * rv.cache_passo + k]
			perto = minf(perto, dk)
			if cam_cinzas[k]:
				perto_cz = minf(perto_cz, dk)
		alt_lava[cel * 2 + 1] = clampf(1.0 - (perto_cz - perto) / 14.0, 0.0, 1.0)
	var img_alt := Image.create_from_data(lado, lado, false, Image.FORMAT_RGF, alt_lava.to_byte_array())
	# bioma: mistura dos valores de cada bioma pelos mesmos pesos do chão (chao.gd)
	var Chao = load("res://scripts/chao.gd")
	var por_camada := []  # um bioma (ArteFoscaBioma ou null) por região
	for i in range(1, main.plateaus.size()):
		por_camada.append(c.do_bioma(String(main.plateaus[i]["bioma"])))
	var vila = c.do_bioma("vila")
	var salto := 3
	var m := int(ceil(float(lado) / salto))
	var img_b := Image.create(m, m, false, Image.FORMAT_RGBA8)
	var img_a := Image.create(m, m, false, Image.FORMAT_RGBA8)
	var dv := Vector4(c.rugosidade, c.especular, 0.18, 0.0)
	for jz in m:
		for jx in m:
			var iz := mini(jz * salto, lado - 1)
			var ix := mini(jx * salto, lado - 1)
			var p := Vector3(x0 + ix * passo, 0.0, x0 + iz * passo)
			var cel := iz * lado + ix
			var dists: Array = []
			for k in rv.cache_passo:
				dists.append(rv.cache_dists[cel * rv.cache_passo + k])
			var dmin := INF
			for d in dists:
				dmin = minf(dmin, d)
			var cob := Color(0, 0, 0, 0)
			var clar := 0.0
			var acab := Vector3.ZERO
			var total := 0.0
			for k in dists.size():
				var w := exp(-(float(dists[k]) - dmin) / 9.0)
				if w < 0.01:
					continue
				var b = por_camada[k] if k < por_camada.size() else null
				total += w
				if b != null:
					cob += Color(b.cobertura_cor.r, b.cobertura_cor.g, b.cobertura_cor.b, b.cobertura_forca) * w
					clar += b.claridade * w
					acab += Vector3(b.rugosidade, b.especular, b.variacao_forca) * w
				else:
					clar += w
					acab += Vector3(dv.x, dv.y, dv.z) * w
			if total > 0.0:
				cob = cob / total
				clar /= total
			else:
				clar = 1.0
				acab /= total
			# a vila por cima, perto do centro (como no chão)
			var vv := clampf((main.PLATEAU_RADIUS + 8.0 - Vector2(p.x, p.z).length()) / 12.0, 0.0, 1.0)
			if vv > 0.0 and vila != null:
				cob = cob.lerp(Color(vila.cobertura_cor.r, vila.cobertura_cor.g, vila.cobertura_cor.b, vila.cobertura_forca), vv)
				clar = lerpf(clar, vila.claridade, vv)
				acab = acab.lerp(Vector3(vila.rugosidade, vila.especular, vila.variacao_forca), vv)
			img_b.set_pixel(jx, jz, cob)
			# R = rugosidade, G = especular / 0,5, B = variação / 0,6, A = claridade / 2
			img_a.set_pixel(jx, jz, Color(acab.x, clampf(acab.y / 0.5, 0.0, 1.0), clampf(acab.z / 0.6, 0.0, 1.0), clampf(clar * 0.5, 0.0, 1.0)))
	var tam := m * salto * passo
	return {"altura": img_alt, "area_altura": Vector4(x0 - passo * 0.5, x0 - passo * 0.5, 1.0 / (lado * passo), 1.0),
		"bioma": img_b, "acabamento": img_a, "area_bioma": Vector4(x0 - salto * passo * 0.5, x0 - salto * passo * 0.5, 1.0 / tam, 1.0)}


## Deixa um StandardMaterial3D fosco (rugosidade alta, especular baixo, luz Burley), sem tirar a textura.
static func foscar(m: BaseMaterial3D, personagem := false) -> void:
	if m == null:
		return
	var c = atual()
	m.metallic = 0.0
	m.metallic_texture = null
	m.roughness_texture = null
	m.roughness = c.rugosidade_personagens if personagem else c.rugosidade
	m.metallic_specular = c.especular_personagens if personagem else c.especular
	if c.difuso_burley:
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
		m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX


# ---------------------------------------------------------------- materiais

const _ROCHA := ["rocha", "seixos", "pedra", "pai_", "rel_", "penhasco", "obsidiana", "coluna", "laje", "veio", "ru_", "muralha", "muro",
	"torre", "portao", "base", "ruina", "forja", "pilar", "estatua", "marco", "meio_fio", "calcamento", "borda"]
## Pedra solta do cenário (sem ruína, muralha nem recurso de minério): fica com o contraste e o relevo mais calmos.
const _ROCHEDO := ["rocha", "pedra", "pai_", "penhasco", "cliff_", "pen_", "laje"]
const _MEIA_ROCHA := ["sal", "bloco_gelo", "enxofre", "cristal", "minerio", "casa", "vil_", "acp_", "are_"]
const _MIUDO := ["grama", "flores", "arbusto", "junco", "cogumelo", "pinheirinho", "cacto", "musgo", "capim", "agave", "galhos"]
const _SEM_BASE := ["vitoria_regia", "folha", "nenufar"]

## Construção com a pintura do Tripo: telha, tábua e junta já vêm desenhadas, e a fissura sorteada por cima parecia
## rabisco e sujava o desenho (usuário, 29/12/2026: construções desfocadas). O relevo delas entra mais forte.
const _CONSTRUIDO := ["vil_", "acp_", "ag_", "cz_", "est_", "trv_", "pr_"]
const RELEVO_CONSTRUIDO := 1.5

static var _shaders := {}
static var _camada: Shader = null


static func _tem(nome: String, lista: Array) -> bool:
	for s in lista:
		if nome.contains(s):
			return true
	return false


## Quanto de fissura, cobertura, variação e escuro no pé cada tipo de peça leva (pelo nome do arquivo).
static func perfil(caminho: String) -> Vector4:
	var nome := caminho.get_file().get_basename()
	var rocha := 1.0 if _tem(nome, _ROCHA) else (0.4 if _tem(nome, _MEIA_ROCHA) else 0.0)
	var cobertura := 1.0 if rocha >= 1.0 else 0.6
	if construido(caminho):
		rocha = 0.0
	var variacao := 1.0
	var base := 1.0
	if _tem(nome, _MIUDO):
		cobertura = 0.25
		base = 0.45
	elif nome.contains("pedrinha"):
		base = 0.45  # tem 20 cm: inteira no escuro do pé, virava um caroço de carvão
	if nome.contains("arvore") or nome.contains("pinheiro") or nome.contains("carvalho") or nome.contains("salgueiro") \
			or nome.contains("mangue") or nome.contains("macieira") or nome.contains("acacia") or nome.contains("zimbro"):
		cobertura = 0.55
	if nome.contains("cristal"):
		cobertura = 0.2
		variacao = 0.4
	if _tem(nome, _SEM_BASE):
		base = 0.0
		cobertura = 0.0
	return Vector4(rocha, cobertura, variacao, base)


static func construido(caminho: String) -> bool:
	var nome := caminho.get_file().get_basename()
	return _CONSTRUIDO.any(func(c): return nome.begins_with(c))


static func eh_rochedo(caminho: String) -> bool:
	return _tem(caminho.get_file().get_basename(), _ROCHEDO)


static func _shader(duplo: bool) -> Shader:
	var chave := "duplo" if duplo else "simples"
	if not _shaders.has(chave):
		_shaders[chave] = load("res://scripts/fosco_duplo.gdshader" if duplo else "res://scripts/fosco.gdshader")
	return _shaders[chave]


## Material fosco para um enfeite (MultiMesh) a partir do material do arquivo. Materiais com
## transparência de verdade (vidro, água) ficam como estão, só foscos.
static func material_enfeite(m: StandardMaterial3D, caminho: String) -> Material:
	if m == null:
		return null
	# muitos arquivos do Tripo trazem a emissão ligada e preta: não acende nada e deixava metade das árvores
	# e pedras fora do shader fosco (sem vento, sem copa macia e sem a janela em volta do jogador)
	var acende := m.emission_enabled and (m.emission_texture != null or m.emission.get_luminance() > 0.001)
	if m.transparency in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS] \
			or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or acende:
		foscar(m)
		# as que acendem de verdade ficam neste material: a neve vai no passe extra
		if m.transparency not in [BaseMaterial3D.TRANSPARENCY_ALPHA, BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS] \
				and m.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and m.next_pass == null:
			_guardar_neve(m)
		return m
	var s := ShaderMaterial.new()
	s.shader = _shader(m.cull_mode == BaseMaterial3D.CULL_DISABLED)
	s.set_shader_parameter("textura", m.albedo_texture)
	s.set_shader_parameter("tem_textura", m.albedo_texture != null)
	s.set_shader_parameter("cor", m.albedo_color)
	s.set_shader_parameter("cor_vertice", m.vertex_color_use_as_albedo)
	if m.normal_enabled and m.normal_texture != null:
		s.set_shader_parameter("normal_map", m.normal_texture)
		s.set_shader_parameter("tem_normal", true)
	if m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR or m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH:
		s.set_shader_parameter("corte_alfa", maxf(m.alpha_scissor_threshold, 0.3))
	if m.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
		s.set_shader_parameter("some_de", m.distance_fade_min_distance)
		s.set_shader_parameter("some_ate", m.distance_fade_max_distance)
	var p := perfil(caminho)
	s.set_shader_parameter("rocha", p.x)
	s.set_shader_parameter("calmo", eh_rochedo(caminho))
	s.set_shader_parameter("cobertura", p.y)
	s.set_shader_parameter("variacao", p.z)
	s.set_shader_parameter("base", p.w)
	return s


## Árvores e arbustos: [onde começa a copa (fração da altura), força do balanço, recorte da borda].
## Os que não estão aqui e têm nome de árvore usam ARVORE_PADRAO.
const VEGETACAO := {
	# kits de 16/12 (os nomes mais específicos vêm antes: vale o primeiro que casar). Sem recorte: a copa
	# deles já é feita de tufos soltos, e o recorte abria buracos nela
	"_tronco": [0.8, 0.2, 0.0], "josue": [1.0, 0.0, 0.0], "baoba": [0.7, 0.4, 0.0], "palmeira": [0.5, 0.9, 0.0],
	"cinza_torta": [0.45, 0.4, 0.0], "seca_": [0.45, 0.5, 0.0], "brejo_chorao": [0.35, 1.2, 0.0],
	"brejo_": [0.4, 0.8, 0.0], "mata_": [0.45, 0.9, 0.0], "abeto": [0.15, 0.6, 0.0], "folha_": [0.4, 0.9, 0.0],
	"flor_": [0.4, 0.9, 0.0], "betula": [0.4, 1.0, 0.0], "retorcida": [0.45, 0.6, 0.0], "oliveira": [0.4, 0.8, 0.0],
	"samambaia": [0.1, 0.6, 0.0], "arbusto_cinza": [0.2, 0.3, 0.0], "arbusto_bagas": [0.2, 0.4, 0.0],
	"arbusto_neve": [0.1, 0.3, 0.0], "arbusto_canion": [0.2, 0.4, 0.0], "arbusto_flores": [0.1, 0.5, 0.0],
	"pinheiro": [0.12, 0.7, 0.7], "nat_pinheirinho_neve": [0.1, 0.5, 0.5], "zimbro": [0.3, 0.6, 0.9],
	"acacia": [0.45, 0.8, 1.0], "salgueiro": [0.3, 1.2, 1.0], "mangue": [0.4, 0.8, 0.9],
	"queimada": [0.2, 0.3, 0.0], "arvore_gelo": [0.3, 0.3, 0.3], "arvore1": [0.4, 0.8, 0.9],
	"arbusto": [0.05, 0.45, 0.8], "nat_junco": [0.0, 1.4, 0.0], "nat_cacto": [1.0, 0.0, 0.0],
}
const ARVORE_PADRAO := [0.38, 1.0, 1.0]


static func eh_vegetacao(nome: String) -> bool:
	for k in ["arvore", "pinheiro", "carvalho", "salgueiro", "mangue", "macieira", "acacia", "zimbro", "arbusto", "junco"]:
		if nome.contains(k):
			return true
	return false


## Liga o vento, os tufos e o recorte da copa (fosco_corpo.gdshaderinc) num material de árvore/arbusto.
static func vegetacao(m: Material, caminho: String, caixa: AABB) -> void:
	if not (m is ShaderMaterial):
		return
	var nome := caminho.get_file().get_basename()
	if not eh_vegetacao(nome):
		return
	var p: Array = ARVORE_PADRAO
	for k in VEGETACAO:
		if nome.contains(k):
			p = VEGETACAO[k]
			break
	var s := m as ShaderMaterial
	var alt := maxf(caixa.size.y, 0.01)
	s.set_shader_parameter("arvore", 1.0)
	s.set_shader_parameter("pe_y", caixa.position.y)
	s.set_shader_parameter("topo", caixa.end.y)
	s.set_shader_parameter("copa_de", caixa.position.y + alt * float(p[0]))
	# copa arredondada para a luz (só nas copas de folha; tronco seco e cacto ficam como são)
	var sem_folha := nome.contains("seca_") or nome.contains("queimada") or float(p[0]) >= 0.7 or nome.contains("junco")
	s.set_shader_parameter("copa_macia", 0.0 if sem_folha else (0.45 if nome.contains("pinheir") or nome.contains("abeto") else 0.7))
	s.set_shader_parameter("copa_centro", Vector3(caixa.get_center().x, caixa.position.y + alt * lerpf(float(p[0]), 1.0, 0.3), caixa.get_center().z))
	s.set_shader_parameter("vento", float(p[1]))
	s.set_shader_parameter("recorte", float(p[2]))
	# arbustos e juncos cedem quando alguém passa (natureza_viva.gd)
	s.set_shader_parameter("cede", 1.0 if nome.contains("arbusto") or nome.contains("junco") else 0.0)


## Põe o passe fosco por cima de um objeto solto (o StandardMaterial3D continua embaixo).
static func camada(m: BaseMaterial3D, caminho: String) -> void:
	if m == null or m.next_pass != null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	# neve por cima (só no passe da nevasca): armas, roupas e bichos ficam de fora
	var nome := caminho.get_file().get_basename()
	var sem_neve := nome.begins_with("arm_") or nome.begins_with("cos_") or nome.begins_with("bic_")
	# No OpenGL (placa sem Vulkan) o brilho da tela guarda a cena a um quarto da luz, e um passe que
	# multiplica sai quatro vezes mais escuro: a arma na mão ficava preta. Lá vale só o material.
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		if not sem_neve and not m.has_meta(&"neve"):
			m.set_meta(&"neve", true)
			_guardar_neve(m)
		return
	if _camada == null:
		_camada = load("res://scripts/fosco_camada.gdshader")
	var s := ShaderMaterial.new()
	s.shader = _camada
	var p := perfil(caminho)
	s.set_shader_parameter("rocha", p.x)
	s.set_shader_parameter("cobertura", p.y * 0.5)
	s.set_shader_parameter("variacao", p.z)
	s.set_shader_parameter("base", p.w)
	if m.distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
		s.set_shader_parameter("some_de", m.distance_fade_min_distance)
		s.set_shader_parameter("some_ate", m.distance_fade_max_distance)
	m.next_pass = s
	if not sem_neve:
		_guardar_neve(s)


static func _guardar_neve(m: Material) -> void:
	_com_neve.append(weakref(m))
	if _neve_ligada:
		m.next_pass = _material_neve(m)


## Objetos que recebem neve por cima: o último passe de cada um (fraco, para o objeto poder sumir).
static var _com_neve: Array[WeakRef] = []
static var _neve_ligada := false
static var _mats_neve := {}


## Material da neve: um só para todos, menos os que somem de perto (levam a mesma distância).
static func _material_neve(base: Material) -> ShaderMaterial:
	var chave := Vector2.ZERO
	if base is ShaderMaterial:
		var de = base.get_shader_parameter("some_de")
		var ate = base.get_shader_parameter("some_ate")
		chave = Vector2(0.0 if de == null else float(de), 0.0 if ate == null else float(ate))
	elif (base as BaseMaterial3D).distance_fade_mode != BaseMaterial3D.DISTANCE_FADE_DISABLED:
		chave = Vector2(base.distance_fade_min_distance, base.distance_fade_max_distance)
	if not _mats_neve.has(chave):
		var s := ShaderMaterial.new()
		s.shader = load("res://scripts/neve_camada.gdshader")
		s.set_shader_parameter("some_de", chave.x)
		s.set_shader_parameter("some_ate", chave.y)
		_mats_neve[chave] = s
	return _mats_neve[chave]


## Liga ou desliga a neve nos objetos soltos (clima_mapa.gd): sem neve o passe nem existe.
static func neve_nos_objetos(ligar: bool) -> void:
	if ligar == _neve_ligada:
		return
	_neve_ligada = ligar
	var vivos: Array[WeakRef] = []
	for w in _com_neve:
		var s := w.get_ref() as Material
		if s == null:
			continue
		vivos.append(w)
		s.next_pass = _material_neve(s) if ligar else null
	_com_neve = vivos
