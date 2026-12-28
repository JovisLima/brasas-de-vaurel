## Chão pintado com as texturas de cada bioma. Cada vértice da grade leva o peso de cada
## textura (mistura suave entre biomas vizinhos) e o shader junta as oito.
extends RefCounted

const Util = preload("res://scripts/util.gd")

## Ordem das camadas no shader. A campina usa a grama da vila.
const CAMADAS := ["vila", "bosque", "pedreira", "salinas", "canion", "cinzas", "gelo", "charco"]
const CAMADA_DO_BIOMA := {"vila": 0, "campina": 0, "bosque": 1, "pedreira": 2, "salinas": 3, "canion": 4, "cinzas": 5, "gelo": 6, "charco": 7}
## Metros que cada repetição da textura cobre.
const METROS := 11.0

static var _material: ShaderMaterial
static var _trilha: StandardMaterial3D
static var _agua: ShaderMaterial
static var _paredao: StandardMaterial3D
static var _mar: ShaderMaterial


## Pesos das 8 camadas num ponto: os mesmos vizinhos e a mesma suavidade da cor do chão.
## `celula` (opcional) é o índice na grade do relevo, para usar o que ele já calculou.
static func pesos(main, p: Vector3, celula: int = -1) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	w.resize(8)
	var dists: Array = []
	var rv = main.relevo
	if celula >= 0 and rv != null and rv.cache_passo > 0:
		for i in rv.cache_passo:
			dists.append(rv.cache_dists[celula * rv.cache_passo + i])
	else:
		dists = main.dists_biomas(p)
	var dmin := INF
	for d in dists:
		dmin = minf(dmin, d)
	var total := 0.0
	for i in dists.size():
		var peso := exp(-(float(dists[i]) - dmin) / 9.0)
		var cam: int = CAMADA_DO_BIOMA.get(String(main.plateaus[i + 1]["bioma"]), 0)
		w[cam] += peso
		total += peso
	for i in 8:
		w[i] /= maxf(total, 0.0001)
	# a vila por cima, perto do centro
	var dv := Util.flat_dist(p, Vector3.ZERO)
	var vila := clampf((main.PLATEAU_RADIUS + 8.0 - dv) / 12.0, 0.0, 1.0)
	for i in 8:
		w[i] *= 1.0 - vila
	w[0] += vila
	# fundo do mar: areia de sal, igual em todo o mar (sem divisa de bioma debaixo d'água)
	if main.relevo != null and main.relevo.pronto:
		var fundo := smoothstep(0.3, 1.0, main.relevo.cache_mar[celula] if celula >= 0 else main.relevo.mar(p))
		if fundo > 0.0:
			for i in 8:
				w[i] *= 1.0 - fundo
			w[3] += fundo
	return w


static func material() -> ShaderMaterial:
	if _material != null:
		return _material
	_material = ShaderMaterial.new()
	_material.shader = load("res://scripts/chao.gdshader")
	for i in CAMADAS.size():
		_material.set_shader_parameter("t%d" % i, com_mipmaps("res://assets/texturas/chao/%s.jpg" % CAMADAS[i]))
	var ruido := NoiseTexture2D.new()
	ruido.width = 256
	ruido.height = 256
	ruido.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	ruido.noise = fn
	_material.set_shader_parameter("ruido", ruido)
	_material.set_shader_parameter("escala", 1.0 / METROS)
	return _material


## Terra batida das trilhas: a terra do Charco, mais clara, presa ao mundo (não estica).
static func material_trilha() -> StandardMaterial3D:
	if _trilha != null:
		return _trilha
	_trilha = StandardMaterial3D.new()
	_trilha.albedo_texture = com_mipmaps("res://assets/texturas/chao/charco.jpg")
	_trilha.albedo_color = Color(1.05, 0.92, 0.75)
	_trilha.uv1_triplanar = true
	_trilha.uv1_world_triplanar = true
	_trilha.uv1_scale = Vector3.ONE / 7.0
	_trilha.roughness = 0.95
	_trilha.metallic_specular = 0.1
	_trilha.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	_trilha.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trilha.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _trilha


## Água dos lagos e riachos: ondinhas que andam, brilho do céu e espuma na beira (agua.gdshader).
static func material_agua() -> ShaderMaterial:
	if _agua != null:
		return _agua
	_agua = ShaderMaterial.new()
	_agua.shader = load("res://scripts/agua.gdshader")
	return _agua


## Água do mar: o mesmo shader dos lagos, mais funda e escura.
static func material_mar() -> ShaderMaterial:
	if _mar != null:
		return _mar
	# mar pintado à mão, como a arte do Tripo (faixas de cor, espuma na costa, ondinhas e brilhos)
	_mar = ShaderMaterial.new()
	_mar.shader = load("res://scripts/mar.gdshader")
	# ele é transparente e grava profundidade: desenhado depois de um efeito que está na frente dele, apagava o efeito
	_mar.render_priority = -30
	return _mar


## Paredão de rocha da beira do mapa (desce até o mar de névoa).
static func material_paredao() -> StandardMaterial3D:
	if _paredao != null:
		return _paredao
	_paredao = StandardMaterial3D.new()
	_paredao.albedo_texture = com_mipmaps("res://assets/texturas/chao/pedreira.jpg")
	_paredao.albedo_color = Color(0.78, 0.68, 0.6)
	_paredao.uv1_triplanar = true
	_paredao.uv1_world_triplanar = true
	_paredao.uv1_scale = Vector3.ONE / 14.0
	_paredao.roughness = 1.0
	_paredao.metallic_specular = 0.08
	_paredao.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	_paredao.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _paredao


## Textura com mipmaps (o import padrão não gera), para não chiar de longe. Serve também ao calçamento (vila_arte.gd).
static func com_mipmaps(caminho: String) -> Texture2D:
	var t: Texture2D = load(caminho)
	if t == null:
		return null
	var img := t.get_image()
	if img == null:
		return t
	if img.is_compressed():
		img.decompress()
	if not img.has_mipmaps():
		img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
