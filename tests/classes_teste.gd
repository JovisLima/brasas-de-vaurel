## Teste das classes: 3 liberadas no começo, objetivos das outras, nível 1 em toda partida, classe travada depois que ela
## começa, e o Baluarte (espada e escudo): aparar, as duas habilidades e os galhos Lâmina e Muralha.
## Uso: godot --headless --path . res://tests/classes_teste.tscn   (termina com "CLASSES OK" ou a lista de falhas)
extends Node

const Classes = preload("res://scripts/classes.gd")

var main
var p
var P
var falhas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://classes_teste_temporada.json"
	Save.account_path = "user://classes_teste_conta.json"
	Save.delete_season()
	for k in ["feitos", "classes", "partidas", "progresso", "xp_conta", "bestiario"]:
		Save.account.erase(k)
	Save.account["melhor_noite"] = 0
	Save.account["oficio"] = Classes.PADRAO
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	P = load("res://scripts/progressao.gd")
	_conta()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(ok: bool, nome: String) -> void:
	print("  ok  " if ok else "FALHA ", nome)
	if not ok:
		falhas.append(nome)


func quase(a: float, b: float, nome: String, tol: float = 0.02) -> void:
	check(absf(a - b) <= maxf(absf(b) * tol, 0.01), "%s (%.3f, esperado %.3f)" % [nome, a, b])


func espera(s: float) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(s, true, false, true).timeout


## Passos de física, para o que anda.
func passos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## As regras que não precisam do mapa.
func _conta() -> void:
	check(Classes.ordem().size() == Game.OFICIOS.size() and Classes.ordem().size() == P.OFICIO.size(), "toda classe está na seleção e tem árvore")
	var livres: Array = Classes.ordem().filter(func(id): return Save.is_unlocked(id))
	check(livres == ["baluarte", "batedor", "armadilheiro"], "só 3 classes liberadas no começo (%s)" % ", ".join(livres))
	check(Classes.somar("sal", 149).is_empty() and not Save.is_unlocked("curandeira"), "149 de sal ainda não liberam a Curandeira")
	check(Classes.falta("curandeira") == "149 de 150 de sal-cristal", "o andamento aparece (%s)" % Classes.falta("curandeira"))
	check(Classes.proxima() == "curandeira", "a próxima classe é a que está mais perto")
	check(Classes.somar("sal", 1) == ["curandeira"] and Save.is_unlocked("curandeira"), "150 de sal liberam a Curandeira")
	Classes.somar("noites", 7)
	Classes.somar("noites", 6)
	check(Classes.progresso("sineiro").x == 7, "as noites guardam a melhor partida, não a soma")
	Save.account["feitos"] = {}
	Save.account["classes"] = []
	# conta de antes dos objetivos: o bestiário e a melhor noite contam
	Save.account.erase("feitos")
	Save.account["bestiario"] = {"enfumado": 310, "carapacu": 2}
	Save.account["melhor_noite"] = 14
	check(Save.is_unlocked("cacador") and Save.is_unlocked("fundidor") and Save.is_unlocked("sineiro") and not Save.is_unlocked("bardo"), "conta antiga: o que já foi feito vale")
	Save.account.erase("feitos")
	Save.account.erase("bestiario")
	Save.account["classes"] = []
	Save.account["melhor_noite"] = 0


## O jogador vira Baluarte com só estes nós, parado longe da vila.
func com(nos: Array, arma: String = "espada_vigia") -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	p.oficio = "baluarte"
	p.nivel = 30
	p.arvore = nos
	p.weapon_id = arma
	p.apply_loadout(true)
	for k in ["skill_cd", "skill2_cd", "buff_left", "protecao_left", "revide_left", "esquiva_left", "dash_left", "invuln_left"]:
		if k in p:
			p.set(k, 0.0)
	p.baluarte.parar()
	p.global_position = Vector3(-30, main.altura(Vector3(-30, 0, 30)) + 0.2, 30)
	p.facing = Vector3(0, 0, 1)
	p.velocity = Vector3.ZERO


