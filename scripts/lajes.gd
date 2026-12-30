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
## "kit#i" = a rocha i de um kit do Meshy (tools/importar_rochas_meshy.py: 4 rochas por .glb).
const PECAS := {"cliff_wall_tall": 0.36, "cliff_corner": 0.35, "cliff_low_ridge": 0.38,
	"pen_musgo#0": 0.33, "pen_musgo#1": 0.33, "pen_musgo#2": 0.33, "pen_musgo#3": 0.33,
	"pen_ruina#0": 0.3, "pen_ruina#2": 0.3, "pen_ruina#3": 0.3,
	"pen_laje#0": 0.34, "pen_laje#1": 0.34, "pen_laje#2": 0.34, "pen_laje#3": 0.34}
## Papéis: paredes altas, quinas (pontas salientes) e degraus baixos. Cada camada sorteia uma peça do
## seu papel (14 rochas ao todo): a mesma forma quase nunca aparece duas vezes lado a lado.
const ALTAS := ["cliff_wall_tall", "pen_musgo#0", "pen_musgo#1", "pen_musgo#3", "pen_laje#0", "pen_laje#1", "pen_laje#2", "pen_laje#3"]
const QUINAS := ["cliff_corner", "pen_musgo#2", "pen_laje#2", "pen_musgo#1"]
const BAIXAS := ["cliff_low_ridge", "pen_ruina#0", "cliff_low_ridge", "pen_musgo#2"]
## Ruínas cobertas de musgo (pilares de blocos): só nas terras verdes, de vez em quando no lugar de
## uma parede alta. O arco (pen_ruina#1) fica de fora dos paredões.
const RUINAS := ["pen_ruina#2", "pen_ruina#3"]
const VERDES := ["vila", "campina", "bosque", "charco"]
## Lado em que fica a face trabalhada do modelo (+1 = +Z do .glb, -1 = -Z).
const FRENTE := 1.0
## A pedra é a versão leve do kit (Modelos.LEVES, de tools/pedras_leves.py): 1.200 triângulos, com o relevo dos 8 a
## 10 mil da original na textura de normal e as bordas pintadas. O paredão empilha dezenas delas, e eram dois terços
## de tudo o que a placa desenhava. Ela vale em toda a tela do jogo (a câmera vê no máximo uns 64 m); a de longe, com
## metade dos triângulos, só aparece em cenas e no modo foto, e uma vira a outra aos poucos entre TROCA_DE e
## TROCA_ATE metros (fosco_troca.gdshaderinc), cada pedra pela própria distância.
const TROCA_DE := 112.0
const TROCA_ATE := 124.0
const LONGE := 190.0
const TRIS_LONGE := 600

## Espaço entre as amostras (metros) e quanto o chão precisa subir por metro para virar paredão.
const PASSO := 2.4
const INCLINACAO := 0.62
## Desnível mínimo (metros) em volta do ponto para valer um paredão.
const DESNIVEL := 1.5
## Uma coluna de rocha por célula deste tamanho na beira de cima (as peças são largas e se sobrepõem).
const CELULA := 4.0
## Tamanho dos blocos de malha (para o motor não desenhar o que está fora da tela).
const BLOCO := 32.0
## No plano de cima a rocha aparece só até esta distância (m) da queda; dali para dentro fica ENTERRA m debaixo do chão.
const BEIRA := 3.0
const ENTERRA := 0.12
## A que sai menos que RASA m só aparece até BEIRA_RASA m da queda: mais para dentro parecia uma telha caída no gramado.
const RASA := 0.6
const BEIRA_RASA := 1.0
const GIRO_MAX := 0.12
## Com menos da metade da altura debaixo do chão, a rocha está de pé em cima dele (serras): baixá-la a achatava.
const EM_PE := 0.5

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
static var _mats := {}
## Por peça: [malha, transform que leva a malha para uma caixa de 1 m com a base no chão, proporção
## natural (largura e fundo sobre a altura)]
static var _malhas := {}
static var _altos := {}


