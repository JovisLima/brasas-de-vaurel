## Mascotes dos colossos: quando um colosso cai, cada jogador tem uma chance muito baixa de ganhar a
## versão mascote dele. O mascote fica na conta e acompanha o jogador em todas as temporadas seguintes
## (escolha qual no lobby, em Personagem). Não luta: ajuda o dono numa coisa pequena ("ajuda") e leva carga ao Baú da
## Vila (pets.gd).
## A Ruininha é a exceção: vem da Ruína Andante, a andarilha rara (ruina_andante.gd).
## No coop, o anfitrião sorteia para cada jogador e avisa o sortudo; cada um guarda na própria conta.
## O mascote ativo de cada jogador vai na fotografia rápida e cada computador desenha o seu.
##
## Essências: quem já tem o mascote de um colosso pode ganhar 1 essência dele a cada vitória (chance em
## Game.DIFICULDADES "essencia"; depois de SECA vitórias sem nenhuma, a próxima é certa; mascote repetido vale 1 certa).
## Com CRESCE[0] ele cresce, com CRESCE[1] chega ao tamanho máximo e brilha, e com COMPLETO abre a prova final: no dia do
## colosso, no Sino-Brasa, o dono pede que ele suba na forma mais forte (só nas dificuldades com "prova"). Venceu, a
## montaria de MONTARIA fica na conta para sempre e o mascote continua dele.
## As essências moram na conta (Save.account "essencias" e "essencias_seca"): o anfitrião sorteia e cada computador guarda.
extends Node

const MascoteCorpo = preload("res://scripts/mascote_corpo.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")
const Montarias = preload("res://scripts/montarias.gd")

const CRESCE := [3, 6]
const COMPLETO := 10
const SECA := 4
## Tamanho do mascote em cada fase (pequeno, crescido, máximo).
const PORTE := [1.0, 1.45, 1.9]
## A montaria (bicho.ESPECIES) que cada mascote vira depois da prova. Os que não estão aqui ainda não têm montaria:
## juntam as essências e esperam.
const MONTARIA := {"silencio": "silencinho"}
## O colosso na forma da prova: quanto a mais de vida e de dano, por cima da dificuldade.
const PROVA_VIDA := 1.35
const PROVA_DANO := 1.2

## Chance de cada jogador ganhar o mascote quando o colosso cai (o Silêncio é ainda mais raro).
const CHANCE := 0.03
const CHANCE_SILENCIO := 0.015
## "voa": altura do voo em metros (sem isso, anda no chão); "deita": o corpo acompanha a ladeira (quatro patas ou mais);
## "ajuda": o que ele faz pelo dono (as regras estão em pets.gd);
## "rastro": o que se solta dele (Bichos.rastro), na cor "brilho"; "luz": cor da luz da noite, se não
## for a do "brilho".
const MASCOTES := {
	"carapacu": {"nome": "Carapacinho", "desc": "Um caranguejo encouraçado de gelo, com uma torre em ruínas nas costas.",
		"ajuda": "Segura o calor: você aguenta 25 s em terra quente sem se queimar.",
		"brilho": Color(0.72, 0.9, 1.0), "rastro": "geada", "deita": true},
	"tecelao": {"nome": "Tecelãozinho", "desc": "Uma aranha de osso que fia a cinza do caminho enquanto anda ao seu lado.",
		"ajuda": "Clareia bem mais à sua volta, de noite e na Fenda.",
		"brilho": Color(0.72, 0.62, 1.0), "rastro": "fio", "deita": true},
	"mae_lodo": {"nome": "Lodinha", "desc": "Uma fera do charco, com galhada de raízes e seiva acesa entre o musgo.",
		"ajuda": "O lodo não segura você, e qualquer outra lentidão pesa metade.",
		"brilho": Color(0.72, 0.95, 0.4), "luz": Color(1.0, 0.8, 0.45), "rastro": "luzes", "deita": true},
	"eco": {"nome": "Ecozinho", "desc": "Um golem de arenito do cânion, com brasa viva nas rachaduras.",
		"ajuda": "Aponta os minérios e cristais mais perto, de dia.",
		"brilho": Color(1.0, 0.5, 0.18), "rastro": "brasas"},
	"arauto": {"nome": "Badalinho", "desc": "Um cavaleiro de bronze. Os sinos dele tocam baixinho quando você corre.",
		"ajuda": "Avisa de que lado vem a próxima leva da noite.",
		"brilho": Color(1.0, 0.76, 0.36), "rastro": "luzes"},
	"ruina": {"nome": "Ruininha", "desc": "Uma casa em ruínas que anda, com a lareira acesa e o sino rachado no peito.",
		"ajuda": "Carrega 25 kg da sua mochila.",
		"brilho": Color(1.0, 0.6, 0.25), "rastro": "brasas"},
	"silencio": {"nome": "Silencinho", "desc": "Um dragão de sombra que voa ao seu lado. Quase ninguém tem.",
		"ajuda": "Mostra baús fechados e segredos por perto, de dia.",
		"brilho": Color(0.5, 0.44, 0.78), "rastro": "sombra", "voa": 1.35},
}
## Altura em metros de um mascote sem modelo próprio em inimigo_tripo.gd (os outros têm a sua lá).
const ALTURA := 0.75

