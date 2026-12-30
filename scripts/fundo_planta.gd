## Planta sorteada de um andar das Fendas Profundas: plataformas redondas, pontes, salas, inimigos, baús e enfeites.
## Só faz conta, não cria nó nenhum. A mesma semente dá sempre a mesma planta em qualquer computador: no coop o anfitrião
## manda a semente e o andar, e cada um monta o seu. Quem ergue as peças é o fundo_andar.gd.
##
## A primeira plataforma é a entrada, na origem; cada nova nasce na ponta de uma ponte que sai de outra, em qualquer
## direção, então sempre há caminho entre todas. A do chefe é a mais longe da entrada e só tem uma ponte.
extends RefCounted

const ANDARES := 5
## Plataformas de cada andar, sem contar a do chefe: a menor e a maior quantidade.
const SALAS := [[5, 6], [6, 7], [6, 8], [7, 8], [7, 9]]
## Raio das plataformas, em metros.
const RAIO_ENTRADA := 8.0
const RAIO := Vector2(8.0, 12.5)
const RAIO_CHEFE := 17.0
## A porta do fundo, no último andar (fim_do_fundo.gd): meia largura na beira e quanto entra na arena.
const PORTA_LARGA := 5.8
const PORTA_ENTRA := 2.6
## O desenho a giz da Irmã Calada, no chão da plataforma antes da do chefe: lado do quadrado, em metros. O do quinto é maior.
const DESENHO := [4.8, 4.8, 4.8, 4.8, 5.4]
## Vão entre as beiras de duas plataformas ligadas, e o que tem de sobrar de abismo entre as que não são.
const VAO := Vector2(11.0, 15.0)
const FOLGA := 7.0
const PONTE_LARGURA := 4.4
## Da linha do meio da ponte até onde se pisa.
const PONTE_MEIA := 1.7
## Quem aparece em cada andar e o peso no sorteio. O bicho novo do andar é o mais comum nele.
const BANDOS := [
	{"sineiro_afundado": 5, "arrasta_corrente": 2, "sineta": 2},
	{"isca_palida": 4, "sineiro_afundado": 3, "revoada": 3, "arrasta_corrente": 1},
	{"porteiro_bronze": 3, "carcereiro": 3, "sineiro_afundado": 3, "arrasta_corrente": 2, "sineta": 1},
	{"cicatriz": 4, "vaza_bronze": 3, "enguia": 2, "isca_palida": 2, "carcereiro": 1},
	{"coro_fundo": 3, "vidreiro": 2, "cicatriz": 2, "vaza_bronze": 2, "enguia": 2, "porteiro_bronze": 1, "revoada": 1},
]
## Quanto cada um pesa na conta da sala: o Porteiro vale quase três Sineiros.
const PESO := {"sineiro_afundado": 1.0, "arrasta_corrente": 1.4, "isca_palida": 1.6, "porteiro_bronze": 2.8, "cicatriz": 1.9, "coro_fundo": 2.4,
	"vaza_bronze": 2.5, "sineta": 0.8, "enguia": 2.0, "revoada": 0.7, "carcereiro": 1.9, "vidreiro": 2.4}
