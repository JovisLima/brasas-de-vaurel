## Pets e montarias (bicho.ESPECIES): vivem nas regiões de fora.
## Fale com um (F) e ofereça um petisco do estoque: companheiro já fica; montaria ainda tem de ser domada
## na sela (doma.gd). Cada jogador anda com uma montaria e um companheiro por vez; F monta e desmonta.
## A montaria domada fica na conta (Save.account "montarias"; "montaria" = a que está com ele) e volta sozinha em toda
## temporada; as outras descansam no estábulo. Montar e usar a bolsa dela (Game.alforjes) só a partir do nível da
## espécie (bicho.ESPECIES "nivel") na temporada. O companheiro é só da temporada.
## O anfitrião decide; o convidado recebe a lista, manda a conta dele ("montarias_conta") e guarda o que ganhou.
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
## Depois que alguém leva uma montaria do mapa, outra da mesma espécie aparece no lugar (s), para quem ainda não tem.
const RENASCE := 180.0
## Topo das barras na ficha do estábulo: a mais rápida (%) e a que mais carrega (espaços).
const MAIS_RAPIDA := 80.0
const MAIOR_BOLSA := 12.0

var main
## Convidado: bichos que chegam pela rede (id do anfitrião → nó).
var rede := {}
var _checar := 0.0
## Anfitrião: a conta de cada convidado (peer → {"tem": [espécies], "ativa": espécie}). A de quem está neste computador
## sai direto do Save.
var contas := {}
## Montarias que o jogador já usava numa temporada salva antes de existir o nível mínimo: nela, seguem liberadas.
var livres := {}
## Montarias que vão reaparecer no mapa: [espécie, lugar, quanto falta (s)].
var _renascem: Array = []
## peer → a montaria que ele ainda não pode montar (para avisar quando o nível chegar).
var _esperando := {}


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


## `peer` está numa montaria que não toca o chão (sem pegadas nem passos)?
func voando(peer: int) -> bool:
	var b = debaixo_de(peer)
	return b != null and bool(BichoScript.ESPECIES[b.especie].get("voo", false))


## A carga que a sela dele leva atrás do cavaleiro (ver "rolo" em bicho.ESPECIES), para a capa cair por cima.
func rolo_da_sela(peer: int) -> Vector4:
	var b = debaixo_de(peer)
	return BichoScript.ESPECIES[b.especie].get("rolo", Vector4.ZERO) if b != null else Vector4.ZERO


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


# ---- conta, nível e bolsa

static func especie_de_montaria(esp: String) -> bool:
	return BichoScript.ESPECIES.has(esp) and bool(BichoScript.ESPECIES[esp]["montaria"])


## As montarias guardadas na conta deste computador, sem repetir e sem nome desconhecido.
static func da_conta() -> Array:
	return _limpa(Save.account.get("montarias", []))


## A que está com o jogador ("" = todas no estábulo).
static func ativa_da_conta() -> String:
	var a := String(Save.account.get("montaria", ""))
	return a if da_conta().has(a) else ""


static func _limpa(l: Array) -> Array:
	var r: Array = []
	for x in l:
		if x is String and especie_de_montaria(x) and not r.has(x):
			r.append(x)
	return r


## Guarda a montaria na conta deste computador, já como a que está com o jogador.
func ganhar(esp: String) -> void:
	if not especie_de_montaria(esp):
		return
	var l := da_conta()
	if not l.has(esp):
		l.append(esp)
	Save.account["montarias"] = l
	ativar(esp)
	if BichoScript.ESPECIES[esp].has("de_pet") and main != null and main.player != null:
		main.hud.show_message("Prova vencida! %s agora também é sua montaria, para sempre.\nNo estábulo você escolhe: levar o pequeno ou montar o grande." % BichoScript.ESPECIES[esp]["nome"], 8.0)
		Fx.play("sino", -2.0, 0.0)


## Troca qual montaria da conta está com o jogador ("" = nenhuma).
func ativar(esp: String) -> void:
	Save.account["montaria"] = esp if da_conta().has(esp) else ""
	Save.save_account()


