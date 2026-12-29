## Mascotes dos colossos: quando um colosso cai, cada jogador tem uma chance muito baixa de ganhar a
## versão mascote dele. O mascote fica na conta e acompanha o jogador em todas as temporadas seguintes
## (escolha qual no lobby, em Personagem). Não luta: ajuda o dono numa coisa pequena ("ajuda") e leva carga ao Baú da
## Vila (pets.gd).
## A Ruininha é a exceção: vem da Ruína Andante, a andarilha rara (ruina_andante.gd).
## No coop, o anfitrião sorteia para cada jogador e avisa o sortudo; cada um guarda na própria conta.
## O mascote ativo de cada jogador vai na fotografia rápida e cada computador desenha o seu.
extends Node

const MascoteCorpo = preload("res://scripts/mascote_corpo.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")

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


func donos() -> Array:
	var r: Array = Save.account.get("mascotes", [])
	return r


func tem(id: String) -> bool:
	return donos().has(id)


func ativo() -> String:
	var a := String(Save.account.get("mascote", ""))
	return a if tem(a) else ""


func escolher(id: String) -> void:
	Save.account["mascote"] = id if (id == "" or tem(id)) else ""
	Save.save_account()
	if main != null and main.player != null:
		main.player.mascote = ativo()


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
		main.player.mascote = id
		main.hud.show_message("Sorte rara! %s deixou um mascote: %s!\n%s Ele vai com você em todas as temporadas." % [_nome_colosso(id), MASCOTES[id]["nome"], MASCOTES[id]["ajuda"]], 8.0)
		Fx.play("sino", -2.0, 0.0)
		Bichos.mascote(main, main.player.global_position + Vector3(0, 2.0, 0), MASCOTES[id]["brilho"])
	return true


## Anfitrião: o colosso `kind` caiu. Sorteia para cada jogador.
func colosso_caiu(kind: String, rng: RandomNumberGenerator) -> void:
	if not MASCOTES.has(kind):
		return
	var chance := CHANCE_SILENCIO if kind == "silencio" else CHANCE
	for p in get_tree().get_nodes_in_group("players"):
		sortear_para(p, kind, chance, rng)


## Anfitrião: uma chance para o jogador `p` ganhar o mascote `id` (guardado na conta dele).
func sortear_para(p, id: String, chance: float, rng: RandomNumberGenerator) -> void:
	if rng.randf() >= chance:
		return
	if p == main.player:
		ganhar(id)
	elif Rede.host():
		Rede.sinal.rpc_id(p.peer_id, "mascote", 1, [id])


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
		main.player.mascote = ativo()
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
		if n == null or not is_instance_valid(n) or String(n.get_meta("id")) != id:
			if n != null and is_instance_valid(n):
				n.queue_free()
			n = _criar(id)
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


func _criar(id: String) -> Node3D:
	return MascoteCorpo.criar(main, id, MASCOTES[id], ALTURA)
