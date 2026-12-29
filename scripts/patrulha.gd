## O dia dos portões e dos vigias da vila (pedido de 27/12/2026). Roda no anfitrião; o convidado recebe os portões e a posição
## de cada vigia.
## - De manhã os portões se abrem, assim que nenhum monstro da noite ataca mais a vila. Um portão que um jogador feche de
##   dia fica fechado (o vigia que precisa passar abre e fecha atrás de si).
## - Vigia de nível 2: sai pelo portão dele, vai até o fim da ponte, olha em volta e volta. Nível 3: dá a volta na vila por
##   fora da muralha. Os dois lutam com quem encontram, descansam no posto entre uma saída e outra e saem de novo.
## - Perto de escurecer, cada um larga a ronda a tempo de chegar correndo; ao anoitecer o portão se fecha atrás dele.
## - Quando da leva sobram poucos (POUCOS), os vigias de todos os níveis abrem o portão e vão atrás deles, de noite ou de
##   dia. Se só sobraram os que atiram de longe, os de nível 3 vão, sejam quantos forem.
## Quem anda, luta e escala é o vigia (vigia.gd); aqui se decide para onde. O chão de fora: caminho_fora.gd.
## Para abrir um portão para outra pessoa (a Caravana): muralha.abrir_para(quem) e muralha.passou(quem).
extends Node

const Util = preload("res://scripts/util.gd")
const CaminhoFora = preload("res://scripts/caminho_fora.gd")

## Passo da ronda (m/s): mais que isto o veterano, de perna curta, já trota (vida_npc.gd).
const PASSO := 1.35
## Até onde vai o de nível 2 (m do sino): o fim da ponte. E quanto olha em volta lá (s).
const FIM_DA_PONTE := 53.0
const OLHA := 6.0
## Descanso no posto entre duas saídas (s), e a vida (fração) com que sai e com que desiste e volta.
const DESCANSO := 14.0
const SAI_COM := 0.6
const VOLTA_COM := 0.35
## Volta dos muros: distância da muralha (m) e quantos pontos.
const DO_MURO := 4.6
const PONTOS := 40
## Na frente dos portões a volta passa por aqui (m da muralha): o vão entre a torre e o muro baixo da estrada.
const NO_VAO := 1.92
## Se o próximo ponto da volta fica a mais que isto (m) andando, há algo fechando a passagem: volta para casa, e a ronda
## seguinte, que vai no outro sentido, vê o resto.
const RODEIO := 40.0
## Faltando menos que isto (s) para a noite ninguém começa outra saída; e a sobra com que cada um conta para chegar.
const TARDE := 40.0
const SOBRA := 3.0
## Ao anoitecer o portão espera o vigia dele até tantos segundos, menos com monstro a esta distância (m).
const ESPERA := 15.0
const PERTO := 9.0
## Com até tantos atacantes vivos, todos os vigias saem atrás deles. Com mais que NA_PORTA deles junto de um portão, esse não
## se abre: quem sai são os vigias dos outros, que dão a volta.
const POUCOS := 6
const NA_PORTA := 3
## Com a leva seguinte a menos disto (s), ou o colosso a menos disto (m do sino), ninguém sai atrás dos que sobraram.
const ANTES_DA_LEVA := 12.0
const COLOSSO := 60.0
## Fora da vila, a que distância (m) um monstro chama a atenção de quem está em ronda e de quem volta correndo.
const VE := 9.0
const VE_CORRENDO := 2.5
## Um monstro a até isto (m) do chão livre ainda está ao alcance da lança.
const ALCANCA := 2.2


## O que um vigia está fazendo.
class Ronda:
	extends RefCounted
	## "" no posto, "ponte", "olha", "muro" ou "volta".
	var fase := ""
	var ponto := 0
	var andados := 0
	var sentido := -1  # muda a cada ronda
	var espera := 0.0
	var confere := 0.0
	## O dia em que já voltou de vez (não sai mais até a manhã seguinte).
	var recolhido := -1
	## Desistiu de caçar os que sobraram: só sai de novo com SAI_COM de vida.
	var ferido := false
	var destino := Vector3.ZERO
	var vel := 0.0
	var trilha := CaminhoFora.Trilha.new()
	var versao := -1


var main
var fora
## Os atacantes que os vigias vão buscar lá fora, e se são poucos (aí vão todos; senão, só os de nível 3).
var sobras: Array = []
var poucos := false
var _rondas := {}
var _volta: Array[Vector3] = []
var _volta_versao := -1
var _aberto_em := {}
var _calma := 0.0
var _relogio := 0.0
var _fechando := {}
var _fechou := false
var _obras := []


## Depois que o cenário está no lugar e a física já o conhece.
func montar() -> void:
	fora = CaminhoFora.new(main)