## Quem só aparece em bando: quantos vêm juntos.
const JUNTOS := {"revoada": 3}
## No máximo quantos do mesmo por sala (um Coro só: dois se fortaleceriam um ao outro).
const LIMITE := {"porteiro_bronze": 1, "coro_fundo": 1, "isca_palida": 2, "cicatriz": 2, "vaza_bronze": 1, "sineta": 1, "enguia": 2, "carcereiro": 2, "vidreiro": 1}
## Enfeites da beira: altura, quanto entram da borda e o raio da colisão. `peso` = a chance no sorteio.
const BEIRA := {
	"fun_arcada": {"alt": 6.2, "entra": 1.5, "corpo": 0.0, "peso": 3, "larga": 3.6},
	"fun_estatua": {"alt": 3.6, "entra": 1.9, "corpo": 1.2, "peso": 2, "larga": 1.6},
	"fun_estandarte": {"alt": 4.6, "entra": 1.1, "corpo": 0.4, "peso": 3, "larga": 1.2},
	"fun_coluna": {"alt": 4.2, "entra": 1.9, "corpo": 1.3, "peso": 2, "larga": 1.8},
	"fun_cristal": {"alt": 2.4, "entra": 1.6, "corpo": 1.0, "peso": 1, "larga": 1.4},
	"fun_ancora": {"alt": 5.0, "entra": 1.8, "corpo": 1.1, "peso": 1, "larga": 1.6},
	"fun_ossos": {"alt": 1.5, "entra": 2.0, "corpo": 0.9, "peso": 1, "larga": 1.6},
	"fun_sarcofago": {"alt": 1.5, "entra": 2.4, "corpo": 1.3, "peso": 1, "larga": 1.8},
}


