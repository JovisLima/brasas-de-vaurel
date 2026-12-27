## Ataques dos colossos elementais (boss.variante): três por elemento, no lugar do arremesso e da pancada em área que o
## colosso de sempre tem. Na fúria (metade da vida) entra o terceiro, o maior deles, e todos vêm mais vezes.
##
## Regras, como nos chefes de Path of Exile 2: tudo o que fere aparece antes no chão, do tamanho exato; rolar atravessa
## qualquer golpe; e cada elemento pede uma resposta diferente:
##   fogo    fendas (fique entre elas) · meteoros (não pare) · erupções nos seus pés, uma atrás da outra
##   gelo    fileiras que se encontram em você · chuva de lanças · coroa de cristais (cole nele ou corra)
##   água    maré em roda (ache o vão) · gêiseres nos calcanhares · redemoinho que puxa e estoura
##   raio    raios atrás de você · rachas em dois tempos (pise onde já caiu) · espiral de orbes
##   terra   leque de rochas · três pancadas em anel (entre onde já bateu) · rochedos atirados
##   sombra  tinta que persegue e agarra · orbes famintos · eclipse (corra para a luz)
##
## Vive como filho do colosso, só no anfitrião (ou solo): escolhe, marca e fere. O desenho vai para todas as máquinas
## por impactos.efeito("elemento", pos, [nome, medidas...]) (vfx_elementos.gd), com as mesmas medidas da conta.
extends Node

const Util = preload("res://scripts/util.gd")
const Vfx = preload("res://scripts/vfx_elementos.gd")
const Estados = preload("res://scripts/estados_elementais.gd")

## Com que golpe do kit (golpes_colossos.gd) o corpo de cada um faz o gesto do ataque: parado, de corpo inteiro e virado
## para o alvo. Quem ainda não tem kit usa os clipes de antes (SEM_KIT).
const CORPO := {
	"eco": {"bater": "soco", "cravar": "soco", "pisar": "fissura", "varrer": "rasteira", "lancar": "pedregulho", "soltar": "palmas", "chamar": "rugido"},
	"sentinela": {"bater": "dois_punhos", "cravar": "dois_punhos", "pisar": "marcha", "varrer": "gancho", "lancar": "blocos", "soltar": "badalada", "chamar": "badalada"},
	"carapacu": {"bater": "martelo", "cravar": "geada", "pisar": "martelo", "varrer": "varredura", "lancar": "blocos", "soltar": "torre", "chamar": "torre"},
	"tecelao": {"bater": "costura", "cravar": "costura", "pisar": "costura", "varrer": "varrer", "lancar": "fusos", "soltar": "teia", "chamar": "invocar"},
	"arauto": {"bater": "malho", "cravar": "malho", "pisar": "pisao", "varrer": "volteio", "lancar": "sinos", "soltar": "pregao", "chamar": "toll"},
	"mae_lodo": {"bater": "tapa", "cravar": "tapa", "pisar": "tapa", "varrer": "abraco", "lancar": "cuspe", "soltar": "dividir", "chamar": "onda"},
	"silencio": {"bater": "garras", "cravar": "maos", "pisar": "maos", "varrer": "manto", "lancar": "lagrimas", "soltar": "onda_muda", "chamar": "invocar"},
}
const SEM_KIT := {"bater": "atacar", "cravar": "atacar", "pisar": "pisar", "varrer": "varrer", "lancar": "lancar", "soltar": "lancar", "chamar": "atacar"}
## Quanto um golpe do kit pode ser esticado ou apressado para cair na hora do ataque, e quanto ele vira no preparo (rad/s).
const RITMO := [0.72, 1.45]
const VIRA := 1.5

const KIT := {
	"fogo": ["fendas", "meteoros", "erupcoes"],
	"gelo": ["convergir", "lancas", "coroa"],
	"agua": ["mare", "geisers", "redemoinho"],
	"raio": ["raios", "rachas", "orbes"],
	"terra": ["leque", "pancadas", "rochedos"],
	"sombra": ["rastro", "almas", "eclipse"],
}
## Segundos entre um ataque e o próximo (calmo, na fúria).
const RECARGA := [8.5, 6.2]
## De quão longe ele começa a usar.
const ALCANCE := 24.0
## Dano de cada pedaço, como fração do dano do colosso. O arremesso que saiu dava 0,6 a cada 8 s e a pancada em área 1,5
## a cada 15 s. Aqui, quem toma um pedaço perde parecido; quem fica parado o ataque inteiro perde de 1 a 2 vezes o dano
## dele (os golpes em série são mais fracos cada um, e o chão que fere não soma com outro igual). A soma foi medida com
## tests/colosso_golpes.gd: quem luta grudado, sem nunca desviar, perde por segundo quase o mesmo que com o de sempre.
const DANO := {
	"fendas": 0.7, "queima": 0.08, "meteoro": 0.4, "erupcao": 0.42,
	"fileira": 0.5, "macico": 0.9, "lanca": 0.36, "coroa": 1.1,
	"mare": 0.7, "geiser": 0.4, "miolo": 0.1, "estouro": 0.8,
	"raio": 0.3, "choque": 0.04, "racha": 0.45, "orbe": 0.32,
	"leque": 0.8, "pancada": 0.7, "rochedo": 0.7,
	"rastro": 0.22, "garras": 0.65, "alma": 0.28, "eclipse": 1.1,
}

