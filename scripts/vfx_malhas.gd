## Caixa de peças 3D dos efeitos novos (colossos, armas, habilidades, elementos). SÓ VISUAL: roda em cada máquina,
## não mexe em vida nem em dano. Malhas facetadas (tools/malhas_vfx.gd) + shaders em scripts/vfx/ + texturas de cálculo
## (tools/texturas_vfx.py). Cada peça é um nó só, anda sozinha pelo relógio `t` do shader e se apaga no fim.
##
## Todas são estáticas e começam por `raiz` (o main, ou qualquer nó dentro dele: é por ele que se acha o relevo).
## `pal` é uma paleta de VfxColossos.paleta / Elementos.paleta / C.paleta (nucleo, energia, borda, fumaca, acento) e
## pode trazer "materia": "pedra" (padrão), "gelo", "magma", "lodo", "bronze", "fio", "agua", "raio" ou "sombra".
## "materia_faixa" (Color) faz da pedra um arenito: as camadas deitadas, com esta cor na clara.
## `op` é opcional; toda peça aceita "atraso" (s) e "brilho" (1 = normal). Medidas em metros: serve do martelo do
## jogador (raio 1,2) ao colosso (raio 15). A quantidade cai pela metade na Qualidade baixa (`C.n`).
##
##   espinhos(raiz, lista, pal, op)          pedras/cristais em lugares dados: [{pos, altura, largura, pende, atraso}]
##   linha_espinhos(raiz, de, dir, pal, op)  fila que corre para a frente, cada uma maior (leque opcional)
##   flor(raiz, pos, raio, pal, op)          touceira que abre para fora em volta do ponto
##   lajes(raiz, pos, raio, pal, op)         o chão quebra em placas que saltam e tombam
##   cratera / fenda                         rachadura quente em roda / em risco comprido
##   petalas / coluna                        estouro em pontas / riscos de luz em pé
##   linguas(pai, raio, altura, pal, op)     fogo que pega num corpo e anda com ele
##   jato(raiz, pos, raio, altura, pal, op)  terra, neve, lodo… que salta em pontas (opaca, recebe a luz da cena)
##   onda(raiz, pos, rumo, de, ate, ang, pal, op)  parede de ar, poeira ou som que corre em arco ou em roda
##   sulco(raiz, centro, rumo, raio, ...)    rachadura quente dobrada em arco (mão que raspa o chão)
##   suspensas(raiz, pos, de, ate, pal, op)  pedras que se soltam do chão e tremem no ar: depois .explodir(), .soprar(), .cair()
##   rolantes(raiz, lista, pal, op)          matacões que rolam e param: [{pos, vel, tam, atraso}]
##   pecas(raiz, lista, pal, op)             blocos, lajes, pilares, sinos… um a um: brotam, balançam, tombam ou desabam
##   friso(raiz, pos, raio, pal, op)         letras de sino gravadas no chão, que acendem quando o som passa
##   vibra(raiz, pos, raio, pal, op)         o chão soa: o pó dança e para em linhas (roda, ou faixa que alarga)
##   aneis(raiz, lista, pal, op)             som que se vê: argolas de pó que saem da boca do sino
##   aro(raiz, pos, raio, pal, op)           aro de bronze que salta, roda como moeda e se parte em gomos
##   crescente(raiz, pos, rumo, raio, de, ate, pal, op)  pincelada larga atrás do que gira em volta do colosso
##   coroa / vagalhao / jorro                lodo em pé: respingo em coroa, onda grossa (reta, em arco ou em roda), coluna que sobe
##   poca(raiz, pos, raio, pal, op)          mancha de lodo que se espalha, borbulha e seca
##   bolha(raiz, pos, raio, pal, op) / bola  bolha que incha e estoura; bola de lodo que voa em arco e pinga
##   poeira / estilhacos / faiscas / clarao  rolos de poeira, pedaços, riscos, chão aceso + luz curta
##   aviso(raiz, zona, tempo, pal, op)       aviso de golpe no chão na forma do golpe (golpes_colossos.gd)
##   rastro(no, ...) / solta(...) / projetil(...)  fita presa a um osso, peça na mão, peça que voa em arco
##   impacto(raiz, pos, raio, pal, op)       a receita pronta: junta as de cima na ordem certa
extends RefCounted

const Efeitos = preload("res://scripts/efeitos.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const DIR := "res://scripts/vfx/"
const MALHAS := "res://assets/efeitos/malhas/"
const MATERIAS := ["pedra", "gelo", "magma", "lodo", "bronze", "fio", "agua", "raio", "sombra"]
## Canal de vfx_petalas.png: o recorte da beira do estouro.
const PONTAS := {"chama": Vector4(1, 0, 0, 0), "lasca": Vector4(0, 1, 0, 0), "agulha": Vector4(0, 0, 1, 0), "onda": Vector4(0, 0, 0, 1)}

static var _cache := {}


# ---------------------------------------------------------------- pedras e cristais que nascem do chão

## Pedras pontudas em lugares escolhidos. `lista`: Array de Dictionary com
##   "pos" (Vector3, no chão), "altura" (m), "largura" (m; 0,45 da altura), "pende" (Vector3 no plano: para onde a ponta
##   vai, em m por m de altura), "atraso" (s), "dura" (s a mais de pé).
## op: "forma" ("espinho"; "cristal"), "vida" (1,3), "some" (0,5), "sobe" (0,13), "esfria" (0,9), "fim" ("afunda";
##   "esfarela"), "sombra" (true).
static func espinhos(raiz: Node, lista: Array, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz) or lista.is_empty():
		return null
	var mat_nome := materia_de(pal, op)
	var forma: String = op.get("forma", "cristal" if mat_nome in ["gelo", "raio"] else "espinho")
	var variantes := 4 if forma == "espinho" else 3 if forma == "cristal" else 1
	var no := Node3D.new()
	no.name = "Espinhos"
	raiz.add_child(no)
	no.global_position = lista[0]["pos"]
	var vida := float(op.get("vida", 1.3))
	var some := float(op.get("some", 0.5))
	var ultimo := 0.0
	var m := _mat("espinho", pal, op)
	_por_materia(m, pal, op, raiz, no.global_position)
	m.set_shader_parameter("nasce", 1 if forma == "cristal" or mat_nome == "sombra" else 0)
	m.set_shader_parameter("fim", 1 if String(op.get("fim", "esfarela" if mat_nome in ["gelo", "sombra", "raio", "agua"] else "afunda")) == "esfarela" else 0)
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("some", some)
	m.set_shader_parameter("sobe", float(op.get("sobe", 0.13)))
	m.set_shader_parameter("esfria", float(op.get("esfria", 0.9)))
	var terreno := Efeitos._terreno(raiz)
	for v in variantes:
		var minhas: Array = []
		for i in lista.size():
			if (i * 7 + lista.size()) % variantes == v:
				minhas.append(lista[i])
		if minhas.is_empty():
			continue
		var mm := _multi(_malha("%s_%d" % [forma, v] if variantes > 1 else forma), minhas.size())
		var maior := 0.0
		var caixa := AABB(Vector3.ZERO, Vector3.ZERO)
		for i in minhas.size():
			var e: Dictionary = minhas[i]
			var alt := float(e.get("altura", 1.0))
			var larg := float(e.get("largura", alt * 0.45)) / 0.55
			var pos: Vector3 = _no_chao(terreno, e["pos"])
			var pende: Vector3 = e.get("pende", Vector3.ZERO)
			var cima := (Vector3.UP + Vector3(pende.x, 0, pende.z)).normalized()
			var lado := cima.cross(Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)).normalized()
			var b := Basis(lado * larg, cima * alt, lado.cross(cima) * larg)
			var local := pos - no.global_position
			mm.set_instance_transform(i, Transform3D(b, local))
			var atraso := float(e.get("atraso", 0.0))
			var mais := float(e.get("dura", 0.0))
			mm.set_instance_custom_data(i, Color(atraso, randf(), mais, 0.0))
			ultimo = maxf(ultimo, atraso + mais)
			maior = maxf(maior, alt)
			caixa = caixa.expand(local) if i > 0 else AABB(local, Vector3.ZERO)
		var mi := _no_multi(no, mm, m, caixa.grow(maior * 1.6))
		if bool(op.get("sombra", true)) and maior > 1.1 and not C.baixa():
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_relogio(no, m, ultimo + vida + some + 0.1, op)
	return no


## Fila de pedras que corre de `de` na direção `dir`, cada uma maior e mais caída para a frente; a última é a maior.
## op: "qtd" (7), "passo" (m; altura média·0,55), "de_altura" (0,8), "ate_altura" (2,2), "pende" (0,55), "intervalo"
##   (0,09 s), "leque" (1; 3 = três filas abrindo), "abre" (rad entre as filas, 0,38), "torto" (0,18), "pares" (true:
##   pedras menores dos lados), "fenda" (true: rachadura quente por baixo), "lascas" (true) e as de `espinhos`.
static func linha_espinhos(raiz: Node, de: Vector3, dir: Vector3, pal: Dictionary, op: Dictionary = {}) -> void:
	if not C.ok(raiz):
		return
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var qtd := maxi(2, int(op.get("qtd", 7)))
	var a0 := float(op.get("de_altura", 0.8))
	var a1 := float(op.get("ate_altura", 2.2))
	var passo := float(op.get("passo", (a0 + a1) * 0.5 * 0.55))
	var pende := float(op.get("pende", 0.55))
	var intervalo := float(op.get("intervalo", 0.09))
	var filas := maxi(1, int(op.get("leque", 1)))
	var abre := float(op.get("abre", 0.38))
	var torto := float(op.get("torto", 0.18))
	var lista: Array = []
	for f in filas:
		var rumo := dir.rotated(Vector3.UP, (f - (filas - 1) * 0.5) * abre)
		var lado := Vector3(-rumo.z, 0, rumo.x)
		var fraco := 1.0 if f == (filas - 1) / 2 or filas == 1 else 0.82
		for i in qtd:
			var k := float(i) / (qtd - 1)
			var alt := lerpf(a0, a1, pow(k, 1.35)) * fraco * (1.22 if i == qtd - 1 else 1.0)
			var desvio := lado * randf_range(-torto, torto) * alt
			var pos := de + rumo * passo * (i + 0.35 * k) + desvio
			var at := intervalo * i
			lista.append({"pos": pos, "altura": alt, "largura": alt * randf_range(0.44, 0.56),
					"pende": rumo * (pende * randf_range(0.75, 1.15)) + lado * randf_range(-0.2, 0.2), "atraso": at})
			if bool(op.get("pares", true)) and not C.baixa():
				for l in [-1.0, 1.0]:
					var a2 := alt * randf_range(0.4, 0.62)
					lista.append({"pos": pos + lado * l * alt * randf_range(0.26, 0.4) - rumo * alt * randf_range(0.05, 0.2), "altura": a2,
							"pende": rumo * pende * 0.7 + lado * l * randf_range(0.35, 0.7), "atraso": at + randf_range(0.02, 0.05)})
		var comp := passo * (qtd + 0.35)
		if bool(op.get("fenda", true)):
			fenda(raiz, de - rumo * passo * 0.6, de + rumo * comp, (a0 + a1) * 0.42, pal,
					_com(op, {"abre": intervalo * qtd, "vida": float(op.get("vida", 1.3)) + intervalo * qtd + 1.0}))
	espinhos(raiz, lista, pal, op)
	if bool(op.get("lascas", true)):
		for i in range(1, qtd, 2):
			var k := float(i) / (qtd - 1)
			var alt := lerpf(a0, a1, k)
			var onde := de + dir * passo * (i + 0.35 * k)
			estilhacos(raiz, onde, alt * 0.35, pal, _com(op, {"qtd": 5 + int(5 * k), "tam": alt * 0.13, "vel": 3.4 * sqrt(alt), "dir": dir, "atraso": float(op.get("atraso", 0.0)) + intervalo * i}))
	var fim := de + dir * passo * (qtd - 0.6)
	poeira(raiz, fim, a1 * 0.6, pal, _com(op, {"atraso": float(op.get("atraso", 0.0)) + intervalo * (qtd - 1), "qtd": 9}))


