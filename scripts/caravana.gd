## Caravana do Sal: depois que o grupo conserta a primeira barca (`liberada`), nos dias de caravana Tobias Quatro-Pés chega de barca, do mar aberto, ao Cais do Sal e segue a pé pela
## trilha até a vila. Enfumados tentam emboscá-lo no caminho: quem o escolta garante as trocas. O portão se abre quando ele está
## chegando; ele entra, monta a banca num canto livre, passa um dia inteiro e, na manhã seguinte, volta ao cais e some no mar.
## Se cair na escolta, larga a carga e foge, e não há caravana nesse dia.
## O caminho (mar e terra) é de rota_caravana.gd; a barca, de barca.gd.
## Quem simula é o anfitrião (ou o jogo solo); o convidado recebe o estado, o lugar do Tobias e o tempo da barca (`foto`).
extends Node

const Util = preload("res://scripts/util.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const Barca = preload("res://scripts/barca.gd")
const RelevoScript = preload("res://scripts/relevo.gd")

## Ensaio de balanceamento (21/12): a pé ela nunca chegava (1,3 m/s, ~255 m, emboscadas). Agora 2,0 m/s a pé
## e mais vida; montado continua o dobro do normal.
const VIDA := 450.0
const VELOCIDADE := 2.6
## Dentro da vila, entre as pessoas e as casas.
const PASSO_NA_VILA := 1.7
## Tobias para e se encolhe quando há Enfumado a menos disto.
const MEDO := 3.0
## Segundos que Tobias aceita ficar encolhido antes de seguir mesmo com monstro por perto.
const ESPERA_MAX := 10.0
var _espera := 0.0

## A barca dele: velocidade (m/s), quantos metros de mar se veem (o resto é névoa) e segundos para virar e encostar de ré.
const VEL_MAR := 8.0
const MAR_VISTO := 200.0
const VIRA := 4.5
const ENCOSTA := 2.8
## Onde ele fica no convés.
const NO_CONVES := Vector3(0.25, Barca.CONVES_Y, 0.2)
## O portão: a esta distância dele (m) ele avisa os vigias, desce das pernas de pau e, já do outro lado, monta de novo.
const AVISA := 13.0
const DESCE := 6.5
const FORA := 5.0
const DENTRO := 5.0
## Segundos depois de amanhecer para ele levantar acampamento.
const ARRUMA := 8.0

## Raros que a Caravana pode trazer (duas ofertas sorteadas por visita).
## tipo "arma"/"armadura" entra no equipamento de quem compra; "sino" cura o Sino-Brasa.
const RAROS := [
	{"tipo": "arma", "id": "racha_nevoa", "custo": {"brasa": 14, "sal": 6}},
	{"tipo": "arma", "id": "lanca_mare", "custo": {"brasa": 14, "sal": 8}},
	{"tipo": "armadura", "id": "couraca_brasa", "custo": {"brasa": 18, "sal": 10}},
	{"tipo": "armadura", "id": "manto_sal", "custo": {"brasa": 8, "sal": 6}},
	{"tipo": "sino", "id": "sal_antigo", "nome": "Sal Antigo (+200 de vida ao Sino-Brasa)", "custo": {"sal": 8, "brasa": 6}},
]

## Receitas das raras: o Ivo e a Nena só fazem estas depois que alguém compra a receita na Caravana.
const RECEITAS := ["racha_nevoa", "lanca_mare", "couraca_brasa"]

var main
## longe (sem caravana), chegando (na barca), caminho (escolta), chegou (na vila), saindo (a pé, de volta), mar (indo embora), fugiu.
var estado := "longe"
## Parte do caminho a pé: cais, terra, porta ou vila.
var trecho := ""
var vida := VIDA
var rota: Array = []
var dia_iniciado := -1
var ofertas: Array = []
## O caminho desta partida (rota_caravana.gd) e a barca. null = o mapa não tem lugar para o cais.
var traco
var barca: Node3D
## "" (não está), vem, espera (encostada) ou vai; e há quantos segundos.
var modo := ""
var tempo_mar := 0.0
## 1 = fora das pernas de pau, com elas no ombro.
var desce := 0.0
var _segunda_onda := false
var _falta_onda := 0.0  # metros que faltam na trilha quando vem a segunda emboscada
var _quer_sair := false
var _arruma := 0.0
var _portao = null
var _teima := 0.0
var _lugar := Vector3.INF
var _alvo := Vector3.INF
var _t := 0.0


## Chamado pela travessia, com o caminho já traçado.
func montar(t) -> void:
	traco = t
	if traco == null:
		return
	barca = Barca.criar(main, false)
	barca.mostrar(true)
	barca.visible = false
	barca.global_transform = traco.berco


## Precisa de escolta: está fora dos muros, vindo para a vila.
func a_caminho() -> bool:
	return estado == "caminho" and trecho != "vila"


func aqui() -> bool:
	return estado in ["chegando", "caminho", "chegou", "saindo", "mar"]


# ---------------------------------------------------------------- o dia

## O Tobias só vem a Vaurel depois da primeira barca consertada na temporada, qualquer uma. O conserto fica em Game.unlocks,
## que já vai no salvamento e na rede.
static func liberada() -> bool:
	return Game.unlocks.keys().any(func(k): return String(k).begins_with("balsa:"))


## Chamado quando o dia, a noite ou o evento muda. `hoje`: é dia de caravana.
func atualizar(hoje: bool) -> void:
	if main.preparo or main.state != "playing":
		if estado != "longe":
			parar()
		_mostrar()
		return
	if main.is_night:
		if a_caminho() or estado == "chegando":
			_fugir("Anoiteceu antes de o Tobias chegar: ele voltou para o mar.\nSem Caravana do Sal hoje.")
		return
	# numa partida salva de antes desta regra, a visita que já começou vai até o fim
	if hoje and liberada() and estado == "chegou" and (_quer_sair or dia_iniciado != main.day):
		_quer_sair = false
		dia_iniciado = main.day
		_sortear_ofertas()
		main.contract_done = false
		main.aviso_para_todos("Tobias fica mais um dia na vila, com raridades novas.", true)
		return
	if dia_iniciado == main.day:
		return
	if estado == "fugiu":
		estado = "longe"
	if estado == "chegou":
		dia_iniciado = main.day
		_quer_sair = true
		_arruma = ARRUMA
	elif hoje and estado == "longe":
		if liberada():
			iniciar()
		else:
			dia_iniciado = main.day  # barca consertada no meio do dia: ele vem no próximo dia de caravana
	_mostrar()


## Começa a viagem de hoje (uma vez por dia).
func iniciar() -> void:
	if dia_iniciado == main.day:
		return
	dia_iniciado = main.day
	_espera = 0.0
	_segunda_onda = false
	_quer_sair = false
	main.contract_done = false
	ofertas = []
	vida = VIDA
	main.tobias.health = vida
	if traco == null or main.na_nevoa(traco.cais):
		# a névoa engoliu o cais: Tobias já amanhece na vila
		main.tobias.global_position = destino()
		_chegar()
		return
	estado = "chegando"
	trecho = ""
	rota = []
	modo = "vem"
	tempo_mar = 0.0
	desce = 1.0
	_mostrar()
	_por_a_barca()
	main.aviso_para_todos("A Caravana do Sal vem pelo mar, a %s.\nEspere o Tobias no Cais do Sal e o escolte até a vila: os Enfumados querem o sal dele!\nA carga é pesada: vá montado ({montar}) que o bicho puxa e ele anda mais depressa." % main.rumo(Vector3.ZERO, traco.cais), true)


func parar() -> void:
	estado = "longe"
	trecho = ""
	rota = []
	modo = ""
	_quer_sair = false
	_soltar_portao()
	_mostrar()


func _mostrar() -> void:
	main.tobias.visible = aqui()
	main.tobias.get_child(0).disabled = not aqui()
	if barca != null:
		barca.visible = modo != ""


# ---------------------------------------------------------------- lugares

## Onde Tobias monta a banca: um canto livre da vila, fora das ruas dos portões e longe de quem trabalha ali. O mesmo a
## temporada inteira.
func destino() -> Vector3:
	if _lugar != Vector3.INF:
		return _lugar
	var porta := _porta(-DENTRO)
	var ocupados: Array = []
	for n in main.get_tree().get_nodes_in_group("npcs") + main.get_tree().get_nodes_in_group("vigias") + main.get_tree().get_nodes_in_group("bases_torre") + main.chests:
		if n != main.tobias:
			ocupados.append(n.global_position)
	var nota := INF
	for raio in [12.0, 14.0, 16.0, 18.0, 19.5]:
		for k in 48:
			var p := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 48.0) * float(raio)
			if not main.multidao.livre(p, 1.0) or _na_rua(p):
				continue
			var folga := INF
			for o in ocupados:
				folga = minf(folga, Util.flat_dist(o, p))
			if folga < 2.6 or main.multidao.caminho(Vector2(porta.x, porta.z), Vector2(p.x, p.z)).is_empty():
				continue
			var n := Util.flat_dist(p, porta) + 6.0 * maxf(0.0, 4.0 - folga)
			if n < nota:
				nota = n
				_lugar = p
	if _lugar == Vector3.INF:
		return porta
	_lugar.y = main.altura(_lugar)
	return _lugar


