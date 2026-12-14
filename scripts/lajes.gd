## Paredões de pedra empilhada nos desníveis: onde o chão sobe de repente (beira da chapada da vila,
## lados das pontes, degraus da Pedreira, mesas do Cânion, beira das regiões), pedras do Tripo (lote 5:
## lajes, blocos, quinas, pedras redondas e cascalho), uma sobre a outra, seguem a curva de nível.
## O alto de cada pedra leva a cor do bioma (musgo, cinza, neve) e os lados ficam em pedra, tingidos
## por bioma num shader. Só cenário: a colisão continua sendo a do relevo.
## Tudo é decidido pela semente do mapa (o mesmo para anfitrião e convidado).
extends RefCounted

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

## As pedras do lote 5 (assets/modelos/tripo/rel_*.glb) e o tom médio da textura de cada uma
## (o shader divide por ele, para todas ficarem com o mesmo brilho depois de tingidas).
const PECAS := {"rel_laje_a": 0.32, "rel_laje_b": 0.335, "rel_bloco": 0.36, "rel_canto": 0.265,
	"rel_pedra_media": 0.43, "rel_cascalho": 0.3}
## Até onde (metros, do centro do bloco) cada bloco mostra a pedra inteira; dali até LONGE, a versão leve.
const PERTO := 75.0
const LONGE := 170.0
const TRIS_LONGE := 900

## Espaço entre as pilhas (metros) e quanto o chão precisa subir por metro para virar paredão.
const PASSO := 2.4
const INCLINACAO := 0.62
## Desnível mínimo (metros) em volta do ponto para valer um paredão.
const DESNIVEL := 1.5
## Tamanho dos blocos de malha (para o motor não desenhar o que está fora da tela).
const BLOCO := 32.0

## Cores por bioma: [pedra do lado, alto da laje].
const CORES := {
	"vila": [Color(0.46, 0.46, 0.45), Color(0.36, 0.44, 0.27)],
	"campina": [Color(0.48, 0.47, 0.45), Color(0.38, 0.46, 0.26)],
	"bosque": [Color(0.42, 0.43, 0.41), Color(0.27, 0.38, 0.21)],
	"pedreira": [Color(0.52, 0.48, 0.43), Color(0.55, 0.5, 0.38)],
	"salinas": [Color(0.7, 0.67, 0.62), Color(0.86, 0.84, 0.78)],
	"canion": [Color(0.66, 0.46, 0.34), Color(0.72, 0.55, 0.38)],
	"cinzas": [Color(0.3, 0.28, 0.28), Color(0.42, 0.38, 0.36)],
	"gelo": [Color(0.6, 0.64, 0.7), Color(0.9, 0.94, 0.98)],
	"charco": [Color(0.38, 0.4, 0.36), Color(0.3, 0.4, 0.22)],
}

var main
var contagem := 0
## Algumas pilhas, para fotos e testes: [alto da encosta, direção que sobe, desnível].
var pontos: Array = []
## Cópias por bloco e por pedra: {Vector2i: {peça: [[Transform3D, cor do lado, cor do alto], ...]}}
var _copias := {}
static var _shader: Shader
## Por peça: [malha, malha leve, transform que leva a malha para uma caixa de 1 m com a base no chão]
static var _malhas := {}


## Monta os paredões debaixo de `pai`. Devolve quantas lajes foram postas.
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
			# uma pilha por pedaço da beira de cima (as amostras da mesma encosta caem no mesmo lugar)
			var cel := Vector2i(floori(alto.x / PASSO), floori(alto.z / PASSO))
			if feitos.has(cel):
				continue
			feitos[cel] = true
			if main.em_lago(alto, 1.5) or main.dist_trilha(alto) < main.LARGURA_TRILHA * 0.5 + 0.8:
				continue
			if relevo.vulcao != Vector3.ZERO and Util.flat_dist(p, relevo.vulcao) < 62.0:
				continue
			var chave := Vector2i(floori(alto.x / BLOCO), floori(alto.z / BLOCO))
			if not _copias.has(chave):
				_copias[chave] = {}
			_pilha(_copias[chave], baixo, alto, sobe, pe, topo, _cores(alto), s)
			pontos.append([alto, sobe, topo - pe])
		x += PASSO
	for chave in _copias:
		for peca in _copias[chave]:
			_multi(pai, "Pedras_%d_%d_%s" % [chave.x, chave.y, peca], peca, _copias[chave][peca])
	_copias.clear()
	return contagem


