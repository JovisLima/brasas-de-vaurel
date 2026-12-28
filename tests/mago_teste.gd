## Teste do Mago: o golpe à distância do cajado, a Roda dos Elementos (Bola de Fogo, Fileira de Gelo, Relâmpago em Cadeia),
## a Conjunção, os galhos Tormenta e Domínio, a passiva do Cajado da Tríade, o cetro na mão dele, a Fenda (embaixo do mapa)
## e quem sai da partida com o poder no ar.
## Uso: godot --headless --path . res://tests/mago_teste.tscn   (termina com "MAGO OK" ou a lista de falhas)
extends Node

const Classes = preload("res://scripts/classes.gd")
const Combos = preload("res://scripts/combos.gd")
const Util = preload("res://scripts/util.gd")

var main
var p
var P
var falhas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://mago_teste_temporada.json"
	Save.account_path = "user://mago_teste_conta.json"
	Save.delete_season()
	for k in ["feitos", "classes", "partidas", "progresso", "xp_conta", "bestiario"]:
		Save.account.erase(k)
	Save.account["melhor_noite"] = 0
	Save.account["oficio"] = Classes.PADRAO
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	# o corpo que faz os golpes coreografados é o de quem criou o personagem
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2"}
	P = load("res://scripts/progressao.gd")
	check(not Save.is_unlocked("mago"), "o Mago começa bloqueado")
	check(Classes.somar("colossos", 3).find("mago") < 0 and Classes.somar("colossos", 1).has("mago"), "4 colossos derrubados liberam o Mago")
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


## O jogador vira Mago com só estes nós, parado longe da vila.
func com(nos: Array, arma: String = "cajado_aprendiz") -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	p.oficio = "mago"
	p.nivel = 30
	p.arvore = nos
	p.weapon_id = arma
	p.apply_loadout(true)
	for k in ["skill_cd", "skill2_cd", "buff_left", "attack_cd"]:
		p.set(k, 0.0)
	p.mago._fileiras.clear()
	p.mago.proximo = 0
	p.mago.mira_dist = 7.0
	p.hit_count = 0
	p.global_position = Vector3(-30, main.altura(Vector3(-30, 0, 30)) + 0.2, 30)
	p.facing = Vector3(0, 0, 1)
	p.velocity = Vector3.ZERO


## Um Enfumado parado a `dist` m, `lado` m para o lado.
func alvo(dist: float, lado: float = 0.0, vida: float = 50000.0, tipo: String = "enfumado") -> Node3D:
	var e = main._make_enemy(tipo, p.global_position + p.facing * dist + p.facing.cross(Vector3.UP) * lado)
	e.set_physics_process(false)
	e.max_health = vida
	e.health = vida
	return e


func perdeu(e) -> float:
	return (e.max_health - e.health) / main.bestiario.bonus_dano(e.kind)


## Dano de um poder em cima de um Enfumado, com o que o elemento dele muda.
func esperado(vezes: float, el: String, e) -> float:
	return p.mago.dano_base() * vezes * load("res://scripts/elementos.gd").mult(el, e.elemento)


## Os textos que estão subindo na tela com estas letras.
func _nomes(texto: String) -> Array:
	return Fx._scene().get_children().filter(func(n): return n is Label3D and n.text == texto)


func atirar(nome: String, forte: bool = false) -> void:
	p.attack_cd = 0.0
	p._attack(forte, false, nome)


func _run() -> void:
	await espera(2.0)
	main.menu.close()
	p = main.player
	main._choose_oficio(p, "mago", true)
	main.begin_season()
	await espera(0.3)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 99999.0
	check(p.oficio == "mago" and p.weapon_id == "cajado_aprendiz", "a partida começa com o Mago de cajado na mão")
	check(p.corpo.tem_combo(), "o corpo conhece os golpes do cajado")
	await _dardos()
	await _roda()
	await _conjuncao()
	await _tormenta()
	await _dominio()
	await _armas()
	await _andares()
	await _mira()
	await _quem_sai()
	if falhas.is_empty():
		print("MAGO OK")
	else:
		print("MAGO FALHOU: ", falhas)
	get_tree().quit(0 if falhas.is_empty() else 1)


