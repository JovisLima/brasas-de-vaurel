## Vídeos curtos de divulgação (9:16, 60 quadros por segundo): grava, no jogo rodando, as tomadas dos três vídeos
## (1 o colosso chega, 2 o portão, 3 a chuva de brasa). A montagem, o texto e o som ficam em tools/divulgacao/montar.py.
##   export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json   # só na nuvem, sem placa de vídeo
##   xvfb-run -a -s "-screen 0 1200x2000x24" godot --path . --rendering-method forward_plus --rendering-driver vulkan \
##     --fixed-fps 60 --resolution 1080x1920 res://tests/videos_divulgacao.tscn -- <pasta> [previa=6] [escala=1.25] [1_pe 2_cai ...]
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
var escala := 1.25  # daí para cima não se vê diferença, e cada quadro demora mais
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
	Fx.textos = false  # "Esquivou!", o nome do golpe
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
	main.patrulha.set_process(false)  # os vigias abririam e fechariam os portões no meio das tomadas
	main.drops.set_process(false)  # o enxofre e o gelo que o tempo larga no chão
	for q in main.rastros._torroes:
		q.visible = false  # os torrões que o pé levanta: colados na câmera viram losangos lisos
	main.fauna_viva.ceu = {}
	main.fauna_viva._t_ceu = 1e9  # o bando que cruza o céu
	main.fauna_viva._vagas.visible_instance_count = 0  # vaga-lume colado na câmera vira um clarão no meio da tela
	for q in [main.bichos_vila.cao, main.bichos_vila.gato]:
		for n in q.values():
			if n is Node3D:
				n.visible = false
	main.bichos_vila.cao = {}
	main.bichos_vila.gato = {}  # o cachorro e o gato andam por onde querem: um passou na frente do nome do jogo
	for q in main.vida_mapa._bandos:
		q["no"].visible = false  # os pássaros do alto: vistos de baixo, são duas tábuas paradas no céu limpo
	for mi: MeshInstance3D in main.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh is CylinderMesh and mi.mesh.height > 39.0 and mi.mesh.height < 61.0:
			mi.get_parent_node_3d().visible = false  # as chapadas lisas do horizonte: de longe parecem caixas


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
	main.phase_left = (main.duracao_dia() if not noite else main.NIGHT_LENGTH) * (1.0 - h)


## Muda a hora e espera a luz, que acompanha devagar, assentar.
func luz(h: float, noite := false) -> void:
	hora(h, noite)
	await espera(6.0)
	hora(h, noite)
	limpar()


## Troca o tempo (um de tempo.gd, "trovoada" ou "" = limpo), já com a neve, as poças e o céu dele no lugar.
func tempo(id: String) -> void:
	main.tempo.definir(id)
	main.clima.pular()
	main.ceu_pintado.pular(main.tempo.codigo())
	main.fogos.pular()  # as tochas: a chuva as apaga, e depois dela voltam


## Põe fogo, já alto, nestas casas (a ordem é a de vila_arte.casas), como a chuva de cinzas faz no jogo.
func fogo(casas: Array, idade := 9.0) -> void:
	var inc = main.incendios
	for i in casas:
		var q: Dictionary = main.vila_arte.casas[i]
		var t: Dictionary = main.vila_arte.TIPOS[q["tipo"]]
		inc._por({"tipo": "casa", "pos": q["pos"], "giro": float(q["giro"]), "casa": i, "alvo": null, "vida": inc.BALDES,
			"raio": maxf(float(t["largura"]), float(t["fundo"])) * 0.5 + 0.2, "id": inc._prox_id})
		inc._prox_id += 1
		inc.vila[-1]["idade"] = idade


func sem_fogo() -> void:
	main.incendios._comecou = true  # nada de foco sorteado no meio da tomada
	main.incendios._nova_t = 1e9
	for q in main.incendios.vila.duplicate():
		main.incendios._tirar(q)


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
	c._retomado = true  # sem as âncoras do Tecelão: elas nascem em volta dele
	c.rota = [D * (main.MURO_RAIO - 4.0)]
	c.marco.global_position = chao(c.rota[0])
	c.marco.visible = false
	c._facho.set_shader_parameter("forca", 0.0)  # o facho que mostra onde ele está, para quem joga de cima
	if tipo == "silencio":
		main._silence(false)  # ele apaga as luzes e abafa o som da partida
	por_colosso(dist)
	c.attack_cd = 9999.0
	await get_tree().process_frame  # o contorno dele só nasce no fim do quadro
	await get_tree().process_frame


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


