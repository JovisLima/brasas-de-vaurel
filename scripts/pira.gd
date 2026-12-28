## Pira de Oferenda: um braseiro no lado oeste da vila que come o que sobra (madeira, pedra, sal, brasa).
## Quando a barra enche, a equipe toda ganha uma Bênção do Sino que ainda não tem, por dois dias
## inteiros (duas noites). Cada acendimento pede mais que o anterior, e o total cresce com os
## jogadores, para sempre valer a pena gastar no fim da temporada. No máximo 2 bênçãos da pira ao
## mesmo tempo. Ideia do usuário (21/12), para dar destino à sobra de recursos do ensaio com bots.
## Quem decide é o anfitrião (ou o jogo solo); o convidado recebe o estado na fotografia lenta.
extends Node

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")

const POSICAO := preload("res://scripts/planta_vila.gd").PIRA
## Pontos de oferenda por unidade de cada material.
const VALOR := {"madeira": 1, "pedra": 1, "sal": 1, "brasa": 2}
## Quanto cada botão do menu entrega de uma vez.
const LOTE := {"madeira": 50, "pedra": 50, "sal": 50, "brasa": 25}
## Pontos do primeiro acendimento (com 1 jogador); cada acendimento seguinte pede +60% do primeiro.
const META_BASE := 500
const META_POR_ACESA := 0.6
## Amanheceres que a bênção da pira dura (2 = o dia em que acendeu, a noite, o dia seguinte e a outra noite).
const DIAS := 2
const MAX_ATIVAS := 2

var main
var pontos := 0
var acesas := 0
## [[id da bênção, amanheceres que faltam], ...]
var ativas: Array = []
var no: Node3D
var _luz: OmniLight3D
var _chama: Node3D
var _placa: Label3D
var _sincronizada := false  # convidado: a primeira foto só conta como estava, sem festa


class Ponto extends Node3D:
	var hit_radius := 1.0


func _ready() -> void:
	no = Ponto.new()
	no.name = "PiraOferenda"
	no.set_meta("pira", true)
	main.add_child(no)
	no.global_position = Vector3(POSICAO.x, main.altura(POSICAO), POSICAO.z)
	# braseiro de pedra (o mesmo fogareiro da forja nível 3, maior), com a chama saindo do leito de brasas (a 0,84 m)
	Tripo.peca(no, "pr_fogareiro", 1.033, Vector3.ZERO, 0.4)
	_chama = Fx.fogo(no, Vector3(0, 0.93, 0), 1.2)
	Fx.embers(no, Vector3(0, 1.05, 0), 0.35, 8)
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1.0, 0.55, 0.2)
	_luz.omni_range = 6.0
	_luz.position = Vector3(0, 1.8, 0)
	no.add_child(_luz)
	_placa = Util.sign_label(no, "Pira de Oferenda  (F)", Vector3(0, 2.8, 0))
	_aplicar_visual()


func pontos_ocupados() -> Array[Vector3]:
	return [POSICAO]


func estacoes() -> Array:
	return [no] if no != null else []


func eh_estacao(n) -> bool:
	return n != null and n == no


func texto_prompt(_n) -> String:
	return "F: Pira de Oferenda (%d de %d)" % [pontos, meta()]


## Pontos para o próximo acendimento: cresce a cada vez e com o número de jogadores.
func meta() -> int:
	var n: int = main.jogadores_na_partida() if main.has_method("jogadores_na_partida") else 1
	var base := float(META_BASE) * (1.0 + META_POR_ACESA * float(acesas))
	return int(ceil(base * (1.0 + main.CUSTO_POR_JOGADOR * float(n - 1)) / 10.0) * 10)


## Com as 2 bênçãos acesas, guarda no máximo uma pira cheia para quando abrir vaga.
func aceita() -> bool:
	return ativas.size() < MAX_ATIVAS or pontos < meta()


func tem(id: String) -> bool:
	for a in ativas:
		if String(a[0]) == id:
			return true
	return false


func interagir(_who, _n) -> void:
	abrir()


