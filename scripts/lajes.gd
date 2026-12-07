## Paredões de laje empilhada nos desníveis: onde o chão sobe de repente (beira da chapada da vila,
## lados das pontes, degraus da Pedreira, mesas do Cânion, beira das regiões), lajes de pedra chatas,
## uma sobre a outra, seguem a curva de nível. O alto de cada laje leva a cor do bioma (musgo, cinza,
## neve) e os lados ficam em pedra. Só cenário: a colisão continua sendo a do relevo.
## Tudo é decidido pela semente do mapa (o mesmo para anfitrião e convidado).
extends RefCounted

const Util = preload("res://scripts/util.gd")

## Espaço entre as pilhas (metros) e quanto o chão precisa subir por metro para virar paredão.
const PASSO := 2.4
const INCLINACAO := 0.62
## Desnível mínimo (metros) em volta do ponto para valer um paredão.
const DESNIVEL := 1.5
## Tamanho dos blocos de malha (para o motor não desenhar o que está fora da tela).
const BLOCO := 64.0

## Cores por bioma: [pedra do lado, alto da laje].
const CORES := {
	"vila": [Color(0.46, 0.46, 0.45), Color(0.36, 0.5, 0.22)],
	"campina": [Color(0.48, 0.47, 0.45), Color(0.42, 0.55, 0.22)],
	"bosque": [Color(0.42, 0.43, 0.41), Color(0.26, 0.42, 0.19)],
	"pedreira": [Color(0.52, 0.48, 0.43), Color(0.55, 0.5, 0.38)],
	"salinas": [Color(0.7, 0.67, 0.62), Color(0.86, 0.84, 0.78)],
	"canion": [Color(0.66, 0.46, 0.34), Color(0.72, 0.55, 0.38)],
	"cinzas": [Color(0.3, 0.28, 0.28), Color(0.42, 0.38, 0.36)],
	"gelo": [Color(0.6, 0.64, 0.7), Color(0.9, 0.94, 0.98)],
	"charco": [Color(0.38, 0.4, 0.36), Color(0.3, 0.4, 0.22)],
}

var main
var contagem := 0
var _centro := Vector3.ZERO
static var _material: StandardMaterial3D


## Monta os paredões debaixo de `pai`. Devolve quantas lajes foram postas.
func montar(pai: Node3D, semente: int) -> int:
	var relevo = main.relevo
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:lajes" % semente)
	var blocos := {}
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
			if not blocos.has(chave):
				blocos[chave] = _novo_st()
			_pilha(blocos[chave], baixo, alto, sobe, pe, topo, _cores(alto), s)
		x += PASSO
	for chave in blocos:
		var st: SurfaceTool = blocos[chave]
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = material()
		mi.name = "Lajes_%d_%d" % [chave.x, chave.y]
		pai.add_child(mi)
	return contagem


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


func _novo_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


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


