## Teste dos elementos: tabelas de vantagem, elemento das armas, variantes dos colossos pelo tempo e o que muda no dano.
## godot --headless --path . res://tests/elementos_teste.tscn
extends Node

const Elementos = preload("res://scripts/elementos.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const VfxColossos = preload("res://scripts/vfx_colossos.gd")
const Tema = preload("res://scripts/tema.gd")

var main
var falhas := 0


func _ready() -> void:
	seed(26)
	Save.season_path = "user://teste_elementos_temporada.json"
	Save.account_path = "user://teste_elementos_conta.json"
	Save.delete_season()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	_tabelas()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(cond: bool, o_que: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + o_que)
	if not cond:
		falhas += 1


func _tabelas() -> void:
	for el in Elementos.ORDEM:
		check(Elementos.fraquezas(el).size() == 2 and not el in Elementos.fraquezas(el) and el in Elementos.resistencias(el),
			"%s: fraco contra %s, resiste a %s" % [Elementos.nome(el), Elementos.nomes(Elementos.fraquezas(el)), Elementos.nomes(Elementos.resistencias(el))])
		var soma := 0.0
		for alvo in Elementos.ORDEM:
			soma += Elementos.mult(el, alvo)
		check(absf(soma / 6.0 - 1.0) < 0.04, "%s bate ×%.2f na média" % [Elementos.nome(el), soma / 6.0])
		check(Tema.icone(Elementos.icone(el)) != null, "ícone de %s aparece na interface" % Elementos.nome(el))
		for chave in ["nucleo", "energia", "borda", "fumaca", "acento", "aviso", "queimado", "detrito", "detrito_cor", "materia"]:
			if not Elementos.paleta(el).has(chave):
				check(false, "paleta de %s sem %s" % [el, chave])
	check(Elementos.mult("fogo", "gelo") == Elementos.FORTE and Elementos.mult("gelo", "fogo") == Elementos.FRACO and Elementos.mult("fogo", "agua") == Elementos.FRACO and Elementos.mult("fogo", "raio") == 1.0,
		"fogo derrete o gelo e perde para a água")
	check(Elementos.mult("", "gelo") == 1.0 and Elementos.mult("fogo", "") == 1.0, "sem elemento não muda o dano")
	var sem: Array = Game.WEAPONS.keys().filter(func(w): return w != "maos" and not Elementos.existe(Elementos.da_arma(w)))
	check(sem.is_empty(), "toda arma tem elemento %s" % [sem])
	for el in Elementos.ORDEM:
		if not Game.WEAPONS.keys().any(func(w): return Elementos.da_arma(w) == el):
			check(false, "nenhuma arma de %s" % el)
	var fora: Array = (Elementos.DOS_INIMIGOS.keys() + Elementos.DOS_COLOSSOS.keys()).filter(func(k): return not EnemyScript.KINDS.has(k))
	check(fora.is_empty(), "todo inimigo da tabela existe %s" % [fora])


func _run() -> void:
	var p = main.player
	for i in 5:
		await get_tree().physics_frame
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.set_process(false)
	await get_tree().physics_frame

	# dano pelo elemento da arma na mão
	for d in [["martelo_pedra", Elementos.FORTE], ["lanca_sal", Elementos.FRACO], ["fuso_cinza", 1.0]]:
		var lobo = main._make_enemy("lobo_gelo", Vector3(0, 0.3, -40))
		lobo.max_health = 1000.0
		lobo.health = 1000.0
		p.weapon_id = d[0]
		lobo.take_hit(100.0, p)
		check(is_equal_approx(1000.0 - lobo.health, 100.0 * float(d[1])), "%s no Lobo de Gelo: %.0f de 100" % [Game.WEAPONS[d[0]]["nome"], 1000.0 - lobo.health])
		lobo.queue_free()
	var esc = main._make_enemy("lobo_gelo", Vector3(0, 0.3, -40))
	esc.health = 1000.0
	esc.take_hit(100.0, null, "fogo")
	check(is_equal_approx(1000.0 - esc.health, 140.0), "torre e Sino batem com fogo")
	esc.queue_free()

	# o tempo escolhe a variante
	var esperado := {"chuva": "agua", "trovoada": "raio", "nevasca": "gelo", "chuva_cinzas": "fogo", "neblina": "sombra", "vendaval": "terra", "": ""}
	for t in esperado:
		main.tempo.definir(t)
		check(main.tempo.codigo() == t and Elementos.variante("carapacu", main.tempo) == esperado[t], "tempo '%s' traz '%s'" % [t, esperado[t]])
	check(Elementos.variante("silencio", main.tempo) == "", "o Silêncio não muda")
	for t in esperado:
		main.tempo.definir(t)
		main._spawn_boss("carapacu", 0)
		var b = main.colossus
		var v: String = esperado[t]
		var nome: String = "Carapaçu" if v == "" else "Carapaçu de " + Elementos.nome(v)
		check(b.boss_name() == nome and b.elemento == (v if v != "" else "gelo") and b.boss_info()["elemento"] == b.elemento, nome)
		check(VfxColossos.paleta(b.kind_fx()) == (Elementos.paleta(v) if v != "" else VfxColossos.paleta("carapacu")), "efeitos na cor de " + nome)
		b.shell_hp = 0.0
		var fraco: String = Elementos.fraquezas(b.elemento)[0]
		var antes: float = b.health
		b.take_hit(100.0, null, fraco)
		check(is_equal_approx(antes - b.health, 140.0), "%s leva +40%% de %s" % [nome, Elementos.nome(fraco)])
		main.colossus = null
		b.queue_free()
		await get_tree().physics_frame

	# a morte de cada um com a paleta de cada elemento vai até o fim (erro de script no meio dela também reprova: ver a saída)
	Engine.time_scale = 4.0
	for tipo in ["carapacu", "mae_lodo", "tecelao", "arauto", "eco", "sentinela"]:
		for t in esperado:
			main.tempo.definir(t)
			main._spawn_boss(tipo, 0)
			var m = main.colossus
			main.colossus = null
			await get_tree().physics_frame
			VfxColossos.morte(m.visual, m.kind_fx(), main)
			m.queue_free()
			await get_tree().create_timer(0.4).timeout
		await get_tree().create_timer(14.0).timeout
		var sobra: Array = main.get_children().filter(func(n): return n.name.begins_with("ColossoCaido"))
		check(sobra.is_empty(), "%s: as sete mortes terminam e o corpo some (%d ficaram)" % [tipo, sobra.size()])
	Engine.time_scale = 1.0
	main.tempo.definir("")

	# sorteio: em dia de colosso o tempo quase sempre vira, e todos os elementos aparecem
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var conta := {}
	for i in 400:
		main.tempo._ultimo = ""
		main.tempo.sortear(4, rng)
		conta[main.tempo.codigo()] = int(conta.get(main.tempo.codigo(), 0)) + 1
	check(conta.size() == 7 and int(conta[""]) < 120, "dia de colosso: %s" % [conta])
	conta.clear()
	for i in 200:
		main.tempo.sortear(1, rng)
		conta[main.tempo.codigo()] = int(conta.get(main.tempo.codigo(), 0)) + 1
	check(conta.keys() == [""], "no dia 1 o tempo continua limpo")

	# salvamento: o tempo com raios e a variante do colosso voltam
	main.day = 4
	main.tempo.definir("trovoada")
	check(main.previsao_do_colosso() == "Carapaçu de Raio vem aí: use Terra ou Sombra.", main.previsao_do_colosso())
	main._start_night()
	check(is_instance_valid(main.colossus) and main.colossus.variante == "raio", "na noite de trovoada sobe o Carapaçu de Raio")
	var foto: Dictionary = main.foto_do_meio()
	check(String(foto["colosso"]["variante"]) == "raio", "o salvamento guarda a variante")
	main.tempo.definir("")
	main._spawn_boss("carapacu", 0, String(foto["colosso"]["variante"]))
	check(main.colossus.boss_name() == "Carapaçu de Raio", "e ela volta mesmo se o tempo já mudou")

	# coop: o que o convidado recebe do anfitrião
	var info: Dictionary = main.colossus.boss_info()
	var c2 = main.BossScript.new()
	c2.main = main
	c2.kind = "carapacu"
	main.add_child(c2)
	c2.set_physics_process(false)
	c2.aplicar_rede(info)
	check(c2.variante == "raio" and c2.elemento == "raio" and c2.boss_name() == "Carapaçu de Raio", "convidado recebe a variante")
	c2.queue_free()
	var foto_r: Dictionary = main.foto_rapida()
	check(foto_r["ini"].any(func(d): return d.size() > 7 and String(d[7]) == "raio"), "a foto da rede leva a variante de cada colosso")
	check(String(main.foto_lenta()["tempo"]) == main.tempo.codigo(), "a foto da rede leva o tempo")

	# interface
	main.hud.set_colosso(info)
	check(main.hud.boss_fraco.visible and main.hud.boss_nome.text == "Carapaçu de Raio", "a barra do colosso mostra a fraqueza")
	var ficha := {}
	main._ficha_arma(ficha, p, "martelo_pedra", 1)
	check(String(ficha["ficha"]["elemento"]) == "fogo" and String(ficha["ficha"]["tipo"]).contains("Fogo"), "a ficha da arma diz o elemento")
	await _ataques(p)
	await _males(p)
	print("ELEMENTOS OK" if falhas == 0 else "ELEMENTOS: %d falha(s)" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


## Roda um ataque inteiro sem esperar quadros e devolve quanto o jogador perdeu. `onde` (t → Vector3 ou null) o leva
## de um lugar para outro no meio do ataque.
func _apanha(b, p, nome: String, onde := Callable()) -> float:
	var g = b.elementais
	for l in [g._agenda, g._frentes, g._ondas, g._zonas, g._soltos]:
		l.clear()
	p.max_health = 1e7
	p.health = 1e7
	p.males.clear()
	p.slow_left = 0.0
	g.usar(nome, p)
	g._cd = 1e9
	for i in 240:
		if onde.is_valid():
			p.global_position = onde.call(i / 30.0)
		g.passo(1.0 / 30.0)
	return 1e7 - p.health


func _ataques(p) -> void:
	const Golpes = preload("res://scripts/golpes_elementais.gd")
	const LONGE := {"coroa": 9.0, "mare": 10.0, "leque": 9.0, "pancadas": 8.0, "eclipse": 13.0, "fendas": 9.0}
	var centro := Vector3(0, main.altura(Vector3(0, 0, -45)), -45)
	p.esquiva_left = 0.0
	for el in Golpes.KIT:
		main._spawn_boss("carapacu", 0, el)
		var b = main.colossus
		b.set_physics_process(false)
		b.global_position = centro
		check(b.elementais != null and b.elementais.el == el, "%s tem os ataques do elemento" % b.boss_name())
		for nome in Golpes.KIT[el]:
			p.global_position = centro + Vector3(0.6, 0, float(LONGE.get(nome, 11.0)))
			var parado: Vector3 = p.global_position
			var levou := 0.0
			for vez in 4:
				p.global_position = parado
				levou = _apanha(b, p, nome)
				if levou > 0.0:
					break
			check(levou > 0.0, "%s: quem fica parado leva %.0f" % [nome, levou])
			check(p.slow_left > 0.0 if el == "gelo" else p.males.has(el) or nome == "meteoros", "%s deixa o mal de %s" % [nome, Elementos.nome(el)])
			p.esquiva_left = 99.0
			p.global_position = parado
			check(_apanha(b, p, nome) == 0.0, "rolar atravessa " + nome)
			p.esquiva_left = 0.0
			p.males.clear()
		# cada um tem um lugar certo para ficar
		var g = b.elementais
		var raio: float = b.hit_radius
		match el:
			"fogo":
				p.global_position = centro + Vector3(0, 0, 10)
				check(_apanha(b, p, "fendas", func(_t): return centro + Vector3(sin(TAU / 10.0), 0, cos(TAU / 10.0)) * 10.0) == 0.0, "entre as fendas não queima")
			"gelo":
				p.global_position = centro + Vector3(0, 0, raio + 0.4)
				check(_apanha(b, p, "coroa") == 0.0, "colado nele a coroa não pega")
			"agua":
				p.global_position = centro + Vector3(0, 0, 10)
				var vao := func(_t) -> Vector3:
					var a: Array = g.desenho[4] if not g.desenho.is_empty() and String(g.desenho[0]) == "mare" else [PI * 0.5]
					return centro + Vector3(cos(a[0]), 0, sin(a[0])) * 10.0
				check(_apanha(b, p, "mare", vao) == 0.0, "a maré passa em volta de quem está no vão")
			"terra":
				check(_apanha(b, p, "pancadas", func(t): return centro + Vector3(0, 0, 8.0 if t < 1.05 else 4.6)) == 0.0, "quem entra onde já bateu escapa das pancadas")
			"sombra":
				p.global_position = centro + Vector3(0, 0, 10)
				var luz := func(_t) -> Vector3:
					var l: Array = g.desenho[2] if not g.desenho.is_empty() and String(g.desenho[0]) == "eclipse" else []
					return l[0] if not l.is_empty() else centro + Vector3(0, 0, 10)
				check(_apanha(b, p, "eclipse", luz) == 0.0, "na luz o eclipse não pega")
		main.colossus = null
		b.queue_free()
		await get_tree().physics_frame
	# o colosso de sempre continua com os golpes dele
	main._spawn_boss("carapacu", 0, "")
	check(main.colossus.elementais == null, "sem variante, os golpes são os de sempre")
	main.colossus.queue_free()
	main.colossus = null
	p.males.clear()
	p.slow_left = 0.0


func _males(p) -> void:
	const Estados = preload("res://scripts/estados_elementais.gd")
	const ARMA := {"fogo": "martelo_pedra", "gelo": "lanca_sal", "agua": "lanca_mare", "raio": "racha_nevoa", "terra": "machado_pedra", "sombra": "fuso_cinza"}
	for el in Elementos.ORDEM:
		p.weapon_id = ARMA[el]
		check(Elementos.da_arma(ARMA[el]) == el, "%s é de %s" % [ARMA[el], Elementos.nome(el)])
		var e = main._make_enemy("bruto", Vector3(0, 0.3, -40))
		e.set_physics_process(false)
		e.max_health = 400.0
		e.health = 400.0
		var golpes := 0
		while e.health > 40.0 and (e.estados == null or not e.estados.ativos.has(el)):
			e.take_hit(20.0, p)
			golpes += 1
		check(e.estados != null and e.estados.ativos.has(el), "%s: o efeito dispara em %d golpes de 20 num Bruto de 400" % [Elementos.nome(el), golpes])
		var antes: float = e.health
		match el:
			"fogo":
				for i in 150:
					e.estados.passo(1.0 / 30.0)
				check(antes - e.health > 10.0 and not e.estados.ativos.has("fogo"), "em chamas perde %.0f de vida e apaga" % (antes - e.health))
			"gelo":
				check(e.stun_left > 1.0, "congelado não anda")
			"agua":
				check(e.lento_left > 5.0 and e.lento_fator < 0.9, "encharcado anda mais devagar")
				p.weapon_id = ARMA["raio"]
				e.take_hit(20.0, p)
				check(float(e.estados._enche["raio"]) > 1.9 * 20.0 / e.estados._medida("raio"), "encharcado, o raio enche o dobro")
			"raio":
				var outro = main._make_enemy("bruto", e.global_position + Vector3(2, 0, 0))
				outro.set_physics_process(false)
				var vida: float = outro.health
				e.estados.disparar("raio", p)
				check(outro.health < vida, "a descarga pula para o vizinho")
				antes = e.health
				e.take_hit(20.0, null, "neutro")
				check(is_equal_approx(antes - e.health, 20.0 * Estados.RAIO_LEVA), "eletrocutado leva mais dano")
				outro.queue_free()
			"terra":
				check(e.stun_left > 0.5, "abalado fica tonto")
			"sombra":
				p.max_health = 1000.0
				p.health = 1000.0
				p.esquiva_left = 0.0
				p.take_damage(100.0, e)
				var com: float = 1000.0 - p.health
				e.estados.ativos.clear()
				p.health = 1000.0
				p.take_damage(100.0, e)
				check(absf(com / (1000.0 - p.health) - Estados.SOMBRA_MACHUCA) < 0.02, "enfraquecido machuca menos")
		e.queue_free()
		await get_tree().physics_frame
	# mesmo elemento: não pega
	p.weapon_id = "martelo_pedra"
	var lobo = main._make_enemy("lobo_brasa", Vector3(0, 0.3, -40))
	lobo.set_physics_process(false)
	lobo.max_health = 5000.0
	lobo.health = 5000.0
	for i in 40:
		lobo.take_hit(50.0, p)
	check(lobo.estados == null or not lobo.estados.ativos.has("fogo"), "bicho de fogo não pega fogo")
	lobo.queue_free()
	# colosso: o gelo não prende
	main._spawn_boss("eco", 0, "")
	var b = main.colossus
	b.set_physics_process(false)
	p.weapon_id = "lanca_sal"
	var n := 0
	while n < 200 and (b.estados == null or not b.estados.ativos.has("gelo")):
		b.take_hit(40.0, p)
		n += 1
	check(b.stun_left <= 0.0 and b.lento_left > 3.0 and n > 3, "o colosso resfria em %d golpes de 40, sem congelar" % n)
	main.colossus = null
	b.queue_free()
	# jogador: cada mal faz o que diz, e o convidado recebe a lista
	p.weapon_id = "maos"
	p.max_health = 100.0
	p.health = 50.0
	p.males = {"sombra": 5.0}
	p.curar(0.2)
	check(is_equal_approx(p.health, 60.0), "enfraquecido, a cura vale metade")
	p.males = {"fogo": 3.0}
	p.queima = 4.0
	p.queima_t = 0.0
	for i in 100:
		Estados.passo_jogador(p, 1.0 / 30.0)
	check(p.health < 55.0 and p.males.is_empty(), "em chamas perde vida e o fogo acaba")
	p.males = {"fogo": 3.0, "raio": 2.0}
	p.esquiva_left = 0.3
	Estados.passo_jogador(p, 0.01)
	check(not p.males.has("fogo") and p.males.has("raio"), "rolar apaga o fogo")
	p.esquiva_left = 0.0
	var foto: Array = p.foto_efeitos()
	p.males = {}
	p.aplicar_efeitos(foto)
	check(p.males.has("raio"), "o convidado recebe os males dele")
	var faixa: Array = load("res://scripts/efeitos_ativos.gd").lista(main, p)
	check(faixa.any(func(x): return String(x["nome"]) == "Eletrocutado" and Tema.tex(String(x["icone"])) != null), "o HUD mostra o mal com ícone")
	p.males = {}
	await get_tree().physics_frame
