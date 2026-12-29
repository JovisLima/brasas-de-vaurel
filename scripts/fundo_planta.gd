## Planta sorteada de um andar das Fendas Profundas: plataformas, pontes, salas, inimigos, baús e enfeites.
## Só faz conta, não cria nó nenhum. A mesma semente dá sempre a mesma planta em qualquer computador: no coop o anfitrião
## manda a semente e o andar, e cada um monta o seu. Quem ergue as peças é o fundo_andar.gd.
##
## O andar é uma grade de lajes de LAJE metros. A primeira plataforma é a entrada; cada nova nasce a uma ponte de distância
## de outra que já existe, então sempre há caminho entre todas. A do chefe é a mais longe da entrada.
extends RefCounted

const LAJE := 6.0
## Lajes que uma ponte atravessa.
const VAO := 2
const ANDARES := 5
## Plataformas de cada andar, sem contar a do chefe: a menor e a maior quantidade.
const SALAS := [[5, 6], [6, 7], [6, 8], [7, 8], [7, 9]]
## Formatos das plataformas ("#" = laje). Giram e espelham no sorteio.
const FORMATOS := {
	"quadra": ["##", "##"],
	"comprida": ["###", "###"],
	"larga": ["###", "###", "###"],
	"canto": ["##.", "###", "###"],
	"ele": ["#..", "#..", "###"],
	"cruz": [".#.", "###", ".#."],
	"te": ["###", ".#.", ".#."],
	"anel": ["###", "#.#", "###"],
	"degrau": ["##.", ".##"],
}
const FORMATO_ENTRADA := ["##", "##"]
const FORMATO_CHEFE := [".##.", "####", "####", ".##."]
## Quem aparece em cada andar e o peso no sorteio. O bicho novo do andar é o mais comum nele.
const BANDOS := [
	{"sineiro_afundado": 5, "arrasta_corrente": 2},
	{"sineiro_afundado": 3, "arrasta_corrente": 2, "isca_palida": 4},
	{"sineiro_afundado": 3, "arrasta_corrente": 2, "isca_palida": 2, "porteiro_bronze": 3},
	{"sineiro_afundado": 2, "arrasta_corrente": 2, "isca_palida": 2, "porteiro_bronze": 1, "cicatriz": 4},
	{"sineiro_afundado": 2, "arrasta_corrente": 2, "isca_palida": 2, "porteiro_bronze": 1, "cicatriz": 2, "coro_fundo": 3},
]
## Quanto cada um pesa na conta da sala: o Porteiro vale quase três Sineiros.
const PESO := {"sineiro_afundado": 1.0, "arrasta_corrente": 1.4, "isca_palida": 1.6, "porteiro_bronze": 2.8, "cicatriz": 1.9, "coro_fundo": 2.4}
## No máximo quantos do mesmo por sala (um Coro só: dois se fortaleceriam um ao outro).
const LIMITE := {"porteiro_bronze": 1, "coro_fundo": 1, "isca_palida": 2, "cicatriz": 2}
const LADOS := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]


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
			_dar_papeis(rng, p)
			_mobiliar(rng, p)
			_povoar(rng, p, gente)
			return p
	push_error("fundo_planta: nenhuma planta coube (semente %d, andar %d)" % [semente, andar])
	return {}


## Meio da laje, em metros.
static func lugar(laje: Vector2i) -> Vector3:
	return Vector3(laje.x * LAJE, 0, laje.y * LAJE)


static func laje_de(pos: Vector3) -> Vector2i:
	return Vector2i(roundi(pos.x / LAJE), roundi(pos.z / LAJE))


# ---------------------------------------------------------------- plataformas e pontes

static func _tentar(rng: RandomNumberGenerator, andar: int) -> Dictionary:
	var p := {"salas": [], "pontes": [], "dono": {}}
	_por_sala(p, _lajes(FORMATO_ENTRADA, rng), Vector2i.ZERO)
	var faixa: Array = SALAS[andar - 1]
	var quantas := rng.randi_range(faixa[0], faixa[1])
	var nomes := FORMATOS.keys()
	var ultimo := ""
	var folego := 200
	while p["salas"].size() < quantas and folego > 0:
		folego -= 1
		var nome: String = nomes[rng.randi() % nomes.size()]
		if nome == ultimo:
			continue  # duas iguais seguidas cansam
		# em geral cresce da ponta (caminho comprido); às vezes de uma do meio (galho)
		var n: int = p["salas"].size()
		var de := n - 1 if rng.randf() < 0.6 else rng.randi() % n
		if _crescer(rng, p, de, _lajes(FORMATOS[nome], rng)):
			ultimo = nome
	if p["salas"].size() < quantas:
		return {}
	# a do chefe pendura na mais longe que tiver lugar
	var passos := _passos(p, 0)
	var ordem := range(1, p["salas"].size())
	ordem.sort_custom(func(a, b): return passos[a] > passos[b] or (passos[a] == passos[b] and a < b))
	for de in ordem:
		if passos[de] < 2:
			break
		for vez in 24:
			if _crescer(rng, p, de, _lajes(FORMATO_CHEFE, rng)):
				p["chefe"] = p["salas"].size() - 1
				_atalhos(rng, p)
				return p
	return {}


