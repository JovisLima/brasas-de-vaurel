## Vídeos curtos de divulgação (9:16, 60 quadros por segundo): grava, no jogo rodando, as tomadas dos três vídeos
## (1 o colosso chega, 2 o portão, 3 a chuva de brasa). A montagem, o texto e o som ficam em tools/divulgacao/montar.py.
##   export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json   # só na nuvem, sem placa de vídeo
##   xvfb-run -a -s "-screen 0 1200x2000x24" godot --path . --rendering-method forward_plus --rendering-driver vulkan \
##     --fixed-fps 60 --resolution 1080x1920 res://tests/videos_divulgacao.tscn -- <pasta> [previa=6] [escala=1.5] [1_pe 2_cai ...]
## Sem nomes, grava todas. `previa=6` guarda um quadro a cada seis, para ver depressa se a tomada está boa.
## Cada tomada vira <pasta>/<nome>/00000.jpg em diante e <nome>/tomada.json, com os sons que o jogo tocou e em que quadro.
## Tudo o que aparece é o jogo; só a câmera e a hora de cada um agir são guiadas por aqui. Não grava nada na conta do
## jogador.
extends Node

const Util = preload("res://scripts/util.gd")

const FPS := 60.0
## Volume que marca uma voz já anotada: quando o jogo toca outro som nela, o volume muda.
const ANOTADO := -79.0

var main
var p
var cam: Camera3D
var pasta := "/tmp/divulgacao"
var previa := 1
var escala := 1.5
var portoes: Array = []
## Portão do lado do pôr do sol: D aponta para fora da vila, L para a direita de quem olha para fora.
var g
var D := Vector3.ZERO
var L := Vector3.ZERO
var c  # colosso em cena

var _t := 0.0
var _eventos: Array = []
var _pancadas: Array = []  # [instante, força]: tremores da câmera
var _gravando := false


func _ready() -> void:
	if main != null:
		return  # aberto por outra cena, que já tem o jogo montado
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000  # depois da câmera do jogo
	get_viewport().disable_3d = true
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": "barba_01"}
	Game.settings["qualidade"] = "alta"  # antes de montar: sem placa de vídeo o jogo escolheria a Baixa
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_rodar.call_deferred(Array(OS.get_cmdline_user_args()))


func _rodar(args: Array) -> void:
	if not args.is_empty() and not String(args[0]).contains("="):
		pasta = args.pop_front()
	var nomes: Array = []
	for a in args:
		match String(a).get_slice("=", 0):
			"previa":
				previa = int(String(a).get_slice("=", 1))
			"escala":
				escala = float(String(a).get_slice("=", 1))
			_:
				nomes.append(a)
	await abrir()
	ligar(main)
	for n in nomes if not nomes.is_empty() else tomadas():
		await call("t" + n)
	get_tree().quit()


## Todas as tomadas, na ordem dos vídeos: as funções t<nome>.
func tomadas() -> Array:
	return get_script().get_script_method_list().map(func(m): return m["name"]).filter(func(n): return RegEx.create_from_string("^t\\d_").search(n) != null).map(func(n): return n.substr(1))


## Do menu até a manhã do primeiro dia, sem cenas, sem interface e sem música.
func abrir() -> void:
	await espera(0.4)
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	await espera(0.2)
	main.menu.close()
	main.begin_season()
	await espera(0.4)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false


func ligar(m: Node) -> void:
	main = m
	p = main.player
	cam = main.camera
	main.camera_cena = true
	main.camera_foto = true
	main.teste_dev.imortal = true
	main.teste_dev.sino_imortal = true
	Game.settings["tremor"] = false  # o tremor daqui é o da câmera de cinema
	Game.settings["numeros"] = false
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), true)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED  # como na placa do jogador (RX 580)
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	main.nevoa_tampa.visible = false  # de perto do chão ela é uma linha branca no horizonte
	portoes = main.get_tree().get_nodes_in_group("portoes")
	usar_portao(1)
	for q in portoes:
		if q._barra != null:
			q._barra.process_mode = Node.PROCESS_MODE_DISABLED
			q._barra.visible = false
	for it in main.destaques.itens:
		it["quer"] = func(): return 0.0  # os fachos dourados que guiam quem joga


