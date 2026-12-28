## Cantos do cenário: pequenos conjuntos montados com intenção no meio da terra, para o chão não ser um
## gramado liso com coisas espalhadas. Cada canto tem um centro (poça, lava, gelo à mostra, clareira de
## folhas) pintado no próprio chão e peças em volta: junco na beira da água, tronco caído com
## cogumelos, raízes, pedras. O que entra em cada bioma está em RECEITAS.
## O chão é pintado por chao.gdshader, que lê a máscara montada aqui (uniform `cantos`).
## Só cenário: sem coleta, e só as peças de pedra altas de DESTAQUES têm colisão. Sorteio próprio pela semente (o mesmo mapa no coop).
extends RefCounted

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const ChaoScript = preload("res://scripts/chao.gd")
const RelevoScript = preload("res://scripts/relevo.gd")

## Lado da máscara em pixels (o mapa tem ~1240 m: ~1,2 m por pixel; a beira fina é do shader).
const LADO := 1024

## Por bioma: "espaco" = metros entre centros, "raio" = [mínimo, máximo] do chão pintado,
## "pecas" = [modelo, quantas (min, max), distância do centro em fração do raio (min, max), escala
## (min, max), triângulos, afunda (fração da escala)]. Fração < 0,35 cai dentro da poça.
const RECEITAS := {
	"charco": {"espaco": 21.0, "raio": [6.5, 11.0], "pecas": [
		["nat_junco", 1, 3, 0.34, 0.6, 1.2, 2.1, 240, 0.03],
		["lg_juncos", 9, 14, 0.36, 0.75, 1.5, 2.6, 400, 0.03],
		["nat_vitoria_regia", 1, 4, 0.0, 0.26, 0.6, 1.1, 300, 0.0],
		["nat_tronco_musgo", 0, 1, 0.3, 0.6, 1.5, 2.4, 700, 0.18],
		["nat_tronco_cogumelos", 0, 1, 0.3, 0.65, 1.3, 2.0, 700, 0.15],
		["nat_toco_musgo", 0, 1, 0.55, 0.85, 1.1, 1.9, 700, 0.1],
		["nat_arbusto_samambaia", 3, 6, 0.6, 1.05, 0.8, 1.4, 700, 0.05],
		["nat_arbusto_samambaia_larga", 0, 2, 0.7, 1.0, 0.8, 1.2, 500, 0.08],
		["nat_rocha_kit_musgosa", 0, 1, 0.6, 0.9, 0.7, 1.3, 500, 0.2]]},
	"bosque": {"espaco": 34.0, "raio": [5.0, 8.0], "pecas": [
		["nat_tronco_cogumelos", 0, 1, 0.1, 0.4, 1.0, 1.5, 700, 0.15],
		["nat_toco_oco", 0, 1, 0.15, 0.5, 1.2, 1.7, 700, 0.12],
		["nat_toco_musgo", 0, 1, 0.3, 0.7, 1.1, 1.8, 700, 0.1],
		["nat_arbusto_samambaia", 3, 6, 0.5, 1.05, 0.7, 1.3, 700, 0.05],
		["nat_arbusto_samambaia_larga", 1, 2, 0.5, 1.0, 0.8, 1.2, 500, 0.08],
		["nat_rocha_kit_bosque", 0, 2, 0.4, 0.9, 0.6, 1.2, 500, 0.2]]},
	"campina": {"espaco": 38.0, "raio": [4.0, 6.5], "pecas": [
		["nat_rocha_kit_chata", 1, 2, 0.0, 0.5, 0.6, 1.0, 500, 0.2],
		["nat_rocha_kit_bosque", 0, 1, 0.2, 0.6, 0.7, 1.2, 500, 0.2],
		["nat_arbusto_samambaia", 2, 4, 0.5, 1.0, 0.6, 1.0, 700, 0.05],
		["nat_flores", 3, 6, 0.6, 1.2, 0.5, 0.8, 300, 0.0],
		["nat_tronco_seco", 0, 1, 0.2, 0.6, 0.8, 1.1, 700, 0.15]]},
	"pedreira": {"espaco": 34.0, "raio": [5.0, 8.0], "pecas": [
		["nat_rocha_kit_pilha", 1, 2, 0.1, 0.5, 0.9, 1.6, 500, 0.12],
		["nat_rocha_kit_chata", 1, 3, 0.3, 0.9, 0.6, 1.1, 500, 0.2],
		["nat_pedrinha", 3, 7, 0.4, 1.1, 0.5, 0.9, 250, 0.0],
		["nat_capim_seco", 2, 4, 0.5, 1.1, 0.5, 0.8, 400, 0.04]]},
	"salinas": {"espaco": 36.0, "raio": [5.0, 8.0], "pecas": [
		["nat_laje_sal", 2, 4, 0.0, 0.8, 1.2, 2.2, 250, 0.02],
		["nat_seixos_claros", 1, 3, 0.3, 1.0, 0.4, 0.7, 500, 0.1],
		["rec_sal", 1, 2, 0.4, 0.9, 0.7, 1.1, 500, 0.1],
		["nat_arbusto_sal", 1, 3, 0.6, 1.1, 0.7, 1.1, 300, 0.03],
		["nat_tronco_seco", 0, 1, 0.3, 0.7, 0.8, 1.2, 700, 0.15]]},
	"canion": {"espaco": 34.0, "raio": [5.0, 8.0], "pecas": [
		["nat_rocha_kit_canion_a", 1, 2, 0.1, 0.6, 0.8, 1.5, 500, 0.18],
		["nat_agave", 1, 3, 0.4, 1.0, 0.6, 1.0, 700, 0.05],
		["nat_arbusto_canion", 1, 3, 0.5, 1.05, 0.6, 1.1, 500, 0.05],
		["nat_capim_seco", 2, 4, 0.5, 1.1, 0.5, 0.8, 400, 0.04],
		["cz_ossos", 0, 1, 0.1, 0.5, 1.0, 1.4, 600, 0.12],
		["nat_tronco_seco", 0, 1, 0.3, 0.8, 0.8, 1.2, 700, 0.15]]},
	"cinzas": {"espaco": 30.0, "raio": [6.0, 10.0], "pecas": [
		["nat_rocha_kit_lava_porosa", 2, 4, 0.5, 0.8, 0.7, 1.4, 500, 0.2],
		["nat_rocha_kit_lava_escura", 1, 2, 0.5, 0.85, 0.8, 1.5, 500, 0.2],
		["nat_tronco_queimado", 0, 1, 0.55, 0.9, 0.9, 1.4, 700, 0.15],
		["nat_arbusto_cinza", 1, 3, 0.7, 1.1, 0.6, 1.0, 500, 0.05],
		["cz_ossos", 0, 1, 0.6, 0.9, 1.0, 1.5, 600, 0.12]]},
	"gelo": {"espaco": 32.0, "raio": [6.0, 10.0], "pecas": [
		["nat_rocha_kit_neve", 1, 3, 0.45, 0.9, 0.8, 1.6, 500, 0.18],
		["rec_bloco_gelo", 0, 2, 0.4, 0.8, 0.7, 1.4, 500, 0.15],
		["nat_tronco_neve", 0, 1, 0.45, 0.8, 0.9, 1.4, 700, 0.15],
		["nat_galhos_neve_a", 0, 2, 0.5, 1.0, 0.5, 0.8, 700, 0.12],
		["nat_arbusto_neve", 1, 3, 0.6, 1.1, 0.6, 1.1, 700, 0.05]]},
}
## Peça que dá assunto a alguns cantos (kits do usuário): [modelo, chance, escala (min, max), triângulos,
## afunda (fração da escala), jeito]. "ponte" = passarela de duas ou três peças rente ao chão, atravessando o meio
## (o piso do modelo fica a `afunda` do pé; o último número é o comprimento de uma peça e o eixo dela);
## "pes" = de pé na beira, com colisão nos apoios [x, raio] em fração da escala; "solta" = na beira, sem colisão.
const DESTAQUES := {
	"charco": [["est_pontezinha", 0.18, 1.7, 1.9, 1400, 0.47, "ponte", [1.42, "x"]]],
	"gelo": [["ru_coluna_neve", 0.3, 3.4, 4.6, 1200, 0.03, "pes", [[0.0, 0.16]]],
		["est_pontezinha_neve", 0.25, 1.2, 1.4, 1400, 0.45, "ponte", [2.3, "z"]],
		["est_corda_neve", 0.35, 0.34, 0.42, 1000, 0.03, "solta", []]],
	"bosque": [["ru_arco_musgo", 0.3, 4.6, 5.8, 2500, 0.03, "pes", [[-0.36, 0.15], [0.36, 0.15]]]],
	"campina": [["ru_arco_musgo", 0.18, 4.6, 5.8, 2500, 0.03, "pes", [[-0.36, 0.15], [0.36, 0.15]]]],
}
## Peças que saem escuras demais no chão de lama: cor multiplicada.
const TINTA := {"nat_junco": Color(1.7, 1.75, 1.2), "lg_juncos": Color(1.8, 1.9, 1.2), "nat_tronco_musgo": Color(1.3, 1.3, 1.2)}
## Peças que ficam deitadas atravessadas ao centro (o lado comprido acompanha a beira).
const DEITADAS := ["nat_tronco_musgo", "nat_tronco_cogumelos", "nat_toco_oco", "nat_tronco_seco", "nat_tronco_queimado", "nat_tronco_neve"]
## Distância máxima da luz das poças de lava à câmera (m).
const LUZ_LONGE := 48.0

