## Estradas em 3D nas trilhas: uma faixa de malha que segue cada trilha (relevo._trilhas) e
## acompanha o relevo ponto a ponto, um pouco acima do chão, com o meio abaulado e um meio-fio de
## pedra (ou um barranco baixo de terra) dos dois lados. O desenho é de estrada.gdshader: calçamento
## de pedras nos biomas de pedra e terra batida com sulcos de roda nos outros, na cor de cada bioma.
## Por cima e na beira entram as peças do Tripo (lote 9, assets/modelos/tripo/est_*.glb): meio-fio,
## pedras soltas de calçamento, bordas de cada bioma, marcos, placas e postes de lanterna.
## Só cenário: a colisão continua sendo a do relevo. Tudo sai do relevo e da semente (o mesmo no coop).
extends RefCounted

const Util = preload("res://scripts/util.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const VilaArteScript = preload("res://scripts/vila_arte.gd")
const Modelos = preload("res://scripts/modelos.gd")

## Largura da pista (metros), sem o meio-fio.
const LARGURA := 4.2
## Os atalhos e ramais (relevo._ramais) têm esta fração da largura.
const ESCALA_RAMAL := 0.5
## Passo ao longo da estrada (metros), quanto a pista fica acima do chão e o abaulado do meio. Pisa-se no
## relevo, não na pista: ela fica rente a ele, senão os pés aparecem enterrados (tests/pes_calcamento.tscn).
const PASSO := 1.0
const ELEVA := 0.016
const ABAULADO := 0.01
## O máximo que a pista sobe para cobrir uma dobra do relevo.
const DOBRA_MAX := 0.1
## Tamanho dos pedaços de malha (para o motor não desenhar o que está fora da tela).
const PEDACO := 48.0
const LONGE := 320.0
## Em quantos metros a pista some antes da água.
const SOME_AGUA := 9.0

## Por bioma: [cor da pedra/terra, quanto é calçamento (0 = terra batida, 1 = pedras),
## tábuas (passarela de madeira do Charco), rachaduras (crosta de sal / gelo)].
const BIOMAS := {
	# Caminho natural (pedido de 14/12, com a foto de referência): terra escura com lajes soltas no meio,
	# o mato entrando pela beira; a cor e o tanto de laje mudam de bioma para bioma.
	"vila": [Color(0.42, 0.37, 0.31), 0.6, 0.0, 0.0],
	"campina": [Color(0.4, 0.31, 0.22), 0.35, 0.0, 0.0],
	"pedreira": [Color(0.45, 0.42, 0.38), 0.55, 0.0, 0.0],
	"canion": [Color(0.55, 0.4, 0.3), 0.4, 0.0, 0.0],
	"cinzas": [Color(0.27, 0.25, 0.25), 0.5, 0.0, 0.0],
	# estrada de gelo (pedido de 12/12): placas de gelo rachado azulado, sem pedras
	"gelo": [Color(0.62, 0.74, 0.84), 0.0, 0.0, 1.0],
	"salinas": [Color(0.74, 0.69, 0.6), 0.15, 0.0, 1.0],
	"bosque": [Color(0.31, 0.25, 0.18), 0.3, 0.0, 0.0],
	"charco": [Color(0.33, 0.27, 0.2), 0.0, 1.0, 0.0],
}

var main
## Quantos metros de estrada e triângulos foram montados (para os testes).
var metros := 0.0
var triangulos := 0
## Peças do Tripo: "caminho|bioma" -> [caminho, tinta, [Transform3D...]] (montadas no fim, em MultiMesh).
var pecas := {}
var contagem := 0

## Biomas de pedra (meio-fio de blocos e pedras soltas por cima) e o que vai na beira de cada um.
const DE_PEDRA := ["vila", "pedreira", "canion", "cinzas"]
## Sem meio-fio em nenhum bioma (12/12): a beira da trilha se desfaz no chão, com pedras soltas.
const COM_MEIO_FIO := false
## [peça, a cada quantos metros, dos dois lados?, escala (x ao longo da estrada, y, z)]
const BORDAS := {
	"campina": ["est_borda_pedras", 7.0, true, Vector3(3.2, 2.4, 3.2)],
	"bosque": ["est_borda_toras", 9.0, false, Vector3(8.0, 4.0, 4.0)],
	"charco": ["est_borda_estacas", 5.0, true, Vector3(7.0, 6.0, 6.0)],
	"salinas": ["est_borda_sal", 6.0, false, Vector3(5.0, 4.5, 3.5)],
	"gelo": ["est_borda_gelo", 5.0, true, Vector3(4.2, 4.2, 4.2)],
}
## [peça, a cada quantos metros, escala] dos marcos e dos postes de cada bioma.
const MARCOS := {
	"vila": ["est_marco_sino", 60.0, 4.9], "campina": ["est_marco_sino", 60.0, 4.9],
	"pedreira": ["est_marco_monte", 45.0, 4.5], "canion": ["est_marco_monte", 45.0, 4.5], "gelo": ["est_marco_monte", 45.0, 4.5],
	"cinzas": ["est_marco_brasa", 40.0, 6.6],
}
const POSTES := {
	"vila": ["est_poste_lanterna", 22.0, 7.9], "campina": ["est_poste_lanterna", 22.0, 7.9],
	"bosque": ["est_poste_lanterna", 22.0, 7.9], "charco": ["est_poste_lanterna", 22.0, 7.9],
	"pedreira": ["est_lanterna_pedra", 28.0, 4.8], "canion": ["est_lanterna_pedra", 28.0, 4.8], "gelo": ["est_lanterna_neve", 28.0, 2.2],
	"cinzas": ["est_braseiro", 26.0, 6.2], "salinas": ["est_braseiro", 26.0, 6.2],
}
## Cantinhos na beira da estrada (kits de 16/12): lenha, cepo, cargas, placas e lanternas velhas, um a cada CANTO_PASSO m.
## [peça, escala]; a peça tem 1 m de altura no arquivo.
const CANTO_PASSO := 34.0
const CANTOS := {
	"bosque": [["est_lenha", 1.5], ["est_cepo", 1.3], ["est_placa_musgo", 1.9], ["est_lanterna_musgo", 1.9]],
	"campina": [["est_lenha", 1.5], ["est_carga", 1.3], ["est_placa_musgo", 1.9]],
	"charco": [["est_placa_tosca", 1.7], ["est_lanterna_musgo", 1.9], ["est_caixa_corda", 0.9]],
	"salinas": [["est_caixa_corda", 0.9], ["est_placa_tosca", 1.7], ["est_carga", 1.3]],
	"canion": [["est_carga", 1.3], ["est_placa_tosca", 1.7]], "pedreira": [["est_carga", 1.3], ["est_placa_tosca", 1.7]],
	"gelo": [["est_lenha_neve", 1.2], ["est_carga_neve", 1.3], ["est_placa_neve", 1.9]],
}
## Peças de pedra cinza, tingidas na cor do bioma.
const TINGIR := ["est_calcamento_a", "est_calcamento_b", "est_meio_fio", "est_marco_sino", "est_marco_monte"]
static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://scripts/estrada.gdshader")
		_material.set_shader_parameter("ruido", _ruido())
		_material.set_shader_parameter("largura", LARGURA)
		_material.render_priority = -20
	return _material


static func _ruido() -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	var n := FastNoiseLite.new()
	n.frequency = 0.02
	t.noise = n
	return t


## O bioma de um ponto (a região mais perto, com a divisa torcida do chão).
func bioma(p: Vector3) -> String:
	var ds: Array = main.relevo.dists_biomas(p)
	if ds.is_empty():
		return "campina"
	var melhor := 0
	for i in ds.size():
		if ds[i] < ds[melhor]:
			melhor = i
	return main.plateaus[melhor + 1]["bioma"]


func montar(m, pai: Node3D) -> void:
	main = m
	var raiz := Node3D.new()
	raiz.name = "Estradas"
	pai.add_child(raiz)
	var i := 0
	for t in main.relevo._trilhas:
		_estrada(raiz, t, i)
		i += 1
	for chave in pecas:
		var g: Array = pecas[chave]
		var antes := raiz.get_child_count()
		Modelos.multi(raiz, "tripo/" + g[0], g[2], g[1])
		if g[0] == "est_braseiro":
			_acender(raiz, raiz.get_children().slice(antes))
		contagem += (g[2] as Array).size()


## A chama viva dos braseiros da estrada: um lote de chamas para cada lote de braseiros, visível até onde eles são.
func _acender(raiz: Node3D, lotes: Array) -> void:
	var chama := Fx.chama()
	for b: MultiMeshInstance3D in lotes:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = chama[0]
		mm.instance_count = b.multimesh.instance_count
		for i in mm.instance_count:
			# o pé da chama no leito de brasas (medido na malha)
			var brasas := b.multimesh.get_instance_transform(i) * Vector3(0.005, 0.266, -0.014)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(0.55, 0.65, 1.0)), brasas))
		var no := MultiMeshInstance3D.new()
		no.multimesh = mm
		no.material_override = chama[1]
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.extra_cull_margin = 1.0
		no.visibility_range_end = b.visibility_range_end
		no.visibility_range_end_margin = b.visibility_range_end_margin
		raiz.add_child(no)