func usar_portao(i: int) -> void:
	g = portoes[i]
	D = g.dir
	L = D.cross(Vector3.UP).normalized()


# ---------------------------------------------------------------- ferramentas

func espera(s: float) -> void:
	var t := 0.0
	while t < s - 0.0001:
		await get_tree().process_frame
		t += get_process_delta_time()


func chao(v: Vector3, sobe := 0.0) -> Vector3:
	return Vector3(v.x, main.altura(v) + sobe, v.z)


## Ponto na frente do portão da vez: `fora` metros do sino para fora, `ao_lado` para a direita, `sobe` acima do chão.
func no_caminho(fora: float, ao_lado := 0.0, sobe := 0.0) -> Vector3:
	return chao(D * fora + L * ao_lado, sobe)


func hora(h: float, noite := false) -> void:
	main.is_night = noite
	main.phase_left = (main.duracao_dia() if not noite else 90.0) * (1.0 - h)


## Muda a hora e espera a luz, que acompanha devagar, assentar.
func luz(h: float, noite := false) -> void:
	hora(h, noite)
	await espera(6.0)
	hora(h, noite)
	limpar()


func limpar() -> void:
	for e in main.get_tree().get_nodes_in_group("enemies"):
		if e != main.colossus:
			e.queue_free()


func sem_colosso() -> void:
	c = null
	if is_instance_valid(main.colossus):
		if is_instance_valid(main.colossus.marco):
			main.colossus.marco.queue_free()
		main.colossus.queue_free()
	main.colossus = null
	await espera(0.1)


## Um colosso no caminho do portão da vez, a `dist` metros do sino, andando para ele e sem bater por conta própria.
func colosso(tipo: String, dist: float, variante := "") -> void:
	await sem_colosso()
	main._spawn_boss(tipo, 0, variante)
	c = main.colossus
	c.rota = [D * (main.MURO_RAIO - 4.0)]
	c.marco.global_position = chao(c.rota[0])
	c.marco.visible = false
	for n in c.get_children():
		if n is MeshInstance3D and n.mesh is CylinderMesh and n.mesh.height > 60.0:
			n.visible = false  # o facho que mostra onde ele está, para quem joga de cima
	por_colosso(dist)
	c.attack_cd = 9999.0


func por_colosso(dist: float, ao_lado := 0.0) -> void:
	c.global_position = no_caminho(dist, ao_lado, 0.1)
	c.visual.rotation.y = Util.yaw_for(-D)
	c.velocity = Vector3.ZERO


## Anda (sem filmar) até a passada chegar na fase pedida: 0 e 0,5 são os pés batendo no chão.
func ate_a_passada(fase: float, limite := 6.0) -> void:
	var t := 0.0
	var antes: float = c.modelo.fase_da_passada()
	while t < limite:
		await get_tree().process_frame
		t += get_process_delta_time()
		var agora: float = c.modelo.fase_da_passada()
		if fposmod(fase - antes, 1.0) <= fposmod(agora - antes, 1.0) and agora != antes and t > 0.1:
			return
		antes = agora


func golpe(nome: String, alvo: Node3D, do_lado := 1.0) -> void:
	c.target = alvo
	c.attack_cd = 9999.0
	c.luta.comecar(nome, alvo, false, do_lado)


# ---------------------------------------------------------------- câmera