## Touceira de pedras ou cristais que abre para fora em volta de `pos` (a maior no meio ou um anel vazio).
## op: "qtd" (12), "altura" (raio·0,9), "pende" (0,75), "vazio" (0: raio livre no meio, em fração), "aneis" (2),
##   "onda" (0,12 s do centro à beira), "centro" (true: uma pedra grande no meio) e as de `espinhos`.
static func flor(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var qtd := C.n(int(op.get("qtd", 12)))
	var alt := float(op.get("altura", raio * 0.9))
	var pende := float(op.get("pende", 0.75))
	var vazio := clampf(float(op.get("vazio", 0.0)), 0.0, 0.95)
	var aneis := maxi(1, int(op.get("aneis", 2)))
	var onda := float(op.get("onda", 0.12))
	var lista: Array = []
	if bool(op.get("centro", vazio < 0.05)):
		lista.append({"pos": pos, "altura": alt * 1.15, "pende": op.get("rumo", Vector3.ZERO)})
	for a in aneis:
		var r := raio * lerpf(maxf(vazio, 0.3), 0.86, float(a) / maxf(1.0, aneis - 1.0)) if aneis > 1 else raio * maxf(vazio, 0.6)
		var n := maxi(3, int(round(qtd * (r / raio) / (aneis * 0.62))))
		var g := randf() * TAU
		for i in n:
			var ang := g + TAU * (i + randf_range(-0.28, 0.28)) / n
			var d := Vector3(cos(ang), 0, sin(ang))
			var h := alt * lerpf(0.95, 0.5, float(a) / maxf(1.0, aneis - 1.0) if aneis > 1 else 0.3) * randf_range(0.75, 1.2)
			lista.append({"pos": pos + d * r * randf_range(0.88, 1.12), "altura": h, "largura": h * randf_range(0.36, 0.52),
					"pende": d * pende * randf_range(0.7, 1.25) + op.get("rumo", Vector3.ZERO), "atraso": onda * r / raio + randf() * 0.03})
	return espinhos(raiz, lista, pal, op)


# ---------------------------------------------------------------- chão quebrado

## O chão quebra em placas que saltam, tombam para fora e assentam; no fim voltam para o lugar.
## op: "raio2" (m: outro meio-tamanho, na direção `rumo`, para quebra comprida), "rumo" (Vector3), "ergue" (raio·0,2),
##   "inclina" (0,6 rad), "grossura" (raio·0,11), "crista" (0,6), "falta" (0,16), "arco" (rad para cada lado de `rumo`),
##   "vida" (1,7), "some" (0,6), "esfria" (0,8).
static func lajes(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat("laje", pal, op)
	_por_materia(m, pal, op, raiz, pos)
	var r2 := float(op.get("raio2", raio))
	m.set_shader_parameter("raio", Vector2(r2, raio) / 0.92)
	m.set_shader_parameter("grossura", float(op.get("grossura", clampf(raio * 0.11, 0.12, 0.9))))
	m.set_shader_parameter("ergue", float(op.get("ergue", raio * 0.2)))
	m.set_shader_parameter("inclina", float(op.get("inclina", 0.6)))
	m.set_shader_parameter("crista", float(op.get("crista", 0.6)))
	m.set_shader_parameter("falta", float(op.get("falta", 0.16)))
	m.set_shader_parameter("arco", Vector2(0.0, float(op.get("arco", 7.0))))
	var vida := float(op.get("vida", 1.7))
	var some := float(op.get("some", 0.6))
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("some", some)
	m.set_shader_parameter("esfria", float(op.get("esfria", 0.8)))
	var mi := _peca(raiz, "Lajes", _malha("lajes"), m, pos, _rumo(op))
	mi.custom_aabb = AABB(Vector3(-r2, -2.0, -raio) * 1.3, Vector3(r2 * 2.0, 6.0, raio * 2.0) * 1.3)
	if raio > 2.0 and not C.baixa():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_relogio(mi, m, vida + some + 0.35, op)
	return mi


## Rachadura quente em roda, com ramos para fora. `raio` é até onde vão os ramos.
## op: "abre" (0,2 s), "vida" (2,8), "esfria" (0,9), "abertura" (1), "fundura" (raio·0,12), "arco" (rad, em volta de
##   `rumo`), "rumo" (Vector3).
static func cratera(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	return _rachadura(raiz, pos, Vector2(raio, raio), false, pal, op)


## Rachadura quente comprida, de `de` até `ate`, com `largura` total (ramos inclusos).
static func fenda(raiz: Node, de: Vector3, ate: Vector3, largura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var d := ate - de
	d.y = 0.0
	var o := _com(op, {"rumo": d, "fundura": float(op.get("fundura", largura * 0.18))})
	return _rachadura(raiz, (de + ate) * 0.5, Vector2(maxf(0.3, d.length() * 0.5), largura), true, pal, o)


## Sulco quente em arco, em volta de `centro`: de `de_ang` até `ate_ang` (rad, a partir de `rumo`, crescendo para a
## direita de quem olha para `rumo`), a `raio` m. Abre nesse sentido (`ate_ang` menor que `de_ang` = para a esquerda).
static func sulco(raiz: Node, centro: Vector3, rumo: Vector3, raio: float, de_ang: float, ate_ang: float, largura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var base := _angulo(rumo) + (de_ang + ate_ang) * 0.5
	var sentido := signf(ate_ang - de_ang)
	var pos := centro + Vector3(cos(base), 0, sin(base)) * raio
	var tangente := Vector3(-sin(base), 0, cos(base)) * sentido
	var o := _com(op, {"rumo": tangente, "curva": sentido / raio, "fundura": float(op.get("fundura", largura * 0.18))})
	return _rachadura(raiz, pos, Vector2(maxf(0.3, absf(ate_ang - de_ang) * raio * 0.5), largura), true, pal, o)


static func _rachadura(raiz: Node, pos: Vector3, meio: Vector2, comprida: bool, pal: Dictionary, op: Dictionary) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat("fenda", pal, op)
	m.set_shader_parameter("desenho", _tex("vfx_fenda" if comprida else "vfx_cratera"))
	m.set_shader_parameter("comprida", comprida)
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("ladrilho", maxf(0.25, meio.x / (meio.y * 4.0)))
	var curva := float(op.get("curva", 0.0))
	m.set_shader_parameter("curva", curva)
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("abre", float(op.get("abre", 0.2)))
	m.set_shader_parameter("abertura", float(op.get("abertura", 1.0)))
	m.set_shader_parameter("fundura", float(op.get("fundura", meio.y * 0.12)))
	m.set_shader_parameter("arco", float(op.get("arco", 7.0)))
	m.set_shader_parameter("cor_fundo", pal.get("queimado", pal["borda"].darkened(0.6)))
	m.set_shader_parameter("esfria", float(op.get("esfria", 0.9)))
	var vida := float(op.get("vida", 2.8))
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)
	var mi := _peca(raiz, "Rachadura", _grade(meio), m, pos, _rumo(op))
	var fora := 0.0 if curva == 0.0 else meio.x
	mi.custom_aabb = AABB(Vector3(-meio.x, -4.0, -meio.y - fora), Vector3(meio.x * 2.0, 8.0, (meio.y + fora) * 2.0))
	mi.sorting_offset = -2.0
	_relogio(mi, m, vida, op)
	return mi


# ---------------------------------------------------------------- estouro, poeira, pedaços

## Estouro em pétalas: taça de luz com beira em pontas, que abre de repente e rasga do pé para fora.
## op: "pontas" ("chama", "lasca", "agulha", "onda"), "petalas" (voltas do recorte, 2), "boca" (0,25), "curva" (1,5; menor
##   que 1 = prato raso), "pende" (Vector3, m), "torce" (rad), "abre" (0,12), "dura" (0,45), "corpo" (0,75), "arco"
##   (fração da volta), "rumo", "dupla" (true: uma segunda folha escura, maior e atrasada), "liso" (0; 1 = riscos largos
##   e beira mole, para água e lodo).
static func petalas(raiz: Node, pos: Vector3, raio: float, altura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	if bool(op.get("dupla", true)) and not C.baixa():
		var fora := {"nucleo": pal["energia"], "energia": pal["borda"], "borda": pal.get("fumaca", pal["borda"]).darkened(0.35)}
		petalas(raiz, pos, raio * 1.18, altura * 0.8, _com(pal, fora), _com(op, {"dupla": false, "brilho": 0.35, "corpo": 0.85,
				"atraso": float(op.get("atraso", 0.0)) + 0.035, "dura": float(op.get("dura", 0.45)) * 1.15}))
	var m := _mat("petala", pal, op)
	m.set_shader_parameter("pontas", _tex("vfx_petalas", false))
	m.set_shader_parameter("qual", PONTAS.get(op.get("pontas", "chama"), PONTAS["chama"]))
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("altura", altura)
	m.set_shader_parameter("boca", float(op.get("boca", 0.25)))
	m.set_shader_parameter("curva", float(op.get("curva", 1.5)))
	m.set_shader_parameter("sobe", float(op.get("sobe", 0.75)))
	m.set_shader_parameter("petalas", float(op.get("petalas", 2.0)))
	var pende: Vector3 = op.get("pende", Vector3.ZERO)
	if op.has("rumo"):
		pende = pende.rotated(Vector3.UP, -_rumo(op))
	m.set_shader_parameter("pende", Vector2(pende.x, pende.z))
	m.set_shader_parameter("torce", float(op.get("torce", 0.0)))
	m.set_shader_parameter("abre", float(op.get("abre", 0.12)))
	var dura := float(op.get("dura", 0.45))
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("corre", float(op.get("corre", 1.4)))
	m.set_shader_parameter("riscos", op.get("riscos", Vector2(5.0, 0.4)))
	m.set_shader_parameter("semente", 0.0 if op.has("arco") else randf() * TAU)
	m.set_shader_parameter("corpo", float(op.get("corpo", 0.75)))
	m.set_shader_parameter("arco", float(op.get("arco", 1.0)))
	m.set_shader_parameter("liso", float(op.get("liso", 0.0)))
	m.set_shader_parameter("segue", 1.0 if altura < raio and _segue(raiz, pos) else 0.0)
	var mi := _peca(raiz, "Petalas", _roda(), m, pos, _rumo(op))
	var r := raio * 1.15 + pende.length()
	mi.custom_aabb = AABB(Vector3(-r, -3.0, -r), Vector3(r * 2.0, altura * 1.2 + 6.0, r * 2.0))
	_relogio(mi, m, dura, op)
	return mi


## Riscos de luz em pé, em volta de `pos`. op: "afina" (raio no alto como fração do pé, 0,8), "dura" (0,5) e as de `petalas`.
static func coluna(raiz: Node, pos: Vector3, raio: float, altura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var topo := float(op.get("afina", 0.8))
	return petalas(raiz, pos, raio * topo, altura, pal, _com({"pontas": "agulha", "petalas": 1.0, "curva": 1.0, "sobe": 1.0, "abre": 0.09,
			"dura": 0.5, "corre": 1.1, "riscos": Vector2(3.0, 0.16), "corpo": 0.5, "dupla": false}, _com(op, {"boca": 1.0 / maxf(0.05, topo)})))


## Fogo num corpo: línguas soltas presas a `pai` (vão com ele). `raio` e `altura` são os do corpo, em metros.
## op: "qtd" (7), "tam" (altura de uma língua, m; altura·0,42), "dura" (2 s), "ritmo" (0,6 s cada vida), "corpo" (0,85).
static func linguas(pai: Node3D, raio: float, altura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(pai):
		return null
	var qtd := C.n(int(op.get("qtd", 7)))
	var tam := float(op.get("tam", altura * 0.42))
	var dura := float(op.get("dura", 2.0))
	var ritmo := float(op.get("ritmo", 0.6))
	var m := _mat("chama", pal, op)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("corpo", float(op.get("corpo", 0.85)))
	m.set_shader_parameter("puxa", raio * 1.6)
	var mm := _multi(_quadro(), qtd)
	var giro := randf() * TAU
	for i in qtd:
		var a := giro + i * 2.399
		var k := (i + 0.5) / qtd
		# o corpo afina para cima
		var r := raio * lerpf(1.0, 0.5, k)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(sin(a) * r, altura * lerpf(0.06, 0.86, k), cos(a) * r)))
		mm.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), randf(), tam * randf_range(0.8, 1.2), ritmo * randf_range(0.8, 1.25)))
	var no := _peca(pai, "Linguas", null, m, pai.global_position, 0.0)
	var l := raio + tam
	_no_multi(no, mm, m, AABB(Vector3(-l, -0.5, -l), Vector3(l * 2.0, altura + tam * 2.5, l * 2.0)))
	_relogio(no, m, dura, op)
	return no


## Terra (areia, neve, cinza, lodo, água) que salta em pontas do lugar do golpe, sobe, tomba e se rasga. Opaca: recebe a
## luz da cena, então não brilha de noite. É a silhueta grande de toda pancada sem magia.
## op: "cor" (Color; a do chão), "escura" (a sombra dela), "pontas" ("lasca"), "petalas" (2), "boca" (0,3), "curva" (1,3;
##   menor = rente ao chão), "pende" (Vector3, m), "abre" (0,12), "dura" (0,65), "cai" (0,8), "calor" (0,5: luz do golpe no
##   pé), "alfa" (0,95), "arco" (fração da volta), "rumo", "duplo" (true: outro menor e mais alto por dentro).
static func jato(raiz: Node, pos: Vector3, raio: float, altura: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	if bool(op.get("duplo", true)) and not C.baixa():
		jato(raiz, pos, raio * 0.6, altura * 1.35, pal, _com(op, {"duplo": false, "curva": float(op.get("curva", 1.3)) * 1.25, "petalas": 1.0,
				"dura": float(op.get("dura", 0.65)) * 0.9, "calor": float(op.get("calor", 0.5)) * 1.4}))
	var m := _mat("jato", pal, op)
	var clara: Color = op.get("cor", _terra(raiz, pos, pal))
	m.set_shader_parameter("pontas", _tex("vfx_petalas", false))
	m.set_shader_parameter("qual", PONTAS.get(op.get("pontas", "lasca"), PONTAS["lasca"]))
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("altura", altura)
	for k in ["boca", "curva", "sobe", "petalas", "abre", "cai", "alfa", "arco"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	var pende: Vector3 = op.get("pende", Vector3.ZERO)
	if op.has("rumo"):
		pende = pende.rotated(Vector3.UP, -_rumo(op))
	m.set_shader_parameter("pende", Vector2(pende.x, pende.z))
	var dura := float(op.get("dura", 0.65))
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("calor", float(op.get("calor", 0.5)))
	m.set_shader_parameter("semente", 0.0 if op.has("arco") else randf() * TAU)
	m.set_shader_parameter("cor_clara", clara)
	m.set_shader_parameter("cor_escura", op.get("escura", clara.darkened(0.62)))
	m.set_shader_parameter("segue", 1.0 if altura < raio * 1.5 and _segue(raiz, pos) else 0.0)
	var mi := _peca(raiz, "Jato", _roda(), m, pos, _rumo(op))
	var r := raio * 1.4 + pende.length()
	mi.custom_aabb = AABB(Vector3(-r, -3.0, -r), Vector3(r * 2.0, altura * 1.4 + 6.0, r * 2.0))
	_relogio(mi, m, dura, op)
	return mi


## A cor da terra que salta daquele chão, clareada pelo pó.
static func _terra(raiz: Node, pos: Vector3, pal: Dictionary) -> Color:
	return cor_chao(raiz, pos).lerp(pal["fumaca"], 0.45).lerp(Color(0.8, 0.7, 0.56), 0.3)


## Parede de ar, poeira ou som que corre rente ao chão, de `de` até `ate` m de `pos`, em arco de ± `meio_ang` rad em volta
## de `rumo` (PI = a volta inteira). `ate` menor que `de` = puxada para dentro.
## op: "vel" (24 m/s), "altura" (2,4 m), "tomba" (0,55), "dentes" (1: crista rasgada; 0: lisa), "faixas" (0; 3 = onda de
##   som), "corpo" (0,85), "fio" (1), "rabo" (1,5 vezes a altura: o pó que fica para trás), "cor" (Color do pó),
##   "macia" (0; 1 = pé esgarçado, para neve e névoa).
static func onda(raiz: Node, pos: Vector3, rumo: Vector3, de: float, ate: float, meio_ang: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var vel := float(op.get("vel", 24.0))
	var altura := float(op.get("altura", 2.4))
	var m := _mat("onda", pal, op)
	m.set_shader_parameter("de", de)
	m.set_shader_parameter("ate", ate)
	m.set_shader_parameter("vel", vel)
	m.set_shader_parameter("meio_ang", meio_ang)
	m.set_shader_parameter("altura", altura)
	for k in ["tomba", "dentes", "faixas", "corpo", "fio", "rabo", "macia"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	var po: Color = op.get("cor", _terra(raiz, pos, pal).lightened(0.12))
	m.set_shader_parameter("cor_po", po)
	m.set_shader_parameter("cor_borda", op.get("escura", po.darkened(0.55)))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)
	var mi := _peca(raiz, "Onda", _roda(), m, pos, -_angulo(rumo))
	var r := maxf(de, ate) + altura * 1.5
	mi.custom_aabb = AABB(Vector3(-r, -5.0, -r), Vector3(r * 2.0, altura * 1.6 + 10.0, r * 2.0))
	_relogio(mi, m, absf(ate - de) / vel, op)
	return mi


## Rolos de poeira empurrados para fora, rente ao chão, que recebem a luz da cena.
## op: "qtd" (16), "tam" (raio·0,55), "anda" (raio·0,9), "de" (raio·0,45: onde nascem), "sobe" (0,8 m), "dura" (0,9),
##   "alfa" (0,6), "cor" (Color; a do chão clareada), "calor" (0,6: quanto a luz do golpe pinta), "arco" (rad), "rumo".
static func poeira(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var qtd := C.n(int(op.get("qtd", 16)))
	var tam := float(op.get("tam", raio * 0.55))
	var anda := float(op.get("anda", raio * 0.9))
	var de := float(op.get("de", raio * 0.45))
	var dura := float(op.get("dura", 0.9))
	var arco := float(op.get("arco", PI))
	var g := _angulo(op.get("rumo", Vector3.RIGHT))
	var terreno := Efeitos._terreno(raiz)
	var m := _mat("poeira", pal, op)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("sobe", float(op.get("sobe", 0.8)))
	m.set_shader_parameter("alfa", float(op.get("alfa", 0.6)))
	m.set_shader_parameter("calor", float(op.get("calor", 0.6)))
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)
	var cor: Color = op.get("cor", cor_chao(raiz, pos).lerp(pal["fumaca"], 0.35).lerp(Color(0.86, 0.8, 0.7), 0.42))
	m.set_shader_parameter("cor_po", cor)
	var mm := _multi(_quadro(), qtd)
	for i in qtd:
		var a := g + (arco * (2.0 * (i + randf_range(0.1, 0.9)) / qtd - 1.0))
		var d := Vector3(cos(a), 0, sin(a))
		var p := _no_chao(terreno, pos + d * de * randf_range(0.7, 1.25)) - pos
		mm.set_instance_transform(i, Transform3D(Basis(d, Vector3.UP, d.cross(Vector3.UP)), p))
		mm.set_instance_custom_data(i, Color(randf() * 0.06, randf(), tam * randf_range(0.75, 1.3), anda * randf_range(0.55, 1.15)))
	var no := _peca(raiz, "Poeira", null, m, pos, 0.0)
	var r := de * 1.3 + anda * 1.2 + tam
	_no_multi(no, mm, m, AABB(Vector3(-r, -3.0, -r), Vector3(r * 2.0, tam * 2.0 + 8.0, r * 2.0)))
	_relogio(no, m, dura * 1.3 + 0.1, op)
	return no


## Pedaços da matéria do golpe: sobem rápido, freiam no ar, caem devagar, quicam e somem.
## op: "qtd" (14), "tam" (raio·0,13), "vel" (5,5·√raio m/s), "dir" (Vector3: puxa a chuva para um lado), "alto" (1: mais
##   para cima), "vida" (1,8), "g_sobe" (26), "g_cai" (13), "forma" ("lasca", "cristal", "espinho", "caco"; "gota" para lodo e água),
##   "chao" (y do chão, para o que se solta no alto; sem isso cai até `pos`), "plano" (true: cai até a altura de `pos` e não
##   até o relevo: superfície da água, telhado).
static func estilhacos(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var qtd := C.n(int(op.get("qtd", 14)))
	var tam := float(op.get("tam", raio * 0.13))
	var vel := float(op.get("vel", 5.5 * sqrt(maxf(0.2, raio))))
	var alto := float(op.get("alto", 1.0))
	var puxa: Vector3 = op.get("dir", Vector3.ZERO)
	var gs := float(op.get("g_sobe", 26.0))
	var gc := float(op.get("g_cai", 13.0))
	var vida := float(op.get("vida", 1.8))
	var terreno := Efeitos._terreno(raiz) if not op.get("plano", false) and (_segue(raiz, pos) or op.has("chao")) else null
	var piso := float(op.get("chao", pos.y))
	var forma := String(op.get("forma", "lasca"))
	var tres := forma in ["lasca", "cristal", "espinho", "caco"]  # as que têm três malhas
	var m := _mat("pingo" if forma == "gota" else "estilhaco", pal, op)
	_por_materia(m, pal, op, raiz, pos)
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("g_sobe", gs)
	m.set_shader_parameter("g_cai", gc)
	m.set_shader_parameter("semente", randf() * 50.0)
	var no := _peca(raiz, "Estilhacos", null, m, pos, 0.0)
	for v in 3 if tres else 1:
		var n := (qtd + 2 - v) / 3 if tres else qtd
		if n <= 0:
			continue
		var mm := _multi(_malha("%s_%d" % [forma, v] if tres else forma), n)
		for i in n:
			var a := randf() * TAU
			var d := Vector3(cos(a), 0, sin(a))
			var p := d * raio * sqrt(randf()) * 0.6
			var v0 := (d * randf_range(0.35, 1.0) + puxa * randf_range(0.3, 1.0)) * vel * 0.75
			v0.y = vel * randf_range(0.6, 1.25) * alto
			var e := tam * (pow(randf_range(0.6, 1.25), 1.6) if forma != "gota" else lerpf(0.4, 1.5, pow(randf(), 2.2)))
			# segundos até o chão de onde ele cai
			var anda := v0 * (1.0 - exp(-1.4 * 0.7)) / 1.4
			var desce := 0.0
			if terreno != null:
				desce = _no_chao(terreno, Vector3(pos.x + p.x + anda.x, piso, pos.z + p.z + anda.z)).y - pos.y
			var ts := v0.y / gs
			var queda := maxf(0.0, 0.5 * v0.y * ts - desce + 0.05 * raio)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * e), p + Vector3(0, 0.05 * raio, 0)))
			mm.set_instance_custom_data(i, Color(v0.x, v0.y, v0.z, ts + sqrt(2.0 * queda / gc)))
		var r := raio + vel * 1.2
		var fundo := 5.0 + pos.y - piso
		_no_multi(no, mm, m, AABB(Vector3(-r, -fundo, -r), Vector3(r * 2.0, vel + 5.0 + fundo, r * 2.0)))
	_relogio(no, m, vida + 0.8, op)
	return no


## Riscos de faísca. op: "qtd" (18), "vel" (7·√raio), "largo" (0,05·√raio m), "vida" (0,5), "dir", "alto" (0,6),
##   "gravidade" (9), "freio" (2,2), "raio" de onde saem (raio·0,3).
static func faiscas(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var qtd := C.n(int(op.get("qtd", 18)))
	var vel := float(op.get("vel", 7.0 * sqrt(maxf(0.2, raio))))
	var vida := float(op.get("vida", 0.5))
	var alto := float(op.get("alto", 0.6))
	var puxa: Vector3 = op.get("dir", Vector3.ZERO)
	var de := float(op.get("de", raio * 0.3))
	var m := _mat("faisca", pal, op)
	m.set_shader_parameter("largo", float(op.get("largo", 0.05 * sqrt(maxf(0.2, raio)))))
	m.set_shader_parameter("gravidade", float(op.get("gravidade", 9.0)))
	m.set_shader_parameter("freio", float(op.get("freio", 2.2)))
	m.set_shader_parameter("semente", randf() * 50.0)
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)
	var mm := _multi(_quadro(), qtd)
	for i in qtd:
		var a := randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var v0 := (d * randf_range(0.4, 1.0) + puxa * randf_range(0.4, 1.2) + Vector3.UP * randf_range(0.1, 1.3) * alto) * vel
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * randf_range(0.7, 1.4)), d * de * randf()))
		mm.set_instance_custom_data(i, Color(v0.x, v0.y, v0.z, vida * randf_range(0.6, 1.3)))
	var no := _peca(raiz, "Faiscas", null, m, pos, 0.0)
	var r := raio + vel * vida * 1.6
	_no_multi(no, mm, m, AABB(Vector3(-r, -r, -r), Vector3(r, r, r) * 2.0))
	_relogio(no, m, vida * 1.3 + 0.1, op)
	return no


