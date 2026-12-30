## Vila no estilo da arte conceitual (arte-mapa/conceito_vila.png), só com peças CC0 do jogo e formas
## simples: praça calçada em volta do patamar do Sino-Brasa, ruas de pedra dos portões até a praça,
## casas de pedra e reboco com telhado de terracota em volta da praça, torres de pedra com braseiro na
## muralha e, no portão principal, uma estrada calçada com mureta, tochas e névoa rasteira.
## É tudo cenário: não muda regra nenhuma. As casas desviam sozinhas de tudo o que já tem lugar
## (forja, altar, mercadores, moradores resgatados, bases de torre...).
extends Node3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Visual = preload("res://scripts/visual.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const PocoVila = preload("res://scripts/poco_vila.gd")
const PlantaVila = preload("res://scripts/planta_vila.gd")
const ChaoScript = preload("res://scripts/chao.gd")
const Casas = preload("res://scripts/casas.gd")
const Muralha = preload("res://scripts/muralha.gd")
## Triângulos de cada casa e banca do Tripo (os originais têm ~24 mil).
const TRIS_CASA := 12500  # com 6 mil as telhas ficavam amassadas na câmera do jogo
const TRIS_BANCA := 4000

const PRACA_RAIO := 9.5
## Chão calçado em volta do poço.
const LARGO_RAIO := 3.0
## Portão principal: o do Bosque Alto (índice 0 em AREAS, 45°), o que fica de frente para a câmera.
const PORTAO_PRINCIPAL := 0
## Estrada calçada do portão principal: até onde vai, a partir do centro.
const ESTRADA_FIM := 56.0
const ESTRADA_LARGURA := 4.8
## Vão livre (m) entre a torre do portão e a ponta de cada muro baixo da estrada: passa-se por ele para o gramado de fora.
const VAO_DO_PORTAO := 2.2
## Arco de ruína (ruined_stone_arch) da ponte principal: largura e altura (m). O vão livre é 30% da
## largura no pé (os pilares do modelo são grossos): passagem de ~2,3 m, os pés por cima do muro.
## Antes 10 × 6 m: grande demais perto do personagem (1,8 m); agora ~2,4 vezes a altura dele.
const ARCO_LARGURA := 7.6
const ARCO_ALTURA := 4.4
const ARCO_VAO := 0.3
## Tinta que tira o tom pêssego do kit de castelo e deixa a pedra cinza-quente da arte.
const TINTA_PEDRA := Color(0.58, 0.68, 0.86)
const MADEIRA := Color(0.34, 0.22, 0.13)

## Onde podem ficar as casas: [ângulo em graus, distância do centro, tipo]. Ficam junto da muralha, no meio
## dos quatro setores entre os portões (que estão nas diagonais): o corredor de 7 m de cada lado do eixo dos
## portões fica livre, porque os colossos passam por ele. As que caem em cima de algo são puladas.
const LUGARES := [
	[278.3, 20.8, "dupla"], [261.7, 20.8, "pequena"],
	[351.7, 20.8, "dupla"], [8.3, 20.8, "pequena"],
	[188.7, 20.8, "pequena"], [171.3, 20.8, "dupla"],
	[90, 20.6, "comprida"],
]
## Medidas da casa do Tripo (vil_casa_<tipo>.glb): largura e fundo da planta, altura do telhado.
const TIPOS := {
	"pequena": {"largura": 4.4, "fundo": 4.0, "altura": 3.65},
	"dupla": {"largura": 4.8, "fundo": 4.55, "altura": 4.35},
	"comprida": {"largura": 6.2, "fundo": 3.6, "altura": 2.85},
}
## Bancas de feira, duas no setor do norte e duas no do leste (o sul é do poço, da Serraria e da Pedreira).
const BANCAS := [[270.0, 16.5], [0.0, 17.0], [253.7, 16.4], [343.0, 16.7]]

var main
var casas: Array = []  # [{"pos", "giro", "tipo"}]
## Poço com os baldes (poco_vila.gd).
var poco: PocoVila
var _nevoa: Array = []  # [{"no", "base", "fase", "alfa"}]
var _t := 0.0
static var _mats_calcada := {}
static var _textura_calcada: Texture2D
## Caixa de cada peça de ruína (.glb do usuário), para pôr com a base no chão e no tamanho em metros.
static var _caixas := {}


func dir_principal() -> Vector3:
	var a := deg_to_rad(float(main.AREAS[PORTAO_PRINCIPAL]["angulo"]))
	return Vector3(cos(a), 0, sin(a))


## Monta tudo. Chamado depois da muralha e antes dos recursos e do cenário (que desviam das casas).
func montar() -> void:
	_calcamento()
	_poco()
	_escolher_casas()
	for c in casas:
		_casa(c["pos"], c["giro"], c["tipo"], casas.find(c))
	_bancas()
	_torres_da_muralha()
	for i in main.AREAS.size():
		var g := deg_to_rad(float(main.AREAS[i]["angulo"]))
		_estrada(Vector3(cos(g), 0, sin(g)), i)
	_nevoa_do_portao()


## Pontos que o resto do cenário (e os moradores) deve evitar: o meio e os cantos de cada casa e banca.
func pontos_ocupados() -> Array:
	var r: Array = [PocoVila.POS, PocoVila.POS + Vector3(1.6, 0, 0.8), PocoVila.POS + Vector3(-1.6, 0, 0.8)]
	for c in casas:
		var p: Vector3 = c["pos"]
		r.append(p)
		if c["tipo"] != "banca":
			var t: Dictionary = TIPOS[c["tipo"]]
			var b := Basis(Vector3.UP, float(c["giro"]))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					r.append(p + b * Vector3(sx * float(t["largura"]) * 0.32, 0, sz * float(t["fundo"]) * 0.32))
	return r


## Meia largura de uma casa ou banca (o maior lado da planta).
func raio_de(c: Dictionary) -> float:
	if String(c["tipo"]) == "banca":
		return 1.3
	var t: Dictionary = TIPOS[c["tipo"]]
	return maxf(float(t["largura"]), float(t["fundo"])) * 0.5


## Se o ponto está numa das ruas de pedra que vão dos portões até a praça, ou no largo do poço.
func na_rua(pos: Vector3, folga: float) -> bool:
	if Util.flat_dist(pos, PocoVila.POS) < LARGO_RAIO + folga - 1.9 or (absf(pos.x) < folga - 0.6 and pos.z > 0.0 and pos.z < PocoVila.POS.z):
		return true
	for ar in main.AREAS:
		var g := deg_to_rad(float(ar["angulo"]))
		var dg := Vector3(cos(g), 0, sin(g))
		if dg.dot(pos) > 0.0 and absf(dg.cross(pos).y) < folga:
			return true
	return false


# ---------------------------------------------------------------- chão

## Calçamento de pedra irregular (assets/texturas/chao/calcamento_pedra.jpg) no shader
## shaders/cobble_paving_painterly.gdshader: fosco, sem repetição, terra ocre nas juntas e musgo nas
## bordas. `forma`: 0 sem borda, 1 faixa (bordas em ±meia em z local), 2 disco (borda no raio meia), 3 piso da
## vila (a borda vem na malha, de _calcamento).
## Cada forma/largura tem o seu material (as bordas mudam); os ajustes de cor e escala são os mesmos.
static func material_calcada(forma: int = 0, meia: float = 0.0) -> ShaderMaterial:
	var chave := "%d:%.2f" % [forma, meia]
	if _mats_calcada.has(chave):
		return _mats_calcada[chave]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/cobble_paving_painterly.gdshader")
	if _textura_calcada == null:
		_textura_calcada = ChaoScript.com_mipmaps("res://assets/texturas/chao/calcamento_pedra.jpg")
	m.set_shader_parameter("textura", _textura_calcada)
	m.set_shader_parameter("forma_borda", forma)
	m.set_shader_parameter("meia_largura", meia)
	if forma == 3:
		m.set_shader_parameter("forca_contato", 0.0)  # não há mureta na beira: a faixa escura parecia riscada a régua
	# a textura puxa para o rosa com a luz quente do fim de tarde: pedra mais cinza e terrosa
	m.set_shader_parameter("tingir_pedra", 0.5)
	_mats_calcada[chave] = m
	return m


## Largo de pedra antiga para o meio do mapa (debaixo dos portais): deitado no relevo, com a beira de pedras
## inteiras, umas mais para fora que as outras. `altura` = main.relevo.altura_malha (a do chão que se vê). O nó `n`
## já tem de estar no lugar.
static func largo_no_relevo(n: Node3D, raio: float, altura: Callable) -> MeshInstance3D:
	const GOMO := 6  # pontos na beira de cada pedra
	const PASSO := 0.3  # malha fina: o relevo tem quinas a cada 2 m, e elas furariam uma malha larga
	const GROSSO := 0.035
	const DENTRO := 0.84  # até onde as voltas são redondas (fração do raio)
	var c := n.global_position
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(int(c.x), int(c.z)))
	var f1 := rng.randf() * TAU
	var f2 := rng.randf() * TAU
	# x = ângulo, y = raio da beira ali: gomos redondos de 35 a 70 cm em volta de um disco meio torto
	var beira := PackedVector2Array()
	var a := 0.0
	while a < TAU - 0.001:
		var larg := rng.randf_range(0.35, 0.7) / raio
		if TAU - a - larg < 0.35 / raio:
			larg = TAU - a
		var m := a + larg * 0.5
		var base := raio * (0.95 + 0.035 * sin(m * 2.0 + f1) + 0.025 * sin(m * 5.0 + f2)) + rng.randf_range(-0.16, 0.08)
		for i in GOMO:
			var u := (float(i) + 0.5) / float(GOMO)
			beira.append(Vector2(a + larg * u, base + 0.13 * sqrt(sin(PI * u))))
		a += larg
	var nb := beira.size()
	var voltas := ceili(raio * DENTRO / PASSO) + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in voltas + 3:
		for b in beira:
			# de dentro para fora: as voltas redondas, uma no meio do caminho, a beira e a saia, que entra no chão
			var r: float = raio * DENTRO * minf(float(k) / float(voltas - 1), 1.0)
			if k >= voltas:
				r = [lerpf(r, b.y, 0.5), b.y, b.y + 0.05][k - voltas]
			var p := Vector3(cos(b.x) * r, 0, sin(b.x) * r)
			p.y = float(altura.call(c + p)) - c.y + (GROSSO if k < voltas + 2 else -0.15)
			st.add_vertex(p)
	for k in voltas + 2:
		for i in nb:
			var de := k * nb + i
			var ate := k * nb + (i + 1) % nb
			for v in [de, de + nb, ate + nb, de, ate + nb, ate]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Largo"
	mi.mesh = st.commit()
	mi.material_override = material_calcada(2, raio)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	mi.global_rotation = Vector3.ZERO  # os vértices já estão no rumo do mundo
	return mi