## Dois golpes seguidos no mesmo jogador, com menos de RESPIRO s entre eles, valem pelo maior: uma saraivada não mata
## quem errou um passo.
const RESPIRO := 0.5

var boss
var main
var el := ""
## Último ataque usado (para não repetir) e quantos já saíram (testes).
var ultimo := ""
var usados := 0
var desenho: Array = []  # o último desenho mandado: [nome, medidas...] (testes)

var _t := 0.0
var _cd := 4.0
var _na_furia := false
var _saco: Array = []  # os ataques que ainda faltam nesta rodada (o do fim sai primeiro)
var _id := 1
var _agenda: Array = []   # [quando, Callable]
var _frentes: Array = []  # erupções que correm por uma faixa
var _ondas: Array = []
var _zonas: Array = []    # chão que fere aos poucos
var _pisou := {}          # jogador -> quando o chão feriu por último
var _levou := {}          # jogador -> [quando, fator] do último golpe
var _soltos: Array = []   # orbes no ar
var _giro := {}           # a virada para o alvo: de, quanto, t0, dura
var _braco := 1.0         # lado do último golpe do kit


func montar(b, elemento: String) -> void:
	boss = b
	main = b.main
	el = elemento
	_cd = randf_range(3.0, 5.0)
	# o arremesso e a pancada grande do kit dão lugar aos ataques daqui
	boss.luta.troca_elemental = true


## Um passo do colosso (chamado por boss._physics_process, só no anfitrião e com ele vivo).
func passo(delta: float) -> void:
	_t += delta
	_andar_agenda()
	_virar_corpo()
	_andar_frentes()
	_andar_ondas()
	_andar_zonas()
	_andar_orbes(delta)
	_cd -= delta
	if boss.fase >= 2 and not _na_furia:
		# abre a fúria com o maior de todos; depois vem o que não acabou de sair
		_na_furia = true
		_cd = 2.2
		var kit: Array = KIT[el]
		var outro := 1 if ultimo == kit[0] else 0
		_saco = [kit[1 - outro], kit[outro], kit[2]]
	if _cd > 0.0 or not _livre():
		return
	var alvo = boss._jogador_perto(ALCANCE)
	if alvo == null:
		return
	usar(_escolher(), alvo)


func _livre() -> bool:
	if boss.has_method("livre"):
		return boss.livre()
	return boss.windup_left <= 0.0 and boss.stun_left <= 0.0 and not boss._ocupado()


## Sorteia por rodada: todos os ataques que ele já tem saem uma vez antes de algum voltar, e nunca o mesmo duas seguidas.
func _escolher() -> String:
	if _saco.is_empty():
		_saco = KIT[el].slice(0, 2 if boss.fase == 1 else 3)
		_saco.shuffle()
		if _saco.back() == ultimo:
			_saco.push_front(_saco.pop_back())
	return _saco.pop_back()


## Dispara um ataque pelo nome, mirando em `alvo` (os testes e o palco também chamam por aqui).
func usar(nome: String, alvo: Node3D) -> void:
	ultimo = nome
	usados += 1
	var furia: bool = boss.fase >= 2
	var dura: float = call("_" + nome, alvo, furia)
	_cd = RECARGA[1 if furia else 0] * randf_range(0.9, 1.15) + dura
	# enquanto o ataque corre ele não bate de perto: quem luta tem uma coisa de cada vez para ler
	boss.attack_cd = maxf(boss.attack_cd, dura)


# ---------------------------------------------------------------- fogo

func _fendas(alvo: Node3D, furia: bool) -> float:
	var tempo := 1.05
	var corre := 0.55
	var queima := 2.6
	var qtd := 7 if furia else 5
	var pos := _centro()
	var rumos := _roda(qtd, _rumo(pos, alvo.global_position))
	_plantar("bater", tempo, alvo)
	_ver(pos, ["fendas", rumos, 15.0, 1.15, tempo, corre, queima])
	for g in rumos:
		var d := Vfx._dir(g)
		var de := pos + d * 2.4
		_frente(de, de + d * 15.0, 1.15, 0.0, tempo, corre, DANO["fendas"], "fendas")
		_depois(tempo + corre, _zona.bind({"forma": 1, "de": de, "ate": de + d * 15.0, "meia": 0.95}, queima, 0.5, DANO["queima"]))
	_na_hora(tempo, pos, 3.4, DANO["fendas"], "fendas")
	return 1.0