func _na_rua(p: Vector3) -> bool:
	for ar in main.AREAS:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, -deg_to_rad(float(ar["angulo"])))
		if p.dot(dir) > 0.0 and absf(p.cross(dir).y) < 3.6:
			return true
	return false


## Ponto na rua do portão dele, `alem` m para fora da muralha (negativo = para dentro).
func _porta(alem: float) -> Vector3:
	var rumo: Vector3 = traco.dir_portao if traco != null else Vector3(1, 0, 1).normalized()
	var p: Vector3 = rumo * (main.MURO_RAIO + alem)
	p.y = main.altura(p)
	return p


func _o_portao():
	if _portao == null or not is_instance_valid(_portao):
		var alvo := _porta(0.0)
		for g in main.get_tree().get_nodes_in_group("portoes"):
			if _portao == null or not is_instance_valid(_portao) or Util.flat_dist(g.global_position, alvo) < Util.flat_dist(_portao.global_position, alvo):
				_portao = g
	return _portao


## Do convés à entrada do cais: por onde ele desce (e, ao contrário, sobe).
func _pelo_cais() -> Array:
	var b: Transform3D = traco.berco
	return [b * Vector3(0.108, 0, 3.4), b * Vector3(0.108, 0, 7.3), traco.cais + traco.para_agua * 5.0, traco.cais - traco.para_agua * 2.6]