## Dois MultiMesh por bloco e por pedra: a pedra inteira de perto e a versão leve até LONGE.
func _multi(pai: Node3D, nome: String, peca: String, lista: Array) -> void:
	var m: Array = _malha(peca)
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = m[k]
		mm.instance_count = lista.size()
		for i in lista.size():
			mm.set_instance_transform(i, (lista[i][0] as Transform3D) * (m[2] as Transform3D))
			mm.set_instance_color(i, lista[i][1])
			mm.set_instance_custom_data(i, lista[i][2])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = nome + ("_perto" if k == 0 else "_longe")
		mmi.multimesh = mm
		mmi.material_override = material_de(peca)
		if k == 0:
			mmi.visibility_range_end = PERTO
			mmi.visibility_range_end_margin = 6.0
		else:
			mmi.visibility_range_begin = PERTO
			mmi.visibility_range_begin_margin = 6.0
			mmi.visibility_range_end = LONGE
			mmi.visibility_range_end_margin = 15.0
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		pai.add_child(mmi)


## A malha da pedra (juntando os nós do .glb), a versão leve e o transform que a põe numa caixa
## de 1 × 1 × 1 m, centrada em x/z e com a base em y = 0.
static func _malha(peca: String) -> Array:
	if _malhas.has(peca):
		return _malhas[peca]
	var tmp: Node3D = Modelos.cena("tripo/" + peca).instantiate()
	var lista: Array = []
	Modelos._juntar_malhas(tmp, Transform3D.IDENTITY, lista)
	tmp.free()
	var malha: Mesh = lista[0][0]
	var t: Transform3D = lista[0][1]
	var caixa: AABB = t * malha.get_aabb()
	var esc := Vector3(1.0 / maxf(caixa.size.x, 0.01), 1.0 / maxf(caixa.size.y, 0.01), 1.0 / maxf(caixa.size.z, 0.01))
	var centro := Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
	var norm := Transform3D(Basis.from_scale(esc), -centro * esc) * t
	_malhas[peca] = [malha, Modelos.leve(malha, TRIS_LONGE), norm]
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