## Uma pilha de lajes do pé até o alto do desnível, seguindo a encosta (as de cima mais para dentro),
## cada uma um pouco torta e deslocada, como as camadas de um barranco de pedra.
func _pilha(st: SurfaceTool, baixo: Vector3, alto: Vector3, sobe: Vector3, pe: float, topo: float, cores: Array, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var ao_longo := Vector3(-sobe.z, 0, sobe.x)
	var y := pe - 0.6
	var i := 0
	var desvio := rng.randf_range(-0.4, 0.4)
	while y < topo - 0.05 and i < 22:
		# blocos de tamanhos bem diferentes (os de baixo mais grossos): parece rocha em camadas, não tábua
		var grosso := 1.0 + 0.6 * clampf(1.0 - float(i) / 6.0, 0.0, 1.0)
		var alt := rng.randf_range(0.36, 0.95) * grosso
		if y + alt > topo + 0.1:
			alt = maxf(topo + 0.1 - y, 0.22)
		var comp := rng.randf_range(1.7, 4.6)
		var fundo := rng.randf_range(1.6, 2.6)
		var f := clampf((y + alt * 0.5 - pe) / maxf(topo - pe, 0.1), 0.0, 1.0)
		# a frente da laje fica na linha da encosta; o corpo entra no morro
		var frente: Vector3 = baixo.lerp(alto, f)
		var centro := frente + sobe * (fundo * 0.5 - 0.35 + rng.randf_range(-0.3, 0.3)) + ao_longo * (desvio + rng.randf_range(-0.7, 0.7))
		centro.y = y + alt * 0.5
		var giro := rng.randf_range(-0.22, 0.22)
		var lado := (cores[0] as Color).darkened(rng.randf_range(0.04, 0.3))
		var cima: Color = (cores[1] as Color).darkened(rng.randf_range(0.0, 0.12))
		# a laje do alto mostra a cor do chão; as de baixo, um pouco de musgo
		var topo_cor := cima if y + alt >= topo - 0.25 else lado.lerp(cima, 0.3)
		_laje(st, centro, ao_longo.rotated(Vector3.UP, giro), sobe.rotated(Vector3.UP, giro), Vector3(comp, alt, fundo), lado, topo_cor, rng)
		y += alt
		i += 1
		contagem += 1


## Uma laje: caixa com o alto um pouco chanfrado (cantos de cima puxados para dentro).
func _laje(st: SurfaceTool, c: Vector3, ex: Vector3, ez: Vector3, tam: Vector3, lado: Color, cima: Color, rng: RandomNumberGenerator) -> void:
	_centro = c
	var hx := tam.x * 0.5
	var hy := tam.y * 0.5
	var hz := tam.z * 0.5
	var ch := minf(0.26, hy * 0.6)
	# cantos de baixo e de cima (os de cima recolhidos pelo chanfro, cada um com um tremido)
	var b: Array = []
	var t: Array = []
	for k in 4:
		var sx := -1.0 if k == 0 or k == 3 else 1.0
		var sz := -1.0 if k < 2 else 1.0
		b.append(c + ex * sx * hx + ez * sz * hz - Vector3(0, hy, 0))
		var tx := hx - ch + rng.randf_range(-0.12, 0.05)
		var tz := hz - ch + rng.randf_range(-0.12, 0.05)
		t.append(c + ex * sx * tx + ez * sz * tz + Vector3(0, hy + rng.randf_range(-0.06, 0.04), 0))
	# meio-anel do chanfro: na altura hy - ch, sem recolher
	var m: Array = []
	for k in 4:
		var sx := -1.0 if k == 0 or k == 3 else 1.0
		var sz := -1.0 if k < 2 else 1.0
		m.append(c + ex * sx * hx + ez * sz * hz + Vector3(0, hy - ch, 0))
	# lados (de baixo até o chanfro) e chanfro (até o alto)
	for k in 4:
		var k2 := (k + 1) % 4
		_quad(st, b[k], b[k2], m[k2], m[k], lado)
		_quad(st, m[k], m[k2], t[k2], t[k], lado.lerp(cima, 0.55))
	_quad(st, t[0], t[1], t[2], t[3], cima)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color) -> void:
	# normal para fora da laje; a ordem dos vértices segue a da Godot (cruz contra a normal)
	var n := (b - a).cross(d - a).normalized()
	if n.dot((a + b + c + d) * 0.25 - _centro) < 0.0:
		n = -n
	var tri := [a, b, c, a, c, d]
	if (b - a).cross(c - a).dot(n) > 0.0:
		tri = [a, c, b, a, d, c]
	st.set_color(cor)
	st.set_normal(n)
	for v in tri:
		st.add_vertex(v)


static func material() -> StandardMaterial3D:
	if _material != null:
		return _material
	_material = StandardMaterial3D.new()
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 1.0
	# granulado de pedra em projeção triplanar: tira o aspecto de placa lisa
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_CELLULAR
	ruido.frequency = 0.05
	ruido.fractal_type = FastNoiseLite.FRACTAL_FBM
	ruido.fractal_octaves = 3
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = ruido
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.6, 0.58))
	g.set_color(1, Color(1.08, 1.06, 1.04))
	t.color_ramp = g
	_material.albedo_texture = t
	_material.uv1_triplanar = true
	_material.uv1_scale = Vector3(0.35, 0.35, 0.35)
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _material
