## Um colosso no mapa de verdade, com a luz e o som do jogo: a chegada, de perto, os golpes, os momentos da luta, as versões de
## elemento e a morte. Precisa de tela ou xvfb. Sem --write-movie só fotografa o começo, o meio e o fim de cada tomada.
##   xvfb-run -a godot --path . --rendering-driver vulkan --rendering-method forward_plus --fixed-fps 30 \
##     --resolution 1920x1080 [--write-movie saida.avi] res://tests/filme_colosso.tscn -- <pasta> <cena>[,<cena>...] \
##     [colosso=carapacu] [lugar=x,z,graus] [hora=0.85] [limpo=0]
## `cena`: chegada, perto, passos (voo, para quem voa), golpes (ou o nome de um golpe do kit), concha (ou outro momento), ancoras, fase, elementos (ou
## elemento=fogo), morte; "noite" e "dia" valem para as que vêm depois. limpo=0 deixa as árvores, as pedras e os muros do lugar.
## A linha FILME diz em que quadros do vídeo cada tomada está.
## O mapa inteiro usa uns 13 GB de memória e cada direção de câmera pede mais: poucas cenas por vez e uma corrida de cada vez.
## Não grava na conta do jogador.
extends Node

const BossScript = preload("res://scripts/boss.gd")
const Golpes = preload("res://scripts/golpes_colossos.gd")
const Util = preload("res://scripts/util.gd")
const ELEMENTOS := ["terra", "agua", "fogo", "gelo", "raio", "sombra"]
## Quanto dura a tomada da morte de cada um (s); os outros, 7,6.
const QUEDA := {"tecelao": 9.4, "eco": 14.2, "arauto": 10.6, "sentinela": 12.4}
## Quantas vezes mais longe e mais alto a câmera fica para quem é maior que o Carapaçu.
const PORTE := {"eco": 1.32, "mae_lodo": 1.35, "arauto": 1.3, "silencio": 1.4, "sentinela": 1.05}
## Onde cada um é filmado, se o comando não disser ("lugar="): [x, z, para onde ele olha em graus, hora do dia], em trilha aberta
## do bioma dele. Sem a hora, ou com "hora=" no comando, vale a do comando.
const LUGARES := {
	"carapacu": [-143.0, -411.0, -22.0],  # Geleira, com o navio preso no gelo ao fundo
	"tecelao": [-379.2, 171.4, -100.0],  # Campo de Cinzas, de cara para o sol; em -395,168.6,80 o vulcão fica ao fundo, contra a luz
	"eco": [132.7, 448.7, -75.0, 0.35],  # Cânion Ecoante, entre os paredões; de manhã, porque no fim da tarde tudo ali fica da cor dele
	"mae_lodo": [426.7, -162.9, -90.0, 0.35],  # Charco dos Sinos Afogados, no tablado à beira do lago
	"arauto": [205.0, -199.0, 250.0, 0.35],  # Ruína do Sino Velho, na trilha entre as colunas; em 193.5,-158.2,-4 há neve ao fundo
	"silencio": [-395.0, 168.6, 80.0, 0.2],  # Campo de Cinzas de manhã, com o vulcão ao fundo; à tarde ele fica contra a luz
	"sentinela": [205.0, -199.0, 250.0, 0.35],  # Ruína do Sino Velho, na mesma trilha do Arauto
}
## Passeios de perto de cada um: [nome, de costas?, câmera do começo, câmera do fim, segundos]. Ver _anda().
const PERTO := {
	"carapacu": [
		["perto_pinca", false, [12.5, 7.0, 2.4, 4.2, 2.2, 3.2, 40.0], [11.0, 0.5, 3.6, 3.0, 0.2, 4.2, 40.0], 3.4],
		["perto_castelo", false, [10.5, -1.0, 6.0, -1.0, -0.4, 6.8, 40.0], [8.5, 6.0, 11.0, -1.0, -0.4, 9.8, 34.0], 3.4],
		["perto_costas", true, [13.5, 0.5, 2.8, 0.8, 0.0, 4.2, 44.0], [12.0, 6.5, 4.6, 0.8, 0.0, 5.2, 42.0], 3.2],
	],
	"tecelao": [
		["perto_cara", false, [14.0, 5.5, 2.2, 3.6, 0.6, 4.6, 38.0], [12.0, -1.5, 4.0, 3.4, 0.0, 5.2, 34.0], 3.4],
		["perto_coroa", false, [11.0, -7.0, 8.0, -1.0, 0.0, 8.6, 38.0], [9.4, 0.8, 10.8, -1.1, 0.0, 8.8, 38.0], 3.4],
		["perto_costas", true, [15.0, -2.0, 3.0, 2.0, 0.0, 5.6, 44.0], [13.0, 6.0, 5.0, 2.0, 0.0, 6.2, 42.0], 3.2],
	],
	"eco": [
		["perto_cara", false, [14.0, 5.5, 3.6, 1.5, 0.0, 8.6, 40.0], [11.0, -1.5, 7.2, 1.0, 0.0, 9.0, 36.0], 3.4],
		["perto_arco", false, [12.0, -7.0, 8.5, -1.0, 0.0, 11.0, 40.0], [9.5, 4.5, 15.0, -1.0, 0.0, 11.6, 38.0], 3.4],
		["perto_costas", true, [16.0, -3.0, 4.0, 2.0, 0.0, 7.0, 46.0], [13.5, 5.0, 8.5, 1.5, 0.0, 8.4, 42.0], 3.4],
	],
	"mae_lodo": [
		["perto_cara", false, [17.0, 6.5, 2.4, 4.6, 0.6, 5.2, 42.0], [14.5, -2.5, 4.8, 4.8, 0.0, 5.8, 38.0], 3.4],
		["perto_bolsas", false, [7.0, 13.0, 8.5, -0.8, 0.0, 7.4, 42.0], [-3.0, 11.0, 13.0, -1.2, 0.0, 7.4, 40.0], 3.4],
		["perto_costas", true, [17.0, -4.5, 3.6, 2.5, 0.0, 5.6, 46.0], [15.0, 5.0, 8.5, 1.5, 0.0, 6.4, 42.0], 3.4],
	],
	"arauto": [
		["perto_cara", false, [11.0, 5.0, 4.6, 0.6, 0.0, 9.0, 42.0], [9.4, -2.2, 9.4, 0.4, 0.0, 9.9, 40.0], 3.4],
		["perto_sino", false, [10.0, -6.0, 6.4, 0.4, 0.0, 6.6, 42.0], [11.0, 3.6, 3.2, 0.6, 1.0, 5.0, 44.0], 3.4],
		["perto_costas", true, [15.5, -4.5, 4.0, 1.5, 0.0, 7.2, 46.0], [13.0, 5.0, 9.0, 1.0, 0.0, 8.8, 44.0], 3.4],
	],
	"silencio": [
		["perto_cara", false, [12.5, 5.0, 6.5, 2.2, 0.0, 10.6, 42.0], [10.5, -2.4, 10.0, 2.2, 0.0, 11.0, 40.0], 3.4],
		["perto_sino", false, [10.0, -6.5, 6.6, 1.0, 0.0, 8.0, 44.0], [11.5, 4.0, 3.4, 1.0, 0.0, 7.2, 48.0], 3.4],
		["perto_costas", true, [17.0, -5.0, 4.6, 0.0, 0.0, 7.4, 48.0], [13.0, 4.5, 11.0, 0.0, 0.0, 8.6, 44.0], 3.4],
	],
	"sentinela": [
		["perto_cara", false, [12.5, 5.0, 3.2, 0.6, 0.0, 7.4, 42.0], [9.6, -2.4, 7.4, 0.4, 0.0, 8.2, 40.0], 3.4],
		["perto_portas", false, [10.0, -5.6, 5.4, 0.4, 0.0, 6.2, 42.0], [9.0, 3.2, 4.4, 0.4, 0.0, 6.0, 40.0], 3.4],
		["perto_costas", true, [14.0, -4.5, 3.6, 0.8, 0.0, 6.0, 44.0], [11.5, 4.5, 7.8, 0.8, 0.0, 6.8, 42.0], 3.4],
	],
}
## A que distância fica o jogador em cada golpe (m, fora o passo do chefe). Os outros: 4.
const LONGE := {"geada": 9.5, "blocos": 5.2, "chicote": 7.0, "costura": 5.0, "teia": 9.0, "fusos": 9.0, "fissura": 7.0, "palmas": 8.0, "pedregulho": 11.0, "rugido": 9.0,
	"barrigada": 6.5, "cuspe": 10.0, "geiser": 8.0, "onda": 11.0, "dobre": 9.0, "pregao": 11.0, "sinos": 9.0, "maos": 9.0, "onda_muda": 9.0, "lagrimas": 9.0, "sopro": 11.0, "badalada": 9.0, "muralha": 6.0}