## Uma trilha inteira: os pontos do meio, o bioma de cada um (suavizado para a troca de
## calçamento ser gradual) e a malha, cortada onde a trilha entra no mar (vau).
func _estrada(raiz: Node3D, t: Dictionary, indice: int) -> void:
	var de: Vector3 = t["de"]
	# a trilha serpenteia (relevo._curvar): tudo anda pela linha de pontos dela
	var comp: float = t["comp"]
	if comp < 4.0:
		return
	var inicio := 0.0
	if t["vila"]:
		# as estradas da vila já são calçadas até o fim das pontes (vila_arte)
		inicio = maxf(0.0, VilaArteScript.ESTRADA_FIM - 1.5 - Vector2(de.x, de.z).length())
	var n := int((comp - inicio) / PASSO)
	var cores: Array = []
	var biomas: Array = []
	var tipos: Array = []  # [pedras, tábuas, rachaduras]
	for k in n + 1:
		var p: Vector3 = _em(t, inicio + k * PASSO)[0]
		var bn := bioma(p)
		if not BIOMAS.has(bn):
			bn = "campina"
		var b: Array = BIOMAS[bn]
		cores.append(b[0])
		if t.get("ramal", false):
			# atalho: trilha estreita de terra batida (sem calçamento nem tábuas), sal e gelo rachados
			tipos.append(Vector3(0.0, 0.0, b[3]))
		else:
			tipos.append(Vector3(b[1], b[2], b[3]))
		biomas.append(bn)
	# média móvel de ±10 m: a troca de bioma vira uma passagem, não um corte
	var cs: Array = []
	var ps: Array = []
	for k in cores.size():
		var c := Color(0, 0, 0)
		var s := Vector3.ZERO
		var q := 0
		for j in range(maxi(0, k - 10), mini(cores.size(), k + 11)):
			c += cores[j]
			s += tipos[j]
			q += 1
		cs.append(c / float(q))
		ps.append(s / float(q))
	# quanto falta para a pista sumir em cada ponto: nas pontas (relevo.trilha_ponta) e onde ela chega
	# à praia ou a um lago. Vai no alfa da cor: o shader solta as pedras e rasga a terra aos poucos.
	var secos := PackedByteArray()
	for k in n + 1:
		var ps_k: Vector3 = _em(t, inicio + k * PASSO)[0]
		secos.append(1 if main.altura(ps_k) > RelevoScript.MAR_NIVEL + 0.35 and not main.em_lago(ps_k, 0.5) else 0)
	var some := PackedFloat32Array()
	some.resize(n + 1)
	var desde := SOME_AGUA
	for k in n + 1:
		desde = 0.0 if secos[k] == 0 else desde + PASSO
		some[k] = minf(desde / SOME_AGUA, RelevoScript.trilha_ponta(t, inicio + k * PASSO))
	desde = SOME_AGUA
	for k in range(n, -1, -1):
		desde = 0.0 if secos[k] == 0 else desde + PASSO
		some[k] = clampf(minf(desde / SOME_AGUA, some[k]), 0.0, 1.0)
	var trecho: Array = []
	for k in n + 1:
		var andado := inicio + k * PASSO
		var f := _em(t, andado)
		var p: Vector3 = f[0]
		var seco: bool = secos[k] == 1
		if seco:
			# as pontas afinam e afundam (a estrada some no chão em vez de acabar num corte)
			var ponta := minf(minf(k, n - k) * PASSO / 4.0, 1.0)
			if t["vila"]:
				ponta = minf(n - k, 4.0) / 4.0
			# trechos gastos: a trilha estreita e afunda no mato (some e volta), mais nos atalhos
			ponta = minf(ponta, RelevoScript.trilha_viva(t, andado))
			var cor_k: Color = cs[k]
			cor_k.a = some[k]
			trecho.append([p, andado, cor_k, ps[k], ponta, f[2], lados_em(t, andado, inicio)])
		if (not seco or k == n or trecho.size() * PASSO >= PEDACO) and trecho.size() >= 2:
			_malha(raiz, trecho, indice)
			# o próximo pedaço começa onde este acabou (sem fresta)
			trecho = [trecho[-1]] if seco else []
		elif not seco:
			trecho.clear()
	_enfeitar(t, indice, inicio, comp, biomas)