# ---------------------------------------------------------------- ataque comum

func _dardos() -> void:
	com([])
	var golpes: Array = Combos.ARMAS["cajado_aprendiz"]["combo"]
	var perto = alvo(6.0)
	var atras = alvo(8.0)
	var onde: Vector3 = p.global_position
	atirar(golpes[0])
	check(perdeu(perto) == 0.0, "o dardo leva um tempo para chegar")
	await espera(0.7)
	check(perdeu(perto) > 0.0, "o dardo do cajado acerta a 6 m (%.1f)" % perdeu(perto))
	check(perdeu(atras) == 0.0, "e para no primeiro inimigo")
	check(Util.flat_dist(p.global_position, onde) < 0.05, "atacar não empurra o personagem")
	check(p.elemento_da_mao() == "fogo", "os dardos têm o elemento da vez")
	com([])
	var longe = alvo(16.0)
	var colado = alvo(0.8)
	atirar(golpes[1])
	await espera(0.7)
	check(perdeu(colado) > 0.0 and perdeu(longe) == 0.0, "acerta quem está colado e não passa do alcance")
	com([])
	var lado = alvo(6.0, 3.0)
	atirar(golpes[0])
	await espera(0.7)
	check(perdeu(lado) == 0.0, "não acerta quem está fora da linha")
	com([])
	var a = alvo(6.0)
	var b = alvo(6.5, 1.2)
	atirar(Combos.nome("cajado_aprendiz", 2), true)
	await espera(0.9)
	check(perdeu(a) > perdeu(b) and perdeu(b) > 0.0, "o carregado estoura e pega quem está em volta (%.1f e %.1f)" % [perdeu(a), perdeu(b)])


# ---------------------------------------------------------------- E

func _roda() -> void:
	com([])
	var a = alvo(6.0)
	var b = alvo(6.0, 2.2)
	var c = alvo(6.0, 5.5)
	p._use_skill()
	check(p.skill_cd > 4.0, "a Roda entra em recarga (%.1f s)" % p.skill_cd)
	check(p.mago.elemento() == "gelo", "depois do fogo vem o gelo")
	await espera(0.8)
	quase(perdeu(a), esperado(2.2, "fogo", a), "Bola de Fogo: dano no alvo", 0.12)
	check(perdeu(b) > 0.0 and perdeu(b) < perdeu(a) and perdeu(c) == 0.0, "a explosão pega quem está a 3 m e poupa quem está longe")
	check(a.estados != null and a.estados.ativos.has("fogo"), "o alvo fica em chamas")
	com([])
	p.mago.proximo = 1
	a = alvo(3.0)
	b = alvo(8.0, 0.8)
	c = alvo(5.0, 3.0)
	p._use_skill()
	await espera(0.6)
	quase(perdeu(a), esperado(1.5, "gelo", a), "Fileira de Gelo: dano", 0.12)
	check(perdeu(b) > 0.0 and perdeu(c) == 0.0, "o gelo pega a fila inteira e só a fila")
	check(a.stun_left > 0.5 and a.estados.ativos.has("gelo"), "quem está na fila congela (%.1f s)" % a.stun_left)
	check(a.knockback == Vector3.ZERO and b.knockback == Vector3.ZERO, "e o gelo prende no lugar, sem empurrar")
	com([])
	p.mago.proximo = 1
	var fracos: Array = [alvo(3.0, 0.0, 60.0), alvo(4.5, 0.5, 60.0), alvo(6.0, -0.5, 60.0)]
	for n in _nomes("Congelado!"):
		n.free()
	p._use_skill()
	await espera(0.6)
	check(fracos.all(func(e): return e.health > 0.0 and e.estados.ativos.has("gelo")), "três fracos congelam de uma vez")
	check((60.0 - fracos[0].health) * p.mago.FORCA > fracos[0].estados._medida("gelo") / 1.5, "o dano sozinho já encheria a medida deles")
	check(fracos.all(func(e): return is_equal_approx(float(e.estados._vezes["gelo"]), 1.5)), "e mesmo assim o efeito sai uma vez só em cada um")
	check(_nomes("Congelado!").size() == 1, "com o nome escrito em um só (%d)" % _nomes("Congelado!").size())
	com([])
	p.mago.proximo = 2
	var fila: Array = []
	for i in 6:
		fila.append(alvo(5.0 + i * 3.0, 0.4 * (i % 2)))
	p._use_skill()
	await espera(0.4)
	var pegou: Array = fila.filter(func(e): return perdeu(e) > 0.0)
	check(pegou.size() == 4, "o Relâmpago pega um e pula três vezes (%d)" % pegou.size())
	quase(perdeu(fila[0]), esperado(1.9, "raio", fila[0]), "Relâmpago: dano no primeiro", 0.12)
	check(perdeu(fila[1]) < perdeu(fila[0]) and fila[0].stun_left > 0.0 and fila[0].tonto_de == "mago", "os outros levam menos, e o raio atordoa")
	check(p.mago.elemento() == "fogo", "a Roda volta ao fogo")
	com([])
	p.mago.proximo = 2
	p._use_skill()
	await espera(0.2)
	check(p.skill_cd > 4.0, "sem ninguém na frente o raio cai no chão, sem erro")