var main
## peer -> nó do mascote que segue aquele jogador.
var nos := {}
## Anfitrião: o colosso chamado para a prova nesta noite ("" = nenhum) e o que cada convidado disse que pode provar.
var prova := ""
var prontos := {}


func donos() -> Array:
	var r: Array = Save.account.get("mascotes", [])
	return r


func tem(id: String) -> bool:
	return donos().has(id)


## Quem está com o jogador agora. Com a montaria do próprio mascote por perto, o pequeno não aparece: os dois são o mesmo.
func ativo() -> String:
	var a := String(Save.account.get("mascote", ""))
	return a if tem(a) and not grande(a) else ""


## O mascote `id` está andando com o dono como montaria?
static func grande(id: String) -> bool:
	return MONTARIA.has(id) and Montarias.ativa_da_conta() == MONTARIA[id]


func escolher(id: String) -> void:
	Save.account["mascote"] = id if (id == "" or tem(id)) else ""
	if grande(id):
		Save.account["montaria"] = ""  # quis o pequeno: o grande vai para o estábulo
	Save.save_account()
	_no_jogador()


func _no_jogador() -> void:
	if main != null and main.player != null:
		main.player.mascote = ativo()
		main.player.mascote_fase = fase(ativo())


## Guarda um mascote novo na conta e já deixa ele ativo. Devolve false se já tinha.
func ganhar(id: String) -> bool:
	if not MASCOTES.has(id) or tem(id):
		return false
	var lista: Array = donos().duplicate()
	lista.append(id)
	Save.account["mascotes"] = lista
	Save.account["mascote"] = id
	Save.save_account()
	if main != null and main.conquistas != null:
		main.conquistas.conferir_conta()
	if main != null and main.player != null:
		_no_jogador()
		main.hud.show_message("Sorte rara! %s deixou um mascote: %s!\n%s Ele vai com você em todas as temporadas." % [_nome_colosso(id), MASCOTES[id]["nome"], MASCOTES[id]["ajuda"]], 8.0)
		Fx.play("sino", -2.0, 0.0)
		Bichos.mascote(main, main.player.global_position + Vector3(0, 2.0, 0), MASCOTES[id]["brilho"])
	return true


## Anfitrião: o colosso `kind` caiu. Sorteia para cada jogador e, se era a prova, entrega a montaria a quem estava pronto.
func colosso_caiu(kind: String, rng: RandomNumberGenerator, era_prova := false) -> void:
	if not MASCOTES.has(kind):
		return
	var chance := CHANCE_SILENCIO if kind == "silencio" else CHANCE
	prova = ""
	for p in get_tree().get_nodes_in_group("players"):
		if era_prova and prontos_de(p.peer_id).has(kind):
			main.montarias.na_conta(p, MONTARIA[kind])
			main.montarias.trocar(p, MONTARIA[kind], true)  # a que estava com ele vai para o estábulo e o grande aparece
		sortear_para(p, kind, chance, rng)


## Anfitrião: uma vitória de `p` contra o dono do mascote `id`. Quem não tem o mascote concorre a ele; quem já tem, a uma
## essência. Quem sabe o que já está na conta é o computador de cada um: ele recebe os sorteios e resolve (`vitoria`).
func sortear_para(p, id: String, chance: float, rng: RandomNumberGenerator) -> void:
	var caiu := rng.randf() < chance
	# fora do `rng` da partida: a mesma semente continua dando a mesma partida
	var essencia := randf() < float(main.dif().get("essencia", 0.33))
	if p == main.player:
		vitoria(id, caiu, essencia)
	elif Rede.host():
		Rede.sinal.rpc_id(p.peer_id, "vitoria_pet", 1, [id, caiu, essencia])


