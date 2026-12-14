## Paredões de rocha nos desníveis (beira da chapada da vila, desfiladeiros debaixo das pontes, degraus
## da Pedreira, mesas do Cânion, beira das regiões): os penhascos modulares do usuário
## (assets/modelos/tripo/cliff_wall_tall, cliff_corner e cliff_low_ridge, pedra cinza com musgo no
## alto) em camadas escalonadas que seguem a curva de nível: blocos altos que fecham a encosta, quinas
## nas pontas salientes e degraus baixos no meio e no pé, onde a rocha some na névoa.
## Nos biomas de gelo, cinza, sal e cânion a rocha ganha o tom do bioma (neve ou cinza no alto).
## Só cenário: a colisão continua sendo a do relevo (o caminho andável não muda).
## Tudo é decidido pela semente do mapa (o mesmo para anfitrião e convidado).
extends RefCounted

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

## Os penhascos e o tom médio da textura de cada um (o shader usa para tingir sem mudar o brilho).
const PECAS := {"cliff_wall_tall": 0.36, "cliff_corner": 0.35, "cliff_low_ridge": 0.38}
## Lado em que fica a face trabalhada do modelo (+1 = +Z do .glb, -1 = -Z).
const FRENTE := 1.0
## Distâncias (metros, do centro do bloco): pedra inteira até PERTO, média até MEIO, leve até LONGE.
const PERTO := 55.0
const MEIO := 110.0
const LONGE := 190.0
const TRIS_MEIO := 2500
const TRIS_LONGE := 700

## Espaço entre as amostras (metros) e quanto o chão precisa subir por metro para virar paredão.
const PASSO := 2.4
const INCLINACAO := 0.62
## Desnível mínimo (metros) em volta do ponto para valer um paredão.
const DESNIVEL := 1.5
## Uma coluna de rocha por célula deste tamanho na beira de cima (as peças são largas e se sobrepõem).
const CELULA := 3.6
## Tamanho dos blocos de malha (para o motor não desenhar o que está fora da tela).
const BLOCO := 32.0

## Por bioma: [tom dos lados, tom do alto, quanto tingir (0 = cor da textura: cinza com musgo)].
const CORES := {
	"vila": [Color(0.46, 0.46, 0.45), Color(0.36, 0.44, 0.27), 0.0],
	"campina": [Color(0.48, 0.47, 0.45), Color(0.38, 0.46, 0.26), 0.0],
	"bosque": [Color(0.42, 0.43, 0.41), Color(0.27, 0.38, 0.21), 0.1],
	"charco": [Color(0.38, 0.4, 0.36), Color(0.3, 0.4, 0.22), 0.25],
	"pedreira": [Color(0.52, 0.48, 0.43), Color(0.55, 0.5, 0.38), 0.45],
	"salinas": [Color(0.7, 0.67, 0.62), Color(0.86, 0.84, 0.78), 0.7],
	"canion": [Color(0.66, 0.46, 0.34), Color(0.72, 0.55, 0.38), 0.75],
	"cinzas": [Color(0.3, 0.28, 0.28), Color(0.42, 0.38, 0.36), 0.75],
	"gelo": [Color(0.6, 0.64, 0.7), Color(0.9, 0.94, 0.98), 0.75],
}

var main
var contagem := 0
## Algumas colunas, para fotos e testes: [alto da encosta, direção que sobe, desnível].
var pontos: Array = []
## Cópias por bloco e por peça: {Vector2i: {peça: [[Transform3D, cor do lado, custom], ...]}}
var _copias := {}
static var _shader: Shader
## Por peça: [malha, malha média, malha leve, transform que leva a malha para uma caixa de 1 m com a base no chão]
static var _malhas := {}


