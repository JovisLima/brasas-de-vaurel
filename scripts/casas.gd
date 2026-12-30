## Casas dos jogadores: cada um ergue a sua casa no Terreno das Casas (entre a muralha e a beira da vila),
## enfeita com móveis e guarda material no baú pessoal. A casa e o baú ficam na conta de cada jogador
## e voltam em toda temporada. Construção livre: escolha na Prancheta de Obras, posicione com o corpo
## (a casa aparece à sua frente, virada para onde você olha) e confirme com F.
## Os menus e o posicionamento rodam no computador de cada um; quem valida, cobra e cria é o anfitrião.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")

const MODELOS := {
	# modelos do Tripo: cada peça é [arquivo, altura em metros, giro]
	"barraca": {"nome": "Barraca de Lona", "custo": {"madeira": 10}, "pecas": [["tripo/vil_barraca", 2.5, 0.0]], "raio": 1.9, "altura": 2.5},
	"cabana": {"nome": "Cabana de Tábuas", "custo": {"madeira": 20, "pedra": 8}, "pecas": [["tripo/vil_cabana", 3.6, 0.0]], "raio": 2.3, "altura": 3.6},
	"casa_pequena": {"nome": "Casa Pequena", "custo": {"madeira": 24, "pedra": 14}, "pecas": [["tripo/vil_casa_pequena", 4.6, 0.0]], "raio": 2.6, "altura": 4.6},
	"casa_comprida": {"nome": "Casa Comprida", "custo": {"madeira": 34, "pedra": 24, "sal": 4}, "pecas": [["tripo/vil_casa_comprida", 4.2, 0.0]], "raio": 3.6, "altura": 4.2},
	"casa_dupla": {"nome": "Casa Dupla de Vaurel", "custo": {"madeira": 30, "pedra": 20, "sal": 4}, "pecas": [["tripo/vil_casa_dupla", 5.8, 0.0]], "raio": 3.0, "altura": 5.8},
	"torreta": {"nome": "Torreta de Pedra", "custo": {"pedra": 22, "sal": 6, "brasa": 6}, "pecas": [["tripo/vil_torreta", 6.0, 0.0]], "raio": 2.5, "altura": 6.0},
}
const MOVEIS := {
	"cama": {"nome": "Cama", "custo": {"madeira": 6}, "modelo": "natureza/bed", "escala": 4.0, "tripo": ["pr_cama", 1.0], "desc": "você volta a ela quando cai"},
	"barril": {"nome": "Barril", "custo": {"madeira": 3}, "modelo": "sobrevivencia/barrel", "escala": 4.0, "tripo": ["pr_barril", 1.1], "desc": ""},
	"caixote": {"nome": "Caixote", "custo": {"madeira": 2}, "modelo": "sobrevivencia/box-large", "escala": 3.5, "tripo": ["acp_caixotes", 1.1], "desc": ""},
	"bancada": {"nome": "Bancada com bigorna", "custo": {"pedra": 4}, "modelo": "sobrevivencia/workbench-anvil", "escala": 4.0, "tripo": ["pr_bancada", 1.2], "desc": ""},
	"vaso": {"nome": "Vaso de flores", "custo": {"madeira": 1, "pedra": 1}, "modelo": "natureza/pot_large", "escala": 3.0, "tripo": ["pr_vaso", 0.9], "desc": ""},
	"fogareiro": {"nome": "Fogareiro", "custo": {"pedra": 2, "brasa": 1}, "modelo": "sobrevivencia/campfire-stand", "escala": 4.0, "tripo": ["pr_fogareiro", 0.689], "desc": "esquenta as noites"},
	"estandarte": {"nome": "Estandarte", "custo": {"madeira": 2, "sal": 1}, "modelo": "castelo/flag-banner-short", "escala": 2.0, "tripo": ["pr_estandarte", 2.2], "desc": ""},
}
## Cada móvel dá +2% de vida máxima ao dono (lar aconchegante), até MAX_MOVEIS móveis.
const MAX_MOVEIS := 10
const VIDA_POR_MOVEL := 0.02
## Móveis só ficam perto da própria casa.
const RAIO_MOVEIS := 7.0
const BAU_CAPACIDADE := 60
const BAU_PASSO := 5
const PRANCHETA_POS := Vector3(5.0, 0, 13.0)
## Casas desligadas por enquanto (pedido do Jovanildo, 2026-12-06): sem Prancheta de Obras, sem casa,
## móveis nem baú pessoal. O código, os modelos e o que já está na conta ficam guardados;
## para religar, troque para true.
const ATIVO := false