## Sem o clarão no corpo a cada golpe que leva: deste tamanho, com quatro batendo, a tela inteira vira pisca-pisca e o soco
## não se vê.
func sem_piscar() -> void:
	c._contorno = null
	c.body_mesh = null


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
	for q in main.get_tree().get_nodes_in_group("players"):
		_sem_silhueta(q)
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
		_ordena_fogo()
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


func _marcou(nome: String) -> bool:
	return _eventos.any(func(e): return e.get("marca", "") == nome)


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

## Quem joga junto nas tomadas em grupo: aparência (visual_jogador.gd), arma e traje (visuais.gd).
const GRUPO := [
	["f;cabelo_08;ruivo;pele1", "lanca_mare", "algoz"],
	["m;cabelo_01;preto;pele5;barba_02", "malho_lodo", "cavaleiro"],
	["f;cabelo_10;nevoa;pele3", "cajado_triade", "tecno"],
]


## O jogador de traje preto e ouro e espada acesa: a silhueta que se reconhece em todos os vídeos.
func heroi() -> void:
	if p.weapon_id != "lamina_sino":
		p.weapon_id = "lamina_sino"
		p.apply_loadout(true)
		p.enfeitar("", "", "mitico")


## Apaga a mancha de cor que mostra, a quem joga de cima, o personagem atrás de árvore e telhado. A luz de contorno, que vai
## na mesma pilha de materiais, fica.
func _sem_silhueta(q: Node) -> void:
	for mi in q.find_children("*", "MeshInstance3D", true, false):
		var m: Material = mi.material_overlay
		while m != null:
			if m is ShaderMaterial and m.shader.code.contains("depth_test_disabled"):  # a do pano é uma cópia, sem arquivo
				m.set_shader_parameter("cor", Color(0, 0, 0, 0))
			m = m.next_pass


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
			q.apply_loadout(true)
			q.enfeitar("", "", GRUPO[i][2])
			for r in q.find_children("*", "Label3D", true, false):
				r.visible = false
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


## Um companheiro bate no colosso. Sem rede a recarga dele não corre, e só o primeiro golpe sairia.
func ataca(q: Node3D) -> void:
	q.attack_cd = 0.0
	main.acao_remota(q.peer_id, "atacar", [((c.global_position - q.global_position) * Vector3(1, 0, 1)).normalized(), false, ""])


## Faz quem joga correr nesta direção; chamar a cada quadro (com a câmera de cinema ligada, o teclado não manda nele).
func corre(q: Node3D, para: Vector3, v := 6.5) -> void:
	q.facing = para.normalized()
	q.velocity.x = q.facing.x * v
	q.velocity.z = q.facing.z * v


func esconde_grupo() -> void:
	for id in main.remotos:
		poe(main.remotos[id], chao(Vector3(3.0 * (id - 100), 0, -9.0), 0.1), Vector3.ZERO)


# ---------------------------------------------------------------- vídeo 1: o colosso chega

## O pé cai na frente da câmera e ele aparece inteiro, contra o pôr do sol.
func t1_pe() -> void:
	poe(p, no_caminho(-14.0), Vector3.ZERO)
	await cena("", 0.9)
	await colosso("eco", 60.0)
	await espera(1.5)
	await ate_a_passada(0.31)
	var r := raio_do_colosso()
	var de := no_caminho(r - 9.5, -0.4, 0.25)
	await grava("1_pe", 2.0, func(t: float):
		_tremer_nos_passos()
		olha(de, no_caminho(r - 2.0, -0.3, 5.4 + 1.2 * entre(t, 0.5, 2.0)), 86.0), 20)