func _meteoros(alvo: Node3D, furia: bool) -> float:
	_gesto("lancar", 0.7, alvo)
	var qtd := 11 if furia else 7
	var pontos: Array = []
	for i in qtd:
		_ainda_vem(0.35 + 0.28 * i, func() -> void:
			var p := _um_jogador(alvo, i)
			if p == null:
				return
			var pos := _perto_de(p, 0.55, 0.0) if i % 2 == 0 else _perto_de(p, 0.3, randf_range(3.5, 9.0))
			# não cai duas vezes no mesmo lugar
			for k in 4:
				if pontos.all(func(q): return Util.flat_dist(q, pos) > 3.0):
					break
				pos = _perto_de(p, 0.3, randf_range(3.0, 9.0))
			pontos.append(pos)
			if pontos.size() > 4:
				pontos.pop_front()
			_ver(pos, ["meteoro", 2.5, 1.15, 1.9])
			_na_hora(1.15, pos, 2.5, DANO["meteoro"])
			_depois(1.3, _zona.bind({"forma": 0, "pos": pos, "raio": 2.1}, 1.7, 0.5, DANO["queima"])))
	return 0.28 * qtd


func _erupcoes(alvo: Node3D, furia: bool) -> float:
	_gesto("pisar", 0.8, alvo)
	var qtd := 5 if furia else 4
	for i in qtd:
		_ainda_vem(0.5 + 0.7 * i, func() -> void:
			for p in _jogadores(2):
				var pos := _perto_de(p, 0.3, 0.0)
				_ver(pos, ["erupcao", 3.0, 0.9, 1.4])
				_na_hora(0.9, pos, 3.0, DANO["erupcao"])
				_depois(1.2, _zona.bind({"forma": 0, "pos": pos, "raio": 2.4}, 1.3, 0.5, DANO["queima"])))
	return 0.7 * qtd


# ---------------------------------------------------------------- gelo

func _convergir(alvo: Node3D, furia: bool) -> float:
	_plantar("cravar", 0.95, alvo)
	for vez in 2 if furia else 1:
		_ainda_vem(1.5 * vez, func() -> void:
			var p := _um_jogador(alvo, vez)
			if p == null:
				return
			var pos := _centro()
			var ate := _perto_de(p, 0.5, 0.0)
			var d := ate - pos
			d.y = 0.0
			ate = pos + d.normalized() * clampf(d.length(), 7.0, 18.0)
			var curva := clampf(d.length() * 0.34, 2.6, 6.0)
			_ver(pos, ["convergir", ate, 3.4, 0.95, 0.5, curva, 0.9])
			for l in [-1.0, 1.0]:
				_frente(pos, ate, 0.9, curva * l, 0.95, 0.5, DANO["fileira"], "fileira")
			_na_hora(1.45, ate, 3.4, DANO["macico"]))
	return 1.5


func _lancas(alvo: Node3D, furia: bool) -> float:
	_gesto("lancar", 0.7, alvo)
	var qtd := 18 if furia else 12
	var meio := _perto_de(alvo, 0.3, 0.0)
	var g := randf() * TAU
	for i in qtd:
		var r := 1.6 + 7.6 * sqrt((i + 0.2) / qtd)
		var longe := meio + Vfx._dir(g + i * 2.39996) * r
		var quando := 0.3 + 0.13 * i
		_ainda_vem(quando, func() -> void:
			# uma em cada quatro procura quem está jogando: ficar parado no meio não salva
			var p := _um_jogador(alvo, i >> 2) if i % 4 == 0 else null
			var pos := _perto_de(p, 0.3, 0.0) if p != null else longe
			_ver(pos, ["lanca", 1.6, 0.85, 0.7 + 0.13 * (qtd - i)])
			_na_hora(0.85, pos, 1.6, DANO["lanca"]))
	return 0.13 * qtd + 0.8


func _coroa(alvo: Node3D, _furia: bool) -> float:
	var tempo := 1.45
	var pos := _centro()
	var ri := float(boss.hit_radius) + 1.7
	_plantar("soltar", tempo, alvo)
	_ver(pos, ["coroa", ri, 12.5, tempo])
	_na_hora(tempo, pos, 12.5, DANO["coroa"], "", ri)
	return 1.5


# ---------------------------------------------------------------- água

func _mare(alvo: Node3D, furia: bool) -> float:
	var tempo := 1.0
	_plantar("varrer", tempo, alvo)
	var pos := _centro()
	var g: float = _rumo(pos, alvo.global_position) + randf_range(0.5, 1.0) * (1.0 if randf() < 0.5 else -1.0)
	for vez in 2 if furia else 1:
		var vaos := [g + vez * 1.1, g + vez * 1.1 + PI * randf_range(0.85, 1.15)]
		_ainda_vem(1.35 * vez, func() -> void:
			_ver(pos, ["mare", 19.0, 8.5, tempo, vaos, 0.3, 3.3])
			_ondas.append({"pos": pos, "t0": _t + tempo, "r0": 2.6, "vel": 8.5, "ate": 19.0, "vaos": vaos, "meia": 0.3, "pegos": []}))
	return 2.6 if furia else 1.5