## Largura de cada beira (x = esquerda, y = direita) a `d` metros, já com a escala da trilha: cada beira
## alarga e estreita por conta própria (relevo.largura_lados); os atalhos têm metade da largura.
## Logo depois das pontes da vila (o desfiladeiro, calçado) a beira começa reta e vai soltando.
static func lados_em(t: Dictionary, d: float, inicio: float = 0.0) -> Vector2:
	var l: Vector2 = RelevoScript.largura_lados(t, d)
	if t["vila"]:
		l = Vector2.ONE.lerp(l, smoothstep(inicio, inicio + 14.0, d))
	return l * (ESCALA_RAMAL if t.get("ramal", false) else 1.0)


## [posição (y = 0), frente, lado] da trilha a `d` metros do começo.
func _em(t: Dictionary, d: float) -> Array:
	var r: Array = main.relevo.ponto_trilha(t, d)
	var f: Vector3 = r[1]
	return [r[0], f, Vector3(-f.z, 0, f.x)]


## Altura da pista (com o abaulado) a `x` metros do meio.
func _pista(q: Vector3, x: float) -> float:
	var u := clampf(x / (LARGURA * 0.5), -1.0, 1.0)
	return main.relevo.altura_malha(q) + ELEVA + ABAULADO * (1.0 - u * u)