func _process(delta: float) -> void:
	if main == null or fora == null or Rede.cliente():
		return
	if fora.medindo():
		fora.passar()
	_relogio -= delta
	if _relogio <= 0.0:
		_relogio = 0.5
		_ver_obras()
		_ver_sobras()
	if main.preparo or main.state != "playing":
		return
	if not _fechando.is_empty():
		_fechar(delta)
	if em_guerra():
		_calma = 0.0
	else:
		_calma += delta
		_abrir_de_manha()


## De noite, ou de dia com monstros da noite ainda atacando.
func em_guerra() -> bool:
	return main.is_night or main.vila_sob_ataque()


func fora_da_vila(p: Vector3) -> bool:
	return Vector2(p.x, p.z).length() > main.MURO_RAIO


## O que muda o caminho lá fora: muro ou torre erguidos fora da muralha, portaria que desabou.
func _ver_obras() -> void:
	if fora.medindo():
		return
	var agora := []
	for s in get_tree().get_nodes_in_group("structures"):
		if fora_da_vila(s.global_position) and Util.flat_dist(s.global_position, Vector3.ZERO) < CaminhoFora.ATE:
			agora.append(s.get_instance_id())
	for g in get_tree().get_nodes_in_group("portoes"):
		agora.append(g.desabado)
	if agora != _obras or not fora.pronto:
		_obras = agora
		fora.medir()


# ---------------------------------------------------------------- portões

func _portoes() -> Array:
	return get_tree().get_nodes_in_group("portoes")


## O vigia que cuida deste portão (null = não há).
func dono(g) -> Node3D:
	for v in get_tree().get_nodes_in_group("vigias"):
		if v._achar_portao() and v._portao == g:
			return v
	return null


## Um portão por vez, uma vez por dia: quem fechar um deles de dia não o vê abrir sozinho.
func _abrir_de_manha() -> void:
	var l := _portoes()
	for i in l.size():
		var g = l[i]
		if _aberto_em.get(g, -1) == main.day or g.caido() or _calma < 1.2 + 0.7 * i:
			continue
		_aberto_em[g] = main.day
		g.definir_aberto(true)


## Chamado quando a noite começa: fecha os portões, cada um esperando o vigia dele entrar.
func anoitecer() -> void:
	_fechando.clear()
	_fechou = false
	for g in _portoes():
		if g.aberto and not g.caido():
			_fechando[g] = 0.0
	_fechar(0.0)


func _fechar(delta: float) -> void:
	for g in _fechando.keys():
		_fechando[g] += delta
		if g.caido() or not g.aberto:
			_fechando.erase(g)
			continue
		var v = dono(g)
		var falta: bool = v != null and not v.dead and _do_lado_de_fora(v, g)
		if falta and _fechando[g] < ESPERA and not (_monstro_no(g, PERTO) and Util.flat_dist(v.global_position, g.global_position) > PERTO * 0.6):
			continue
		g.definir_aberto(false)
		_fechando.erase(g)
		_fechou = true
	if _fechando.is_empty() and _fechou:
		_fechou = false
		main.aviso_para_todos("Os vigias fecharam os portões para a noite. {interact} abre de novo.", false)


## Ainda não passou de todo pelo vão?
func _do_lado_de_fora(v, g) -> bool:
	return (v.global_position - g.global_position).dot(g.dir) > -1.2


## Há monstro (sem contar os que atiram de longe) do lado de fora, a menos de `raio` do portão?
func _monstro_no(g, raio: float) -> bool:
	return main.atacantes().any(func(e) -> bool:
		return not atira_de_longe(e) and Util.flat_dist(e.global_position, g.global_position) < raio)


## O vigia `v` quer passar pelo portão fechado: abre, se não há ninguém lá fora esperando por isso (ou se são poucos e é a
## eles que ele vai).
func abrir(v, g) -> void:
	var na_porta: int = main.atacantes().filter(func(e) -> bool:
		return not atira_de_longe(e) and Util.flat_dist(e.global_position, g.global_position) < PERTO * 0.75).size()
	if na_porta == 0 or (na_porta <= NA_PORTA and vai_buscar(v, v.alvo)):
		g.abrir_para(v)


## O vigia caiu: quem estava segurando o portão para ele solta.
func caiu(v) -> void:
	if v._portao != null:
		v._portao.passou(v)
	de(v).fase = ""


# ---------------------------------------------------------------- os que sobraram da leva

static func atira_de_longe(e) -> bool:
	return e.kind == "cuspidor" or e.KINDS[e.kind].has("cuspe")