var main
## [posição, raio, bioma] de cada canto (testes e fotos).
var cantos: Array = []
## [posição, bioma, modelo] das peças de DESTAQUES postas (testes e fotos).
var destaques: Array = []
var pecas := 0


func montar(m) -> void:
	main = m
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:cantos" % main.semente)
	_escolher(rng)
	_pintar()
	var por_modelo := {}
	for c in cantos:
		_povoar(c, rng, por_modelo)
	_destacar(por_modelo)
	var raiz := Node3D.new()
	raiz.name = "Cantos"
	raiz.set_meta("relevo", true)
	main.add_child(raiz)
	for chave in por_modelo:
		pecas += (por_modelo[chave] as Array).size()
		Modelos.multi(raiz, "tripo/" + chave[0], por_modelo[chave], TINTA.get(chave[0], Color.WHITE), int(chave[1]))
	for c in cantos:
		if c[2] == "cinzas":
			_luz(raiz, c[0], c[1])


## Sorteia os centros: chão plano, longe das trilhas, dos lagos, do mar e do que já está no mapa.
func _escolher(rng: RandomNumberGenerator) -> void:
	var grade := {}
	var cel := 40.0
	var raio_mapa: float = main.MAPA_RAIO - 24.0
	for tentativa in 14000:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * raio_mapa
		var u := rng.randf()
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		if d < main.PLATEAU_RADIUS + 12.0:
			continue
		var pl = main.plateau_at(p)
		if pl == null or not RECEITAS.has(pl["bioma"]):
			continue
		var b := String(pl["bioma"])
		var rec: Dictionary = RECEITAS[b]
		var k := Vector2i(floori(p.x / cel), floori(p.z / cel))
		var perto := false
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for q in grade.get(k + Vector2i(dx, dz), []):
					if Util.flat_dist(q, p) < float(rec["espaco"]):
						perto = true
		if perto:
			continue
		var r := lerpf(rec["raio"][0], rec["raio"][1], u)
		if main.dist_trilha(p) < r + 2.5 or main.em_lago(p, r + 2.0) or main.relevo.areia(p) > 0.05:
			continue
		if main.altura(p) < RelevoScript.MAR_NIVEL + 1.5 or not _plano(p, r) or not main._livre(p, minf(r * 0.5, 5.5)):
			continue
		var no_centro := false
		for rg in main.regioes:
			if Util.flat_dist(p, rg["centro"]) < 15.0 + r:
				no_centro = true
		if no_centro:
			continue
		if not grade.has(k):
			grade[k] = []
		grade[k].append(p)
		cantos.append([p, r, b])


