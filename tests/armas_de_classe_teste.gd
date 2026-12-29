## Regras das armas de classe (scripts/armas_de_classe.gd): a primária que ninguém tira, a secundária que recebe todo o
## resto, as temporadas salvas antes desta regra e a passiva de cada uma.
##   godot --headless --path . res://tests/armas_de_classe_teste.tscn        (só isto, ~1 min)
## O smoke_test.gd chama `conferir` com o jogador dele, então o GitHub também confere.
extends Node

const DeClasse = preload("res://scripts/armas_de_classe.gd")
const Combos = preload("res://scripts/combos.gd")
const Movimentos = preload("res://scripts/movimentos.gd")
const Tema = preload("res://scripts/tema.gd")
const Campo = preload("res://tests/armas_elementais_teste.gd")

var main
var falhas := 0


func _ready() -> void:
	seed(28)
	Save.season_path = "user://teste_armas_cl_temporada.json"
	Save.account_path = "user://teste_armas_cl_conta.json"
	Save.delete_season()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	Save.account["personagem"] = {"nome": "Teste", "sexo": "f"}
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(cond: bool, o_que: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + o_que)
	if not cond:
		falhas += 1


func _run() -> void:
	for i in 5:
		await get_tree().physics_frame
	var p = main.player
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	check(p.weapon_id == "marreta_fornalha" and p.arma_b == "", "escolher a classe já põe a arma dela na mão")
	main._choose_oficio(p, "mago", true)
	main.menu.close()
	check(p.weapon_id == "cajado_aprendiz" and p.arma_b == "", "antes de o sino tocar, trocar de classe troca a arma")
	main.escolher_item("machado")
	check(p.weapon_id == "cajado_aprendiz" and p.arma_b == "machado_pedra", "a arma da bagagem começa na secundária")
	main.begin_season()
	main.menu.close()
	main.set_process(false)
	await get_tree().physics_frame
	_forja(p)
	await conferir(main, p, check)
	print("ARMAS DE CLASSE OK" if falhas == 0 else "ARMAS DE CLASSE FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


## A loja do Ivo: a da classe em primeiro, sem preço; as das outras classes não aparecem para ninguém.
func _forja(p) -> void:
	for of in ["bardo", "sineiro"]:
		p.oficio = of
		p.firmar_arma_da_classe()
		main._open_forge(p, "arma")
		var ops: Array = main.menu.list.get_children().filter(func(b): return b.has_meta("opt")).map(func(b): return b.get_meta("opt"))
		var minha := String(Game.WEAPONS[p.arma_da_classe()]["nome"])
		var outras: Array = Game.OFICIOS.keys().filter(func(k): return k != of).map(func(k): return String(Game.WEAPONS[DeClasse.de(k)]["nome"]))
		var armas: Array = ops.filter(func(o): return String(o.get("forma", "")) == "quadro" and String(o.get("imagem", "")).begins_with("arma_"))
		check(String(armas[0].get("nome", "")) == minha and String(armas[0].get("grupo", "")) == "Primária" and not armas[0].has("custo") and String(armas[0]["ficha"]["nota"]).contains("primária"),
			"%s: a %s vem antes das outras armas do Ivo, sem preço" % [of, minha])
		check(not ops.any(func(o): return String(o.get("nome", "")) in outras), "%s: a loja não oferece a arma das outras classes" % of)
		main.menu.close()


## `ver(cond, texto)`. Deixa o jogador onde estava, com a classe e as armas que tinha.
static func conferir(mundo, p, ver: Callable) -> void:
	var antes := {"of": p.oficio, "arma": p.weapon_id, "arma_b": p.arma_b, "pos": p.global_position, "escala": Engine.time_scale, "vida": p.health, "un": Game.unlocks.duplicate(), "ivo": mundo.oficinas["ivo"]}
	Engine.time_scale = 1.0
	_regra(p, ver)
	mundo.oficinas["ivo"] = 1
	var campo: Vector3 = Campo._campo(mundo, p)
	await _passivas(mundo, p, Vector3(campo.x, mundo.altura(campo) + 1.0, campo.z), ver)
	mundo.oficinas["ivo"] = antes["ivo"]
	Engine.time_scale = float(antes["escala"])
	Game.unlocks = antes["un"]
	p.oficio = antes["of"]
	p.weapon_id = antes["arma"]
	p.arma_b = antes["arma_b"]
	p.apply_loadout()
	p.global_position = antes["pos"]
	p.health = antes["vida"]


static func _regra(p, ver: Callable) -> void:
	var vistas := {}
	for of in Game.OFICIOS:
		var id := DeClasse.de(of)
		var linha: Dictionary = Combos.ARMAS.get(id, {})
		var golpes: Array = Array(linha.get("combo", [])) + [linha.get("pesado", ""), linha.get("carregado", "")]
		ver.call(id != "maos" and not vistas.has(id) and golpes.size() >= 5 and golpes.all(func(g): return Combos.GOLPES.has(g) and Movimentos.tem(g)),
			"%s tem arma só dele, com combo, pesado e carregado próprios (%s)" % [Game.OFICIOS[of]["nome"], Game.WEAPONS[id]["nome"]])
		ver.call(Tema.icone("arma_" + id) != null and ResourceLoader.exists("res://assets/interface/vitrine/arma_%s.png" % id), "%s tem ícone e foto na loja" % Game.WEAPONS[id]["nome"])
		vistas[id] = of
	for of in Game.OFICIOS:
		var minha := DeClasse.de(of)
		p.oficio = of
		p.weapon_id = "maos"
		p.arma_b = ""
		Game.unlocks.clear()
		var certo: bool = p.firmar_arma_da_classe() and p.weapon_id == minha and p.arma_b == ""
		p.equipar("machado_madeira")
		certo = certo and p.weapon_id == minha and p.arma_b == "machado_madeira"
		p.equipar("lanca_sal")
		certo = certo and p.weapon_id == minha and p.arma_b == "lanca_sal" and Game.unlocks.has("arma:machado_madeira")
		for outra in vistas:
			p.equipar(outra)  # a dele já está na mão; as das outras classes não entram
		certo = certo and p.weapon_id == minha and p.arma_b == "lanca_sal" and not vistas.keys().any(func(k): return Game.unlocks.has("arma:" + k))
		p.equipar("lanca_sal")
		certo = certo and p.weapon_id == "lanca_sal" and p.arma_b == minha
		p.equipar("lamina_sino")
		certo = certo and p.weapon_id == "lamina_sino" and p.arma_b == minha and Game.unlocks.has("arma:lanca_sal")
		p.receber_arma("machado_pedra")
		certo = certo and p.weapon_id == "lamina_sino" and p.arma_b == minha and not p.cabe_arma("machado_pedra") and p.cabe_arma("malho_lodo")
		p.receber_arma("malho_lodo")
		ver.call(certo and p.weapon_id == "malho_lodo" and p.arma_b == minha, "%s: a arma da classe fica na primária, e toda arma nova vai para a secundária" % Game.OFICIOS[of]["nome"])
	# temporada salva antes desta regra: [classe, mão, cinto] vira [mão, cinto, o que fica com o Ivo]
	for caso in [["fundidor", "maos", "", "marreta_fornalha", "", ""], ["fundidor", "lamina_sino", "", "lamina_sino", "marreta_fornalha", ""],
			["curandeira", "lamina_sino", "espada_sal", "lamina_sino", "cetro_sal", "espada_sal"], ["baluarte", "espada_vigia", "martelo_pedra", "espada_vigia", "martelo_pedra", ""],
			["mago", "cajado_triade", "cajado_aprendiz", "cajado_triade", "cajado_aprendiz", ""], ["bardo", "espada_vigia", "", "harpa_bardo", "", ""],
			["cacador", "marreta_fornalha", "lanca_sal", "arco_caca", "lanca_sal", ""]]:
		Game.unlocks.clear()
		p.oficio = caso[0]
		p.weapon_id = caso[1]
		p.arma_b = caso[2]
		p.firmar_arma_da_classe()
		ver.call(p.weapon_id == caso[3] and p.arma_b == caso[4] and (Game.unlocks.is_empty() if caso[5] == "" else Game.unlocks.has("arma:" + String(caso[5]))) and not p.firmar_arma_da_classe(),
			"temporada antiga: %s com %s e %s continua com %s e %s" % [caso[0], caso[1], caso[2] if caso[2] != "" else "nada", p.weapon_id, p.arma_b if p.arma_b != "" else "nada"])
	var sobe := true
	for id in vistas:
		var d := range(1, 4).map(func(n): return DeClasse.dano(id, n))
		sobe = sobe and d[0] == float(Game.WEAPONS[id]["dano"]) and d[1] > d[0] * 1.5 and d[2] > d[1] and DeClasse.coleta(id, 3) == int(Game.WEAPONS[id]["coleta"]) + 2
	ver.call(sobe and DeClasse.dano("machado_pedra", 3) == 28.0, "a forja do Ivo melhora a arma da classe, e só ela")


static func _passivas(mundo, p, chao: Vector3, ver: Callable) -> void:
	# Fundidor: no terceiro acerto pega fogo, e quem queima leva 25% a mais
	await _pega(mundo, p, "fundidor", chao)
	var alvo = Campo._bruto(mundo, p, Vector3(0, 0, -2.0))
	var um := _bate(p, alvo)
	_bate(p, alvo)
	var frio: bool = alvo.queima_left <= 0.0
	_bate(p, alvo)
	ver.call(frio and alvo.queima_left > 0.0 and _perto(_bate(p, alvo) / um, DeClasse.FORNALHA_MAIS), "Marreta da Fornalha: queima no terceiro acerto e fere mais quem está em chamas")
	await Campo._limpa(mundo, [alvo])

	# Batedor: a terceira pedra quica em até dois vizinhos
	await _pega(mundo, p, "batedor", chao)
	alvo = Campo._bruto(mundo, p, Vector3(0, 0, -7.0))
	var lados := [Vector3(3.0, 0, -7.5), Vector3(-3.0, 0, -7.5), Vector3(0, 0, -12.6)].map(func(v): return Campo._bruto(mundo, p, v))
	var limpo := true
	for i in 3:
		p.attack_cd = 0.0
		p._attack()
		await Campo._espera(mundo, 0.5)
		if i == 1:
			limpo = lados.all(func(e): return e.health == Campo.VIDA)
	ver.call(alvo.health < Campo.VIDA and limpo and lados[0].health < Campo.VIDA and lados[1].health < Campo.VIDA and lados[2].health == Campo.VIDA, "Funda do Batedor: a terceira pedra quica nos dois mais perto")
	await Campo._limpa(mundo, [alvo] + lados)

	# Curandeira: o quarto acerto devolve 4% da vida
	await _pega(mundo, p, "curandeira", chao)
	alvo = Campo._bruto(mundo, p, Vector3(0, 0, -2.0))
	var curou := _vida_que_volta(p, alvo, 4)
	ver.call(curou[0] < 0.003 and absf(curou[1] - DeClasse.SAL_CURA) < 0.01, "Cetro de Sal: o quarto acerto cura %.1f%%" % (curou[1] * 100.0))
	await Campo._limpa(mundo, [alvo])

	# Andarilho: acertar dá velocidade
	await _pega(mundo, p, "andarilho", chao)
	alvo = Campo._bruto(mundo, p, Vector3(0, 0, -2.4))
	p.estrada_left = 0.0
	_bate(p, alvo)
	ver.call(p.estrada_left > 2.0, "Bastão do Andarilho: acertar deixa mais rápido")
	p.estrada_left = 0.0
	await Campo._limpa(mundo, [alvo])

	# Sineiro: o quarto acerto toca o sino, atordoa em volta e adianta as habilidades
	await _pega(mundo, p, "sineiro", chao)
	alvo = Campo._bruto(mundo, p, Vector3(0, 0, -2.0))
	var atras = Campo._bruto(mundo, p, Vector3(0, 0, 2.0))
	p.skill_cd = 9.0
	for i in 3:
		_bate(p, alvo)
	limpo = atras.stun_left <= 0.0 and p.skill_cd > 8.5
	_bate(p, alvo)
	ver.call(limpo and atras.stun_left > 0.4 and alvo.stun_left > 0.4 and p.skill_cd < 8.1, "Maça-Sino: o quarto acerto atordoa em volta e adianta as habilidades (%.1f s)" % p.skill_cd)
	p.skill_cd = 0.0
	await Campo._limpa(mundo, [alvo, atras])

	# Armadilheiro: no quarto acerto as estacas ferem e prendem quem está em volta do alvo
	await _pega(mundo, p, "armadilheiro", chao)
	alvo = Campo._bruto(mundo, p, Vector3(0, 0, -2.0))
	atras = Campo._bruto(mundo, p, Vector3(0, 0, -4.6))
	for i in 3:
		_bate(p, alvo)
	limpo = atras.health == Campo.VIDA
	_bate(p, alvo)
	ver.call(limpo and atras.health < Campo.VIDA and atras.lento_left > 0.5 and alvo.lento_left > 0.5, "Machado-Gancho: no quarto acerto as estacas ferem e prendem em volta do alvo")
	await Campo._limpa(mundo, [alvo, atras])

	# Bardo: a quinta nota cura
	await _pega(mundo, p, "bardo", chao)
	alvo = Campo._bruto(mundo, p, Vector3(0, 0, -5.0))
	p.health = p.max_health * 0.5
	for i in 5:
		p.attack_cd = 0.0
		p._attack()
		await Campo._espera(mundo, 0.35)
		if i == 3:
			limpo = p.health < p.max_health * 0.515
	ver.call(alvo.health < Campo.VIDA and limpo and p.health > p.max_health * 0.525, "Harpa de Vaurel: a quinta nota cura (%.0f%% da vida)" % (100.0 * p.health / p.max_health))
	await Campo._limpa(mundo, [alvo])

	# Caçador: a primeira flecha em quem está inteiro fere 50% a mais
	await _pega(mundo, p, "cacador", chao)
	alvo = Campo._bruto(mundo, p, Vector3(0, 0, -8.0))
	var inteiro: float = DeClasse.antes(p, alvo, 100.0)
	alvo.health = Campo.VIDA * 0.8
	ver.call(is_equal_approx(inteiro, 150.0) and is_equal_approx(DeClasse.antes(p, alvo, 100.0), 100.0), "Arco de Caça: fere mais quem ainda está inteiro")
	p.attack_cd = 0.0
	p._attack()
	await Campo._espera(mundo, 0.6)
	ver.call(alvo.health < Campo.VIDA * 0.8, "Arco de Caça: a flecha voa e acerta a 8 m")
	await Campo._limpa(mundo, [alvo])


static func _pega(mundo, p, of: String, chao: Vector3) -> void:
	p.oficio = of
	p.arma_b = ""
	await Campo._arma(mundo, p, DeClasse.de(of), chao)


## Um golpe comum: quanto ele tirou do alvo.
static func _bate(p, alvo) -> float:
	var v: float = alvo.health
	p.attack_cd = 0.0
	p._attack()
	return v - alvo.health


## Com metade da vida: quanto ela subiu (fração) antes do acerto número `n` e com ele.
static func _vida_que_volta(p, alvo, n: int) -> Array:
	p.health = p.max_health * 0.5
	for i in n - 1:
		_bate(p, alvo)
	var antes: float = p.health / p.max_health - 0.5
	_bate(p, alvo)
	return [antes, p.health / p.max_health - 0.5]


static func _perto(a: float, b: float) -> bool:
	return absf(a - b) < b * 0.08