func _geisers(alvo: Node3D, furia: bool) -> float:
	_gesto("pisar", 0.5, alvo)
	var qtd := 9 if furia else 6
	for i in qtd:
		_ainda_vem(0.3 + 0.42 * i, func() -> void:
			var p := _um_jogador(alvo, i)
			if p != null:
				var pos := _perto_de(p, 0.35, 0.0)
				_ver(pos, ["geiser", 1.9, 0.8])
				_na_hora(0.8, pos, 1.9, DANO["geiser"]))
	return 0.42 * qtd


func _redemoinho(alvo: Node3D, _furia: bool) -> float:
	var tempo := 0.9
	var dura := 2.7
	_gesto("varrer", 0.8, alvo)
	for p in _jogadores(2):
		var pos := _perto_de(p, 0.25, 0.0)
		_ver(pos, ["redemoinho", 7.0, 2.2, tempo, dura, 3.4])
		_depois(tempo, _zona.bind({"forma": 0, "pos": pos, "raio": 2.2}, dura, 0.5, DANO["miolo"]))
		_na_hora(tempo + dura, pos, 3.4, DANO["estouro"])
	return tempo + dura


# ---------------------------------------------------------------- raio

func _raios(alvo: Node3D, furia: bool) -> float:
	_gesto("lancar", 0.6, alvo)
	var qtd := 9 if furia else 6
	for i in qtd:
		_ainda_vem(0.3 + 0.38 * i, func() -> void:
			var p := _um_jogador(alvo, i)
			if p != null:
				var pos := _perto_de(p, 0.3, 0.0)
				_ver(pos, ["raio", 1.8, 0.75, 1.3])
				_na_hora(0.75, pos, 1.8, DANO["raio"])
				_depois(0.9, _zona.bind({"forma": 0, "pos": pos, "raio": 1.6}, 1.2, 0.4, DANO["choque"])))
	return 0.38 * qtd


func _rachas(alvo: Node3D, furia: bool) -> float:
	var tempo := 1.0
	var pos := _centro()
	var g := _rumo(pos, alvo.global_position)
	_golpear("bater", tempo, 0.85, 3 if furia else 2, alvo)
	for vez in 3 if furia else 2:
		_ainda_vem(0.85 * vez, func() -> void:
			var rumos := _roda(6, g + (TAU / 12.0 if vez % 2 == 1 else 0.0))
			_ver(pos, ["rachas", rumos, 16.0, 1.1, tempo])
			for r in rumos:
				var de := pos + Vfx._dir(r) * 2.2
				_frente(de, de + Vfx._dir(r) * 16.0, 1.1, 0.0, tempo, 0.06, DANO["racha"], "racha%d" % vez))
	return 0.85 * (3 if furia else 2)


func _orbes(alvo: Node3D, furia: bool) -> float:
	_gesto("soltar", 0.6, alvo)
	var pos := _centro()
	for vez in 2 if furia else 1:
		_ainda_vem(0.6 + 1.4 * vez, func() -> void:
			var rumos := _roda(8, randf() * TAU)
			var giro := 0.5 if vez == 0 else -0.5
			var r0 := float(boss.hit_radius) + 0.8
			_ver(pos, ["orbes", _id, rumos, r0, 2.9, giro, 5.5, 0.95])
			for r in rumos:
				_soltos.append({"id": _id, "el": "raio", "pos": pos, "rumo": r, "r0": r0, "vel": 2.9, "giro": giro, "t0": _t, "dura": 5.5, "raio": 0.95, "dano": DANO["orbe"]})
				_id += 1)
	return 2.5


# ---------------------------------------------------------------- terra

func _leque(alvo: Node3D, furia: bool) -> float:
	var tempo := 1.0
	var qtd := 5 if furia else 3
	var pos := _centro()
	var g := _rumo(pos, _perto_de(alvo, 0.4, 0.0))
	_plantar("bater", tempo, alvo)
	var rumos: Array = []
	for i in qtd:
		rumos.append(g + (i - (qtd - 1) * 0.5) * 0.42)
	_ver(pos, ["leque", rumos, 15.0, 1.25, tempo, 0.55])
	for r in rumos:
		var de := pos + Vfx._dir(r) * 2.4
		_frente(de, de + Vfx._dir(r) * 15.0, 1.25, 0.0, tempo, 0.55, DANO["leque"], "leque")
	return 0.6


func _pancadas(alvo: Node3D, furia: bool) -> float:
	var tempo := 1.0
	_golpear("pisar", tempo, 0.75, 3, alvo)
	var pos := _centro()
	var aneis := [[0.0, 5.8], [5.8, 10.6], [10.6, 15.4]]
	if furia and randf() < 0.5:
		aneis.reverse()  # de fora para dentro
	for i in 3:
		_ainda_vem(0.75 * i, func() -> void:
			_ver(pos, ["pancada", aneis[i][0], aneis[i][1], tempo])
			_na_hora(tempo, pos, aneis[i][1], DANO["pancada"], "", aneis[i][0]))
	return 1.8


