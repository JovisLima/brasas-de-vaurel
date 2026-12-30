## A Ordem do Pavio Apagado: a seita que acha que o silêncio da névoa é paz. Aqui ficam quando ela vem, o que os membros
## têm em comum, o duelo com a Irmã Calada na véspera do Silêncio, a proposta dela (o grupo vota) e o fim que ela muda.
## Cada membro tem o seu script em scripts/ordem/; o Pavio Apagado continua em enemy.gd. Lógica no anfitrião; os convidados
## recebem os desenhos por "ordem" (impactos.gd) e a escolha pelas recompensas da partida (Game.unlocks).
extends Node

const Util = preload("res://scripts/util.gd")
const Enemy = preload("res://scripts/enemy.gd")
const Vfx = preload("res://scripts/ordem/vfx.gd")
const Irma = preload("res://scripts/ordem/irma_calada.gd")
const CenaDaIrma = preload("res://scripts/ordem/cena_da_irma.gd")

const Fundo = preload("res://scripts/bicho_fundo.gd")
const SCRIPTS := {
	"sabotador": preload("res://scripts/ordem/sabotador.gd"),
	"abafador": preload("res://scripts/ordem/abafador.gd"),
	"portador_cinza": preload("res://scripts/ordem/portador.gd"),
	"irma_calada": Irma,
	# os das Fendas Profundas (DLC)
	"sineiro_afundado": Fundo, "arrasta_corrente": Fundo, "isca_palida": Fundo, "porteiro_bronze": Fundo, "cicatriz": Fundo, "coro_fundo": Fundo,
	"vaza_bronze": Fundo, "sineta": Fundo, "enguia": Fundo, "revoada": Fundo, "carcereiro": Fundo, "vidreiro": Fundo, "cicatriz_filhote": Fundo,
	"sineiro_mor": Fundo, "isca_mae": Fundo, "porteiro_rei": Fundo, "cicatriz_velha": Fundo,
}
const MEMBROS := ["pavio", "sabotador", "abafador", "portador_cinza", "irma_calada"]

## Com a segunda leva das noites sem colosso: [tipo, da noite, quantos, da noite em que vem mais um].
const CELULA := [["sabotador", 6, 1, 13], ["abafador", 7, 1, 17], ["portador_cinza", 9, 1, 18], ["pavio", 6, 2, 11]]
const DESDE := 6
## Mais um Sabotador a partir de tantos jogadores.
const GRUPO := 4

## Dentro do círculo do Abafador as recargas correm a esta velocidade.
const RECARGA := 0.4
## Quanto o dedo nos lábios da Irmã Calada tranca as habilidades (s).
const CALADO := 3.0
## A cinza do Portador: dano a mais e por quanto tempo.
const FERVOR := 1.25
const FERVOR_S := 6.0
## O mundo mudo, em oitavas do filtro (fx.gd, abafar_area): perto do Abafador e perto da Irmã Calada.
const MUDO_ABAFADOR := 10.0
const MUDO_IRMA := 8.7
const MUDO_LONGE := 34.0

## Quem vem com ela.
const ESCOLTA := ["pavio", "pavio", "abafador", "portador_cinza"]
const PREMIO_BRASA := 30

const VENCIDA := "ordem:vencida"
const TOCAR := "ordem:tocar"
const CALAR := "ordem:calar"

const TITULO := "A proposta da Irmã Calada"
const PROPOSTA := "Ela pousa o apagador no chão, se ajoelha e fala com as mãos. Um Pavio traduz, baixinho:\n\n\"O Sino-Mãe não rachou sozinho. Ele prendia uma coisa lá embaixo, e cada badalada aperta o nó. O que vocês chamam de Silêncio é a ferida que esse nó abriu. Amanhã ele sobe. Toquem, e a névoa recua, e o nó continua. Ou deixem o sino calar uma vez, e vejam o que há no fundo.\""
## Para quem comprou o bronze do Tobias (pistas.gd): Alvorém era a vila dela.
const PROPOSTA_BRONZE := "\n\nAntes de se levantar, ela vê o pedaço de bronze de Alvorém. Passa o dedo sobre o nome, devagar, e fecha a mão. Esse sinal o Pavio não traduz."
const TEMPO := 40.0