var main
## Casa de cada jogador (peer → {"modelo", "pos", "giro", "moveis": [[tipo, pos, giro], ...]}).
var dados := {}
var _nos := {}
var _assinatura := {}
var prancheta: Node3D
## Posicionamento local: "" ou "casa:<modelo>" / "movel:<tipo>".
var posicionando := ""
var fantasma: Node3D
var _fantasma_ok := false


class Ponto extends Node3D:
	var hit_radius := 0.8


func _ready() -> void:
	if not ATIVO:
		return
	prancheta = Ponto.new()
	main.add_child(prancheta)
	prancheta.global_position = PRANCHETA_POS
	prancheta.rotation.y = 0.3
	Modelos.add(prancheta, "sobrevivencia/signpost", 3.0)
	Modelos.add(prancheta, "sobrevivencia/resource-planks", 2.5, Vector3(0.9, 0, 0.3))
	Util.sign_label(prancheta, "Prancheta de Obras  (F)", Vector3(0, 2.4, 0))
	if not Rede.cliente():
		var minha = _da_conta()
		if minha != null:
			dados[1] = minha
			_reconstruir(1)


# ---------------------------------------------------------------- conta

func _da_conta():
	if not ATIVO:
		return null
	var c = Save.account.get("casa", null)
	if not (c is Dictionary) or not MODELOS.has(String(c.get("modelo", ""))):
		return null
	return _de_json(c)


static func _de_json(c: Dictionary) -> Dictionary:
	var p: Array = c.get("pos", [0, 0])
	var d := {"modelo": String(c["modelo"]), "pos": Vector3(float(p[0]), 0, float(p[1])), "giro": float(c.get("giro", 0.0)), "moveis": []}
	for m in c.get("moveis", []):
		if MOVEIS.has(String(m[0])):
			d["moveis"].append([String(m[0]), Vector3(float(m[1]), 0, float(m[2])), float(m[3])])
	return d


static func _para_json(d: Dictionary) -> Dictionary:
	var ms: Array = []
	for m in d["moveis"]:
		ms.append([m[0], m[1].x, m[1].z, m[2]])
	return {"modelo": d["modelo"], "pos": [d["pos"].x, d["pos"].z], "giro": d["giro"], "moveis": ms}


## Guarda a minha casa na conta deste computador (chamado quando ela muda).
func _salvar_minha() -> void:
	var d = dados.get(Rede.meu_id())
	if d == null:
		return
	var j := _para_json(d)
	if j != Save.account.get("casa", {}):
		Save.account["casa"] = j
		Save.save_account()


func bau() -> Dictionary:
	var b = Save.account.get("bau_pessoal", {})
	return b if b is Dictionary else {}


func bau_total() -> int:
	var t := 0
	for k in bau():
		t += int(bau()[k])
	return t


# ---------------------------------------------------------------- consultas

func casa_de(peer: int):
	return dados.get(peer)


func bonus_vida(peer: int) -> float:
	var d = dados.get(peer)
	if d == null:
		return 0.0
	return VIDA_POR_MOVEL * mini(d["moveis"].size(), MAX_MOVEIS)


## Onde o dono volta quando cai (a cama), ou null.
func cama_de(peer: int):
	var d = dados.get(peer)
	if d == null:
		return null
	for m in d["moveis"]:
		if m[0] == "cama":
			return m[1] + Vector3(0, 1, 0)
	return null


func posicao_bau(d: Dictionary) -> Vector3:
	var frente := Vector3(-sin(d["giro"]), 0, -cos(d["giro"]))
	var lado := Vector3(frente.z, 0, -frente.x)
	return d["pos"] + frente * 2.6 + lado * 1.6