## O calçamento é só desenho: pisa-se no relevo (altura 0). Fica rente a ele, senão os pés aparecem
## enterrados na pedra (tests/pes_calcamento.tscn mede).
const TOPO_PISO := 0.02
const TOPO_PONTE := 0.012
## Meia largura das ruas dos portões e do caminho do poço, e o raio da quina onde elas se emendam (m).
const RUA_MEIA := 1.7
const CAMINHO_MEIA := 1.2
const QUINA := 1.0
## Malha do piso, em quadrados de PISO_CELULA m. A até PISO_BEIRA m da beira as pedras podem faltar e a terra delas
## avança até PISO_FORA m na grama (calcada_beira.gdshader); dali para dentro o piso é inteiro e opaco.
const PISO_CELULA := 0.5
const PISO_BEIRA := 1.25
const PISO_FORA := 1.4
## Terreiro de terra batida debaixo da Serraria e da Pedreira.
const TERREIRO_RAIO := 2.5


## Praça, ruas dos portões, caminho e largo do poço numa peça só: a beira corre contínua de um para o outro. Leva
## também a terra batida das produtoras, que se desfaz na grama do mesmo jeito.
func _calcamento() -> void:
	var trechos: Array = [[PocoVila.POS.normalized(), CAMINHO_MEIA, PocoVila.POS.length()]]  # [direção, meia largura, até onde]
	for ar in main.AREAS:
		var a := deg_to_rad(float(ar["angulo"]))
		trechos.append([Vector3(cos(a), 0, sin(a)), RUA_MEIA, main.MURO_RAIO + 1.0])
	var meio := ceili((main.MURO_RAIO + 1.0 + PISO_FORA) / PISO_CELULA)
	var lado := meio * 2 + 1
	var dentro := PackedFloat32Array()
	var terra := PackedFloat32Array()
	dentro.resize(lado * lado)
	terra.resize(lado * lado)
	for j in lado:
		for i in lado:
			var p := Vector3(i - meio, 0, j - meio) * PISO_CELULA
			dentro[j * lado + i] = _no_piso(p, trechos)
			terra[j * lado + i] = TERREIRO_RAIO - minf(Util.flat_dist(p, PlantaVila.PRODUTORAS["serraria"]), Util.flat_dist(p, PlantaVila.PRODUTORAS["pedreira"]))
	var malha := ArrayMesh.new()
	for beira in [false, true]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var feitos := {}
		for j in range(1, lado - 2):
			for i in range(1, lado - 2):
				var k := j * lado + i
				var menor := minf(minf(dentro[k], dentro[k + 1]), minf(dentro[k + lado], dentro[k + lado + 1]))
				var maior := maxf(maxf(dentro[k], dentro[k + 1]), maxf(dentro[k + lado], dentro[k + lado + 1]))
				var barro := maxf(maxf(terra[k], terra[k + 1]), maxf(terra[k + lado], terra[k + lado + 1]))
				if maxf(maior, barro) < -PISO_FORA or (menor < PISO_BEIRA) != beira:
					continue
				for q in [k, k + 1, k + lado, k + 1, k + lado + 1, k + lado]:
					if not feitos.has(q):
						feitos[q] = feitos.size()
						st.set_normal(Vector3.UP)
						st.set_uv(Vector2(dentro[q], terra[q]))
						st.set_uv2(Vector2(dentro[q + 1] - dentro[q - 1], dentro[q + lado] - dentro[q - lado]) / (2.0 * PISO_CELULA))
						st.add_vertex(Vector3((q % lado - meio) * PISO_CELULA, TOPO_PISO, (q / lado - meio) * PISO_CELULA))
					st.add_index(feitos[q])
		st.set_material(_material_beira() if beira else material_calcada(3))
		st.commit(malha)
	var piso := MeshInstance3D.new()
	piso.name = "Calcamento"
	piso.mesh = malha
	piso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piso)
	_pedras_soltas(trechos)


