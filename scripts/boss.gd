## Colossos da temporada. Cada um tem um ponto fraco, como no roteiro:
## - Carapaçu: a concha absorve o dano até rachar; depois a carne fica exposta.
## - Mãe-Lodo: se divide em filhotes ao perder vida, a menos que esteja seca pelo fogo; deixa lama que atrasa.
## - Tecelão de Cinza: invulnerável enquanto houver fios-âncora; puxa Enfumados de qualquer lado.
## - Arauto de Ferrugem: o sino desafinado inverte os controles; afinar no Sino-Brasa (E) o deixa vulnerável.
## - O Silêncio: apaga as luzes e o som; só pode ser ferido depois de tocar o sino reforjado 4 vezes (E).
extends "res://scripts/enemy.gd"

const AnchorScript = preload("res://scripts/anchor.gd")
const MudScript = preload("res://scripts/mud.gd")

const NAMES := {
	"carapacu": "Carapaçu", "mae_lodo": "Mãe-Lodo", "tecelao": "O Tecelão de Cinza",
	"arauto": "Arauto de Ferrugem", "silencio": "O Silêncio",
}

var shell_hp := 0.0
var shell_max := 400.0
var shell: Node3D
var dry_left := 0.0
var splits_done := 0
var mud_cd := 5.0
var anchors: Array = []
var threads: Array = []
var summon_cd := 6.0
var toll_cd := 9.0
var tuned_left := 0.0
var shield := 0
var warn_cd := 0.0


func boss_name() -> String:
	return NAMES[kind]


func _ready() -> void:
	super._ready()
	var s: float = KINDS[kind]["escala"]
	match kind:
		"carapacu":
			# uma torre em ruínas servindo de concha
			shell_hp = shell_max
			shell = Node3D.new()
			visual.add_child(shell)
			var tower := Util.mesh(shell, Util.cyl(1.0, 1.7, 3.2, 8), Color(0.5, 0.46, 0.4), Vector3(0, 3.4, 0.6))
			tower.rotation.x = 0.5
			for i in 4:
				Util.mesh(shell, Util.box(Vector3(0.5, 0.6, 0.5)), Color(0.45, 0.42, 0.37), Vector3(-0.8 + 0.55 * i, 5.0, -0.1))
			for side in [-1.0, 1.0]:
				Util.mesh(visual, Util.box(Vector3(0.6, 0.6, 2.4)), Color(0.6, 0.32, 0.18), Vector3(1.7 * side, 1.6, -1.2))
		"mae_lodo":
			body_mesh.scale = Vector3(1.4, 0.75, 1.4)
			for i in 6:
				var a := TAU * i / 6.0
				Util.mesh(visual, Util.sphere(0.7), base_color.lightened(0.1), Vector3(cos(a) * 1.4, 0.6, sin(a) * 1.4))
		"tecelao":
			for i in 6:
				var a := TAU * i / 6.0
				var arm := Util.mesh(visual, Util.cyl(0.08, 0.18, 3.0, 6), Color(0.55, 0.55, 0.6), Vector3(cos(a) * 1.3, 3.2, sin(a) * 1.3))
				arm.rotation = Vector3(sin(a) * 0.9, 0, -cos(a) * 0.9)
			_spawn_anchors.call_deferred()
		"arauto":
			Util.mesh(visual, Util.box(Vector3(2.2, 1.6, 1.4)), Color(0.48, 0.3, 0.18), Vector3(0, 3.2, 0))
			Util.mesh(visual, Util.cyl(0.5, 0.9, 1.0), Color(0.6, 0.4, 0.2), Vector3(1.6, 3.0, -0.6), 0.5)
		"silencio":
			shield = 4
			body_mesh.scale = Vector3(1.0, 1.3, 1.0)
			var veil := Util.mesh(visual, Util.sphere(2.2), Color(0.0, 0.0, 0.0, 0.55), Vector3(0, 2.4 * s / 3.6, 0))
			var veil_mat := veil.material_override as StandardMaterial3D
			veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if health <= 0.0:
		return
	warn_cd -= delta
	dry_left -= delta
	tuned_left -= delta
	match kind:
		"mae_lodo":
			mud_cd -= delta
			if mud_cd <= 0.0:
				mud_cd = 6.0
				var mud = MudScript.new()
				main.add_child(mud)
				mud.global_position = Vector3(global_position.x, 0.03, global_position.z)
		"tecelao":
			_update_threads()
			summon_cd -= delta
			if summon_cd <= 0.0 and _anchors_alive() > 0:
				summon_cd = 8.0
				for i in 2:
					main._spawn_enemy(false)
		"arauto":
			toll_cd -= delta
			if toll_cd <= 0.0:
				toll_cd = 10.0
				_toll()


func burn(seconds: float) -> void:
	if kind == "mae_lodo":
		if dry_left <= 0.0:
			Fx.burst(global_position + Vector3(0, 2.0, 0), Color(1.0, 0.6, 0.2), 10, 3.0, 0.15, 0.6)
		dry_left = maxf(dry_left, seconds)