## O chão acende na cor do golpe, num raio 2× o dele, e uma lâmpada curta sem sombra ajuda (não na Baixa).
## op: "dura" (0,45), "escurece" (0,5: queima por baixo, para a cor ler de dia), "tinge" (0: 1 pinta o chão em vez de
##   somar luz), "luz" (energia da lâmpada, 3; 0 = sem), "altura" (da lâmpada, raio·0,35), "raio2" e "rumo" (mancha comprida).
static func clarao(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var dura := float(op.get("dura", 0.45))
	var meio := Vector2(float(op.get("raio2", raio)), raio) * 2.0
	var m := _mat("clarao", pal, op)
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("sobe", float(op.get("sobe", 0.04)))
	m.set_shader_parameter("escurece", float(op.get("escurece", 0.5)))
	m.set_shader_parameter("tinge", float(op.get("tinge", 0.0)))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)
	var mi := _peca(raiz, "Clarao", _grade(meio), m, pos, _rumo(op))
	mi.custom_aabb = AABB(Vector3(-meio.x, -4.0, -meio.y), Vector3(meio.x * 2.0, 8.0, meio.y * 2.0))
	mi.sorting_offset = -3.0
	var forca := float(op.get("luz", 3.0))
	if forca > 0.0 and not C.baixa():
		C.depois(mi, float(op.get("atraso", 0.0)), func() -> void:
			C.luz(mi, Vector3(0, float(op.get("altura", raio * 0.35)) + 0.3, 0), pal["energia"].lerp(pal["nucleo"], 0.25), forca, raio * 2.6, minf(dura, 0.45)))
	_relogio(mi, m, dura * 1.6, op)
	return mi