func _seco(q: Vector3) -> bool:
	return main.altura(q) > RelevoScript.MAR_NIVEL + 0.5 and not main.em_lago(q, 1.0)


func _por(peca: String, b: String, xf: Transform3D) -> void:
	var chave := peca + "|" + (b if TINGIR.has(peca) else "")
	if not pecas.has(chave):
		var tinta := Color.WHITE
		if TINGIR.has(peca):
			var c: Color = BIOMAS[b][0]
			tinta = Color(c.r * 1.15, c.g * 1.15, c.b * 1.15, 0.6)
		pecas[chave] = [peca, tinta, []]
	pecas[chave][2].append(xf)


## Base girada: o x do modelo ao longo de `ao_longo`, escala por eixo.
func _base(ao_longo: Vector3, escala: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(-ao_longo.z, ao_longo.x)).scaled_local(escala)


## Peças do Tripo ao longo de uma trilha (sorteio próprio pela semente: o resto do mapa não muda).
func _enfeitar(t: Dictionary, indice: int, inicio: float, comp: float, biomas: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) * 131 + indice * 7919 + 17
	var meia := LARGURA * 0.5
	var fim := comp - 5.0
	var bio := func(d: float) -> String:
		return biomas[clampi(int(roundf((d - inicio) / PASSO)), 0, biomas.size() - 1)]
	# tufos de grama na beira (e um ou outro no meio dos atalhos): o mato invade a trilha
	_grama(t, rng, inicio, comp - 2.0, bio)
	if t.get("ramal", false):
		return
	# meio-fio de blocos nos biomas de pedra (com uma ou outra falha)
	var d := inicio + 2.0
	while d < fim:
		var b: String = bio.call(d)
		if DE_PEDRA.has(b) and COM_MEIO_FIO:
			for sgn in [-1.0, 1.0]:
				if rng.randf() < 0.08:
					continue
				var f := _em(t, d)
				var q: Vector3 = f[0] + f[2] * sgn * (_beira(t, d, sgn) + 0.12)
				if _seco(q):
					var base := _base(f[1], Vector3(4.3 * rng.randf_range(0.95, 1.05), 3.6, 1.9))
					base = base.rotated(Vector3.UP, rng.randf_range(-0.04, 0.04))
					_por("est_meio_fio", b, Transform3D(base, Vector3(q.x, main.altura(q) + 0.01, q.z)))
		d += 1.25
	# pedras de calçamento soltas por cima, meio enterradas
	d = inicio + 3.0
	while d < fim:
		var b: String = bio.call(d)
		if DE_PEDRA.has(b) and rng.randf() < 0.35 and rng.randf() < RelevoScript.trilha_ponta(t, d) * 1.4:
			var lm := lados_em(t, d)
			var x := rng.randf_range(-meia + 0.6, meia - 0.6) * minf(lm.x, lm.y)
			var f := _em(t, d)
			var q: Vector3 = f[0] + f[2] * x
			if _seco(q):
				var e := rng.randf_range(2.2, 2.8)
				var base := Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(e, e * 0.8, e))
				var peca := "est_calcamento_a" if rng.randf() < 0.6 else "est_calcamento_b"
				_por(peca, b, Transform3D(base, Vector3(q.x, _pista(q, x) - 0.07, q.z)))
		d += rng.randf_range(4.0, 8.0)
	# bordas dos biomas sem calçamento
	d = inicio + 3.0
	var vez := 1.0
	while d < fim:
		var b: String = bio.call(d)
		var passo := 6.0
		if BORDAS.has(b):
			var bd: Array = BORDAS[b]
			passo = float(bd[1])
			var lados: Array = [-1.0, 1.0] if bd[2] else [vez]
			vez = -vez
			for sgn in lados:
				if rng.randf() < 0.15:
					continue
				var f := _em(t, d + rng.randf_range(-0.8, 0.8))
				var q: Vector3 = f[0] + f[2] * sgn * (_beira(t, d, sgn) + rng.randf_range(0.7, 1.1))
				if _seco(q) and main.relevo.inclinacao(q) < 0.4:
					var base := _base(f[1], bd[3] * rng.randf_range(0.9, 1.1)).rotated(Vector3.UP, rng.randf_range(-0.15, 0.15))
					_por(bd[0], b, Transform3D(base, Vector3(q.x, main.altura(q) - 0.06, q.z)))
		d += passo
	# marcos e postes, alternando os lados; o primeiro marco da estrada da vila logo na saída
	for lista in [MARCOS, POSTES]:
		d = inicio + (3.0 if lista == MARCOS else 9.0)
		vez = 1.0 if lista == MARCOS else -1.0
		while d < fim:
			var b: String = bio.call(d)
			var passo := 25.0
			if lista.has(b):
				var m: Array = lista[b]
				passo = float(m[1])
				var f := _em(t, d)
				var q: Vector3 = f[0] + f[2] * vez * (_beira(t, d, vez) + 1.35)
				if _seco(q) and main.relevo.inclinacao(q) < 0.3:
					var olha: Vector3 = -f[2] * vez  # a frente da peça para a estrada
					var base := Basis(Vector3.UP, atan2(olha.x, olha.z) + rng.randf_range(-0.1, 0.1)).scaled_local(Vector3.ONE * float(m[2]))
					_por(m[0], b, Transform3D(base, Vector3(q.x, main.altura(q) - 0.05, q.z)))
				vez = -vez
			d += passo
	# cantinhos: sorteio próprio, para não mexer no resto da estrada
	var rc := RandomNumberGenerator.new()
	rc.seed = int(main.semente) * 173 + indice * 6101 + 5
	d = inicio + 20.0
	while d < fim - 8.0:
		var b: String = bio.call(d)
		if CANTOS.has(b):
			var c: Array = CANTOS[b][rc.randi() % CANTOS[b].size()]
			var sgn := -1.0 if rc.randf() < 0.5 else 1.0
			var f := _em(t, d)
			var q: Vector3 = f[0] + f[2] * sgn * (_beira(t, d, sgn) + rc.randf_range(2.0, 2.8))
			if _seco(q) and main.relevo.inclinacao(q) < 0.25 and main.dist_trilha(q) > meia + 0.8:
				var olha: Vector3 = -f[2] * sgn
				var base := Basis(Vector3.UP, atan2(olha.x, olha.z) + rc.randf_range(-0.5, 0.5)).scaled_local(Vector3.ONE * float(c[1]))
				_por(c[0], b, Transform3D(base, Vector3(q.x, main.altura(q) - 0.05, q.z)))
		d += CANTO_PASSO * rc.randf_range(0.7, 1.3)
	# placas: de direção na chegada de cada estrada; de aviso na saída das trilhas para os ninhos
	var placas: Array = [[fim - 4.0, "est_placa_direcao", 7.8]]
	if not t["vila"]:
		placas.append([inicio + 9.0, "est_placa_aviso", 6.0])
	for pl in placas:
		var f := _em(t, float(pl[0]))
		var q: Vector3 = f[0] + f[2] * (meia + 1.6)
		if _seco(q):
			var olha: Vector3 = -f[2]
			var base := Basis(Vector3.UP, atan2(olha.x, olha.z)).scaled_local(Vector3.ONE * float(pl[2]))
			_por(pl[1], bio.call(float(pl[0])), Transform3D(base, Vector3(q.x, main.altura(q) - 0.05, q.z)))


