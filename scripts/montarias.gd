## Pets e montarias (bicho.ESPECIES): vivem nas regiões de fora.
## Fale com um (F) e ofereça um petisco do estoque: companheiro já fica; montaria ainda tem de ser domada
## na sela (doma.gd). Cada jogador tem no máximo uma montaria e um companheiro; F monta e desmonta.
## O anfitrião decide; o convidado recebe a lista.
extends Node

const Util = preload("res://scripts/util.gd")
const BichoScript = preload("res://scripts/bicho.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")

## Quantos de cada espécie em cada região de fora.
const POR_CHAPADA := {"brasalisco": 1, "cogumelo": 1}
## As outras espécies só em algumas regiões (índice em main.regioes: 0–3 as áreas, 4–7 os ninhos).
const POR_REGIAO := {
	0: ["corcel", "fiapo"], 1: ["eremita"], 2: ["tartaruga", "eremita"], 3: ["corcel", "fiapo"],
	4: ["draco"], 5: ["draco"], 6: ["fiapo"], 7: ["tartaruga", "eremita"],
}
## Distância máxima para chamar a montaria com F.
const ALCANCE_CHAMADO := 30.0
## Uma tentativa de domar nunca passa disto (s), mesmo que o convidado suma no meio.
const DOMA_LIMITE := 120.0
## Com monstro a esta distância (m) a doma não começa: na sela o jogador não tem como se defender.
const PERIGO := 12.0

var main
## Convidado: bichos que chegam pela rede (id do anfitrião → nó).
var rede := {}
var _checar := 0.0


func lista() -> Array:
	return get_tree().get_nodes_in_group("bichos")


## Anfitrião ou solo: espalha os bichos selvagens pelas quatro regiões de fora.
func povoar() -> void:
	for i in main.AREAS.size():
		var r: Dictionary = main.regioes[i]
		var centro: Vector3 = r["centro"]
		var k := 0
		for esp in POR_CHAPADA:
			for n in int(POR_CHAPADA[esp]):
				var a := deg_to_rad(float(main.AREAS[i]["angulo"])) + PI * 0.5 + k * 1.9
				var pos := centro + Vector3(cos(a), 0, sin(a)) * (9.0 + 3.0 * k)
				criar(esp, pos)
				k += 1
	for i in POR_REGIAO:
		var centro: Vector3 = main.regioes[i]["centro"]
		var k := 0
		for esp in POR_REGIAO[i]:
			# do lado oposto ao dos Brasaliscos, em chão firme
			var a0 := randf() * TAU
			var pos := centro
			for t in 12:
				var a := a0 + t * TAU / 12.0
				pos = centro + Vector3(cos(a), 0, sin(a)) * (16.0 + 4.0 * k)
				if not main.em_lago(pos, 2.0) and not main.relevo.no_mar(pos, 6.0) and main.relevo.inclinacao(pos) < 0.3:
					break
			# y = 0: quem sobe tudo para o relevo é o main, no fim da montagem do mapa
			criar(esp, pos)
			k += 1


func criar(esp: String, pos: Vector3) -> Node3D:
	var b = BichoScript.new()
	b.main = main
	b.especie = esp
	b.casa = pos
	main.add_child(b)
	b.global_position = pos
	return b


## Dado da montaria em que o jogador `peer` está ("sela", "vel", "casco"), ou `padrao` se não achar.
func dado_da_montaria(peer: int, chave: String, padrao: float) -> float:
	var b = debaixo_de(peer)
	return float(BichoScript.ESPECIES[b.especie].get(chave, padrao)) if b != null else padrao


## Onde ficam os pés do jogador `peer` na montaria em que ele está (ver "pernas" em bicho.ESPECIES).
func pernas_na_sela(peer: int) -> Vector3:
	var b = debaixo_de(peer)
	return BichoScript.ESPECIES[b.especie].get("pernas", Corpo.PERNAS_SELA) if b != null else Corpo.PERNAS_SELA


## Bicho do jogador `peer` (montaria ou companheiro), ou null.
func de(peer: int, montaria: bool) -> Node3D:
	for b in lista():
		if b.dono == peer and b.e_montaria() == montaria:
			return b
	return null


## Bicho em que o jogador `peer` está em cima agora: o que ele está domando, ou a montaria dele.
func debaixo_de(peer: int) -> Node3D:
	for b in lista():
		if b.domando == peer:
			return b
	return de(peer, true)


