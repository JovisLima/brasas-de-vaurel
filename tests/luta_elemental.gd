## Luta solta com os colossos elementais, no mapa real, com o jogador de verdade: ele corre em volta, rola, bate, morre e
## volta. Confere que cada variação usa os ataques dela (o maior na fúria), que o empurrão funciona, que a morte no meio
## de um ataque não deixa nada para trás.
## godot --headless --path . res://tests/luta_elemental.tscn -- [segundos] [tipo+elemento...]
## `segundos` é cada metade da luta (calmo, na fúria); com menos de 13 não dá tempo de ele usar os três ataques.
extends Node

const Util = preload("res://scripts/util.gd")
const LUTAS := ["carapacu+gelo", "tecelao+fogo", "mae_lodo+agua", "arauto+raio", "eco+terra", "carapacu+sombra"]

var main
var falhas := 0
var _t := 0.0
var _rola_em := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://luta_temporada_%d.json" % OS.get_process_id()
	Save.account_path = "user://luta_conta_%d.json" % OS.get_process_id()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	_rodar.call_deferred()


func check(certo: bool, o_que: String) -> void:
	print("  ok   " if certo else "  FALHA ", o_que)
	if not certo:
		falhas += 1


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var tempo := float(args[0]) if args.size() > 0 else 30.0
	seed(3)
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240  # mesmo passo de física de 1/60 s com o tempo acelerado
	Engine.max_physics_steps_per_frame = 32
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.state = "playing"
	main.set_process(false)  # sem noite, bichos nem relógio: só a luta
	main.bell.max_health = 1e9
	main.bell.health = 1e9
	main.player._mira_mouse = false
	for luta in (Array(args.slice(1)) if args.size() > 1 else LUTAS):
		await _luta(String(luta).get_slice("+", 0), String(luta).get_slice("+", 1), tempo)
	print("LUTA ELEMENTAL OK" if falhas == 0 else "LUTA ELEMENTAL FALHOU: %d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func _luta(kind: String, el: String, tempo: float) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await get_tree().physics_frame
	var p = main.player
	var havia := {}
	for n in main.get_children() + main.impactos.get_children():
		havia[n.get_instance_id()] = true
	main._spawn_boss(kind, 0, el)
	var c = main.colossus
	print("%s:" % c.boss_name())
	# um tanto à frente dele no caminho, em chão firme
	var ini: Vector3 = c.global_position
	var onde: Vector3 = ini + (c.rota[1] - ini).normalized() * 9.0 if c.rota.size() > 1 else ini + Vector3(0, 0, 9)
	p.global_position = Vector3(onde.x, main.altura(onde) + 0.5, onde.z)
	p.health = p.max_health
	c.max_health = 1e5
	c.health = 1e5
	var g = c.elementais
	var usou := {}
	var quedas := 0
	var males := {}
	var antes := false
	_t = 0.0
	Input.action_press("move_right")
	while _t < tempo * 2.0:
		await get_tree().physics_frame
		_t += get_physics_process_delta_time()
		if not is_instance_valid(c):
			break
		if _t > tempo and c.fase == 1:
			_sem_ancoras()
			c.health = c.max_health * 0.45  # metade da luta na fúria
			c.take_hit(1.0, p)
		_pilotar(p, c)
		if g.ultimo != "":
			usou[g.ultimo] = true
		for m in p.males:
			males[m] = true
		if p.dead and not antes:
			quedas += 1
			p.respawn_left = 1.0
		antes = p.dead
	_soltar()
	var kit: Array = g.KIT[el]
	check(usou.size() == kit.size(), "usou %s (%d vezes; você caiu %d)" % [usou.keys(), g.usados, quedas])
	check(is_instance_valid(c) and c.fase == 2, "entrou na fúria")
	check(c.global_position.distance_to(ini) > tempo * 0.5, "seguiu a rota lutando (%d m)" % int(c.global_position.distance_to(ini)))
	if el == "agua":
		for nome in ["mare", "redemoinho"]:
			check(await _empurra(g, nome, p, c), "%s leva quem está no caminho" % nome)
	if el != "gelo":
		check(males.has(el), "deixou o mal do elemento em quem joga")
	# cai no meio do maior ataque: nada pode sobrar
	if p.dead:
		p._respawn()
	p.global_position = c.global_position + Vector3(0, 0.5, 8)
	g.usar(kit[2], p)
	await _espera(0.7)
	_sem_ancoras()
	await _espera(0.2)
	c.health = 1.0
	c.shell_hp = 0.0
	c.shield = 0
	c.take_hit(500.0, p)
	await _espera(0.5)
	check(not is_instance_valid(c) or c.health <= 0.0, "caiu no meio do ataque")
	var vida: float = p.health
	await _espera(13.0)
	var sobra := _restos(havia)
	check(sobra.is_empty(), "nada ficou para trás %s" % [sobra])
	check(p.health >= vida or p.dead == false, "o ataque dele acabou junto")
	main.colossus = null


## Com o jogador de pé e parado perto do colosso, o ataque de água `nome` mexe com ele?
func _empurra(g, nome: String, p, c) -> bool:
	if p.dead:
		p._respawn()
	p.health = p.max_health
	p.empurrao = Vector3.ZERO
	p.global_position = c.global_position + (c.global_basis.z * Vector3(1, 0, 1)).normalized() * 7.0 + Vector3(0, 0.5, 0)
	g.usar(nome, p)
	for i in 240:
		await get_tree().physics_frame
		if p.empurrao.length() > 0.5:
			return true
	return false


## O que apareceu no mundo durante a luta e ainda está lá, menos o que o colosso deixa cair (tem script próprio).
func _restos(antes: Dictionary) -> Array:
	var r: Array = []
	for n in main.get_children() + main.impactos.get_children():
		if Fx.players_3d.has(n) or Fx.players_colosso.has(n):
			continue  # as vozes de som são sempre as mesmas: nascem no primeiro uso e ficam
		if not antes.has(n.get_instance_id()) and (n.get_script() == null or String(n.get_script().resource_path).contains("element")):
			r.append(String(n.name))
	for n in get_tree().get_nodes_in_group("vfx_estado"):
		r.append(String(n.name))
	return r


## O Tecelão não apanha enquanto tiver um fio-âncora.
func _sem_ancoras() -> void:
	for a in get_tree().get_nodes_in_group("anchors"):
		a.take_hit(9999.0, main.player)


func _espera(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()


func _soltar() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)


## Corre em volta dele a uns 5 m, bate quando dá e rola de tempo em tempo.
func _pilotar(p, c) -> void:
	if p.dead:
		_soltar()
		return
	var para: Vector3 = c.global_position - p.global_position
	para.y = 0.0
	var longe := para.length()
	if longe > 40.0:
		p.global_position = c.global_position - para.normalized() * 9.0 + Vector3(0, 0.5, 0)
	var d := para.normalized()
	var lado := Vector3(-d.z, 0, d.x) * (1.0 if fmod(_t, 9.0) < 4.5 else -1.0)
	var quer := (lado + d * clampf((longe - float(c.hit_radius) - 1.8) * 0.5, -1.0, 1.0)).normalized()
	_eixo("move_left", "move_right", quer.x)
	_eixo("move_up", "move_down", quer.z)
	if _t > _rola_em:
		_rola_em = _t + randf_range(1.2, 3.0)
		p.rolar(quer)
	elif longe < float(c.hit_radius) + 2.6 and p.attack_cd <= 0.0 and p.dash_left <= 0.0:
		p.facing = d
		p._attack(false)


func _eixo(menos: String, mais: String, v: float) -> void:
	for a in [[menos, -v], [mais, v]]:
		if float(a[1]) > 0.25:
			Input.action_press(a[0], clampf(float(a[1]), 0.0, 1.0))
		else:
			Input.action_release(a[0])