## Anfitrião: o convidado `peer` disse o que tem na conta.
func receber_conta(peer: int, tem: Array, ativa: String) -> void:
	var l := _limpa(tem)
	contas[peer] = {"tem": l, "ativa": ativa if l.has(ativa) else ""}


func conta_de(peer: int) -> Dictionary:
	if peer == Rede.meu_id():
		return {"tem": da_conta(), "ativa": ativa_da_conta()}
	return contas.get(peer, {"tem": [], "ativa": ""})


## A montaria `esp` entra na conta de `who` e passa a ser a que está com ele.
func na_conta(who, esp: String) -> void:
	if who.peer_id == Rede.meu_id():
		ganhar(esp)
		return
	var c := conta_de(who.peer_id)
	var tem: Array = c["tem"].duplicate()
	if not tem.has(esp):
		tem.append(esp)
	contas[who.peer_id] = {"tem": tem, "ativa": esp}
	if Rede.host():
		Rede.sinal.rpc_id(who.peer_id, "montaria", who.peer_id, [esp])


func _ativar_de(who, esp: String) -> void:
	if who.peer_id == Rede.meu_id():
		ativar(esp)
		return
	contas[who.peer_id] = {"tem": conta_de(who.peer_id)["tem"], "ativa": esp}
	if Rede.host():
		Rede.sinal.rpc_id(who.peer_id, "montaria_ativa", who.peer_id, [esp])


static func nivel_de(esp: String) -> int:
	return int(BichoScript.ESPECIES[esp].get("nivel", 1))


static func espacos_de(esp: String) -> int:
	return int(BichoScript.ESPECIES[esp].get("bolsa", 0))


## `who` já pode montar (e usar a bolsa de) um bicho desta espécie nesta temporada?
func pode_usar(who, esp: String) -> bool:
	return who.nivel >= nivel_de(esp) or Array(livres.get(who.peer_id, [])).has(esp) or bool(Game.settings.get("tudo_liberado", false))


## Avisa só o jogador `who` (o convidado recebe na tela dele).
func avisar(who, txt: String) -> void:
	if who == main.player or main.ator_rede == who:
		main.hud.toast(txt)
	else:
		main._como(who.peer_id, main.hud.toast.bind(txt))


## A montaria `esp` da conta de `who` aparece ao lado dele.
func chamar(who, esp: String) -> Node3D:
	var b = criar(esp, who.global_position + Vector3(1.6, 0, 1.0))
	b.dono = who.peer_id
	Bichos.montaria_chega(main, b.global_position, esp)
	_espacos(who)
	return b


## A montaria volta para o estábulo: sai do mapa, mas continua na conta.
func recolher(b) -> void:
	var p = main.jogador_por_peer(b.dono)
	if b.montado and p != null and is_instance_valid(p):
		desmontar(p)
	b.dono = 0
	b.remove_from_group("bichos")
	Bichos.montaria_vai(main, b.global_position, b.especie)
	b.queue_free()


## `who` troca de montaria (`esp` da conta dele, ou "" = manda a de agora para o estábulo). Quem estava montado continua
## montado, na nova. `mesmo_assim`: não recusa por causa da carga (o jogo é que está trocando, não ele).
func trocar(who, esp: String, mesmo_assim := false) -> void:
	if who.dead or (esp != "" and not conta_de(who.peer_id)["tem"].has(esp)):
		return
	var b = debaixo_de(who.peer_id)
	if b != null and b.domando != 0:
		return
	if not mesmo_assim and (b == null or b.especie != esp):
		var nao := _por_que_nao(who, esp)
		if nao != "":
			avisar(who, nao)
			return
	_ativar_de(who, esp)
	var em_cima := false
	if b != null:
		if b.especie == esp:
			return
		em_cima = b.montado
		recolher(b)
	_sobra_da_bolsa(who, _espacos_com(who, esp))
	if esp == "":
		_espacos(who)
		avisar(who, "Sua montaria foi descansar no estábulo. Chame de volta com {montar}.")
		return
	chamar(who, esp)
	if not pode_usar(who, esp):
		avisar(who, _falta_nivel(who, esp))
	elif em_cima:
		montar(who)
	else:
		avisar(who, "%s veio! Aperte {montar} para montar." % BichoScript.ESPECIES[esp]["nome"])