# ---------------------------------------------------------------- R

func _conjuncao() -> void:
	com([])
	p._use_skill2()
	check(p.skill2_cd <= 0.0, "sem o 3º nó do Domínio não há Conjunção")
	com(["o3"])
	p.mago.mira_dist = 8.0
	var a = alvo(8.0)
	var b = alvo(8.0, 4.0)
	var c = alvo(8.0, 7.5)
	p._use_skill2()
	check(p.skill2_cd > 15.0, "a Conjunção entra em recarga (%.0f s)" % p.skill2_cd)
	await espera(0.3)
	check(perdeu(a) == 0.0, "o meteoro demora a cair")
	await espera(0.4)
	var fogo := perdeu(a)
	check(fogo > 0.0, "cai o meteoro (%.1f)" % fogo)
	await espera(0.7)
	var gelo := perdeu(a) - fogo
	check(gelo > 0.0 and a.estados.ativos.has("gelo"), "vem o gelo e prende (%.1f)" % gelo)
	check(b.knockback == Vector3.ZERO, "sem jogar ninguém para fora antes do raio")
	await espera(0.8)
	check(perdeu(a) > fogo + gelo and a.estados.ativos.has("raio"), "e os raios fecham (%.1f no total)" % perdeu(a))
	check(perdeu(b) > 0.0 and perdeu(c) == 0.0, "pega o círculo de 5 m onde a mira manda")
	check(b.knockback.dot(b.global_position - a.global_position) > 0.0, "o raio do fim joga do meio para fora")


# ---------------------------------------------------------------- galhos

func _tormenta() -> void:
	var golpes: Array = Combos.ARMAS["cajado_aprendiz"]["combo"]
	com(["c3"])
	var a = alvo(5.0)
	var b = alvo(7.0)
	atirar(golpes[0])
	await espera(0.7)
	check(perdeu(a) > 0.0 and perdeu(b) > 0.0, "Dardo que Fura acerta o de trás")
	com(["c2"])
	a = alvo(6.0)
	b = alvo(6.0, 4.2)
	p._use_skill()
	await espera(0.8)
	check(perdeu(b) > 0.0, "Bola Inchada alcança 4 m")
	com(["c4"])
	p.mago.proximo = 2
	var fila: Array = []
	for i in 8:
		fila.append(alvo(4.0 + i * 3.0, 0.4 * (i % 2)))
	p._use_skill()
	await espera(0.3)
	check(fila.filter(func(e): return perdeu(e) > 0.0).size() == 6, "Corrente Longa pula 5 vezes")
	com(["c7"])
	a = alvo(6.0)
	p._use_skill()
	await espera(0.8)
	var logo := perdeu(a)
	b = alvo(6.0, 1.0)
	await espera(1.4)
	check(perdeu(b) > 0.0, "Chão em Chamas queima quem entra depois (%.1f)" % perdeu(b))
	check(perdeu(a) > logo, "e continua ferindo o alvo")
	await espera(1.6)  # o chão apaga antes do próximo
	com(["c9"])
	a = alvo(5.0, 0.0, 1.0)
	b = alvo(5.8, 1.5)
	atirar(golpes[0])
	await espera(0.8)
	check(not is_instance_valid(a) or a.health <= 0.0, "o dardo derruba o fraco")
	quase(perdeu(b), esperado(0.5, "fogo", b), "Última Centelha: o derrubado estoura no vizinho", 0.12)
	com(["c9"])
	p.mago.proximo = 1
	a = alvo(5.0, 0.0, 1.0)
	b = alvo(5.0, 2.3)
	p._use_skill()
	await espera(0.6)
	check(b.estados != null and b.estados._enche.has("gelo") and not b.estados._enche.has("raio"), "no elemento do golpe que derrubou, e não no próximo da Roda")
	com(["c10"])
	a = alvo(6.0)
	p._use_skill()
	await espera(1.4)
	check(a.estados != null and a.estados.ativos.has("fogo") and perdeu(a) > esperado(2.2, "fogo", a) * 1.1, "Tormenta: depois da bola sai o gelo (%.1f)" % perdeu(a))
	check(p.mago.elemento() == "gelo", "sem virar a Roda duas vezes")