## Tecla F perto de um bicho.
func interagir(who, b) -> void:
	var peer: int = who.peer_id
	var info: Dictionary = BichoScript.ESPECIES[b.especie]
	if b.domando != 0:
		return
	if b.selvagem():
		var custo: Dictionary = info["custo"]
		var comeu: bool = b.petiscos.has(peer)
		var txt := "%s\n\nOfereça um petisco (%s) para domá-lo." % [info["desc"], Game.cost_str(custo)]
		if comeu:
			txt = "%s\n\nEle já comeu o seu petisco: é só tentar de novo." % info["desc"]
		if b.e_montaria():
			txt += "\nEle vai corcovear: equilibre-se contra a seta e aperte a tecla de interagir quando ele empinar."
		var antigo = de(peer, b.e_montaria())
		if antigo != null:
			txt += "\nSeu %s atual volta para a natureza." % antigo.nome()
		main.menu.open(b.nome() + " selvagem", txt, [
			main._opt("Domar (já comeu)" if comeu else "Domar (%s)" % Game.cost_str(custo), comeu or Game.can_pay(custo), domar.bind(who, b), Color(0.6, 1.0, 0.6)),
			main._opt("Deixar em paz", true, Callable()),
		])
	elif b.dono == peer:
		var ops: Array = []
		if b.e_montaria():
			ops.append(main._opt("Desmontar" if b.montado else "Montar (X)", true, alternar.bind(who)))
		ops.append(main._opt("Soltar na natureza", true, soltar.bind(b)))
		ops.append(main._opt("Fechar", true, Callable()))
		main.menu.open(b.nome(), info["desc"], ops)


## Dá o petisco. Companheiro já fica com o jogador; montaria começa a doma.
func domar(who, b) -> void:
	if not is_instance_valid(b) or not b.selvagem() or b.domando != 0 or who.dead:
		return
	if b.e_montaria() and perigo_perto(b.global_position):
		main.hud.toast("Há monstros por perto: ele está assustado. Derrote-os antes de domar.")
		return
	if not b.petiscos.has(who.peer_id):
		if not Game.pay_cost(BichoScript.ESPECIES[b.especie]["custo"]):
			main.hud.toast("Falta material para o petisco.")
			return
		b.petiscos[who.peer_id] = true
	if not b.e_montaria():
		ficar_com(who, b)
		return
	if who.montado:
		desmontar(who)
	b.domando = who.peer_id
	b.domando_n += 1
	b.domando_t = 0.0
	b.montado = true
	who.set_montado(true)
	# no convidado começa quando a fotografia chega (aplicar_rede)
	if who == main.player:
		main.doma.comecar(b)


func perigo_perto(pos: Vector3) -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion() and e.health > 0.0 and e.bicho == "" and e.kind != "boneco" \
				and Util.flat_dist(e.global_position, pos) < PERIGO:
			return true
	return false


## Acabou a doma número `n` de `who` (null = saiu da partida). Se conseguiu, já fica montado no bicho.
func fim_da_doma(who, n: int, conseguiu: bool, b = null) -> void:
	if b == null:
		b = debaixo_de(who.peer_id)
	if b == null or b.domando == 0 or b.domando_n != n or (who != null and b.domando != who.peer_id):
		return
	b.domando = 0
	if conseguiu:
		ficar_com(who, b)
		return
	b.montado = false
	if main.plateau_at(b.global_position) != null:
		b.casa = b.global_position
	if who != null:
		who.set_montado(false)


func ficar_com(who, b) -> void:
	var antigo = de(who.peer_id, b.e_montaria())
	if antigo != null:
		soltar(antigo)
	b.dono = who.peer_id
	b.petiscos.clear()
	Fx.play("bau")
	Bichos.domou(main, b.global_position, b.especie)
	if b.e_montaria():
		main.hud.toast("O %s agora é seu! Aperte %s para montar e desmontar." % [b.nome(), Game.tecla("montar")])
	else:
		main.hud.toast("O %s agora segue você e cura quem cuida dele." % b.nome() if b.especie == "cogumelo" else "%s agora segue você!" % b.nome())


func soltar(b, avisar: bool = true) -> void:
	if not is_instance_valid(b):
		return
	if b.montado:
		var p = main.jogador_por_peer(b.dono)
		b.montado = false
		if p != null and is_instance_valid(p):
			p.set_montado(false)
	b.dono = 0
	b.casa = b.global_position if main.plateau_at(b.global_position) != null else Vector3(4, 0, 12)
	if avisar:
		main.hud.toast("O %s voltou a ser selvagem." % b.nome())


