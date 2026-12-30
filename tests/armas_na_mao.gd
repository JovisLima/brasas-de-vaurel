## Confere que nenhuma arma aparece de ponta-cabeça: todas elas nos corpos do jogador e na prévia dos menus, parado,
## andando, correndo, mirando, bebendo, carregando o golpe e montado. A câmera do jogo olha de cima, então a arma muito
## deitada para o lado dela aparece com a cabeça abaixo da mão, mesmo com a ponta para cima. Confere também se o fio do
## machado olha para a frente (menos carregando o golpe, com a arma erguida) e se a arma guardada nas costas (a do cinto)
## não entra na cabeça nem no tronco de quem a leva nem fica longe das costas, com e sem armadura.
##   godot --headless --path . --fixed-fps 30 res://tests/armas_na_mao.tscn
## Com tela e uma pasta, grava fotos (linhas: armas; colunas: o jogador virado para 8 lados):
##   godot --path . --rendering-driver opengl3 --resolution 300x300 --fixed-fps 30 res://tests/armas_na_mao.tscn -- <pasta>
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Costas = preload("res://scripts/costas.gd")
const Main = preload("res://scripts/main.gd")

const ALTURA := 1.85
## "menu" = corpo montado como na prévia dos menus (previa_3d.gd), só parado.
const CORPOS := ["m", "f", "ofc_fundidor", "menu"]
## Estado -> velocidade (m/s).
const ESTADOS := {"parado": 0.0, "andando": 2.2, "correndo": 5.0, "mirando": 0.0, "bebendo": 0.0, "carregando": 0.0,
	"montado": 0.0, "montado_andando": 9.0}
## Onde a arma das costas não pode entrar: [osso, meio a partir dele, meia largura, altura e fundura] (m), medidos nos corpos.
## No tronco, quem mede é o relevo das costas (_confere_vao; com o corpo em movimento, tests/medir_costas.tscn -- confere).
const DE_CARNE := {"cabeça": ["Head", Vector3(0, 0.125, 0.0), Vector3(0.115, 0.125, 0.145)]}
const FUNDO_MAX := 0.05
const VAO_MAX := 0.12  # entre a arma e as costas, em média ao longo do cabo (m); os maiores são os martelos, de cabeça grossa, na cintura fina da mulher
const FOTOGRAFA := ["machado_pedra", "lamina_sino", "badalo_arauto", "martelo_pedra", "lanca_sal", "lanca_mare"]
const CELA := 300

var bonecos := []
var vel := 0.0
var falhas := 0
var pasta := ""
var cam: Camera3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0] if a.size() > 0 and DisplayServer.get_name() != "headless" else ""
	_cenario()
	for i in CORPOS.size():
		var k := 0
		for id in Game.WEAPONS:
			if id == "maos":
				continue
			_boneco(CORPOS[i], id, Vector3(k * 5.0, 0, i * 5.0))
			k += 1
	_run.call_deferred()


func _boneco(corpo: String, id: String, onde: Vector3) -> void:
	var raiz := Node3D.new()
	raiz.position = onde
	add_child(raiz)
	var visual := Node3D.new()
	raiz.add_child(visual)
	var sexo := "f" if corpo == "f" else "m"
	var m := Tripo.personagem(visual, corpo, ALTURA) if corpo.begins_with("ofc_") else \
		VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2"}), ALTURA)
	var punho := Equipamento.punho(m)
	Equipamento.arma(punho, id)
	Corpo.golpes_novos = corpo != "menu"
	var c = Corpo.montar(m, raiz, punho)
	Corpo.golpes_novos = true
	c.set_arma(id)
	var b := {"corpo": corpo, "id": id, "raiz": raiz, "visual": visual, "modelo": m, "punho": punho, "c": c, "fio": _lado_do_fio(punho)}
	if corpo in ["m", "f"]:
		var guardada = Equipamento.nas_costas(c, id)
		if guardada != null:  # a harpa vai para as costas pela camada dela (camada_harpa.gd)
			b["guardada"] = guardada
			_confere_vao(c, id)
			b["pontos"] = _amostra(guardada)
			b["carne"] = DE_CARNE.values().map(func(q): return Equipamento.anexo(m, q[0]))
	bonecos.append(b)