## De costas, na beira do mar: as lajes sobem da água na frente dele e, no fim da estrada, lá em cima, o portão da vila.
func t1_mar() -> void:
	heroi()
	poe(p, no_caminho(120.0, 0.0, 0.05), no_caminho(200.0))
	await cena("", 0.88)
	await colosso("eco", 197.0)
	c.rota = [D * 60.0]
	var t0 := 0.0
	while c._ponte == null and t0 < 16.0:
		await get_tree().process_frame
		t0 += get_process_delta_time()
	await espera(0.7)
	var r := raio_do_colosso()
	await grava("1_mar", 3.1, func(t: float):
		_tremer_nos_passos(0.35)
		var k := entre(t, 0.0, 3.4)
		var de := D * (r + 34.0 - 3.0 * k) + L * (1.8 - 0.6 * k)
		de.y = 3.2 + 3.8 * k
		olha(de, D * (r - 14.0) + Vector3(0, -4.4 - 1.4 * k, 0), 45.0), 20)


## Uma torre sobe ao lado do portão, com ele chegando por trás do muro.
func t1_torre() -> void:
	heroi()
	poe(p, no_caminho(-12.0), Vector3.ZERO)
	await cena("", 0.92)
	await colosso("eco", 47.0)
	main.teste_dev._materiais()
	var perto := D * 20.4 + L * 8.5
	var base: Node3D = null
	for b in main.get_tree().get_nodes_in_group("bases_torre"):
		if base == null or b.global_position.distance_to(perto) < base.global_position.distance_to(perto):
			base = b
	for s in main.get_tree().get_nodes_in_group("structures"):
		if s.kind == "torre" and s.global_position.distance_to(base.global_position) < 1.0:
			s.queue_free()
	await espera(0.3)
	main._refresh_bases()
	poe(p, chao(base.global_position - D * 2.3 + L * 1.0, 0.05), base.global_position)
	await espera(1.0)
	await ate_a_passada(0.2)
	await grava("1_torre", 1.3, func(t: float):
		_tremer_nos_passos(0.6)
		if quadro_em(t, 0.0):
			p.gesto("obra")
		if quadro_em(t, 0.12):
			main._build_on_base(p, base)
		olha(chao(D * (12.0 + 0.5 * t) + L * 10.5, 5.5), chao(D * 30.0 + L * 4.5, 4.5 + 0.5 * entre(t, 0.4, 1.6)), 60.0), 20)


## O portão fecha, com ele lá fora, no meio do vão.
func t1_fecha() -> void:
	heroi()
	await cena("", 0.93)
	await colosso("eco", 72.0)
	g.definir_aberto(true)
	poe(p, no_caminho(21.0, 1.25, 0.05), no_caminho(60.0))
	await espera(2.0)
	await ate_a_passada(0.2)
	await grava("1_fecha", 1.6, func(t: float):
		if quadro_em(t, 0.55):
			g.definir_aberto(false)
		if quadro_em(t, 1.15):
			pancada(0.35)
			marca("portao_bate")
		olha(no_caminho(13.0 + 0.5 * t, -0.2, 0.55), no_caminho(30.0, 0.0, 3.9), 52.0), 20)


func raio_do_colosso() -> float:
	return Vector2(c.global_position.x, c.global_position.z).length()


## Os quatro na ponte e ele chegando contra o sol.
func t1_ponte() -> void:
	await cena("", 0.95)
	await colosso("eco", 68.0)
	await espera(1.0)
	await ate_a_passada(0.45)
	var r := raio_do_colosso()
	var todos := grupo()
	for i in 4:
		poe(todos[i], no_caminho(r - 15.0 + [0.0, 0.8, 0.5, 1.2][i], [-0.45, 0.95, 2.2, -1.75][i], 0.05), no_caminho(90.0))
	await espera(0.6)
	await grava("1_ponte", 2.4, func(t: float):
		_tremer_nos_passos(0.6)
		olha(no_caminho(r - 31.0 + 1.5 * t / 2.4, 0.25, 0.9), no_caminho(r, 0.25, 5.7), 40.0), 20)