## O miolo do canto (onde pode haver poça) quase não tem desnível, para a água não escorrer na ladeira.
func _plano(p: Vector3, r: float) -> bool:
	if main.relevo.inclinacao(p) > 0.16:
		return false
	var h: float = main.altura(p)
	for i in 6:
		var a := TAU * i / 6.0
		if absf(main.altura(p + Vector3(cos(a), 0, sin(a)) * r * 0.5) - h) > r * 0.09:
			return false
	return true


## Máscara do chão: 1 no meio de cada canto, 0 na beira (o shader quebra a beira com ruído).
func _pintar() -> void:
	var lado_m: float = main.MAPA_RAIO * 2.0 + 8.0
	var x0 := -lado_m * 0.5
	var px := lado_m / LADO
	var dados := PackedByteArray()
	dados.resize(LADO * LADO)
	# as poças dos acampamentos do lodo vão na mesma máscara, cheias até o raio delas: [lugar, onde acaba, até onde é cheia]
	var manchas := cantos.map(func(c): return [c[0], c[1], 0.0])
	manchas.append_array(main.exploracao.pocas.map(func(q): return [q[0], q[1] * 2.0, q[1]]))
	for c in manchas:
		var p: Vector3 = c[0]
		var r: float = c[1]
		var ix0 := maxi(0, int((p.x - r - x0) / px))
		var ix1 := mini(LADO - 1, int((p.x + r - x0) / px) + 1)
		var iz0 := maxi(0, int((p.z - r - x0) / px))
		var iz1 := mini(LADO - 1, int((p.z + r - x0) / px) + 1)
		for iz in range(iz0, iz1 + 1):
			for ix in range(ix0, ix1 + 1):
				var dx := x0 + (ix + 0.5) * px - p.x
				var dz := x0 + (iz + 0.5) * px - p.z
				var v := clampf((r - sqrt(dx * dx + dz * dz)) / (r - float(c[2])), 0.0, 1.0)
				var i := iz * LADO + ix
				dados[i] = maxi(dados[i], int(v * 255.0))
	var img := Image.create_from_data(LADO, LADO, false, Image.FORMAT_R8, dados)
	var mat: ShaderMaterial = ChaoScript.material()
	mat.set_shader_parameter("cantos", ImageTexture.create_from_image(img))
	mat.set_shader_parameter("cantos_area", Vector4(x0, x0, 1.0 / lado_m, 1.0))