func _dominio() -> void:
	com(["o4"])
	var a = alvo(6.0)
	p._use_skill()
	await espera(0.7)
	check(a.knockback.length() > 5.0, "Vento de Fogo empurra (%.1f m/s)" % a.knockback.length())
	com(["o2"])
	p.mago.proximo = 1
	a = alvo(4.0)
	p._use_skill()
	await espera(0.3)
	check(a.stun_left > 1.6, "Gelo que Fica congela por 2 s (%.1f)" % a.stun_left)
	com(["o6"])
	p.mago.proximo = 2
	a = alvo(4.0)
	p._use_skill()
	quase(a.stun_left, 1.0, "Choque Pesado atordoa por 1 s", 0.1)
	com(["o8"])
	p.mago.proximo = 1
	a = alvo(5.0, 2.2)
	p._use_skill()
	await espera(0.4)
	check(perdeu(a) > 0.0, "Fileira Larga pega mais para os lados")
	com(["o3", "o7", "o9"])
	p.mago.mira_dist = 8.0
	a = alvo(8.0, 6.2)
	p._use_skill2()
	await espera(1.05)
	check(perdeu(a) > 0.0, "Conjunção Larga chega a 6,5 m")
	check(a.knockback.dot(p.global_position + p.facing * 8.0 - a.global_position) > 0.0, "Olho da Tormenta arrasta para o meio")
	await espera(1.4)
	com(["o3", "o10"])
	p.skill2_cd = 20.0
	a = alvo(4.0, 0.0, 1.0)
	a.stun(3.0, "gelo")
	atirar(Combos.ARMAS["cajado_aprendiz"]["combo"][0])
	await espera(0.5)
	check(p.skill2_cd < 18.0, "Senhor dos Três adianta a Conjunção (%.1f)" % p.skill2_cd)


# ---------------------------------------------------------------- outras armas

func _armas() -> void:
	com([], "cajado_triade")
	var a = alvo(6.0)
	var b = alvo(6.0, 3.0)
	for i in 3:
		atirar(Combos.ARMAS["cajado_triade"]["combo"][0])
		await espera(0.5)
	check(perdeu(a) > 0.0 and perdeu(b) > 0.0, "Tríade: a cada 3 golpes a centelha pula (%.1f)" % perdeu(b))
	com([], "cetro_brasa_negra")
	a = alvo(6.0)
	check(p.arma_dos_golpes() == "cajado_triade", "com o cetro o Mago atira")
	p.furia = 0
	atirar(Combos.ARMAS["cajado_triade"]["combo"][0])
	await espera(0.6)
	check(perdeu(a) > 0.0, "e o dardo do cetro acerta a 6 m (%.1f)" % perdeu(a))
	check(p.furia > 0 and a.queima_left > 0.0, "enche a Suprema e queima como nas outras classes (%d, %.1f s)" % [p.furia, a.queima_left])
	com([], "espada_vigia")
	a = alvo(6.0)
	p._use_skill()
	await espera(0.7)
	quase(perdeu(a), Game.WEAPONS["espada_vigia"]["dano"] * p.damage_mult() * 0.6 * 2.2 * load("res://scripts/elementos.gd").mult("fogo", a.elemento), "com outra arma os poderes saem mais fracos", 0.12)
	p.oficio = "fundidor"
	p.weapon_id = "cajado_aprendiz"
	p.apply_loadout(true)
	check(p.elemento_da_mao() != "" and not p.mago.atira() and p.mago.proximo == 0, "fora do Mago o cajado tem o elemento dele")