## Distância do meio até a beira do lado `sgn` (-1 esquerda, +1 direita) a `d` metros.
func _beira(t: Dictionary, d: float, sgn: float) -> float:
	var l := lados_em(t, d)
	return LARGURA * 0.5 * (l.x if sgn < 0.0 else l.y)


## Grama nas beiras das trilhas das terras verdes, em moitas, mais perto quando a trilha está gasta.
func _grama(t: Dictionary, rng: RandomNumberGenerator, de: float, ate: float, bio: Callable) -> void:
	var d := de + rng.randf_range(1.0, 4.0)
	while d < ate:
		var b: String = bio.call(d)
		if b in ["campina", "bosque", "charco", "vila"]:
			var f := _em(t, d)
			var lados := lados_em(t, d)
			var sgn := -1.0 if rng.randf() < 0.5 else 1.0
			var beira := LARGURA * 0.5 * (lados.x if sgn < 0.0 else lados.y)
			var viva := RelevoScript.trilha_viva(t, d)
			var dentro := rng.randf_range(-0.5, 0.6) - (1.0 - viva) * 1.2
			if t.get("ramal", false) and rng.randf() < 0.25:
				dentro = -beira  # no meio do atalho
			for j in rng.randi_range(1, 3):
				var q: Vector3 = f[0] + f[2] * sgn * (beira + dentro + rng.randf_range(-0.4, 0.4)) + f[1] * rng.randf_range(-0.7, 0.7)
				if _seco(q):
					var e := rng.randf_range(0.5, 0.85)
					var base := Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3.ONE * e)
					_por("nat_capim", b, Transform3D(base, Vector3(q.x, main.altura(q) - 0.02, q.z)))
		d += rng.randf_range(2.5, 6.0)


