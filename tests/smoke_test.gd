## Teste de fumaça: roda o jogo sem tela, exercita os sistemas principais e sai.
## Uso: godot --headless --path . res://tests/smoke_test.tscn
extends Node

var main
var failures: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 4.0
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		print("  FALHA ", what)
		failures.append(what)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _run() -> void:
	await wait(0.2)
	var p = main.player
	check(main.menu.is_open, "menu de ofício abre no início")
	main.menu.close()
	main._choose_oficio(p, "fundidor", true)
	check(p.oficio == "fundidor" and p.max_health == 125.0, "Fundidor aplica +25% de vida")

	for k in Game.stock.keys():
		Game.add(k, 200)
	main._craft(p, "arma", "martelo_pedra")
	main.menu.close()
	check(p.weapon_id == "martelo_pedra" and p.gather == 3, "forja troca a arma")
	main._craft(p, "armadura", "couraca_pedra")
	main.menu.close()
	check(p.defense > 0.0, "forja troca a armadura")

	main._upgrade_bell()
	main.menu.close()
	main._upgrade_bell()
	main.menu.close()
	check(main.bell.level == 3, "sino sobe até o nível 3")

	check(main.try_build("muro", Vector3(10, 0, 10), Vector3.FORWARD, p), "constrói muro")
	check(main.try_build("torre", Vector3(-10, 0, 10), Vector3.FORWARD, p), "constrói torre")
	check(not main.try_build("torre", Vector3(-10, 0, 10), Vector3.FORWARD, p), "não constrói em cima de outra")
	main._choose_oficio(p, "armadilheiro", false)
	check(main.build_cost("torre", p)["pedra"] == 3, "Armadilheiro paga metade na torre")
	check(main.try_build("armadilha", Vector3(0, 0, 12), Vector3.FORWARD, p), "constrói armadilha")
	main._choose_oficio(p, "fundidor", false)

	main.interact(p)
	main.menu.close()

	# noite com ondas
	main.phase_left = 0.01
	await wait(1.5)
	var seen := get_tree().get_nodes_in_group("enemies").size()
	check(main.is_night, "a noite começa")
	check(seen > 0, "Enfumados aparecem")
	p.attack_cd = 0.0
	p._attack()
	p._use_skill()
	check(p.skill_cd > 0.0, "habilidade entra em recarga")
	for e in get_tree().get_nodes_in_group("enemies"):
		e.stun(1.0)
		e.take_hit(5.0, p)

	# avança até a noite final
	var guard := 0
	while main.day < main.FINAL_NIGHT or not main.is_night:
		main.phase_left = 0.01
		await wait(0.5)
		guard += 1
		if guard > 40:
			break
	await wait(2.0)
	check(is_instance_valid(main.colossus), "o colosso aparece na noite final")
	if is_instance_valid(main.colossus):
		main.colossus.take_hit(99999.0, p)
	await wait(0.5)
	check(main.state == "won", "derrotar o colosso vence a partida")

	print("")
	if failures.is_empty():
		print("SMOKE OK")
		get_tree().quit(0)
	else:
		print("SMOKE FALHOU: ", ", ".join(failures))
		get_tree().quit(1)
