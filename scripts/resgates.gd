## Perdidos na névoa: em alguns amanheceres, alguém aparece cercado de Enfumados numa região de fora.
## Sem inimigo por perto, E resgata; a pessoa se muda para a vila (fica na conta do anfitrião) e
## abre uma loja ou dá um bônus para todos. Se a noite chegar antes, a névoa leva a pessoa de volta.
## Quem decide é o anfitrião (ou o jogo solo); o convidado recebe tudo na fotografia lenta.
extends Node

const Util = preload("res://scripts/util.gd")
const NpcScript = preload("res://scripts/npc.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const PlantaVila = preload("res://scripts/planta_vila.gd")

## "bonus": [nome no cartão da conversa, figura, [atributo, quanto], prévia 3D (opcional)]; quem não tem abre uma banca.
const PESSOAS := {
	"fia": {"nome": "Dona Fia Balança", "papel": "trocadora", "pos": Vector3(4.9, 0, -15.4),
		"desc": "abre uma banca de trocas: madeira, pedra, sal-cristal e brasa, uma coisa pela outra",
		"fala": "\"Trinta anos pesando sal na Feira Baixa, e a névoa me pega no caminho de casa! Obrigada, meu bem. Traga o que sobra, que eu troco pelo que falta.\""},
	"quim": {"nome": "Quim Roldana", "papel": "torreiro", "pos": Vector3(-15.8, 0, -0.6),
		"desc": "regula as torres-brasa: elas dão +20% de dano",
		"bonus": ["Torres-brasa reguladas", "arvore/vila_v10", ["Dano das torres", "+20%"], {"obras": ["vil_torre_n3"]}],
		"fala": "\"Eu montava as roldanas das torres do Porto Seco. Deixa comigo: as suas vão cuspir brasa mais quente.\""},
	"tito": {"nome": "Tito Sola", "papel": "sapateiro", "pos": Vector3(-15.3, 0, 3.3),
		"desc": "faz botas de couro de Enfumado: +6% de velocidade para todos",
		"bonus": ["Botas de couro de Enfumado", "arvore/vila_v2", ["Velocidade", "+6%"]],
		"fala": "\"Sola grossa, costura dupla. Com bota minha ninguém escorrega na geleira.\""},
	"bia": {"nome": "Bia Erva-Doce", "papel": "herbanária", "pos": Vector3(15.5, 0, 3.5),
		"desc": "prepara chás de raiz-de-névoa: +10% de vida máxima para todos",
		"bonus": ["Chá de raiz-de-névoa", "arvore/vila_v5", ["Vida máxima", "+10%"]],
		"fala": "\"Raiz-de-névoa cresce onde ninguém pisa. Um chá por dia e o corpo aguenta mais.\""},
}
## Trocas da banca da Dona Fia: [paga, recebe].
const TROCAS := [
	[{"madeira": 6}, {"pedra": 4}],
	[{"pedra": 6}, {"madeira": 4}],
	[{"madeira": 5, "pedra": 5}, {"sal": 3}],
	[{"sal": 4}, {"brasa": 3}],
	[{"brasa": 4}, {"madeira": 6, "pedra": 4}],
]
## Chance de aparecer alguém a cada amanhecer (a partir do dia 2), enquanto houver gente perdida.
const CHANCE := 0.5
const GUARDAS := ["enfumado", "enfumado", "bruto"]
## Inimigos mais perto do que isto impedem o resgate.
const RAIO_PERIGO := 9.0
const BONUS_TORRE := 0.2
const BONUS_VEL := 0.06
const BONUS_VIDA := 0.1

var main
## Quem já mora na vila (na ordem em que chegou).
var na_vila: Array = []
## Quem está perdido agora ("" se ninguém) e onde.
var perdido := ""
var perdido_pos := Vector3.ZERO
var regiao := ""
var nos := {}
var guardas: Array = []


func _ready() -> void:
	for id in PESSOAS:
		var n = NpcScript.new()
		n.kind = id
		n.add_to_group("resgatados")
		main.add_child(n)
		n.visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
		nos[id] = n
	if not Rede.cliente():
		for id in Save.account.get("resgatados", []):
			if PESSOAS.has(String(id)) and not na_vila.has(String(id)):
				na_vila.append(String(id))
	_aplicar_visual()


func tem(id: String) -> bool:
	return na_vila.has(id)


func pendentes() -> Array:
	return PESSOAS.keys().filter(func(id): return not na_vila.has(id))


func mult_torre() -> float:
	return 1.0 + (BONUS_TORRE if tem("quim") else 0.0)


func bonus_vel() -> float:
	return BONUS_VEL if tem("tito") else 0.0


func bonus_vida() -> float:
	return BONUS_VIDA if tem("bia") else 0.0


# ---------------------------------------------------------------- E

## Estações que o E alcança: o perdido e quem já mora na vila.
func estacoes() -> Array:
	var l: Array = []
	if perdido != "":
		l.append(nos[perdido])
	for id in na_vila:
		l.append(nos[id])
	return l


func eh_estacao(n) -> bool:
	return n != null and n.is_in_group("resgatados")


func texto_prompt(n) -> String:
	if String(n.kind) == perdido:
		return "F: resgatar %s" % PESSOAS[perdido]["nome"]
	return "F: falar com %s" % PESSOAS[String(n.kind)]["nome"]


func interagir(who, n) -> void:
	var id := String(n.kind)
	if id == perdido:
		var perto = inimigo_perto()
		if perto != null:
			main.hud.toast("Ainda há inimigos por perto! Derrube-os antes de levar %s." % PESSOAS[id]["nome"])
			return
		resgatar(who)
	elif na_vila.has(id):
		_falar(id)


func inimigo_perto():
	for e in main.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and Util.flat_dist(e.global_position, perdido_pos) < RAIO_PERIGO:
			return e
	return null


func _falar(id: String) -> void:
	var p: Dictionary = PESSOAS[id]
	var texto := "%s\n\nNa vila: %s." % [p["fala"], p["desc"]]
	var ops: Array = []
	if id == "fia":
		for i in TROCAS.size():
			var t: Array = TROCAS[i]
			var o: Dictionary = main.opcao_troca("Troca com a Dona Fia", t[0], t[1], trocar.bind(i))
			o["grupo"] = "Banca de trocas"
			ops.append(o)
	else:
		var b: Array = p["bonus"]
		ops.append(main._cartao(p["desc"], false, Callable(), b[1], {"nome": b[0], "estado": "ativo", "selo": "bonus",
			"ficha": {"titulo": b[0], "tipo": "Bônus da vila, vale para todos", "visual": b[3] if b.size() > 3 else {}, "stats": [[b[2][0], b[2][1], null, false, ""]],
				"nota": "Fica ativo enquanto %s morar na vila." % p["nome"]}}))
	ops.append(main._opt("Até mais", true, Callable()))
	main.menu.open("%s, %s" % [p["nome"], p["papel"]], texto, ops, true)


func trocar(i: int) -> void:
	var t: Array = TROCAS[i]
	if not Game.pay_cost(t[0]):
		return
	for k in t[1]:
		Game.add(k, int(t[1][k]))
	Fx.play("bau")
	main.hud.toast("Troca feita: %s." % Game.cost_str(t[1]))
	_falar("fia")


# ---------------------------------------------------------------- anfitrião

## Ao amanhecer: quem estava perdido volta para a névoa; às vezes aparece outra pessoa.
func sortear() -> void:
	if perdido != "":
		sumir()
	if main.day >= 2 and not main.guiada.adiar("resgate") and not pendentes().is_empty() and main.rng.randf() < CHANCE:
		var p: Array = pendentes()
		aparecer(p[main.rng.randi() % p.size()])


## Põe alguém perdido numa região de fora (que a névoa ainda não engoliu), cercado de guardas.
func aparecer(id: String, area_i: int = -1, com_guardas: bool = true) -> void:
	if not PESSOAS.has(id) or na_vila.has(id):
		return
	if perdido != "":
		sumir()
	var areas: Array = []
	for i in main.AREAS.size():
		if not main.na_nevoa(main.regioes[i]["centro"]):
			areas.append(i)
	if area_i < 0:
		if areas.is_empty():
			return
		area_i = areas[main.rng.randi() % areas.size()]
	var area: Dictionary = main.regioes[area_i]
	var dir: Vector3 = area["dir"]
	var lado := Vector3(-dir.z, 0, dir.x)
	perdido = id
	perdido_pos = area["centro"] + dir * 3.0 - lado * 17.0
	regiao = area["nome"]
	guardas = []
	if com_guardas:
		for i in GUARDAS.size():
			var a := TAU * i / GUARDAS.size()
			var pos := perdido_pos + Vector3(cos(a), 0, sin(a)) * 4.0
			var e = main._make_enemy(GUARDAS[i], pos + Vector3(0, 0.3, 0))
			e.is_guard = true
			e.home = pos
			guardas.append(e)
	_aplicar_visual()
	_avisar("Gritos de socorro vêm de %s!\n%s está no meio dos Enfumados. Limpe o lugar e aperte {interact} para levar para a vila." % [regiao, PESSOAS[id]["nome"]])


## Para o salvamento: quem está perdido hoje e em que região.
func para_salvar() -> Dictionary:
	return {"id": perdido, "regiao": regiao} if perdido != "" else {}


func restaurar(d: Dictionary) -> void:
	if main.is_night or d.is_empty():
		return
	for i in main.AREAS.size():
		if String(main.regioes[i]["nome"]) == String(d.get("regiao", "")):
			aparecer(String(d["id"]), i)
			return


## A noite chegou (ou o dia virou) antes do resgate.
func sumir() -> void:
	if perdido == "":
		return
	var nome: String = PESSOAS[perdido]["nome"]
	Festa.levado(main, perdido_pos, 1.1)
	perdido = ""
	# a névoa leva também quem a cercava: antes ficavam para sempre em volta de um lugar vazio
	for g in guardas:
		if is_instance_valid(g) and g.is_in_group("enemies"):
			Festa.levado(main, g.global_position, 0.8)
			g.queue_free()
	guardas = []
	_aplicar_visual()
	_avisar("A névoa levou %s de volta. Talvez apareça outro dia." % nome, false)


func resgatar(_who = null) -> void:
	if perdido == "":
		return
	var id := perdido
	Festa.resgate(main, perdido_pos)
	perdido = ""
	na_vila.append(id)
	var lista: Array = Save.account.get("resgatados", [])
	if not lista.has(id):
		lista.append(id)
	Save.account["resgatados"] = lista
	Save.save_account()
	_aplicar_visual()
	_reaplicar()
	Fx.play("sino", 0.0, 0.0)
	if main.progressao != null:
		main.progressao.dar_xp_todos(main.ProgressaoScript.XP["resgate"])
	var p: Dictionary = PESSOAS[id]
	_avisar("%s está a salvo e se mudou para a vila!\nAgora %s." % [p["nome"], p["desc"]])


## Aviso para todos (o anfitrião e cada convidado).
func _avisar(texto: String, grande: bool = true) -> void:
	var f := func():
		if grande:
			main.hud.show_message(texto, 6.0)
		else:
			main.hud.toast(texto)
	# pode ser chamado de dentro de um menu de convidado: guarda o desvio e devolve no fim
	var d_hud: Callable = main.hud.desvio
	var d_menu: Callable = main.menu.desvio
	var ator = main.ator_rede
	var peer: int = main.peer_rede
	main.hud.desvio = Callable()
	f.call()
	if not Rede.cliente():
		for pid in main.remotos.keys():
			main._como(pid, f)
	main.hud.desvio = d_hud
	main.menu.desvio = d_menu
	main.ator_rede = ator
	main.peer_rede = peer


func _reaplicar() -> void:
	for pl in main.get_tree().get_nodes_in_group("players"):
		pl.apply_loadout()


# ---------------------------------------------------------------- visual e rede

func _aplicar_visual() -> void:
	for id in nos:
		var n = nos[id]
		var em_casa: bool = na_vila.has(id)
		var perdido_aqui: bool = id == perdido
		n.visible = em_casa or perdido_aqui
		n.process_mode = Node.PROCESS_MODE_INHERIT if n.visible else Node.PROCESS_MODE_DISABLED
		n.collision_layer = 16 if n.visible else 0  # como os outros moradores: os colossos passam
		# a banca e as ferramentas são da vila: na névoa a pessoa está sozinha
		for i in range(1, n.visual.get_child_count()):
			(n.visual.get_child(i) as Node3D).visible = em_casa
		if perdido_aqui:
			n.global_position = perdido_pos + Vector3(0, main.altura(perdido_pos), 0)
			n.rotation.y = PI  # de rosto para a câmera, que olha do sul
			n.placa.text = "Socorro!  %s  (F)" % PESSOAS[id]["nome"]
			n.placa.modulate = Color(1.0, 0.75, 0.55)
		elif em_casa:
			# só quem acabou de chegar vai para a banca: os outros podem estar em casa por causa da chuva, ou lutando
			if not n.get_meta("na_vila", false):
				n.global_position = PESSOAS[id]["pos"]
				n.rotation.y = PlantaVila.giro_de_quem_atende(PESSOAS[id]["pos"])
			n.placa.text = "%s, %s  (F)" % [PESSOAS[id]["nome"], PESSOAS[id]["papel"]]
			n.placa.modulate = Color.WHITE
		n.set_meta("na_vila", em_casa)


func foto() -> Array:
	return [na_vila, perdido, perdido_pos]


func aplicar_rede(d: Array) -> void:
	if d.size() < 3:
		return
	var vila: Array = Array(d[0])
	var mudou_vila := vila != na_vila
	var mudou := mudou_vila or String(d[1]) != perdido or Vector3(d[2]) != perdido_pos
	if perdido != "" and String(d[1]) == "":
		# foi para a vila (alguém o resgatou) ou a névoa levou
		if vila.has(perdido):
			Festa.resgate(main, perdido_pos)
		else:
			Festa.levado(main, perdido_pos, 1.1)
	na_vila = vila
	perdido = String(d[1])
	perdido_pos = d[2]
	if mudou:
		_aplicar_visual()
	if mudou_vila:
		main.player.apply_loadout()
