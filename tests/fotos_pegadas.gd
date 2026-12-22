## Fotos das pegadas e marcas no chão (scripts/rastros.gd) em cada bioma, dos colossos e do sumiço. Precisa de tela ou xvfb:
## xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 --resolution 960x540 res://tests/fotos_pegadas.tscn -- <pasta> [bioma[,bioma...]|colosso|baixa|video|nN]
## (nN = usa o N-ésimo lugar bom do bioma, quando o primeiro tem um enfeite na frente)
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

const BossScript = preload("res://scripts/boss.gd")
const Util = preload("res://scripts/util.gd")

var main
var cam: Camera3D
var pasta := "user://"
var modos: PackedStringArray = ["gelo", "charco", "cinzas", "salinas", "colosso"]
var segue := false
var atras := Vector3(1.2, 4.2, 4.0)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(11)
	Save.season_path = "user://pegadas_temporada.json"
	Save.account_path = "user://pegadas_conta.json"
	Save.account["tutorial"] = true
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	if args.size() > 1:
		modos = args[1].split(",")
	Game.settings["qualidade"] = "baixa" if "baixa" in modos else "media"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	cam = Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, false).timeout


## O 3D só é desenhado na hora da foto (sem placa de vídeo cada quadro leva segundos).
func foto(nome: String) -> void:
	get_viewport().disable_3d = false
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: %s (marcas %d, grandes %d, tipo %d)" % [nome, main.rastros.total, main.rastros.total_grandes, main.rastros.ultimo_tipo])
	get_viewport().disable_3d = true


func _process(_d: float) -> void:
	if segue and main.player != null:
		var p: Vector3 = main.player.global_position
		cam.global_position = p + atras
		cam.look_at(p + Vector3(0, 0.6, 0))


## Um ponto do bioma onde dá para correr uns 12 m em linha reta (+x) sem água, estrada nem ladeira forte;
## prefere o lugar mais aberto (sem coluna nem pedra na frente da câmera).
func _lugar(bioma: String) -> Vector3:
	var quer: int = {"gelo": 0, "salinas": 1, "charco": 2, "cinzas": 3}.get(bioma, -1)
	var faltam := 0
	for m in modos:
		if m.begins_with("n") and m.substr(1).is_valid_int():
			faltam = int(m.substr(1))
	var vistos: Array[Vector3] = []
	for folga in [Vector3(24, 8, 16), Vector3(20, 7, 12), Vector3(16, 6, 9), Vector3(14, 3, 5)]:
		for pl in main.plateaus.slice(1):
			if String(pl["bioma"]) != bioma:
				continue
			for r in range(4, 120, 5):
				for a in 20:
					var c: Vector3 = pl["centro"] + Vector3(cos(TAU * a / 20.0), 0, sin(TAU * a / 20.0)) * r
					var bom := true
					for k in 7:
						var q := c + Vector3(k * 2.0, 0, 0)
						q.y = main.altura(q)
						if main.rastros.tipo_em(q) != quer or main.relevo.inclinacao(q) > 0.05:
							bom = false
							break
					if not bom:
						continue
					var esp := PhysicsShapeQueryParameters3D.new()
					var caixa := BoxShape3D.new()
					caixa.size = folga
					esp.shape = caixa
					esp.transform.origin = Vector3(c.x + 6.0, main.altura(c) + folga.y * 0.5 + 1.6, c.z + folga.z * 0.2)
					if main.get_world_3d().direct_space_state.intersect_shape(esp, 1).is_empty():
						if vistos.any(func(v): return v.distance_to(c) < 15.0):
							continue
						vistos.append(c)
						if vistos.size() > faltam:
							return c
	return Vector3.INF


func _limpar() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()


func _correr(onde: Vector3, s: float) -> void:
	main.player.global_position = Vector3(onde.x, main.altura(onde) + 0.1, onde.z)
	main.player.velocity = Vector3.ZERO
	await espera(0.3)
	Input.action_press("move_right")
	Input.action_press("dash")  # segura para correr
	await espera(s)


func _run() -> void:
	var p = main.player
	get_viewport().disable_3d = true
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	await espera(0.3)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	main.phase_left = main.DAY_LENGTH * 0.55
	for i in 3:
		await get_tree().physics_frame
	_limpar()
	cam.make_current()
	for m in modos:
		if m in ["colosso", "baixa", "video"] or m.substr(1).is_valid_int():
			continue
		var c := _lugar(m)
		print("%s em %s" % [m, c])
		if c == Vector3.INF:
			continue
		# CLIMA=nevasca (ou outro tempo): o chão já mudado pelo tempo do dia
		if OS.get_environment("CLIMA") != "":
			main.tempo.definir(OS.get_environment("CLIMA"))
			main.clima.pular()
		segue = true
		await _correr(c, 1.5)
		_limpar()
		await foto(m + "_correndo")
		if "video" in modos:
			# quadro a quadro, para montar um vídeo de 30 qps
			get_viewport().disable_3d = false
			for i in 75:
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(pasta.path_join("v_%s_%03d.jpg" % [m, i]), 0.92)
			get_viewport().disable_3d = true
		Input.action_release("move_right")
		Input.action_release("dash")
		await espera(0.5)
		segue = false
		var alvo: Vector3 = p.global_position - Vector3(2.0, 0, 0)
		cam.global_position = alvo + Vector3(0.3, 1.5, 1.7)
		cam.look_at(alvo)
		await espera(0.1)
		await foto(m + "_perto")
	if "colosso" in modos:
		var c := _lugar("gelo")
		if c == Vector3.INF:
			get_tree().quit(1)
			return
		p.global_position = Vector3(c.x, main.altura(c) + 0.1, c.z + 5.0)
		var tipos := ["eco", "carapacu"]
		for t in tipos.size():
			var e = BossScript.new()
			e.main = main
			e.kind = tipos[t]
			main.add_child(e)
			e.set_physics_process(false)
			e.visual.rotation.y = Util.yaw_for(Vector3(1, 0, 0))
			e.Modelos.tocar_monstro(e.modelo, "andar")
			var alto := [INF, -INF]
			for i in 220:
				var q := c + Vector3(1.0 + i * 1.7 / 30.0, 0, -2.0 - t * 5.0)
				q.y = main.altura(q)
				e.global_position = q
				cam.global_position = q + Vector3(-1.0, 7.0, 9.0)
				cam.look_at(q + Vector3(-3.0, 0, 0))
				await get_tree().physics_frame
				var pes = main.rastros._pes.get(e.get_instance_id())
				if pes != null and pes.sk != null:
					var h: float = (pes.sk.global_transform * pes.sk.get_bone_global_pose(pes.ossos[0][0])).origin.y - q.y
					alto = [minf(alto[0], h), maxf(alto[1], h)]
			print("pé do %s: de %.2f a %.2f m" % [tipos[t], alto[0], alto[1]])
			await foto("colosso_" + tipos[t])
			e.queue_free()
	get_tree().quit()