## Escolhe o lugar de cada pedra. Só conta, sem nó nenhum: costuma rodar noutra linha de execução (main.planejar), por isso
## não passa por Modelos.cena nem Modelos.leve, que guardam o que leem num lugar que o lobby também usa.
func planejar(semente: int) -> void:
	var relevo = main.relevo
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:lajes" % semente)
	_copias.clear()
	var feitos := {}
	var lim: float = main.MAPA_RAIO - 6.0
	var x := -lim
	while x <= lim:
		if main.desistir:
			return
		main._andou((x + lim) / (2.0 * lim))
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
			# a grade das colunas é torcida (as células não ficam em fila: rochas não alinhadas)
			var ta := alto + Vector3(sin(alto.z * 0.13 + 1.3) * 1.7, 0, cos(alto.x * 0.11 + 0.4) * 1.7)
			var cel := Vector2i(floori(ta.x / CELULA), floori(ta.z / CELULA))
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


## Monta debaixo de `pai` os paredões já planejados. Devolve quantas peças foram postas.
func montar(pai: Node3D) -> int:
	for chave in _copias:
		for peca in _copias[chave]:
			_multi(pai, "Penhascos_%d_%d_%s" % [chave.x, chave.y, peca.replace("#", "_")], peca, _copias[chave][peca])
	_copias.clear()
	return contagem


## Dois MultiMesh por bloco e por peça: a pedra e a versão de longe dela.
func _multi(pai: Node3D, nome: String, peca: String, lista: Array) -> void:
	var m: Array = _malha(peca)
	Modelos.cena(Modelos.leve_de("tripo/" + peca.get_slice("#", 0)))  # acerta os materiais do arquivo, uma vez só
	var malhas := [m[0], Modelos.leve(m[0], TRIS_LONGE)]
	var mms: Array = []
	var copias: Array = []
	var caixa := AABB()
	for c in lista:
		var t: Transform3D = (c[0] as Transform3D) * (m[1] as Transform3D)
		var cx: AABB = t * (m[0] as Mesh).get_aabb()
		caixa = cx if copias.is_empty() else caixa.merge(cx)
		copias.append(t)
	# o motor mede do meio do bloco e o shader mede de cada pedra: a folga entre os dois é a pedra mais afastada do meio
	var raio := 0.0
	for t in copias:
		raio = maxf(raio, (t as Transform3D).origin.distance_to(caixa.get_center()))
	for k in 2:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = malhas[k]
		mm.instance_count = lista.size()
		for i in lista.size():
			mm.set_instance_transform(i, copias[i])
			mm.set_instance_color(i, lista[i][1])
			mm.set_instance_custom_data(i, lista[i][2])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = nome + ["_perto", "_longe"][k]
		mmi.multimesh = mm
		mms.append(mm)
		mmi.material_override = material_de(peca, k + 1)
		if k == 0:
			mmi.visibility_range_end = TROCA_ATE + raio + 1.0
		else:
			mmi.visibility_range_begin = maxf(TROCA_DE - raio - 1.0, 1.0)
			mmi.visibility_range_end = LONGE
			mmi.visibility_range_end_margin = 20.0
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# a troca suave é do shader. A do motor passa pela transparência: as duas malhas ficavam meio transparentes ao
		# mesmo tempo e a rocha piscava andando
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		pai.add_child(mmi)
		if k == 1:
			Modelos.marcar_pedra(mmi, "tripo/" + peca, m[0], copias, mms)


## A malha da peça e o transform que a põe numa caixa de 1 × 1 × 1 m, centrada em x/z e com a
## base em y = 0 (a face trabalhada para -Z: para fora da encosta).
static func _malha(peca: String) -> Array:
	if _malhas.has(peca):
		return _malhas[peca]
	var partes := peca.split("#")
	var tmp: Node3D = load(Modelos.RAIZ + Modelos.leve_de("tripo/" + partes[0]) + ".glb").instantiate()
	var lista: Array = []
	Modelos._juntar_malhas(tmp, Transform3D.IDENTITY, lista)
	tmp.free()
	var qual := clampi(int(partes[1]) if partes.size() > 1 else 0, 0, lista.size() - 1)
	var malha: Mesh = lista[qual][0]
	var t: Transform3D = lista[qual][1]
	if FRENTE > 0.0:
		t = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * t
	var caixa: AABB = t * malha.get_aabb()
	var esc := Vector3(1.0 / maxf(caixa.size.x, 0.01), 1.0 / maxf(caixa.size.y, 0.01), 1.0 / maxf(caixa.size.z, 0.01))
	var centro := Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)
	var norm := Transform3D(Basis.from_scale(esc), -centro * esc) * t
	var prop := Vector2(caixa.size.x, caixa.size.z) / maxf(caixa.size.y, 0.01)
	_malhas[peca] = [malha, norm, prop]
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
	var c: Array = (CORES.get(bioma, CORES["vila"]) as Array).duplicate()
	c.append(bioma)
	return c


