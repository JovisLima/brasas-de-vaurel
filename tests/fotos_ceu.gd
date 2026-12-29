extends Node3D
## Fotos do céu de cada clima (scripts/ceu.gd), de dia e de noite, numa planície vazia: abre em segundos, sem montar o mapa.
##   godot --path . --rendering-method forward_plus --resolution 1280x720 res://tests/fotos_ceu.tscn -- <pasta>
## CLIMA=nevasca,limpo,... escolhe os climas; LADO=0,90,astro para onde a câmera olha (graus, ou o sol/a lua);
## HORA=0..1 a hora do dia. Na trovoada sai também uma foto com o relâmpago.

const Ceu = preload("res://scripts/ceu.gd")
const Tempo = preload("res://scripts/tempo.gd")
const Main = preload("res://scripts/main.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")

var env := Environment.new()
var cam := Camera3D.new()
var pasta := "user://fotos_ceu"


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		pasta = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	var ceu := Ceu.new(ShaderMaterial.new())
	_cenario(ceu.mat)
	var tempo = Tempo.new()  # fora da árvore: só as cores de cada tempo
	var quais := OS.get_environment("CLIMA")
	var lados := OS.get_environment("LADO")
	var hora := float(OS.get_environment("HORA")) if OS.has_environment("HORA") else 0.4
	for c in (quais if quais != "" else "limpo," + ",".join(Ceu.CLIMAS.keys().slice(1))).split(","):
		tempo.definir("" if c == "limpo" else c)
		for noite in [0.0, 1.0]:
			var tom: Color = _cor_da_hora(hora)
			var hor: Color = tempo.ceu(Main.NIGHT_SKY if noite > 0.0 else tom)
			env.background_color = hor
			env.fog_light_color = hor
			env.fog_density = 0.0025 * tempo.neblina()
			env.adjustment_saturation = Main.SATURACAO_NOITE if noite > 0.0 else Main.SATURACAO_DIA
			env.tonemap_exposure = Main.EXPOSICAO_NOITE if noite > 0.0 else 0.95
			var sol := _para(Iluminacao.giro_do_sol(hora))
			var lua := _para(Iluminacao.LUA_ROTACAO)
			ceu.pular(tempo.codigo())
			ceu.andar(20.0, tempo.codigo(), {"horizonte": hor, "hora": tom, "noite": noite, "aberto": true, "sol": sol, "lua": lua})
			var nome := "%s_%s" % [c, "noite" if noite > 0.0 else "dia"]
			for lado in (lados if lados != "" else "0,astro").split(","):
				if lado == "astro":
					var alvo := lua if noite > 0.0 else sol
					cam.look_at(cam.position + Vector3(alvo.x, alvo.y * 0.75, alvo.z))
				else:
					cam.rotation_degrees = Vector3(20.0, float(lado), 0.0)
				await _foto("%s_%s" % [nome, lado])
			if tempo.trovoada:
				cam.rotation_degrees = Vector3(20.0, 0.0, 0.0)
				ceu.mirar_raio(Vector2(0.15, -1.0), 4.0)
				ceu.relampago(1.0)
				await _foto(nome + "_raio")
				ceu.relampago(0.0)
	tempo.free()
	OS.delay_msec(1500)
	get_tree().quit()


func _para(giro: Vector3) -> Vector3:
	return Basis.from_euler(giro * (PI / 180.0)).z


## As mesmas quatro horas do main.luz_da_hora.
func _cor_da_hora(t: float) -> Color:
	var marcos := [0.0, 0.25, 0.65, 1.0]
	var i := 0
	while i < 2 and t > marcos[i + 1]:
		i += 1
	return Main.HORA_CEU[i].lerp(Main.HORA_CEU[i + 1], (t - marcos[i]) / (marcos[i + 1] - marcos[i]))


## O ambiente do jogo (main._build_environment), só com o que muda a cor do céu.
func _cenario(material: ShaderMaterial) -> void:
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = material
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.74, 0.82)
	env.ambient_light_energy = 0.5
	env.fog_enabled = true
	env.fog_sky_affect = 0.35
	env.fog_height = -20.0
	env.fog_height_density = 0.15
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam.fov = 60.0
	cam.position = Vector3(0, 6, 0)
	add_child(cam)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(4000, 4000)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.36, 0.24)
	chao.material_override = m
	add_child(chao)


func _foto(nome: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto ", nome)