## Aviso no chão na forma exata do golpe. `zona`: [forma (0 roda, 1 faixa, 2 fatia), x, z, ângulo, a, b, c, ...] de
## scripts/golpes_colossos.gd. `tempo`: s até a pancada. op: "y" (altura fixa fora do relevo), "varre" (fatia que enche de
## um lado ao outro: 1 ou -1), "forca" (1; réplica 0,6), "corre" (m/s: some conforme a frente do golpe passa), "desenho"
## (o da matéria; 9 alvo de agulha, 10 alinhavo, 11 pó que dança, 12 corrente, 13 chapa rebitada), "beirada" (1; 0 = sem contorno).
static func aviso(raiz: Node, zona: PackedFloat32Array, tempo: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var forma := int(zona[0])
	var a := zona[4]
	var b := zona[5]
	var c := zona[6]
	var beira := 0.6
	var meio := Vector2(a + beira, a + beira)
	var onde := Vector2.ZERO
	if forma == 1:
		meio = Vector2(a * 0.5 + beira, maxf(b, c) + beira)
		onde.x = a * 0.5
	elif forma == 2 and b < 3.1:
		var atras := minf(0.0, a * cos(b))
		meio = Vector2((a - atras) * 0.5 + beira, a * sin(minf(b, PI * 0.5)) + beira)
		onde.x = (a + atras) * 0.5
	var pos := Vector3(zona[1], float(op.get("y", 0.0)), zona[2])
	var terreno := Efeitos._terreno(raiz)
	if terreno != null and not op.has("y"):
		pos.y = Efeitos.altura_chao(terreno, pos)
	var corre := float(op.get("corre", 0.0))
	var m := _mat("aviso", pal, op)
	m.set_shader_parameter("cor_luz", op.get("cor_luz", pal.get("aviso", pal["energia"])))
	m.set_shader_parameter("cor_borda", pal.get("queimado", pal["borda"].darkened(0.6)))
	m.set_shader_parameter("forma", forma)
	m.set_shader_parameter("abc", Vector3(a, b, c))
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("onde", onde)
	m.set_shader_parameter("dura", maxf(0.05, tempo))
	m.set_shader_parameter("corre", corre)
	m.set_shader_parameter("varre", float(op.get("varre", 0.0)))
	m.set_shader_parameter("desenho", int(op.get("desenho", maxi(0, MATERIAS.find(materia_de(pal, op))))))
	m.set_shader_parameter("beirada", float(op.get("beirada", 1.0)))
	m.set_shader_parameter("forca", float(op.get("forca", 1.0)))
	m.set_shader_parameter("rachado", _tex("vfx_fenda" if forma == 1 or (forma == 2 and b < 0.6) else "vfx_cratera"))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)
	var mi := _peca(raiz, "Aviso", _grade(meio), m, pos, -zona[3])
	mi.custom_aabb = AABB(Vector3(onde.x - meio.x, -5.0, -meio.y), Vector3(meio.x * 2.0, 10.0, meio.y * 2.0))
	mi.sorting_offset = -4.0
	_relogio(mi, m, tempo + (0.14 if corre <= 0.0 else a * 1.1 / corre + 0.3), op)
	return mi


# ---------------------------------------------------------------- peças que se movem

## Fita que fica no caminho de `no` (mão, garra, ponta da arma) entre dois pontos do espaço dele. Devolve o nó: chame
## `soltar()` para parar de emitir (ele se apaga sozinho quando a fita some). op: "dura" (0,22 s de fita), "corpo", "riscos".
static func rastro(raiz: Node, no: Node3D, dentro: Vector3, ponta: Vector3, pal: Dictionary, op: Dictionary = {}) -> Rastro:
	if not C.ok(raiz) or no == null or not is_instance_valid(no):
		return null
	var m := _mat("rastro", pal, op)
	m.set_shader_parameter("corpo", float(op.get("corpo", 0.6)))
	m.set_shader_parameter("riscos", op.get("riscos", Vector2(0.8, 1.2)))
	m.set_shader_parameter("semente", randf())
	var r := Rastro.new()
	r.name = "Rastro"
	r.alvo = no
	r.dentro = dentro
	r.ponta = ponta
	r.dura = float(op.get("dura", 0.22))
	r.material_override = m
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(r)
	r.global_transform = Transform3D.IDENTITY
	return r


## Peça de matéria solta (na mão de um colosso, por exemplo). `forma`: "pedregulho", "bloco", "lasca_0", "cristal_0",
## "espinho_0"… `tam` em metros. Quem chama cuida de mexer e apagar. `op`: "calor" (0), "pintura" (ver _mat_solto: para as
## "ameia_0" a "ameia_2", pedaços da muralha do Carapaçu).
static func solta(pai: Node, forma: String, tam: float, pal: Dictionary, op: Dictionary = {}) -> MeshInstance3D:
	var onde := (pai as Node3D).global_position if pai is Node3D and (pai as Node3D).is_inside_tree() else Vector3.ZERO
	var m := _mat_solto(pai, onde, pal, op)
	var mi := MeshInstance3D.new()
	mi.name = "Solta"
	mi.mesh = _malha(forma)
	mi.material_override = m
	mi.scale = Vector3.ONE * tam * (0.5 if forma == "pedregulho" else 1.0)
	if tam < 0.8 or C.baixa():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