func olha(de: Vector3, para: Vector3, fov := 55.0, giro := 0.0) -> void:
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = fov
	cam.near = 0.05
	cam.far = 2500.0
	cam.global_position = de
	cam.look_at(para)
	# mão de quem filma, bem de leve, e o tremor das pancadas
	var mao := Vector3(sin(_t * 1.1 + 0.4) + 0.5 * sin(_t * 2.3), sin(_t * 0.9 + 2.0) + 0.5 * sin(_t * 1.9 + 1.0), 0.0) * 0.0022
	var tr := Vector3.ZERO
	for q in _pancadas:
		var dt: float = _t - float(q[0])
		if dt < 0.0 or dt > 1.6:
			continue
		var f: float = float(q[1]) * exp(-5.0 * dt)
		tr += Vector3(sin(dt * 71.0 + q[0]) + 0.6 * sin(dt * 43.0), sin(dt * 59.0 + 1.7 + q[0]) + 0.6 * sin(dt * 37.0 + 0.6), 0.8 * sin(dt * 49.0)) * f * 0.02
	cam.rotate_object_local(Vector3.RIGHT, mao.x + tr.x)
	cam.rotate_object_local(Vector3.UP, mao.y + tr.y)
	cam.rotate_object_local(Vector3.BACK, deg_to_rad(giro) + tr.z)


## Treme a câmera agora.
func pancada(forca := 1.0) -> void:
	_pancadas.append([_t, forca])


## Curva suave de 0 a 1 entre `de` e `ate` segundos.
func entre(t: float, de: float, ate: float) -> float:
	return smoothstep(de, ate, t)


# ---------------------------------------------------------------- gravação

## Grava `dur` s: a cada quadro chama `quadro.call(t)`, que põe a câmera e faz o que a cena pedir. Os sons do jogo e o que
## `marca` anotar vão para tomada.json. `aquece`: quadros desenhados antes, para fogo, fumaça e sombra já estarem no lugar.
func grava(nome: String, dur: float, quadro: Callable, aquece := 0) -> void:
	var dir := pasta.path_join(nome)
	DirAccess.make_dir_recursive_absolute(dir)
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	var ms := Time.get_ticks_msec()
	var vp := get_viewport()
	_eventos = []
	_pancadas = []
	_t = 0.0
	_ouvir(false)
	quadro.call(0.0)
	vp.disable_3d = false
	vp.scaling_3d_scale = 0.3
	for i in aquece:
		await RenderingServer.frame_post_draw
	vp.scaling_3d_scale = escala
	var n := int(round(dur * FPS))
	var k := 0
	_gravando = true
	for i in n:
		await get_tree().process_frame
		_t = i / FPS
		_ouvir(true)
		quadro.call(_t)
		if i % previa == 0:
			vp.disable_3d = false
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg(dir.path_join("%05d.jpg" % k), 0.96)
			k += 1
			vp.disable_3d = previa > 1
	_gravando = false
	vp.disable_3d = true
	vp.scaling_3d_scale = 1.0
	Engine.time_scale = 1.0
	var arq := FileAccess.open(dir.path_join("tomada.json"), FileAccess.WRITE)
	arq.store_string(JSON.stringify({"nome": nome, "dur": dur, "fps": FPS / previa, "eventos": _eventos}, "\t"))
	arq.close()
	print("tomada %s: %d quadros em %d s" % [nome, k, (Time.get_ticks_msec() - ms) / 1000])


## Anota no roteiro de som um instante desta tomada.
func marca(nome: String, forca := 1.0) -> void:
	_eventos.append({"t": _t, "marca": nome, "forca": forca})


## Anota os sons que o jogo começou a tocar desde o último quadro.
func _ouvir(anota: bool) -> void:
	for v in Fx.players + Fx.players_3d + Fx.players_colosso:
		if not is_instance_valid(v) or v.stream == null or v.volume_db == ANOTADO:
			continue
		if anota:
			var e := {"t": _t, "som": String(v.stream.resource_path).get_file(), "db": snappedf(v.volume_db, 0.1), "tom": snappedf(v.pitch_scale, 0.001)}
			if v is AudioStreamPlayer3D:
				e["dist"] = snappedf(v.global_position.distance_to(cam.global_position), 0.1)
				e["lado"] = snappedf(cam.to_local(v.global_position).normalized().x, 0.01)
			_eventos.append(e)
		v.volume_db = ANOTADO


# ---------------------------------------------------------------- gente em cena

## Quem joga junto nas tomadas em grupo: aparência (visual_jogador.gd), arma e armadura.
const GRUPO := [
	["f;cabelo_08;ruivo;pele1", "lanca_mare", "couraca_ferro"],
	["m;cabelo_01;preto;pele5;barba_02", "malho_lodo", "armadura_eco"],
	["f;cabelo_10;nevoa;pele3", "badalo_arauto", "manto_sal"],
]