## Tecla F: monta ou desmonta.
func alternar(who) -> void:
	if debaixo_de(who.peer_id) != null and debaixo_de(who.peer_id).domando != 0:
		return
	var b = de(who.peer_id, true)
	if b == null:
		main.hud.toast("Você não tem montaria. Dome uma nas regiões de fora.")
		return
	if b.montado:
		desmontar(who)
	else:
		montar(who)


func montar(who) -> void:
	var b = de(who.peer_id, true)
	if b == null or b.montado or who.dead:
		return
	if Util.flat_dist(b.global_position, who.global_position) > ALCANCE_CHAMADO:
		main.hud.toast("Seu %s está longe demais para ouvir o chamado." % b.nome())
		return
	if Util.flat_dist(b.global_position, who.global_position) > 3.0:
		Bichos.montaria_vai(main, b.global_position, b.especie)
	b.montado = true
	b.global_position = who.global_position
	who.set_montado(true)
	Bichos.montaria_chega(main, who.global_position, b.especie)


func desmontar(who) -> void:
	var b = de(who.peer_id, true)
	if b != null and b.montado:
		b.montado = false
		b.global_position = who.global_position + Vector3(1.2, 0, 0.6)
	who.set_montado(false)


func _process(delta: float) -> void:
	if main == null or Rede.cliente():
		return
	_checar -= delta
	if _checar > 0.0:
		return
	_checar = 2.0
	# a névoa que sobe leva os bichos selvagens das regiões engolidas
	for b in lista():
		if b.selvagem() and b.domando == 0 and main.na_nevoa(b.casa):
			Bichos.nevoa_leva(main, b.global_position)
			b.queue_free()


# ---- rede

func foto() -> Array:
	var l: Array = []
	for b in lista():
		l.append([b.get_instance_id(), b.especie, b.global_position, b.visual.rotation.y, b.dono, b.montado, b.domando, b.domando_n])
	return l


## Temporada salva: os bichos do anfitrião (ou solo) voltam com ele, sem domar de novo.
func para_salvar() -> Array:
	return lista().filter(func(b): return b.dono == 1).map(func(b): return b.especie)


func carregar_salvos(especies: Array, p = null) -> void:
	if p == null:
		p = main.player
	for esp in especies:
		if not BichoScript.ESPECIES.has(esp):
			continue
		# um dos selvagens vira o dele, para o mapa não ganhar bicho a mais
		var livres := lista().filter(func(b): return b.especie == esp and b.selvagem())
		var b = livres[0] if not livres.is_empty() else criar(esp, p.global_position)
		b.dono = p.peer_id
		b.global_position = p.global_position + Vector3(1.6, 0, 1.0)


func aplicar_rede(l: Array) -> void:
	var vistos := {}
	var montados := {}
	var comecou = null
	for d in l:
		var id := int(d[0])
		vistos[id] = true
		var b = rede.get(id)
		if b == null or not is_instance_valid(b):
			b = criar(String(d[1]), d[2])
			rede[id] = b
		b.set_meta("alvo", d[2])
		b.set_meta("giro", float(d[3]))
		b.dono = int(d[4])
		if bool(d[5]) and not b.montado:
			Bichos.montaria_chega(main, d[2], b.especie)
		b.montado = bool(d[5])
		b.domando = int(d[6])
		if b.montado:
			montados[b.cavaleiro()] = true
		if b.domando_n != int(d[7]):
			b.domando_n = int(d[7])
			if b.domando == Rede.meu_id():
				comecou = b
	for id in rede.keys():
		if not vistos.has(id):
			if is_instance_valid(rede[id]):
				if main.na_nevoa(rede[id].global_position):
					Bichos.nevoa_leva(main, rede[id].global_position)
				else:
					Bichos.montaria_vai(main, rede[id].global_position, rede[id].especie)
				rede[id].queue_free()
			rede.erase(id)
	var meu: int = Rede.meu_id()
	if bool(montados.get(meu, false)) != main.player.montado:
		main.player.set_montado(montados.has(meu))
	if comecou != null:
		main.doma.comecar(comecou)
	for id in main.remotos:
		var p = main.remotos[id]
		if is_instance_valid(p) and p.montado != montados.has(int(id)):
			p.set_montado(montados.has(int(id)))
