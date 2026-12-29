## O que os pets fazem pelo dono: a ordem Buscar e uma utilidade pequena de cada um. Pet é o mascote da conta (mascotes.gd)
## ou o companheiro domado na temporada (bicho.gd); quem tem os dois usa a utilidade dos dois. Nenhuma dá dano nem força, e
## no coop cada uma vale só para o dono.
##  - Buscar (tecla {buscar}, ou o botão do inventário): leva até BUSCAR_KG da mochila, do que mais pesa, ao Baú da Vila. Some
##    por BUSCAR_S; o material chega na metade do caminho. Uma viagem por vez, e fora ele não ajuda.
##  - Mascotes: Carapacinho segura o calor por FOLEGO s; Tecelãozinho clareia a noite (mascote_corpo.gd); Lodinha livra da lama
##    e da metade das lentidões (player.gd, mud.gd); Ecozinho aponta minério e cristal; Badalinho avisa de que lado vem a leva;
##    Ruininha leva ALIVIO_KG da mochila (Game.peso_leve); Silencinho aponta baús e segredos.
##  - Companheiros: Cogumelo-Lanterna cura e Fiapo recolhe o que caiu (bicho.gd); Casquinha acha o ponto de pesca e a pesca
##    fica mais fácil (pesca.gd).
## O anfitrião decide; o convidado recebe viagem e fôlego na foto do jogador (`foto`) e o aviso do Badalinho por sinal. O que é
## só mostrar (setas, luz) cada computador faz para o próprio jogador.
extends Node