## Monta os paredões debaixo de `pai`. Devolve quantas peças foram postas.
func montar(pai: Node3D, semente: int) -> int:
	var relevo = main.relevo
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:lajes" % semente)
	_copias.clear()
	var feitos := {}
	var lim: float = main.MAPA_RAIO - 6.0
	var x := -lim
	while x <= lim:
		var z := -lim
		while z <= lim:
			var p := Vector3(x + rng.randf_range(-0.7, 0.7), 0.0, z + rng.randf_range(-0.7, 0.7))
			var s := rng.randi()
			z += PASSO
			if Vector2(p.x, p.z).length() > lim or Vector2(p.x, p.z).length() < main.MURO_RAIO + 3.0:
				continue
			var grad := _grad(p)
			if grad.length() < INCLINACAO:
				continue
			# a faixa íngreme inteira: sobe até o chão aplainar no alto e desce até aplainar embaixo
			var sobe := Vector3(grad.x, 0, grad.y).normalized()
			var alto := _ate_aplainar(p, sobe)
			var baixo := _ate_aplainar(p, -sobe)
			var topo: float = relevo.altura(alto)
			var pe: float = relevo.altura(baixo)
			if topo - pe < DESNIVEL or topo < relevo.MAR_NIVEL + 0.4:
				continue
			# uma coluna de rocha por pedaço da beira de cima
			var cel := Vector2i(floori(alto.x / CELULA), floori(alto.z / CELULA))
			if feitos.has(cel):
				continue
			feitos[cel] = true
			if main.em_lago(alto, 1.5):
				continue
			# beira de cima numa estrada: só nas pontes da vila (o desfiladeiro debaixo da passarela);
			# ali a rocha para abaixo do piso e a mureta de ruína cobre a borda
			var teto := INF
			if main.dist_trilha(alto) < main.LARGURA_TRILHA * 0.5 + 0.8:
				var r := Vector2(alto.x, alto.z).length()
				if r < main.relevo.VILA_BORDA - 2.0 or r > main.relevo.PASSARELA_DESCE + 4.0:
					continue
				teto = topo - 0.3
			if relevo.vulcao != Vector3.ZERO and Util.flat_dist(p, relevo.vulcao) < 62.0:
				continue
			var chave := Vector2i(floori(alto.x / BLOCO), floori(alto.z / BLOCO))
			if not _copias.has(chave):
				_copias[chave] = {}
			# ponta saliente: a encosta vira (a direção que sobe muda rápido ao lado)
			var ao_longo := Vector3(-sobe.z, 0, sobe.x)
			var g2 := _grad(p + ao_longo * 2.5)
			var g3 := _grad(p - ao_longo * 2.5)
			var quina := g2.length() > 0.1 and g3.length() > 0.1 and g2.normalized().dot(g3.normalized()) < 0.8
			_coluna(_copias[chave], baixo, alto, sobe, pe, minf(topo, teto), _cores(alto), quina, s)
			pontos.append([alto, sobe, topo - pe])
		x += PASSO
	for chave in _copias:
		for peca in _copias[chave]:
			_multi(pai, "Penhascos_%d_%d_%s" % [chave.x, chave.y, peca], peca, _copias[chave][peca])
	_copias.clear()
	return contagem


## Três MultiMesh por bloco e por peça: inteira de perto, média e leve de longe.
func _multi(pai: Node3D, nome: String, peca: String, lista: Array) -> void:
	var m: Array = _malha(peca)
	var faixas := [[0.0, PERTO], [PERTO, MEIO], [MEIO, LONGE]]
	for k in 3:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = m[k]
		mm.instance_count = lista.size()
		for i in lista.size():
			mm.set_instance_transform(i, (lista[i][0] as Transform3D) * (m[3] as Transform3D))
			mm.set_instance_color(i, lista[i][1])
			mm.set_instance_custom_data(i, lista[i][2])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = nome + ["_perto", "_meio", "_longe"][k]
		mmi.multimesh = mm
		mmi.material_override = material_de(peca)
		if k > 0:
			mmi.visibility_range_begin = faixas[k][0]
			mmi.visibility_range_begin_margin = 6.0
		mmi.visibility_range_end = faixas[k][1]
		mmi.visibility_range_end_margin = 6.0 if k < 2 else 20.0
		if k == 2:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		pai.add_child(mmi)


## A malha da peça, as versões média e leve e o transform que a põe numa caixa de 1 × 1 × 1 m,
## centrada em x/z e com a base em y = 0 (a face trabalhada para -Z: para fora da encosta).
static func _malha(peca: String) -> Array:
	if _malhas.has(peca):
		return _malhas[peca]
	var tmp: Node3D = Modelos.cena("tripo/" + peca).instantiate()
	var lista: Array = []
	Modelos._juntar_malhas(tmp, Transform3D.IDENTITY, lista)
	tmp.free()
	var malha: Mesh = lista[0][0]
	var t: Transform3D = lista[0][1]
	if FRENTE > 0.0:
		t = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * t
	var caixa: AABB = t * malha.get_aabb()
	var esc := Vector3(1.0 / maxf(caixa.size.x, 0.01), 1.0 / maxf(caixa.size.y, 0.01), 1.0 / maxf(caixa.size.z, 0.01))
	var centro := Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
	var norm := Transform3D(Basis.from_scale(esc), -centro * esc) * t
	_malhas[peca] = [malha, Modelos.leve(malha, TRIS_MEIO), Modelos.leve(malha, TRIS_LONGE), norm]
	return _malhas[peca]


func _grad(p: Vector3) -> Vector2:
	var relevo = main.relevo
	var hx: float = relevo.altura(p + Vector3(1.2, 0, 0)) - relevo.altura(p - Vector3(1.2, 0, 0))
	var hz: float = relevo.altura(p + Vector3(0, 0, 1.2)) - relevo.altura(p - Vector3(0, 0, 1.2))
	return Vector2(hx, hz) / 2.4