## Quantos quadradinhos `who` teria com a montaria `esp` ("" = sem nenhuma).
func _espacos_com(who, esp: String) -> int:
	return espacos_de(esp) if esp != "" and pode_usar(who, esp) else 0


func _na_vila(who) -> bool:
	return main.bau_vila != null and Util.flat_dist(who.global_position, main.bau_vila.global_position) < main.MURO_RAIO


## Nas Fendas e nas Arenas, debaixo do mapa, a montaria não chega.
func _embaixo(who) -> bool:
	return who.global_position.y < -100.0 or main.masmorra.dentro(who.global_position)


## O que impede `who` de trocar para `esp` agora ("" = nada). Longe do Baú da Vila, a carga tem de caber: nada se perde.
func _por_que_nao(who, esp: String) -> String:
	if _embaixo(who):
		return "Aqui embaixo a montaria não chega. Troque lá fora."
	if not _na_vila(who) and not Game.sobra_na_troca(who, _espacos_com(who, esp)).is_empty():
		return "A carga da montaria não cabe na nova bolsa nem na mochila. Gaste um pouco, ou troque dentro da vila."
	return ""


## A bolsa nova tem menos quadradinhos. Na vila, o que não coube vai para o Baú; longe dela, para a mochila e, sem lugar,
## para o chão.
func _sobra_da_bolsa(who, espacos: int) -> void:
	var na_vila := _na_vila(who)
	var no_chao := false
	var sobra := Game.tirar_sobra_do_alforje(who, espacos)
	if sobra.is_empty():
		return
	for k in sobra:
		var n := int(sobra[k])
		if na_vila:
			Game.add(k, n)
			continue
		var entra := mini(n, Game.cabe_na_mochila(who, k))
		if entra > 0:
			var m: Dictionary = Game.mochila(who)
			m[k] = int(m.get(k, 0)) + entra
		if n > entra:
			no_chao = true
			main.drops.largar(k, n - entra, who.global_position)
	Game.stock_changed.emit()
	if na_vila:
		avisar(who, "O que não coube na bolsa da montaria foi para o Baú da Vila.")
	else:
		avisar(who, "O que não coube na bolsa da montaria ficou no chão." if no_chao else "O que não coube na bolsa da montaria foi para a sua mochila.")


## Quantos quadradinhos a montaria de `who` dá agora.
func _espacos(who) -> void:
	var b = de(who.peer_id, true)
	var n := espacos_de(b.especie) if b != null and pode_usar(who, b.especie) else 0
	if n != Game.espacos_alforje(who):
		Game.alforje_espacos[who.peer_id] = n
		Game.stock_changed.emit()


func _falta_nivel(who, esp: String) -> String:
	return "Você monta no %s e usa a bolsa dele a partir do nível %d nesta temporada (está no %d)." % [BichoScript.ESPECIES[esp]["nome"], nivel_de(esp), who.nivel]


## Uma linha com o que a montaria faz: quanto corre, quanto leva e a partir de que nível.
static func resumo(esp: String) -> String:
	return "+%d%% de velocidade  ·  bolsa de %d espaços  ·  nível %d" % [_rapidez(esp), espacos_de(esp), nivel_de(esp)]


## Tecla de montar segurada, ou o botão do inventário: troca de montaria de qualquer lugar, a pé ou montado.
func pedir_troca(who) -> void:
	var b = debaixo_de(who.peer_id)
	if who.dead or b != null and b.domando != 0:
		return
	if conta_de(who.peer_id)["tem"].is_empty():
		avisar(who, "Você não tem montaria. Dome uma nas regiões de fora.")
	elif _embaixo(who):
		avisar(who, _por_que_nao(who, ""))
	else:
		abrir_estabulo(who)