## A planta inteira. `gente` = jogadores que desceram (mais gente, salas mais cheias).
static func sortear(semente: int, andar: int, gente: int = 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	andar = clampi(andar, 1, ANDARES)
	for tentativa in 40:
		rng.seed = hash([semente, andar, tentativa])
		var p := _tentar(rng, andar)
		if not p.is_empty():
			p["semente"] = semente
			p["andar"] = andar
			_ligar(p)
			_dar_papeis(rng, p)
			_mobiliar(rng, p)
			_riscar(p)
			_povoar(rng, p, gente)
			return p
	push_error("fundo_planta: nenhuma planta coube (semente %d, andar %d)" % [semente, andar])
	return {}


static func _rumo(a: float) -> Vector3:
	return Vector3(cos(a), 0, sin(a))


static func _angulo(v: Vector3) -> float:
	return atan2(v.z, v.x)


# ---------------------------------------------------------------- plataformas e pontes

static func _tentar(rng: RandomNumberGenerator, andar: int) -> Dictionary:
	var p := {"salas": [], "pontes": []}
	_por_sala(p, Vector3.ZERO, RAIO_ENTRADA)
	var faixa: Array = SALAS[andar - 1]
	var quantas := rng.randi_range(faixa[0], faixa[1])
	var folego := 300
	while p["salas"].size() < quantas and folego > 0:
		folego -= 1
		# em geral cresce da ponta (caminho comprido); às vezes de uma do meio (galho)
		var n: int = p["salas"].size()
		_crescer(rng, p, n - 1 if rng.randf() < 0.6 else rng.randi() % n, rng.randf_range(RAIO.x, RAIO.y))
	if p["salas"].size() < quantas:
		return {}
	_ligar(p)
	# a do chefe pendura na mais longe que tiver lugar
	var passos: Array = p["passos"][0]
	var ordem := range(1, quantas)
	ordem.sort_custom(func(a, b): return passos[a] > passos[b] or (passos[a] == passos[b] and a < b))
	for de in ordem:
		if passos[de] < 2:
			break
		for vez in 40:
			if _crescer(rng, p, de, RAIO_CHEFE):
				p["chefe"] = p["salas"].size() - 1
				_atalhos(rng, p)
				return p
	return {}


static func _por_sala(p: Dictionary, meio: Vector3, raio: float) -> int:
	p["salas"].append({"id": p["salas"].size(), "meio": meio, "raio": raio, "tipo": "combate", "bocas": []})
	return p["salas"].size() - 1


## Põe uma plataforma nova na ponta de uma ponte que sai da `de`, numa direção qualquer. Falso se não couber.
static func _crescer(rng: RandomNumberGenerator, p: Dictionary, de: int, raio: float) -> bool:
	var s: Dictionary = p["salas"][de]
	var a := rng.randf() * TAU
	var vao := rng.randf_range(VAO.x, VAO.y)
	var meio: Vector3 = s["meio"] + _rumo(a) * (s["raio"] + vao + raio)
	for o in p["salas"]:
		if o["id"] != de and o["meio"].distance_to(meio) < o["raio"] + raio + FOLGA:
			return false
	for t in p["pontes"]:
		if _ate_a_ponte(t, meio) < raio + FOLGA:
			return false
	if not _cabe_ponte(p, de, -1, s["meio"] + _rumo(a) * s["raio"], meio - _rumo(a) * raio):
		return false
	var nova := _por_sala(p, meio, raio)
	_por_ponte(p, de, nova)
	return true


static func _ate_a_ponte(t: Dictionary, q: Vector3) -> float:
	return q.distance_to(Geometry3D.get_closest_point_to_segment(q, t["de"], t["ate"]))


## A ponte passa longe das outras plataformas e pontes, e as bocas não se encostam?
static func _cabe_ponte(p: Dictionary, a: int, b: int, de: Vector3, ate: Vector3) -> bool:
	for o in p["salas"]:
		if o["id"] != a and o["id"] != b and o["meio"].distance_to(Geometry3D.get_closest_point_to_segment(o["meio"], de, ate)) < o["raio"] + 5.0:
			return false
	for t in p["pontes"]:
		var perto := Geometry3D.get_closest_points_between_segments(de, ate, t["de"], t["ate"])
		if perto[0].distance_to(perto[1]) < PONTE_LARGURA + 2.6:
			return false
	return true


static func _por_ponte(p: Dictionary, a: int, b: int) -> void:
	var sa: Dictionary = p["salas"][a]
	var sb: Dictionary = p["salas"][b]
	var d: Vector3 = (sb["meio"] - sa["meio"]).normalized()
	var de: Vector3 = sa["meio"] + d * sa["raio"]
	var ate: Vector3 = sb["meio"] - d * sb["raio"]
	sa["bocas"].append(_angulo(d))
	sb["bocas"].append(_angulo(-d))
	p["pontes"].append({"a": a, "b": b, "de": de, "ate": ate, "d": d})


## Uma ou duas pontes a mais entre vizinhas, para o andar ter voltas e não ser só um corredor. O chefe fica com uma entrada só.
static func _atalhos(rng: RandomNumberGenerator, p: Dictionary) -> void:
	var quer := rng.randi_range(1, 2)
	var pares: Array = []
	for a in p["salas"]:
		for b in p["salas"]:
			if a["id"] < b["id"] and b["id"] != p["chefe"] and not _ligadas(p, a["id"], b["id"]):
				pares.append([a["id"], b["id"]])
	_embaralhar(rng, pares)
	for par in pares:
		var a: Dictionary = p["salas"][par[0]]
		var b: Dictionary = p["salas"][par[1]]
		var vao: float = a["meio"].distance_to(b["meio"]) - a["raio"] - b["raio"]
		if quer <= 0:
			return
		var d: Vector3 = (b["meio"] - a["meio"]).normalized()
		if vao < VAO.y + 3.0 and _cabe_ponte(p, par[0], par[1], a["meio"] + d * a["raio"], b["meio"] - d * b["raio"]):
			_por_ponte(p, par[0], par[1])
			quer -= 1


static func _ligadas(p: Dictionary, a: int, b: int) -> bool:
	return p["pontes"].any(func(t): return (t["a"] == a and t["b"] == b) or (t["a"] == b and t["b"] == a))


## passos[a][b] = quantas pontes de uma plataforma à outra; via[a][b] = a ponte que se pega em `a` para ir a `b`.
static func _ligar(p: Dictionary) -> void:
	var n: int = p["salas"].size()
	p["passos"] = []
	p["via"] = []
	for a in n:
		var passos: Array = []
		passos.resize(n)
		passos.fill(-1)
		passos[a] = 0
		p["passos"].append(passos)
		var fila: Array = [a]
		while not fila.is_empty():
			var s: int = fila.pop_front()
			for t in p["pontes"]:
				if t["a"] == s or t["b"] == s:
					var o: int = t["b"] if t["a"] == s else t["a"]
					if passos[o] < 0:
						passos[o] = passos[s] + 1
						fila.append(o)
	for a in n:
		var via: Array = []
		for b in n:
			var melhor := -1
			for i in p["pontes"].size():
				var t: Dictionary = p["pontes"][i]
				if (t["a"] == a or t["b"] == a) and p["passos"][t["b"] if t["a"] == a else t["a"]][b] == p["passos"][a][b] - 1:
					melhor = i
					break
			via.append(melhor)
		p["via"].append(via)


# ---------------------------------------------------------------- o que cada plataforma é

## entrada, combate, elite (guarda um baú), tesouro (fim de caminho com baú), descanso (o poço que cura) e chefe.
static func _dar_papeis(rng: RandomNumberGenerator, p: Dictionary) -> void:
	var salas: Array = p["salas"]
	for s in salas:
		s["passos"] = p["passos"][0][s["id"]]
	salas[0]["tipo"] = "entrada"
	salas[p["chefe"]]["tipo"] = "chefe"
	var livres := salas.filter(func(s): return s["tipo"] == "combate")
	# fim de caminho vira tesouro; sem nenhum, a última guarda o baú
	var pontas := livres.filter(func(s): return s["bocas"].size() == 1)
	if pontas.is_empty():
		livres[-1]["tipo"] = "elite"
	else:
		pontas[rng.randi() % pontas.size()]["tipo"] = "tesouro"
		if pontas.size() > 1:
			for s in pontas:
				if s["tipo"] == "combate":
					s["tipo"] = "elite"
					break
	# o poço fica do meio para a frente, nunca logo na segunda plataforma
	livres = salas.filter(func(s): return s["tipo"] == "combate" and s["passos"] >= 2)
	if livres.size() > 1:
		livres[rng.randi() % livres.size()]["tipo"] = "descanso"


# ---------------------------------------------------------------- enfeites

## As peças ficam em volta, na beira, longe das bocas das pontes: o meio da plataforma é da luta. As grandes demais para
## a beira (o sino caído) só entram nas plataformas largas.
static func _mobiliar(rng: RandomNumberGenerator, p: Dictionary) -> void:
	p["pecas"] = []
	p["baus"] = []
	for s in p["salas"]:
		var r: float = s["raio"]
		# uma lanterna de cada lado de cada boca, como quem marca o caminho; o segundo lado às vezes falta
		var ocupa: Array = []
		for b: float in s["bocas"]:
			ocupa.append([b, (PONTE_LARGURA / 2.0 + 0.6) / r])
			for lado in [1.0, -1.0]:
				if lado > 0.0 or rng.randf() < 0.45:
					var a: float = b + lado * (PONTE_LARGURA / 2.0 + 1.5) / r
					if _vago(ocupa, a, 0.7 / r):
						ocupa.append([a, 0.9 / r])
						_peca(p, "fun_lanterna", s, a, 1.35, 2.7, 0.45)
		var fundo := _mais_livre(ocupa, rng)
		match s["tipo"]:
			"tesouro", "elite":
				p["baus"].append({"sala": s["id"], "pos": s["meio"] + _rumo(fundo) * (r * 0.6), "giro": -fundo - PI / 2.0})
				ocupa.append([fundo, 2.2 / r])
			"descanso":
				p["poco"] = {"sala": s["id"], "pos": s["meio"]}
			"chefe":
				if p["andar"] == ANDARES:
					# a porta que não abre: o mais ao norte que a ponte deixar, de frente para a câmera
					var a := _ao_norte(ocupa, PORTA_LARGA / r)
					p["porta"] = {"pos": s["meio"] + _rumo(a) * (r - PORTA_ENTRA), "ang": a}
					ocupa.append([a, PORTA_LARGA / r])
				else:
					# o sino gigante partido, encostado na beira do lado oposto à ponte
					_peca(p, "fun_sino_caido", s, fundo, 4.2, 6.2, 3.1)
					ocupa.append([fundo, 5.4 / r])
			"combate":
				if r > 10.5 and rng.randf() < 0.6:
					_peca(p, "fun_sino_caido", s, fundo, r * 0.42, 3.0, 1.5)
		var opcoes: Array = []
		for nome in BEIRA:
			for i in int(BEIRA[nome]["peso"]):
				opcoes.append(nome)
		var usados := {}
		for vez in int(r * 0.7):
			var nome: String = opcoes[rng.randi() % opcoes.size()]
			var b: Dictionary = BEIRA[nome]
			var a := rng.randf() * TAU
			if int(usados.get(nome, 0)) >= (2 if nome == "fun_estandarte" else 1) or not _vago(ocupa, a, b["larga"] / r):
				continue
			usados[nome] = int(usados.get(nome, 0)) + 1
			ocupa.append([a, b["larga"] / r])
			_peca(p, nome, s, a, b["entra"], b["alt"], b["corpo"])
		s["ocupa"] = ocupa


## `entra`: metros da borda para dentro. A frente da peça olha para o meio da plataforma.
static func _peca(p: Dictionary, nome: String, s: Dictionary, a: float, entra: float, alt: float, corpo: float) -> void:
	p["pecas"].append({"nome": nome, "sala": s["id"], "pos": s["meio"] + _rumo(a) * (s["raio"] - entra), "giro": -a - PI / 2.0, "ang": a, "alt": alt, "corpo": corpo})


static func _vago(ocupa: Array, a: float, meia: float) -> bool:
	return ocupa.all(func(o): return absf(angle_difference(o[0], a)) > float(o[1]) + meia)


## O ângulo mais longe de tudo o que já está na beira.
static func _mais_livre(ocupa: Array, rng: RandomNumberGenerator) -> float:
	var melhor := 0.0
	var folga := -INF
	var de := rng.randf() * TAU
	for i in 36:
		var a := de + TAU * i / 36.0
		var f := INF
		for o in ocupa:
			f = minf(f, absf(angle_difference(o[0], a)) - float(o[1]))
		if f > folga:
			folga = f
			melhor = a
	return wrapf(melhor, -PI, PI)


## O ângulo livre mais perto do norte (o lado de cima da tela) para uma peça de `meia` largura.
static func _ao_norte(ocupa: Array, meia: float) -> float:
	for i in 60:
		var a := -PI / 2.0 + PI * i / 60.0 * (1.0 if i % 2 == 0 else -1.0)
		if _vago(ocupa, a, meia):
			return wrapf(a, -PI, PI)
	return -PI / 2.0


## Embaralha pelo sorteio da planta (Array.shuffle usa o sorteio global, que é diferente em cada computador).
static func _embaralhar(rng: RandomNumberGenerator, l: Array) -> void:
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = l[i]
		l[i] = l[j]
		l[j] = t


## Onde fica o desenho: na plataforma que leva à do chefe, por onde todos passam, o mais perto da ponte dele que couber
## sem peça, baú ou poço por cima. Nada aqui usa o sorteio.
static func _riscar(p: Dictionary) -> void:
	var t: Dictionary = p["pontes"].filter(func(x): return x["a"] == p["chefe"] or x["b"] == p["chefe"])[0]
	var s: Dictionary = p["salas"][t["b"] if t["a"] == p["chefe"] else t["a"]]
	var boca: Vector3 = (t["ate"] if t["a"] == p["chefe"] else t["de"]) - s["meio"]
	var meio: float = DESENHO[p["andar"] - 1] / 2.0
	var cheio: Array = [[boca, 1.4]]
	for o in p["pecas"]:
		if o["sala"] == s["id"]:
			cheio.append([o["pos"] - s["meio"], float(o["corpo"])])
	for b in p["baus"]:
		if b["sala"] == s["id"]:
			cheio.append([b["pos"] - s["meio"], 1.0])
	if p.has("poco") and p["poco"]["sala"] == s["id"]:
		cheio.append([Vector3.ZERO, 2.2])
	var melhor := Vector3.ZERO
	var nota := -INF
	var de := _angulo(boca)
	for i in 24:
		var a := de + TAU * i / 24.0
		for k in 4:
			var onde := _rumo(a) * (float(s["raio"]) - meio - 0.9 - k * 0.8)
			var folga := INF
			for c in cheio:
				folga = minf(folga, onde.distance_to(c[0]) - float(c[1]) - meio)
			# com folga de sobra, ganha quem está mais perto da ponte
			var n := minf(folga, 0.3) * 10.0 - onde.distance_to(boca) * 0.2
			if n > nota:
				nota = n
				melhor = onde
	p["desenho"] = {"sala": s["id"], "pos": s["meio"] + melhor}


# ---------------------------------------------------------------- inimigos

static func _povoar(rng: RandomNumberGenerator, p: Dictionary, gente: int) -> void:
	p["inimigos"] = []
	for s in p["salas"]:
		if s["tipo"] in ["entrada", "descanso", "chefe"]:
			continue
		# mais longe da entrada, mais cheia; sala de baú de elite tem quase o dobro
		var conta: float = 2.4 + 0.35 * s["passos"] + 0.45 * (p["andar"] - 1) + 0.9 * (gente - 1)
		conta *= 1.6 if s["tipo"] == "elite" else (0.7 if s["tipo"] == "tesouro" else 1.0)
		var quantos := {}
		var a := rng.randf() * TAU
		while conta > 0.6 and p["inimigos"].size() < 80:
			var kind := _qual(rng, BANDOS[p["andar"] - 1], quantos)
			quantos[kind] = int(quantos.get(kind, 0)) + 1
			for junto in int(JUNTOS.get(kind, 1)):
				conta -= PESO[kind]
				var onde := Vector3.ZERO
				for vez in 12:
					a += 2.4  # ângulo de ouro: espalha sem amontoar
					onde = s["meio"] + _rumo(a) * s["raio"] * sqrt(rng.randf_range(0.03, 0.5))
					if _livre(p, s, onde):
						break
				p["inimigos"].append({"kind": kind, "sala": s["id"], "pos": onde})


## Ninguém nasce na boca de uma ponte nem dentro de uma peça.
static func _livre(p: Dictionary, s: Dictionary, onde: Vector3) -> bool:
	for b: float in s["bocas"]:
		if onde.distance_to(s["meio"] + _rumo(b) * s["raio"]) < 5.0:
			return false
	for l in [p["pecas"], p["baus"], p["inimigos"]]:
		for o in l:
			if o["sala"] == s["id"] and onde.distance_to(o["pos"]) < float(o.get("corpo", 0.8)) + 1.2:
				return false
	return true


static func _qual(rng: RandomNumberGenerator, bando: Dictionary, quantos: Dictionary) -> String:
	var total := 0.0
	var pode: Array = bando.keys().filter(func(k): return int(quantos.get(k, 0)) < int(LIMITE.get(k, 99)))
	for k in pode:
		total += bando[k]
	var r := rng.randf() * total
	for k in pode:
		r -= bando[k]
		if r <= 0.0:
			return k
	return pode[0]


# ---------------------------------------------------------------- consultas durante o jogo

## Em que plataforma (id) ou ponte (-1 - índice) está o ponto. Fora de tudo, a mais perto.
static func zona(p: Dictionary, pos: Vector3) -> int:
	var melhor := 0
	var perto := INF
	pos.y = 0.0
	for s in p["salas"]:
		var d: float = s["meio"].distance_to(pos) - s["raio"]
		if d <= 0.0:
			return s["id"]
		if d < perto:
			perto = d
			melhor = s["id"]
	for i in p["pontes"].size():
		var d := _ate_a_ponte(p["pontes"][i], pos) - PONTE_LARGURA / 2.0
		if d < perto:
			perto = d
			melhor = -1 - i
	return melhor


## Há chão neste ponto? Na ponte só a faixa do meio conta.
static func tem_chao(p: Dictionary, pos: Vector3, meia_ponte := PONTE_MEIA) -> bool:
	pos.y = 0.0
	for s in p["salas"]:
		if s["meio"].distance_squared_to(pos) <= s["raio"] * s["raio"]:
			return true
	return p["pontes"].any(func(t): return _ate_a_ponte(t, pos) <= meia_ponte)


## O ponto com chão mais perto, um pouco para dentro da beira: para onde volta quem cai no abismo.
static func chao_perto(p: Dictionary, pos: Vector3) -> Vector3:
	pos.y = 0.0
	var z := zona(p, pos)
	if z < 0:
		return Geometry3D.get_closest_point_to_segment(pos, p["pontes"][-1 - z]["de"], p["pontes"][-1 - z]["ate"])
	var s: Dictionary = p["salas"][z]
	return s["meio"] + (pos - s["meio"]).limit_length(s["raio"] - 2.5)


## Dá para ir reto de um ponto ao outro sem um ombro passar pelo abismo?
static func caminho_reto(p: Dictionary, de: Vector3, para: Vector3) -> bool:
	de.y = 0.0
	para.y = 0.0
	if zona(p, de) == zona(p, para):
		return true  # a plataforma é um círculo e a ponte é reta: dentro da mesma não há canto
	var n := ceili(de.distance_to(para) / 0.8)
	var ombro := (para - de).cross(Vector3.UP).normalized() * 0.6
	for i in range(1, n + 1):
		var q := de.lerp(para, float(i) / n)
		if not tem_chao(p, q + ombro) or not tem_chao(p, q - ombro):
			return false
	return true


## Por onde ir de um ponto a outro: o próprio destino, se der para ir reto, ou o próximo lugar a pisar.
static func proximo(p: Dictionary, de: Vector3, para: Vector3) -> Vector3:
	if caminho_reto(p, de, para):
		return para
	var za := zona(p, de)
	var zb := zona(p, para)
	var pontos: Array = []
	# quem está numa ponte sai primeiro pelo lado mais perto do destino
	var alvo := zb if zb >= 0 else int(p["pontes"][-1 - zb]["a"])
	var sala := za
	if za < 0:
		var t: Dictionary = p["pontes"][-1 - za]
		sala = t["a"] if p["passos"][t["a"]][alvo] <= p["passos"][t["b"]][alvo] else t["b"]
		pontos.append(_boca(t, sala, 1.4))
	if zb < 0:
		var t: Dictionary = p["pontes"][-1 - zb]
		alvo = t["a"] if p["passos"][sala][t["a"]] <= p["passos"][sala][t["b"]] else t["b"]
	while sala != alvo:
		var t: Dictionary = p["pontes"][p["via"][sala][alvo]]
		pontos.append(_boca(t, sala, 1.4))
		sala = t["b"] if t["a"] == sala else t["a"]
		pontos.append(_boca(t, sala, 1.4))
	if zb < 0:
		pontos.append(_boca(p["pontes"][-1 - zb], alvo, 1.4))
	# pula as bocas que já dá para passar reto
	var melhor: Vector3 = pontos[0]
	for q in pontos.slice(1):
		if not caminho_reto(p, de, q):
			break
		melhor = q
	return melhor


## A boca da ponte do lado desta plataforma, `dentro` metros para dentro dela.
static func _boca(t: Dictionary, sala: int, dentro: float) -> Vector3:
	return t["de"] - t["d"] * dentro if t["a"] == sala else t["ate"] + t["d"] * dentro
