## Fotos de como o jogador leva a arma fora da guarda, sem o mapa: andando, correndo, na cambalhota, no salto, mirando (parado e
## andando de lado) e batendo andando. Uma folha por arma: um gesto por linha, vista de lado e, embaixo, a da câmera do jogo.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 res://tests/fotos_porte.tscn -- <pasta> [m|f] [gesto,...|todos] [arma ...]
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Combos = preload("res://scripts/combos.gd")
const Util = preload("res://scripts/util.gd")

## Por gesto: [velocidade (m/s) para a frente, para o lado, quadros antes da primeira foto, entre as fotos, fotos].
const GESTOS := {"andar": [2.4, 0.0, 20, 4, 8], "correr": [5.2, 0.0, 20, 3, 8], "rola": [9.0, 0.0, 1, 2, 8], "salto": [5.0, 0.0, 1, 3, 8],
	"mira": [0.0, 0.0, 12, 8, 2], "mira_lado": [0.0, 2.8, 16, 4, 8], "batendo": [2.8, 0.0, 1, 4, 10]}
const LADO := 360
const VISTAS := [Vector3(-3.4, 0.5, -1.2), Vector3(-1.6, 4.1, -2.6)]

var raiz: CharacterBody3D
var visual: Node3D
var corpo
var olhos: Array = []
var vel := Vector3.ZERO
var pulo := -1.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta := a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	var sexo: String = a[1] if a.size() > 1 else "m"
	var gestos: Array = Array(a[2].split(",")) if a.size() > 2 and a[2] != "todos" else GESTOS.keys()
	var ids: Array = Array(a.slice(3)) if a.size() > 3 else Game.WEAPONS.keys().filter(func(w): return w != "maos")
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.5, 0.55, 0.6)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.75, 0.78, 0.85)
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.9, 2.4, 0)
	add_child(sol)
	var chao := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = WorldBoundaryShape3D.new()
	chao.add_child(f)
	add_child(chao)
	var placa := PlaneMesh.new()
	placa.size = Vector2(300, 300)
	Util.mesh(self, placa, Color(0.4, 0.44, 0.35))
	for i in VISTAS.size():
		var v := SubViewport.new()
		v.size = Vector2i(LADO, LADO)
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(v)
		var c := Camera3D.new()
		c.fov = 34.0
		v.add_child(c)
		c.current = true
		olhos.append(c)
	get_viewport().disable_3d = true
	for id in ids:
		_boneco(sexo, String(id))
		var folha := Image.create(LADO * 10, LADO * 2 * gestos.size(), false, Image.FORMAT_RGB8)
		for i in gestos.size():
			await _fazer(String(gestos[i]), String(id), folha, i * LADO * 2)
		folha.save_jpg("%s/porte_%s_%s.jpg" % [pasta, id, sexo], 0.88)
		print("foto: porte_%s_%s" % [id, sexo])
		raiz.queue_free()
		await get_tree().process_frame
	print("PORTE OK")
	get_tree().quit()


func _boneco(sexo: String, arma: String) -> void:
	raiz = CharacterBody3D.new()
	add_child(raiz)
	visual = Node3D.new()
	raiz.add_child(visual)
	var m := VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
	var punho := Equipamento.punho(m)
	Equipamento.arma(punho, arma)
	corpo = Corpo.montar(m, raiz, punho)
	corpo.set_arma(arma)


## Passa `n` quadros andando para onde ele anda (a frente é -Z), com as câmeras atrás dele.
func _passar(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		raiz.position += vel * dt
		if pulo >= 0.0:
			pulo += dt
			raiz.position.y = maxf(0.0, 4.6 * pulo - 5.6 * pulo * pulo)
		for k in olhos.size():
			var foco := Vector3(raiz.position.x, 1.0, raiz.position.z)
			olhos[k].position = foco + VISTAS[k]
			olhos[k].look_at(foco)


func _fazer(gesto: String, arma: String, folha: Image, linha: int) -> void:
	var g: Array = GESTOS[gesto]
	vel = Vector3.ZERO
	pulo = -1.0
	raiz.position.y = 0.0
	corpo.mira = false
	corpo.passo_livre = false
	await _passar(16)
	vel = Vector3(g[1], 0, -float(g[0]))
	match gesto:
		"rola":
			corpo.rolando = 0.4
		"salto":
			corpo.movimento(Corpo.CLIPE_SALTO)
			pulo = 0.0
		"mira", "mira_lado":
			corpo.mira = true
			corpo.passo_livre = true
		"batendo":
			await _passar(12)
			corpo.passo_livre = true
			corpo.golpear(false, false, String(Combos.ARMAS[arma]["combo"][0]), 0.0)
	await _passar(int(g[2]))
	for i in int(g[4]):
		await RenderingServer.frame_post_draw
		for k in olhos.size():
			var img: Image = (olhos[k].get_parent() as SubViewport).get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			folha.blit_rect(img, Rect2i(0, 0, LADO, LADO), Vector2i(i * LADO, linha + k * LADO))
		await _passar(int(g[3]))
	vel = Vector3.ZERO
	corpo.mira = false
	corpo.passo_livre = false
	await _passar(26)