## Quanto a câmera olha para a frente dele (m), nos golpes que caem longe: cabem ele e o lugar da queda. Os outros: 0.
const ADIANTE := {"pedregulho": 5.0, "cuspe": 4.0, "geiser": 3.0, "onda": 4.5, "pregao": 5.0, "sinos": 3.5, "maos": 3.5, "lagrimas": 3.5, "sopro": 5.0, "muralha": 3.0}
## Quanto a tomada segue depois da pancada (s). Os outros: 1,7.
const SOBRA := {"pedregulho": 2.6, "rugido": 2.4, "soco": 2.1, "barrigada": 2.8, "cuspe": 2.8, "geiser": 3.2, "onda": 2.4, "dividir": 2.2,
	"dobre": 3.6, "pregao": 2.0, "sinos": 2.8, "manto": 2.0, "maos": 2.8, "onda_muda": 2.6, "lagrimas": 3.2, "sopro": 2.8, "badalada": 3.0, "muralha": 3.0, "blocos": 3.0}

var main
var p
var b
var kind := "carapacu"
var pasta := "/tmp/filme_colosso"
var cenas: PackedStringArray = ["chegada"]
var hora := -1.0  # 0 é o amanhecer e 1 o anoitecer; sem nada, 0,85: fim de tarde, o sol baixo pega o corpo de lado
var noite := false
var limpo := true
var com_ancoras := false
var filme := OS.has_feature("movie")
var lugar := Vector3.INF
var frente := Vector3.BACK  # para onde ele olha e anda; a câmera fica deste lado
var _camera: Callable  # segundos da tomada -> [de onde, para onde olha, abertura]
var _t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000  # depois da câmera do jogo
	if main != null:
		return  # quem criou já trouxe o mapa aberto
	seed(7)
	get_viewport().disable_3d = true
	Save.season_path = "user://filme_temporada.json"
	Save.account_path = "user://filme_conta.json"
	Save.account["tutorial"] = true
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": "barba_01"}
	Game.settings["qualidade"] = "alta"  # sem isto o jogo vê que a placa é software e escolhe a Baixa
	var args := Array(OS.get_cmdline_user_args())
	pasta = args.pop_front()
	cenas = String(args.pop_front()).split(",")
	DirAccess.make_dir_recursive_absolute(pasta)
	for a in args:
		var v := String(a).get_slice("=", 1)
		if a.begins_with("colosso="):
			kind = v
		elif a.begins_with("hora="):
			hora = float(v)
		elif a == "limpo=0":
			limpo = false
		elif a.begins_with("lugar="):
			var n := v.split_floats(",")
			lugar = Vector3(n[0], 0, n[1])
			frente = Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(n[2]))
	var l: Array = LUGARES.get(kind, LUGARES["carapacu"])
	if lugar == Vector3.INF:
		lugar = Vector3(l[0], 0, l[1])
		frente = Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(l[2]))
	if hora < 0.0:
		hora = l[3] if l.size() > 3 else 0.85
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_rodar.call_deferred()