func _chao(p: Vector3) -> float:
	var h: float = main.altura(p)
	if barca != null and modo == "espera":
		h = maxf(h, barca.global_position.y + barca.piso(barca.global_transform.affine_inverse() * p))
	return h


# ---------------------------------------------------------------- salvar

## Para o salvamento: "Continuar" retoma a visita de onde estava, sem recomeçar a escolta nem repor as ofertas.
func para_salvar() -> Dictionary:
	return {"estado": estado, "trecho": trecho, "dia": dia_iniciado, "vida": vida, "segunda_onda": _segunda_onda, "ofertas": ofertas.duplicate(true),
		"pos": main.tobias.global_position, "contrato": main.contract_done, "modo": modo, "tempo_mar": tempo_mar, "quer_sair": _quer_sair}


func restaurar(d: Dictionary) -> void:
	estado = String(d.get("estado", "longe"))
	dia_iniciado = int(d.get("dia", -1))
	vida = float(d.get("vida", VIDA))
	_segunda_onda = bool(d.get("segunda_onda", false))
	ofertas = Array(d.get("ofertas", []))
	main.contract_done = bool(d.get("contrato", false))
	trecho = String(d.get("trecho", ""))
	modo = String(d.get("modo", ""))
	tempo_mar = float(d.get("tempo_mar", 0.0))
	_quer_sair = bool(d.get("quer_sair", false))
	rota = []
	main.tobias.health = vida
	if traco == null and estado != "chegou" or estado in ["caminho", "saindo"] and trecho == "":
		estado = "longe"  # salvo de antes da barca, ou o mapa não tem cais
		modo = ""
	desce = 1.0 if estado in ["chegando", "mar"] or trecho in ["cais", "porta"] else 0.0
	if estado == "chegou" and not d.has("trecho"):
		main.tobias.global_position = destino()
	elif aqui():
		main.tobias.global_position = d.get("pos", destino())
	_mostrar()
	if modo != "":
		_por_a_barca()
	if estado in ["caminho", "saindo"]:
		_comecar(trecho)


