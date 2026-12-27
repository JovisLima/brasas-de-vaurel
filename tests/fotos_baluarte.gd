## Fotos da classe Baluarte (espada e escudo): poses do braço do escudo, as duas espadas, o escudo nas costas com arma
## de duas mãos e os efeitos das habilidades, num palco pequeno (não monta o mapa, leva segundos):
## xvfb-run godot --path . --resolution 1600x900 res://tests/fotos_baluarte.tscn -- <pasta> [m|f] [poses|guarda|efeitos]
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Escudo = preload("res://scripts/escudo.gd")
const VfxBaluarte = preload("res://scripts/vfx_baluarte.gd")

const COR := Color(0.42, 0.6, 0.72)

var pasta := "/tmp"
var sexo := "m"
var cam: Camera3D
var bonecos := []  # [raiz, visual, corpo]
var vel := Vector3.ZERO


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		pasta = a[0]
	if a.size() > 1:
		sexo = a[1]
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.47, 0.52)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.78)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	sol.shadow_enabled = true
	sol.light_energy = 0.8
	add_child(sol)
	cam = Camera3D.new()
	cam.fov = 28
	add_child(cam)
	var chao := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(120, 1, 120)
	f.shape = bs
	chao.add_child(f)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bs.size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.4, 0.3)
	mi.material_override = mat
	chao.add_child(mi)
	chao.position.y = -0.5
	add_child(chao)
	_run.call_deferred()


## `lista`: [arma, guarda] de cada boneco, da esquerda para a direita.
func montar(lista: Array, folga: float = 1.9) -> void:
	for b in bonecos:
		b[0].queue_free()
	bonecos.clear()
	for i in lista.size():
		var raiz := CharacterBody3D.new()
		raiz.position = Vector3((i - (lista.size() - 1) * 0.5) * folga, 0, 0)
		add_child(raiz)
		var visual := Node3D.new()
		visual.rotation.y = PI  # o corpo olha para -Z do visual: de frente para +Z
		raiz.add_child(visual)
		var m := VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
		var punho := Equipamento.punho(m)
		Equipamento.arma(punho, lista[i][0])
		var c = Corpo.montar(m, raiz, punho)
		c.set_arma(lista[i][0])
		c.guarda = lista[i][1]
		Escudo.vestir(m, c, "baluarte", lista[i][0])
		bonecos.append([raiz, visual, c])


func quadros(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		var dt := 1.0 / 60.0
		for b in bonecos:
			(b[0] as Node3D).position += vel * dt


func foto(nome: String, de: Vector3, dist: float, alto: float = 0.95) -> void:
	var meio := Vector3.ZERO
	for b in bonecos:
		meio += (b[0] as Node3D).position / bonecos.size()
	meio.y += alto
	cam.position = meio + de.normalized() * dist
	cam.look_at(meio)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto ", nome)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	await get_tree().process_frame
	if OS.get_cmdline_user_args().has("efeitos"):
		await _efeitos()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("guarda"):
		montar([["espada_vigia", ""], ["espada_vigia", "investida"], ["espada_vigia", "muralha"], ["espada_sal", "muralha"]], 1.6)
		await quadros(50)
		await foto("g_frente", Vector3(0.25, 0.3, 1), 9.0)
		await foto("g_lado", Vector3(1.0, 0.3, 0.6), 9.0)
		await foto("g_cima", Vector3(0.2, 1.0, 0.8), 9.0)
		get_tree().quit()
		return
	montar([["espada_vigia", ""], ["espada_sal", ""], ["lamina_sino", ""], ["machado_pedra", ""], ["martelo_pedra", ""], ["lanca_sal", ""]])
	await quadros(60)
	await foto("1_parado_frente", Vector3(0.25, 0.25, 1), 13.0)
	await foto("2_parado_camera_do_jogo", Vector3(0, 1.0, 0.8), 13.0)
	await foto("3_parado_costas", Vector3(-0.5, 0.35, -1), 13.0)
	vel = Vector3(0, 0, 5.0)
	await quadros(45)
	await foto("4_correndo_frente", Vector3(0.5, 0.35, 1), 13.0)
	await quadros(7)
	await foto("5_correndo_lado", Vector3(1, 0.3, 0.35), 15.0)
	vel = Vector3.ZERO
	montar([["espada_vigia", "investida"], ["espada_vigia", "muralha"], ["espada_sal", "muralha"], ["espada_vigia", ""], ["espada_vigia", ""], ["espada_vigia", ""]])
	await quadros(50)
	for i in 3:
		bonecos[3 + i][2].golpear()
		if i > 0:
			bonecos[3 + i][2].golpear()
		if i > 1:
			bonecos[3 + i][2].golpear()
	await quadros(13)
	await foto("6_guarda_e_golpes_frente", Vector3(0.25, 0.3, 1), 13.0)
	await foto("7_guarda_e_golpes_cima", Vector3(0.3, 1.0, 0.8), 13.0)
	get_tree().quit()


## As habilidades, vistas do ângulo do jogo (só o visual, sem inimigos).
func _efeitos() -> void:
	montar([["espada_vigia", "investida"]])
	var q: Node3D = bonecos[0][0]
	var de := Vector3(0.35, 1.0, 0.85)
	await quadros(40)
	VfxBaluarte.investida(self, q.position, Vector3(0, 0, 1), 5.5, COR, 5.5 / 15.0)
	vel = Vector3(0, 0, 15.0)
	await quadros(12)
	await foto("e1_investida", de, 13.0)
	await quadros(8)
	vel = Vector3.ZERO
	VfxBaluarte.escudada(self, q.position + Vector3(0, 0, 1.2), COR)
	await quadros(4)
	await foto("e2_escudada", de, 13.0)
	await quadros(60)
	bonecos[0][2].guarda = "muralha"
	VfxBaluarte.muralha(self, q, 6.0, COR, 5.0)
	await quadros(14)
	await foto("e3_muralha_inicio", de, 17.0)
	await quadros(60)
	VfxBaluarte.aparo(self, q.position, Vector3(0, 0, 1))
	await quadros(3)
	await foto("e4_muralha_e_aparo", de, 17.0)
	await quadros(240)
	bonecos[0][2].guarda = ""
	VfxBaluarte.pancada(self, q.position, 4.0, COR)
	await quadros(7)
	await foto("e5_pancada", de, 17.0)
	await quadros(20)
	await foto("e6_pancada_fim", de, 17.0)