func _process(delta: float) -> void:
	if _camera.is_valid():
		_t += delta
		_enquadrar()


func _enquadrar() -> void:
	var v: Array = _camera.call(_t)
	main.camera.global_position = v[0]
	main.camera.look_at(v[1])
	main.camera.fov = v[2]


func espera(s: float) -> void:
	while s > 0.001:
		await get_tree().process_frame
		s -= get_process_delta_time()


## Ponto a `f` m à frente do lugar, `d` m para a direita de quem olha com ele e `u` m acima do chão dali.
func onde(f: float, d: float, u: float = 0.0) -> Vector3:
	var q := lugar + frente * f + frente.cross(Vector3.UP) * d
	return Vector3(q.x, main.altura(q) + u, q.z)


## Câmera que vai de `a` a `z` em `dur` s, sem tranco. Cada ponta: [f, d, u da câmera, f, d, u de onde ela olha, abertura].
## `porte` afasta tudo (PORTE).
func _anda(a: Array, z: Array, dur: float, porte := 1.0) -> Callable:
	return func(s: float) -> Array:
		var k := smoothstep(0.0, dur, s)
		var v := range(7).map(func(i): return lerpf(a[i], z[i], k))
		return [onde(v[0] * porte, v[1] * porte, v[2] * porte), onde(v[3] * porte, v[4] * porte, v[5] * porte), v[6]]