## Lajes de um formato, giradas e espelhadas.
static func _lajes(formato: Array, rng: RandomNumberGenerator) -> Array:
	var giro := rng.randi() % 4
	var espelho := rng.randi() % 2 == 1
	var l: Array = []
	for y in formato.size():
		for x in String(formato[y]).length():
			if formato[y][x] == "#":
				var v := Vector2i(-x if espelho else x, y)
				for g in giro:
					v = Vector2i(-v.y, v.x)
				l.append(v)
	return l


static func _por_sala(p: Dictionary, lajes: Array, desloca: Vector2i) -> int:
	var id: int = p["salas"].size()
	var minhas: Array = []
	for v in lajes:
		minhas.append(v + desloca)
		p["dono"][v + desloca] = id
	p["salas"].append({"id": id, "lajes": minhas, "tipo": "combate"})
	return id


## Põe uma plataforma nova a uma ponte de distância da `de`. Falso se não couber.
static func _crescer(rng: RandomNumberGenerator, p: Dictionary, de: int, lajes: Array) -> bool:
	var d: Vector2i = LADOS[rng.randi() % 4]
	var saidas := _beiras(p["salas"][de]["lajes"], d)
	var chegadas := _beiras(lajes, -d)
	var a: Vector2i = saidas[rng.randi() % saidas.size()]
	var b: Vector2i = chegadas[rng.randi() % chegadas.size()]
	var desloca := a + d * (VAO + 1) - b
	# folga de uma laje em volta: o abismo tem de aparecer entre as plataformas
	for v in lajes:
		for x in range(-1, 2):
			for y in range(-1, 2):
				if p["dono"].has(v + desloca + Vector2i(x, y)):
					return false
	var ponte := _vao(a, d)
	if not _livre(p, ponte):
		return false
	for v in ponte:
		for lado in [Vector2i(d.y, d.x), -Vector2i(d.y, d.x)]:
			if lajes.has(v + lado - desloca):
				return false
	var id := _por_sala(p, lajes, desloca)
	_por_ponte(p, de, id, ponte, d)
	return true


## Lajes da borda de quem sai na direção d.
static func _beiras(lajes: Array, d: Vector2i) -> Array:
	return lajes.filter(func(v): return not lajes.has(v + d))


static func _vao(de: Vector2i, d: Vector2i) -> Array:
	var ponte: Array = []
	for i in VAO:
		ponte.append(de + d * (i + 1))
	return ponte


## A ponte cabe ali? Dos dois lados dela só pode haver abismo.
static func _livre(p: Dictionary, ponte: Array) -> bool:
	var d: Vector2i = ponte[1] - ponte[0]
	var lado := Vector2i(d.y, d.x)
	for v in ponte:
		if p["dono"].has(v) or p["dono"].has(v + lado) or p["dono"].has(v - lado):
			return false
	return true


static func _por_ponte(p: Dictionary, a: int, b: int, lajes: Array, d: Vector2i) -> void:
	p["pontes"].append({"a": a, "b": b, "lajes": lajes, "d": d})
	for v in lajes:
		p["dono"][v] = -p["pontes"].size()


## Uma ou duas pontes a mais entre vizinhas, para o andar ter voltas e não ser só um corredor. O chefe fica com uma entrada só.
static func _atalhos(rng: RandomNumberGenerator, p: Dictionary) -> void:
	var opcoes: Array = []
	for s in p["salas"]:
		if s["id"] == p["chefe"]:
			continue
		for d in [LADOS[0], LADOS[1]]:
			for v in _beiras(s["lajes"], d):
				var ponte := _vao(v, d)
				var outra: int = p["dono"].get(v + d * (VAO + 1), -99)
				if outra >= 0 and outra != s["id"] and outra != p["chefe"] and not _ligadas(p, s["id"], outra) and _livre(p, ponte):
					opcoes.append([s["id"], outra, ponte, d])
	for vez in rng.randi_range(1, 2):
		if opcoes.is_empty():
			return
		var o: Array = opcoes.pop_at(rng.randi() % opcoes.size())
		if not _ligadas(p, o[0], o[1]) and _livre(p, o[2]):
			_por_ponte(p, o[0], o[1], o[2], o[3])