## Uma coluna de rocha do pé até o alto do desnível: camadas de rocha sorteadas entre as 14 peças
## (paredes altas, quinas e degraus), cada uma com o próprio tamanho, giro e uma leve inclinação, e
## encaixadas: afundam no chão e umas nas outras, sem degrau em grade. As emendas de uma coluna não
## alinham com as da vizinha (começo e altura das camadas sorteados), e de vez em quando a coluna
## fica sem rocha e a terra da encosta aparece.
func _coluna(copias: Dictionary, baixo: Vector3, alto: Vector3, sobe: Vector3, pe: float, topo: float, cores: Array, quina: bool, s: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = s
	var ao_longo := Vector3(-sobe.z, 0, sobe.x)
	var lado_base := cores[0] as Color
	var cima_base := cores[1] as Color
	var tinge := float(cores[2])
	var verde := VERDES.has(String(cores[3]))
	var desnivel := topo - pe
	# trechos sem pedra: a terra da encosta aparece entre os rochedos (só nos desníveis baixos)
	if desnivel < 3.5 and not quina and rng.randf() < 0.12:
		_pe_solto(copias, baixo, sobe, ao_longo, lado_base, cima_base, tinge, rng)
		return
	# poucas camadas grandes (menos "escadinha"): cada uma com a altura sorteada
	var alt_camada := clampf(desnivel * rng.randf_range(0.6, 0.95), 2.4, 7.0)
	var n := maxi(1, ceili((desnivel + 0.9) / (alt_camada * 0.8)))
	alt_camada = (desnivel + 0.9) / (n * 0.8)
	var desvio := rng.randf_range(-0.7, 0.7)
	# começo afundado e sorteado: as emendas não ficam na mesma altura nas colunas vizinhas
	var y := pe - rng.randf_range(0.4, 1.5)
	# tamanho e giro mais soltos (14/12): as mesmas rochas em fila, do mesmo tamanho e viradas para o
	# mesmo lado, ficavam perceptíveis na beira das chapadas
	var tamanho := rng.randf_range(0.6, 1.6)
	var ultima_peca := ""
	for i in n:
		var ultima := i == n - 1
		var alt := alt_camada * rng.randf_range(0.85, 1.2)
		if ultima:
			# o alto da última encosta na beira de cima (o musgo do modelo fica rente ao chão)
			alt = maxf(topo + rng.randf_range(0.05, 0.3) - y, 1.0)
		var peca: String = ALTAS[rng.randi() % ALTAS.size()]
		if peca == ultima_peca:
			peca = ALTAS[(ALTAS.find(peca) + 1 + rng.randi() % (ALTAS.size() - 1)) % ALTAS.size()]
		ultima_peca = peca
		if verde and rng.randf() < 0.22:
			peca = RUINAS[rng.randi() % RUINAS.size()]
		if (ultima and quina) or (not ultima and rng.randf() < 0.18):
			peca = QUINAS[rng.randi() % QUINAS.size()]
		var prop := proporcao(peca)
		var comp := clampf(alt * prop.x * rng.randf_range(0.8, 1.2) * tamanho, alt * 0.9, alt * 2.6)
		var fundo := clampf(alt * prop.y * rng.randf_range(0.8, 1.15), alt * 0.55, alt * 1.7)
		var f := clampf((y + alt * 0.5 - pe) / maxf(desnivel, 0.1), 0.0, 1.0)
		var frente: Vector3 = baixo.lerp(alto, f)
		# a frente da rocha fica um pouco para fora da linha da encosta; o corpo entra no morro
		var base := frente + sobe * (fundo * 0.42 - 0.45 + rng.randf_range(-0.45, 0.45)) + ao_longo * (desvio + rng.randf_range(-0.6, 0.6))
		base.y = y
		var giro := rng.randf_range(-0.85, 0.85)
		if peca in QUINAS:
			giro += rng.randf_range(-0.5, 0.5)
		var lado := _variar(lado_base, rng)
		# a de cima quase de prumo (senão a ponta da rocha sai para fora da beira)
		var incl := Vector2(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.12, 0.06)) * (0.35 if ultima else 1.0)
		_por(copias, peca, base, sobe.rotated(Vector3.UP, giro), Vector3(comp, alt, fundo), lado, cima_base, tinge, 1.0 if ultima else 0.45, incl)
		_enterrar(copias[peca].back(), peca, alto, sobe, desnivel, GIRO_MAX)
		contagem += 1
		# degrau entre esta camada e a de cima: um patamar de rocha baixa encaixado na frente da próxima
		if not ultima and rng.randf() < 0.45:
			var yd := y + alt * rng.randf_range(0.7, 0.85) - 0.35
			var fd := clampf((yd - pe) / maxf(desnivel, 0.1), 0.0, 1.0)
			var bd := baixo.lerp(alto, fd) - sobe * rng.randf_range(0.0, 0.8) + ao_longo * rng.randf_range(-1.6, 1.6)
			bd.y = yd
			_baixa(copias, bd, sobe, rng.randf_range(2.4, 4.6), lado, cima_base, tinge, 0.8, rng)
		y += alt * rng.randf_range(0.72, 0.86)
	# bloco de fundo, enterrado atrás das camadas: fecha as frestas entre uma coluna e a outra
	# (sempre: com as rochas giradas e soltas, sem ele a terra esticada da encosta aparecia nas frestas)
	if desnivel > 2.0:
		var h := desnivel * rng.randf_range(0.7, 0.95)
		var peca: String = ALTAS[rng.randi() % ALTAS.size()]
		var prop := proporcao(peca)
		var c := clampf(h * prop.x * rng.randf_range(0.9, 1.3), h * 1.2, h * 2.4)
		var q := baixo.lerp(alto, 0.5) + sobe * (c * 0.35) + ao_longo * rng.randf_range(-1.8, 1.8)
		q.y = pe + desnivel * rng.randf_range(0.05, 0.2)
		# o alto dele nunca passa do chão de cima: ele tem até 40 m de largura e entrava no gramado da vila
		var alto_h := minf(h, topo - 0.3 - q.y)
		_por(copias, peca, q, sobe.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6)), Vector3(c, alto_h, h * 0.9), lado_base.darkened(rng.randf_range(0.15, 0.3)), cima_base, tinge, 0.6, Vector2.ZERO)
		_enterrar(copias[peca].back(), peca, alto, sobe, desnivel, 0.0)
		contagem += 1
	_pe_solto(copias, baixo, sobe, ao_longo, lado_base, cima_base, tinge, rng, desnivel > 3.0)