func _rochedos(alvo: Node3D, furia: bool) -> float:
	_gesto("lancar", 1.0, alvo)
	var qtd := 4 if furia else 3
	for i in qtd:
		_ainda_vem(0.6 * i, func() -> void:
			var p := _um_jogador(alvo, i)
			if p == null:
				return
			var pos := _perto_de(p, 0.6, 0.0)
			var lado := Vfx._dir(_rumo(_centro(), pos) + (PI * 0.5 if i % 2 == 0 else -PI * 0.5))
			_ver(pos, ["rochedo", _centro() + lado * (float(boss.hit_radius) + 3.0), 3.2, 1.35, 1.3])
			_na_hora(1.35, pos, 3.2, DANO["rochedo"]))
	return 0.6 * qtd


# ---------------------------------------------------------------- sombra

func _rastro(alvo: Node3D, furia: bool) -> float:
	_gesto("varrer", 0.5, alvo)
	for q in 2 if furia else 1:
		var estado := {"pos": _centro() + Vfx._dir(_rumo(_centro(), alvo.global_position) + q * 0.9) * float(boss.hit_radius)}
		for i in 4:
			_ainda_vem(0.4 + 0.5 * i, func() -> void:
				var p := _um_jogador(alvo, q)
				if p == null:
					return
				var de: Vector3 = estado["pos"]
				var d := p.global_position - de
				d.y = 0.0
				if i == 3:
					# chegou: as garras fecham onde a tinta parou
					_ver(de, ["garras", 2.8, 0.6])
					_na_hora(0.6, de, 2.8, DANO["garras"])
					return
				var ate := de + d.normalized() * minf(d.length(), 5.6)
				estado["pos"] = ate
				if d.length() < 0.8:
					return
				_ver(de, ["rastro", ate, 1.0, 0.5])
				_frente(de, ate, 1.0, 0.0, 0.0, 0.5, DANO["rastro"], "rastro%d%d" % [q, i]))
	return 2.6


func _almas(alvo: Node3D, furia: bool) -> float:
	_gesto("soltar", 0.6, alvo)
	var todos := _jogadores(3)
	var cada := maxi(2, (6 if furia else 4) / maxi(1, todos.size()))
	_ainda_vem(0.6, func() -> void:
		for p in todos:
			if not is_instance_valid(p):
				continue
			var peer := int(p.peer_id) if "peer_id" in p else 1
			var pos := _centro() + Vfx._dir(_rumo(_centro(), p.global_position)) * (float(boss.hit_radius) + 0.5)
			_ver(pos, ["almas", _id, cada, peer, 4.2, 5.0, 0.8])
			for i in cada:
				_soltos.append({"id": _id, "el": "sombra", "onde": pos, "frente": Vfx._dir(TAU * i / cada), "alvo": p, "vel": 4.2, "t0": _t, "dura": 5.0, "raio": 0.8, "dano": DANO["alma"]})
				_id += 1)
	return 3.0


func _eclipse(alvo: Node3D, _furia: bool) -> float:
	var tempo := 2.5
	var raio := 17.0
	var pos := _centro()
	_plantar("chamar", tempo, alvo)
	var g := _rumo(pos, alvo.global_position)
	var luzes: Array = []
	var lado := 1.0 if randf() < 0.5 else -1.0
	for i in clampi(_jogadores(4).size() + 1, 2, 4):
		for tenta in 6:
			var p := pos + Vfx._dir(g + lado * (0.6 + 1.3 * i) + randf_range(-0.2, 0.2)) * randf_range(float(boss.hit_radius) + 4.0, 11.5)
			if _pisavel(p):
				luzes.append(p)
				break
	_ver(pos, ["eclipse", raio, luzes, 2.7, tempo])
	_depois(tempo, func() -> void:
		for p in _vivos():
			if Util.flat_dist(p.global_position, pos) < raio and not luzes.any(func(l): return Util.flat_dist(p.global_position, l) < 2.7 + float(p.hit_radius)):
				_ferir(p, DANO["eclipse"]))
	return 1.5


# ---------------------------------------------------------------- o que fere

func _ferir(p, fator: float) -> void:
	if "esquiva_left" in p and p.esquiva_left > 0.0:
		return  # rolou através dele
	var antes: Array = _levou.get(p, [-9.0, 0.0])
	if _t - float(antes[0]) < RESPIRO:
		if fator <= float(antes[1]):
			return
		_levou[p] = [_t, fator]
		fator -= float(antes[1])
	else:
		_levou[p] = [_t, fator]
	Estados.ferir_jogador(p, el, float(boss.damage) * fator, boss)


## Uma vez só, em `quando` s, quem estiver na roda (ou no anel, com `ri`). `grupo`: quem já apanhou deste grupo escapa.
func _na_hora(quando: float, pos: Vector3, raio: float, fator: float, grupo: String = "", ri: float = 0.0) -> void:
	var pegos := _pegos(grupo)
	_depois(quando, func() -> void:
		for p in _vivos():
			var d := Util.flat_dist(p.global_position, pos)
			if d < raio + float(p.hit_radius) and d > ri - float(p.hit_radius) * 0.5 and not p in pegos:
				if grupo != "":
					pegos.append(p)
				_ferir(p, fator))