## Estábulo, em vitrine: as montarias da conta (uma por vez anda com o jogador) e as que ainda faltam domar.
func abrir_estabulo(who) -> void:
	var tem: Array = conta_de(who.peer_id)["tem"]
	var b = de(who.peer_id, true)
	var atual: String = b.especie if b != null else ""
	var ops: Array = []
	for esp in tem:
		var o: Dictionary = main._cartao("%s\n%s" % [BichoScript.ESPECIES[esp]["nome"], resumo(esp)], true, trocar.bind(who, esp), "montaria_" + esp,
			{"nome": BichoScript.ESPECIES[esp]["nome"], "grupo": "Na sua conta", "verbo": "Chamar", "estado": "no estábulo", "ficha": _ficha(esp, atual)})
		if not pode_usar(who, esp):
			o["estado"] = "monta no nível %d" % nivel_de(esp)
			o["ficha"]["aviso"] = _falta_nivel(who, esp)
		if esp == atual:
			o.merge({"label": "Mandar para o estábulo", "verbo": "Mandar para o estábulo", "estado": "com você", "selo": "uso", "foco": true, "action": trocar.bind(who, "")}, true)
		var nao := _por_que_nao(who, "" if esp == atual else esp)
		if nao != "":
			o["enabled"] = false
			o["ficha"]["aviso"] = nao
		ops.append(o)
	for esp in BichoScript.ESPECIES:
		var info: Dictionary = BichoScript.ESPECIES[esp]
		if not info["montaria"] or tem.has(esp):
			continue
		var f := _ficha(esp, atual)
		if info.has("de_pet"):
			f["texto"].append(["Para ganhar", info["de_pet"]])
		else:
			f["texto"].append(["Para domar", Game.cost_str(info["custo"])])
		if info.has("de_chefe"):
			f["nota"] = info["de_chefe"]
		ops.append(main._cartao(("%s (ainda não é montaria)" if info.has("de_pet") else "%s (ainda não domado)") % info["nome"], false, Callable(), "montaria_" + esp,
			{"nome": info["nome"], "grupo": "Pets que viram montaria" if info.has("de_pet") else "Ainda por domar", "grupo_nota": "na prova final deles" if info.has("de_pet") else "nas regiões de fora", "estado": "nível %d" % nivel_de(esp), "ficha": f}))
	ops.append(main._opt("Fechar", true, Callable()))
	main.menu.open("Suas montarias", "Elas ficam na sua conta, em todas as temporadas. Uma por vez anda com você.", ops)


## Ficha da vitrine: o que `esp` faz, comparado com a montaria que está com o jogador (`atual`, ou "").
func _ficha(esp: String, atual: String) -> Dictionary:
	var info: Dictionary = BichoScript.ESPECIES[esp]
	var compara := atual != "" and atual != esp
	var f := {"titulo": info["nome"], "tipo": "Montaria  ·  a partir do nível %d" % nivel_de(esp), "visual": {"bicho": esp},
		"stats": [
			["Velocidade", _rapidez(esp), _rapidez(atual) if compara else null, false, "%", MAIS_RAPIDA],
			["Espaços da bolsa", espacos_de(esp), espacos_de(atual) if compara else null, false, "", MAIOR_BOLSA],
		],
		"texto": [["Como é", info["desc"]]]}
	if compara:
		f["compara"] = BichoScript.ESPECIES[atual]["nome"]
	return f


## Quanto `esp` corre a mais que o jogador a pé, em %.
static func _rapidez(esp: String) -> int:
	return roundi((float(BichoScript.ESPECIES[esp]["vel"]) - 1.0) * 100.0)