func _ver_sobras() -> void:
	sobras = []
	poucos = false
	if not em_guerra() or main.spawn_queue > 0:
		return
	if not main.levas.is_empty() and main.phase_left - float(main.levas[0][0]) < ANTES_DA_LEVA:
		return
	if is_instance_valid(main.colossus) and Util.flat_dist(main.colossus.global_position, Vector3.ZERO) < COLOSSO:
		return
	var l: Array = main.atacantes()
	poucos = l.size() <= POUCOS
	if poucos or l.all(atira_de_longe):
		sobras = l


## O vigia `v` está em condição de ir atrás dos que sobraram?
func caca(v) -> bool:
	if sobras.is_empty() or not (poucos or v.nivel >= 3):
		return false
	var r := de(v)
	r.ferido = v.health < v.max_health * (SAI_COM if r.ferido else VOLTA_COM)
	return not r.ferido


## `e` é um dos que ele vai buscar lá fora?
func vai_buscar(v, e) -> bool:
	return sobras.has(e) and caca(v)


## O que sobrou da leva que o vigia `v` vai buscar (null = nenhum): o mais perto dele por onde se chega andando.
func investida(v) -> Node3D:
	if not fora.pronto or not caca(v):
		return null
	var melhor: Node3D = null
	var perto := INF
	for e in sobras:
		if not is_instance_valid(e) or e.health <= 0.0 or e.escondido() or not alcanca(e.global_position):
			continue
		var d := Util.flat_dist(e.global_position, v.global_position)
		if d < perto:
			perto = d
			melhor = e
	return melhor


## Dá para chegar perto deste ponto andando? (dentro da vila, sempre)
func alcanca(p: Vector3) -> bool:
	return not fora_da_vila(p) or fora.livre_perto(Vector2(p.x, p.z), ALCANCA) != Vector2.INF


## Fora da vila, `e` é inimigo de quem está em ronda? Bicho manso não; bicho atrás de alguém, sim.
func hostil(e) -> bool:
	if e.kind == "boneco":
		return false
	return e.bicho == "" or (e.bicho != "foge" and e.target != null and is_instance_valid(e.target))


# ---------------------------------------------------------------- rondas

func de(v) -> Ronda:
	if not _rondas.has(v):
		_rondas[v] = Ronda.new()
	return _rondas[v]


## A que distância quem está lá fora repara num monstro.
func vista(v) -> float:
	return VE_CORRENDO if em_guerra() and not _portao_trancado(v) else VE


## Lá fora, com o portão dele fechado e monstro na frente: a volta tem de ser lutando.
func _portao_trancado(v) -> bool:
	return v._achar_portao() and not v._portao.aberto and not v._portao.caido() and _monstro_no(v._portao, PERTO)


## Para onde o vigia vai agora, quando não há luta. Devolve null se o lugar dele é o posto; senão, a ronda dele, com
## `destino` e `vel` (0 = fica onde está, olhando a estrada).
func ordem(v, delta: float) -> Ronda:
	if main.preparo or main.state != "playing" or not fora.pronto or not v._achar_portao():
		return null
	var r := de(v)
	var saiu := fora_da_vila(v.global_position)
	if em_guerra():
		r.fase = ""
		r.espera = 0.0
		return _para(r, v.post, v.VELOCIDADE) if saiu else null
	r.espera -= delta
	if r.fase == "":
		if saiu:
			r.fase = "volta"  # foi atrás de um monstro
		elif _pode_sair(v, r):
			r.fase = "ponte" if v.nivel == 2 else "muro"
			r.andados = 0
			r.sentido = -r.sentido
		else:
			return null
	r.confere -= delta
	if r.confere <= 0.0 and r.fase != "volta":
		r.confere = 1.0
		_chamar(v, r)
	match r.fase:
		"ponte":
			var fim := _fim_da_ponte(v._portao)
			if Util.flat_dist(v.global_position, fim) < 1.2:
				r.fase = "olha"
				r.espera = OLHA
			return _para(r, fim, PASSO)
		"olha":
			if r.espera <= 0.0:
				r.fase = "volta"
			return _para(r, v.global_position, 0.0)
		"muro":
			return _dar_a_volta(v, r)
	# "volta"
	if not saiu and Util.flat_dist(v.global_position, v.post) < 1.0:
		r.fase = ""
		r.espera = DESCANSO
		return null
	r.confere -= delta
	if r.recolhido != main.day and r.confere <= 0.0:
		r.confere = 1.0
		_chamar(v, r)
	return _para(r, v.post, v.VELOCIDADE if r.recolhido == main.day else PASSO)


func _para(r: Ronda, onde: Vector3, vel: float) -> Ronda:
	r.destino = onde
	r.vel = vel
	return r