## Uma tomada: filma (ou fotografa em três instantes) `dur` s com a câmera de `camera`; `acao` começa junto.
func tomada(nome: String, dur: float, camera: Callable, acao := Callable()) -> void:
	_camera = camera
	_t = 0.0
	_enquadrar()
	get_viewport().disable_3d = not filme
	await get_tree().process_frame
	_t = 0.0
	var de := Engine.get_process_frames()
	if acao.is_valid():
		acao.call()
	if filme:
		await espera(dur)
	else:
		for k: float in [0.12, 0.5, 0.88]:
			await espera(maxf(0.0, dur * k - _t))
			get_viewport().disable_3d = false
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(pasta.path_join("%s_%02d.jpg" % [nome, int(k * 100)]), 0.92)
			get_viewport().disable_3d = true
	print("FILME %s %d %d" % [nome, de, Engine.get_process_frames()])
	get_viewport().disable_3d = true


## Põe um colosso novo em `f` m: andando em frente, ou parado (`de_costas` vira o rabo para a câmera).
func _por(f: float, anda: bool, variante := "", de_costas := false) -> void:
	if is_instance_valid(b):
		b.queue_free()
		await get_tree().process_frame
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p.global_position = onde(30.0, 0.0, 0.1)  # embaixo dele, o corpo dele iria junto quando o jogador trocasse de lugar
	for a in get_tree().get_nodes_in_group("anchors"):
		a.queue_free()
	b = Chefe.new()
	b.cena = self
	b.main = main
	b.kind = kind
	b.variante = variante
	if anda:
		b.rota = [onde(f + 60.0, 0.0), onde(f + 120.0, 0.0)]
	main.add_child(b)
	main.colossus = b
	b.global_position = onde(f, 0.0, 0.1)
	b.visual.rotation.y = Util.yaw_for(-frente if de_costas else frente)
	b.attack_cd = 1e9  # só golpeia quando a cena manda
	b._facho.set_shader_parameter("forca", 0.0)
	if not anda:
		b.set_physics_process(false)
		BossScript.Modelos.tocar_monstro(b.modelo, "parado")
	await espera(0.6)


func _por_jogador(f: float, d: float) -> void:
	p.global_position = onde(f, d, 0.1)
	p.velocity = Vector3.ZERO
	p.visual.rotation.y = Util.yaw_for(lugar - p.global_position)


## Tira do palco as árvores e pedras soltas (no jogo ele vem pela estrada limpa); a mata em volta fica. O que está longe demais
## para aparecer também sai: cada material a mais na tela custa memória.
func _limpar() -> void:
	var no_palco := func(q: Vector3) -> bool:
		var v := q - lugar
		var f := v.dot(frente)
		var d := v.dot(frente.cross(Vector3.UP))
		return Vector2(f, d).length() < 13.0 or (f > -24.0 and f < 27.0 and absf(d) < 8.5)
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		var cx: AABB = n.global_transform * n.get_aabb()
		if Util.flat_dist(cx.get_center(), lugar) > 160.0 and cx.size.length() < 40.0:
			n.visible = false
		if not cx.grow(1.0).intersects(AABB(lugar - Vector3(28, 12, 28), Vector3(56, 40, 56))) or b.is_ancestor_of(n) or p.is_ancestor_of(n):
			continue
		if n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.transform_format == MultiMesh.TRANSFORM_3D:
			var alto: float = n.multimesh.mesh.get_aabb().size.y
			for i in n.multimesh.instance_count:
				var t: Transform3D = n.multimesh.get_instance_transform(i)
				if alto * t.basis.get_scale().y > 0.5 and no_palco.call(n.global_transform * t.origin):
					n.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), t.origin))
		elif n is MeshInstance3D and cx.size.y > 0.5 and maxf(cx.size.x, cx.size.z) < 10.0 and no_palco.call(cx.get_center()):
			n.visible = false