## A luta, de noite, na frente do portão, vista de baixo: ele soca o chão bem onde quem corria para ele acabou de rolar.
func t1_luta() -> void:
	await cena("", 0.12, true)
	await colosso("eco", 46.0)
	sem_piscar()
	c.rota = [D * 41.0]
	await espera(1.2)
	var r := raio_do_colosso()
	var todos := grupo()
	for i in 4:
		poe(todos[i], no_caminho(r + [-9.4, -3.4, -3.4, -9.0][i], [2.0, -2.7, 3.4, -2.6][i], 0.05), c.global_position)
	await espera(0.4)
	golpe("soco", p, -1.0)
	await espera(0.1)
	await grava("1_luta", 1.9, func(t: float):
		limpar()
		if t < 0.36:
			corre(p, D)
		if quadro_em(t, 0.38):
			p.rolar(-L + D * 0.1)
		for i in [1, 2, 3]:
			if quadro_em(fmod(t, 0.75), 0.1 + 0.17 * i):
				ataca(todos[i])
		if quadro_em(t, 0.57):
			pancada(1.4)
			marca("soco", 1.0)
		if quadro_em(t, 1.27):
			pancada(1.0)
		var k := entre(t, 0.3, 1.0)
		olha(no_caminho(r - 15.0, 2.2 - 0.8 * k, 1.3), no_caminho(r - 3.0, 0.4 - 0.7 * k, 4.6), 62.0), 20)


## O golpe supremo: ele salta com a espada de ponta para baixo, na frente do punho erguido, e o chão racha em fogo.
func t1_suprema() -> void:
	await cena("", 0.12, true)
	await colosso("eco", 46.0)
	sem_piscar()
	c.rota = [D * 41.0]
	await espera(1.2)
	var r := raio_do_colosso()
	var todos := grupo()
	for i in 4:
		poe(todos[i], no_caminho(r + [-5.6, -4.0, -3.8, -6.6][i], [0.3, -2.5, 2.9, -2.7][i], 0.05), c.global_position)
	p.furia = Game.SUPREMA_GOLPES
	p.suprema_cd = 0.0
	await espera(0.5)
	golpe("soco", p, 1.0)
	await espera(0.02)
	p.usar_habilidade("arma_suprema")
	await grava("1_suprema", 1.7, func(t: float):
		limpar()
		# devagar no alto do salto e, depois do fogo, quando o punho desce
		Engine.time_scale = 0.5 if t > 0.15 and t < 0.55 else 0.3 if t > 0.86 and t < 1.2 else 1.0
		if quadro_em(t, 0.74):
			pancada(1.3)
			marca("suprema", 1.0)
		if quadro_em(t, 1.2):
			pancada(1.6)
			marca("soco", 1.4)
		for i in [1, 2, 3]:
			if quadro_em(t, 0.05 + 0.2 * i):
				ataca(todos[i])
		olha(no_caminho(r - 9.8, 2.1, 0.8), no_caminho(r - 2.0, -0.3, 4.4), 72.0), 12)


# ---------------------------------------------------------------- vídeo 2: quantos golpes o portão aguenta

## O cerco: um golpe de cada colosso no mesmo portão, cada um no seu tempo. No jogo cada golpe de colosso tira 15% da vida do
## portão, e o sétimo derruba. [colosso, golpe, lado, tempo do dia, hora, noite]
const CERCO := [
	["eco", "soco", 1.0, "vendaval", 0.86, false],
	["carapacu", "torre", 1.0, "nevasca", 0.5, false],
	["tecelao", "chicote", 1.0, "chuva_cinzas", 0.96, false],
	["mae_lodo", "tapa", 1.0, "chuva", 0.6, false],
	["arauto", "malho", 1.0, "", 0.9, false],
	["sentinela", "dois_punhos", 1.0, "neblina", 0.4, true],
	["silencio", "garras", 1.0, "trovoada", 0.3, true],
]
const ANTES := 0.5  # s filmados antes da pancada
const DEPOIS := 0.5  # e depois
const ESQUENTA := 12  # quadros desenhados antes de gravar: o tempo do jogo corre neles também