## Por que não dá para pôr a casa aqui ("" = dá).
func motivo_casa(pos: Vector3, peer: int) -> String:
	var r := Util.flat_dist(pos, Vector3.ZERO)
	if r < main.MURO_RAIO + 3.5 or r > main.PLATEAU_RADIUS - 3.0:
		return "Casas ficam no Terreno das Casas, entre a muralha e a beira da vila."
	for pt in main.pontas:
		if Util.flat_dist(pt, pos) < 8.0:
			return "Longe demais das trilhas, por favor: deixe o caminho livre."
	for a in main.AREAS:
		var dir := Vector3(cos(deg_to_rad(float(a["angulo"]))), 0, sin(deg_to_rad(float(a["angulo"]))))
		if Util.flat_dist(dir * Util.flat_dist(pos, Vector3.ZERO), pos) < 5.0:
			return "Deixe livre o caminho entre o portão e a trilha."
	for p in dados:
		if p != peer and Util.flat_dist(dados[p]["pos"], pos) < 7.0:
			return "Muito perto da casa de outro jogador."
	for pg in main.pesca.pontos:
		if Util.flat_dist(pg.global_position, pos) < 5.0:
			return "Muito perto do ponto de pesca."
	return ""


func motivo_movel(pos: Vector3, peer: int) -> String:
	var d = dados.get(peer)
	if d == null:
		return "Construa sua casa primeiro."
	if Util.flat_dist(pos, d["pos"]) > RAIO_MOVEIS:
		return "Móveis ficam perto da sua casa."
	if Util.flat_dist(pos, d["pos"]) < float(MODELOS[d["modelo"]]["raio"]) + 0.6:
		return "Aí é a parede da casa."
	if main.plateau_at(pos) == null:
		return "Precisa de chão firme."
	if d["moveis"].size() >= MAX_MOVEIS:
		return "Já cabem %d móveis no máximo." % MAX_MOVEIS
	return ""


# ---------------------------------------------------------------- tecla F (local)

func perto_prancheta(who) -> bool:
	return Util.flat_dist(who.global_position, prancheta.global_position) < 2.4


func perto_da_minha(who) -> String:
	var d = dados.get(Rede.meu_id())
	if d == null:
		return ""
	if Util.flat_dist(who.global_position, posicao_bau(d)) < 1.8:
		return "bau"
	if Util.flat_dist(who.global_position, d["pos"]) < float(MODELOS[d["modelo"]]["raio"]) + 2.2:
		return "casa"
	return ""


func quer_interagir(who) -> bool:
	if not ATIVO or who != main.player:
		return false
	if posicionando != "":
		confirmar()
		return true
	if main.menu.is_open or main.menu.just_closed():
		return false
	if perto_prancheta(who):
		abrir_prancheta()
		return true
	match perto_da_minha(who):
		"bau":
			abrir_bau()
			return true
		"casa":
			abrir_casa()
			return true
	return false


func texto_prompt(who) -> String:
	if not ATIVO:
		return ""
	if posicionando != "":
		return ("F: confirmar aqui  ·  {pause}: cancelar" if _fantasma_ok else "Lugar ruim: ande um pouco  ·  {pause}: cancelar")
	if perto_prancheta(who):
		return "F: Prancheta de Obras (casas e móveis)"
	match perto_da_minha(who):
		"bau":
			return "F: abrir o seu baú pessoal"
		"casa":
			return "F: cuidar da sua casa"
	return ""


# ---------------------------------------------------------------- menus (locais)

func abrir_prancheta() -> void:
	var minha = dados.get(Rede.meu_id())
	var txt := "Erga a sua casa no Terreno das Casas, fora da muralha. Ela fica na sua conta e volta em toda temporada.\nCada móvel dá +2% de vida máxima ao dono; a cama vira o seu ponto de volta quando você cai."
	var ops: Array = []
	for id in MODELOS:
		var m: Dictionary = MODELOS[id]
		var rotulo := "%s (%s)" % [m["nome"], Game.cost_str(m["custo"])]
		if minha != null:
			rotulo = "Trocar por %s (%s, os móveis ficam)" % [m["nome"], Game.cost_str(m["custo"])]
		ops.append(main._opt(rotulo, Game.can_pay(m["custo"]) and (minha == null or minha["modelo"] != id), comecar.bind("casa:" + id), Color(0.95, 0.85, 0.6)))
	if minha != null:
		ops.append(main._opt("Mudar a casa de lugar (grátis)", true, comecar.bind("casa:" + String(minha["modelo"]))))
	ops.append(main._opt("Fechar", true, Callable()))
	main.menu.open("Prancheta de Obras", txt, ops)