func take_hit(amount: float, from: Node3D) -> void:
	if health <= 0.0:
		return
	match kind:
		"carapacu":
			if shell_hp > 0.0:
				shell_hp -= amount
				amount *= 0.25
				if shell_hp <= 0.0:
					_crack_shell()
		"tecelao":
			if _anchors_alive() > 0:
				_warn("Corte os fios-âncora na borda antes de atacar o Tecelão!")
				Util.flash(body_mesh, base_color)
				return
		"arauto":
			amount *= 2.0 if tuned_left > 0.0 else 0.5
		"silencio":
			if shield > 0:
				_warn("Toque o sino reforjado (E no Sino-Brasa) para romper o Silêncio!")
				return
	super.take_hit(amount, from)
	if kind == "mae_lodo" and health > 0.0:
		var threshold := max_health * (0.75 - 0.25 * splits_done)
		if splits_done < 3 and health <= threshold:
			splits_done += 1
			if dry_left > 0.0:
				_warn("O fogo secou a Mãe-Lodo: ela não conseguiu se dividir.")
			else:
				_split()


func _warn(text: String) -> void:
	if warn_cd > 0.0:
		return
	warn_cd = 3.0
	main.hud.toast(text)


func _crack_shell() -> void:
	Fx.play("estrondo")
	Fx.shake(0.5)
	Fx.burst(global_position + Vector3(0, 4.0, 0), Color(0.5, 0.46, 0.4), 30, 6.0, 0.35, 1.0)
	if is_instance_valid(shell):
		shell.queue_free()
	main.hud.toast("A concha do Carapaçu rachou! A carne está exposta.")


func _split() -> void:
	Fx.play("morte", 2.0)
	main.hud.toast("A Mãe-Lodo se dividiu! Use fogo (torres, Martelo-Brasa, sino) para secá-la.")
	for i in 3:
		var a := TAU * i / 3.0 + randf()
		main._make_enemy("lodinho", global_position + Vector3(cos(a) * 3.0, 0.3, sin(a) * 3.0))


func _spawn_anchors() -> void:
	var base_angle := randf() * TAU
	for i in 3:
		var a := base_angle + TAU * i / 3.0
		var r: float = main.PLATEAU_RADIUS - 2.0
		var anchor = AnchorScript.new()
		main.add_child(anchor)
		anchor.global_position = Vector3(cos(a) * r, 0, sin(a) * r)
		anchors.append(anchor)
		var line := Util.mesh(main, Util.cyl(0.06, 0.06, 1.0, 6), Color(0.85, 0.85, 0.9), Vector3.ZERO, 1.5)
		threads.append(line)


func _anchors_alive() -> int:
	var n := 0
	for a in anchors:
		if is_instance_valid(a):
			n += 1
	return n


## Mantém os fios esticados entre o Tecelão e cada âncora.
func _update_threads() -> void:
	for i in anchors.size():
		var line = threads[i]
		if not is_instance_valid(line):
			continue
		if not is_instance_valid(anchors[i]):
			line.queue_free()
			continue
		var from: Vector3 = anchors[i].global_position + Vector3(0, 1.5, 0)
		var to: Vector3 = global_position + Vector3(0, 3.0, 0)
		var mid := (from + to) / 2.0
		var length := from.distance_to(to)
		line.global_position = mid
		var dir := (to - from).normalized()
		if absf(dir.dot(Vector3.UP)) < 0.99:
			line.look_at(to, Vector3.UP)
			line.rotate_object_local(Vector3.RIGHT, PI / 2.0)
		line.scale = Vector3(1, length, 1)


## Arauto: o sino desafinado inverte os controles de quem está perto.
func _toll() -> void:
	Fx.play("sino", 4.0, 0.3)
	Util.ring(main, global_position, Color(0.7, 0.4, 0.2), 20.0)
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < 25.0:
			p.confused_left = 3.0
	main.hud.toast("O sino desafinado confundiu você! Afine-o no Sino-Brasa (E).")


## Chamado quando um jogador usa o Sino-Brasa durante a luta.
func bell_action() -> String:
	match kind:
		"arauto":
			tuned_left = 6.0
			stun(4.0)
			return "Você afinou o sino do Arauto! Ele fica vulnerável por alguns segundos."
		"silencio":
			if shield > 0:
				shield -= 1
				stun(2.0)
				Util.ring(main, global_position, Color(1.0, 0.8, 0.4), 6.0)
				if shield == 0:
					return "O Silêncio se rompeu! Agora ele pode ser ferido."
				return "O sino ecoa. Faltam %d toques." % shield
			return ""
	return ""


func boss_status() -> String:
	var extra := ""
	match kind:
		"carapacu":
			if shell_hp > 0.0:
				extra = "  ·  concha %d%%" % int(100.0 * shell_hp / shell_max)
		"mae_lodo":
			if dry_left > 0.0:
				extra = "  ·  seca"
		"tecelao":
			var n := _anchors_alive()
			if n > 0:
				extra = "  ·  %d fios-âncora" % n
		"arauto":
			if tuned_left > 0.0:
				extra = "  ·  afinado"
		"silencio":
			if shield > 0:
				extra = "  ·  faltam %d toques do sino" % shield
	return "%s  %d / %d%s" % [boss_name(), int(health), int(max_health), extra]
