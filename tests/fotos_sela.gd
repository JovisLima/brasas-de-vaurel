## Personagem sentado em cada montaria, sem o mapa: parado, andando e correndo, de lado, de frente e de trás.
## Mede em cada quadro quanto o quadril e as coxas entram no bicho ("FUNDO", em cm; negativo é folga).
## CAPA=<id> veste uma capa (o pano também passa pela sela); só se mexe com a placa que calcula
## (na nuvem: VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json e --rendering-driver vulkan).
## [ARMA=<id>] [CAPA=<id>] xvfb-run godot --path . --rendering-driver opengl3 --resolution 800x700 --fixed-fps 30 res://tests/fotos_sela.tscn -- <pasta> [m|f] [corcel,draco] [armadura]
extends Node3D

const Bicho = preload("res://scripts/bicho.gd")
const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Util = preload("res://scripts/util.gd")
## Lado da célula (m) do mapa de alturas do lombo.
const CELULA := 0.08
const VISTAS := {"lado": Vector3(4.2, 1.0, 0.0), "frente": Vector3(1.6, 0.9, -4.0), "tras": Vector3(-1.8, 1.8, 3.6)}


## Faz o papel do player.gd para o bicho.gd levar: o mesmo código do jogo põe o cavaleiro na sela.
class Cavaleiro extends Node3D:
	var visual := Node3D.new()
	var corpo
	var alto_sela := 0.0
	var levado := false
	var montado := true  # a capa procura isto em quem a veste (capa_viva.gd)
	var bicho: Node3D
	var sela := 1.0

	func altura_montado() -> float:
		return sela - Corpo.QUADRIL_MONTADO


var pasta := "user://"
var cam := Camera3D.new()


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
	var sexo: String = a[1] if a.size() > 1 else "m"
	var quais: PackedStringArray = a[2].split(",") if a.size() > 2 else PackedStringArray(["brasalisco", "corcel", "tartaruga", "draco"])
	DirAccess.make_dir_recursive_absolute(pasta)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.56, 0.62)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.78)
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var placa := PlaneMesh.new()
	placa.size = Vector2(200, 200)
	Util.mesh(self, placa, Color(0.42, 0.46, 0.36))
	cam.fov = 40
	add_child(cam)
	_run.call_deferred(sexo, quais, a[3] if a.size() > 3 else "")


func _run(sexo: String, quais: PackedStringArray, armadura: String) -> void:
	var arma := OS.get_environment("ARMA") if OS.has_environment("ARMA") else "machado_madeira"
	for esp in quais:
		var info: Dictionary = Bicho.ESPECIES[esp]
		var b = Bicho.new()
		b.especie = esp
		add_child(b)
		var p := Cavaleiro.new()
		p.sela = info["sela"]
		add_child(p)
		p.add_child(p.visual)
		var m := VJ.montar(p.visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
		p.bicho = b
		if OS.has_environment("CAPA"):
			Equipamento.capa(m, OS.get_environment("CAPA"))
		if armadura != "":
			Equipamento.armadura(m, armadura)
		var punho := Equipamento.punho(m)
		Equipamento.arma(punho, arma)
		p.corpo = Corpo.montar(m, p, punho)
		p.corpo.set_arma(arma)
		p.corpo.montado = true
		p.corpo.pernas_sela = info.get("pernas", Corpo.PERNAS_SELA)
		p.corpo.rolo_sela = info.get("rolo", Vector4.ZERO)
		p.alto_sela = p.altura_montado()
		b._estava_montado = true
		for modo in [["parado", 0.0], ["andando", 1.2], ["correndo", 5.0 * float(info["vel"])]]:
			await _andar(b, p, modo[1], 24, false)
			var fundo: Array = await _andar(b, p, modo[1], 24, true)
			print("FUNDO %s %s: quadril %.0f a %.0f cm, coxas ate %.0f cm" % [esp, modo[0], fundo[0] * 100.0, fundo[1] * 100.0, fundo[2] * 100.0])
			await _fotos(p, "%s_%s" % [esp, modo[0]])
		await _andar(b, p, 0.0, 20, false)
		if b.modelo.especial("empinar"):
			await _andar(b, p, 0.0, 18, false)
			await _fotos(p, esp + "_empinando")
		b.queue_free()
		p.queue_free()
		await get_tree().process_frame
	print("SELA OK")
	get_tree().quit()


func _fotos(p: Cavaleiro, nome: String) -> void:
	for vista in VISTAS:
		var foco := p.global_position + Vector3(0, 1.25, 0)
		cam.global_position = foco + VISTAS[vista]
		cam.look_at(foco)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(pasta.path_join("%s_%s.jpg" % [nome, vista]), 0.92)


## Anda `n` quadros; devolve [menor e maior fundura do quadril, maior das coxas].
func _andar(b, p: Cavaleiro, vel: float, n: int, medir: bool) -> Array:
	var r := [INF, -INF, -INF]
	for i in n:
		var dt := get_process_delta_time()
		p.position.z -= vel * dt
		b._levar(p, dt)
		var foco := p.global_position + Vector3(0, 1.25, 0)
		cam.global_position = foco + VISTAS["lado"]
		cam.look_at(foco)
		await get_tree().process_frame
		if medir and i % 3 == 0:
			var f := _fundura(b, p)
			r = [minf(r[0], f[0]), maxf(r[1], f[0]), maxf(r[2], f[1])]
	return r


## Vértices de `mi` na pose de agora, no mundo.
func _pontos(mi: MeshInstance3D) -> PackedVector3Array:
	var r := PackedVector3Array()
	var malha := mi.bake_mesh_from_current_skeleton_pose()
	for s in malha.get_surface_count():
		r.append_array(mi.global_transform * (malha.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return r


## Quanto o ponto mais fundo do quadril e das coxas está abaixo do lombo.
func _fundura(b, p: Cavaleiro) -> Array:
	var topo := {}
	for v in _pontos(b.modelo.malha):
		var c := Vector2i(roundi((v.x - p.position.x) / CELULA), roundi((v.z - p.position.z) / CELULA))
		topo[c] = maxf(topo.get(c, -INF), v.y)
	var sk: Skeleton3D = p.corpo._sk
	var quadril := -INF
	var coxas := -INF
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.is_visible_in_tree():
			continue
		var pts := _pontos(mi)
		var k := 0
		for s in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(s)
			var ossos: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var pesos: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var total: int = arr[Mesh.ARRAY_VERTEX].size()
			var por := ossos.size() / total
			for i in total:
				var melhor := 0
				for j in por:
					if pesos[i * por + j] > pesos[i * por + melhor]:
						melhor = j
				var bind := ossos[i * por + melhor]
				var osso: String = mi.skin.get_bind_name(bind)
				if osso == "":
					osso = sk.get_bone_name(mi.skin.get_bind_bone(bind))
				var v := pts[k + i]
				var c := Vector2i(roundi((v.x - p.position.x) / CELULA), roundi((v.z - p.position.z) / CELULA))
				if not topo.has(c):
					continue
				if osso.ends_with("Hips"):
					quadril = maxf(quadril, topo[c] - v.y)
				elif osso.ends_with("UpLeg"):
					coxas = maxf(coxas, topo[c] - v.y)
			k += total
	return [quadril, coxas]