## A rocha do alto é larga e funda (até uns 30 m no desfiladeiro da vila). O que passa da beira para dentro do plano
## tem de ficar debaixo do chão: senão aparece no gramado como uma laje gigante, até dentro da muralha. Ela gira em
## volta da beira (até `giro_max`), que assim continua com a pedra à mostra; o que ainda sobrar, baixa a rocha.
func _enterrar(copia: Array, peca: String, alto: Vector3, sobe: Vector3, desnivel: float, giro_max: float) -> void:
	var t: Transform3D = copia[0]
	var tam := t.basis.get_scale()
	var largo := maxf(tam.x, tam.z)
	if largo < 2.0:
		return
	var relevo = main.relevo
	var topo: float = relevo.altura(alto)
	if t.origin.y + tam.y + largo * 0.1 < topo:
		return  # camada de baixo: nem chega ao plano
	var giro := 0.0
	var fica := 1.0
	for passada in (2 if giro_max > 0.0 else 1):
		if passada == 1:
			if giro <= 0.0:
				return
			var beira := Vector3(alto.x, topo, alto.z)
			var b := Basis(Vector3.UP.cross(sobe), minf(giro, giro_max))
			t = Transform3D(b, beira - b * beira) * t
			fica = 1.0
		var raso := 0.0
		var giro_raso := giro
		var fica_raso := fica
		for p in t * _alto_de(peca, 10 if largo > 8.0 else 5):
			if p.y < topo - 1.5:
				continue
			var chao: float = relevo.altura(p)
			var sai := p.y - chao + ENTERRA
			# no chão de baixo e na própria encosta (a até BEIRA m da queda) a rocha é para aparecer
			if sai <= 0.0 or chao < topo - desnivel * 0.5 or relevo.altura(p - sobe * BEIRA_RASA) < chao - BEIRA_RASA * INCLINACAO * 0.7:
				continue
			var g := sai / maxf((p - alto).dot(sobe), BEIRA)
			var f := 1.0 - sai / maxf(p.y - t.origin.y, sai)  # quanto da rocha está debaixo do chão ali
			if f < EM_PE:
				continue
			giro_raso = maxf(giro_raso, g)
			fica_raso = minf(fica_raso, f)
			if relevo.altura(p - sobe * BEIRA) < chao - BEIRA * INCLINACAO * 0.7:
				raso = maxf(raso, sai)
				continue
			giro = maxf(giro, g)
			fica = minf(fica, f)
		if raso < RASA + ENTERRA:
			giro = giro_raso
			fica = fica_raso
	t.basis.y *= maxf(fica, 0.2)
	copia[0] = t