## A vila como a tomada pede: portão de pé, sem quem passe na frente da câmera, no tempo `clima` e na hora `h`.
func cena(clima: String, h: float, noite := false) -> void:
	esconde_grupo()
	sem_vigias()
	if g.desabado:
		g.reerguer()
	_portao_quieto()
	g.health = g.max_health
	g.definir_aberto(false)
	await tempo(clima)
	main.drops.limpar()
	sem_fogo()
	await luz(h, noite)
	main.abrigo.pular()  # quem se abrigou da chuva da cena passada já está de volta no lugar
	sem_moradores()


## O portão da vez sem a barra de vida, que volta quando ele é reerguido, e sem ficar todo branco a cada golpe, que esconde a
## pancada: quem clareia passa a ser uma malha solta, com o mesmo material.
func _portao_quieto() -> void:
	if g._barra != null:
		g._barra.process_mode = Node.PROCESS_MODE_DISABLED
		g._barra.visible = false
	if g.body_mesh.is_inside_tree():
		var solta := MeshInstance3D.new()
		solta.material_override = g.body_mesh.material_override
		g.body_mesh = solta


## Quem monta guarda não atrapalha: some das tomadas e não abre portão.
func sem_vigias() -> void:
	for q in main.get_tree().get_nodes_in_group("vigias"):
		q.process_mode = Node.PROCESS_MODE_DISABLED
		q.visible = false


## Os moradores param a rotina e somem (ou voltam): em cena curta, quem passa na frente da câmera rouba a tomada.
func sem_moradores(sim := true) -> void:
	main.moradores.process_mode = Node.PROCESS_MODE_DISABLED if sim else Node.PROCESS_MODE_INHERIT
	for q in main.moradores.gente:
		q["no"].visible = not sim


## O colosso `i` do cerco parado no portão, a `antes` s de a pancada bater, e quem joga do lado de dentro, de frente para ele.
func _no_portao(i: int, antes: float) -> void:
	var q: Array = CERCO[i]
	heroi()
	poe(p, no_caminho(-12.0), Vector3.ZERO)
	await sem_colosso()  # antes de arrumar a cena: o da tomada passada bateria de novo e deixaria pedra pelo chão
	await cena(q[3], q[4], q[5])
	await colosso(q[0], 40.0)
	sem_piscar()
	por_colosso(main.MURO_RAIO + 0.3 + c.reach)
	poe(p, no_caminho(16.0, -1.1, 0.05), no_caminho(26.0))
	await espera(0.5)
	golpe(q[1], g, q[2])
	await espera(float(c.luta.kit[q[1]]["bate"]) / 30.0 / c.luta.ritmo - antes)


## A câmera do cerco: sempre no mesmo lugar, dentro da vila, para só o colosso e o tempo mudarem.
func _camera_do_cerco(k := 0.0) -> void:
	olha(no_caminho(6.0 + k, -1.0, 1.5), no_caminho(28.0, 0.0, 6.0), 48.0)


func _cerco(i: int) -> void:
	await _no_portao(i, ANTES + ESQUENTA / FPS)
	await grava("2_%d" % (i + 1), ANTES + DEPOIS, func(t: float):
		if quadro_em(t, ANTES):
			pancada(1.0)
			marca("golpe", 1.0)
		if CERCO[i][0] == "mae_lodo" and t >= ANTES:
			_onda_de_lodo()
		_camera_do_cerco(), ESQUENTA)


## A onda que a Mãe-Lodo levanta sai com forma sorteada, e em muitas não se veem as línguas de lodo. Esta foi escolhida.
func _onda_de_lodo() -> void:
	var formas := [[0.959, 4.097], [0.269, 5.397]]  # [semente, giro] da onda de fora e da de dentro
	for q in main.find_children("*", "MeshInstance3D", true, false):
		if not formas.is_empty() and q.material_override is ShaderMaterial and q.material_override.get_shader_parameter("linguas") != null:
			var f: Array = formas.pop_front()
			q.material_override.set_shader_parameter("semente", f[0])
			q.rotation.y = f[1]


func t2_1() -> void:
	await _cerco(0)


func t2_2() -> void:
	await _cerco(1)


func t2_3() -> void:
	await _cerco(2)


func t2_4() -> void:
	await _cerco(3)


func t2_5() -> void:
	await _cerco(4)


func t2_6() -> void:
	await _cerco(5)