## Uma pilha de pedras do pé até o alto do desnível, seguindo a encosta (as de cima mais para dentro),
## cada uma um pouco torta e deslocada, como as camadas de um barranco de pedra: um bloco ou laje
## grossa no pé (com pedras soltas e cascalho na frente), lajes e quinas no meio e uma laje no alto.
func _pilha(copias: Dictionary, baixo: Vector3, alto: Vector3, sobe: Vector3, pe: float, topo: float, cores: Array, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var ao_longo := Vector3(-sobe.z, 0, sobe.x)
	var y := pe - 0.5
	var i := 0
	var desvio := rng.randf_range(-0.4, 0.4)
	var lado_base := cores[0] as Color
	var cima_base := cores[1] as Color
	# cada pilha num tamanho (as vizinhas não saem iguais) e com peças compridas que encostam nas
	# do lado: o paredão fica contínuo em vez de colunas soltas
	var esc := rng.randf_range(0.85, 1.3)
	while y < topo - 0.05 and i < 16:
		var grosso := 1.0 + 0.5 * clampf(1.0 - float(i) / 5.0, 0.0, 1.0)
		var alt := rng.randf_range(0.5, 1.15) * grosso
		var ultima := y + alt >= topo - 0.15
		if y + alt > topo + 0.15:
			alt = maxf(topo + 0.15 - y, 0.3)
		var peca := "rel_laje_a"
		var comp := rng.randf_range(3.2, 5.4) * esc
		var fundo := rng.randf_range(2.4, 3.6) * esc
		if i == 0:
			peca = "rel_bloco" if topo - pe > 3.0 and rng.randf() < 0.6 else "rel_laje_b"
		elif ultima:
			peca = "rel_laje_a" if rng.randf() < 0.7 else "rel_laje_b"
		elif alt > 1.05:
			peca = "rel_bloco"
		else:
			var r := rng.randf()
			peca = "rel_laje_a" if r < 0.4 else ("rel_laje_b" if r < 0.8 else "rel_canto")
		if peca == "rel_bloco":
			# bloco alto: mais estreito, quase da largura da altura
			comp = maxf(alt * rng.randf_range(1.2, 1.8), 2.6) * esc
			fundo = comp * rng.randf_range(0.9, 1.2)
		elif peca == "rel_canto":
			comp = rng.randf_range(1.6, 2.6)
			fundo = comp * rng.randf_range(0.8, 1.0)
		var f := clampf((y + alt * 0.5 - pe) / maxf(topo - pe, 0.1), 0.0, 1.0)
		var frente: Vector3 = baixo.lerp(alto, f)
		# a frente da pedra fica um pouco para fora da linha da encosta; o corpo entra no morro
		var base := frente + sobe * (fundo * 0.4 - 0.35 + rng.randf_range(-0.2, 0.2)) + ao_longo * (desvio + rng.randf_range(-0.45, 0.45))
		base.y = y
		var giro := rng.randf_range(-0.14, 0.14) + (PI if rng.randf() < 0.5 else 0.0)
		var lado := lado_base.darkened(rng.randf_range(0.0, 0.22))
		var cima := cima_base.darkened(rng.randf_range(0.0, 0.12))
		# a pedra do alto mostra a cor do chão inteira; as de baixo, um pouco de musgo
		var quanto := 1.0 if ultima else 0.35
		_por(copias, peca, base, ao_longo.rotated(Vector3.UP, giro), sobe.rotated(Vector3.UP, giro), Vector3(comp, alt, fundo), lado, cima, quanto)
		y += alt * rng.randf_range(0.82, 0.95)
		i += 1
		contagem += 1
	# bloco grande encaixado atrás das lajes (meio enterrado no morro): tapa o chão liso que aparecia
	# entre uma pilha e outra
	if topo - pe > 2.2 and rng.randf() < 0.45:
		var h := (topo - pe) * rng.randf_range(0.45, 0.65)
		var c := rng.randf_range(4.0, 6.5) * esc
		var q := baixo.lerp(alto, 0.45) + sobe * (c * 0.55) + ao_longo * rng.randf_range(-1.0, 1.0)
		q.y = pe + (topo - pe) * 0.25
		_por(copias, "rel_bloco", q, ao_longo, sobe.rotated(Vector3.UP, rng.randf_range(-0.2, 0.2)), Vector3(c, h, c * 0.9), lado_base.darkened(rng.randf_range(0.25, 0.4)), cima_base.darkened(0.15), 0.6)
		contagem += 1
	# pé do paredão: pedra solta e cascalho na frente
	for k in 2:
		if rng.randf() < (0.5 if k == 0 else 0.4):
			var peca := "rel_pedra_media" if k == 0 else "rel_cascalho"
			var d := rng.randf_range(1.0, 2.0) if k == 0 else rng.randf_range(0.9, 1.5)
			var p := baixo - sobe * rng.randf_range(0.2, 0.9) + ao_longo * rng.randf_range(-1.2, 1.2)
			p.y = main.relevo.altura(p) - 0.1
			var g := rng.randf() * TAU
			var tam := Vector3(d, d * (0.6 if k == 0 else 0.33), d * rng.randf_range(0.8, 1.0))
			_por(copias, peca, p, Vector3.RIGHT.rotated(Vector3.UP, g), Vector3.BACK.rotated(Vector3.UP, g), tam, lado_base.darkened(rng.randf_range(0.0, 0.2)), cima_base, 0.5)
			contagem += 1


## Guarda uma cópia da pedra com a base em `base`, virada para `ez` e com o tamanho `tam` (metros).
func _por(copias: Dictionary, peca: String, base: Vector3, _ex: Vector3, ez: Vector3, tam: Vector3, lado: Color, cima: Color, quanto: float) -> void:
	if not copias.has(peca):
		copias[peca] = []
	# eixo x refeito a partir de z: a base precisa ser destra, senão a pedra sai espelhada e com as
	# faces do avesso (só se via o lado de dentro)
	var x := Vector3.UP.cross(ez).normalized()
	var b := Basis(x * tam.x, Vector3.UP * tam.y, ez.normalized() * tam.z)
	copias[peca].append([Transform3D(b, base), lado, Color(cima.r, cima.g, cima.b, quanto)])


## Material de uma pedra: a textura do Tripo vira só luz e sombra (dividida pelo tom médio), e a cor
## vem do bioma: lados na cor da instância, alto (faces viradas para cima) na cor guardada no custom.
static func material_de(peca: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader_pedra()
	var malha: Mesh = _malha(peca)[0]
	var base := malha.surface_get_material(0) as BaseMaterial3D
	m.set_shader_parameter("textura", base.albedo_texture if base != null else null)
	m.set_shader_parameter("media", float(PECAS.get(peca, 0.33)))
	return m


static func _shader_pedra() -> Shader:
	if _shader != null:
		return _shader
	_shader = Shader.new()
	_shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/fosco.gdshaderinc"
uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform float media = 0.33;
varying vec3 cima;
varying float quanto;
varying float alto;
void vertex() {
	cima = INSTANCE_CUSTOM.rgb;
	quanto = INSTANCE_CUSTOM.a;
	// normal no mundo (com a escala desigual da pedra): para saber o que está virado para cima
	alto = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}
void fragment() {
	vec3 t = texture(textura, UV).rgb;
	float luz = clamp(dot(t, vec3(0.3, 0.59, 0.11)) / media, 0.35, 1.6);
	float topo = smoothstep(0.45, 0.8, alto) * quanto;
	vec3 alb = mix(COLOR.rgb, cima, topo) * luz;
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