## Erupção que corre de `de` até `ate` em `corre` s, começando daqui a `quando`.
func _frente(de: Vector3, ate: Vector3, meia: float, curva: float, quando: float, corre: float, fator: float, grupo: String) -> void:
	_frentes.append({"de": de, "ate": ate, "meia": meia, "curva": curva, "t0": _t + quando, "corre": corre, "fator": fator, "pegos": _pegos(grupo)})


## Lista de quem já apanhou, dividida pelas peças do mesmo ataque ("" = cada peça tem a sua).
var _grupos := {}
func _pegos(grupo: String) -> Array:
	if grupo == "":
		return []
	var k := "%s|%d" % [grupo, usados]
	if not _grupos.has(k):
		if _grupos.size() > 12:
			_grupos.clear()
		_grupos[k] = []
	return _grupos[k]


## Chão que fere quem fica nele: roda ("pos", "raio") ou faixa ("de", "ate", "meia"), por `dura` s, a cada `tique`.
func _zona(lugar: Dictionary, dura: float, tique: float, fator: float) -> void:
	var z := lugar.duplicate()
	z.merge({"ate_t": _t + dura, "tique": tique, "prox": _t + tique * 0.5, "fator": fator})
	_zonas.append(z)


## Em que altura da faixa (0–1) o ponto está, ou -1 se está fora dela. A mesma conta do aviso_elemento.gdshader.
static func na_faixa(p: Vector3, de: Vector3, ate: Vector3, meia: float, curva: float, folga: float) -> float:
	var d := ate - de
	d.y = 0.0
	var comp := maxf(d.length(), 0.01)
	d /= comp
	var r := p - de
	var x := r.x * d.x + r.z * d.z
	var u := clampf(x / comp, 0.0, 1.0)
	var y := -r.x * d.z + r.z * d.x - curva * 4.0 * u * (1.0 - u)
	return u if absf(y) < meia + folga and x > -folga and x < comp + folga else -1.0


func _andar_agenda() -> void:
	var i := 0
	while i < _agenda.size():
		if float(_agenda[i][0]) <= _t:
			var faz: Callable = _agenda[i][1]
			_agenda.remove_at(i)
			faz.call()
		else:
			i += 1


func _andar_frentes() -> void:
	for f in _frentes.duplicate():
		var k: float = (_t - float(f["t0"])) / float(f["corre"])
		if k < 0.0:
			continue
		if k > 1.0 + 0.12 / float(f["corre"]):
			_frentes.erase(f)
			continue
		for p in _vivos():
			if p in f["pegos"]:
				continue
			var u := na_faixa(p.global_position, f["de"], f["ate"], f["meia"], f["curva"], float(p.hit_radius))
			# a frente acabou de passar por ele (0,12 s de tolerância)
			if u >= 0.0 and k >= u and k - u < 0.12 / float(f["corre"]) + 0.02:
				f["pegos"].append(p)
				_ferir(p, f["fator"])


func _andar_ondas() -> void:
	for o in _ondas.duplicate():
		var t: float = _t - float(o["t0"])
		if t < 0.0:
			continue
		var r: float = float(o["r0"]) + float(o["vel"]) * t
		if r > float(o["ate"]):
			_ondas.erase(o)
			continue
		for p in _vivos():
			if not p in o["pegos"] and na_onda(p.global_position, o["pos"], r, o["vaos"], o["meia"], float(p.hit_radius)):
				o["pegos"].append(p)
				_ferir(p, DANO["mare"])


## A crista da onda (raio `r`) está em cima deste ponto, fora dos vãos?
static func na_onda(p: Vector3, pos: Vector3, r: float, vaos: Array, meia: float, folga: float) -> bool:
	if absf(Util.flat_dist(p, pos) - r) > 0.7 + folga:
		return false
	var a := atan2(p.z - pos.z, p.x - pos.x)
	for v in vaos:
		if absf(wrapf(a - float(v), -PI, PI)) < meia:
			return false
	return true


func _andar_zonas() -> void:
	for z in _zonas.duplicate():
		if _t > float(z["ate_t"]):
			_zonas.erase(z)
			continue
		if _t < float(z["prox"]):
			continue
		z["prox"] = _t + float(z["tique"])
		for p in _vivos():
			var dentro := false
			if int(z["forma"]) == 0:
				dentro = Util.flat_dist(p.global_position, z["pos"]) < float(z["raio"])
			else:
				dentro = na_faixa(p.global_position, z["de"], z["ate"], z["meia"], 0.0, 0.0) >= 0.0
			# duas poças no mesmo lugar ferem como uma
			if dentro and _t - float(_pisou.get(p, -9.0)) > float(z["tique"]) * 0.9:
				_pisou[p] = _t
				Estados.ferir_jogador(p, el, float(boss.damage) * float(z["fator"]), boss)