## O sétimo derruba: de dentro da vila, em câmera lenta, a portaria vem abaixo e ele fica de pé no vão.
func t2_cai() -> void:
	await _no_portao(6, 0.55 + ESQUENTA / FPS)
	g.health = g.max_health * 0.1
	await grava("2_cai", 4.6, func(t: float):
		Engine.time_scale = 1.0 if t < 0.5 else 0.45 if t < 3.6 else 1.0
		_relampago(t, 0.42)  # o céu clareia atrás dele quando a garra desce
		if quadro_em(t, 0.6):  # 0,55 s do jogo: os últimos 0,05 já em câmera lenta
			pancada(1.6)
			marca("golpe", 1.6)
		_camera_do_cerco(), ESQUENTA)


## Na trovoada, um relâmpago só, no instante `quando` da tomada.
func _relampago(t: float, quando: float) -> void:
	if quadro_em(t, 0.0):
		main.tempo._raio_em = 1e9
	if quadro_em(t, quando):
		main.tempo._raio_em = 0.0


## Quem ficou: de frente, na chuva, com o sino atrás e um relâmpago no meio.
func t2_voce() -> void:
	heroi()
	await sem_colosso()
	await cena("trovoada", 0.3, true)
	poe(p, no_caminho(16.0, -1.1, 0.05), no_caminho(26.0))
	await espera(0.6)
	var h: Vector3 = p.global_position
	await grava("2_voce", 2.6, func(t: float):
		_relampago(t, 0.7)
		var k := entre(t, 0.0, 2.6)
		olha(h + D * (3.5 - 1.2 * k) + L * (0.35 - 0.3 * k) + Vector3(0, 0.9 + 0.45 * k, 0), h + Vector3(0, 1.85 - 0.1 * k, 0), 46.0), 12)


# ---------------------------------------------------------------- vídeo 3: a chuva de brasa

## Uma brasa da Chuva de Brasas que bate em `onde` daqui a `daqui` s.
func brasa(onde: Vector3, daqui: float) -> void:
	main.impactos.cair(onde, 3.2, daqui, "estrela", 0.0, 0.0)


## A Pipa faz joinha, de costas para a casa em chamas.
func t3_pipa() -> void:
	await sem_colosso()
	await cena("chuva_cinzas", 0.94)
	fogo([6, 0, 2, 3])
	var onde := Vector3(-3.2, 0, 13.6)
	var f := (Vector3(0, 0, 20.6) - onde).normalized()
	var l := f.cross(Vector3.UP)
	var antes: Transform3D = main.pipa.global_transform
	main.pipa.global_position = onde
	main.pipa.rotation.y = Util.yaw_for(-f) + deg_to_rad(14.0)  # a mão sai da frente do rosto
	for q in main.pipa.find_children("*", "Label3D", true, false):
		q.layers = 0
	for q in main.pipa.visual.get_children():
		if q.position.x < -0.5:
			q.visible = false  # a vara com a lanterna, que fica entre ela e a câmera
	# quem joga fica atrás da câmera: a luz que anda com ele acende o rosto dela
	poe(p, onde - f * 2.2 + l * 0.6, onde)
	p.visual.visible = false
	var ap: AnimationPlayer = main.pipa.visual.find_children("*", "AnimationPlayer", true, false)[0]
	var filma := Node3D.new()  # ela olha para quem está vendo o vídeo
	main.add_child(filma)
	filma.global_position = onde - f * 2.2 + Vector3(0, 0.95 - 1.6, 0)
	for v in get_tree().get_nodes_in_group("vida_npc"):
		if main.pipa.is_ancestor_of(v):
			v._jogador = filma
			v._procura = 1e9
	# a luva escura sumia no telhado queimado: uma luz de frente e, por trás, o clarão do fogo
	var luzes := []
	for q in [[Color(1.0, 0.86, 0.7), 1.8, 2.0, l * 0.75 - f * 1.25 + Vector3(0, 1.2, 0)], [Color(1.0, 0.5, 0.16), 2.4, 6.5, l * 0.95 + f * 0.75 + Vector3(0, 1.5, 0)]]:
		var luz_dela := OmniLight3D.new()
		luz_dela.light_color = q[0]
		luz_dela.omni_range = q[1]
		luz_dela.light_energy = q[2]
		luz_dela.light_specular = 0.4
		main.add_child(luz_dela)
		luz_dela.global_position = onde + q[3]
		luzes.append(luz_dela)
	await espera(2.0)
	await grava("3_pipa", 2.8, func(t: float):
		ap.play("sim")
		ap.seek(0.5 + 0.1 * entre(t, 0.0, 0.15) + 0.36 * t, true)  # o polegar já entra para cima e fica
		if quadro_em(t, 0.0):
			for q in [[24.0, 9.0, 1.3], [30.0, 0.0, 1.7], [22.0, -4.0, 2.2], [34.0, 12.0, 2.5], [26.0, 5.0, 2.8]]:
				brasa(onde + f * q[0] + l * q[1], q[2])
		olha(onde - f * (2.2 - 0.12 * t) + Vector3(0, 0.95, 0), onde + f * 3.0 + Vector3(0, 2.2, 0), 58.0), 20)
	ap.play("idle")
	for q in luzes + [filma]:
		q.queue_free()
	for v in get_tree().get_nodes_in_group("vida_npc"):
		if v._jogador == filma:
			v._jogador = null
			v._procura = 0.0
	main.pipa.global_transform = antes
	p.visual.visible = true