## Peça que voa em arco de `de` até `ate` em `tempo` s, girando, com poeira atrás. Não estoura sozinha: junte com
## `impacto(..., {"atraso": tempo})`. op: "forma" ("pedregulho"), "tam" (1,6), "arco" (m acima da reta; distância·0,28),
##   "giro" (voltas, 1,2), "calor" (0,35), "trilha" (true), "fica" (0: s que a peça fica cravada onde caiu antes de afundar).
static func projetil(raiz: Node, de: Vector3, ate: Vector3, tempo: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var no := Projetil.new()
	no.name = "Projetil"
	no.de = de
	no.ate = ate
	no.tempo = maxf(0.05, tempo)
	no.arco = float(op.get("arco", de.distance_to(ate) * 0.28))
	no.giro = float(op.get("giro", 1.2)) * TAU
	no.fica = float(op.get("fica", 0.0))
	no._t = -float(op.get("atraso", 0.0))
	no.visible = no._t >= 0.0
	no.eixo = Vector3(ate.z - de.z, 0.0, de.x - ate.x).normalized() if Vector2(ate.x - de.x, ate.z - de.z).length() > 0.1 else Vector3.RIGHT
	raiz.add_child(no)
	no.global_position = de
	var tam := float(op.get("tam", 1.6))
	no.peca = solta(no, op.get("forma", "pedregulho"), tam, pal, _com({"calor": 0.35}, op))
	if bool(op.get("trilha", true)):
		var p := C.emissor(no, "brasa", false, 1.0, C.n(14), 0.6)
		p.mesh = tufo(tam)
		p.one_shot = false
		p.explosiveness = 0.0
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = tam * 0.3
		p.initial_velocity_max = 0.6
		p.gravity = Vector3(0, -0.8, 0)
		p.scale_amount_curve = C.curva(0.6, 1.5)
		p.color_ramp = C.rampa(0.55, true)
		p.color_initial_ramp = C.sorteio([Color(cor_chao(raiz, de).lightened(0.1), 0.5), Color(pal["fumaca"], 0.5)], [0.6, 0.4])
		p.anim_speed_min = 1.0
		p.anim_speed_max = 1.0
		p.emitting = true
		no.trilha = p
	return no


## Pedras que se soltam do chão num anel de `de` a `ate` m em volta de `pos`, sobem e tremem cada vez mais (alguém puxando
## o ar, um poder juntando). Devolve o nó: `explodir(vel)` joga tudo para fora, `cair()` larga no chão.
## op: "qtd" (22), "tam" (0,7 m), "alto" (3 m), "sobe" (1,6 s até a altura cheia), "forma" ("lasca": lasca_0 a lasca_2).
static func suspensas(raiz: Node, pos: Vector3, de: float, ate: float, pal: Dictionary, op: Dictionary = {}) -> Suspensas:
	if not C.ok(raiz):
		return null
	var no := Suspensas.new()
	no.name = "Suspensas"
	raiz.add_child(no)
	no.global_position = pos
	var qtd := C.n(int(op.get("qtd", 22)))
	var tam := float(op.get("tam", 0.7))
	var terreno := Efeitos._terreno(raiz)
	no.sobe = float(op.get("sobe", 1.6))
	var m := _mat_solto(raiz, pos, pal, op)
	for v in 3:
		var n := (qtd + 2 - v) / 3
		if n <= 0:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _malha("lasca_%d" % v)
		mm.instance_count = n
		for i in n:
			var a := TAU * (i + v / 3.0 + randf_range(-0.3, 0.3)) / n
			var r := lerpf(de, ate, sqrt(randf()))
			var chao := _no_chao(terreno, pos + Vector3(cos(a), 0, sin(a)) * r) - pos
			no.pedras.append({"mm": mm, "i": i, "p": chao, "chao": chao.y, "alto": float(op.get("alto", 3.0)) * randf_range(0.35, 1.0), "tam": tam * pow(randf_range(0.55, 1.3), 1.5),
					"eixo": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(), "giro": randf() * TAU,
					"roda": randf_range(0.5, 1.6), "atraso": randf() * 0.45, "v": Vector3.ZERO})
		var mi := _no_multi(no, mm, m, AABB(Vector3(-ate, -4.0, -ate) * 2.0, Vector3(ate * 4.0, 24.0, ate * 4.0)))
		if tam > 0.5 and not C.baixa():
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	no._pintar()
	return no


## Matacões que rolam, batem no chão, perdem força e param; no fim afundam. `lista`: Array de Dictionary com "pos",
## "vel" (Vector3, m/s), "tam" (m, diâmetro) e "atraso" (s).
## op: "forma" ("pedregulho"; "bloco"), "vida" (1,4 s depois de parar), "freio" (1,5), "calor" (0).
static func rolantes(raiz: Node, lista: Array, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz) or lista.is_empty():
		return null
	var no := Rolantes.new()
	no.name = "Rolantes"
	raiz.add_child(no)
	no.global_position = lista[0]["pos"]
	no.terreno = Efeitos._terreno(raiz) if _segue(raiz, no.global_position) else null
	no.freio = float(op.get("freio", 1.5))
	no.vida = float(op.get("vida", 1.4))
	var forma: String = op.get("forma", "pedregulho")
	no.meia = 0.5 if forma == "pedregulho" else 0.4
	var m := _mat_solto(raiz, no.global_position, pal, op)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _malha(forma)
	mm.instance_count = lista.size()
	no.mm = mm
	for e: Dictionary in lista:
		var tam := float(e.get("tam", 1.0))
		no.pedras.append({"p": e["pos"] - no.global_position + Vector3(0, tam * no.meia, 0), "v": e.get("vel", Vector3.ZERO), "tam": tam,
				"torta": Vector3(randf_range(0.8, 1.2), randf_range(0.62, 0.95), randf_range(0.8, 1.15)) if forma == "pedregulho" else Vector3.ONE,
				"q": Quaternion(Vector3(randf_range(-1, 1), 1, randf_range(-1, 1)).normalized(), randf() * TAU), "atraso": float(e.get("atraso", 0.0)) + float(op.get("atraso", 0.0))})
	var mi := _no_multi(no, mm, m, AABB(Vector3.ONE * -20.0, Vector3.ONE * 40.0))
	if not C.baixa():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	no._pintar()
	return no


## Peças lavradas que aparecem uma a uma e saem cada uma do seu jeito: coluna que desaba, lajes em dominó, pilares, sinos
## que caem. Poucas (até umas 40), contadas no processador. `lista`: Array de Dictionary com
##   "malha" ("bloco"; "placa", "tambor", "chapa", "sino", "fuso", "garra", "gota"…), "pos" (Vector3 no chão), "acima" (m: a que
##   altura do chão fica o pé da peça), "esc" (Vector3, m), "giro" (rad), "pende" (Vector3: inclinação, m por m de altura),
##   "atraso" (s), "vem" (Vector3, m: de onde chega; padrão: de baixo do chão), "entra" (s; 0,13), "queda" (true: chega
##   acelerando, como quem despenca), "fica" (s; 0,8),
##   "balanca" (Vector3: para onde vai entortando enquanto fica, m por m de altura, com o pé da coluna em "pos"),
##   "fim": "afunda" (padrão) · "tomba" (cai inteira para "rumo", em "cai" s) · "solta" (voa com "vel", bate, tomba até deitar, descansa por
##   "descansa" s (0,7) e afunda) · "some" (encolhe em "cai" s; 0,03 = estoura)
## op: "calor" (0: esquenta os veios), "esfria" (0,8 s), "sombra" (true), "lisa" (false: sino, gota e garra são lisas).
static func pecas(raiz: Node, lista: Array, pal: Dictionary, op: Dictionary = {}) -> Pecas:
	if not C.ok(raiz) or lista.is_empty():
		return null
	var no := Pecas.new()
	no.name = "Pecas"
	raiz.add_child(no)
	no.global_position = lista[0]["pos"]
	no.terreno = Efeitos._terreno(raiz) if _segue(raiz, no.global_position) else null
	no.calor = float(op.get("calor", 0.0))
	no.esfria = float(op.get("esfria", 0.8))
	var por_malha := {}
	for e: Dictionary in lista:
		var nome: String = e.get("malha", "bloco")
		por_malha[nome] = por_malha.get(nome, []) + [e]
	for nome: String in por_malha:
		var minhas: Array = por_malha[nome]
		var m := _mat_solto(raiz, no.global_position, pal, op)
		m.set_shader_parameter("facetas", not (nome in ["sino", "fuso", "gota", "garra"] or bool(op.get("lisa", false))))
		no.mats.append(m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = _malha(nome)
		mm.instance_count = minhas.size()
		for i in minhas.size():
			var e: Dictionary = minhas[i]
			var chao: Vector3 = _no_chao(no.terreno, e["pos"]) - no.global_position
			var esc: Vector3 = e.get("esc", Vector3.ONE)
			var pende: Vector3 = e.get("pende", Vector3.ZERO)
			var cima := (Vector3.UP + Vector3(pende.x, 0, pende.z)).normalized()
			var gira := Basis(Vector3.UP, float(e.get("giro", 0.0)))
			if cima.y < 0.9999:
				gira = Basis(Vector3.UP.cross(cima).normalized(), Vector3.UP.angle_to(cima)) * gira
			var acima := float(e.get("acima", 0.0)) + (esc.y * 0.5 if nome in ["bloco", "gota"] or nome.begins_with("ameia") else 0.0)
			var rumo: Vector3 = e.get("rumo", Vector3.RIGHT)
			no.lista.append({"mm": mm, "i": i, "chao": chao, "p": chao + Vector3(0, acima, 0), "b": gira, "esc": esc, "atraso": float(e.get("atraso", 0.0)) + float(op.get("atraso", 0.0)),
					"vem": e.get("vem", Vector3(0, -(acima + esc.y * 1.1 + 0.1), 0)), "entra": maxf(0.01, float(e.get("entra", 0.13))), "fica": float(e.get("fica", 0.8)),
					"queda": bool(e.get("queda", false)),
					"balanca": e.get("balanca", Vector3.ZERO), "fim": String(e.get("fim", "afunda")), "rumo": rumo.normalized(), "cai": float(e.get("cai", 0.35 if String(e.get("fim", "")) == "some" else 0.45)),
					"v": e.get("vel", Vector3.ZERO), "meia": minf(esc.x, minf(esc.y, esc.z)) * 0.5, "descansa": float(e.get("descansa", 0.7)),
					"w": Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized() * randf_range(1.0, 3.2)})
			if no.lista[-1]["fim"] == "solta":
				var pontas := _pontas(nome)
				for k in pontas.size():
					pontas[k] *= esc
				no.lista[-1]["pontas"] = pontas
				no.lista[-1]["meio"] = _malha(nome).get_aabb().get_center() * esc
		var mi := _no_multi(no, mm, m, AABB(Vector3.ONE * -26.0, Vector3.ONE * 52.0))
		if bool(op.get("sombra", true)) and not C.baixa():
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	no._andar(0.0)
	return no


## Letras de sino gravadas no chão em faixas, até `raio` m: acendem quando o som passa por elas e esfriam.
## op: "vel" (20 m/s), "dura" (1,2 s), "rumo" + "meio_ang" (só uma fatia), "letra" (0,09 do raio, até 1 m), "torto" (0; 1 = sino
##   rachado), "faixas" (Vector3, frações do raio), "frente" (1; 0 = sem a onda clara que corre, só as letras).
static func friso(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var vel := float(op.get("vel", 20.0))
	var dura := float(op.get("dura", 1.2))
	var meio := Vector2(raio, raio) * 1.02
	var m := _mat("friso", pal, op)
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("vel", vel)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("meio_ang", float(op.get("meio_ang", PI)))
	m.set_shader_parameter("letra", float(op.get("letra", clampf(raio * 0.1, 0.35, 1.05))))
	m.set_shader_parameter("torto", float(op.get("torto", 0.0)))
	m.set_shader_parameter("luz_frente", float(op.get("frente", 1.0)))
	if op.has("faixas"):
		m.set_shader_parameter("faixas", op["faixas"])
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)
	var mi := _peca(raiz, "Friso", _grade(meio), m, pos, _rumo(op))
	mi.custom_aabb = AABB(Vector3(-raio, -5.0, -raio) * 1.05, Vector3(raio * 2.1, 10.0, raio * 2.1))
	mi.sorting_offset = -3.0
	_relogio(mi, m, raio / vel + dura, op)
	return mi


## O chão soa: o pó dança e para em linhas (figuras de Chladni), que mudam a cada toque; a frente do som acende e corre.
## op: "vel" (26 m/s), "dura" (1,4 s em cada ponto), "figura" (0 a 7, da mais grave à mais aguda; 8 e 9 tortas), "passo" (0: uma figura só; s
##   entre uma e outra), "faixa" (Vector2: meia largura no começo e no fim; `raio` vira o comprimento, para "rumo"), "escala" (m de
##   meia placa: raio), "linha" (m), "torto" (0; 1 = sino rachado), "corpo" (0,9), "luz" (1), "cor" (Color do pó).
static func vibra(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var vel := float(op.get("vel", 26.0))
	var dura := float(op.get("dura", 1.4))
	var faixa: Vector2 = op.get("faixa", Vector2.ZERO)
	var meio := Vector2(raio * 0.5, maxf(faixa.x, faixa.y)) if faixa.x > 0.0 else Vector2(raio, raio)
	var m := _mat("vibra", pal, op)
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("onde", Vector2(raio * 0.5, 0.0) if faixa.x > 0.0 else Vector2.ZERO)
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("faixa", faixa)
	m.set_shader_parameter("vel", vel)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("escala", float(op.get("escala", raio if faixa.x <= 0.0 else maxf(faixa.x, faixa.y) * 1.25)))
	m.set_shader_parameter("linha", float(op.get("linha", clampf(raio * 0.04, 0.14, 0.34))))
	for k in ["figura", "passo", "torto", "corpo", "luz"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("cor_po", op.get("cor", cor_chao(raiz, pos).lerp(pal["fumaca"], 0.2).lerp(Color(0.93, 0.84, 0.68), 0.55)))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)
	var mi := _peca(raiz, "Vibra", _grade(meio), m, pos, _rumo(op))
	mi.custom_aabb = AABB(Vector3(-raio, -5.0, -raio) * 1.05, Vector3(raio * 2.1, 10.0, raio * 2.1))
	mi.sorting_offset = -3.0
	_relogio(mi, m, raio / vel + dura, op)
	return mi


## Som que se vê: argolas de pó com um fio aceso, que alargam e se partem. `lista`: Array de Dictionary com "pos" (Vector3), "eixo" (para onde
## o anel anda e olha; padrão: cima), "de" e "ate" (m de raio), "vida" (0,5 s), "atraso" (s).
## op: "vel" (0 m/s ao longo do eixo), "cinta" (1,1 m), "torto" (0; 1 = som desafinado), "corpo" (0,75), "cor" (Color do pó).
static func aneis(raiz: Node, lista: Array, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz) or lista.is_empty():
		return null
	var m := _mat("aneis", pal, op)
	for k in ["vel", "cinta", "torto", "corpo"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	var pos: Vector3 = lista[0]["pos"]
	m.set_shader_parameter("cor_po", op.get("cor", _terra(raiz, pos, pal)))
	var mm := _multi(_cinta(), lista.size())
	var fim := 0.0
	var longe := 0.0
	for i in lista.size():
		var e: Dictionary = lista[i]
		var cima: Vector3 = (e.get("eixo", Vector3.UP) as Vector3).normalized()
		var b := Basis.IDENTITY if cima.y > 0.9999 else Basis(Vector3.UP.cross(cima).normalized() if absf(cima.y) < 0.9999 else Vector3.RIGHT, Vector3.UP.angle_to(cima))
		var vida := float(e.get("vida", 0.5))
		var at := float(e.get("atraso", 0.0))
		mm.set_instance_transform(i, Transform3D(b, (e["pos"] as Vector3) - pos))
		mm.set_instance_custom_data(i, Color(at, float(e.get("de", 0.5)), float(e.get("ate", 2.0)), vida))
		fim = maxf(fim, at + vida)
		longe = maxf(longe, ((e["pos"] as Vector3) - pos).length() + float(e.get("ate", 2.0)) * 1.3 + absf(float(op.get("vel", 0.0))) * vida)
	var no := _peca(raiz, "Aneis", null, m, pos, 0.0)
	_no_multi(no, mm, m, AABB(Vector3.ONE * -longe, Vector3.ONE * longe * 2.0))
	_relogio(no, m, fim, op)
	return no


## O beiço do sino arrancado pela pancada: um aro de bronze que salta, alarga, roda como moeda caindo e se parte em gomos.
## op: "de" (0,35 do raio), "abre" (0,3 s), "grosso" (0,12 do raio), "pula" (0,45 do raio), "inclina" (0,5 rad), "voltas" (1,4/s),
##   "quebra" (0,8 s), "vida" (2 s), "calor" (0,8), "sombra" (true).
static func aro(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat("aro", pal, op)
	_por_materia(m, pal, op, raiz, pos)
	m.set_shader_parameter("de", float(op.get("de", raio * 0.35)))
	m.set_shader_parameter("ate", raio)
	m.set_shader_parameter("grosso", float(op.get("grosso", raio * 0.12)))
	m.set_shader_parameter("pula", float(op.get("pula", raio * 0.45)))
	var vida := float(op.get("vida", 2.0))
	m.set_shader_parameter("vida", vida)
	for k in ["abre", "inclina", "voltas", "quebra", "calor"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	var mi := _peca(raiz, "Aro", _malha("aro"), m, pos, randf() * TAU)
	var r := raio + 6.0
	mi.custom_aabb = AABB(Vector3(-r, -3.0, -r), Vector3(r * 2.0, raio + 9.0, r * 2.0))
	if bool(op.get("sombra", true)) and not C.baixa():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_relogio(mi, m, vida, op)
	return mi


## Pincelada larga que segue uma volta em torno de `pos` (sino na corrente, garra, braço): vai de `de_ang` a `ate_ang` (rad para a
## direita de `rumo`; negativo = esquerda) em "dura" s e se desfaz atrás.
## op: "dentro" (0,45 do raio), "alto" (Vector2: m do chão na beira de dentro e na de fora; 1 e 1), "curva" (0,35 m), "vida" (0,45 s),
##   "corpo" (0,85), "cor" (Color do pó).
static func crescente(raiz: Node, pos: Vector3, rumo: Vector3, raio: float, de_ang: float, ate_ang: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var dura := float(op.get("dura", 0.25))
	var vida := float(op.get("vida", 0.45))
	var m := _mat("crescente", pal, op)
	m.set_shader_parameter("de_ang", de_ang)
	m.set_shader_parameter("ate_ang", ate_ang)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("raio_de", float(op.get("dentro", raio * 0.45)))
	m.set_shader_parameter("raio_ate", raio)
	m.set_shader_parameter("alto", op.get("alto", Vector2.ONE))
	for k in ["curva", "corpo"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("cor_po", op.get("cor", _terra(raiz, pos, pal).darkened(0.25)))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)
	var mi := _peca(raiz, "Crescente", _roda(), m, pos, -_angulo(rumo))
	mi.custom_aabb = AABB(Vector3(-raio, -5.0, -raio) * 1.05, Vector3(raio * 2.1, 14.0, raio * 2.1))
	_relogio(mi, m, dura + vida, op)
	return mi


# ---------------------------------------------------------------- lodo em pé, poça e bolha

## Respingo em coroa: o que bate no lodo levanta uma parede em roda, de lábio virado para fora e línguas desiguais, que murcha.
## `raio`: até onde o pé da coroa abre. op: "de" (0,45 do raio), "alto" (raio·0,9 m), "abre" (0,35 s), "curva" (Vector2: quanto o lábio
##   dobra, ao nascer e ao cair, 0 em pé e 1 enrolado; 0,15 e 0,7), "linguas" (0,7: alturas que elas esticam), "largura" (m entre uma e
##   outra), "varia" (0,35), "cauda" (0,3), "sobe" (0,13 s), "cai" (0,24 s), "vida" (0,95 s), "calor" (0,5), "sombra" (true).
static func coroa(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	return _parede(raiz, "Coroa", pos, Vector3.ZERO, pal, _com({"arco": PI, "de": raio * 0.45, "ate": raio, "alto": raio * 0.9, "abre": 0.35,
			"curva": Vector2(0.15, 0.7), "linguas": 0.7, "largura": clampf(raio * 0.26, 0.4, 1.3), "varia": 0.35, "cauda": 0.3,
			"sobe": 0.13, "cai": 0.24, "vida": 0.95, "calor": 0.5}, op))


## Onda grossa que corre do ponto para `rumo` e dobra a crista. Reta ("arco" 0), em leque ("arco" rad para cada lado) ou em roda ("arco" PI).
## op: "de" (0) e "ate" (10): m do ponto; "vel" (9 m/s; 0 = salta e freia em "abre" s), "largo" (Vector2: m de meia largura no começo e no
##   fim, só na reta), "alto" (4 m), "curva" (Vector2, 0,2 e 1,05; negativa: dobra para trás), "linguas" (0,35), "largura" (1,2 m), "varia" (0,3),
##   "cauda" (1,3: rampa de trás, em alturas), "recua" (1,5 m: quanto as beiras ficam para trás), "sobe" (0,25 s), "cai" e "vida" (s; senão,
##   no fim do caminho).
static func vagalhao(raiz: Node, pos: Vector3, rumo: Vector3, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var vel := float(op.get("vel", 9.0))
	var corre := absf(float(op.get("ate", 10.0)) - float(op.get("de", 0.0))) / vel if vel > 0.0 else float(op.get("abre", 0.4))
	return _parede(raiz, "Vagalhao", pos, rumo, pal, _com({"arco": 0.0, "de": 0.0, "ate": 10.0, "vel": vel, "largo": Vector2(3.0, 4.0), "alto": 4.0,
			"curva": Vector2(0.2, 1.05), "linguas": 0.35, "largura": 1.2, "varia": 0.3, "cauda": 1.3, "recua": 1.5, "sobe": 0.25,
			"cai": maxf(0.1, corre - 0.2), "vida": corre + 0.45}, op))


## Lodo que esguicha do chão: um tronco cabeçudo e três jatos menores que pendem para os lados, e tudo desaba em gotas.
## `raio`: do tronco. op: "alto" (raio·6,5 m), "sobe" (0,16 s), "cai" (0,4 s), "vida" (1,05 s), "jatos" (3), "calor" (0,6).
static func jorro(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var alto := float(op.get("alto", raio * 6.5))
	var base := _com({"em_pe": true, "sobe": 0.16, "cai": 0.4, "vida": 1.05, "calor": 0.6}, op)
	var gira := randf() * TAU
	var jatos := int(op.get("jatos", 3)) if not C.baixa() else 1
	for i in jatos:
		var a := gira + TAU * i / jatos + randf_range(-0.4, 0.4)
		var k := randf_range(0.42, 0.72)
		var fora := Vector2(cos(a), sin(a))
		_parede(raiz, "Jato", pos + Vector3(fora.x, 0, fora.y) * raio * 0.5, Vector3.ZERO, pal, _com(base, {"de": raio * 0.52, "ate": raio, "alto": alto * k,
				"tomba": fora * alto * k * randf_range(0.35, 0.6), "gira": 0.0, "atraso": float(op.get("atraso", 0.0)) + 0.03 + 0.05 * i, "cai": float(base["cai"]) * 0.8}))
	return _parede(raiz, "Jorro", pos, Vector3.ZERO, pal, _com(base, {"de": raio, "ate": raio, "alto": alto, "tomba": Vector2.from_angle(gira) * alto * 0.08}))


static func _parede(raiz: Node, nome: String, pos: Vector3, rumo: Vector3, pal: Dictionary, op: Dictionary) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat("parede", pal, op)
	_por_materia(m, pal, op, raiz, pos)
	var vida := float(op["vida"])
	m.set_shader_parameter("em_pe", bool(op.get("em_pe", false)))
	m.set_shader_parameter("largo", op.get("largo", Vector2.ONE))
	m.set_shader_parameter("curva", op.get("curva", Vector2.ZERO))
	m.set_shader_parameter("tomba", op.get("tomba", Vector2.ZERO))
	for k in ["arco", "de", "ate", "vel", "abre", "alto", "sobe", "cai", "vida", "linguas", "largura", "beira", "varia", "cauda", "recua", "calor"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	var mi := _peca(raiz, nome, _roda(224, 24) if not C.baixa() else _roda(96, 16), m, pos, -_angulo(rumo) if rumo != Vector3.ZERO else float(op.get("gira", randf() * TAU)))
	var alto := float(op["alto"]) * 1.3
	var largo: Vector2 = op.get("largo", Vector2.ONE)
	var r := maxf(float(op["de"]), float(op["ate"])) * (2.4 if op.has("em_pe") else 1.0) + alto + maxf(largo.x, largo.y)
	mi.custom_aabb = AABB(Vector3(-r, -6.0, -r), Vector3(r * 2.0, alto + 12.0, r * 2.0))
	if bool(op.get("sombra", true)) and not C.baixa():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_relogio(mi, m, vida, op)
	return mi


## Poça de lodo no chão. op: "vida" (5 s), "abre" (0,35 s), "seca" (1,4 s finais), "bolhas" (0,6: 0 a 1), "calor" (0,3).
static func poca(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat("poca_lodo", pal, op)
	_por_materia(m, pal, op, raiz, pos)
	var vida := float(op.get("vida", 5.0))
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("vida", vida)
	for k in ["abre", "seca", "bolhas", "calor"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	var mi := _peca(raiz, "Poca", _grade(Vector2(raio, raio)), m, pos, 0.0)
	mi.custom_aabb = AABB(Vector3(-raio, -4.0, -raio) * 1.35, Vector3(raio * 2.7, 8.0, raio * 2.7))
	# por baixo dos avisos de golpe, que também são colados no chão
	mi.sorting_offset = -2.0
	_relogio(mi, m, vida, op)
	return mi


## Bolha de lodo que incha em `raiz` (chão, osso, mão) e estoura. op: "sobe" (0,5 s), "estoura" (1 s), "treme" (0,08), "oca" (1; 0 = massa cheia),
##   "calor" (0,5), "pingos" (true: gotas quando estoura), "mundo" (Node: dono das gotas, se a bolha está presa a um osso).
static func bolha(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> MeshInstance3D:
	if not C.ok(raiz):
		return null
	var m := _mat("bolha", pal, op)
	_por_materia(m, pal, op, raiz, pos)
	var estoura := float(op.get("estoura", 1.0))
	for k in ["sobe", "estoura", "treme", "oca", "calor"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	if not _cache.has("bola"):
		var e := SphereMesh.new()
		e.radius = 1.0
		e.height = 2.0
		e.radial_segments = 28
		e.rings = 14
		_cache["bola"] = e
	var mi := _peca(raiz, "Bolha", _cache["bola"], m, pos, 0.0)
	mi.scale = Vector3.ONE * raio / maxf(0.001, (raiz as Node3D).global_transform.basis.get_scale().x if raiz is Node3D else 1.0)
	mi.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	if not C.baixa() and raio > 0.5:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if bool(op.get("pingos", true)):
		var quando := float(op.get("atraso", 0.0)) + estoura
		var alvo: Node = op.get("mundo", raiz)
		C.depois(mi, quando, func() -> void:
			estilhacos(alvo, mi.global_position, raio * 0.6, pal, _com(op, {"atraso": 0.0, "forma": "gota", "qtd": 10, "tam": raio * 0.16, "alto": 0.7})))
	_relogio(mi, m, estoura + 0.24, op)
	return mi


## Bola de lodo que voa em arco de `de` a `ate` em `tempo` s, bamboleando e pingando. Quem chama cuida do que ela faz ao cair.
## op: "raio" (0,8 m), "arco" (m acima da reta; distância·0,28).
static func bola(raiz: Node, de: Vector3, ate: Vector3, tempo: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var no := Projetil.new()
	no.name = "Bola"
	no.de = de
	no.ate = ate
	no.tempo = maxf(0.05, tempo)
	no._t = -float(op.get("atraso", 0.0))
	no.arco = float(op.get("arco", de.distance_to(ate) * 0.28))
	no.giro = 2.5
	no.eixo = Vector3(ate.z - de.z, 0.0, de.x - ate.x).normalized() if Vector2(ate.x - de.x, ate.z - de.z).length() > 0.1 else Vector3.RIGHT
	raiz.add_child(no)
	no.global_position = de
	var raio := float(op.get("raio", 0.8))
	no.peca = bolha(no, de, raio, pal, _com({"sobe": 0.12, "estoura": tempo + 2.0, "treme": 0.16, "oca": 0.0, "calor": 0.5}, _com(op, {"pingos": false, "atraso": 0.0})))
	var p := C.emissor(no, "brasa", false, 1.0, C.n(14), 0.55)
	p.mesh = tufo(raio * 0.8)
	p.one_shot = false
	p.explosiveness = 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raio * 0.5
	p.gravity = Vector3(0, -11.0, 0)
	p.scale_amount_curve = C.curva(1.0, 0.3)
	p.color_ramp = C.rampa(0.9, true)
	var cor: Color = (no.peca.material_override as ShaderMaterial).get_shader_parameter("cor_b")
	p.color_initial_ramp = C.sorteio([cor.darkened(0.2), cor.darkened(0.55)], [0.5, 0.5])
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.emitting = true
	no.trilha = p
	return no


# ---------------------------------------------------------------- receita pronta

## O impacto inteiro na ordem do estilo do jogo: clarão → pétalas → lajes + rachadura → estilhaços + faíscas → poeira.
## Cada camada aceita um Dictionary próprio (opções da peça) ou false para desligar:
##   "clarao", "petalas", "coluna" (desligada), "lajes", "cratera", "estilhacos", "faiscas", "poeira", "flor" (desligada).
## "peso" (1): <1 golpe leve (sem coluna, menos pedaços), >1 o golpe de encerrar. "rumo": empurra tudo para um lado.
static func impacto(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> void:
	if not C.ok(raiz):
		return
	var peso := float(op.get("peso", 1.0))
	var at := float(op.get("atraso", 0.0))
	var rumo: Vector3 = op.get("rumo", Vector3.ZERO)
	var comum := {"brilho": float(op.get("brilho", 1.0))}
	if rumo != Vector3.ZERO:
		comum["rumo"] = rumo
		comum["dir"] = rumo.normalized() * 0.6
	var faz := func(nome: String, padrao) -> Variant:
		var v = op.get(nome, padrao)
		if v is bool:
			return _com(comum, {}) if v else null
		return _com(comum, v) if v is Dictionary else null
	var o = faz.call("clarao", true)
	if o != null:
		clarao(raiz, pos, raio * 0.95, pal, _com({"atraso": at, "luz": 2.0 + 2.0 * peso}, o))
	o = faz.call("petalas", true)
	if o != null:
		petalas(raiz, pos, raio * 0.95, raio * 0.6, pal, _com({"atraso": at, "pende": rumo * raio * 0.25}, o))
	o = faz.call("coluna", false)
	if o != null:
		coluna(raiz, pos, raio * 0.28, raio * 1.9, pal, _com({"atraso": at}, o))
	o = faz.call("lajes", raio > 1.6)
	if o != null:
		lajes(raiz, pos, raio * 0.8, pal, _com({"atraso": at + 0.01}, o))
	o = faz.call("cratera", true)
	if o != null:
		cratera(raiz, pos, raio * 1.25, pal, _com({"atraso": at}, o))
	o = faz.call("flor", false)
	if o != null:
		flor(raiz, pos, raio * 0.6, pal, _com({"atraso": at + 0.04}, o))
	o = faz.call("estilhacos", true)
	if o != null:
		estilhacos(raiz, pos, raio * 0.55, pal, _com({"atraso": at + 0.02, "qtd": int(12 + 12 * peso), "tam": clampf(raio * 0.095, 0.1, 0.62)}, o))
	o = faz.call("faiscas", true)
	if o != null:
		faiscas(raiz, pos + Vector3(0, raio * 0.08, 0), raio, pal, _com({"atraso": at, "qtd": int(10 + 12 * peso)}, o))
	o = faz.call("poeira", true)
	if o != null:
		poeira(raiz, pos, raio * 0.85, pal, _com({"atraso": at + 0.06, "qtd": int(9 + 7 * peso)}, o))


# ---------------------------------------------------------------- ajudantes

## A areia de chao.gdshader.
const AREIA := Color(0.91, 0.8, 0.58)


## Cor do chão naquele ponto (main.cor_do_chao), para as placas, a poeira e a terra grudada combinarem com o bioma.
static func cor_chao(raiz: Node, pos: Vector3) -> Color:
	var t := Efeitos._terreno(raiz)
	# nas Arenas e na Fenda, 150 m abaixo do mapa, o chão é laje: a cor do bioma que está em cima não vale
	if t != null and t.has_method("cor_do_chao") and absf(pos.y - float(t.altura(pos))) < 60.0:
		var cor: Color = t.cor_do_chao(pos)
		# na praia o chão é pintado de areia por cima da cor do bioma (chao.gdshader); sem isto, a laje quebrada na areia saía verde
		if t.relevo != null and t.relevo.has_method("areia"):
			cor = cor.lerp(AREIA, smoothstep(0.0, 0.6, float(t.relevo.areia(pos))))
		return cor
	return Color(0.42, 0.4, 0.34)


## Quanto a cena está clara agora: 0 noite de lua, 1 dia.
static func claridade() -> float:
	var arv := Engine.get_main_loop() as SceneTree
	var mundo := arv.root.find_world_3d() if arv != null else null
	if mundo == null or mundo.environment == null:
		return 1.0
	return clampf(inverse_lerp(0.24, 0.6, mundo.environment.ambient_light_energy), 0.0, 1.0)


## A paleta na luz da hora, para matéria sem luz própria (lodo, corda) nos shaders que a cena não ilumina: sem isto ela
## brilha de noite.
static func na_luz(pal: Dictionary) -> Dictionary:
	var k := lerpf(0.82, 1.0, claridade())
	var r := pal.duplicate()
	for c in ["nucleo", "energia", "borda"]:
		var cor: Color = pal[c]
		r[c] = Color(cor.r * k, cor.g * k, cor.b * k, cor.a)
	return r


static func materia_de(pal: Dictionary, op: Dictionary = {}) -> String:
	return String(op.get("materia", pal.get("materia", "pedra")))


## Acerta um material de peça já no ar (quem segura uma pedra pode esquentá-la, por exemplo).
static func param(no: Node, nome: String, valor) -> void:
	if no is GeometryInstance3D and (no as GeometryInstance3D).material_override is ShaderMaterial:
		((no as GeometryInstance3D).material_override as ShaderMaterial).set_shader_parameter(nome, valor)


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r


static func _mat(nome: String, pal: Dictionary, op: Dictionary) -> ShaderMaterial:
	var k := "s|" + nome
	if not _cache.has(k):
		_cache[k] = load(DIR + nome + ".gdshader")
	var m := ShaderMaterial.new()
	m.shader = _cache[k]
	m.set_shader_parameter("ruidos", _tex("vfx_ruidos"))
	m.set_shader_parameter("cor_luz", op.get("cor_luz", pal["energia"]))
	m.set_shader_parameter("cor_miolo", op.get("cor_miolo", pal["nucleo"]))
	m.set_shader_parameter("cor_borda", op.get("cor_borda", pal["borda"]))
	m.set_shader_parameter("brilho", float(op.get("brilho", 1.0)))
	m.set_shader_parameter("t", 0.0)
	if Efeitos.ponte != null:
		Efeitos.ponte.por_no_chao(m)
	return m


## Material de uma peça solta. Com op "pintura" (o material do corpo de onde ela foi arrancada), a peça leva a pintura dele em
## vez de matéria; "tinge" 1 = o corpo está com a pele de um elemento.
static func _mat_solto(raiz: Node, pos: Vector3, pal: Dictionary, op: Dictionary) -> ShaderMaterial:
	var corpo = op.get("pintura")
	var m := _mat("solto" if corpo == null else "pedaco", pal, op)
	if corpo == null:
		_por_materia(m, pal, op, raiz, pos)
	else:
		for nome in ["textura", "relevo", "clarear", "contraluz", "claro", "cor_a", "cor_b"]:
			m.set_shader_parameter(nome, corpo.get_shader_parameter(nome))
		m.set_shader_parameter("tinge", float(op.get("tinge", 0.0)))
	m.set_shader_parameter("calor", float(op.get("calor", 0.0)))
	return m


## Cores do corpo da peça conforme a matéria. A pedra puxa a cor do chão do lugar.
static func _por_materia(m: ShaderMaterial, pal: Dictionary, op: Dictionary, raiz: Node, pos: Vector3) -> void:
	var nome := materia_de(pal, op)
	var chao := cor_chao(raiz, pos)
	var a := Color(0.13, 0.11, 0.1)
	var b := Color(0.5, 0.46, 0.41)
	var en: Color = pal["energia"]
	match nome:
		"gelo":
			a = en.darkened(0.72)
			b = en.lerp(Color(0.8, 0.93, 1.0), 0.55)
		"magma":
			a = Color(0.05, 0.04, 0.04)
			b = Color(0.24, 0.19, 0.17)
		"lodo":
			a = pal["borda"].darkened(0.35)
			b = pal["energia"].lerp(pal["fumaca"], 0.3).darkened(0.14)
		"bronze":
			a = Color(0.2, 0.12, 0.05)
			b = Color(0.66, 0.46, 0.2)
		"fio":
			a = pal["borda"]
			b = pal["fumaca"].lightened(0.35)
		"agua":
			a = en.darkened(0.75)
			b = en.darkened(0.15)
		"raio":
			a = Color(0.1, 0.1, 0.13)
			b = Color(0.38, 0.38, 0.45)
		"sombra":
			a = Color(0.035, 0.03, 0.05)
			b = Color(0.1, 0.09, 0.13)
		_:
			a = chao.darkened(0.68).lerp(Color(0.13, 0.12, 0.12), 0.4)
			b = chao.lerp(Color(0.56, 0.53, 0.49), 0.62)
	m.set_shader_parameter("materia", maxi(0, MATERIAS.find(nome)))
	m.set_shader_parameter("cor_a", op.get("cor_a", pal.get("materia_a", a)))
	m.set_shader_parameter("cor_b", op.get("cor_b", pal.get("materia_b", b)))
	m.set_shader_parameter("cor_c", op.get("cor_c", pal.get("materia_c", (pal.get("materia_b", b) as Color).lightened(0.35))))
	m.set_shader_parameter("cor_chao", op.get("cor_chao", chao))
	if pal.has("materia_faixa"):  # arenito: a camada clara
		m.set_shader_parameter("faixas", 1.0)
		m.set_shader_parameter("cor_faixa", pal["materia_faixa"])
	for k in ["azinhavre", "gasta"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("segue", 1.0 if _segue(raiz, pos) else 0.0)


## O golpe foi no relevo (e não em cima de uma ponte ou da Fenda)?
static func _segue(raiz: Node, pos: Vector3) -> bool:
	var t := Efeitos._terreno(raiz)
	return t != null and absf(pos.y - Efeitos.altura_chao(t, pos)) < 1.4


static func _no_chao(terreno: Node, p: Vector3) -> Vector3:
	if terreno == null:
		return p
	var h := Efeitos.altura_chao(terreno, p)
	return Vector3(p.x, h, p.z) if absf(p.y - h) < 5.0 else p


static func _angulo(rumo: Vector3) -> float:
	return atan2(rumo.z, rumo.x) if absf(rumo.x) + absf(rumo.z) > 0.001 else 0.0


## Giro em y que leva o +x da peça para `rumo`.
static func _rumo(op: Dictionary) -> float:
	return -_angulo(op["rumo"]) if op.has("rumo") else randf() * TAU


static func _peca(raiz: Node, nome: String, malha: Mesh, m: ShaderMaterial, pos: Vector3, giro: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = malha
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)
	mi.global_transform = Transform3D(Basis(Vector3.UP, giro), pos)
	return mi


static func _multi(malha: Mesh, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = malha
	mm.instance_count = n
	return mm


static func _no_multi(pai: Node3D, mm: MultiMesh, m: Material, caixa: AABB) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.custom_aabb = caixa
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


## Põe o relógio da peça para andar (depois do "atraso") e a apaga no fim.
static func _relogio(no: Node3D, m: ShaderMaterial, dur: float, op: Dictionary) -> Tween:
	var atraso := float(op.get("atraso", 0.0))
	var tw := no.create_tween()
	if atraso > 0.0:
		no.visible = false
		tw.tween_interval(atraso)
		tw.tween_callback(no.set.bind("visible", true))
	tw.tween_property(m, "shader_parameter/t", dur, dur).from(0.0)
	tw.tween_callback(no.queue_free)
	return tw


static func _malha(nome: String) -> Mesh:
	var k := "m|" + nome
	if not _cache.has(k):
		_cache[k] = load(MALHAS + nome + ".res")
	return _cache[k]


## Os pontos mais saídos da malha em 26 direções (tamanho 1): é com eles que uma peça solta toca o chão e se deita.
static func _pontas(nome: String) -> PackedVector3Array:
	var k := "p|" + nome
	if not _cache.has(k):
		var r := PackedVector3Array()
		var todos: PackedVector3Array = _malha(nome).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in 27:
			var d := Vector3(i % 3 - 1, (i / 3) % 3 - 1, i / 9 - 1)
			var longe := -INF
			var ponta := Vector3.ZERO
			for v in todos:
				if v.dot(d) > longe:
					longe = v.dot(d)
					ponta = v
			if d != Vector3.ZERO and not r.has(ponta):
				r.append(ponta)
		_cache[k] = r
	return (_cache[k] as PackedVector3Array).duplicate()


## Textura de cálculo com mipmap feito aqui: os .import não vão para o git, e sem mipmap ela chuvisca de longe.
static func _tex(nome: String, mip: bool = true) -> Texture2D:
	var k := "t|" + nome
	if not _cache.has(k):
		var t: Texture2D = load("res://assets/efeitos/%s.png" % nome)
		if mip and t != null:
			var img := t.get_image()
			if img != null:
				if img.is_compressed():
					img.decompress()
				if not img.has_mipmaps():
					img.generate_mipmaps()
				t = ImageTexture.create_from_image(img)
		_cache[k] = t
	return _cache[k]


## Grade plana de -1 a 1 (UV 0–1). O relevo dobra a cada 2 m: com gomos de mais de ~0,6 m, o desenho afunda nas dobras e aparece
## furado. De quatro em quatro gomos, para tamanhos vizinhos dividirem a mesma malha.
static func _grade(meio: Vector2) -> Mesh:
	var nx := clampi(ceili(meio.x * 2.0 / 0.55 / 4.0) * 4, 4, 64)
	var nz := clampi(ceili(meio.y * 2.0 / 0.55 / 4.0) * 4, 4, 64)
	var k := "g|%d|%d" % [nx, nz]
	if not _cache.has(k):
		var p := PlaneMesh.new()
		p.size = Vector2(2, 2)
		p.subdivide_width = nx - 1
		p.subdivide_depth = nz - 1
		_cache[k] = p
	return _cache[k]


static func _quadro() -> Mesh:
	if not _cache.has("q"):
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		_cache["q"] = q
	return _cache["q"]


## Quadro de um tufo de pó solto (`tam` m) para CPUParticles3D com anim_speed 1: recebe a luz da cena (vfx/po_solto.gdshader).
static func tufo(tam: float) -> Mesh:
	var chave := "tufo|%.2f" % tam
	if not _cache.has(chave):
		if not _cache.has("mat_tufo"):
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/vfx/po_solto.gdshader")
			m.set_shader_parameter("ruidos", _tex("vfx_ruidos"))
			_cache["mat_tufo"] = m
		var q := QuadMesh.new()
		q.size = Vector2(tam, tam)
		q.material = _cache["mat_tufo"]
		_cache[chave] = q
	return _cache[chave]


## Grade volta × altura (a forma sai do shader). UV.x volta, UV.y pé → ponta.
static func _roda(voltas: int = 64, alturas: int = 9) -> Mesh:
	var chave := "roda|%d|%d" % [voltas, alturas]
	if not _cache.has(chave):
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var ix := PackedInt32Array()
		for j in alturas + 1:
			for i in voltas + 1:
				var u := float(i) / voltas
				v.append(Vector3(cos(u * TAU), float(j) / alturas, sin(u * TAU)))
				uv.append(Vector2(u, float(j) / alturas))
		for j in alturas:
			for i in voltas:
				var k := j * (voltas + 1) + i
				ix.append_array([k, k + 1, k + voltas + 1, k + 1, k + voltas + 2, k + voltas + 1])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_cache[chave] = m
	return _cache[chave]


## Cinta fina de uma volta (UV.x volta, UV.y largura): a forma sai do shader dos anéis.
static func _cinta() -> Mesh:
	if not _cache.has("cinta"):
		var voltas := 56
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var ix := PackedInt32Array()
		for i in voltas + 1:
			var a := TAU * i / voltas
			for j in 2:
				v.append(Vector3(cos(a), j, sin(a)))
				uv.append(Vector2(float(i) / voltas, j))
		for i in voltas:
			ix.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		_cache["cinta"] = m
	return _cache["cinta"]


class Rastro extends MeshInstance3D:
	var alvo: Node3D
	var dentro := Vector3.ZERO
	var ponta := Vector3.UP
	var dura := 0.22
	var solto := false
	var _pontos: Array = []  # [dentro, ponta, idade]
	var _im := ImmediateMesh.new()

	func _ready() -> void:
		mesh = _im
		custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)

	func soltar() -> void:
		solto = true

	func _process(delta: float) -> void:
		for p in _pontos:
			p[2] += delta
		while not _pontos.is_empty() and _pontos[-1][2] > dura:
			_pontos.pop_back()
		if alvo == null or not is_instance_valid(alvo) or not alvo.is_inside_tree():
			solto = true
		if not solto:
			var g := alvo.global_transform
			_pontos.push_front([g * dentro, g * ponta, 0.0])
		elif _pontos.is_empty():
			queue_free()
			return
		_im.clear_surfaces()
		var n := _pontos.size()
		if n < 2:
			return
		# curva suave entre as amostras: a 30 quadros a mão anda metros de um quadro para o outro
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in n - 1:
			var a: Array = _pontos[maxi(0, i - 1)]
			var b: Array = _pontos[i]
			var c: Array = _pontos[i + 1]
			var d: Array = _pontos[mini(n - 1, i + 2)]
			for s in 4:
				var k := s / 4.0
				_im.surface_set_uv(Vector2(lerpf(b[2], c[2], k) / dura, 0.0))
				_im.surface_add_vertex(b[0].cubic_interpolate(c[0], a[0], d[0], k))
				_im.surface_set_uv(Vector2(lerpf(b[2], c[2], k) / dura, 1.0))
				_im.surface_add_vertex(b[1].cubic_interpolate(c[1], a[1], d[1], k))
		_im.surface_end()


## Pedras no ar (ver `suspensas`): poucas, contadas no processador, para poderem ser soltas a qualquer momento.
class Suspensas extends Node3D:
	var pedras: Array = []
	var sobe := 1.6
	var solto := false
	var _t := 0.0

	## Joga todas para fora a partir do centro.
	func explodir(vel: float) -> void:
		_soltar(func(p: Dictionary) -> Vector3:
			var fora := Vector3(p["p"].x, 0, p["p"].z).normalized()
			return fora * vel * randf_range(0.7, 1.2) + Vector3.UP * vel * randf_range(0.15, 0.4))

	## Empurra todas para um lado (sopro, palmas).
	func soprar(rumo: Vector3, vel: float) -> void:
		_soltar(func(_p: Dictionary) -> Vector3: return (rumo * randf_range(0.7, 1.25) + Vector3(randf_range(-0.2, 0.2), randf_range(0.05, 0.3), randf_range(-0.2, 0.2))) * vel)

	## Larga no chão.
	func cair() -> void:
		_soltar(func(_p: Dictionary) -> Vector3: return Vector3.UP * randf_range(-0.5, 1.0))

	func _soltar(v: Callable) -> void:
		if solto:
			return
		solto = true
		_t = 0.0
		for p in pedras:
			p["v"] = v.call(p)

	func _process(delta: float) -> void:
		_t += delta
		if solto and _t > 2.6:
			queue_free()
			return
		for p: Dictionary in pedras:
			if solto:
				if p["v"] == Vector3.INF:
					if _t > 1.8:
						p["p"].y -= delta * 1.2
					continue
				p["v"].y -= 26.0 * delta
				p["p"] += p["v"] * delta
				p["giro"] += p["roda"] * 5.0 * delta
				if p["p"].y < p["chao"] and p["v"].y < 0.0:
					p["p"].y = p["chao"]
					p["v"] = p["v"] * 0.35 * Vector3(1, -1, 1) if p["v"].y < -5.0 else Vector3.INF
			else:
				var k := clampf((_t - p["atraso"]) / sobe, 0.0, 1.0)
				k = k * k * (3.0 - 2.0 * k)
				p["giro"] += p["roda"] * delta * k
				var treme := 0.05 * k * k
				p["p"].y = p["chao"] - p["tam"] * 0.4 * (1.0 - k) + p["alto"] * k + sin(_t * 31.0 + p["giro"]) * treme
		_pintar()

	func _pintar() -> void:
		for p: Dictionary in pedras:
			(p["mm"] as MultiMesh).set_instance_transform(p["i"], Transform3D(Basis(p["eixo"], p["giro"]).scaled(Vector3.ONE * p["tam"]), p["p"]))


## Matacões rolando (ver `rolantes`).
class Rolantes extends Node3D:
	var pedras: Array = []
	var mm: MultiMesh
	var terreno: Node
	var freio := 1.5
	var vida := 1.4
	var meia := 0.5
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		var resta := false
		for p: Dictionary in pedras:
			if _t < p["atraso"]:
				resta = true
				continue
			var raio: float = p["tam"] * meia
			var v: Vector3 = p["v"]
			if p.has("parou"):
				if _t - p["parou"] > vida:
					p["p"].y -= delta * p["tam"] * 1.6
				resta = resta or _t - p["parou"] < vida + 0.8
				continue
			resta = true
			v.y -= 24.0 * delta
			p["p"] += v * delta
			var chao := raio * 0.85
			if terreno != null:
				chao += Efeitos.altura_chao(terreno, global_position + p["p"]) - global_position.y
			if p["p"].y < chao:
				p["p"].y = chao
				v.y = -v.y * 0.3 if v.y < -3.0 else 0.0
				v -= Vector3(v.x, 0, v.z) * minf(1.0, freio * delta)
			var anda := Vector2(v.x, v.z).length()
			if anda > 0.05:
				p["q"] = Quaternion(Vector3(v.z, 0, -v.x).normalized(), anda / raio * delta) * p["q"]
			if anda < 0.5 and v.y == 0.0:
				p["parou"] = _t
			p["v"] = v
		_pintar()
		if not resta:
			queue_free()

	func _pintar() -> void:
		for i in pedras.size():
			var p: Dictionary = pedras[i]
			var e: float = p["tam"] * meia if _t >= p["atraso"] else 0.0001
			mm.set_instance_transform(i, Transform3D(Basis(p["q"]) * Basis.from_scale(p["torta"] * e), p["p"]))


## Peças que brotam, balançam e tombam ou desabam (ver `pecas`).
class Pecas extends Node3D:
	var lista: Array = []
	var mats: Array = []
	var terreno: Node
	var calor := 0.0
	var esfria := 0.8
	var _t := 0.0

	## Encurta a espera: tudo o que ainda está de pé sai agora.
	func acabar() -> void:
		for p: Dictionary in lista:
			p["fica"] = minf(p["fica"], maxf(0.0, _t - p["atraso"] - p["entra"]))

	func _process(delta: float) -> void:
		_t += delta
		if calor > 0.0:
			calor = maxf(0.0, calor - delta / esfria)
			for m: ShaderMaterial in mats:
				m.set_shader_parameter("calor", calor)
		if not _andar(delta):
			queue_free()

	func _andar(delta: float) -> bool:
		var resta := false
		for p: Dictionary in lista:
			var tau: float = _t - p["atraso"]
			var x := Transform3D(p["b"], p["p"])
			var some := 1.0
			if tau < 0.0:
				resta = true
				some = 0.0
			elif tau < p["entra"]:
				resta = true
				var q: float = tau / p["entra"] - 1.0
				x.origin += p["vem"] * (-q * (q + 2.0) if p["queda"] else -(2.4 * q * q * q + 1.4 * q * q))
			else:
				tau -= p["entra"]
				var u: float = clampf(tau / maxf(0.01, p["fica"]), 0.0, 1.0)
				var pende: Vector3 = p["balanca"]
				if pende != Vector3.ZERO:
					# a coluna inteira entorta em volta do pé: vai, volta e não aguenta mais
					var k := 0.22 * sin(u * 8.0) * (1.0 - u) + u * u * u
					var r := Basis(Vector3.UP.cross(pende).normalized(), pende.length() * k)
					x = Transform3D(r, p["chao"] - r * (p["chao"] as Vector3)) * x
				if tau < p["fica"]:
					resta = true
				else:
					tau -= p["fica"]
					match p["fim"]:
						"tomba":
							x = _tomba(p, x, tau)
							resta = resta or tau < p["cai"] + 1.5
						"solta":
							if not p.has("x"):
								p["x"] = x
								p["v"] += Vector3(pende.x, 0, pende.z) * (x.origin.y - p["chao"].y) * 1.6
							x = _solta(p, delta)
							resta = resta or not p.has("parou") or _t - p["parou"] < p["descansa"] + 0.7
						"some":
							some = 1.0 - clampf(tau / p["cai"], 0.0, 1.0)
							resta = resta or tau < p["cai"]
						_:
							x.origin.y -= (p["esc"].y * 1.3 + p["p"].y - p["chao"].y) * pow(clampf(tau / 0.55, 0.0, 1.0), 1.6)
							resta = resta or tau < 0.55
			(p["mm"] as MultiMesh).set_instance_transform(p["i"], Transform3D(x.basis * Basis.from_scale((p["esc"] as Vector3) * maxf(some, 0.0001)), x.origin))
		return resta

	## Gira em volta da beira de baixo até deitar; bate, treme uma vez, descansa e afunda.
	func _tomba(p: Dictionary, x: Transform3D, tau: float) -> Transform3D:
		var rumo: Vector3 = p["rumo"]
		var beira: Vector3 = p["chao"] + rumo * p["meia"]
		var k: float = tau / p["cai"]
		var a := 1.5 * pow(clampf(k, 0.0, 1.0), 2.3)
		if k > 1.0:
			a -= 0.07 * maxf(0.0, sin((k - 1.0) * 11.0)) * exp(-(k - 1.0) * 5.0)
		var r := Basis(Vector3.UP.cross(rumo).normalized(), a)
		x = Transform3D(r, beira - r * beira) * x
		x.origin.y -= maxf(0.0, tau - p["cai"] - 0.75) * p["meia"] * 3.6
		return x

	## Voa, quica e, no chão, tomba em volta do ponto que tocou até ficar deitada nos dela; descansa e afunda.
	func _solta(p: Dictionary, delta: float) -> Transform3D:
		var x: Transform3D = p["x"]
		if p.has("parou"):
			var ja: float = _t - p["parou"] - p["descansa"]
			if ja > 0.0:
				x.origin.y -= p["alto"] * 1.1 * pow(minf(ja / 0.7, 1.0), 1.6)
			return x
		var v: Vector3 = p["v"]
		var w: Vector3 = p["w"]
		v.y -= 24.0 * delta
		x.origin += v * delta
		if w.length_squared() > 0.0001:
			x.basis = (Basis(w.normalized(), w.length() * delta) * x.basis).orthonormalized()
		var qual := _mais_baixa(p, x.basis)
		var toca: Vector3 = x.basis * p["pontas"][qual]  # da origem ao ponto apoiado
		var chao: float = p["chao"].y
		if terreno != null:
			chao = Efeitos.altura_chao(terreno, global_position + x.origin + toca) - global_position.y
		if x.origin.y + toca.y < chao:
			x.origin.y = chao - toca.y
			if v.y < -4.0:
				v = Vector3(v.x * 0.55, -v.y * 0.24, v.z * 0.55)
				w *= 0.45
			else:
				# o peso puxa o meio da peça para baixo, em volta do ponto apoiado
				var r: Vector3 = x.basis * (p["meio"] as Vector3) - toca
				var puxa := Vector3.UP.cross(Vector3(r.x, 0, r.z)) * (24.0 / maxf(0.05, r.length_squared() * 1.33))
				if qual != p.get("qual", qual) and w.dot(puxa) < 0.0:
					# passou para um ponto do outro lado: a batida come o giro, e é assim que ela para
					w *= 0.35
					if w.length() < 0.5:
						p["parou"] = _t
				p["qual"] = qual
				w = (w + puxa * delta) * Vector3(1.0, exp(-8.0 * delta), 1.0)
				# o ponto apoiado fica onde está: quem anda é a origem
				x.origin += toca - Basis(w.normalized(), w.length() * delta) * toca if w.length_squared() > 0.0001 else Vector3.ZERO
				v = Vector3(v.x, 0.0, v.z) * exp(-9.0 * delta)
				p["deita"] = float(p.get("deita", 0.0)) + delta
				if p["deita"] > 1.6:
					p["parou"] = _t
				if p.has("parou"):
					p["alto"] = (x.basis * (p["pontas"][_mais_baixa(p, x.basis.scaled(-Vector3.ONE))] as Vector3)).y - toca.y
		p["v"] = v
		p["w"] = w
		p["x"] = x
		return x

	## Qual das pontas da peça fica mais baixa na pose `b`.
	func _mais_baixa(p: Dictionary, b: Basis) -> int:
		var pontas: PackedVector3Array = p["pontas"]
		var alto := Vector3(b.x.y, b.y.y, b.z.y)
		var r := 0
		for i in pontas.size():
			if pontas[i].dot(alto) < pontas[r].dot(alto):
				r = i
		return r


class Projetil extends Node3D:
	var de := Vector3.ZERO
	var ate := Vector3.ZERO
	var tempo := 1.0
	var arco := 4.0
	var giro := 6.0
	var eixo := Vector3.RIGHT
	var peca: MeshInstance3D
	var trilha: CPUParticles3D
	var fica := 0.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		visible = _t >= 0.0
		if _t < 0.0:
			return
		var k := minf(1.0, _t / tempo)
		if _t <= tempo:
			global_position = de.lerp(ate, k) + Vector3(0, 4.0 * arco * k * (1.0 - k), 0)
			if peca != null:
				peca.basis = Basis(eixo, giro * k).scaled(Vector3.ONE * peca.scale.x)
		elif peca != null:
			if trilha != null:
				trilha.emitting = false
			var afunda := (_t - tempo - fica) / 0.35 if fica > 0.0 else 1.0
			if afunda >= 1.0:
				peca.queue_free()
				peca = null
			else:
				peca.position.y = -peca.scale.x * maxf(0.0, afunda)
		if _t > tempo + fica + 0.8:
			queue_free()