## Este computador: o que a vitória deixou na conta dele.
func vitoria(id: String, caiu: bool, essencia: bool) -> void:
	if not MASCOTES.has(id):
		return
	if not tem(id):
		if caiu:
			ganhar(id)
		return
	var n := essencias(id)
	if n >= COMPLETO:
		return
	var nome := String(MASCOTES[id]["nome"])
	var seca := _na_conta("essencias_seca", id)
	if not (caiu or essencia or seca >= SECA):
		_guardar("essencias_seca", id, seca + 1)
		_dizer("Desta vez não veio essência para %s. Depois de %d vitórias sem nenhuma, a próxima é certa (%d de %d)." % [nome, SECA, seca + 1, SECA])
		return
	_guardar("essencias_seca", id, 0)
	dar_essencias(id, 1)


## Soma `n` essências ao mascote `id` e festeja se ele mudou de fase.
func dar_essencias(id: String, n: int) -> void:
	var antes := fase(id)
	_guardar("essencias", id, mini(COMPLETO, essencias(id) + n))
	_no_jogador()
	var nome := String(MASCOTES[id]["nome"])
	var tenho := essencias(id)
	var txt := "Essência para %s: %d de %d." % [nome, tenho, COMPLETO]
	if tenho >= COMPLETO:
		txt += "\n" + texto_prova(id)
	elif fase(id) > antes:
		txt += "\n" + ("%s chegou ao tamanho máximo e agora brilha!" if fase(id) == CRESCE.size() else "%s cresceu!") % nome
	else:
		_dizer(txt)
		return
	if main != null and main.player != null:
		main.hud.show_message(txt, 7.0)
		Fx.play("sino", -2.0, 0.0)
		Bichos.mascote(main, main.player.global_position + Vector3(0, 2.0, 0), MASCOTES[id]["brilho"])


func _dizer(txt: String) -> void:
	if main != null and main.player != null:
		main.hud.toast(txt)


# ---- o que está na conta (também para o lobby e o resumo da temporada)

static func _na_conta(campo: String, id: String) -> int:
	var d = Save.account.get(campo, {})
	return int(d.get(id, 0)) if d is Dictionary else 0


static func _guardar(campo: String, id: String, n: int) -> void:
	var d = Save.account.get(campo, {})
	d = d.duplicate() if d is Dictionary else {}
	d[id] = n
	Save.account[campo] = d
	Save.save_account()


static func essencias(id: String) -> int:
	return clampi(_na_conta("essencias", id), 0, COMPLETO)


## 0 = pequeno, 1 = crescido, 2 = tamanho máximo, com brilho.
static func fase(id: String) -> int:
	var n := essencias(id)
	return CRESCE.filter(func(c): return n >= c).size()


static func tem_montaria(id: String) -> bool:
	return MONTARIA.has(id) and Montarias.da_conta().has(MONTARIA[id])


## O próximo passo do mascote `id`, numa linha.
static func texto_essencias(id: String) -> String:
	var n := essencias(id)
	if tem_montaria(id):
		return "Venceu a prova: já é sua montaria."
	if n >= COMPLETO:
		return texto_prova(id)
	for i in CRESCE.size():
		if n < CRESCE[i]:
			return ("Essências: %d de %d. Com %d ele cresce." if i == 0 else "Essências: %d de %d. Com %d chega ao tamanho máximo.") % [n, COMPLETO, CRESCE[i]]
	return "Essências: %d de %d. Completas, elas abrem a prova final." % [n, COMPLETO]


static func texto_prova(id: String) -> String:
	if not MONTARIA.has(id):
		return "Essências completas! A montaria dele ainda não chegou a Vaurel, mas as essências ficam guardadas."
	return "Prova final aberta! No Sino Rachado ou acima, no dia em que o colosso dele sobe, peça a prova no Sino-Brasa."


# ---- a prova final

## Os mascotes desta conta que podem fazer a prova: essências completas e a montaria ainda por ganhar.
func prontos_da_conta() -> Array:
	return donos().filter(func(id): return MONTARIA.has(id) and essencias(id) >= COMPLETO and not tem_montaria(id))