## Pedras que se soltaram do calçamento, meio enterradas na terra da beira, de uma a três juntas (as mesmas peças
## das estradas). Sorteio próprio: o do mapa não pode mudar.
func _pedras_soltas(trechos: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2712
	var postas := {"a": [], "b": []}
	var lugares: Array = []
	var raio: float = main.MURO_RAIO - 1.5
	for k in 900:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * raio
		var giro := rng.randf() * TAU
		var tam := rng.randf_range(1.0, 1.6)
		var fora := -_no_piso(p, trechos)
		if fora < 0.05 or fora > 0.9 or PlantaVila.ocupado(p, 0.3):
			continue
		for i in 1 + k % 3:
			var q := p + Vector3(cos(giro + i * 2.4), 0, sin(giro + i * 2.4)) * 0.42 * i
			if _no_piso(q, trechos) > 0.0 or lugares.any(func(o): return Util.flat_dist(o, q) < 0.4):
				continue
			lugares.append(q)
			var e := tam * (1.0 - 0.2 * i)
			var base := Basis(Vector3(cos(giro), 0, sin(giro)), 0.04) * Basis(Vector3.UP, giro + i).scaled_local(Vector3(e, 1.0, e))
			postas["ab"[(k + i) % 2]].append(Transform3D(base, q + Vector3.DOWN * 0.01))
	for m in postas:
		# pedra tão baixa fica inteira no escuro que o acabamento fosco dá ao pé das coisas: a cor já desconta isso
		Modelos.multi(self, "tripo/est_calcamento_" + m, postas[m], Color(0.82, 0.90, 0.84), 250)


## Quantos metros o ponto está para dentro da beira do calçamento (negativo = fora).
static func _no_piso(p: Vector3, trechos: Array) -> float:
	var d := PRACA_RAIO - p.length()
	for t in trechos:
		var ao_longo := p.dot(t[0])
		if ao_longo > 0.0:
			d = _emendar(d, minf(float(t[1]) - absf(p.cross(t[0]).y), float(t[2]) - ao_longo))
	return _emendar(d, LARGO_RAIO - Util.flat_dist(p, PocoVila.POS))


static func _emendar(a: float, b: float) -> float:
	var h := maxf(QUINA - absf(a - b), 0.0)
	return maxf(a, b) + h * h / (4.0 * QUINA)


## A mesma pedra da praça, com a beira que se desfaz na grama.
static func _material_beira() -> ShaderMaterial:
	var m: ShaderMaterial = material_calcada(3).duplicate()
	m.shader = preload("res://shaders/calcada_beira.gdshader")
	m.set_shader_parameter("pedras", ChaoScript.com_mipmaps("res://assets/texturas/chao/calcamento_pedras.png"))
	m.render_priority = -19  # logo depois das estradas (-20), antes de sombras de contato, pegadas e avisos
	return m


## Poço no largo ao sul.
func _poco() -> void:
	poco = PocoVila.new()
	add_child(poco)
	poco.montar()


## Caminho de terra com lajes soltas entre dois pontos (mesma malha/shader das trilhas: UV.x = distância
## do meio, UV.y = metros; COLOR = cor do bioma; CUSTOM0 = calçamento, ponta, tábuas, rachaduras).
func _caminho(de: Vector3, ate: Vector3, largura: float) -> MeshInstance3D:
	var d := ate - de
	d.y = 0.0
	var comp := d.length()
	var f := d / comp
	var l := Vector3(-f.z, 0, f.x)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var meia := largura * 0.5 + 0.4
	var nx := 8
	var ny := maxi(2, int(comp / 1.0))
	var y0 := TOPO_PONTE  # a vila (e a passarela) ficam na altura 0
	for j in ny:
		for i in nx:
			var quad := []
			for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				var x := lerpf(-meia, meia, float(i + c[0]) / nx)
				var t := comp * float(j + c[1]) / ny
				var p: Vector3 = de + f * t + l * x
				p.y = y0
				# as pontas afinam (a do portão fica sob o calçamento da vila)
				var ponta := minf((comp - t) / 4.0, 1.0)
				st.set_color(Color(0.42, 0.37, 0.31))
				st.set_custom(0, Color(0.75, ponta, 0.0, 0.0))
				st.set_uv(Vector2(x, t))
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: ShaderMaterial = (load("res://scripts/estrada.gd").material() as ShaderMaterial).duplicate()
	m.set_shader_parameter("largura", largura)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ---------------------------------------------------------------- casas

## Lugares fixos que as casas não podem cobrir: [posição, folga].
func _proibidos() -> Array:
	var r: Array = []
	for n in [main.forge, main.altar, main.ivo, main.nena, main.ilda, main.pipa, main.quadro, main.bau_vila]:
		r.append([n.global_position, 4.6])
	r.append([PlantaVila.QUADRO_PEDIDOS, 4.0])
	r.append([PlantaVila.FOGUEIRA, 4.0])
	for k in PlantaVila.PRODUTORAS:
		r.append([PlantaVila.PRODUTORAS[k], 4.2])
	if Casas.ATIVO:
		r.append([Casas.PRANCHETA_POS, 3.8])
	r.append([PocoVila.POS, 4.2])
	for p in PlantaVila.CANTOS_ABERTOS:
		r.append([p, 4.6])
	for p in PlantaVila.terreiro():
		r.append([p, 3.8])
	for k in main.resgates.PESSOAS:
		r.append([main.resgates.PESSOAS[k]["pos"], 4.2])
	for b in get_tree().get_nodes_in_group("bases_torre"):
		r.append([b.global_position, 4.0])
	for v in get_tree().get_nodes_in_group("vigias"):
		r.append([v.post, 3.6])
	r.append([main.player.spawn_point if main.player != null else Vector3(0, 0, 6), 3.5])
	return r


func _escolher_casas() -> void:
	casas.clear()
	var proibidos := _proibidos()
	for l in LUGARES:
		var a := deg_to_rad(float(l[0]))
		var pos := Vector3(cos(a), 0, sin(a)) * float(l[1])
		var t: Dictionary = TIPOS[l[2]]
		var raio := maxf(float(t["largura"]), float(t["fundo"])) * 0.5
		var ok := true
		for pr in proibidos:
			if Util.flat_dist(pos, pr[0]) < float(pr[1]) + raio - 1.6:
				ok = false
				break
		# nem em cima das ruas dos portões
		for ar in main.AREAS:
			var g := deg_to_rad(float(ar["angulo"]))
			var dg := Vector3(cos(g), 0, sin(g))
			if absf(dg.cross(pos).y) < 1.7 + raio and dg.dot(pos) > 0.0:
				ok = false
		for c in casas:
			if Util.flat_dist(pos, c["pos"]) < raio + 2.6:
				ok = false
		if ok:
			# porta virada para o sino
			casas.append({"pos": pos, "giro": atan2(-pos.x, -pos.z), "tipo": String(l[2])})


## Uma casa do Tripo (vil_casa_pequena/dupla/comprida), com a porta no +Z local virada para o sino,
## colisão do tamanho da planta e um barril ou caixote do lado da porta.
func _casa(pos: Vector3, giro: float, tipo: String, i: int) -> void:
	var t: Dictionary = TIPOS[tipo]
	var w := float(t["largura"])
	var d := float(t["fundo"])
	var topo := float(t["altura"])
	var casa := StaticBody3D.new()
	casa.name = "CasaVila%d" % i
	casa.collision_layer = 64
	add_child(casa)
	casa.position = pos
	casa.rotation.y = giro
	var forma := BoxShape3D.new()
	forma.size = Vector3(w * 0.88, topo, d * 0.88)
	Util.collider(casa, forma, Vector3(0, topo / 2.0, 0))
	Tripo.objeto(casa, "vil_casa_" + tipo, Vector3(w, 0, d), 0.0, TRIS_CASA)
	# barril ou caixote do lado da porta
	if i % 2 == 0:
		Tripo.peca(casa, ["pr_barril", "pr_saco_sal"][(i >> 1) & 1], 0.85, Vector3(w / 2.0 + 0.45, 0, d / 2.0 - 0.3), float(i))
	else:
		Tripo.peca(casa, ["pr_caixote", "pr_pilha_madeira"][(i >> 1) & 1], 0.6, Vector3(-w / 2.0 - 0.5, 0, d / 2.0 - 0.4), float(i))


## Bancas de feira, duas no setor do norte e duas no do leste (o sul é do poço, da Serraria e da Pedreira).
func _bancas() -> void:
	var proibidos := _proibidos()
	for b in BANCAS:
		var a := deg_to_rad(float(b[0]))
		var pos := Vector3(cos(a), 0, sin(a)) * float(b[1])
		var ok := true
		for pr in proibidos:
			if Util.flat_dist(pos, pr[0]) < float(pr[1]) - 0.6:
				ok = false
		for c in casas:
			if Util.flat_dist(pos, c["pos"]) < 4.5:
				ok = false
		if not ok:
			continue
		var n := StaticBody3D.new()
		n.collision_layer = 64
		add_child(n)
		n.position = pos
		n.rotation.y = atan2(-pos.x, -pos.z)
		var forma := BoxShape3D.new()
		forma.size = Vector3(2.2, 1.2, 1.4)
		Util.collider(n, forma, Vector3(0, 0.6, 0))
		# toldo, balcão e mercadoria do lado da praça (a frente do modelo é o +Z)
		Tripo.objeto(n, "vil_banca", Vector3(0, 2.6, 0), 0.0, TRIS_BANCA)
		casas.append({"pos": pos, "giro": n.rotation.y, "tipo": "banca"})


# ---------------------------------------------------------------- muralha e estrada

## Torretas de pedra (Tripo) com braseiro em cima, no meio de cada trecho de muralha entre dois portões.
func _torres_da_muralha() -> void:
	for ar in main.AREAS:
		var a := deg_to_rad(float(ar["angulo"]) + 45.0)
		var dir := Vector3(cos(a), 0, sin(a))
		var t := StaticBody3D.new()
		t.collision_layer = 64
		add_child(t)
		t.position = dir * main.MURO_RAIO
		t.rotation.y = Util.yaw_for(dir)
		var forma := CylinderShape3D.new()
		forma.radius = 1.4
		forma.height = 5.0
		Util.collider(t, forma, Vector3(0, 2.5, 0))
		# torreta do Tripo (o mesmo estilo da muralha e dos portões), com o braseiro aceso no alto
		var torre := Tripo.objeto(t, "vil_torreta", Vector3(3.2, 0, 0), 0.0, TRIS_CASA)
		var alto := float(torre.get_meta("altura", 6.0))
		braseiro(t, Vector3(0, alto - 0.1, 0), 1.0, true)


## Braseiro de ferro com fogo e brasas (usado nas torres, nos portões e nas tochas da estrada).
static func braseiro(pai: Node3D, pos: Vector3, tamanho: float = 1.0, com_luz: bool = false) -> Node3D:
	var b := Node3D.new()
	pai.add_child(b)
	b.position = pos
	Util.mesh(b, Util.cyl(0.34 * tamanho, 0.2 * tamanho, 0.3 * tamanho, 8), Color(0.2, 0.18, 0.18), Vector3(0, 0.15 * tamanho, 0))
	# chama pintada e animada (Fx.fogo) no lugar do cone laranja
	Fx.fogo(b, Vector3(0, 0.28 * tamanho, 0), 0.75 * tamanho)
	Fx.embers(b, Vector3(0, 0.5 * tamanho, 0), 0.2 * tamanho, 6)
	if com_luz:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.58, 0.25)
		l.omni_range = 6.0 * tamanho
		l.light_energy = 1.1
		l.position = Vector3(0, 0.9 * tamanho, 0)
		b.add_child(l)
		Iluminacao.fogo(l)
	return b