# ---------------------------------------------------------------- escolta

func _emboscada(perto: Vector3, n: int) -> void:
	for i in n:
		var a: float = main.rng.randf() * TAU
		var pos: Vector3 = perto + Vector3(cos(a), 0, sin(a)) * main.rng.randf_range(7.0, 10.0)
		if main.plateau_at(pos) == null or main.relevo.no_mar(pos, 1.5):
			pos = perto + Vector3(cos(a), 0, sin(a)) * 3.0
		pos.y = 0.3
		# querem a carga do Tobias, não a vila: de dia ninguém novo vai atacar os portões
		main._make_enemy(main._wave_kind(), pos).emboscada = true


func ferir(dano: float) -> void:
	if not a_caminho():
		return
	vida -= dano
	main.tobias.health = vida
	Festa.carga(main, main.tobias.global_position + Vector3(0, 2.5, 0))
	if vida <= 0.0:
		vida = 0.0
		_fugir("Tobias largou a carga e fugiu de volta para a névoa.\nSem Caravana do Sal hoje.")


func _fugir(texto: String) -> void:
	estado = "fugiu"
	trecho = ""
	rota = []
	_soltar_portao()
	Festa.levado(main, main.tobias.global_position, 1.8)
	if modo in ["vem", "espera"]:
		modo = "vai" if modo == "espera" else ""  # o barqueiro vai embora sem ele
		tempo_mar = 0.0
	_mostrar()
	main.aviso_para_todos(texto, false)


func _sortear_ofertas() -> void:
	# arma que o grupo já tem não entra no sorteio
	var lista := RAROS.filter(func(r): return r["tipo"] != "arma" or not Game.unlocks.has("arma:" + String(r["id"])))
	lista.shuffle()
	ofertas = lista.slice(0, 2)
	# receita de uma rara que o grupo ainda não sabe fazer (só a Caravana traz)
	for rid in RECEITAS:
		if not Game.unlocks.has("receita:" + rid):
			ofertas.append({"tipo": "receita", "id": rid, "custo": {"sal": 4, "brasa": 4}})
			break


func _chegar() -> void:
	estado = "chegou"
	trecho = ""
	rota = []
	_sortear_ofertas()
	_mostrar()
	if main.state == "playing":
		main.progressao.dar_xp_todos(main.ProgressaoScript.XP["caravana"])
	Fx.play("bau")
	Festa.chegada(main, main.tobias.global_position, Color(0.8, 0.9, 1.0))
	main.aviso_para_todos("A Caravana do Sal chegou à vila!\nTobias trouxe itens raros para vender e fica até amanhã de manhã.", true)


# ---------------------------------------------------------------- andar