func _pode_sair(v, r: Ronda) -> bool:
	return v.nivel >= 2 and r.espera <= 0.0 and r.recolhido != main.day and v.health >= v.max_health * SAI_COM \
		and (_aberto_em.get(v._portao, -1) == main.day or v._portao.caido()) and main.phase_left > TARDE and not _tem_chama(v)


## Alguma chama do alto que a chuva apagou é dele para acender?
func _tem_chama(v) -> bool:
	return main.fogos.falta_acender() and main.fogos.proxima(v._setor, v.post) != null


## Está na hora de largar a ronda? Perto da noite (contando o caminho até o posto), ferido, ou com chamas para acender.
func _chamar(v, r: Ronda) -> void:
	if v.health < v.max_health * VOLTA_COM or _tem_chama(v):
		r.fase = "volta"
	if main.phase_left > TARDE:
		return
	var frente: Vector3 = v._portao.dir * (main.MURO_RAIO + 2.4)
	var p := Vector2(v.global_position.x, v.global_position.z)
	var falta := Util.flat_dist(v.global_position, v.post)
	if fora_da_vila(v.global_position):
		var d: float = fora.distancia(p, Vector2(frente.x, frente.z))
		if d != INF:
			falta = d + Util.flat_dist(frente, v.post)
	if main.phase_left < falta / v.VELOCIDADE + SOBRA:
		r.fase = "volta"
		r.recolhido = main.day


## O chão livre mais perto do fim da ponte deste portão (em alguns mapas há uma coluna caída bem ali).
func _fim_da_ponte(g) -> Vector3:
	var fim: Vector3 = g.dir * FIM_DA_PONTE
	var p: Vector2 = fora.livre_perto(Vector2(fim.x, fim.z), 6.0)
	return fim if p == Vector2.INF else Vector3(p.x, 0, p.y)


## Os pontos da volta em torno dos muros, cada um no chão livre mais perto.
func _pontos_da_volta() -> Array[Vector3]:
	if _volta_versao != fora.versao:
		_volta_versao = fora.versao
		_volta.clear()
		for i in PONTOS:
			var a := TAU * i / PONTOS
			var dist := DO_MURO
			for ar in main.AREAS:
				if absf(angle_difference(a, deg_to_rad(float(ar["angulo"])))) * main.MURO_RAIO < 5.0:
					dist = NO_VAO
			var p: Vector2 = fora.livre_perto(Vector2.from_angle(a) * (main.MURO_RAIO + dist), 3.0)
			if p != Vector2.INF:
				_volta.append(Vector3(p.x, 0, p.y))
	return _volta


func _dar_a_volta(v, r: Ronda) -> Ronda:
	var l := _pontos_da_volta()
	if l.is_empty():
		r.fase = "volta"
		return _para(r, v.post, PASSO)
	if r.andados == 0 or r.versao != fora.versao:
		# começa (ou recomeça, se o caminho mudou) pelo ponto logo depois de onde está
		var eu: Vector3 = v.global_position if fora_da_vila(v.global_position) else v._portao.global_position
		var ang := atan2(eu.z, eu.x)
		var perto := INF
		for i in l.size():
			var d := fposmod((atan2(l[i].z, l[i].x) - ang) * r.sentido, TAU)
			if d > 0.12 and d < perto:
				perto = d
				r.ponto = i
		r.versao = fora.versao
		r.andados = maxi(r.andados, 1)
	r.ponto %= l.size()
	if Util.flat_dist(v.global_position, l[r.ponto]) < 1.0:
		r.ponto = posmod(r.ponto + r.sentido, l.size())
		r.andados += 1
		if r.andados >= l.size() or fora.distancia(Vector2(v.global_position.x, v.global_position.z), Vector2(l[r.ponto].x, l[r.ponto].z)) > RODEIO:
			r.fase = "volta"
	return _para(r, l[r.ponto], PASSO)


## O próximo passo lá fora, de onde o vigia está até `alvo`.
func passo(v, alvo: Vector3) -> Vector3:
	var r := de(v)
	if not fora.pronto:
		return alvo
	var p: Vector2 = fora.proximo(r.trilha, Vector2(v.global_position.x, v.global_position.z), Vector2(alvo.x, alvo.z))
	return Vector3(p.x, alvo.y, p.y)


## O caminho dele sobe numa rocha logo adiante? Devolve o primeiro lugar livre depois dela (INF = não sobe).
func depois_da_rocha(v) -> Vector3:
	var l: Array[Vector2] = de(v).trilha.pontos
	if l.is_empty() or fora.em(l[0]) != CaminhoFora.ROCHA:
		return Vector3.INF
	for p in l:
		if fora.em(p) != CaminhoFora.ROCHA:
			return Vector3(p.x, 0, p.y)
	return Vector3(l[-1].x, 0, l[-1].y)