## Ponte de pedra de um portão: calçada no alto da passarela, com os modelos de ruína do usuário:
## muro de pedra com entalhes e hera dos dois lados (trechos inteiros e quebrados), colunas caídas
## nas beiras e, na ponte principal, o arco de pedra cruzando a estrada no meio do caminho.
## Os penhascos modulares (lajes.gd) fecham o desfiladeiro debaixo da passarela.
## Hierarquia: VilaArte/Ponte_<i>/{Muros, Arco, Colunas, Tochas, Colisao, Muretas, Grade}.
func _estrada(dir: Vector3, indice: int) -> void:
	var lado := Vector3(-dir.z, 0, dir.x)
	var ini: float = main.MURO_RAIO + 0.6
	var fim: float = ESTRADA_FIM
	var meia := ESTRADA_LARGURA / 2.0
	# a passarela vira caminho natural (pedido de 14/12): terra com lajes soltas e a beira desfeita,
	# como as trilhas de fora (estrada.gdshader), em vez da faixa de calçamento inteiro
	_caminho(dir * ini, dir * fim, ESTRADA_LARGURA)
	var ponte := Node3D.new()
	ponte.name = "Ponte_%d" % indice
	add_child(ponte)
	var muros := _grupo(ponte, "Muros")
	var colunas := _grupo(ponte, "Colunas")
	var tochas := _grupo(ponte, "Tochas")
	var colisao := _corpo_solido(ponte, "Colisao")
	# os muros baixos: andando contra eles o jogador sobe e passa para o outro lado (player._escalar)
	var muretas := _corpo_solido(ponte, "Muretas")
	muretas.set_meta("escalavel", true)
	# para os Enfumados, que não sobem, o muro segue inteiro e alto até a ponta: ninguém cai da estrada no aperto da fila
	var grade := _corpo_solido(ponte, "Grade", Muralha.CAMADA_PORTAO)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741 + indice * 131
	var principal := indice == PORTAO_PRINCIPAL
	# o arco da ponte principal: no meio do trecho sobre o desfiladeiro
	var arco_em: float = (main.relevo.VILA_BORDA + fim) * 0.5 if principal else -100.0
	var arco_larg := ARCO_LARGURA * 0.35
	# muro dos dois lados, em trechos de 3 a 4,5 m que se encostam; alguns baixos e quebrados
	for s in [-1.0, 1.0]:
		var beira: Vector3 = lado * s * (meia + 0.32)
		var k := ini + VAO_DO_PORTAO
		_caixa_colisao(grade, dir * (k + fim) / 2.0 + beira, dir, Vector3(fim - k, 2.4, 0.7))
		var n := 0
		while k < fim - 0.6:
			var comp := minf(rng.randf_range(3.0, 4.5), fim - k)
			var de := k
			var meio := k + comp / 2.0
			k += comp - 0.15
			n += 1
			if absf(meio - arco_em) < arco_larg * 0.5 + 0.4:
				# aqui fica o arco: o muro vai até encostar nos pés dele
				for par in [[de, arco_em - 0.5], [arco_em + 0.5, de + comp]]:
					if par[1] - par[0] > 0.6:
						_mureta(muros, muretas, dir * (par[0] + par[1]) / 2.0 + beira, dir * -s, Vector3(par[1] - par[0], 1.0, 0.72))
				continue
			var quebrado := rng.randf() < 0.35
			var alt := rng.randf_range(0.55, 0.75) if quebrado else rng.randf_range(0.95, 1.25)
			var base: Vector3 = dir * meio + beira
			_mureta(muros, muretas, base, dir * -s, Vector3(comp, alt, 0.72 * rng.randf_range(0.95, 1.1)))
			# tocha em cima do muro, alternando os lados
			if n % 3 == (1 if s > 0 else 2) and not quebrado:
				var poste := Node3D.new()
				tochas.add_child(poste)
				poste.position = base + Vector3(0, alt - 0.05, 0)
				_poste_solido(colisao, poste.position)
				# braseiro de ferro do Tripo (est_braseiro) no lugar do pau e da tigela low poly (pedido de 10/12)
				Tripo.objeto(poste, "est_braseiro", Vector3(0, 1.19, 0), rng.randf() * TAU)
				Fx.fogo(poste, Vector3(0, 1.18, 0), 0.6)
				Fx.embers(poste, Vector3(0, 1.35, 0), 0.15, 5)
				if n % 2 == 0:
					var l := OmniLight3D.new()
					l.light_color = Color(1.0, 0.58, 0.25)
					l.omni_range = 5.5
					l.light_energy = 1.1
					l.position = Vector3(0, 1.8, 0)
					poste.add_child(l)
					Iluminacao.fogo(l)
	if principal:
		_arco(ponte, colisao, dir * arco_em, dir, lado)
	# colunas caídas na beira de fora (mais na esquerda) e perto da quina do desfiladeiro
	var pontos_col: Array = []
	if principal:
		pontos_col.append([arco_em - arco_larg * 0.25 - 2.2, -1.0])
		pontos_col.append([arco_em + arco_larg * 0.3 + 2.0, 1.0])
	pontos_col.append([main.relevo.VILA_BORDA + rng.randf_range(-1.0, 2.0), -1.0])
	if rng.randf() < 0.6:
		pontos_col.append([fim - rng.randf_range(3.0, 7.0), 1.0 if rng.randf() < 0.4 else -1.0])
	for pc in pontos_col:
		var e := rng.randf_range(2.6, 3.3)
		var p: Vector3 = dir * float(pc[0]) + lado * float(pc[1]) * (meia + 0.7 + e * 0.42)
		p.y = -0.2
		var frente := (-lado * float(pc[1])).rotated(Vector3.UP, rng.randf_range(-0.6, 0.6))
		_ruina(colunas, "lev_broken_columns_cluster", p, Vector3.UP.cross(frente).normalized(), Vector3(e, e * 0.85, e * 0.83))
		_caixa_colisao(colisao, p, dir, Vector3(e * 0.7, 2.6, e * 0.6))