func _process(delta: float) -> void:
	if main == null or main.tobias == null:
		return
	_t += delta
	if Rede.cliente():
		_processo_convidado(delta)
		return
	match estado:
		"chegando":
			if modo == "espera" and (barca == null or barca.pronta()):
				estado = "caminho"
				_comecar("cais")
				_emboscada(traco.cais - traco.para_agua * 14.0, 2 + main.day / 4)
				main.aviso_para_todos("Tobias desembarcou no Cais do Sal. Escolte-o até a vila!", false)
		"caminho", "saindo":
			_andar(delta)
		"chegou":
			if _quer_sair and not main.is_night and not main.vila_sob_ataque():
				_arruma -= delta
				if _arruma <= 0.0:
					_sair()
	_navegar(delta)
	_acertar_pernas(delta)


func _sair() -> void:
	_quer_sair = false
	ofertas = []
	estado = "saindo"
	main.aviso_para_todos("Tobias juntou a carga e vai embora pelo mar. Ele volta em outro dia.", false)
	_comecar("vila")


## Começa um trecho do caminho, na ordem de quem chega (cais, terra, porta, vila) ou de quem sai (o contrário).
func _comecar(qual: String) -> void:
	trecho = qual
	var volta := estado == "saindo"
	var pos: Vector3 = main.tobias.global_position
	match qual:
		"cais":
			rota = _pelo_cais()
			if volta:
				rota.reverse()
				rota.append(traco.berco * NO_CONVES)
			# retomado no meio: segue do ponto mais perto
			while rota.size() > 1 and Util.flat_dist(pos, rota[1]) < Util.flat_dist(rota[0], rota[1]):
				rota.pop_front()
		"terra":
			rota = traco.a_pe(volta, pos)
			if volta:
				rota.append(_pelo_cais()[3])
			_falta_onda = _falta() * 0.55
		"porta":
			rota = [_porta(-DENTRO)] if not volta else [_porta(FORA)]
		"vila":
			rota = []


func _falta() -> float:
	var r := 0.0
	var de: Vector3 = main.tobias.global_position
	for p in rota:
		r += Util.flat_dist(de, p)
		de = p
	return r


func _andar(delta: float) -> void:
	var tobias = main.tobias
	var volta := estado == "saindo"
	if trecho == "vila":
		_pela_vila(delta, volta)
		return
	# com Enfumado por perto, Tobias se encolhe e espera a escolta. Bichos do mapa e guardas dos
	# acampamentos não contam, e depois de ESPERA_MAX segundos encolhido ele cria coragem e segue
	# (no ensaio com bots, 21/12, a Caravana ficava parada até a noite e fugia)
	if not volta:
		if _espera < ESPERA_MAX:
			for e in main.get_tree().get_nodes_in_group("enemies"):
				if e.bicho == "" and not e.is_guard and Util.flat_dist(e.global_position, tobias.global_position) < MEDO:
					_espera += delta
					return
		_espera = 0.0 if _espera < ESPERA_MAX else _espera
	var do_muro: float = Util.flat_dist(tobias.global_position, Vector3.ZERO) - main.MURO_RAIO
	if (trecho == "porta" or trecho == "terra" and do_muro < AVISA) and not _pedir_portao(delta, volta, do_muro):
		return
	var vel := VELOCIDADE * (1.0 if volta else fator_carga()) * (0.75 if trecho != "terra" else 1.0)
	if not _seguir_rota(vel, delta):
		if trecho == "terra" and not volta and not _segunda_onda and _falta() < _falta_onda:
			# segunda emboscada, no meio da trilha
			_segunda_onda = true
			_emboscada(tobias.global_position + (rota[0] - tobias.global_position).normalized() * 12.0, 1 + main.day / 5)
		return
	match trecho:
		"cais":
			if volta:
				estado = "mar"
				trecho = ""
				modo = "vai"
				tempo_mar = 0.0
			else:
				_comecar("terra")
		"terra":
			_comecar("cais" if volta else "porta")
		"porta":
			_soltar_portao()
			if not volta:
				_comecar("vila")
			elif traco == null or main.na_nevoa(traco.cais):
				Festa.levado(main, tobias.global_position, 1.8)
				parar()
			else:
				_comecar("terra")