func abrir_casa() -> void:
	var d: Dictionary = dados[Rede.meu_id()]
	var txt := "%s · %d/%d móveis (+%d%% de vida máxima)." % [MODELOS[d["modelo"]]["nome"], d["moveis"].size(), MAX_MOVEIS, int(round(bonus_vida(Rede.meu_id()) * 100.0))]
	var ops: Array = []
	for id in MOVEIS:
		var m: Dictionary = MOVEIS[id]
		var extra := ": " + String(m["desc"]) if String(m["desc"]) != "" else ""
		ops.append(main._opt("%s (%s)%s" % [m["nome"], Game.cost_str(m["custo"]), extra], Game.can_pay(m["custo"]) and d["moveis"].size() < MAX_MOVEIS, comecar.bind("movel:" + id)))
	if not d["moveis"].is_empty():
		ops.append(main._opt("Recolher o último móvel (devolve o material)", true, func(): pedir("recolher_movel", [])))
	ops.append(main._opt("Fechar", true, Callable()))
	main.menu.open("Sua casa", txt + "\nEscolha um móvel e posicione com o corpo; confirme com {interact}.", ops)


func abrir_bau() -> void:
	var b := bau()
	var linhas: PackedStringArray = []
	for k in ["madeira", "pedra", "sal", "brasa"]:
		linhas.append("%s %d" % [k, int(b.get(k, 0))])
	var txt := "Seu baú pessoal guarda material de uma temporada para outra (%d/%d).\n%s" % [bau_total(), BAU_CAPACIDADE, "   ".join(linhas)]
	var ops: Array = []
	for k in ["madeira", "pedra", "sal", "brasa"]:
		ops.append(main._opt("Guardar %d %s" % [BAU_PASSO, k], int(Game.stock.get(k, 0)) >= BAU_PASSO and bau_total() + BAU_PASSO <= BAU_CAPACIDADE, mover_bau.bind(k, BAU_PASSO)))
	for k in ["madeira", "pedra", "sal", "brasa"]:
		if int(b.get(k, 0)) > 0:
			ops.append(main._opt("Retirar %d %s para o estoque da vila" % [int(b[k]), k], true, mover_bau.bind(k, -int(b[k]))))
	ops.append(main._opt("Fechar", true, Callable()))
	main.menu.open("Baú pessoal", txt, ops)


## + guarda no baú (sai do estoque da vila); - retira para o estoque.
func mover_bau(k: String, qtd: int) -> void:
	var b := bau()
	if qtd > 0 and (int(Game.stock.get(k, 0)) < qtd or bau_total() + qtd > BAU_CAPACIDADE):
		return
	if qtd < 0 and int(b.get(k, 0)) < -qtd:
		return
	b[k] = int(b.get(k, 0)) + qtd
	if int(b[k]) == 0:
		b.erase(k)
	Save.account["bau_pessoal"] = b
	Save.save_account()
	pedir("bau", [k, qtd])
	Fx.play("bau")
	abrir_bau.call_deferred()


# ---------------------------------------------------------------- posicionamento (local)

func comecar(o_que: String) -> void:
	if not ATIVO:
		return
	cancelar()
	posicionando = o_que
	fantasma = Node3D.new()
	main.add_child(fantasma)
	if o_que.begins_with("casa:"):
		_montar_casa(fantasma, o_que.trim_prefix("casa:"))
	else:
		_montar_movel(fantasma, o_que.trim_prefix("movel:"))
	_transparente(fantasma)
	main.hud.toast("Posicione com o corpo e confirme com {interact} ({pause} cancela).")


func cancelar() -> void:
	posicionando = ""
	if is_instance_valid(fantasma):
		fantasma.queue_free()
	fantasma = null


func _alvo() -> Array:
	var p = main.player
	var dist := 4.5 if posicionando.begins_with("casa:") else 1.8
	var pos: Vector3 = p.global_position + p.facing * dist
	pos.y = 0.0
	var giro: float = Util.yaw_for(-p.facing) if posicionando.begins_with("casa:") else Util.yaw_for(p.facing)
	return [pos, giro]


func confirmar() -> void:
	if not _fantasma_ok:
		main.hud.toast(_motivo_atual())
		return
	var a := _alvo()
	if posicionando.begins_with("casa:"):
		pedir("casa", [posicionando.trim_prefix("casa:"), a[0], a[1]])
	else:
		pedir("movel", [posicionando.trim_prefix("movel:"), a[0], a[1]])
	cancelar()


func _motivo_atual() -> String:
	var a := _alvo()
	if posicionando.begins_with("casa:"):
		return motivo_casa(a[0], Rede.meu_id())
	return motivo_movel(a[0], Rede.meu_id())