## As brasas caem nos telhados, uma atrás da outra.
func t3_brasa() -> void:
	await sem_colosso()
	await cena("chuva_cinzas", 0.95)
	poe(p, Vector3(-30, 0.05, -8), Vector3.ZERO)
	fogo([1])
	await espera(1.0)
	brasa(Vector3(3.0, 0, -20.4), 1.8)
	await espera(0.75)
	await grava("3_brasa", 2.7, func(t: float):
		if quadro_em(t, 0.0):
			for q in [[12.0, -28.0, 1.45], [-9.0, -25.0, 1.8], [1.6, -15.4, 2.2], [4.0, -36.0, 1.1], [-4.0, -40.0, 1.3], [16.0, -38.0, 1.65],
					[0.0, -34.0, 1.95], [9.0, -42.0, 2.1], [-6.0, -33.0, 2.35], [6.0, -30.0, 2.55]]:
				brasa(Vector3(q[0], 0, q[1]), q[2])
		if quadro_em(t, 0.72):
			fogo([0], 3.0)
			pancada(0.9)
		if quadro_em(t, 1.45) or quadro_em(t, 1.8):
			pancada(0.4)
		if quadro_em(t, 2.2):
			pancada(1.6)
		olha(Vector3(5.6 - 0.2 * t, 1.4, -12.8 - 0.12 * t), Vector3(0.6, 5.3, -21.5), 72.0), 20)


## Baldes: a vila inteira no poço, a Tia Odete dá a volta correndo e joga a água em quem filma.
func t3_balde() -> void:
	await sem_colosso()
	await cena("chuva_cinzas", 0.6)
	poe(p, Vector3(-30, 0.05, -8), Vector3.ZERO)
	sem_moradores(false)
	await espera(4.0)
	fogo([6])
	await espera(3.0)
	await luz(0.95)
	var gente: Array = main.moradores.gente
	var t0 := 0.0
	while t0 < 30.0:
		await get_tree().process_frame
		t0 += get_process_delta_time()
		main.incendios.vila[0]["vida"] = main.incendios.BALDES
		var no_poco: Array = gente.filter(func(q): return String(q.get("brigada", {}).get("fase", "")) == "encher")
		for q in no_poco:
			q["brigada"]["t"] = minf(float(q["brigada"]["t"]), 1.0)  # quem chega espera os outros enchendo o balde
		if no_poco.size() == gente.size():
			break
	hora(0.95)
	# quando cada um sai do poço, em segundos de tomada: a Tia, na hora certa para jogar a água aos AGUA s
	const AGUA := 2.45
	var sai := {1: 1.4, 2: 0.7, 3: 9.0, 4: 0.9, 5: 0.25}
	sai[0] = AGUA - 0.6 - _corrida(gente[0])
	var antes := maxf(0.0, -float(sai[0]))
	for q in gente:
		if q.has("brigada"):
			q["brigada"]["t"] = main.brigada.ENCHER - 0.2 - antes - float(sai[int(q["indice"])])
	await espera(antes)
	await grava("3_balde", 3.0, func(t: float):
		_so_a_tia_joga()
		var b: Dictionary = gente[0]["brigada"]
		if b["fase"] == "jogar" and float(b["t"]) >= 0.6 and not _marcou("agua"):
			marca("agua", 1.0)
		olha(Vector3(0.5, 1.05, 18.25), Vector3(1.15, 1.75, 12.0), 72.0), 12)
	sem_moradores()