## A arma das costas encosta nelas: na roupa e por cima de uma armadura.
func _confere_vao(c, id: String) -> void:
	var no := Costas.de(c)
	for veste in ["nenhuma", "couraca_ferro", "armadura_eco"]:
		c.modelo.set_meta("armadura", veste)
		no.reassentar()
		var costas: PackedFloat32Array = Costas.relevo(String(c.modelo.get_meta("personagem", "m")).left(1), veste)
		for g: Node3D in no.guardadas():
			var fundo := 0.0
			for p: Node3D in g.get_children():
				for v in p.transform * Costas._pontos(p, id):
					var k := Costas._casa(v)
					if k >= 0 and costas[k] != Costas.NADA:
						fundo = maxf(fundo, costas[k] + v.z)
			if fundo > 0.02:
				check(false, "%s, com %s: %s não entra no tronco (%.0f cm)" % [c.modelo.get_meta("personagem", "?"), veste, id, fundo * 100])
			var vao := float(g.get_meta("vao"))
			if vao > VAO_MAX:
				check(false, "%s, com %s: %s fica encostada nas costas (vão de %.1f cm)" % [c.modelo.get_meta("personagem", "?"), veste, id, vao * 100])
	c.modelo.set_meta("armadura", "")
	no.reassentar()


## Uns 400 pontos espalhados pela arma das costas (espaço do anexo dela).
func _amostra(guardada: Node3D) -> PackedVector3Array:
	var todos := PackedVector3Array()
	for mi: MeshInstance3D in guardada.find_children("*", "MeshInstance3D", true, false):
		todos.append_array(Tripo._ate_raiz(mi, guardada) * mi.mesh.get_faces())
	var r := PackedVector3Array()
	for i in range(0, todos.size(), maxi(1, todos.size() / 400)):
		r.append(todos[i])
	return r


## Quanto a arma das costas entra em cada parte do corpo agora (m).
func _entra(b: Dictionary) -> Array:
	var r := []
	for i in DE_CARNE.size():
		var q: Array = DE_CARNE.values()[i]
		var ate: Transform3D = (b["carne"][i] as Node3D).global_transform.affine_inverse() * (b["guardada"] as Node3D).global_transform
		var perto := 1.0
		for p in ate * (b["pontos"] as PackedVector3Array):
			perto = minf(perto, ((p - q[1]) / q[2]).length())
		r.append((1.0 - perto) * (q[2] as Vector3).z)
	return r


