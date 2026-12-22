## Vídeo da luta com um colosso num campo de teste (o mapa inteiro é pesado demais para gravar sem placa de
## vídeo): ele segue para o alvo e bate pelo caminho em quem está perto; no fim, quem se afasta leva o arremesso.
## O chão quadriculado mostra se o pé patina e se ele avança.
## xvfb-run -a godot --path . --write-movie luta.avi --fixed-fps 30 --resolution 960x540 \
##   res://tests/video_colosso_luta.tscn -- [segundos] <tipos...>
extends "res://tests/video_criaturas.gd"

const BossScript = preload("res://scripts/boss.gd")
const NOMES := {"soco": "soco", "varrida": "varrida", "pisao": "pisão curto", "area": "golpe em área (raro)"}


class Palco extends Node3D:
	var state := "playing"
	var relevo = null
	var hud := Aviso.new()
	var masmorra := Fora.new()
	var bell: Node3D
	var player: Node3D
	var colossus = null
	var impactos
	var inimigos_rede := {}
	var is_night := false
	var evento := ""
	var preparo := false

	func altura(_p) -> float:
		return 0.0

	func _make_enemy(_k, _p) -> void:
		pass

	func _spawn_enemy(_x) -> void:
		pass


class Fora extends RefCounted:
	func dentro(_p) -> bool:
		return false


class Aviso extends RefCounted:
	var desvio := Callable()

	func toast(_t) -> void:
		pass

	func show_message(_t, _s) -> void:
		pass


class Boneco extends Node3D:
	var dead := false
	var health := 1e9
	var hit_radius := 0.4
	var velocity := Vector3.ZERO
	var slow_left := 0.0
	var confused_left := 0.0
	var remoto := false
	var ap: AnimationPlayer

	func take_damage(_d, _q = null) -> void:
		pass


var palco: Palco
var c
var quem: Boneco
var t := 0.0
var fim := 26.0
var foco := Vector3.INF
var _afasta := 1.0


func _process(delta: float) -> void:
	if c == null or not is_instance_valid(c):
		return
	t += delta
	# perto, trocando de lado; nos últimos segundos, longe
	var longe := t > fim - 7.0
	var quer: Vector3 = c.global_position + (Vector3(3.5, 0, -11.0) if longe else Vector3(2.4 * sin(t * 0.45 + 0.6), 0, -3.6))
	var falta: Vector3 = quer - quem.global_position
	falta.y = 0.0
	var passo := falta.limit_length(4.5 * delta)
	quem.global_position += passo
	quem.velocity = passo / maxf(delta, 0.001)
	var corre := quem.velocity.length() > 2.6
	var olha := quem.global_position.direction_to(quer) if corre else quem.global_position.direction_to(c.global_position)
	quem.rotation.y = lerp_angle(quem.rotation.y, atan2(olha.x, olha.z), minf(1.0, delta * 8.0))
	var an := "Running" if corre else "Walking"
	if quem.ap != null and quem.ap.has_animation(an) and quem.ap.current_animation != an:
		quem.ap.play(an, 0.25)
	var alvo_cam: Vector3 = c.global_position + Vector3(0, 2.3, -5.5 if longe else -1.4)
	foco = alvo_cam if foco == Vector3.INF else foco.lerp(alvo_cam, 1.0 - exp(-2.5 * delta))
	_afasta = lerpf(_afasta, 1.35 if longe else 1.0, 1.0 - exp(-1.5 * delta))
	cam.position = foco + Vector3(-11.5, 4.2, -6.0) * _afasta
	cam.look_at(foco)
	if c.golpe != "":
		_passo(c.kind, NOMES[c.golpe])
	elif c.eco_carga_left > 0.0:
		_passo(c.kind, "rugido (raro)")
	elif c.attack_cd < 0.6 or longe:
		_passo(c.kind, "arremesso em quem está longe" if longe and impactos_no_ar() else "avançando")


func impactos_no_ar() -> bool:
	return palco.impactos._marcas_vivas() > 0


func _rodar() -> void:
	for l in find_children("*", "DirectionalLight3D", false, false):
		l.light_energy = 0.55
	var args := Array(OS.get_cmdline_user_args())
	if args.size() > 0 and String(args[0]).is_valid_float():
		fim = float(args.pop_front())
	seed(5)
	Game.settings["tremor"] = false
	palco = Palco.new()
	add_child(palco)
	var impactos = load("res://scripts/impactos.gd").new()
	impactos.main = palco
	palco.impactos = impactos
	palco.add_child(impactos)
	impactos.set_process(false)
	# piso firme para o corpo do colosso
	var piso := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	piso.add_child(forma)
	add_child(piso)
	var sino := Boneco.new()
	palco.add_child(sino)
	sino.global_position = Vector3(0, 0, -300)
	palco.bell = sino
	for tipo in args:
		quem = Boneco.new()
		var corpo: Node3D = load("res://assets/modelos/tripo/jog_base_masculino.glb").instantiate()
		quem.add_child(corpo)
		quem.ap = corpo.find_children("*", "AnimationPlayer", true, false)[0]
		for an in ["Walking", "Running"]:
			if quem.ap.has_animation(an):
				quem.ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
		quem.add_to_group("players")
		palco.add_child(quem)
		palco.player = quem
		quem.global_position = Vector3(1.5, 0, -3.6)
		c = BossScript.new()
		c.main = palco
		c.kind = tipo
		palco.add_child(c)
		palco.colossus = c
		foco = Vector3.INF
		t = 0.0
		_passo(tipo, "avançando")
		while t < fim:
			await get_tree().process_frame
		c.queue_free()
		quem.queue_free()
		await get_tree().process_frame
	get_tree().quit()