## O jogador de armadura de brasa e espada acesa: a silhueta que se reconhece em todos os vídeos.
func heroi() -> void:
	if p.weapon_id != "lamina_sino":
		p.weapon_id = "lamina_sino"
		p.armor_id = "couraca_brasa"
		p.apply_loadout(true)
	_sem_silhueta(p)


## Tira a mancha de cor que mostra, a quem joga de cima, o personagem atrás de árvore e telhado.
func _sem_silhueta(q: Node) -> void:
	for mi in q.find_children("*", "MeshInstance3D", true, false):
		if mi.has_method("silhueta"):
			mi.silhueta(Color(0, 0, 0, 0))
		elif mi.material_overlay is ShaderMaterial and mi.material_overlay.shader == Util.SILHUETA:
			mi.material_overlay = mi.material_overlay.next_pass


## Os outros três jogadores, como o anfitrião os vê numa partida em grupo.
func grupo() -> Array:
	heroi()
	for i in GRUPO.size():
		var id := 101 + i
		if not main.remotos.has(id):
			Rede.aparencias[id] = {"personagem": GRUPO[i][0]}
			main.criar_remoto(id)
			var q = main.remotos[id]
			q.weapon_id = GRUPO[i][1]
			q.armor_id = GRUPO[i][2]
			q.apply_loadout(true)
			for r in q.find_children("*", "Label3D", true, false):
				r.visible = false
		_sem_silhueta(main.remotos[id])
	return [p] + range(101, 101 + GRUPO.size()).map(func(id): return main.remotos[id])


## Põe um jogador no lugar, virado para `para`.
func poe(q: Node3D, onde: Vector3, para: Vector3) -> void:
	var f := para - onde
	f.y = 0.0
	f = f.normalized()
	q.global_position = onde
	q.velocity = Vector3.ZERO
	q.facing = f
	q.visual.rotation.y = Util.yaw_for(f)
	if q != p:
		q.alvo_pos = onde
		q.anim_rede = "idle"


func esconde_grupo() -> void:
	for id in main.remotos:
		poe(main.remotos[id], chao(Vector3(3.0 * (id - 100), 0, -9.0), 0.1), Vector3.ZERO)


# ---------------------------------------------------------------- vídeo 1: o colosso chega

## O pé cai na frente da câmera e ele aparece inteiro, contra o pôr do sol.
func t1_pe() -> void:
	poe(p, no_caminho(-14.0), Vector3.ZERO)
	await luz(0.93)
	await colosso("eco", 60.0)
	await espera(1.5)
	await ate_a_passada(0.31)
	var r := raio_do_colosso()
	var de := no_caminho(r - 7.0, -0.5, 0.22)
	await grava("1_pe", 2.0, func(t: float):
		_tremer_nos_passos()
		olha(de, no_caminho(r - 2.0, -0.35, 3.4 + 1.0 * entre(t, 0.4, 2.0)), 84.0), 20)


## De costas, na praia do outro lado do mar: lá em cima, no fim da estrada, a vila.
func t1_costas() -> void:
	heroi()
	await luz(0.88)
	await colosso("eco", 204.0)
	c.rota = [D * 60.0]
	poe(p, no_caminho(143.0, 0.5, 0.05), no_caminho(200.0))
	await espera(1.5)
	await ate_a_passada(0.9)
	var r := raio_do_colosso()
	await grava("1_costas", 2.6, func(t: float):
		_tremer_nos_passos(0.35)
		var k := entre(t, 0.0, 2.6)
		var de := D * (r + 29.0 - 1.5 * k) + L * 1.6
		de.y = -2.2 + 2.2 * k
		olha(de, D * r + Vector3(0, -5.4, 0), 34.0), 20)