## Para que lado da mão o fio do machado olha (espaço do punho), pela malha: na beirada da cabeça da arma, o lado do
## fio é o mais alto.
func _lado_do_fio(punho: Node3D) -> Vector3:
	var pontos := PackedVector3Array()
	for mi: MeshInstance3D in punho.find_children("*", "MeshInstance3D", true, false):
		pontos.append_array((punho.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_faces())
	var topo := 0.0
	for p in pontos:
		topo = maxf(topo, p.y)
	var altura := {}
	for lado: float in [1.0, -1.0]:
		var fora := 0.0
		for p in pontos:
			if p.y > topo * 0.6:
				fora = maxf(fora, p.x * lado)
		var y := Vector2(INF, -INF)
		for p in pontos:
			if p.y > topo * 0.6 and p.x * lado > fora * 0.8:
				y = Vector2(minf(y.x, p.y), maxf(y.y, p.y))
		altura[lado] = y.y - y.x
	return Vector3(1.0 if altura[1.0] > altura[-1.0] else -1.0, 0, 0)


func check(cond: bool, o_que: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + o_que)
	if not cond:
		falhas += 1


func _run() -> void:
	await _passa(1.0)
	for estado: String in ESTADOS:
		for b in bonecos:
			b["pior"] = 9.0
			b["frente"] = 9.0
			b["dentro"] = [0.0, 0.0]
			b["c"].montado = estado.begins_with("montado")
			b["c"].mira = estado == "mirando"
			b["c"].carga = 1.0 if estado == "carregando" else 0.0
		vel = ESTADOS[estado]
		await _passa(0.8)
		if estado == "bebendo":
			for b in bonecos:
				b["c"].agir("beber")
		await _passa(1.2, true)
		if pasta != "":
			for corpo in CORPOS:
				await _foto(corpo, estado)
		vel = 0.0
		for corpo in CORPOS:
			if corpo == "menu" and estado != "parado":
				continue
			var pior := 9.0
			var qual := ""
			var frente := 9.0
			for b in bonecos:
				if b["corpo"] == corpo:
					# a manopla veste a mão e o arco fica na esquerda: não há cabo em pé na direita para conferir
					if b["pior"] < pior and not b["c"].pulso_reto():
						pior = b["pior"]
						qual = b["id"]
					if b["c"].tipo == "machado":
						frente = minf(frente, b["frente"])
			check(pior > 0.0, "%s, %s: a arma aparece em pé para qualquer lado (pior: %s, %+.2f)" % [corpo, estado, qual, pior])
			if estado != "carregando":
				check(frente > 0.5, "%s, %s: o fio do machado olha para a frente (%+.2f)" % [corpo, estado, frente])
			if corpo in ["m", "f"]:
				_confere_costas(corpo, estado)
	if pasta == "":  # roda também o pes_combo.gd: ninguém flutua nos combos
		for b in bonecos:
			(b["raiz"] as Node3D).queue_free()
		bonecos.clear()
		var pes = load("res://tests/pes_combo.tscn").instantiate()
		pes.sozinho = false
		add_child(pes)
		check(await pes.acabou == 0, "nos combos há sempre um pé no chão, menos nos pulos que o golpe pede")
	print("ARMAS NA MÃO OK" if falhas == 0 else "ARMAS NA MÃO: %d FALHAS" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func _confere_costas(corpo: String, estado: String) -> void:
	for i in DE_CARNE.size():
		var fundo := 0.0
		var qual := ""
		for b in bonecos:
			if b["corpo"] == corpo and b["dentro"][i] > fundo:
				fundo = b["dentro"][i]
				qual = b["id"]
		check(fundo < FUNDO_MAX, "%s, %s: a arma das costas não entra n%s (%s)" % [corpo, estado, ["a cabeça"][i],
				"pior: %s, %.0f cm" % [qual, fundo * 100.0] if qual != "" else "nenhuma encosta"])


## Deixa o tempo correr, andando para a frente; com `mede`, guarda o pior quadro de cada arma.
func _passa(segundos: float, mede: bool = false) -> void:
	RenderingServer.render_loop_enabled = false
	var olho := Main.CAMERA_OFFSET.normalized()
	var t := 0.0
	while t < segundos:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		for b in bonecos:
			b["raiz"].position.z -= vel * dt
			if not mede:
				continue
			var bs := (b["modelo"] as Node3D).global_basis.orthonormalized().inverse() * (b["punho"] as Node3D).global_basis.orthonormalized()
			# o pior lado para onde o jogador pode virar é o que deita a arma para a câmera
			b["pior"] = minf(b["pior"], bs.y.y * Vector2(olho.x, olho.z).length() - Vector2(bs.y.x, bs.y.z).length() * olho.y)
			b["frente"] = minf(b["frente"], (bs * (b["fio"] as Vector3)).z)
			if b.has("guardada") and Engine.get_process_frames() % 5 == 0:
				var agora := _entra(b)
				for i in agora.size():
					b["dentro"][i] = maxf(b["dentro"][i], agora[i])
	RenderingServer.render_loop_enabled = true


# ------------------------------------------------------------------ fotos

func _cenario() -> void:
	var chao := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = WorldBoundaryShape3D.new()
	chao.add_child(f)
	add_child(chao)
	if pasta == "":
		return
	DirAccess.make_dir_recursive_absolute(pasta)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.5, 0.4)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.78)
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sol)
	cam = Camera3D.new()
	cam.fov = 14
	add_child(cam)


func _foto(corpo: String, estado: String) -> void:
	Engine.time_scale = 0.0
	var img := Image.create(CELA * 8, CELA * FOTOGRAFA.size(), false, Image.FORMAT_RGB8)
	for g in 8:
		for b in bonecos:
			b["visual"].rotation.y = TAU * g / 8.0
		await get_tree().process_frame
		await get_tree().process_frame
		for b in bonecos:
			var linha := FOTOGRAFA.find(b["id"])
			if linha < 0 or b["corpo"] != corpo:
				continue
			var alvo: Vector3 = b["raiz"].global_position + Vector3(0, 1.1, 0)
			cam.position = alvo + Main.CAMERA_OFFSET.normalized() * 11.5
			cam.look_at(alvo)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			shot.resize(CELA, CELA)
			img.blit_rect(shot, Rect2i(0, 0, CELA, CELA), Vector2i(g * CELA, linha * CELA))
	img.save_jpg(pasta.path_join("%s_%s.jpg" % [corpo, estado]), 0.9)
	for b in bonecos:
		b["visual"].rotation.y = 0.0
	Engine.time_scale = 1.0