func _rodar() -> void:
	p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.2)
	main.menu.close()
	main.begin_season()
	await espera(0.4)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.teste_dev.sino_imortal = true
	Game.settings["tremor"] = false
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), true)
	await preparar()
	for c in cenas:
		await cena(c)
	print("FILME FIM")
	get_tree().quit()


func preparar() -> void:
	main.hud.visible = false
	main.camera_cena = true
	main.camera_foto = true
	var vp := get_viewport()
	vp.msaa_3d = Viewport.MSAA_DISABLED  # como a Alta na placa dele; o mapa inteiro com MSAA não cabe na memória
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	vp.mesh_lod_threshold = 2.0  # a Alta usa 0: aqui quem conta triângulo é o processador
	RenderingServer.directional_shadow_atlas_set_size(4096, true)  # a de 8192 da Alta pede mais 200 MB
	lugar.y = main.altura(lugar)
	p.global_position = lugar + Vector3(0, 0.5, 0)
	main.nevoa_tampa.visible = false
	main.fauna_viva.ceu = {}
	main.fauna_viva._t_ceu = 1e9  # o bando que cruza o céu passaria por dentro dele
	for mi: MeshInstance3D in main.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is CylinderMesh and mi.mesh.height > 39.0 and mi.mesh.height < 61.0:
			mi.get_parent_node_3d().visible = false  # as chapadas lisas do horizonte (main.gd): de longe parecem caixas
	for mi in p.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = null  # a silhueta de quando algo tampa o jogador
	await _por(0.0, false)
	if limpo:
		_limpar()
	await _luz()


func _luz() -> void:
	main.is_night = noite
	main.phase_left = main.duracao_dia() * (1.0 - hora)
	await espera(5.0)  # assenta aos poucos
	main.phase_left = main.duracao_dia() * (1.0 - hora)


func cena(c: String) -> void:
	main.phase_left = main.duracao_dia() * (1.0 - hora)
	match c:
		"noite", "dia":
			noite = c == "noite"
			await _luz()
		"chegada":
			await _chegada()
		"perto":
			await _perto()
		"passos":
			await _passos()
		"voo":
			await _voo()
		"golpes":
			for g: String in Golpes.kit(kind):
				if not bool(Golpes.kit(kind)[g].get("corrente", false)):
					await _golpe(g)
		"ancoras":
			await _ancoras()
		"elementos":
			for e in ELEMENTOS:
				await _elemento(e)
		_:
			if c.begins_with("elemento="):
				await _elemento(c.get_slice("=", 1))
			elif Golpes.kit(kind).has(c):
				await _golpe(c)
			else:
				await _momento(c, {"fase": 5.0, "morte": QUEDA.get(kind, 7.6)}.get(c, 3.6))


## Ele vem andando para a câmera, que espera baixa, atrás de quem o encara.
func _chegada() -> void:
	var k := _porte()
	await _por(-17.0 * k, true)
	_por_jogador(11.0 * k, 1.6)
	await espera(1.5)
	await tomada("chegada", 8.0, _anda([15.5, 3.0, 1.5, -14.0, -0.6, 2.6, 38.0], [15.0, 3.4, 1.7, -3.0, -0.4, 3.6, 52.0], 8.0, k))


func _porte() -> float:
	return PORTE.get(kind, 1.0)


## Quem voa, de lado e um pouco de frente, com a câmera indo junto: três batidas de asa.
func _voo() -> void:
	await _por(-12.0, true)
	_por_jogador(-60.0, 0.0)
	await espera(1.4)
	var lado := frente.cross(Vector3.UP)
	await tomada("voo", 6.0, func(s: float) -> Array:
		var c: Vector3 = b.global_position
		var k := smoothstep(0.0, 6.0, s)
		return [c + frente * lerpf(17.0, 10.0, k) + lado * lerpf(15.0, 20.0, k) + Vector3.UP * lerpf(2.4, 6.0, k), c + Vector3.UP * lerpf(8.6, 7.8, k), 58.0])