var main
var irma = null  # o nó dela, na luta ou ajoelhada (em toda máquina)
var cena: Node  # o mosaico que conta quem ela é, antes da noite dela
var _fervor := {}
var _rng := RandomNumberGenerator.new()
var _mudo := 0.0
var _confere := 0.0
var _volta_dela := 2.0

# a votação da proposta (anfitrião)
var aberta := false
var votos := {}
var resta := 0.0


## O script de cada monstro comum: o da Ordem, ou o de sempre.
static func script_de(kind: String) -> GDScript:
	return SCRIPTS.get(kind, Enemy)


func _ready() -> void:
	cena = CenaDaIrma.new()
	cena.main = main
	add_child(cena)


func eh_da_ordem(e) -> bool:
	return String(e.kind) in MEMBROS


func calar() -> bool:
	return Game.unlocks.has(CALAR)


func escolheu() -> bool:
	return Game.unlocks.has(CALAR) or Game.unlocks.has(TOCAR)


func _process(delta: float) -> void:
	_ouvir(delta)
	if Rede.cliente():
		if resta > 0.0:
			_contar(delta)
		return
	for e in _fervor.keys():
		_fervor[e] -= delta
		if not is_instance_valid(e):
			_fervor.erase(e)
		elif _fervor[e] <= 0.0:
			e.damage /= FERVOR
			_fervor.erase(e)
	if aberta and not Rede.solo():
		_contar(delta)
	_confere -= delta
	if _confere <= 0.0:
		_confere = 0.5
		_conferir()


## A partida foi salva entre a queda dela e a resposta (ou depois do "calar"): ela volta para junto do sino.
func _conferir() -> void:
	if main.state != "playing" or main.preparo or main.montando or is_instance_valid(irma) or not Game.unlocks.has(VENCIDA) or Game.unlocks.has(TOCAR):
		return
	if main.sem_fim:
		return
	_volta_dela -= 0.5
	if _volta_dela > 0.0:
		return
	_por_junto_do_sino()
	if not escolheu():
		propor()


func _por_junto_do_sino() -> void:
	var onde: Vector3 = main.bell.global_position + Vector3(4.6, 0, 5.2)
	var e = main._make_enemy("irma_calada", onde)
	e.ajoelhar()
	e.global_position = Vector3(onde.x, main.altura(onde) + 0.05, onde.z)
	var para: Vector3 = main.bell.global_position - onde
	e.visual.rotation.y = Util.yaw_for(Vector3(-para.x, 0, 1.0).normalized())


# ---------------------------------------------------------------- quando a Ordem vem

## A Ordem mudou de lado: na noite do Silêncio ninguém dela ataca quem aceitou a proposta.
func quem_vem(kind: String) -> String:
	return "enfumado" if kind == "pavio" and calar() else kind


## Quem vem na noite `n`, com `jogadores` na partida: lista de tipos (vazia se a Ordem não vem).
func celula(n: int, jogadores: int) -> Array:
	var l: Array = []
	if n < DESDE or main.chefe_da_noite(n) != "" or noite_da_irma(n) or calar():
		return l
	for c in CELULA:
		if n >= int(c[1]):
			var q := int(c[2]) + (1 if n >= int(c[3]) else 0)
			if c[0] == "sabotador" and jogadores >= GRUPO:
				q += 1
			for i in q:
				l.append(c[0])
	return l