func prontos_de(peer: int) -> Array:
	return prontos_da_conta() if peer == Rede.meu_id() else Array(prontos.get(peer, []))


## Anfitrião: o convidado `peer` disse quais mascotes dele estão prontos.
func receber_prontos(peer: int, ids: Array) -> void:
	prontos[peer] = ids.filter(func(id): return id is String and MONTARIA.has(id))


## O colosso desta noite, se `who` pode pedir a prova dele agora ("" se não).
func pode_provar(who) -> String:
	var kind: String = main.chefe_da_noite(main.day)
	if main.is_night or main.desafio.ativo or not bool(main.dif().get("prova", false)) or prova == kind:
		return ""
	return kind if prontos_de(who.peer_id).has(kind) else ""


## Opção no menu do Sino-Brasa. A prova vale para a partida inteira, e todos os que estiverem prontos ganham.
func opcao_da_prova(who) -> Dictionary:
	var kind := pode_provar(who)
	if kind == "":
		return {}
	return main._opt("Pedir a prova final de %s" % MASCOTES[kind]["nome"], true, explicar_prova.bind(who), Color(0.8, 0.72, 1.0))


func explicar_prova(who) -> void:
	var kind := pode_provar(who)
	if kind == "":
		return
	main.menu.open("Prova final", "Esta noite %s sobe na forma mais forte, para o grupo todo.\nVença sem deixar o Sino quebrar e %s vira sua montaria. O pequeno continua com você." % [_nome_colosso(kind), MASCOTES[kind]["nome"]], [
		main._opt("Começar a prova", true, pedir_prova.bind(who), Color(0.8, 0.72, 1.0)),
		main._opt("Agora não", true, Callable()),
	])


func pedir_prova(who) -> void:
	var kind := pode_provar(who)
	if kind == "":
		return
	prova = kind
	Fx.play("sino", 0.0, 0.0)
	main.aviso_para_todos("A prova final de %s começou: esta noite %s sobe na forma mais forte. Não deixem o Sino quebrar!" % [MASCOTES[kind]["nome"], _nome_colosso(kind)], true, 7.0)


## Anfitrião, ao amanhecer: a prova pedida e não feita se perde, e quem pode pedir a de hoje é avisado.
func amanheceu() -> void:
	prova = ""
	for p in get_tree().get_nodes_in_group("players"):
		var kind := pode_provar(p)
		if kind != "":
			main.montarias.avisar(p, "%s está pronto para a prova final. Peça no Sino-Brasa antes de anoitecer." % MASCOTES[kind]["nome"])


## Nome bonito do colosso para o aviso.
func _nome_colosso(kind: String) -> String:
	if kind == "ruina":
		return main.RuinaAndanteScript.NOME
	for pg in main.bestiario.PAGINAS:
		if pg[0] == kind:
			return pg[1]
	return kind


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	if not Rede.cliente():
		_no_jogador()
	var vivos := {}
	var jogadores: Array = [main.player]
	for id in main.remotos:
		if is_instance_valid(main.remotos[id]):
			jogadores.append(main.remotos[id])
	for p in jogadores:
		var chave: int = p.peer_id if p != main.player else -1
		var id: String = p.mascote
		if id == "" or not MASCOTES.has(id):
			continue
		vivos[chave] = true
		var n: Node3D = nos.get(chave)
		if n == null or not is_instance_valid(n) or String(n.get_meta("id")) != id or n.fase != p.mascote_fase:
			if n != null and is_instance_valid(n):
				n.queue_free()
			n = _criar(id, p.mascote_fase)
			n.aparecer(p)
			nos[chave] = n
		var pets = main.get("pets")
		var viagem: String = pets.estado(p.peer_id, "mascote") if pets != null else ""
		if viagem != "":
			n.levar_carga(delta, viagem)
			continue
		if n.fora:
			n.voltar(p)
		n.seguir(p, delta)
	for chave in nos.keys():
		if not vivos.has(chave):
			if is_instance_valid(nos[chave]):
				nos[chave].queue_free()
			nos.erase(chave)


func _criar(id: String, qual_fase: int) -> Node3D:
	return MascoteCorpo.criar(main, id, MASCOTES[id], ALTURA, qual_fase, PORTE[clampi(qual_fase, 0, 2)])