static func _ligadas(p: Dictionary, a: int, b: int) -> bool:
	return p["pontes"].any(func(t): return (t["a"] == a and t["b"] == b) or (t["a"] == b and t["b"] == a))


## Quantas pontes de `de` até cada plataforma.
static func _passos(p: Dictionary, de: int) -> Array:
	var passos: Array = []
	passos.resize(p["salas"].size())
	passos.fill(-1)
	passos[de] = 0
	var fila: Array = [de]
	while not fila.is_empty():
		var s: int = fila.pop_front()
		for t in p["pontes"]:
			if t["a"] == s or t["b"] == s:
				var o: int = t["b"] if t["a"] == s else t["a"]
				if passos[o] < 0:
					passos[o] = passos[s] + 1
					fila.append(o)
	return passos


# ---------------------------------------------------------------- o que cada plataforma é

## entrada, combate, elite (guarda um baú), tesouro (fim de caminho com baú), descanso (o poço que cura) e chefe.
static func _dar_papeis(rng: RandomNumberGenerator, p: Dictionary) -> void:
	var salas: Array = p["salas"]
	var passos := _passos(p, 0)
	for s in salas:
		s["passos"] = passos[s["id"]]
	salas[0]["tipo"] = "entrada"
	salas[p["chefe"]]["tipo"] = "chefe"
	var ligacoes := func(id): return p["pontes"].filter(func(t): return t["a"] == id or t["b"] == id).size()
	var livres := salas.filter(func(s): return s["tipo"] == "combate")
	# fim de caminho vira tesouro; sem nenhum, a mais longe do caminho guarda o baú
	var pontas := livres.filter(func(s): return ligacoes.call(s["id"]) == 1)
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

## Peças grandes ficam num canto da laje e só uma por laje: sobra passagem dos dois lados. Lajes que recebem ponte ficam limpas.
static func _mobiliar(rng: RandomNumberGenerator, p: Dictionary) -> void:
	p["pecas"] = []
	p["baus"] = []
	var portas := {}
	for t in p["pontes"]:
		portas[t["lajes"][0] - t["d"]] = true
		portas[t["lajes"][-1] + t["d"]] = true
	for s in p["salas"]:
		var vagas: Array = s["lajes"].filter(func(v): return not portas.has(v))
		_embaralhar(rng, vagas)
		s["meio"] = _meio(s["lajes"])
		match s["tipo"]:
			"entrada":
				_peca(p, "fun_lanterna", s, _canto(rng, s["lajes"][0]), rng, 2.8)
				continue
			"chefe":
				continue  # arena limpa
			"tesouro", "elite":
				var v: Vector2i = vagas.pop_back() if not vagas.is_empty() else s["lajes"][0]
				p["baus"].append({"sala": s["id"], "pos": lugar(v), "giro": rng.randi() % 4 * PI / 2.0})
			"descanso":
				var v: Vector2i = vagas.pop_back() if not vagas.is_empty() else s["lajes"][0]
				p["poco"] = {"sala": s["id"], "pos": lugar(v)}
		var opcoes := [["fun_estatua", 3.4], ["fun_sino_caido", 2.6], ["fun_cristal", 2.4], ["fun_cristal", 1.7], ["fun_ancora", 5.0]]
		_embaralhar(rng, opcoes)
		for i in mini(vagas.size(), rng.randi_range(1, 2)):
			_peca(p, opcoes[i][0], s, _canto(rng, vagas[i]), rng, opcoes[i][1])
		_peca(p, "fun_lanterna", s, _canto(rng, s["lajes"][rng.randi() % s["lajes"].size()]), rng, 2.8)


static func _peca(p: Dictionary, nome: String, s: Dictionary, pos: Vector3, rng: RandomNumberGenerator, alt: float) -> void:
	for o in p["pecas"]:
		if Vector3(o["pos"]).distance_to(pos) < 2.6:
			return
	p["pecas"].append({"nome": nome, "sala": s["id"], "pos": pos, "giro": rng.randf() * TAU, "alt": alt})