## O alto da peça na caixa de 1 m: o ponto mais alto em cada quadradinho de uma grade de `n` × `n`.
static func _alto_de(peca: String, n: int) -> PackedVector3Array:
	var chave := "%s %d" % [peca, n]
	if not _altos.has(chave):
		var m: Array = _malha(peca)
		var cel := {}
		for v in (m[1] as Transform3D) * (m[0] as Mesh).get_faces():
			var k := Vector2i(floori(v.x * n), floori(v.z * n))
			if not cel.has(k) or v.y > cel[k].y:
				cel[k] = v
		_altos[chave] = PackedVector3Array(cel.values())
	return _altos[chave]


## Tom de uma rocha: mais clara ou mais escura e puxando um pouco para o quente ou o frio.
static func _variar(c: Color, rng: RandomNumberGenerator) -> Color:
	var v := c.darkened(rng.randf_range(0.0, 0.28)) if rng.randf() < 0.7 else c.lightened(rng.randf_range(0.0, 0.12))
	var t := rng.randf_range(-1.0, 1.0) * 0.05
	return Color(clampf(v.r + t, 0, 1), v.g, clampf(v.b - t, 0, 1), v.a)


## Pé do paredão: degraus baixos e lajes meio enterrados, a rocha entra no chão (e na névoa) aos poucos.
func _pe_solto(copias: Dictionary, baixo: Vector3, sobe: Vector3, ao_longo: Vector3, lado_base: Color, cima_base: Color, tinge: float, rng: RandomNumberGenerator, dois := false) -> void:
	for k in (2 if dois else 1):
		if k == 1 and rng.randf() < 0.4:
			continue
		var pp := baixo - sobe * rng.randf_range(0.6, 2.4) * (k + 1) + ao_longo * rng.randf_range(-1.8, 1.8)
		var c2 := rng.randf_range(2.6, 5.8)
		pp.y = main.relevo.altura(pp) - c2 * rng.randf_range(0.06, 0.14)
		_baixa(copias, pp, sobe, c2, lado_base.darkened(rng.randf_range(0.0, 0.15)), cima_base, tinge, 0.7, rng)


## Um degrau baixo (laje ou crista) de comprimento `c`, sorteado entre as peças baixas, girado à vontade.
func _baixa(copias: Dictionary, base: Vector3, sobe: Vector3, c: float, lado: Color, cima: Color, tinge: float, quanto: float, rng: RandomNumberGenerator) -> void:
	var peca: String = BAIXAS[rng.randi() % BAIXAS.size()]
	var prop := proporcao(peca)
	var h := c / maxf(prop.x, 0.5) * rng.randf_range(0.55, 0.9)
	if peca == "cliff_low_ridge":
		h = c * rng.randf_range(0.2, 0.34)
	var giro := rng.randf_range(-0.8, 0.8) + (PI if rng.randf() < 0.25 else 0.0)
	var incl := Vector2(rng.randf_range(-0.14, 0.14), rng.randf_range(-0.14, 0.14))
	_por(copias, peca, base, sobe.rotated(Vector3.UP, giro), Vector3(c, h, c * prop.y / maxf(prop.x, 0.5) * rng.randf_range(0.8, 1.1)), lado, cima, tinge, quanto, incl)
	contagem += 1


## Proporção natural da peça: (largura, fundo) divididos pela altura (para não esticar a rocha).
static func proporcao(peca: String) -> Vector2:
	return _malha(peca)[2]


