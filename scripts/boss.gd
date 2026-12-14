## Colossos da temporada. Cada um tem um ponto fraco, como no roteiro:
## - Carapaçu: a concha absorve o dano até rachar; depois a carne fica exposta.
## - Mãe-Lodo: se divide em filhotes ao perder vida, a menos que esteja seca pelo fogo; deixa lama que atrasa.
## - Tecelão de Cinza: invulnerável enquanto houver fios-âncora; puxa Enfumados de qualquer lado.
## - Arauto de Ferrugem: o sino desafinado inverte os controles; afinar no Sino-Brasa (E) o deixa vulnerável.
## - O Silêncio: apaga as luzes e o som; só pode ser ferido depois de tocar o sino reforjado 4 vezes (E).
## Todos têm duas fases: com metade da vida eles se enfurecem (mais rápidos e fortes) e a defesa
## própria de cada um volta em parte. E todos têm um ponto fraco brilhando nas costas: golpes por trás
## dão +50% de dano, então vale cercar o colosso em vez de bater só de frente.
extends "res://scripts/enemy.gd"

const AnchorScript = preload("res://scripts/anchor.gd")
const MudScript = preload("res://scripts/mud.gd")
const MarcoScript = preload("res://scripts/marco.gd")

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
## Caminho até o Sino-Brasa (pontos no chão). Enquanto houver pontos, o colosso caminha por eles,
## a não ser que um jogador chegue perto: aí ele se vira para lutar.
var rota: Array = []
var marco: Node3D
var quedas := 0
## 1 = normal; 2 = enfurecido (abaixo de metade da vida).
var fase := 1
var ponto_fraco: MeshInstance3D
const MULT_PONTO_FRACO := 1.5
const FASE2_VIDA := 0.5


func boss_name() -> String:
	return NAMES[kind]


func _ready() -> void:
	super._ready()
	var s: float = KINDS[kind]["escala"]
	aggro_range = 14.0
	if not rota.is_empty():
		marco = MarcoScript.new()
		main.add_child(marco)
		marco.global_position = rota[0]
	# facho de névoa acesa sobre o colosso: dá para ver de longe onde ele está
	var facho := Util.mesh(self, Util.cyl(0.8, 1.6, 70.0, 10), Color(1.0, 0.35, 0.2), Vector3(0, 35.0, 0), 1.0)
	var fm := facho.material_override as StandardMaterial3D
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color.a = 0.18
	# ponto fraco: uma brasa exposta nas costas (o modelo olha para -Z, então as costas ficam em +Z)
	ponto_fraco = Util.mesh(visual, Util.sphere(0.16 * s), Color(1.0, 0.5, 0.12), Vector3(0, 1.3 * s, 0.5 * s), 1.4)
	match kind:
		"carapacu":
			# uma torre em ruínas servindo de concha
			shell_hp = shell_max
			_montar_concha()
		"mae_lodo":
			# poças de lama em volta
			for i in 6:
				var a := TAU * i / 6.0
				Util.mesh(visual, Util.cyl(0.8, 0.9, 0.1, 10), base_color.lightened(0.1), Vector3(cos(a) * 2.6, 0.05, sin(a) * 2.6))
		"tecelao":
			if not Rede.cliente():
				_spawn_anchors.call_deferred()
		"arauto":
			# o sino desafinado que ele carrega
			Util.mesh(visual, Util.cyl(0.5, 0.9, 1.0), Color(0.6, 0.4, 0.2), Vector3(1.9, 3.4, -0.6), 0.5)
		"silencio":
			shield = 4
			var veil := Util.mesh(visual, Util.sphere(3.4), Color(0.0, 0.0, 0.0, 0.3), Vector3(0, 3.4, 0))
			var veil_mat := veil.material_override as StandardMaterial3D
			veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _pick_target() -> Node3D:
	var t := super._pick_target()
	if t != null and t.is_in_group("players"):
		return t
	if not rota.is_empty() and is_instance_valid(marco):
		return marco
	return t


## Avança no caminho; se cair na névoa, sobe de novo no próximo ponto.
func _seguir_rota() -> void:
	if global_position.y < -8.0:
		var volta: Vector3 = rota[0] if not rota.is_empty() else main.bell.global_position + Vector3(0, 0, 8)
		global_position = volta + Vector3(0, 0.5, 0)
		velocity = Vector3.ZERO
		quedas += 1
		Fx.smoke(global_position + Vector3(0, 2.0, 0), 3.0)
	if rota.is_empty():
		return
	if Util.flat_dist(global_position, rota[0]) < 4.0:
		rota.pop_front()
		if rota.is_empty():
			if is_instance_valid(marco):
				marco.queue_free()
			retarget_cd = 0.0
		else:
			marco.global_position = rota[0]


func _exit_tree() -> void:
	if is_instance_valid(marco):
		marco.queue_free()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if health <= 0.0:
		return
	_seguir_rota()
	warn_cd -= delta
	dry_left -= delta
	tuned_left -= delta
	match kind:
		"mae_lodo":
			mud_cd -= delta
			if mud_cd <= 0.0:
				mud_cd = 6.0 if fase == 1 else 3.0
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
				toll_cd = 10.0 if fase == 1 else 6.0
				_toll()


