## Mascotes dos colossos: quando um colosso cai, cada jogador tem uma chance muito baixa de ganhar a
## versão mascote dele. O mascote fica na conta e acompanha o jogador em todas as temporadas seguintes
## (escolha qual no lobby, em Personagem). Só enfeite: não luta e não dá bônus.
## A Ruininha é a exceção: vem da Ruína Andante, a andarilha rara (ruina_andante.gd).
## No coop, o anfitrião sorteia para cada jogador e avisa o sortudo; cada um guarda na própria conta.
## O mascote ativo de cada jogador vai na fotografia rápida e cada computador desenha o seu.
extends Node

const Modelos = preload("res://scripts/modelos.gd")
const Util = preload("res://scripts/util.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")

## Chance de cada jogador ganhar o mascote quando o colosso cai (o Silêncio é ainda mais raro).
const CHANCE := 0.03
const CHANCE_SILENCIO := 0.015
const MASCOTES := {
	"carapacu": {"nome": "Carapacinho", "desc": "Uma tartaruguinha de rocha com gelo nas costas.", "brilho": Color(0.6, 0.85, 1.0)},
	"tecelao": {"nome": "Tecelãozinho", "desc": "Puxa fiapos de cinza por onde passa.", "brilho": Color(0.75, 0.7, 1.0)},
	"mae_lodo": {"nome": "Lodinha", "desc": "Uma gotinha de lama que pula atrás de você.", "brilho": Color(0.75, 0.6, 0.35)},
	"eco": {"nome": "Ecozinho", "desc": "Um gigantinho de pedra do cânion, com veios de brasa nas costas.", "brilho": Color(0.9, 0.7, 0.5)},
	"arauto": {"nome": "Badalinho", "desc": "Toca um sininho desafinado quando você corre.", "brilho": Color(1.0, 0.7, 0.35)},
	"ruina": {"nome": "Ruininha", "desc": "Uma casinha caída que resolveu passear, com um sininho rachado no peito.", "brilho": Color(1.0, 0.62, 0.3)},
	"silencio": {"nome": "Silencinho", "desc": "Um dragãozinho de sombra. Quase ninguém tem.", "brilho": Color(0.6, 0.55, 0.9)},
}
## Altura do mascote em metros.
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
		main.hud.show_message("Sorte rara! %s deixou um mascote: %s!\n%s Ele vai com você em todas as temporadas." % [_nome_colosso(id), MASCOTES[id]["nome"], MASCOTES[id]["desc"]], 8.0)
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
			n.global_position = p.global_position + Vector3(1.2, 0, 1.0)
			nos[chave] = n
		_seguir(n, p, delta)
	for chave in nos.keys():
		if not vivos.has(chave):
			if is_instance_valid(nos[chave]):
				nos[chave].queue_free()
			nos.erase(chave)


func _criar(id: String) -> Node3D:
	var n := Node3D.new()
	n.set_meta("id", id)
	main.add_child(n)
	var modelo: Node3D
	if InimigoTripo.tem("masc_" + id):
		# miniatura do colosso feita no Tripo, animada por código (pulinhos; o Silencinho flutua)
		modelo = InimigoTripo.criar(n, "masc_" + id, 1.0, 0.3)
	else:
		var md: Array = main.EnemyScript.MODELOS[id]
		modelo = Modelos.monstro(n, md[0], md[1], ALTURA, float(md[3]), md[4])
		if id == "silencio":
			modelo.position.y = 1.45 * ALTURA / float(md[3])
	n.set_meta("modelo", modelo)
	var fagulhas = Fx.embers(n, Vector3(0, 0.5, 0), 0.25, 5)
	if fagulhas != null:
		fagulhas.color = MASCOTES[id]["brilho"]
	return n


func _seguir(n: Node3D, p, delta: float) -> void:
	var lado := Vector3(-p.facing.z, 0, p.facing.x)
	var alvo: Vector3 = p.global_position - p.facing * 1.3 + lado * 1.4
	alvo.y = p.global_position.y + 0.12 * absf(sin(Time.get_ticks_msec() / 180.0))
	var dist := n.global_position.distance_to(alvo)
	if dist > 15.0:
		n.global_position = alvo
	else:
		n.global_position = n.global_position.lerp(alvo, clampf(delta * 4.0, 0.0, 1.0))
	var olhar := alvo - n.global_position
	olhar.y = 0.0
	if olhar.length() > 0.05:
		n.rotation.y = lerp_angle(n.rotation.y, Util.yaw_for(olhar.normalized()), clampf(delta * 8.0, 0.0, 1.0))
	Modelos.tocar_monstro(n.get_meta("modelo"), "andar" if dist > 0.4 else "parado")
