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
		for chave in ["nucleo", "energia", "borda", "fumaca", "acento", "aviso", "queimado", "detrito", "detrito_cor", "aura_tex", "aura_aditivo", "materia"]:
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
	var esperado := {"chuva": "agua", "trovoada": "raio", "nevasca": "gelo", "chuva_cinzas": "fogo", "neblina": "sombra", "": ""}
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

	# sorteio: em dia de colosso o tempo quase sempre vira, e todos os elementos aparecem
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var conta := {}
	for i in 400:
		main.tempo._ultimo = ""
		main.tempo.sortear(4, rng)
		conta[main.tempo.codigo()] = int(conta.get(main.tempo.codigo(), 0)) + 1
	check(conta.size() == 6 and int(conta[""]) < 120, "dia de colosso: %s" % [conta])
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
	check(String(ficha["ficha"]["texto"][0][0]) == "Elemento: Fogo", "a ficha da arma diz o elemento")
	print("ELEMENTOS OK" if falhas == 0 else "ELEMENTOS: %d falha(s)" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