func abrir() -> void:
	var texto := "Ofereça o que sobra. Quando a pira encher, a equipe toda ganha uma Bênção do Sino que ainda não tem, por dois dias e duas noites."
	texto += "\nPontos: %d de %d  ·  madeira, pedra e sal valem 1; brasa vale 2." % [pontos, meta()]
	if ativas.size() >= MAX_ATIVAS:
		texto += "\nJá há %d bênçãos da pira. Ela guarda até uma pira cheia e acende sozinha quando uma acabar." % MAX_ATIVAS
	var opcoes: Array = []
	for k in LOTE:
		var tem_k: int = Game.total(k)
		var qtd: int = mini(int(LOTE[k]), tem_k)
		var rotulo := "Oferecer %d %s" % [qtd if qtd > 0 else int(LOTE[k]), Game.NOMES_ESTOQUE.get(k, k)]
		var o: Dictionary = main._opt(rotulo, qtd > 0 and aceita(), oferecer.bind(k, qtd), Color.WHITE, k)
		var da := (qtd if qtd > 0 else int(LOTE[k])) * int(VALOR[k])
		o.merge({"nome": String(Game.NOMES_ESTOQUE.get(k, k)).capitalize(), "forma": "quadro", "estado": "+%d" % da, "verbo": "Oferecer", "grupo": "Oferendas", "grupo_nota": "brasa vale o dobro",
			"custo": {k: qtd if qtd > 0 else int(LOTE[k])},
			"ficha": {"titulo": rotulo, "tipo": "Oferenda para a pira", "stats": [["Pira", pontos + da, pontos, false, " / %d" % meta(), meta()]],
				"nota": "Quando encher, a equipe toda ganha uma Bênção do Sino.",
				"aviso": "A pira está cheia. Espere uma bênção se apagar." if not aceita() else ""}})
		opcoes.append(o)
	for a in ativas:
		var b: Dictionary = Game.BENCAOS[String(a[0])]
		var ate: String = "até o próximo amanhecer" if int(a[1]) <= 1 else "mais %d amanheceres" % int(a[1])
		opcoes.append(main._cartao("%s (%s)" % [b["nome"], ate], false, Callable(), "sino", {"nome": b["nome"], "estado": ate, "selo": "uso", "grupo": "Acesas agora",
			"ficha": {"titulo": b["nome"], "tipo": "Bênção da pira, vale para a equipe toda", "texto": [["Efeito", b["desc"]]]}}))
	opcoes.append(main._opt("Fechar", true, Callable()))
	main.menu.open("Pira de Oferenda", texto, opcoes)


## Gasta da mochila de quem oferece (depois do Baú da Vila) e soma os pontos. Acende se encher.
func oferecer(k: String, qtd: int) -> void:
	qtd = mini(qtd, Game.total(k))
	if not aceita():
		main.hud.toast("A pira está cheia. Espere uma bênção se apagar.")
		return
	if qtd <= 0 or not Game.pay_cost({k: qtd}):
		main.hud.toast("Falta material.")
		return
	pontos += qtd * int(VALOR.get(k, 1))
	Fx.play("forja")
	Festa.oferta(main, no.global_position + Vector3(0, 1.4, 0))
	var acendeu := false
	if pontos >= meta() and ativas.size() < MAX_ATIVAS:
		acendeu = acender()
	_aplicar_visual()
	if not acendeu:
		abrir()


## Escolhe uma bênção que o grupo ainda não tem (nem da votação, nem da pira) e dá a todos.
func acender() -> bool:
	var livres: Array = []
	for id in Game.BENCAOS:
		if not main.bencaos.has(id) and not tem(id):
			livres.append(id)
	if livres.is_empty():
		return false
	pontos -= meta()
	acesas += 1
	var id: String = livres[main.rng.randi() % livres.size()]
	ativas.append([id, DIAS])
	main._aplicar_bencaos()
	var b: Dictionary = Game.BENCAOS[id]
	var texto := "A Pira de Oferenda acendeu!\n%s: %s (dois dias)" % [b["nome"], b["desc"]]
	Fx.play("sino", 0.0, 0.0)
	Fx.shake(0.15)
	if no != null:
		Festa.pira(main, no.global_position)
	main.aviso_para_todos(texto, true)
	return true


## Ao amanhecer: conta um dia das bênçãos da pira e apaga as que acabaram.
func amanhecer() -> void:
	var mudou := false
	for a in ativas.duplicate():
		a[1] = int(a[1]) - 1
		if int(a[1]) <= 0:
			ativas.erase(a)
			mudou = true
			main.aviso_para_todos("A bênção da pira se apagou: %s." % Game.BENCAOS[String(a[0])]["nome"], false)
	if mudou:
		main._aplicar_bencaos()
	# o que sobrou da oferenda acende sozinho quando abre vaga
	if pontos >= meta() and ativas.size() < MAX_ATIVAS:
		acender()
	_aplicar_visual()


func _aplicar_visual() -> void:
	if no == null:
		return
	var cheio := clampf(float(pontos) / float(maxi(1, meta())), 0.0, 1.0)
	if _luz != null:
		_luz.light_energy = 0.4 + 1.2 * cheio + (1.2 if not ativas.is_empty() else 0.0)
	if _chama != null:
		_chama.scale = Vector3.ONE * (0.6 + 0.4 * cheio + (0.3 if not ativas.is_empty() else 0.0))


# ---------------------------------------------------------------- rede e salvar

func foto() -> Array:
	return [pontos, acesas, ativas]


func aplicar_rede(f: Array) -> void:
	if f.size() < 3:
		return
	var antes := ativas.duplicate(true)
	if _sincronizada and no != null and Array(f[2]).size() > ativas.size():
		Festa.pira(main, no.global_position)
	elif _sincronizada and no != null and int(f[0]) > pontos:
		Festa.oferta(main, no.global_position + Vector3(0, 1.4, 0))
	_sincronizada = true
	pontos = int(f[0])
	acesas = int(f[1])
	ativas = Array(f[2]).duplicate(true)
	if antes != ativas:
		main._aplicar_bencaos()
	_aplicar_visual()