## Anfitrião: a segunda leva chegou (main._chegar_levas). O sorteio é próprio, para a mesma semente dar as mesmas noites.
func na_leva() -> void:
	var l := celula(main.day, main.jogadores_na_partida())
	if l.is_empty():
		return
	_rng.seed = hash([int(main.semente), main.day, "ordem"])
	var rampas: Array = main.relevo.rampas
	var i := _rng.randi() % rampas.size()
	for kind in l:
		# o Sabotador vem sozinho, por outro lado
		var r: Dictionary = rampas[(i + 1) % rampas.size() if kind == "sabotador" else i]
		_nascer(kind, main._no_pe_da_rampa(r))
	main.aviso_para_todos("A Ordem do Pavio Apagado veio com esta leva. Fique de olho nos portões, por dentro.", false)


func _nascer(kind: String, onde: Vector3):
	var e = main._make_enemy(kind, onde)
	e.Inimigos.surge(e)
	return e


# ---------------------------------------------------------------- o que os membros fazem

## Um círculo de Abafador cala `pos`? Cada máquina confere pelos que ela enxerga.
func silencio_em(pos: Vector3) -> bool:
	for a in get_tree().get_nodes_in_group("abafadores"):
		if a.cala(pos):
			return true
	return false


## A velocidade das recargas de `p` agora.
func recarga(p) -> float:
	return RECARGA if silencio_em(p.global_position) else 1.0


## A cinza do Portador pegou em `e`.
func fortalecer(e) -> void:
	if not _fervor.has(e):
		e.damage *= FERVOR
	_fervor[e] = FERVOR_S


## O dedo nos lábios caiu: quem está em algum dos círculos leva o dano e fica sem habilidades.
func calar_em(onde: Array, raio: float, dano: float, de: Node3D) -> void:
	var quem: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or p.esquiva_left > 0.0:
			continue
		for o: Vector3 in onde:
			if Util.flat_dist(p.global_position, o) < raio and absf(p.global_position.y - o.y) < Util.ANDAR:
				quem.append(p.peer_id if p.remoto else Rede.meu_id())
				p.take_damage(dano, de)
				break
	mostrar("calou", onde[0] if not onde.is_empty() else Vector3.ZERO, [onde, raio, quem])


## O que se ouve: perto do Abafador e, muito mais, perto da Irmã Calada, o mundo fica mudo.
func _ouvir(_delta: float) -> void:
	var quer := 0.0
	var p = main.player
	if p != null and is_instance_valid(p) and p.is_inside_tree() and main.state == "playing":
		if is_instance_valid(irma) and irma.modo != Irma.AJOELHADA and irma.health > 0.0 and Util.flat_dist(irma.global_position, p.global_position) < MUDO_LONGE:
			quer = MUDO_IRMA
		elif silencio_em(p.global_position):
			quer = MUDO_ABAFADOR
	if quer != _mudo:
		_mudo = quer
		Fx.abafar_area(quer)


func _exit_tree() -> void:
	if _mudo != 0.0:
		Fx.abafar_area(0.0)


# ---------------------------------------------------------------- desenhos em todas as máquinas

## Um membro faz o gesto `nome` por `tempo` s, aqui e nos convidados.
func gesto(e, nome: String, tempo: float) -> void:
	mostrar("gesto", e.global_position, [e.get_instance_id(), nome, tempo], e)


func mostrar(qual: String, pos: Vector3, args: Array, e = null) -> void:
	desenhar(qual, pos, args, e)
	if Rede.host():
		Rede.a_todos(&"efeito", ["ordem", pos, [qual, args]])


