## Caravana do Sal com escolta: nos dias de caravana, Tobias Quatro-Pés surge numa região de fora
## e caminha até a vila pelas trilhas. Enfumados tentam emboscá-lo no caminho; se ele chegar, abre as
## trocas e vende itens raros. Se cair, foge de volta para a névoa e não há caravana nesse dia.
## Quem simula é o anfitrião (ou o jogo solo); o convidado só recebe posição, vida e estado.
extends Node

const Util = preload("res://scripts/util.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")

## Ensaio de balanceamento (21/12): a pé ela nunca chegava (1,3 m/s, ~255 m, emboscadas). Agora 2,0 m/s a pé
## e mais vida; montado continua o dobro do normal.
const VIDA := 450.0
const VELOCIDADE := 2.6
## Tobias para e se encolhe quando há Enfumado a menos disto.
const MEDO := 3.0
## Segundos que Tobias aceita ficar encolhido antes de seguir mesmo com monstro por perto.
const ESPERA_MAX := 10.0
var _espera := 0.0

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
## longe (sem caravana), caminho (escolta), chegou, fugiu.
var estado := "longe"
var vida := VIDA
var rota: Array = []
var regiao := ""
var dia_iniciado := -1
var ofertas: Array = []
var _segunda_onda := false
## Quantos pontos faltam na rota quando vem a segunda emboscada (na trilha, saindo da região).
var _emboscada_em := 3


func a_caminho() -> bool:
	return estado == "caminho"


## Começa a viagem de hoje (uma vez por dia).
func iniciar() -> void:
	if dia_iniciado == main.day:
		return
	dia_iniciado = main.day
	_espera = 0.0
	var areas: Array = []
	for i in main.AREAS.size():
		var r: Dictionary = main.regioes[i]
		if not main.na_nevoa(r["centro"]):
			areas.append(r)
	var tobias = main.tobias
	main.contract_done = false
	ofertas = []
	if areas.is_empty():
		# a névoa engoliu tudo lá fora: Tobias chega direto pela vila
		_chegar()
		return
	var area: Dictionary = areas[main.rng.randi() % areas.size()]
	var ca: Vector3 = area["centro"]
	var dir: Vector3 = area["dir"]
	regiao = area["nome"]
	rota = [
		ca,
		ca - dir * (main.OUTER_RADIUS - 3.0),
		dir * (main.PLATEAU_RADIUS - 3.0),
	] + _volta(dir) + [destino()]
	_emboscada_em = rota.size() - 2
	estado = "caminho"
	vida = VIDA
	tobias.health = vida
	_segunda_onda = false
	tobias.visible = true
	tobias.get_child(0).disabled = false
	tobias.global_position = ca + dir * (main.OUTER_RADIUS - 6.0)
	tobias.global_position.y = main.altura(tobias.global_position)
	_emboscada(tobias.global_position, 2 + main.day / 4)
	main.aviso_para_todos("A Caravana do Sal vem de %s, a %s.\nEscolte o Tobias até a vila: os Enfumados querem o sal dele!\nA carroça é pesada: vá montado (%s) que o bicho puxa e ela anda mais depressa." % [regiao, main.rumo(Vector3.ZERO, ca), Game.tecla("montar")], true)


## Onde Tobias monta a banca na vila.
func destino() -> Vector3:
	var a := deg_to_rad(45.0)
	return Vector3(cos(a), 0, sin(a)) * (main.PLATEAU_RADIUS - 6.0) + Vector3(2.5, 0, -2.5)


## Do portão por onde ele vem até o lugar da banca, por fora da muralha, pelo lado mais curto e longe das árvores
## (antes ele cortava caminho pelo meio da vila, através do portão, das casas e do sino).
func _volta(dir: Vector3) -> Array:
	var fim := destino()
	var de := atan2(dir.z, dir.x)
	var falta := angle_difference(de, atan2(fim.z, fim.x))
	var arvores: Array = main.get_tree().get_nodes_in_group("recursos").filter(func(r): return Util.flat_dist(r.global_position, Vector3.ZERO) < main.PLATEAU_RADIUS)
	var l: Array = []
	var raio: float = main.PLATEAU_RADIUS - 5.0
	var n := int(absf(falta) / deg_to_rad(9.0))
	for k in range(1, n):
		var fora := Vector3(cos(de + falta * k / n), 0, sin(de + falta * k / n))
		var nota := -INF
		var melhor := raio
		for r in [main.MURO_RAIO + 4.5, main.MURO_RAIO + 6.0, main.MURO_RAIO + 7.5, main.MURO_RAIO + 9.0]:
			var folga := 2.5
			for t in arvores:
				folga = minf(folga, Util.flat_dist(t.global_position, fora * r))
			if folga - absf(r - raio) * 0.2 > nota:
				nota = folga - absf(r - raio) * 0.2
				melhor = r
		raio = melhor
		l.append(fora * raio)
	return l