## Anda na direção dada até o chão deixar de ser íngreme (no máximo 16 m).
func _ate_aplainar(p: Vector3, dir: Vector3) -> Vector3:
	var q := p
	for k in 20:
		var prox := q + dir * 0.8
		if _grad(prox).length() < INCLINACAO * 0.7:
			return prox
		q = prox
	return q


func _cores(p: Vector3) -> Array:
	var dists: Array = main.dists_biomas(p)
	var melhor := 0
	for i in dists.size():
		if dists[i] < dists[melhor]:
			melhor = i
	var bioma := String(main.plateaus[melhor + 1]["bioma"])
	if Vector2(p.x, p.z).length() < main.PLATEAU_RADIUS + 20.0:
		bioma = "vila"
	return CORES.get(bioma, CORES["vila"])


## Uma coluna de rocha do pé até o alto do desnível: camadas de penhasco alto, cada uma mais para
## dentro do morro (escalonado), a de cima com o musgo rente à beira; quina na ponta saliente;
## degraus baixos entre as camadas e no pé (meio enterrados, somem na névoa).
func _coluna(copias: Dictionary, baixo: Vector3, alto: Vector3, sobe: Vector3, pe: float, topo: float, cores: Array, quina: bool, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var ao_longo := Vector3(-sobe.z, 0, sobe.x)
	var lado_base := cores[0] as Color
	var cima_base := cores[1] as Color
	var tinge := float(cores[2])
	var desnivel := topo - pe
	# altura de cada camada: os penhascos são altos (4:3), as camadas se sobrepõem um pouco
	var alt_camada := clampf(desnivel * rng.randf_range(0.55, 0.75), 2.2, 5.5)
	var n := maxi(1, ceili((desnivel + 0.6) / (alt_camada * 0.82)))
	alt_camada = (desnivel + 0.6) / (n * 0.82)
	var desvio := rng.randf_range(-0.5, 0.5)
	var y := pe - 0.6
	for i in n:
		var ultima := i == n - 1
		var alt := alt_camada * rng.randf_range(0.95, 1.1)
		if ultima:
			# o alto da última encosta na beira de cima (o musgo do modelo fica rente ao chão)
			alt = maxf(topo + 0.12 - y, 1.0)
		var peca := "cliff_wall_tall"
		var comp := alt * rng.randf_range(1.15, 1.6)
		var fundo := alt * rng.randf_range(0.55, 0.8)
		if ultima and quina:
			peca = "cliff_corner"
			comp = alt * rng.randf_range(1.1, 1.4)
			fundo = comp * rng.randf_range(0.75, 0.95)
		elif not ultima and rng.randf() < 0.2:
			peca = "cliff_corner"
			fundo = comp * rng.randf_range(0.6, 0.8)
		var f := clampf((y + alt * 0.5 - pe) / maxf(desnivel, 0.1), 0.0, 1.0)
		var frente: Vector3 = baixo.lerp(alto, f)
		# a frente da rocha fica um pouco para fora da linha da encosta; o corpo entra no morro
		var base := frente + sobe * (fundo * 0.42 - 0.3 + rng.randf_range(-0.25, 0.25)) + ao_longo * (desvio + rng.randf_range(-0.6, 0.6))
		base.y = y
		var giro := rng.randf_range(-0.28, 0.28)
		var lado := lado_base.darkened(rng.randf_range(0.0, 0.18))
		_por(copias, peca, base, sobe.rotated(Vector3.UP, giro), Vector3(comp, alt, fundo), lado, cima_base, tinge, 1.0 if ultima else 0.45)
		contagem += 1
		# degrau entre esta camada e a de cima: um patamar de rocha baixa na frente da próxima
		if not ultima and rng.randf() < 0.55:
			var yd := y + alt * 0.82 - 0.25
			var fd := clampf((yd - pe) / maxf(desnivel, 0.1), 0.0, 1.0)
			var bd := baixo.lerp(alto, fd) - sobe * rng.randf_range(0.0, 0.6) + ao_longo * rng.randf_range(-1.2, 1.2)
			bd.y = yd
			var cd := rng.randf_range(2.6, 4.2)
			_por(copias, "cliff_low_ridge", bd, sobe.rotated(Vector3.UP, rng.randf_range(-0.35, 0.35)), Vector3(cd, cd * rng.randf_range(0.22, 0.32), cd * rng.randf_range(0.45, 0.6)), lado, cima_base, tinge, 0.8)
			contagem += 1
		y += alt * rng.randf_range(0.78, 0.86)
	# bloco de fundo, enterrado atrás das camadas: fecha as frestas entre uma coluna e a outra
	if desnivel > 2.0 and rng.randf() < 0.6:
		var h := desnivel * rng.randf_range(0.55, 0.8)
		var c := h * rng.randf_range(1.4, 1.9)
		var q := baixo.lerp(alto, 0.5) + sobe * (c * 0.35) + ao_longo * rng.randf_range(-1.5, 1.5)
		q.y = pe + desnivel * 0.15
		_por(copias, "cliff_wall_tall", q, sobe.rotated(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(c, h, h * 0.8), lado_base.darkened(rng.randf_range(0.15, 0.3)), cima_base, tinge, 0.6)
		contagem += 1
	# pé do paredão: degraus baixos meio enterrados, a rocha entra no chão (e na névoa) aos poucos
	for k in (2 if desnivel > 3.0 else 1):
		if k == 1 and rng.randf() < 0.4:
			continue
		var c2 := rng.randf_range(3.0, 5.5)
		var pp := baixo - sobe * rng.randf_range(0.6, 2.2) * (k + 1) + ao_longo * rng.randf_range(-1.5, 1.5)
		pp.y = main.relevo.altura(pp) - c2 * 0.08
		_por(copias, "cliff_low_ridge", pp, sobe.rotated(Vector3.UP, rng.randf_range(-0.5, 0.5)), Vector3(c2, c2 * rng.randf_range(0.2, 0.35), c2 * rng.randf_range(0.4, 0.6)), lado_base.darkened(rng.randf_range(0.0, 0.15)), cima_base, tinge, 0.7)
		contagem += 1


## Guarda uma cópia da peça com a base em `base`, com as costas viradas para `ez` (para dentro do
## morro) e com o tamanho `tam` (metros). custom = [tom do alto, quanto tingir] + quanto do alto.
func _por(copias: Dictionary, peca: String, base: Vector3, ez: Vector3, tam: Vector3, lado: Color, cima: Color, tinge: float, quanto: float) -> void:
	if not copias.has(peca):
		copias[peca] = []
	# eixo x refeito a partir de z: a base precisa ser destra, senão a peça sai espelhada e com as
	# faces do avesso (só se via o lado de dentro)
	var x := Vector3.UP.cross(ez).normalized()
	var b := Basis(x * tam.x, Vector3.UP * tam.y, ez.normalized() * tam.z)
	# a cor da instância leva o tom do lado (rgb) e quanto tingir (a)
	copias[peca].append([Transform3D(b, base), Color(lado.r, lado.g, lado.b, tinge), Color(cima.r, cima.g, cima.b, quanto)])


## Material de uma peça: a textura e o relevo (normal) dos modelos do usuário, fosco; nos biomas que
## pedem, a rocha é tingida (lados na cor da instância, alto na cor guardada no custom).
static func material_de(peca: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader_pedra()
	var malha: Mesh = _malha(peca)[0]
	var base := malha.surface_get_material(0) as BaseMaterial3D
	m.set_shader_parameter("textura", base.albedo_texture if base != null else null)
	m.set_shader_parameter("relevo", base.normal_texture if base != null else null)
	m.set_shader_parameter("tem_relevo", base != null and base.normal_texture != null)
	m.set_shader_parameter("media", float(PECAS.get(peca, 0.36)))
	return m


static func _shader_pedra() -> Shader:
	if _shader != null:
		return _shader
	_shader = Shader.new()
	_shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/fosco.gdshaderinc"
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool tem_relevo = true;
uniform float media = 0.36;
uniform float forca_relevo = 1.0;
varying vec3 cima;
varying float quanto;
varying float alto;
varying float tinge;
void vertex() {
	cima = INSTANCE_CUSTOM.rgb;
	quanto = INSTANCE_CUSTOM.a;
	tinge = COLOR.a;
	// normal no mundo (com a escala desigual da peça): para saber o que está virado para cima
	alto = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}
void fragment() {
	vec3 t = texture(textura, UV).rgb;
	float luz = clamp(dot(t, vec3(0.3, 0.59, 0.11)) / media, 0.35, 1.6);
	float topo = smoothstep(0.45, 0.8, alto) * quanto;
	vec3 tingida = mix(COLOR.rgb, cima, topo) * luz;
	vec3 alb = mix(t, tingida, tinge);
	if (tem_relevo) {
		NORMAL_MAP = texture(relevo, UV).rgb;
		NORMAL_MAP_DEPTH = forca_relevo;
	}
	// acabamento fosco (arte_fosca.gd): manchas de tom pelo mundo, fissuras, escuro no pé;
	// a cobertura por cima já vem do bioma (cima/quanto), então aqui fica fraca
	vec3 mundo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 nm = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float rug;
	float esp;
	fosco_superficie(mundo, nm, 1.0, 0.25, 1.0, alb, rug, esp);
	alb *= fosco_base(mundo, 1.0);
	ALBEDO = alb;
	ROUGHNESS = max(rug, 0.9);
	SPECULAR = esp;
}
"""
	return _shader