func _povoar(c: Array, rng: RandomNumberGenerator, por_modelo: Dictionary) -> void:
	var centro: Vector3 = c[0]
	var r: float = c[1]
	# as peças se juntam de um lado (o canto tem frente e fundo, não é uma roda)
	var fundo := rng.randf() * TAU
	for pc in RECEITAS[c[2]]["pecas"]:
		for i in rng.randi_range(pc[1], pc[2]):
			var ang := fundo + rng.randfn(0.0, 1.15)
			var dist := r * rng.randf_range(pc[3], pc[4])
			var e := rng.randf_range(pc[5], pc[6])
			var giro := rng.randf() * TAU
			var torto := rng.randf_range(0.0, 0.1)
			var p := centro + Vector3(cos(ang), 0, sin(ang)) * dist
			if DEITADAS.has(pc[0]):
				giro = -ang + rng.randf_range(-0.5, 0.5)
			if main.dist_trilha(p) < 3.2 or main.em_lago(p, 0.8) or main.relevo.inclinacao(p) > 0.4 or not main._livre(p, 1.0):
				continue
			var y: float = main.altura(p) - e * float(pc[8])
			var base := Basis(Vector3(cos(giro), 0, sin(giro)), torto) * Basis(Vector3.UP, giro)
			var chave := [pc[0], pc[7]]
			if not por_modelo.has(chave):
				por_modelo[chave] = []
			por_modelo[chave].append(Transform3D(base.scaled_local(Vector3.ONE * e), Vector3(p.x, y, p.z)))