## Os pés dele de perto, com a câmera andando ao lado, rente ao chão.
func _passos() -> void:
	await _por(-7.0, true)
	_por_jogador(20.0, -9.0)
	await espera(1.2)
	var anda: float = b.speed * 4.0
	await tomada("passos", 4.0, _anda([2.0, 8.5, 1.1, -4.6, 0.0, 1.9, 44.0], [2.0 + anda, 8.5, 1.1, -4.6 + anda, 0.0, 1.9, 44.0], 4.0))


func _perto() -> void:
	var de_costas = null
	for v: Array in PERTO.get(kind, PERTO["carapacu"]):
		if de_costas != v[1]:
			de_costas = v[1]
			await _por(0.0, false, "", de_costas)
			_por_jogador(-4.0, 16.0)
		await tomada(v[0], v[4], _anda(v[2], v[3], v[4]))


## Os fios-âncora do Tecelão, e as três partindo no meio da tomada.
func _ancoras() -> void:
	com_ancoras = true
	await _por(0.0, true)
	com_ancoras = false
	b.speed = 0.0
	_por_jogador(6.0, -4.0)
	await espera(1.4)
	await tomada("ancoras", 5.0, _anda([21.0, 13.0, 5.0, 0.0, 0.0, 5.0, 52.0], [19.0, 16.0, 7.5, 0.0, 0.0, 5.0, 52.0], 5.0),
		func() -> void:
			await espera(1.3)
			for a in b.anchors.duplicate():
				if is_instance_valid(a):
					a.take_hit(1e6, p)
				await espera(0.7))


func _golpe(g: String) -> void:
	await _por(-3.0, true)
	var ate: float = b.luta._metros(b.luta.kit[g])
	_por_jogador(LONGE.get(g, 4.0) + ate, 1.2)
	await espera(0.5)
	var lado := -1.0 if noite else 1.0  # do lado de onde vem a luz: o sol da tarde ou a lua
	var longe := 1.18 if g in ["torre", "blocos", "geada"] or kind == "tecelao" else _porte()
	var dur: float = 0.4 + float(b.luta.kit[g]["bate"]) / 30.0 + float(SOBRA.get(g, 1.7))
	var alto := 4.2 * _porte()
	var mira := ate + float(ADIANTE.get(g, 0.0))
	await tomada(g, dur, _anda([mira + 14.0 * longe, 10.5 * longe * lado, 5.4 * longe, mira - 1.0, 0.0, alto, 49.0],
			[mira + 13.0 * longe, 8.5 * longe * lado, 4.6 * longe, mira - 0.5, 0.0, alto, 49.0], dur),
		func() -> void:
			await espera(0.4)
			b.luta.comecar(g, p, ate > 0.0)
			b.attack_cd = 1e9)


func _momento(c: String, dur: float) -> void:
	await _por(-2.0, true)
	var k := _porte()
	_por_jogador(11.0 * k, 5.0 * k)
	await espera(0.5)
	await tomada(c, dur, _anda([18.0, 9.0, 4.6, -1.0, 0.0, 5.4, 48.0], [16.5, 12.0, 6.6, -1.0, 0.0, 4.4, 48.0], dur, k),
		func() -> void:
			await espera(0.3)
			if c == "fase":
				b._enfurecer()
			elif c == "morte":
				b.health = 0.0
				b._remove()
			else:
				if c == "concha":
					b.shell_hp = 0.0
					b._visual_estado()
				b._evento(c))


func _elemento(e: String) -> void:
	await _por(0.0, false, e)
	_por_jogador(7.5, -5.0)
	await espera(1.2)
	await tomada("elemento_" + e, 2.2, _anda([18.0, 9.0, 4.2, 0.0, 0.0, 5.2, 42.0], [20.0, 3.0, 4.2, 0.0, 0.0, 5.2, 42.0], 2.2, _porte()))


## Só cria âncoras na cena delas: os fios passariam na frente de todas as outras.
class Chefe extends "res://scripts/boss.gd":
	var cena

	func _spawn_anchors(tipo: String = "") -> void:
		if cena.com_ancoras:
			super._spawn_anchors(tipo)