## Tecla F perto de um bicho.
func interagir(who, b) -> void:
	var peer: int = who.peer_id
	var info: Dictionary = BichoScript.ESPECIES[b.especie]
	if b.domando != 0:
		return
	if b.selvagem():
		var custo: Dictionary = info["custo"]
		if b.e_montaria() and conta_de(peer)["tem"].has(b.especie):
			var minha = de(peer, true)
			var aqui: bool = minha != null and minha.especie == b.especie
			main.menu.open(b.nome() + " selvagem", "%s\n\nVocê já tem um na sua conta. Deixe este para quem ainda não tem." % info["desc"], [
				main._opt("Chamar o meu %s" % b.nome(), not aqui, trocar.bind(who, b.especie), Color(0.6, 1.0, 0.6)),
				main._opt("Deixar em paz", true, Callable()),
			])
			return
		var comeu: bool = b.petiscos.has(peer)
		var txt := "%s\n\nOfereça um petisco (%s) para domá-lo." % [info["desc"], Game.cost_str(custo)]
		if comeu:
			txt = "%s\n\nEle já comeu o seu petisco: é só tentar de novo." % info["desc"]
		if b.e_montaria():
			txt += "\n\nDomado, ele fica na sua conta para sempre.\n%s" % resumo(b.especie)
			if info.has("de_chefe") and not comeu:
				txt += "\n" + String(info["de_chefe"])
			if not pode_usar(who, b.especie):
				txt += "\nPode domar agora: a sela e a bolsa se abrem quando você chegar ao nível %d." % nivel_de(b.especie)
		if b.e_montaria():
			txt += "\nEle vai corcovear: equilibre-se contra a seta e aperte {interact} quando ele empinar."
		var antigo = de(peer, b.e_montaria())
		if antigo != null:
			txt += ("\nSeu %s vai descansar no estábulo." if b.e_montaria() else "\nSeu %s atual volta para a natureza.") % antigo.nome()
		main.menu.open(b.nome() + " selvagem", txt, [
			main._opt("Domar (já comeu)" if comeu else "Domar (%s)" % Game.cost_str(custo), comeu or Game.can_pay(custo), domar.bind(who, b), Color(0.6, 1.0, 0.6)),
			main._opt("Deixar em paz", true, Callable()),
		])
	elif b.dono == peer:
		var ops: Array = []
		if b.e_montaria():
			ops.append(main._opt("Desmontar" if b.montado else "Montar ({montar})", b.montado or pode_usar(who, b.especie), alternar.bind(who)))
			ops.append(main._opt("Trocar de montaria", true, abrir_estabulo.bind(who)))
			ops.append(main._opt("Mandar para o estábulo", true, trocar.bind(who, "")))
		else:
			ops.append(main._opt("Soltar na natureza", true, soltar.bind(b)))
		ops.append(main._opt("Fechar", true, Callable()))
		var texto := String(info["desc"])
		if b.e_montaria():
			texto += "\n\n" + (resumo(b.especie) if pode_usar(who, b.especie) else _falta_nivel(who, b.especie))
		main.menu.open(b.nome(), texto, ops)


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
	if antigo != null and antigo != b:
		if b.e_montaria():
			recolher(antigo)
		else:
			soltar(antigo)
	b.dono = who.peer_id
	b.petiscos.clear()
	Fx.play("bau")
	Bichos.domou(main, b.global_position, b.especie)
	if not b.e_montaria():
		main.hud.toast("O %s agora segue você e cura quem cuida dele." % b.nome() if b.especie == "cogumelo" else "%s agora segue você!" % b.nome())
		return
	_renascem.append([b.especie, b.casa, RENASCE])
	na_conta(who, b.especie)
	_sobra_da_bolsa(who, espacos_de(b.especie) if pode_usar(who, b.especie) else 0)
	_espacos(who)
	if pode_usar(who, b.especie):
		main.hud.toast("O %s é seu para sempre! Aperte {montar} para montar e desmontar; segure para trocar de montaria. A bolsa dele leva %d tipos de material." % [b.nome(), espacos_de(b.especie)], 5.0)
		return
	desmontar(who)
	main.hud.toast("O %s é seu para sempre! %s" % [b.nome(), _falta_nivel(who, b.especie)], 6.0)


func soltar(b, avisar: bool = true) -> void:
	if not is_instance_valid(b):
		return
	if not b.e_montaria():
		main.pets.encerrar(b.dono, "bicho")
		b.visible = true
	if b.montado:
		var p = main.jogador_por_peer(b.dono)
		b.montado = false
		if p != null and is_instance_valid(p):
			p.set_montado(false)
	b.dono = 0
	b.casa = b.global_position if main.plateau_at(b.global_position) != null else Vector3(4, 0, 12)
	if avisar:
		main.hud.toast("O %s voltou a ser selvagem." % b.nome())