static func _canto(rng: RandomNumberGenerator, v: Vector2i) -> Vector3:
	return lugar(v) + Vector3(1.7 if rng.randi() % 2 == 0 else -1.7, 0, 1.7 if rng.randi() % 2 == 0 else -1.7)


## A laje mais perto do meio da plataforma (o anel não tem laje no meio).
static func _meio(lajes: Array) -> Vector3:
	var soma := Vector3.ZERO
	for v in lajes:
		soma += lugar(v)
	soma /= lajes.size()
	var melhor: Vector3 = lugar(lajes[0])
	for v in lajes:
		if lugar(v).distance_to(soma) < melhor.distance_to(soma):
			melhor = lugar(v)
	return soma if melhor.distance_to(soma) < LAJE * 0.75 else melhor


## Embaralha pelo sorteio da planta (Array.shuffle usa o sorteio global, que é diferente em cada computador).
static func _embaralhar(rng: RandomNumberGenerator, l: Array) -> void:
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t = l[i]
		l[i] = l[j]
		l[j] = t


# ---------------------------------------------------------------- inimigos

static func _povoar(rng: RandomNumberGenerator, p: Dictionary, gente: int) -> void:
	p["inimigos"] = []
	for s in p["salas"]:
		if s["tipo"] in ["entrada", "descanso", "chefe"]:
			continue
		# mais longe da entrada, mais cheia; sala de baú de elite tem quase o dobro
		var conta: float = 2.4 + 0.35 * s["passos"] + 0.45 * (p["andar"] - 1) + 0.9 * (gente - 1)
		conta *= 1.6 if s["tipo"] == "elite" else (0.7 if s["tipo"] == "tesouro" else 1.0)
		var vagas: Array = s["lajes"].duplicate()
		_embaralhar(rng, vagas)
		var quantos := {}
		var i := 0
		while conta > 0.6 and i < vagas.size() * 2:
			var kind := _qual(rng, BANDOS[p["andar"] - 1], quantos)
			quantos[kind] = int(quantos.get(kind, 0)) + 1
			var pos := lugar(vagas[i % vagas.size()]) + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * (0.8 if i < vagas.size() else 2.0)
			p["inimigos"].append({"kind": kind, "sala": s["id"], "pos": pos})
			conta -= PESO[kind]
			i += 1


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

## Há chão neste ponto? Na ponte só a faixa do meio conta.
static func tem_chao(p: Dictionary, pos: Vector3, meia_ponte := 1.7) -> bool:
	var v := laje_de(pos)
	var dono: int = p["dono"].get(v, -99)
	if dono >= 0 or dono == -99:
		return dono >= 0
	var d: Vector2i = p["pontes"][-dono - 1]["d"]
	var f := pos - lugar(v)
	return absf(f.z if d.x != 0 else f.x) <= meia_ponte


## Dá para ir reto de um ponto ao outro sem um ombro passar pelo abismo?
static func caminho_reto(p: Dictionary, de: Vector3, para: Vector3) -> bool:
	if laje_de(de) == laje_de(para):
		return true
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
	var campo := _campo(p, laje_perto(p, para))
	var v := laje_perto(p, de)
	var melhor := lugar(v)
	# desce o campo de distâncias e corta caminho até a laje mais longe que ainda se alcança em linha reta
	while int(campo[v]) > 0:
		for d in LADOS:
			if int(campo.get(v + d, 9999)) < int(campo[v]):
				v += d
				break
		if not caminho_reto(p, de, lugar(v)):
			break
		melhor = lugar(v)
	return melhor


## Quantas lajes faltam de cada uma até o alvo. Guardado na planta: os inimigos perguntam o tempo todo.
static func _campo(p: Dictionary, alvo: Vector2i) -> Dictionary:
	var prontos: Dictionary = p.get_or_add("campos", {})
	if prontos.has(alvo):
		return prontos[alvo]
	var campo := {alvo: 0}
	var fila: Array = [alvo]
	var i := 0
	while i < fila.size():
		var v: Vector2i = fila[i]
		i += 1
		for d in LADOS:
			if p["dono"].has(v + d) and not campo.has(v + d):
				campo[v + d] = int(campo[v]) + 1
				fila.append(v + d)
	prontos[alvo] = campo
	return campo


## A laje do ponto ou, no abismo, a mais perto dele.
static func laje_perto(p: Dictionary, pos: Vector3) -> Vector2i:
	var v := laje_de(pos)
	if p["dono"].has(v):
		return v
	var perto := INF
	for w in p["dono"]:
		var dist := lugar(w).distance_squared_to(pos)
		if dist < perto:
			perto = dist
			v = w
	return v