## Guarda uma cópia da peça com a base em `base`, com as costas viradas para `ez` (para dentro do
## morro) e com o tamanho `tam` (metros). custom = [tom do alto, quanto tingir] + quanto do alto.
func _por(copias: Dictionary, peca: String, base: Vector3, ez: Vector3, tam: Vector3, lado: Color, cima: Color, tinge: float, quanto: float, incl := Vector2.ZERO) -> void:
	if not copias.has(peca):
		copias[peca] = []
	# eixo x refeito a partir de z: a base precisa ser destra, senão a peça sai espelhada e com as
	# faces do avesso (só se via o lado de dentro)
	var x := Vector3.UP.cross(ez).normalized()
	var b := Basis(x * tam.x, Vector3.UP * tam.y, ez.normalized() * tam.z)
	# leve inclinação (de lado e para a frente/trás): a rocha não fica de prumo como um tijolo
	if incl != Vector2.ZERO:
		b = Basis(ez.normalized(), incl.x) * Basis(x, incl.y) * b
	# a cor da instância leva o tom do lado (rgb) e quanto tingir (a)
	copias[peca].append([Transform3D(b, base), Color(lado.r, lado.g, lado.b, tinge), Color(cima.r, cima.g, cima.b, quanto)])


## Material de uma peça: a textura e o relevo (normal) dos modelos do usuário, fosco; nos biomas que
## pedem, a rocha é tingida (lados na cor da instância, alto na cor guardada no custom). `papel` = 1 para a pedra e 2
## para a de longe, que trocam aos poucos; 0 = sem troca.
static func material_de(peca: String, papel: int = 0) -> ShaderMaterial:
	var chave := "%s:%d" % [peca, papel]
	if _mats.has(chave):
		return _mats[chave]
	var m := ShaderMaterial.new()
	_mats[chave] = m
	m.shader = _shader_pedra()
	m.set_shader_parameter("troca", Vector3(TROCA_DE, TROCA_ATE, papel))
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
#include "res://scripts/fosco_troca.gdshaderinc"
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic;
uniform bool tem_relevo = true;
uniform float media = 0.36;
varying vec3 cima;
varying float quanto;
varying float alto;
varying float tinge;
float ruido_v(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
float mancha(vec2 p) {
	return ruido_v(p) * 0.65 + ruido_v(p * 2.3 + 1.7) * 0.35;
}
void vertex() {
	cima = INSTANCE_CUSTOM.rgb;
	quanto = INSTANCE_CUSTOM.a;
	tinge = COLOR.a;
	// normal no mundo (com a escala desigual da peça): para saber o que está virado para cima
	alto = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	v_troca = troca_parte(MODEL_MATRIX[3].xyz, MAIN_CAM_INV_VIEW_MATRIX[3].xyz);
	VERTEX *= troca_vale(v_troca);
}
void fragment() {
	if (troca_apaga(v_troca, FRAGCOORD.xy)) {
		discard;
	}
	if (!IN_SHADOW_PASS && fosco_janela(VERTEX, INV_VIEW_MATRIX, PROJECTION_MATRIX) > fosco_bayer(FRAGCOORD.xy)) {
		discard;
	}
	vec3 t = fosco_calma(texture(textura, UV).rgb, media * 0.42);
	float luz = clamp(dot(t, vec3(0.3, 0.59, 0.11)) / media, 0.35, 1.6);
	float topo = smoothstep(0.45, 0.8, alto) * quanto;
	vec3 tingida = mix(COLOR.rgb, cima, topo) * luz;
	vec3 alb = mix(t, tingida, tinge);
	// cor no mundo, não na peça: um tom que muda devagar pela encosta (manchas largas, mais quente ou
	// mais frio) e pela altura (o pé mais escuro e frio, o alto mais claro), contínuo de uma rocha
	// para a outra; a emenda entre as peças some
	vec3 w = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float m1 = mancha(w.xz * 0.021 + vec2(w.y * 0.03, 0.0));
	float m2 = mancha(w.zx * 0.057 + vec2(3.7, w.y * 0.06));
	alb *= 0.84 + 0.3 * m1 + 0.1 * (m2 - 0.5);
	alb = mix(alb, alb * vec3(1.07, 1.0, 0.9), smoothstep(0.45, 0.8, m2) * 0.6);
	alb = mix(alb, alb * vec3(0.9, 0.95, 1.05), smoothstep(0.55, 0.2, m1) * 0.4);
	float alt_mundo = smoothstep(-16.0, 14.0, w.y);
	alb *= mix(0.86, 1.06, alt_mundo);
	if (tem_relevo) {
		NORMAL_MAP = texture(relevo, UV).rgb;
		NORMAL_MAP_DEPTH = fosco_oclusao_cor.a;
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