## Corte da estrada: [distância do meio (metros, + = lado), altura acima do chão].
## O meio-fio e o barranco têm altura misturada pelo calçamento (pedra alta, terra baixa).
func _perfil(pedras: float) -> Array:
	var m := LARGURA * 0.5
	# sem meio-fio: a beira desce até o chão (a terra batida se mistura com a grama)
	var guia := lerpf(0.05, 0.17, pedras) if COM_MEIO_FIO else -0.03
	var r: Array = [[-m - 0.7, -0.12], [-m - 0.22, guia], [-m - 0.02, guia], [-m + 0.06, ELEVA - 0.01]]
	var passos := 8
	for i in range(1, passos):
		var x := -m + 0.06 + (2.0 * (m - 0.06)) * float(i) / float(passos)
		var u := x / m
		r.append([x, ELEVA + ABAULADO * (1.0 - u * u)])
	r += [[m - 0.06, ELEVA - 0.01], [m + 0.02, guia], [m + 0.22, guia], [m + 0.7, -0.12]]
	return r


## Quanto subir cada ponto da pista (rente ao chão) para as dobras do relevo no meio dos quadrados não a
## furarem. A primeira e a última fileira só olham para os lados: o pedaço seguinte começa igual, sem fresta.
func _cobrir_dobras(pts: PackedVector3Array, colunas: int) -> PackedFloat32Array:
	var sobe := PackedFloat32Array()
	sobe.resize(pts.size())
	var ultima := pts.size() - colunas
	for a in pts.size():
		var vizinhos := []
		if a % colunas < colunas - 1:
			vizinhos.append(a + 1)
		if a < ultima:
			vizinhos.append(a + colunas)
			if a % colunas > 0:
				vizinhos.append(a + colunas - 1)  # a diagonal dos triângulos
		for b in vizinhos:
			var meio := (pts[a] + pts[b]) * 0.5
			var falta := minf(main.relevo.altura_malha(meio) - meio.y, DOBRA_MAX)
			if falta <= 0.0:
				continue
			for k in [a, b]:
				if b == a + 1 or (k >= colunas and k < ultima):
					sobe[k] = maxf(sobe[k], falta)
	return sobe