## Toque na tecla de montar: monta ou desmonta (segurar abre a troca: pedir_troca).
func alternar(who) -> void:
	if debaixo_de(who.peer_id) != null and debaixo_de(who.peer_id).domando != 0:
		return
	var b = de(who.peer_id, true)
	if b == null:
		if conta_de(who.peer_id)["tem"].is_empty():
			main.hud.toast("Você não tem montaria. Dome uma nas regiões de fora.")
		else:
			abrir_estabulo(who)
		return
	if b.montado:
		desmontar(who)
	else:
		montar(who)


func montar(who) -> void:
	var b = de(who.peer_id, true)
	if b == null or b.montado or who.dead:
		return
	if not pode_usar(who, b.especie):
		avisar(who, _falta_nivel(who, b.especie))
		if conta_de(who.peer_id)["tem"].any(func(e): return pode_usar(who, e)):
			pedir_troca(who)  # outra da conta dele já serve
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
	_cuidar(2.0 - _checar)
	_checar = 2.0
	# a névoa que sobe leva os bichos selvagens das regiões engolidas
	for b in lista():
		if b.selvagem() and b.domando == 0 and main.na_nevoa(b.casa):
			Bichos.nevoa_leva(main, b.global_position)
			b.queue_free()


## De tempos em tempos: a montaria de cada um vem da conta, a bolsa dela se abre com o nível, e as levadas reaparecem.
func _cuidar(passou: float) -> void:
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or main.masmorra.dentro(p.global_position):
			continue
		var b = de(p.peer_id, true)
		var ativa: String = conta_de(p.peer_id)["ativa"]
		if b == null and ativa != "" and debaixo_de(p.peer_id) == null:
			b = chamar(p, ativa)
		_espacos(p)
		if b == null:
			continue
		if not pode_usar(p, b.especie):
			_esperando[p.peer_id] = b.especie
		elif _esperando.get(p.peer_id, "") == b.especie:
			_esperando.erase(p.peer_id)
			avisar(p, "Nível %d: agora você monta no %s ({montar}) e usa a bolsa dele!" % [p.nivel, b.nome()])
	for r in _renascem.duplicate():
		r[2] -= passou
		if r[2] <= 0.0:
			_renascem.erase(r)
			if not main.na_nevoa(r[1]):
				criar(r[0], Vector3(r[1].x, main.altura(r[1]), r[1].z)).casa = r[1]


# ---- rede

func foto() -> Array:
	var l: Array = []
	for b in lista():
		l.append([b.get_instance_id(), b.especie, b.global_position, b.visual.rotation.y, b.dono, b.montado, b.domando, b.domando_n])
	return l


## Temporada salva: o companheiro volta com o dono, sem domar de novo. A montaria vem da conta.
func para_salvar(peer: int = 1) -> Array:
	return lista().filter(func(b): return b.dono == peer and not b.e_montaria()).map(func(b): return b.especie)


## Montaria nesta lista só vem de salvamento antigo, de antes de ela ficar na conta: entra na conta de `p` agora e
## continua liberada nesta temporada, mesmo abaixo do nível.
func carregar_salvos(especies: Array, p = null) -> void:
	if p == null:
		p = main.player
	for esp in especies:
		if not BichoScript.ESPECIES.has(esp):
			continue
		if especie_de_montaria(esp):
			livres[p.peer_id] = Array(livres.get(p.peer_id, [])) + [esp]
			na_conta(p, esp)
			var atual = de(p.peer_id, true)
			if atual == null or atual.especie != esp:
				if atual != null:
					recolher(atual)
				chamar(p, esp)
			continue
		# um dos selvagens vira o dele, para o mapa não ganhar bicho a mais
		var soltos := lista().filter(func(b): return b.especie == esp and b.selvagem())
		var b = soltos[0] if not soltos.is_empty() else criar(esp, p.global_position)
		b.dono = p.peer_id
		b.global_position = p.global_position + Vector3(1.6, 0, 1.0)


## O jogador `peer` saiu da partida: a montaria vai com ele, o companheiro volta a ser selvagem.
func saiu(peer: int) -> void:
	for b in lista():
		if b.dono == peer:
			if b.e_montaria():
				recolher(b)
			else:
				soltar(b, false)
	contas.erase(peer)
	livres.erase(peer)
	_esperando.erase(peer)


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