## Uma peça maior em alguns cantos. Sorteio próprio: as outras peças não mudam de lugar.
func _destacar(por_modelo: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:destaques" % main.semente)
	for c in cantos:
		var sorte := rng.randf()
		var ang := rng.randf() * TAU
		var u := rng.randf()
		for d in DESTAQUES.get(c[2], []):
			if sorte >= float(d[1]):
				sorte -= float(d[1])
				continue
			var e := lerpf(d[2], d[3], u)
			var chave := [d[0], d[4]]
			if not por_modelo.has(chave):
				por_modelo[chave] = []
			if d[6] == "ponte":
				if not _longe_de_paredao(c[0], 9.0):
					break
				_passarela(c, d, e, ang, por_modelo[chave])
				destaques.append([c[0], c[2], d[0]])
			else:
				_de_pe(c, d, e, ang, por_modelo[chave])
			break


## As lajes dos desníveis não entram em _ocupado e engoliam a peça.
func _longe_de_paredao(p: Vector3, folga: float) -> bool:
	for q in main.paredoes.pontos:
		# q = [alto da encosta, direção que sobe, desnível]: confere a beira de cima e o pé
		if Util.flat_dist(q[0], p) < folga or Util.flat_dist(q[0] - q[1] * minf(float(q[2]), 8.0), p) < folga:
			return false
	return true


## Duas ou três peças em fila sobre a poça, com o piso rente ao chão de cada ponto.
func _passarela(c: Array, d: Array, e: float, ang: float, saida: Array) -> void:
	var rumo := Vector3(cos(ang), 0, sin(ang))
	var passo: float = float(d[7][0]) * e
	var n := 3 if float(c[1]) * 1.1 > passo * 3.0 else 2
	var giro := atan2(rumo.x, rumo.z) if d[7][1] == "z" else atan2(-rumo.z, rumo.x)
	for i in n:
		var p: Vector3 = c[0] + rumo * passo * (i - (n - 1) * 0.5)
		saida.append(Transform3D(Basis(Vector3.UP, giro).scaled_local(Vector3.ONE * e), Vector3(p.x, main.altura(p) - e * float(d[5]), p.z)))


## De pé na beira do canto, com a frente para o meio; as de pedra têm colisão nos apoios.
func _de_pe(c: Array, d: Array, e: float, ang: float, saida: Array) -> void:
	var fora := Vector3.ZERO
	var p := Vector3.ZERO
	# dá a volta no canto até achar um lado aberto (senão a peça encosta no tronco de uma árvore)
	for i in 8:
		var a := ang + TAU * i / 8.0
		fora = Vector3(cos(a), 0, sin(a))
		p = c[0] + fora * float(c[1]) * 0.62
		if main.dist_trilha(p) > 4.0 and not main.em_lago(p, 2.0) and main.relevo.inclinacao(p) < 0.25 and main._livre(p, 4.5) and _longe_de_paredao(p, 6.0):
			break
		if i == 7:
			return
	destaques.append([p, c[2], d[0]])
	var base := Basis(Vector3.UP, atan2(fora.x, fora.z))
	saida.append(Transform3D(base.scaled_local(Vector3.ONE * e), Vector3(p.x, main.altura(p) - e * float(d[5]), p.z)))
	for a in d[7]:
		var forma := CylinderShape3D.new()
		forma.radius = float(a[1]) * e
		forma.height = e + 1.0
		var q := p + base * Vector3(float(a[0]) * e, 0, 0)
		Util.collider(main.get_node("Rochas"), forma, Vector3(q.x, main.altura(q) + e * 0.5 - 0.5, q.z))


## Clarão da poça de lava (sem sombra; some de longe).
func _luz(raiz: Node3D, p: Vector3, r: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.46, 0.16)
	l.light_energy = 1.5
	l.omni_range = r + 4.0
	l.omni_attenuation = 1.2
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = LUZ_LONGE * 0.7
	l.distance_fade_length = LUZ_LONGE * 0.3
	raiz.add_child(l)
	l.position = Vector3(p.x, main.altura(p) + 1.8, p.z)