# ---------------------------------------------------------------- a Fenda, a mira e quem sai

## A Fenda e as Arenas ficam 150 m embaixo do mapa, quase no mesmo lugar em planta: nada do Mago atravessa o chão.
func _andares() -> void:
	com(["o3", "c7", "c9"])
	p.set_physics_process(false)
	p.global_position = main.masmorra.CENTRO + Vector3(0, 0.5, 0)
	var em_cima: Array = []
	for d in [2.0, 5.0, 7.0]:
		var e = alvo(d)
		e.global_position.y = main.altura(e.global_position)
		em_cima.append(e)
	var aqui = alvo(6.0)
	check(p.inimigos() == [aqui], "na Fenda a mira só enxerga quem está lá")
	atirar(Combos.ARMAS["cajado_aprendiz"]["combo"][0])
	await espera(0.6)
	check(perdeu(aqui) > 0.0, "o dardo acerta na Fenda")
	for i in 3:
		var antes := perdeu(aqui)
		p.skill_cd = 0.0
		p._use_skill()
		await espera(0.8)
		check(perdeu(aqui) > antes, "%s acerta na Fenda" % ["a Bola de Fogo", "a Fileira de Gelo", "o Relâmpago"][i])
	p.mago.mira_dist = 6.0
	var antes_r := perdeu(aqui)
	p._use_skill2()
	await espera(2.3)
	check(perdeu(aqui) > antes_r, "a Conjunção acerta na Fenda")
	check(em_cima.all(func(e): return perdeu(e) == 0.0), "e ninguém do mapa, 150 m acima, leva nada")
	p.set_physics_process(true)


## Sem mouse e sem analógico: de longe, a ajuda escolhe quem está na linha, e não quem está perto e bem de lado.
func _mira() -> void:
	com([])
	p._mouse_t = -99.0
	p._clique_t = -99.0
	var reto = alvo(8.0, 0.3)
	var de_lado = alvo(2.6, 4.8)
	p._mirar(p.alcance_da_mao())
	check(p.facing.dot((reto.global_position - p.global_position).normalized()) > 0.98, "a ajuda de mira do cajado prefere quem está na linha")
	p.facing = Vector3(0, 0, 1)
	p.weapon_id = "espada_vigia"
	p._mirar(8.0)
	check(p.facing.dot((de_lado.global_position - p.global_position).normalized()) > 0.98, "com a espada continua sendo o mais perto")
	com(["o3"])
	alvo(9.0)
	p._mira_mouse = false
	p._mira_no_analogico = false
	quase(p._distancia_da_mira(p.dados_da_mira("skill2"), 0.016), 9.0, "no controle a Conjunção mira em cima do inimigo", 0.05)


## Quem sai da partida com tudo no ar leva os poderes junto, sem erro no registro.
func _quem_sai() -> void:
	com([])
	main.criar_remoto(77)
	var q = main.remotos[77]
	q.oficio = "mago"
	q.nivel = 30
	q.arvore = ["o3", "o9", "c7", "c10"]
	q.weapon_id = "cajado_aprendiz"
	q.apply_loadout(true)
	q.global_position = p.global_position
	q.facing = p.facing
	var a = alvo(9.0)
	q.mago.mira_dist = 9.0
	q._use_skill()
	q._use_skill2()
	q._attack(false, false, Combos.ARMAS["cajado_aprendiz"]["combo"][0])
	await get_tree().process_frame
	main.remover_remoto(77)
	await espera(2.6)
	check(perdeu(a) == 0.0 and not is_instance_valid(q), "quem sai da partida leva os poderes que estavam no ar")
	check(main.get_children().filter(func(n): return n.name.begins_with("Tiro")).is_empty(), "e nenhum projétil fica para trás")