func _andar_orbes(delta: float) -> void:
	for o in _soltos.duplicate():
		var t: float = _t - float(o["t0"])
		if t > float(o["dura"]):
			_soltos.erase(o)
			continue
		var onde: Vector3
		if o.has("alvo"):
			if is_instance_valid(o["alvo"]):
				o["frente"] = Vfx.virar(o["frente"], o["onde"], o["alvo"].global_position, delta)
			onde = o["onde"] + o["frente"] * float(o["vel"]) * delta
			o["onde"] = onde
		else:
			onde = Vfx.lugar(o["pos"], o["rumo"], o["r0"], o["vel"], o["giro"], t)
		if t < 0.25:
			continue
		for p in _vivos():
			if Util.flat_dist(p.global_position, onde) < float(o["raio"]) + float(p.hit_radius):
				_soltos.erase(o)
				_ferir(p, o["dano"])
				_ver(onde, ["fim_orbe", o["id"], o["el"]])
				break


# ---------------------------------------------------------------- ajudantes

func _ver(pos: Vector3, args: Array) -> void:
	desenho = args
	main.impactos.efeito("elemento", pos, args)


func _depois(s: float, faz: Callable) -> void:
	_agenda.append([_t + s, faz])


## O que ainda depende dele: a próxima leva de marcas, o próximo gesto. Atordoado no meio do ataque, ele não solta
## mais nada disso; o que já está marcado no chão cai do mesmo jeito.
func _ainda_vem(s: float, faz: Callable) -> void:
	_agenda.append([_t + s, faz, true])


func interromper() -> void:
	_agenda = _agenda.filter(func(a): return a.size() < 3)
	_giro = {}


## Parado no lugar, o corpo todo no golpe e virado para o alvo, com a pancada em `tempo` s.
func _plantar(gesto: String, tempo: float, alvo: Node3D) -> void:
	Fx.play_em("colosso", boss.global_position, 2.0, 0.05, 0.6)
	if _do_kit(gesto, tempo, alvo):
		return
	boss.parado_left = maxf(boss.parado_left, tempo + 0.4)
	boss.attack_cd = maxf(boss.attack_cd, tempo + 0.9)
	_virar_para(alvo, tempo)
	boss._animar("atacar", tempo, 0.0, 0.6, true)


## Plantado, `vezes` pancadas seguidas: a primeira em `tempo` s e as outras a cada `passo` s, trocando de braço (ou de
## pé). Quem não tem kit faz só a primeira.
func _golpear(gesto: String, tempo: float, passo_s: float, vezes: int, alvo: Node3D) -> void:
	_plantar(gesto, tempo, alvo)
	if not _tem_kit():
		return
	for i in range(1, vezes):
		_ainda_vem(tempo + passo_s * (i - 1) + 0.06, func() -> void: _do_kit(gesto, passo_s - 0.06, null))


## O gesto de quem ataca de longe: por cima da passada e virado para o alvo; quem tem kit para e faz de corpo inteiro.
func _gesto(gesto: String, tempo: float, alvo: Node3D) -> void:
	Fx.play_em("colosso", boss.global_position, 0.0, 0.06, 0.8)
	if _do_kit(gesto, tempo, alvo):
		return
	boss.attack_cd = maxf(boss.attack_cd, tempo + 0.4)
	boss._animar(SEM_KIT[gesto], tempo, boss._giro_ate(alvo.global_position - boss.global_position), 0.6)


func _tem_kit() -> bool:
	return CORPO.has(boss.kind) and boss.luta.tem()


## O golpe de corpo inteiro do kit, com a pancada em `tempo` s. Se sobra tempo ele demora a começar; se falta, a pancada
## cai um pouco depois: um gigante apressado perde o peso.
func _do_kit(gesto: String, tempo: float, alvo: Node3D) -> bool:
	if not _tem_kit():
		return false
	var g: Dictionary = boss.luta.kit[CORPO[boss.kind][gesto]]
	var bate := float(g["bate"]) / 30.0
	var ate := clampf(tempo, bate / RITMO[1], bate / RITMO[0])
	var clipe := String(g["clipe"])
	if bool(g.get("lados", false)):
		_braco = -_braco
		clipe += "_d" if _braco > 0.0 else "_e"
	if float(g.get("anda", 0.0)) > 0.0:
		clipe += "_p"  # a versão sem sair do lugar
	var espera := maxf(0.0, tempo - ate)
	var momento := float(g["bate"]) / float(g["quadros"])
	var solta := ate * float(g["solta"]) / float(g["bate"])  # volta a andar no mesmo quadro que no golpe dele
	boss.parado_left = maxf(boss.parado_left, espera + solta)
	boss.attack_cd = maxf(boss.attack_cd, espera + ate / momento + 0.2)
	if alvo != null:
		_virar_para(alvo, espera + ate)
	if espera > 0.0:
		_ainda_vem(espera, func() -> void: boss._animar(clipe, ate, 0.0, momento, true, solta))
	else:
		boss._animar(clipe, ate, 0.0, momento, true, solta)
	return true