## Para o salvamento: a viagem de hoje, para "Continuar" não recomeçar a escolta nem repor as ofertas.
func para_salvar() -> Dictionary:
	return {"estado": estado, "dia": dia_iniciado, "vida": vida, "regiao": regiao, "rota": rota.duplicate(),
		"emboscada_em": _emboscada_em, "segunda_onda": _segunda_onda, "ofertas": ofertas.duplicate(true),
		"pos": main.tobias.global_position, "contrato": main.contract_done}


func restaurar(d: Dictionary) -> void:
	estado = String(d.get("estado", "longe"))
	dia_iniciado = int(d.get("dia", -1))
	vida = float(d.get("vida", VIDA))
	regiao = String(d.get("regiao", ""))
	rota = Array(d.get("rota", []))
	_emboscada_em = int(d.get("emboscada_em", 3))
	_segunda_onda = bool(d.get("segunda_onda", false))
	ofertas = Array(d.get("ofertas", []))
	main.contract_done = bool(d.get("contrato", false))
	var aqui: bool = estado in ["caminho", "chegou"]
	main.tobias.health = vida
	main.tobias.visible = aqui
	main.tobias.get_child(0).disabled = not aqui
	if aqui:
		main.tobias.global_position = d.get("pos", destino())


func parar() -> void:
	estado = "longe"
	rota = []
	main.tobias.visible = false
	main.tobias.get_child(0).disabled = true


func _emboscada(perto: Vector3, n: int) -> void:
	for i in n:
		var a: float = main.rng.randf() * TAU
		var pos: Vector3 = perto + Vector3(cos(a), 0, sin(a)) * main.rng.randf_range(7.0, 10.0)
		if main.plateau_at(pos) == null:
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
		estado = "fugiu"
		main.tobias.visible = false
		main.tobias.get_child(0).disabled = true
		Festa.levado(main, main.tobias.global_position, 1.8)
		main.aviso_para_todos("Tobias largou a carga e fugiu de volta para a névoa.\nSem Caravana do Sal hoje.", false)


func _chegar() -> void:
	estado = "chegou"
	rota = []
	var tobias = main.tobias
	tobias.visible = true
	tobias.get_child(0).disabled = false
	tobias.global_position = destino()
	# arma que o grupo já tem não entra no sorteio
	var lista := RAROS.filter(func(r): return r["tipo"] != "arma" or not Game.unlocks.has("arma:" + String(r["id"])))
	lista.shuffle()
	ofertas = lista.slice(0, 2)
	# receita de uma rara que o grupo ainda não sabe fazer (só a Caravana traz)
	for rid in RECEITAS:
		if not Game.unlocks.has("receita:" + rid):
			ofertas.append({"tipo": "receita", "id": rid, "custo": {"sal": 4, "brasa": 4}})
			break
	if estado == "chegou" and main.state == "playing":
		main.progressao.dar_xp_todos(main.ProgressaoScript.XP["caravana"])
	Fx.play("bau")
	Festa.chegada(main, tobias.global_position, Color(0.8, 0.9, 1.0))
	main.aviso_para_todos("A Caravana do Sal chegou à vila!\nTobias trouxe itens raros para vender.", true)


func _process(delta: float) -> void:
	if main == null or Rede.cliente() or not a_caminho():
		return
	var tobias = main.tobias
	# com Enfumado por perto, Tobias se encolhe e espera a escolta. Bichos do mapa e guardas dos
	# acampamentos não contam, e depois de ESPERA_MAX segundos encolhido ele cria coragem e segue
	# (no ensaio com bots, 21/12, a Caravana ficava parada até a noite e fugia)
	if _espera < ESPERA_MAX:
		for e in main.get_tree().get_nodes_in_group("enemies"):
			if e.bicho == "" and not e.is_guard and Util.flat_dist(e.global_position, tobias.global_position) < MEDO:
				_espera += delta
				return
	_espera = 0.0 if _espera < ESPERA_MAX else _espera
	if rota.is_empty():
		_chegar()
		return
	var alvo: Vector3 = rota[0]
	var para: Vector3 = alvo - tobias.global_position
	para.y = 0.0
	if para.length() < 0.6:
		rota.pop_front()
		if rota.size() == _emboscada_em and not _segunda_onda:
			# segunda emboscada na trilha
			_segunda_onda = true
			_emboscada(tobias.global_position + para.normalized() * 12.0, 1 + main.day / 5)
		return
	# em volta da muralha ele aperta o passo: já está à vista dos vigias
	var pressa := 1.6 if Util.flat_dist(tobias.global_position, Vector3.ZERO) < main.PLATEAU_RADIUS - 2.5 else 1.0
	var passo: Vector3 = para.normalized() * minf(VELOCIDADE * fator_carga() * pressa * delta, para.length())
	tobias.global_position += passo
	tobias.global_position.y = main.altura(tobias.global_position)
	tobias.rotation.y = Util.yaw_for(para.normalized())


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
			Game.unlocks["arma:" + who.weapon_id] = true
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
			return "Receita: %s (para o %s)" % [t["nome"], "Ivo" if Game.WEAPONS.has(o["id"]) else "Nena"]
		"arma":
			return Game.WEAPONS[o["id"]]["nome"]
		"armadura":
			return Game.ARMORS[o["id"]]["nome"]
	return String(o.get("nome", o["id"]))