func burn(seconds: float) -> void:
	if kind == "mae_lodo":
		if dry_left <= 0.0:
			Fx.burst(global_position + Vector3(0, 2.0, 0), Color(1.0, 0.6, 0.2), 10, 3.0, 0.15, 0.6)
		dry_left = maxf(dry_left, seconds)


func _montar_concha() -> void:
	if is_instance_valid(shell):
		shell.queue_free()
	shell = Node3D.new()
	visual.add_child(shell)
	# a concha é uma torre em ruínas coberta de geada: o Carapaçu é o colosso do frio
	var tower := Util.mesh(shell, Util.cyl(1.0, 1.7, 3.2, 8), Color(0.62, 0.68, 0.75), Vector3(0, 3.4, 0.6))
	tower.rotation.x = 0.5
	for i in 4:
		Util.mesh(shell, Util.box(Vector3(0.5, 0.6, 0.5)), Color(0.55, 0.6, 0.68), Vector3(-0.8 + 0.55 * i, 5.0, -0.1))
	# cristais de gelo espetados na concha
	for i in 7:
		var a := TAU * i / 7.0
		var c := Util.mesh(shell, Util.cyl(0.0, 0.22, 1.1, 5), Color(0.7, 0.9, 1.0), Vector3(cos(a) * 1.3, 3.0 + 0.5 * sin(a * 2.0), 0.6 + sin(a) * 1.1), 0.5)
		c.rotation = Vector3(sin(a) * 0.6, 0.0, -cos(a) * 0.6)
	shell.position = Vector3(0, 1.6, 0.4)  # em cima do caranguejo


## O golpe veio pelas costas do colosso?
func pelas_costas(from: Node3D) -> bool:
	if from == null or not is_instance_valid(from):
		return false
	var para_atacante: Vector3 = from.global_position - global_position
	para_atacante.y = 0.0
	if para_atacante.length() < 0.1:
		return false
	var yaw := visual.rotation.y
	var frente := Vector3(-sin(yaw), 0, -cos(yaw))
	return frente.dot(para_atacante.normalized()) < -0.35


func take_hit(amount: float, from: Node3D) -> void:
	if health <= 0.0:
		return
	if from != null and from.is_in_group("players") and pelas_costas(from):
		amount *= MULT_PONTO_FRACO
		Fx.float_text(global_position + Vector3(0, 2.0, 0), "Ponto fraco!", Color(1.0, 0.6, 0.2))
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
	if fase == 1 and health > 0.0 and health <= max_health * FASE2_VIDA:
		_enfurecer()
	if kind == "mae_lodo" and health > 0.0:
		var threshold := max_health * (0.75 - 0.25 * splits_done)
		if splits_done < 3 and health <= threshold:
			splits_done += 1
			if dry_left > 0.0:
				_warn("O fogo secou a Mãe-Lodo: ela não conseguiu se dividir.")
			else:
				_split()


## Fase 2: o colosso se enfurece e a defesa de cada um volta em parte.
func _enfurecer() -> void:
	fase = 2
	speed *= 1.25
	damage *= 1.2
	attack_interval *= 0.8
	Fx.play("estrondo")
	Fx.shake(0.6)
	Util.ring(main, global_position, Color(1.0, 0.3, 0.15), 10.0)
	visual.scale = Vector3.ONE * 1.1
	var texto := "%s se enfureceu!" % boss_name()
	match kind:
		"carapacu":
			# junta pedras de novo: meia concha para quebrar
			shell_hp = maxf(shell_hp, shell_max * 0.5)
			_montar_concha()
			texto += " Ele juntou uma nova concha de pedra."
		"mae_lodo":
			texto += " Ela espalha lama mais rápido."
		"tecelao":
			if not Rede.cliente():
				_spawn_anchors()
			texto += " Novos fios-âncora prendem o Tecelão. Corte-os de novo!"
		"arauto":
			texto += " O sino dele toca mais vezes."
		"silencio":
			shield = 2
			texto += " O Silêncio voltou: toque o sino reforjado mais 2 vezes."
	# aviso para todos, mesmo quando o golpe veio de um convidado
	var desvio: Callable = main.hud.desvio
	main.hud.desvio = Callable()
	main.hud.toast(texto)
	main.hud.desvio = desvio
	if Rede.host():
		Rede.aviso.rpc(texto, false, 0.0)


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
		# os fios ficam presos em volta do ninho de onde ele subiu
		var centro := Vector3(global_position.x, 0, global_position.z)
		var r := 12.0
		var anchor = AnchorScript.new()
		main.add_child(anchor)
		anchor.global_position = centro + Vector3(cos(a) * r, 0, sin(a) * r)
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
	if fase == 2:
		extra += "  ·  enfurecido"
	return "%s  %d / %d%s" % [boss_name(), int(health), int(max_health), extra]