## Pede passagem aos vigias. Devolve se já dá para seguir: portão aberto (ou no chão) e ninguém atacando a vila.
func _pedir_portao(delta: float, volta: bool, do_muro: float) -> bool:
	var g = _o_portao()
	if g == null or g.caido():
		return true
	if main.vila_sob_ataque() and not volta and do_muro > FORA - 0.5:
		return do_muro > FORA + 1.0
	if not g.aberto:
		_teima -= delta
		if _teima <= 0.0:
			# alguém fechou na cara dele: pede de novo
			_teima = 3.0
			g.passou(main.tobias)
	g.abrir_para(main.tobias)
	return g.aberto or absf(do_muro) > 3.0


func _soltar_portao() -> void:
	if _portao != null and is_instance_valid(_portao):
		_portao.passou(main.tobias)


func _seguir_rota(vel: float, delta: float) -> bool:
	var tobias = main.tobias
	if rota.is_empty():
		return true
	var para: Vector3 = (rota[0] - tobias.global_position) * Vector3(1, 0, 1)
	var passo := minf(vel * delta, para.length())
	var pos: Vector3 = tobias.global_position + para.normalized() * passo
	pos.y = lerpf(tobias.global_position.y, _chao(pos), 1.0 - exp(-delta * 14.0))
	tobias.global_position = pos
	if para.length() > 0.1:
		tobias.rotation.y = lerp_angle(tobias.rotation.y, Util.yaw_for(para.normalized()), 1.0 - exp(-delta * 6.0))
	if para.length() - passo < 0.15:
		rota.pop_front()
	return rota.is_empty()


## Dentro dos muros quem conhece o caminho é multidao.gd: contorna casas, bancas e gente.
func _pela_vila(delta: float, volta: bool) -> void:
	var tobias = main.tobias
	var alvo := _porta(-DENTRO) if volta else destino()
	var eu = main.multidao.entrar(tobias, 0.45)
	eu.firme = false
	var antes: Vector3 = tobias.global_position
	main.multidao.andar(eu, alvo, PASSO_NA_VILA, delta)
	var foi: Vector3 = (tobias.global_position - antes) * Vector3(1, 0, 1)
	if foi.length() > 0.2 * delta:
		tobias.rotation.y = lerp_angle(tobias.rotation.y, Util.yaw_for(foi.normalized()), 1.0 - exp(-delta * 6.0))
	if Util.flat_dist(tobias.global_position, alvo) > 0.5:
		return
	eu.firme = true
	if volta:
		_comecar("porta")
	else:
		_chegar()


## A pé no convés, no cais, no portão e entre as casas; nas pernas de pau na trilha e na banca.
func _acertar_pernas(delta: float) -> void:
	var quer := 0.0
	if estado in ["chegando", "mar"] or trecho in ["cais", "porta", "vila"]:
		quer = 1.0
	elif trecho == "terra" and Util.flat_dist(main.tobias.global_position, Vector3.ZERO) < main.MURO_RAIO + DESCE:
		quer = 1.0
	desce = move_toward(desce, quer, delta / 1.1)
	_por_pernas()
	if estado == "chegou":
		# na banca, de frente para o meio da vila
		main.tobias.rotation.y = lerp_angle(main.tobias.rotation.y, Util.yaw_for(-main.tobias.global_position.normalized()), 1.0 - exp(-delta * 3.0))


func _por_pernas() -> void:
	if main.tobias.pernas != null:
		main.tobias.pernas.desce = desce
	if main.tobias.placa != null:
		main.tobias.placa.position.y = lerpf(5.2, 2.5, desce)


# ---------------------------------------------------------------- a barca

func _inicio_no_mar() -> float:
	return maxf(0.0, traco.entra.get_baked_length() - MAR_VISTO)