## O dia de quem joga: lenha.
func t1_lenha() -> void:
	heroi()
	esconde_grupo()
	await sem_colosso()
	await luz(0.8)
	var a = null
	for n in main.get_tree().get_nodes_in_group("recursos"):
		if n.get("kind") == "madeira" and (a == null or n.global_position.distance_to(D * 60.0) < a.global_position.distance_to(D * 60.0)):
			a = n
	var lado_dela: Vector3 = (a.global_position - Vector3.ZERO).normalized()
	var onde: Vector3 = chao(a.global_position - lado_dela * 1.7, 0.1)
	poe(p, onde, a.global_position)
	await espera(0.5)
	var v: Vector3 = lado_dela.cross(Vector3.UP)
	await grava("1_lenha", 1.4, func(t: float):
		if quadro_em(t, 0.05) or quadro_em(t, 0.65):
			p.golpear()
		olha(onde + v * 4.2 - lado_dela * 1.8 + Vector3(0, 1.7, 0), onde + lado_dela * 0.9 + Vector3(0, 1.5, 0), 50.0), 20)


## Uma torre sobe ao lado do portão.
func t1_torre() -> void:
	heroi()
	esconde_grupo()
	await sem_colosso()
	await luz(0.9)
	main.teste_dev._materiais()
	var base: Node3D = null
	for b in main.get_tree().get_nodes_in_group("bases_torre"):
		if base == null or b.global_position.distance_to(D * 20.4 + L * 8.5) < base.global_position.distance_to(D * 20.4 + L * 8.5):
			base = b
	for s in main.get_tree().get_nodes_in_group("structures"):
		if s.kind == "torre" and s.global_position.distance_to(base.global_position) < 1.0:
			s.queue_free()
	await espera(0.3)
	main._refresh_bases()
	var b: Vector3 = base.global_position
	poe(p, chao(b - D * 2.3 - L * 0.6, 0.05), b)
	await espera(0.3)
	await grava("1_torre", 1.4, func(t: float):
		if quadro_em(t, 0.0):
			p.gesto("obra")
		if quadro_em(t, 0.25):
			main._build_on_base(p, base)
		olha(chao(b - D * 6.6 + L * 1.4, 1.2), b + Vector3(0, 2.3, 0), 50.0), 20)


## O portão fecha, com ele lá fora, no meio do vão.
func t1_fecha() -> void:
	heroi()
	esconde_grupo()
	await luz(0.93)
	await colosso("eco", 80.0)
	g.definir_aberto(true)
	poe(p, no_caminho(19.0, 1.5, 0.05), no_caminho(60.0))
	await espera(2.0)
	await ate_a_passada(0.2)
	await grava("1_fecha", 1.8, func(t: float):
		if quadro_em(t, 0.55):
			g.definir_aberto(false)
		if quadro_em(t, 1.15):
			pancada(0.35)
			marca("portao_bate")
		olha(no_caminho(7.0 + 0.5 * t, -0.3, 1.35), no_caminho(30.0, -0.1, 3.4), 40.0), 20)


func raio_do_colosso() -> float:
	return Vector2(c.global_position.x, c.global_position.z).length()


## Os quatro na ponte e ele chegando contra o sol.
func t1_ponte() -> void:
	await luz(0.95)
	await colosso("eco", 68.0)
	await espera(1.0)
	await ate_a_passada(0.45)
	var r := raio_do_colosso()
	var todos := grupo()
	for i in 4:
		poe(todos[i], no_caminho(r - 15.0 + [0.0, 0.9, 0.5, 1.3][i], [-0.7, -2.5, 1.2, 3.0][i], 0.05), no_caminho(90.0))
	await espera(0.6)
	await grava("1_ponte", 2.4, func(t: float):
		_tremer_nos_passos(0.6)
		olha(no_caminho(r - 31.0 + 1.5 * t / 2.4, 0.3, 1.0), no_caminho(r, 0.3, 4.6), 38.0), 20)


## De dentro da vila: a cabeça dele passa por cima da portaria.
func t1_portao() -> void:
	esconde_grupo()
	poe(p, no_caminho(-12.0), Vector3.ZERO)
	g.definir_aberto(false)
	await luz(0.95)
	await colosso("eco", 40.0)
	await espera(0.5)
	await ate_a_passada(0.4)
	await grava("1_portao", 2.6, func(t: float):
		_tremer_nos_passos(0.8)
		olha(no_caminho(9.5, 1.6, 1.3), no_caminho(30.0, 0.0, 4.6 + 3.4 * entre(t, 0.0, 1.4)), 62.0), 20)