const Util = preload("res://scripts/util.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const Mascotes = preload("res://scripts/mascotes.gd")

const BUSCAR_KG := 30.0
const BUSCAR_S := 60.0
## Nos primeiros segundos ele ainda é visto correndo para a vila.
const PARTE_S := 1.6

## Carapacinho: segundos de calor que ele segura; fora do calor voltam a FOLEGO_VOLTA por segundo.
const FOLEGO := 25.0
const FOLEGO_VOLTA := 0.5
## Lodinha: quanto da lentidão ainda pega (sem ela, o jogador perde metade da velocidade).
const LODO := 0.5
## Ruininha: quilos da mochila que ela carrega.
const ALIVIO_KG := 25.0
## Badalinho: a quantos segundos da próxima leva ele avisa, e quanto a marca fica no minimapa.
const AVISO_LEVA := 12.0
const MARCA_LEVA := 16.0
## Fiapo: vai buscar o que caiu até esta distância do dono.
const RECOLHE := 9.0
## Casquinha: a espera do peixe, a janela para puxar e a chance da enguia (sem ela, pesca.gd).
const PESCA_ESPERA := 0.6
const PESCA_JANELA := 1.6
const PESCA_ENGUIA := 0.35

## O que cada um aponta com uma seta: até `quantos` alvos, os mais perto, entre PERTO e `longe` metros.
const APONTA := {
	"eco": {"quantos": 2, "longe": 40.0},
	"silencio": {"quantos": 2, "longe": 80.0},
	"eremita": {"quantos": 1, "longe": 70.0},
}
const PERTO := 3.0
const COR_CASQUINHA := Color(0.45, 0.8, 1.0)
## Pedra destas terras solta o minério de lá (Game.MATERIAIS_BIOMA).
const TERRAS_DE_MINERIO := ["pedreira", "canion", "cinzas"]

var main
## Quem está viajando: peer -> {"resta": s, "qual": "mascote" ou "bicho", "carga": {material: quantidade}} (no convidado, sem a carga).
var viagens := {}
## Carapacinho: peer -> segundos de fôlego que sobram (sem entrada = cheio).
var folegos := {}
## O último aviso do Badalinho neste computador: {"pos": Vector3, "resta": s}.
var leva := {}
var _avisados := {}  # peer -> (dia, leva) do último aviso do Badalinho dele
var _setas := {}
var _alvos := {}
var _t := 0.0


# ---------------------------------------------------------------- quem é o pet de cada um

func _viajando(p, qual: String) -> bool:
	return String(viagens.get(p.peer_id, {}).get("qual", "")) == qual


## O mascote `id` está com `p` agora (e não foi levar nada ao Baú)?
func tem(p, id: String) -> bool:
	return p != null and p.mascote == id and not _viajando(p, "mascote")


## O companheiro domado da espécie `esp` está com `p` agora?
func tem_companheiro(p, esp: String) -> bool:
	if p == null or _viajando(p, "bicho"):
		return false
	var b = main.montarias.de(p.peer_id, false)
	return b != null and b.especie == esp


## Qual pet de `p` faz a viagem: o mascote ou, sem ele, o companheiro ("" = nenhum).
func quem_vai(p) -> String:
	if Mascotes.MASCOTES.has(p.mascote):
		return "mascote"
	return "bicho" if main.montarias.de(p.peer_id, false) != null else ""


func nome_do_pet(p, qual: String) -> String:
	if qual == "mascote" and Mascotes.MASCOTES.has(p.mascote):
		return Mascotes.MASCOTES[p.mascote]["nome"]
	var b = main.montarias.de(p.peer_id, false)
	return b.nome() if b != null else "Seu pet"


## Para quem desenha o pet: "" (com o dono), "parte" (correndo para a vila) ou "fora" (não aparece).
func estado(peer: int, qual: String) -> String:
	var v: Dictionary = viagens.get(peer, {})
	if v.is_empty() or v["qual"] != qual:
		return ""
	return "parte" if float(v["resta"]) > BUSCAR_S - PARTE_S else "fora"


## Segundos até o pet de `p` voltar (0 = está com ele).
func volta_em(p) -> float:
	return float(viagens.get(p.peer_id, {}).get("resta", 0.0))


# ---------------------------------------------------------------- Buscar

## Tecla ou botão do inventário, no jogador desta tela.
func pedir_buscar() -> void:
	if Rede.cliente():
		Rede.acao.rpc_id(1, "buscar", [])
	else:
		mandar(main.player)


## O que ele levaria agora: a pilha mais pesada da mochila primeiro e, com ela vazia, a bolsa da montaria. Só o que cabe no Baú.
func carga_de(p) -> Dictionary:
	var kg := BUSCAR_KG
	var r := {}
	var livres: int = Game.BAU_ESPACOS - Game.espacos_bau()
	for bolsa in [Game.mochila(p), Game.alforje(p)]:
		var ks: Array = bolsa.keys()
		ks.sort_custom(func(a, b): return Game.peso_de(a) * int(bolsa[a]) > Game.peso_de(b) * int(bolsa[b]))
		for k in ks:
			var n := mini(int(bolsa[k]), floori(kg / Game.peso_de(k)))
			if n <= 0:
				continue
			if int(Game.stock.get(k, 0)) <= 0 and not r.has(k):
				if livres <= 0:
					continue
				livres -= 1
			r[k] = int(r.get(k, 0)) + n
			kg -= n * Game.peso_de(k)
	return r


## Anfitrião ou solo: o pet de `who` sai com o que a mochila tem de mais pesado.
func mandar(who) -> void:
	if who.dead or main.state != "playing" or main.preparo:
		return
	var qual := quem_vai(who)
	if qual == "":
		main.hud.toast("Você ainda não tem um pet. Dome um companheiro nas regiões de fora: o Cogumelo-Lanterna só pede madeira e sal.")
		return
	var nome := nome_do_pet(who, qual)
	if viagens.has(who.peer_id):
		main.hud.toast("%s já foi ao Baú da Vila e volta em %d s." % [nome, ceili(volta_em(who))])
		return
	var carga := carga_de(who)
	if carga.is_empty():
		main.hud.toast("Não há nada na mochila para levar." if Game.carregado(who).is_empty() else "O Baú da Vila está cheio de tipos diferentes.")
		return
	for k in carga:
		var falta := int(carga[k])
		for bolsa in [Game.mochila(who), Game.alforje(who)]:
			falta -= Game._tirar(bolsa, k, falta)
	viagens[who.peer_id] = {"resta": BUSCAR_S, "qual": qual, "carga": carga}
	Game.stock_changed.emit()
	main.hud.toast("%s leva %s ao Baú da Vila e volta em %d s." % [nome, Game.cost_str(carga), int(BUSCAR_S)])


func _entregar(v: Dictionary) -> void:
	var carga: Dictionary = v.get("carga", {})
	v["carga"] = {}
	for k in carga:
		Game.add(String(k), int(carga[k]))


## Antes de salvar, tudo o que está a caminho entra no Baú: assim a viagem não precisa ir no salvamento.
func entregar_tudo() -> void:
	for id in viagens:
		_entregar(viagens[id])


## O jogador `peer` saiu, ou o companheiro dele foi solto (`qual`): a viagem acaba e o que ele levava fica no Baú.
func encerrar(peer: int, qual: String = "") -> void:
	var v: Dictionary = viagens.get(peer, {})
	if v.is_empty() or (qual != "" and v["qual"] != qual):
		return
	_entregar(v)
	viagens.erase(peer)


func _passo_das_viagens(delta: float) -> void:
	for id in viagens.keys():
		var v: Dictionary = viagens[id]
		v["resta"] = float(v["resta"]) - delta
		if Rede.cliente():
			v["resta"] = maxf(0.05, v["resta"])  # quem encerra é o anfitrião
			continue
		if float(v["resta"]) <= BUSCAR_S * 0.5 and not v["carga"].is_empty():
			_entregar(v)
		if float(v["resta"]) <= 0.0:
			viagens.erase(id)
			var p = main.jogador_por_peer(id)
			if p != null:
				main.montarias._avisar(p, "%s voltou." % nome_do_pet(p, v["qual"]))


# ---------------------------------------------------------------- utilidades

## Carapacinho: o calor deste ponto ainda não pega em `p`?
func segura(p, clima: String) -> bool:
	return clima == "calor" and tem(p, "carapacu") and folego(p) > 0.0


func folego(p) -> float:
	return float(folegos.get(p.peer_id, FOLEGO))


## O calor (da terra ou do tempo) pegaria em `p` agora?
func no_calor(p) -> bool:
	var pos: Vector3 = p.global_position
	if main.masmorra.dentro(pos) or main.protegido(p, "calor"):
		return false
	var c: String = main.clima_em(pos)
	return (c if c != "" else main.tempo.clima_em(pos)) == "calor"


func _passo_do_folego(delta: float) -> void:
	for p in get_tree().get_nodes_in_group("players"):
		if not folegos.has(p.peer_id) and not tem(p, "carapacu"):
			continue
		var f := folego(p)
		if no_calor(p):
			f = maxf(0.0, f - delta) if tem(p, "carapacu") else f
		else:
			f += delta * FOLEGO_VOLTA
		if f >= FOLEGO:
			folegos.erase(p.peer_id)
		else:
			folegos[p.peer_id] = f


## Quanto da velocidade o jogador guarda quando está lento: metade ou, com a Lodinha, três quartos.
func vel_lento(p) -> float:
	return 1.0 - 0.5 * (LODO if tem(p, "mae_lodo") else 1.0)


## Quilos da mochila que o pet leva no lugar do dono.
func alivio(p) -> float:
	return ALIVIO_KG if tem(p, "ruina") else 0.0


## Anfitrião: de que lado vem a maior parte da leva `n_leva`, para os donos do Badalinho. `em` = daqui a quantos segundos.
func avisar_leva(n_leva: int, quantos: int, em: float) -> void:
	var esta := Vector2i(main.day, n_leva)
	if quantos <= 0 or main.relevo.rampas.is_empty():
		return
	var quem: Array = get_tree().get_nodes_in_group("players").filter(func(p): return tem(p, "arauto") and _avisados.get(p.peer_id) != esta)
	if quem.is_empty():
		return
	var conta := {}
	for r in main.rampas_da_leva(n_leva, quantos):
		conta[r] = int(conta.get(r, 0)) + 1
	var maior: int = conta.keys()[0]
	for r in conta:
		if conta[r] > conta[maior]:
			maior = r
	for p in quem:
		_avisados[p.peer_id] = esta
		var args := [maior, conta[maior], quantos, em]
		if p == main.player:
			receber_leva(args)
		elif Rede.host():
			Rede.sinal.rpc_id(p.peer_id, "pet_leva", p.peer_id, args)


## No computador do dono: o Badalinho bate o sino, diz o lado e a marca fica um tempo no minimapa.
func receber_leva(args: Array) -> void:
	var i := int(args[0])
	if i < 0 or i >= main.relevo.rampas.size():
		return
	var pe: Vector3 = main.relevo.rampas[i]["pe"]
	leva = {"pos": pe, "resta": MARCA_LEVA}
	var lado: String = main.rumo(Vector3.ZERO, pe)
	if float(args[3]) > 1.0:
		main.hud.toast("Badalinho: a próxima leva chega em %d s, mais pelo %s (%d de %d)." % [ceili(float(args[3])), lado, int(args[1]), int(args[2])], 6.0)
	else:
		main.hud.toast("Badalinho: a leva vem mais pelo %s (%d de %d)." % [lado, int(args[1]), int(args[2])], 6.0)
	Fx.play("sino", -8.0, 0.0, 1.8)


func _vigiar_levas() -> void:
	if main.is_night and not main.levas.is_empty():
		var em: float = main.phase_left - float(main.levas[0][0])
		if em <= AVISO_LEVA:
			avisar_leva(main.leva_atual + 1, int(main.levas[0][1]), em)


# ---------------------------------------------------------------- setas (só na tela do dono)

func _apontando() -> Array:
	var p = main.player
	if p.dead or main.is_night or main.preparo or main.state != "playing" or main.vila_sob_ataque() or main.masmorra.dentro(p.global_position):
		return []
	var r: Array = ["eco", "silencio"].filter(func(id): return tem(p, id))
	if tem_companheiro(p, "eremita") and not main.pesca.ativo():
		r.append("eremita")
	return r


## Tudo o que o pet `id` sabe achar: [[nó, altura da seta]].
func _acha(id: String) -> Array:
	var r: Array = []
	match id:
		"eco":
			for n in get_tree().get_nodes_in_group("recursos"):
				if n.hits_left > 0 and (n.kind == "sal" or (n.kind == "pedra" and n.bioma in TERRAS_DE_MINERIO)):
					r.append([n, 3.0])
		"silencio":
			for c in main.chests:
				if not c.opened:
					r.append([c, 2.0])
			var ex = main.exploracao
			for terra in ex.terras:
				for n in ex.terras[terra]["pecas"]:
					if not ex.peca_achada(terra, int(n.get_meta("i"))):
						r.append([n, 2.4])
			for il in ex.ilhotas:
				if il["no"] != null and il["tipo"] == "segredo" and not Game.unlocks.has("segredo:" + String(il["id"])):
					r.append([il["no"], 3.4])
		"eremita":
			for n in main.pesca.pontos:
				r.append([n, 2.6])
	return r


## Os alvos de agora, os mais perto primeiro.
func alvos(id: String) -> Array:
	var de: Vector3 = main.player.global_position
	var longe: float = APONTA[id]["longe"]
	var l: Array = []
	for a in _acha(id):
		var pos: Vector3 = a[0].global_position
		var d := Util.flat_dist(pos, de)
		if d < longe and pos.y > -60.0 and not main.na_nevoa(pos):
			l.append([d, a[0], a[1]])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.slice(0, int(APONTA[id]["quantos"]))


func _cor(id: String) -> Color:
	return Mascotes.MASCOTES[id]["brilho"] if Mascotes.MASCOTES.has(id) else COR_CASQUINHA


func _apontar(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		_alvos.clear()
		for id in _apontando():
			_alvos[id] = alvos(id)
	var de: Vector3 = main.player.global_position
	for id in APONTA:
		var l: Array = _alvos.get(id, [])
		if not _setas.has(id):
			if l.is_empty():
				continue
			_setas[id] = []
			for i in int(APONTA[id]["quantos"]):
				var n := Node3D.new()
				main.add_child(n)
				Festa.sinal(n, 0.35, 1.0, _cor(id))
				_setas[id].append(n)
		for i in _setas[id].size():
			var seta: Node3D = _setas[id][i]
			var no = l[i][1] if i < l.size() else null
			seta.visible = no != null and is_instance_valid(no) and not main.camera_cena and not main.camera_foto \
				and Util.flat_dist(no.global_position, de) > PERTO
			if seta.visible:
				seta.global_position = no.global_position + Vector3(0, float(l[i][2]), 0)


## Chamado pelo minimapa: o que o pet achou e de que lado vem a leva.
func desenhar(mm) -> void:
	if not leva.is_empty():
		mm.icone("perigo", leva["pos"], true, true)
	if mm.inteiro():
		return
	for id in _alvos:
		for a in _alvos[id]:
			if not is_instance_valid(a[1]):
				continue
			var onde: Vector3 = a[1].global_position
			if id == "silencio":
				mm.icone("bau" if a[1].is_in_group("chests") else "segredo", onde, false, true, Color.WHITE, 0.8)
			else:
				mm.icone("aqui", onde, false, false, _cor(id), 0.6)


# ---------------------------------------------------------------- passo e rede

func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	_passo_das_viagens(delta)
	if not leva.is_empty():
		leva["resta"] = float(leva["resta"]) - delta
		if float(leva["resta"]) <= 0.0:
			leva = {}
	if not Rede.cliente():
		_passo_do_folego(delta)
		if main.state == "playing" and not main.preparo:
			_vigiar_levas()
	_apontar(delta)
	if main.hud.visible and not main.menu.is_open and not main.inventario.aberto and not main.player.dead and Input.is_action_just_pressed("buscar"):
		pedir_buscar()


## Vai na foto do jogador `p` ([] = nada diferente do normal).
func foto(p) -> Array:
	var v: Dictionary = viagens.get(p.peer_id, {})
	if v.is_empty() and not folegos.has(p.peer_id):
		return []
	return [float(v.get("resta", 0.0)), String(v.get("qual", "")), folego(p)]


## Convidado.
func aplicar_foto(p, f: Array) -> void:
	if f.size() < 3 or String(f[1]) == "":
		viagens.erase(p.peer_id)
	else:
		viagens[p.peer_id] = {"resta": float(f[0]), "qual": String(f[1])}
	if f.size() < 3 or float(f[2]) >= FOLEGO:
		folegos.erase(p.peer_id)
	else:
		folegos[p.peer_id] = float(f[2])