func desenhar(qual: String, pos: Vector3, args: Array, e = null) -> void:
	match qual:
		"gesto":
			if e == null:
				e = main.inimigos_rede.get(int(args[0]))
			if e != null and is_instance_valid(e) and e.modelo != null:
				e.modelo.especial(String(args[1]), float(args[2]))
		"tranca":
			Vfx.tranca(main, pos)
		"bencao":
			Vfx.bencao(main, pos, float(args[0]), args[1])
		"passo":
			Vfx.passo(main, pos, args[0])
		"varrida":
			Vfx.varrida(main, pos, args[0], float(args[1]), float(args[2]))
		"marcas":
			for o: Vector3 in args[0]:
				Vfx.marca(main, o, float(args[1]), float(args[2]))
		"calou":
			for o: Vector3 in args[0]:
				Vfx.calou(main, o, float(args[1]))
			if Rede.meu_id() in Array(args[2]):
				main.player.calar(CALADO)
		"ecos":
			for d in args[0]:
				Vfx.eco(main, d[0], d[1], float(args[1]), float(args[2]), float(args[3]))
		"vencida":
			main.conquistas.ganhar("irma_calada")
		"se_foi":
			Vfx.passo(main, pos, pos)
		"cena":
			if args[0]:
				cena.abrir()
			else:
				cena.soltar()


# ---------------------------------------------------------------- a Irmã Calada

## Ela vem nesta noite? A véspera da Noite Final, uma vez por temporada.
func noite_da_irma(n: int = -1) -> bool:
	return (main.day if n < 0 else n) == main.FINAL_NIGHT - 1 and not main.sem_fim and not Game.unlocks.has(VENCIDA)


func texto_da_noite() -> String:
	return "Noite %d · A Irmã Calada\nTudo ficou quieto. A líder da Ordem do Pavio Apagado vem buscar a voz do sino.\nEla luta sem som nenhum: olhe os desenhos no chão." % main.day


## Anfitrião: anoiteceu (main._start_night).
func anoitecer() -> void:
	if noite_da_irma():
		var i := absi(hash([int(main.semente), "irma"])) % int(main.relevo.rampas.size())
		var r: Dictionary = main.relevo.rampas[i]
		for kind in ESCOLTA:
			_nascer(kind, main._no_pe_da_rampa(r))
		_nascer("irma_calada", main._no_pe_da_rampa(r))
	elif main.day >= main.FINAL_NIGHT and na_luta() != null:
		# ninguém a venceu até a Noite Final: ela desiste da conversa
		mostrar("se_foi", irma.global_position, [])
		irma.queue_free()
		irma = null
		main.aviso_para_todos("A Irmã Calada foi embora sem resposta. O sino vai tocar.", false)


## Ela acabou de entrar no mapa (main._make_enemy ou, no convidado, main._aplicar_inimigos).
func chegou(e, nova: bool) -> void:
	irma = e
	if nova:
		e.max_health *= main.fator_coop(Irma.COOP.x, Irma.COOP.y)
		e.health = e.max_health


## Ela, se está lutando (nulo se não veio, se já se ajoelhou ou se foi embora).
func na_luta():
	if is_instance_valid(irma) and not irma.is_queued_for_deletion() and irma.modo != Irma.AJOELHADA and irma.health > 0.0:
		return irma
	return null


## Quem está no mapa mas fora da luta: os convidados também precisam enxergar.
func fora_da_luta() -> Array:
	return [irma] if is_instance_valid(irma) and not irma.is_queued_for_deletion() and irma.modo == Irma.AJOELHADA else []


## Anfitrião: ela caiu de joelhos.
func vencida(e) -> void:
	irma = e
	Game.unlocks[VENCIDA] = true
	main.bestiario.inimigo_caiu("irma_calada")
	Game.add("brasa", PREMIO_BRASA)
	main.progressao.dar_xp_todos(main.ProgressaoScript.XP["colosso"])
	mostrar("vencida", e.global_position, [])
	main.aviso_para_todos("A Irmã Calada se ajoelhou.\nEla não quer mais lutar: quer falar.  +%d brasa" % PREMIO_BRASA, true, 5.0)
	get_tree().create_timer(4.5, false).timeout.connect(propor)


# ---------------------------------------------------------------- a proposta

func propor() -> void:
	if aberta or escolheu() or main.state != "playing" or Rede.cliente():
		return
	aberta = true
	votos = {}
	resta = TEMPO
	main.fechar_telas()
	main.menu.open(TITULO, texto(), _opcoes(1), false)
	main.menu.abriu_sozinha()
	for peer in main.remotos:
		main._como(peer, func() -> void: main.menu.open(TITULO, texto(), _opcoes(peer), false))