func _navegar(delta: float) -> void:
	if barca == null or modo == "":
		return
	tempo_mar += delta if modo == "vem" or modo == "vai" and barca.prancha < 0.35 else 0.0
	if not Rede.cliente():
		if modo == "vem" and tempo_mar > MAR_VISTO / VEL_MAR + VIRA + ENCOSTA:
			modo = "espera"
			tempo_mar = 0.0
		elif modo == "vai" and tempo_mar > MAR_VISTO / VEL_MAR + 2.0:
			modo = ""
			_mostrar()
			if estado == "mar":
				parar()
				main._update_caravan()
			return
	_por_a_barca()
	barca.passo(delta)


func _por_a_barca() -> void:
	if barca == null or modo == "":
		return
	var onde := _no_mar(tempo_mar)
	var t: Transform3D = onde[0]
	var longe: float = onde[1]
	barca.remando = modo == "vem" or modo == "vai" and tempo_mar > 0.0
	barca.quer_prancha = modo == "espera"
	t.origin.y = RelevoScript.MAR_NIVEL + sin(_t * 1.1) * 0.035
	barca.global_transform = t
	# some e aparece dentro da névoa
	barca.enevoar(longe > 0.72)
	barca.visible = longe < 0.97
	if estado in ["chegando", "mar"]:
		main.tobias.visible = barca.visible
		main.tobias.global_position = t * NO_CONVES
		main.tobias.rotation.y = t.basis.get_euler().y + (PI if modo == "espera" else 0.0)


## Onde a barca dele vai estar daqui a `s` segundos: as outras esperam ele passar (travessia.gd).
func barca_daqui_a(s: float) -> Vector3:
	return _no_mar(tempo_mar + s)[0].origin


## O lugar da barca a `tempo` segundos do começo deste trecho de mar e quanto ela está longe do cais (0 a 1).
func _no_mar(tempo: float) -> Array:
	var t: Transform3D = traco.berco
	var longe := 1.0
	match modo:
		"vem":
			var comp: float = traco.entra.get_baked_length()
			var d1 := MAR_VISTO / VEL_MAR
			var u := clampf(tempo / d1, 0.0, 1.0)
			# chega embalada e freia no fim
			var s := lerpf(_inicio_no_mar(), comp, u if u < 0.7 else 0.7 + 0.3 * (1.0 - pow(maxf(0.0, 1.0 - (u - 0.7) / 0.3), 1.6)))
			t = _na_curva(traco.entra, s)
			var giro := lerp_angle(t.basis.get_euler().y, traco.berco.basis.get_euler().y, smoothstep(d1 - 1.5, d1 + VIRA, tempo))
			var p: Vector3 = t.origin.lerp(traco.berco.origin, smoothstep(d1 + VIRA * 0.7, d1 + VIRA + ENCOSTA, tempo))
			t = Transform3D(Basis(Vector3.UP, giro), p)
			longe = 1.0 - u
		"vai":
			# sai devagar e embala
			var s := VEL_MAR * (tempo - 2.0 * (1.0 - exp(-tempo / 2.0)))
			var rumo := _na_curva(traco.sai, s)
			t = Transform3D(Basis(Vector3.UP, lerp_angle(traco.berco.basis.get_euler().y, rumo.basis.get_euler().y, smoothstep(0.5, 4.0, tempo))), rumo.origin)
			longe = s / MAR_VISTO
		"espera":
			longe = 0.0
	return [t, longe]


func _na_curva(c: Curve3D, s: float) -> Transform3D:
	var comp := c.get_baked_length()
	s = clampf(s, 0.0, comp)
	var f := (c.sample_baked(minf(s + 5.0, comp), true) - c.sample_baked(maxf(s - 5.0, 0.0), true)) * Vector3(1, 0, 1)
	return Transform3D(Basis(Vector3.UP, Util.yaw_for(f.normalized())), c.sample_baked(s, true))


# ---------------------------------------------------------------- rede