## A luta, de noite, na frente do portão: ele soca, quem estava embaixo rola, e os outros batem.
func t1_luta() -> void:
	g.definir_aberto(false)
	await luz(0.12, true)
	await colosso("eco", 46.0)
	c.rota = [D * 41.0]
	await espera(1.2)
	var r := raio_do_colosso()
	var todos := grupo()
	var onde := [[-7.6, 0.2], [-4.6, -4.4], [-4.2, 4.2], [-9.5, 3.6]]
	for i in 4:
		poe(todos[i], no_caminho(r + onde[i][0], onde[i][1], 0.05), c.global_position)
	p.furia = Game.SUPREMA_GOLPES
	await espera(0.4)
	golpe("soco", p, -1.0)
	await espera(0.1)
	await grava("1_luta", 3.6, func(t: float):
		limpar()
		var para: Vector3 = ((c.global_position - p.global_position) * Vector3(1, 0, 1)).normalized()
		if quadro_em(t, 0.35):
			p.rolar(-L + D * 0.2)
		if quadro_em(t, 1.0):
			p.facing = para
			p.usar_habilidade("arma_suprema")
		if quadro_em(t, 2.3):
			p.facing = para
			p.golpear()
		for i in [1, 2, 3]:
			if quadro_em(fmod(t, 0.75), 0.1 + 0.17 * i):
				var q = todos[i]
				main.acao_remota(100 + i, "atacar", [((c.global_position - q.global_position) * Vector3(1, 0, 1)).normalized(), false, ""])
		if quadro_em(t, 0.9):
			pancada(1.0)
		olha(no_caminho(r - 17.5, 2.6, 6.2), no_caminho(r - 3.5, 0.0, 3.2), 56.0), 20)


## O punho vem na câmera.
func t1_soco() -> void:
	esconde_grupo()
	await luz(0.12, true)
	await colosso("eco", 46.0)
	c.rota = [D * 41.0]
	await espera(1.0)
	var r := raio_do_colosso()
	poe(p, no_caminho(r - 6.0, 0.35, 0.05), c.global_position)
	p.visual.visible = false
	await espera(0.3)
	golpe("soco", p, 1.0)
	await espera(0.25)
	await grava("1_soco", 1.0, func(t: float):
		olha(no_caminho(r - 7.0, 0.35, 1.2), no_caminho(r, 0.0, 6.0 - 1.5 * entre(t, 0.2, 0.7)), 80.0), 20)
	p.visual.visible = true


## O sino toca: fundo do título, igual nos três vídeos.
func t0_sino() -> void:
	esconde_grupo()
	await sem_colosso()
	poe(p, no_caminho(30.0), Vector3.ZERO)
	await luz(0.2, true)
	var b: Vector3 = main.bell.global_position
	await grava("0_sino", 3.0, func(t: float):
		limpar()
		if quadro_em(t, 0.05):
			main.bell.badalar()
		olha(b + Vector3(-1.2, 0.7, 8.6 - 0.35 * t), b + Vector3(0, 2.1, 0), 58.0), 20)


## Verdadeiro só no quadro que passa pelo instante `quando`.
func quadro_em(t: float, quando: float) -> bool:
	return t >= quando - 0.0001 and t < quando + 1.0 / FPS - 0.0001


var _passos_vistos := 0

## Cada passo do colosso que o jogo tocou balança a câmera, mais forte de perto.
func _tremer_nos_passos(forca := 1.0) -> void:
	if _t == 0.0:
		_passos_vistos = 0
	while _passos_vistos < _eventos.size():
		var e: Dictionary = _eventos[_passos_vistos]
		_passos_vistos += 1
		if String(e.get("som", "")).begins_with("colosso_passo"):
			pancada(forca * clampf(1.3 - float(e["dist"]) / 40.0, 0.1, 1.0))