## Quantos segundos este morador leva correndo do poço até o lugar dele no fogo.
func _corrida(q: Dictionary) -> float:
	var ate: Vector3 = main.brigada._lugar_no_fogo(main.incendios.vila[0], int(q["indice"]))
	var m = main.moradores
	return m._comprimento(m._a_estrela(q["no"].global_position, ate)) / float(main.brigada.CORRE.get(String(q["perfil"]), main.brigada.CORRE_ADULTO))


## O fogo não apaga, e quem chega ao foco antes dela espera com o balde na mão.
func _so_a_tia_joga() -> void:
	main.incendios.vila[0]["vida"] = main.incendios.BALDES
	for q in main.moradores.gente:
		if int(q["indice"]) != 0 and String(q.get("brigada", {}).get("fase", "")) == "jogar":
			q["brigada"]["t"] = 0.0


## Atrás dos telhados em chamas, a aranha se ergue.
func t3_aranha() -> void:
	await cena("chuva_cinzas", 0.96)
	poe(p, Vector3(20, 0.05, 0), Vector3.ZERO)
	await colosso("tecelao", 60.0, "fogo")
	fogo([4, 5])
	var o := Vector3(-1, 0, 0)
	var l := o.cross(Vector3.UP)
	c.rota = [o * 20.0]
	c.global_position = chao(o * 30.5 + l * 0.8, 0.1)
	c.visual.rotation.y = Util.yaw_for(-o)
	var olho := o * 6.3 + l * 4.0
	for q in main.incendios.vila:
		if (q["pos"] - olho).angle_to(c.global_position - olho) < deg_to_rad(20.0):
			q["fogo"]._fumaca.visible = false  # subia bem na frente da cara dela
	await espera(1.0)
	golpe("invocar", p, 1.0)
	await espera(0.1)
	await grava("3_aranha", 3.4, func(t: float):
		limpar()
		Engine.time_scale = 0.4 if t > 1.05 and t < 2.3 else 1.0
		if quadro_em(t, 1.05):
			pancada(0.8)
			marca("ergue", 1.0)
		olha(o * (6.3 + 0.35 * t) + l * 4.0 + Vector3(0, 1.3, 0), o * 26.0 + l * 0.5 + Vector3(0, 7.6 + 1.2 * entre(t, 0.4, 1.4), 0), 58.0), 20)


# ---------------------------------------------------------------- o fecho

## O sino toca: fundo do título, igual nos três vídeos.
func t0_sino() -> void:
	await sem_colosso()
	poe(p, no_caminho(30.0), Vector3.ZERO)
	await cena("", 0.2, true)
	var b: Vector3 = main.bell.global_position
	await grava("0_sino", 4.4, func(t: float):
		limpar()
		if quadro_em(t, 0.05):
			main.bell.badalar()
		olha(b + Vector3(-1.2, 0.7, 8.6 - 0.35 * t), b + Vector3(0, 2.1, 0), 58.0), 20)


## As chamas de uma casa saem num desenho só, na ordem em que foram sorteadas: as de trás apareciam por cima das da frente e
## o fogo ficava cortado na linha do telhado. Aqui, da mais longe para a mais perto da câmera.
func _ordena_fogo() -> void:
	var olho := cam.global_position
	for q in main.incendios.vila:
		var f = q["fogo"]
		f._pontos.sort_custom(func(a, b): return (f.global_transform * a[0]).distance_squared_to(olho) > (f.global_transform * b[0]).distance_squared_to(olho))
		f._pintado = -1.0
		f.definir(f.forca)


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