func texto() -> String:
	var t := PROPOSTA + (PROPOSTA_BRONZE if main.pistas.tem_pedaco() else "")
	return t if Rede.solo() else t + "\n\nO grupo vota: vale a mais votada (%d s). Empate toca o sino." % ceili(maxf(resta, 0.0))


func _opcoes(peer: int) -> Array:
	return [
		main._opt("Tocar o sino: a névoa recua de Vaurel, e o que está preso continua preso.", true, votar.bind(peer, false), Color(1.0, 0.78, 0.4)),
		main._opt("Calar o sino: descobrir o que há no fundo da névoa. A Ordem para de atacar vocês.", true, votar.bind(peer, true), Color(0.72, 0.78, 1.0)),
	]


func votar(peer: int, cala: bool) -> void:
	if not aberta:
		return
	votos[peer] = cala
	if peer == 1 and not Rede.solo():
		main.hud.toast("Seu voto: calar o sino." if cala else "Seu voto: tocar o sino.")
	if votos.size() >= 1 + main.remotos.size():
		_fechar()


## Os segundos da votação. No convidado é só a conta que aparece no menu dele (main.mostrar_menu_remoto).
func _contar(delta: float) -> void:
	var antes := ceili(resta)
	resta -= delta
	if resta <= 0.0:
		if not Rede.cliente():
			_fechar()
	elif ceili(resta) != antes and main.menu.is_open and main.menu.title_label.text == TITULO:
		main.menu.info.text = texto()


## O Sino caiu com a proposta aberta: não há mais o que responder.
func cancelar() -> void:
	aberta = false
	resta = 0.0


func _fechar() -> void:
	var a_favor := votos.values().count(true)
	var sem_voto: Array = main.remotos.keys().filter(func(p) -> bool: return not votos.has(p))
	aberta = false
	resta = 0.0
	if main.menu.is_open and main.menu.title_label.text == TITULO:
		main.menu.close()
	escolher(a_favor * 2 > votos.size())
	for peer in sem_voto:
		# quem não votou ainda está com o menu aberto: ele vira o do resultado, que se fecha
		main._como(peer, func() -> void: main.menu.open(TITULO, resultado(), [main._opt("Ok", true, Callable())], true))


func escolher(cala: bool) -> void:
	Game.unlocks[CALAR if cala else TOCAR] = true
	if not cala and is_instance_valid(irma):
		mostrar("se_foi", irma.global_position, [])
		irma.queue_free()
		irma = null
	main.aviso_para_todos(resultado(), true, 8.0)
	main._salvar_meio_se_der()


func resultado() -> String:
	if calar():
		return "O grupo vai calar o sino.\nA Ordem baixa os apagadores e a Irmã Calada fica ao lado de vocês. Amanhã o Silêncio sobe."
	return "O grupo vai tocar o sino.\nA Irmã Calada faz que sim com a cabeça e some na névoa. Amanhã o Silêncio sobe."


# ---------------------------------------------------------------- os dois finais

func cena_final() -> String:
	return "final_calar" if calar() else "final"


## A frase da vitória, no anfitrião e no convidado.
func frase_do_fim() -> String:
	return "O Sino-Brasa se calou, e o Silêncio se fechou como uma ferida. A névoa se abriu sobre as vilas antigas." if calar() \
		else "O Silêncio foi calado. O Sino-Brasa toca sobre Vaurel."


## Cada jogador guarda na conta os finais que viu.
func fim_visto() -> void:
	var qual := "calar" if calar() else "tocar"
	var l := Array(Save.account.get("finais", []))
	if not qual in l:
		l.append(qual)
		Save.account["finais"] = l
		Save.save_account()
	if calar():
		main.conquistas.ganhar("calar")