func _virar_para(alvo: Node3D, dura: float) -> void:
	var de: float = boss.visual.rotation.y
	var quer := Util.yaw_for((alvo.global_position - _centro()).normalized())
	_giro = {"de": de, "quanto": clampf(wrapf(quer - de, -PI, PI), -VIRA * dura, VIRA * dura), "t0": _t, "dura": dura}


## Enquanto prepara, o corpo vira para onde vai bater. Depois ele volta a olhar para onde anda (enemy.gd).
func _virar_corpo() -> void:
	if _giro.is_empty():
		return
	var k: float = (_t - float(_giro["t0"])) / float(_giro["dura"])
	boss.visual.rotation.y = float(_giro["de"]) + float(_giro["quanto"]) * smoothstep(0.04, 0.75, k)
	if k >= 1.0 or boss.stun_left > 0.0:
		_giro = {}


func _centro() -> Vector3:
	return Vector3(boss.global_position.x, _andar(), boss.global_position.z)


## As posições vão sem altura (cada máquina põe no chão dela). Na Arena, que fica embaixo do mapa, vai a do chão de lá.
func _andar() -> float:
	return boss.global_position.y if main.masmorra != null and main.masmorra.dentro(boss.global_position) else 0.0


static func _rumo(de: Vector3, ate: Vector3) -> float:
	return atan2(ate.z - de.z, ate.x - de.x)


static func _roda(qtd: int, de: float) -> Array:
	var r: Array = []
	for i in qtd:
		r.append(wrapf(de + TAU * i / qtd, -PI, PI))
	return r


func _vivos() -> Array:
	return Util.no_andar(boss.global_position, get_tree().get_nodes_in_group("players")).filter(func(p): return not p.dead)


## Até `max_n` jogadores ao alcance, do mais perto para o mais longe.
func _jogadores(max_n: int) -> Array:
	var perto := _vivos().filter(func(p): return Util.flat_dist(p.global_position, boss.global_position) < ALCANCE + 6.0)
	perto.sort_custom(func(a, b): return Util.flat_dist(a.global_position, boss.global_position) < Util.flat_dist(b.global_position, boss.global_position))
	return perto.slice(0, max_n)


## No coop os golpes em série se alternam entre os jogadores perto dele. Se ninguém sobrou, null.
func _um_jogador(alvo, vez: int) -> Node3D:
	var todos := _jogadores(6)
	if todos.is_empty():
		return null
	if vez == 0 and is_instance_valid(alvo) and alvo in todos:
		return alvo
	return todos[vez % todos.size()]


## Onde o jogador vai estar em `s` segundos, com `longe` m de erro para um lado qualquer.
func _perto_de(p: Node3D, s: float, longe: float) -> Vector3:
	var v: Vector3 = p.velocity if "velocity" in p else Vector3.ZERO
	var r := p.global_position + Vector3(v.x, 0, v.z).limit_length(6.0) * s
	r += Vfx._dir(randf() * TAU) * longe
	r.y = _andar()
	return r


func _pisavel(p: Vector3) -> bool:
	return not main.has_method("em_lago") or not main.em_lago(p, 1.0)


# ---------------------------------------------------------------- empurrão (em cada máquina, no próprio jogador)

## A maré empurra e o redemoinho puxa. Quem manda na posição de um jogador é a máquina dele, então cada uma cuida só do
## seu, com as mesmas medidas da mensagem. Rolar escapa.
static func empurrar(main: Node, pos: Vector3, a: Array) -> void:
	if not String(a[0]) in ["mare", "redemoinho"] or not is_instance_valid(main.player) or not "empurrao" in main.player:
		return
	var e := Empuxo.new()
	e.name = "Empuxo"
	e.jogador = main.player
	e.pos = pos
	e.a = a
	main.add_child(e)


class Empuxo extends Node:
	const EU := "res://scripts/golpes_elementais.gd"  # classe de dentro não enxerga as funções de fora
	const PUXA := 3.1
	const JOGA := 13.0
	var jogador
	var pos: Vector3
	var a: Array
	var _t := 0.0

	func _physics_process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(jogador) or jogador.dead:
			queue_free()
			return
		var fora: Vector3 = jogador.global_position - pos
		fora.y = 0.0
		var longe := fora.length()
		var livre: bool = jogador.esquiva_left > 0.0
		if String(a[0]) == "mare":
			var r := 2.6 + float(a[2]) * (_t - float(a[3]))
			if r > float(a[1]):
				queue_free()
			elif _t >= float(a[3]) and not livre and longe > 0.1 and load(EU).na_onda(jogador.global_position, pos, r, a[4], float(a[5]), 0.4):
				jogador.empurrao = fora / longe * JOGA
				queue_free()
		else:
			if _t > float(a[3]) + float(a[4]):
				queue_free()
			elif _t >= float(a[3]) and not livre and longe < float(a[1]) and longe > 0.4:
				jogador.empurrao = -fora / longe * PUXA * minf(1.0, longe)