func _process(_delta: float) -> void:
	if posicionando == "" or not is_instance_valid(fantasma):
		return
	if main.player.dead:
		cancelar()
		return
	var a := _alvo()
	fantasma.global_position = a[0]
	fantasma.rotation.y = a[1]
	var ok := _motivo_atual() == ""
	if ok != _fantasma_ok:
		_fantasma_ok = ok
		_tingir_fantasma(fantasma, Color(0.6, 1.0, 0.6, 0.55) if ok else Color(1.0, 0.45, 0.4, 0.55))


func _transparente(n: Node) -> void:
	_fantasma_ok = false
	_tingir_fantasma(n, Color(1.0, 0.45, 0.4, 0.55))


func _tingir_fantasma(n: Node, cor: Color) -> void:
	if n is MeshInstance3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = cor
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(n as MeshInstance3D).material_override = m
	for c in n.get_children():
		_tingir_fantasma(c, cor)


# ---------------------------------------------------------------- pedidos → anfitrião

func pedir(nome: String, args: Array) -> void:
	if Rede.cliente():
		Rede.acao.rpc_id(1, "casa_" + nome, args)
	else:
		executar(1, nome, args)


## Anfitrião ou solo: valida, cobra e muda a casa do jogador `peer`.
func executar(peer: int, nome: String, args: Array) -> void:
	if not ATIVO:
		return
	var avisar := func(t: String):
		main.hud.toast(t)
	match nome:
		"casa":
			var modelo := String(args[0])
			var pos: Vector3 = args[1]
			if not MODELOS.has(modelo):
				return
			var motivo := motivo_casa(pos, peer)
			if motivo != "":
				avisar.call(motivo)
				return
			var d = dados.get(peer)
			var muda_so_lugar: bool = d != null and d["modelo"] == modelo
			if not muda_so_lugar and not Game.pay_cost(MODELOS[modelo]["custo"]):
				avisar.call("Falta material.")
				return
			var moveis: Array = []
			if d != null:
				# os móveis acompanham a casa
				var desloca: Vector3 = pos - d["pos"]
				for m in d["moveis"]:
					moveis.append([m[0], m[1] + desloca, m[2]])
			dados[peer] = {"modelo": modelo, "pos": pos, "giro": float(args[2]), "moveis": moveis}
			Fx.play("construir")
			Fx.smoke(pos + Vector3(0, 1.0, 0), 2.0)
			avisar.call("Casa pronta: %s!" % MODELOS[modelo]["nome"])
		"movel":
			var tipo := String(args[0])
			var pos2: Vector3 = args[1]
			if not MOVEIS.has(tipo):
				return
			var motivo2 := motivo_movel(pos2, peer)
			if motivo2 != "":
				avisar.call(motivo2)
				return
			if not Game.pay_cost(MOVEIS[tipo]["custo"]):
				avisar.call("Falta material.")
				return
			dados[peer]["moveis"].append([tipo, pos2, float(args[2])])
			Fx.play("construir")
			avisar.call("%s posto. Lar mais aconchegante!" % MOVEIS[tipo]["nome"])
		"recolher_movel":
			var d2 = dados.get(peer)
			if d2 == null or d2["moveis"].is_empty():
				return
			var m2: Array = d2["moveis"].pop_back()
			for k in MOVEIS[m2[0]]["custo"]:
				Game.add(k, int(MOVEIS[m2[0]]["custo"][k]))
		"bau":
			# o baú é da conta de quem pediu: aqui só mexe no estoque da vila
			var k := String(args[0])
			var qtd := int(args[1])
			if qtd > 0:
				Game.pay_cost({k: qtd})
			else:
				Game.add(k, -qtd)
			return
		_:
			return
	_mudou(peer)


func remover(peer: int) -> void:
	dados.erase(peer)
	_mudou(peer)


func _mudou(peer: int) -> void:
	_reconstruir(peer)
	if peer == Rede.meu_id():
		_salvar_minha()
	var p = main.jogador_por_peer(peer)
	if p != null:
		var cama = cama_de(peer)
		p.spawn_point = cama if cama != null else Vector3(0, 1, 6)
		p.apply_loadout()


# ---------------------------------------------------------------- visual