## Um trecho do muro baixo da estrada, com a base no meio de `base`: a face trabalhada do modelo (+Z) olha para a estrada,
## e a colisão tem a altura da pedra que se vê, para quem sobe nele não ficar de pé no ar. Os trechos se encostam: ninguém
## sai da estrada sem querer.
func _mureta(muros: Node3D, corpo: StaticBody3D, base: Vector3, eixo_x: Vector3, tam: Vector3) -> void:
	_ruina(muros, "lev_ruined_stone_wall", base, eixo_x, tam + Vector3(0.25, 0, 0))
	_caixa_colisao(corpo, base, eixo_x, tam)


## O braseiro em cima do muro: quem sobe ali escorrega para o lado dele, em vez de passar por dentro.
func _poste_solido(corpo: StaticBody3D, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var cil := CylinderShape3D.new()
	cil.radius = 0.2
	cil.height = 1.4
	cs.shape = cil
	cs.position = pos + Vector3(0, 0.7, 0)
	corpo.add_child(cs)


## Quem não escala (os Enfumados atrás de um jogador) dá a volta no muro baixo da estrada pelo vão do portão: o próximo ponto do
## caminho de `de` até `para`, ou o próprio `para` se não há muro no meio.
func pelo_vao(de: Vector3, para: Vector3) -> Vector3:
	var ini: float = main.MURO_RAIO + 0.6 + VAO_DO_PORTAO  # onde o muro começa
	var vao := ini - VAO_DO_PORTAO * 0.4  # o meio do vão, descontada a base da torre
	var linha := ESTRADA_LARGURA / 2.0 + 0.32
	for ar in main.AREAS:
		var g := deg_to_rad(float(ar["angulo"]))
		var dir := Vector3(cos(g), 0, sin(g))
		var lado := Vector3(-dir.z, 0, dir.x)
		var x := de.dot(dir)
		if x < main.MURO_RAIO or x > ESTRADA_FIM + 1.0:
			continue
		var x2 := para.dot(dir)
		for s in ([1.0, -1.0] if de.dot(lado) > 0.0 else [-1.0, 1.0]):
			# distância até a linha do muro deste lado: positiva para fora da estrada
			var eu: float = de.dot(lado) * s - linha
			var la: float = para.dot(lado) * s - linha
			var no_vao := x < ini + 0.1 and x2 > ini - 0.3 and absf(eu) < 1.0  # passando: não corta a quina do muro
			if not no_vao:
				if eu * la >= 0.0:
					continue
				var cruza := lerpf(x, x2, eu / (eu - la))
				if cruza < ini - 0.5 or cruza > ESTRADA_FIM + 0.5:
					continue
			var passa := no_vao or absf(x - vao) < 0.45
			return dir * vao + lado * s * (linha + (signf(la) * 1.3 if passa else signf(eu) * 1.1)) + Vector3(0, para.y, 0)
	return para


func _corpo_solido(pai: Node3D, nome: String, camada: int = 64) -> StaticBody3D:
	var c := StaticBody3D.new()
	c.name = nome
	c.collision_layer = camada  # 64, cenário: segura jogadores e Enfumados
	c.collision_mask = 0
	pai.add_child(c)
	return c


## Arco de pedra cruzando a estrada: os pés ficam em cima dos muros e só eles têm colisão (passagem
## de 3 m no meio); o alto passa bem acima da cabeça e abaixo da câmera do jogo.
func _arco(ponte: Node3D, colisao: StaticBody3D, centro: Vector3, dir: Vector3, lado: Vector3) -> void:
	var g := _grupo(ponte, "Arco")
	_ruina(g, "lev_ruined_stone_arch", centro + Vector3(0, -0.1, 0), lado, Vector3(ARCO_LARGURA, ARCO_ALTURA, 1.1))
	var vao := ARCO_LARGURA * ARCO_VAO / 2.0
	var pe := ARCO_LARGURA / 2.0 - vao
	for s in [-1.0, 1.0]:
		_caixa_colisao(colisao, centro + lado * s * (vao + pe / 2.0), dir, Vector3(1.3, ARCO_ALTURA, pe))


func _grupo(pai: Node3D, nome: String) -> Node3D:
	var n := Node3D.new()
	n.name = nome
	pai.add_child(n)
	return n


## Uma caixa de colisão virada para `dir` (tam.x ao longo de dir), com a base em `base`.
func _caixa_colisao(corpo: StaticBody3D, base: Vector3, dir: Vector3, tam: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(tam.z, tam.y, tam.x)
	cs.shape = bx
	cs.position = base + Vector3(0, tam.y / 2.0, 0)
	cs.rotation.y = Util.yaw_for(dir)
	corpo.add_child(cs)


## Põe uma peça de ruína do usuário (assets/modelos/tripo/<nome>.glb; "lev_" = a versão leve dela, com o relevo e as
## bordas na textura: tools/pedras_leves.py) com a base em `base`, o
## comprimento (x do modelo) ao longo de `eixo_x` e o tamanho `tam` em metros (x, altura, fundo).
func _ruina(pai: Node3D, nome: String, base: Vector3, eixo_x: Vector3, tam: Vector3) -> Node3D:
	var n := Modelos.add(pai, "tripo/" + nome)
	var cx := _caixa(nome)
	var x := eixo_x.normalized()
	var z := x.cross(Vector3.UP).normalized()
	var b := Basis(x * (tam.x / cx.size.x), Vector3.UP * (tam.y / cx.size.y), z * (tam.z / cx.size.z))
	var centro := Vector3(cx.get_center().x, cx.position.y, cx.get_center().z)
	n.transform = Transform3D(b, base - b * centro)
	return n


static func _caixa(nome: String) -> AABB:
	if _caixas.has(nome):
		return _caixas[nome]
	var tmp: Node3D = Modelos.cena("tripo/" + nome).instantiate()
	var lista: Array = []
	Modelos._juntar_malhas(tmp, Transform3D.IDENTITY, lista)
	tmp.free()
	var cx: AABB = (lista[0][1] as Transform3D) * (lista[0][0] as Mesh).get_aabb()
	for i in range(1, lista.size()):
		cx = cx.merge((lista[i][1] as Transform3D) * (lista[i][0] as Mesh).get_aabb())
	_caixas[nome] = cx
	return cx


# ---------------------------------------------------------------- névoa

## Manchas de névoa rasteira dos dois lados da estrada (e cobrindo a ponta dela), que se mexem devagar.
## A cor acompanha o mar de névoa (dia, entardecer, noite). Fiapos ralos, abertos perto da câmera: o disco liso e
## quase opaco de antes cobria as pedras e o chão ao lado do portão.
func _nevoa_do_portao() -> void:
	var dir := dir_principal()
	var lado := Vector3(-dir.z, 0, dir.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4517
	for i in 34:
		var ao_longo := rng.randf_range(main.MURO_RAIO + 4.0, ESTRADA_FIM + 22.0)
		var s := -1.0 if i % 2 == 0 else 1.0
		# a névoa fica dos lados da estrada (em cima dela tapava o caminho e o personagem)
		var fora := rng.randf_range(ESTRADA_LARGURA * 0.5 + 2.5, 16.0)
		if ao_longo > ESTRADA_FIM - 8.0 and rng.randf() < 0.5:
			fora = rng.randf_range(ESTRADA_LARGURA * 0.5 + 3.0, 9.0)
		var pos: Vector3 = dir * ao_longo + lado * s * fora
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		var tam := rng.randf_range(8.0, 14.0)
		var deitada := i % 3 != 0
		q.size = Vector2(tam, tam if deitada else tam * 0.45)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/nevoa_fiapo.gdshader")
		m.set_shader_parameter("semente", rng.randf() * 50.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if deitada:
			pos.y = rng.randf_range(0.25, 1.1)
			mi.rotation = Vector3(-PI / 2.0, rng.randf() * TAU, 0)
		else:
			pos.y = tam * 0.2
			mi.rotation.y = Util.yaw_for(dir) + rng.randf_range(-0.4, 0.4)
		mi.position = pos
		var alfa := rng.randf_range(0.2, 0.36) * (1.0 if ao_longo > main.MURO_RAIO + 9.0 else 0.7)
		_nevoa.append({"no": mi, "base": pos, "fase": rng.randf() * TAU, "alfa": alfa, })
	_pintar_nevoa()


func _pintar_nevoa() -> void:
	var cor := Color(0.92, 0.9, 0.9)
	if main.mist_mat != null:
		cor = main.mist_mat.albedo_color
	for n in _nevoa:
		var mi: MeshInstance3D = n["no"]
		(mi.material_override as ShaderMaterial).set_shader_parameter("cor", Color(cor.r, cor.g, cor.b, float(n["alfa"]) * cor.a))


func _process(delta: float) -> void:
	if _nevoa.is_empty():
		return
	_t += delta
	var dir := dir_principal()
	for n in _nevoa:
		var mi: MeshInstance3D = n["no"]
		var f: float = n["fase"]
		mi.position = n["base"] + dir.cross(Vector3.UP) * sin(_t * 0.07 + f) * 2.2 + dir * cos(_t * 0.05 + f) * 1.5
	if int(_t * 2.0) != int((_t - delta) * 2.0):
		_pintar_nevoa()