func alvo(dist: float, vida: float = 5000.0, lado: Vector3 = Vector3.ZERO) -> Node3D:
	var e = main._make_enemy("enfumado", p.global_position + (p.facing if lado == Vector3.ZERO else lado) * dist)
	e.set_physics_process(false)
	e.max_health = vida
	e.health = vida
	return e


func perdeu(e) -> float:
	return (e.max_health - e.health) / main.bestiario.bonus_dano(e.kind)


## Quanto da vida some com um golpe de 20 vindo de `de`.
func leva(de) -> float:
	p.health = p.max_health
	p.set("invuln_left", 0.0)
	p.take_damage(20.0, de)
	var foi: float = p.max_health - p.health
	p.health = p.max_health
	return foi


func _run() -> void:
	await espera(2.0)
	main.menu.close()
	if main.tela_principal:
		main.tela_principal.esconder()
	p = main.player
	# ---------- nível 1 em toda partida
	main._choose_oficio(p, "baluarte", true)
	main.begin_season()
	await espera(0.3)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 99999.0
	check(p.oficio == "baluarte" and p.nivel == 1 and p.arvore.is_empty(), "a partida começa no nível 1")
	check(p.weapon_id == "espada_vigia" and p.escudo_no != null and p.tem_escudo(), "o Baluarte chega com espada e escudo")
	check(P.oficio_da_partida() == "baluarte", "a classe fica presa à partida")
	var primeira: String = P.partida_id
	main.progressao.ganhar(P.xp_total(5))
	check(p.nivel == 5 and P.renome() > 0, "o XP sobe a classe na partida e o renome na conta (nível %d, renome %d)" % [p.nivel, P.renome()])
	main.progressao._aprender("c1", Callable())
	check(p.arvore == ["c1"], "aprende na árvore")
	main.menu.close()
	Save.save_season(main)
	var salvo: Dictionary = Save.load_season()
	main.progressao.ganhar(P.xp_total(9) - P.xp_total(5))
	check(p.nivel == 9, "nível 9 depois de salvar")
	P.retomar(salvo)
	main.progressao.carregar(p)
	check(P.partida_id == primeira and p.nivel == 5 and p.arvore == ["c1"], "continuar volta ao nível e à árvore do salvamento (nível %d)" % p.nivel)
	var renome: int = P.renome()
	P.abrir_partida()
	check(P.partida_id != primeira and P.nivel("baluarte") == 1 and P.arvore_de("baluarte").is_empty(), "partida nova: nível 1 e árvore vazia")
	check(P.renome() == renome, "o renome não se perde")
	P.fechar_partida()
	check(P.nivel("baluarte") == 1, "no lobby todo nível é 1")
	P.abrir_partida(primeira)
	check(P.nivel("baluarte") == 5, "a partida guardada na conta continua lá")
	# ---------- objetivo cumprido no jogo
	check(not Save.is_unlocked("fundidor"), "Fundidor bloqueado")
	main.progressao.feito(p, "colossos")
	check(Save.is_unlocked("fundidor"), "derrubar um colosso libera o Fundidor")
	# ---------- aparar
	com([])
	var e = alvo(1.4)
	var cheio := leva(null)
	quase(leva(e), cheio * 0.8, "pela frente o escudo segura 20%")
	var atras = alvo(1.4, 5000.0, Vector3(0, 0, -1))
	quase(leva(atras), cheio, "pelas costas entra inteiro")
	com(["o4"])
	quase(leva(alvo(1.4)), cheio * 0.68, "Escudo Largo segura 32%")
	com([], "martelo_pedra")
	check(not p.tem_escudo() and p.escudo_no != null, "com arma de duas mãos o escudo vai para as costas")
	quase(leva(alvo(1.4)), cheio, "e não apara")
	com(["o9"])
	e = alvo(1.4)
	leva(e)
	quase(e.max_health - e.health, 12.0 * main.bestiario.bonus_dano(e.kind), "Escudo de Espinhos fere quem bate de perto", 0.2)
	# ---------- Investida de Escudo
	com([])
	var perto = alvo(3.0)
	var longe = alvo(9.0)
	var de: Vector3 = p.global_position
	p._use_skill()
	await passos(45)
	var andou: float = (p.global_position - de).dot(Vector3(0, 0, 1))
	check(andou > 5.0 and andou < 6.2, "a Investida anda uns 5,5 m, atravessando o Enfumado (%.2f)" % andou)
	check(perdeu(perto) > 0.0 and perto.stun_left > 0.0, "fere e atordoa quem está no caminho")
	check(perdeu(longe) == 0.0, "não pega quem está longe")
	check(p.skill_cd > 5.0, "entra em recarga (%.1f s)" % p.skill_cd)
	check(not p.baluarte.investindo and p.collision_mask & 32 != 0, "depois volta a esbarrar nos inimigos")
	var normal := perdeu(perto)
	com(["o6", "o8"])
	perto = alvo(3.0)
	de = p.global_position
	p._use_skill()
	await passos(60)
	var longo: float = (p.global_position - de).dot(Vector3(0, 0, 1))
	check(longo > andou + 1.5, "Arremetida vai mais longe (%.2f)" % longo)
	quase(perdeu(perto), normal * 1.5, "Arremetida fere 50% mais", 0.05)
	check(perto.target == p and perto.retarget_cd > 2.0, "Provocação chama quem levou a investida")
	# ---------- Muralha Viva
	com(["o3"])
	check(P.tem_q2("baluarte", p.arvore), "o 3º nó da Muralha libera a segunda habilidade")
	e = alvo(3.0)
	p._use_skill2()
	await passos(10)
	check(p.baluarte.muralha_left > 4.0 and p.protecao_left > 0.0, "a Muralha Viva protege")
	check(p.baluarte.guarda() == "muralha", "e o corpo ergue o escudo")
	check(e.target == p, "os Enfumados em volta vêm atrás dele")
	quase(leva(alvo(1.4)), cheio * 0.65 * 0.8, "35% a menos de dano, mais o que o escudo segura", 0.03)
	p.baluarte.muralha_left = 0.02
	await passos(4)
	check(p.baluarte.muralha_left == 0.0 and perdeu(e) > 0.0 and e.stun_left > 0.0, "a pancada do fim fere e atordoa")
	com(["o3", "o7", "o10"])
	quase(p.baluarte.alcance(), 9.0, "Muralha Larga chega a 9 m")
	p._use_skill2()
	check(p.baluarte.muralha_left > 7.0, "Último de Pé: a muralha dura 8 s")
	p.baluarte.parar()
	# ---------- Lâmina
	com([])
	e = alvo(1.0)
	p._attack(false)
	await espera(0.6)
	var golpe := perdeu(e)
	check(golpe > 0.0, "a espada acerta (%.1f)" % golpe)
	com(["c6"])
	e = alvo(1.4)
	leva(e)
	check(p.baluarte.contra_left > 0.0, "aparar abre o Contragolpe")
	quase(p.baluarte.contragolpe(), 1.5, "Contragolpe: +50%")
	com(["c10"])
	for i in 3:
		p.baluarte.acertou([null], 10.0)
	quase(p.baluarte.forca(), 1.12, "Dança de Aço: 3 acertos, +12%")
	for i in 20:
		p.baluarte.acertou([null], 10.0)
	quase(p.baluarte.forca(), 1.32, "Dança de Aço para em +32%")
	com(["c9"])
	p.health = p.max_health * 0.5
	var antes: float = p.health
	p.baluarte.acertou([null, null], 50.0)
	quase(p.health - antes, 6.0, "Sede de Luta devolve 6% do dano")
	# parede na frente: a investida acaba logo
	com([])
	var muro := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	forma.shape.size = Vector3(6, 6, 1)
	muro.add_child(forma)
	main.add_child(muro)
	muro.global_position = p.global_position + Vector3(0, 1, 2.5)
	p._use_skill()
	await passos(25)
	check(not p.baluarte.investindo, "contra uma parede ela para")
	muro.free()
	# as duas espadas: elemento e passiva escritos
	for id in ["espada_vigia", "espada_sal"]:
		check(Game.WEAPONS[id].has("elemento") and String(Game.WEAPONS[id].get("habilidade", "")).begins_with("Passiva"), "%s tem elemento e passiva" % id)
	if falhas.is_empty():
		print("CLASSES OK")
	else:
		print("CLASSES FALHOU: ", falhas)
	get_tree().quit(0 if falhas.is_empty() else 1)