func foto() -> Array:
	return [main.tobias.visible, main.tobias.global_position, main.tobias.rotation.y, vida, estado, trecho, modo, tempo_mar, desce, _quer_sair]


func aplicar_rede(f: Array) -> void:
	if f.size() < 10:
		return
	vida = float(f[3])
	estado = String(f[4])
	trecho = String(f[5])
	var mudou := modo != String(f[6])
	modo = String(f[6])
	if mudou or absf(tempo_mar - float(f[7])) > 1.0:
		tempo_mar = float(f[7])
	_quer_sair = bool(f[9])
	if barca != null and modo == "":
		barca.visible = false
	var tobias = main.tobias
	tobias.visible = bool(f[0])
	tobias.get_child(0).disabled = not tobias.visible
	_alvo = f[1]
	if tobias.global_position.distance_to(_alvo) > 5.0:
		tobias.global_position = _alvo
	tobias.set_meta("giro", float(f[2]))
	set_meta("desce", float(f[8]))


func _processo_convidado(delta: float) -> void:
	desce = move_toward(desce, float(get_meta("desce", 0.0)), delta / 0.9)
	_por_pernas()
	_navegar(delta)
	if _alvo == Vector3.INF or estado in ["chegando", "mar"]:
		return
	var tobias = main.tobias
	tobias.global_position = tobias.global_position.lerp(_alvo, 1.0 - exp(-delta * 10.0))
	tobias.rotation.y = lerp_angle(tobias.rotation.y, float(tobias.get_meta("giro", 0.0)), 1.0 - exp(-delta * 10.0))


# ---------------------------------------------------------------- escolta e vendas

## A carroça do Tobias é pesada: sem um bicho domado puxando (alguém montado perto dele), ela anda
## uns 25% mais devagar e pode não chegar antes do anoitecer.
const PUXAR_RAIO := 10.0


func puxada() -> bool:
	for p in main.get_tree().get_nodes_in_group("players"):
		if p.montado and not p.dead and Util.flat_dist(p.global_position, main.tobias.global_position) < PUXAR_RAIO:
			return true
	return false


func fator_carga() -> float:
	return 1.0 if puxada() else 0.77


func comprar(who, i: int) -> void:
	if i < 0 or i >= ofertas.size():
		return
	var o: Dictionary = ofertas[i]
	if _ja_tem(who, o):
		main.hud.toast("Você já tem: %s." % nome_oferta(o))
		return
	if not Game.pay_cost(o["custo"]):
		main.hud.toast("Falta material.")
		return
	match String(o["tipo"]):
		"arma":
			Game.unlocks["arma:" + o["id"]] = true
			who.equipar(o["id"])
		"armadura":
			who.armor_id = o["id"]
			who.apply_loadout()
		"sino":
			main.bell.heal(200.0)
		"receita":
			Game.unlocks["receita:" + String(o["id"])] = true
	ofertas.remove_at(i)
	Fx.play("forja")
	main.hud.toast("Você comprou: %s." % nome_oferta(o))
	main._open_caravan(false)


func _ja_tem(who, o: Dictionary) -> bool:
	match String(o["tipo"]):
		"arma":
			return who.weapon_id == o["id"] or who.arma_b == o["id"] or Game.unlocks.has("arma:" + String(o["id"]))
		"armadura":
			return who.armor_id == o["id"]
	return false


func nome_oferta(o: Dictionary) -> String:
	match String(o["tipo"]):
		"receita":
			var t: Dictionary = Game.WEAPONS.get(o["id"], Game.ARMORS.get(o["id"], {"nome": o["id"]}))
			return "Receita: %s (%s)" % [t["nome"], "para o Ivo" if Game.WEAPONS.has(o["id"]) else "para a Nena"]
		"arma":
			return Game.WEAPONS[o["id"]]["nome"]
		"armadura":
			return Game.ARMORS[o["id"]]["nome"]
	return String(o.get("nome", o["id"]))