func _reconstruir(peer: int) -> void:
	if _nos.has(peer) and is_instance_valid(_nos[peer]):
		_nos[peer].queue_free()
	_nos.erase(peer)
	var d = dados.get(peer)
	if d == null:
		_assinatura.erase(peer)
		return
	_assinatura[peer] = var_to_str(d)
	var raiz := Node3D.new()
	main.add_child(raiz)
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 16
	corpo.collision_mask = 0
	raiz.add_child(corpo)
	corpo.global_position = d["pos"]
	corpo.rotation.y = d["giro"]
	_montar_casa(corpo, d["modelo"])
	var forma := CylinderShape3D.new()
	forma.radius = float(MODELOS[d["modelo"]]["raio"])
	forma.height = 3.0
	Util.collider(corpo, forma, Vector3(0, 1.5, 0))
	var dono := "Sua casa" if peer == Rede.meu_id() else ("Casa do anfitrião" if peer == 1 else "Casa de um aliado")
	Util.sign_label(corpo, dono, Vector3(0, float(MODELOS[d["modelo"]].get("altura", 4.4)) + 0.8, 0)).modulate = Color(1.0, 0.9, 0.7)
	# baú pessoal na frente
	var bau_no := Node3D.new()
	raiz.add_child(bau_no)
	bau_no.global_position = posicao_bau(d)
	bau_no.rotation.y = d["giro"]
	Modelos.add(bau_no, "sobrevivencia/chest", 3.0)
	if peer == Rede.meu_id():
		Util.sign_label(bau_no, "Baú pessoal  (F)", Vector3(0, 1.4, 0)).pixel_size = 0.008
	for m in d["moveis"]:
		var mn := Node3D.new()
		raiz.add_child(mn)
		mn.global_position = m[1]
		mn.rotation.y = m[2]
		_montar_movel(mn, m[0])
	_nos[peer] = raiz


func _montar_casa(pai: Node3D, modelo: String) -> void:
	for pc in MODELOS[modelo]["pecas"]:
		var arq: String = pc[0]
		if arq.begins_with("tripo/"):
			Tripo.objeto(pai, arq.trim_prefix("tripo/"), Vector3(0, float(pc[1]), 0), float(pc[2]))
		else:
			Modelos.add(pai, arq, float(pc[1]), Vector3(0, float(pc[2]), 0))


func _montar_movel(pai: Node3D, tipo: String) -> void:
	var m: Dictionary = MOVEIS[tipo]
	if m.has("tripo"):
		# móveis do Tripo (peças dos kits): [arquivo, altura em metros]
		Tripo.peca(pai, m["tripo"][0], float(m["tripo"][1]))
	else:
		Modelos.add(pai, m["modelo"], float(m["escala"]))
	if tipo == "fogareiro":
		Fx.fogo(pai, Vector3(0, 0.62, 0), 0.7)
		Fx.embers(pai, Vector3(0, 0.75, 0), 0.25, 8)
		var luz := OmniLight3D.new()
		luz.light_color = Color(1.0, 0.6, 0.3)
		luz.omni_range = 4.0
		luz.position = Vector3(0, 1.0, 0)
		pai.add_child(luz)


# ---------------------------------------------------------------- rede

func foto() -> Dictionary:
	return dados


func aplicar_rede(d: Dictionary) -> void:
	var mudou_minha := false
	for peer in d:
		var pid := int(peer)
		var nova: Dictionary = d[peer]
		if var_to_str(nova) != String(_assinatura.get(pid, "")):
			dados[pid] = nova
			_reconstruir(pid)
			var p = main.jogador_por_peer(pid)
			if p != null:
				var cama = cama_de(pid)
				p.spawn_point = cama if cama != null else Vector3(0, 1, 6)
				p.apply_loadout()
			if pid == Rede.meu_id():
				mudou_minha = true
	for pid in dados.keys():
		if not d.has(pid) and not d.has(str(pid)):
			dados.erase(pid)
			_reconstruir(pid)
	if mudou_minha:
		_salvar_minha()


## Convidado: ao entrar, manda a casa guardada na própria conta.
func enviar_minha() -> void:
	var minha = _da_conta()
	if minha != null:
		Rede.acao.rpc_id(1, "casa_trazer", [minha])


## Anfitrião: a casa que o convidado trouxe da conta dele (sem custo; só confere o lugar).
func trazer(peer: int, d: Dictionary) -> void:
	if not ATIVO:
		return
	if not MODELOS.has(String(d.get("modelo", ""))):
		return
	var pos: Vector3 = d["pos"]
	if motivo_casa(pos, peer) != "":
		main.hud.toast("A casa de um aliado não coube no terreno hoje; ele pode erguer outra na Prancheta.")
		return
	dados[peer] = d
	_mudou(peer)