func _malha(raiz: Node3D, trecho: Array, indice: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var colunas := 0
	var pts := PackedVector3Array()  # no relevo
	var acima := PackedFloat32Array()
	var folga := 0.003 * float(indice % 4)  # estradas que se cruzam não piscam uma na outra
	for ponto in trecho:
		var p: Vector3 = ponto[0]
		var lado: Vector3 = ponto[5]
		var tipo: Vector3 = ponto[3]
		var ponta: float = ponto[4]
		var perfil := _perfil(tipo.x)
		colunas = perfil.size()
		for c in perfil:
			var lados: Vector2 = ponto[6]
			var x: float = c[0] * lerpf(0.55, 1.0, ponta) * (lados.x if c[0] < 0.0 else lados.y)
			var q: Vector3 = p + lado * x
			pts.append(Vector3(q.x, main.relevo.altura_malha(q), q.z))
			acima.append((float(c[1]) + folga) * ponta - 0.08 * (1.0 - ponta))
	var sobe := _cobrir_dobras(pts, colunas)
	var i := 0
	for ponto in trecho:
		var tipo: Vector3 = ponto[3]
		for c in _perfil(tipo.x):
			st.set_color(ponto[2])
			st.set_custom(0, Color(tipo.x, ponto[4], tipo.y, tipo.z))
			st.set_uv(Vector2(c[0], ponto[1]))
			st.add_vertex(pts[i] + Vector3(0, acima[i] + sobe[i], 0))
			i += 1
	for k in trecho.size() - 1:
		for c in colunas - 1:
			var a := k * colunas + c
			var b := a + colunas
			# ordem dos vértices com a face para cima (a normal gerada aponta para o céu)
			st.add_index(a)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(b + 1)
	st.generate_normals()
	st.generate_tangents()
	var malha := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = LONGE
	raiz.add_child(mi)
	metros += (trecho.size() - 1) * PASSO
	triangulos += (trecho.size() - 1) * (colunas - 1) * 2
