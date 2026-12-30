## Combate no mapa de verdade: o jogador bate em inimigos parados com cada golpe pedido, pelos mesmos botões do jogo, e o
## teste fotografa (ou filma) o corpo, o efeito, o impacto e o contorno de luz juntos. Precisa de tela ou xvfb.
##   xvfb-run -a godot --path . --rendering-driver vulkan --rendering-method forward_plus --fixed-fps 30 \
##     --resolution 1280x720 res://tests/filme_combate.tscn -- <pasta> [dia|noite] [hora=0.4] [zoom=0.65] [lugar=x,z] [rumo=70] \
##     [olhar=2] [qualidade=alta] [inimigos=4] [perto=2.5] [fila=1.9] [soltos=1] [fica=2.1] [oficio=fundidor] [depois=0.05,0.16] \
##     <arma>:<acao>[,<acao>...] ...
## `hora` vai de 0 (amanhecer) a 1 (entardecer); `rumo` é para onde ele bate, em graus (0 = de costas para a câmera, 90 =
## para a direita); `fila` põe os inimigos um atrás do outro, a tantos metros (0 = em leque); `soltos` deixa os inimigos
## serem empurrados e puxados; `fica` são os segundos filmados depois de uma habilidade. As opções valem para os golpes
## escritos depois delas, então uma corrida só faz dia e noite (o mapa leva um minuto para carregar). `hud=1` mostra a tela
## e `aliados=2` põe mais jogadores em volta. `acao`: combo, pesado, carregado, arma_especial, arma_suprema, skill, skill2,
## acorde, inventario (abre a tela) ou, com oficio=bardo, a sequência ("cce"); sem arma (":skill,skill2") ele usa a que tem na mão. Cada golpe vira
## uma foto por instante de `depois` (segundos a partir do acerto). Com `--write-movie <saida>.avi` antes da cena ele filma,
## com som e sem música: o registro diz de que quadro a que quadro vai cada golpe, e o resto do filme é para cortar. Não
## grava nada na conta do jogador. `conjunto=vigilia` e `pintura=arma_vigilia` vestem os visuais (visuais.gd).
extends Node

const Combos = preload("res://scripts/combos.gd")

var main
var p
var pasta := "/tmp/filme"
var noite := false
var hora := 0.4  # sol alto, sombra curta
var filme := OS.has_feature("movie")
var zoom := 0.65  # main.ZOOM_MIN é o mais perto no jogo e 1 o padrão; abaixo do mínimo fecha a lente
var olhar := 0.0  # metros à frente dele em que a câmera mira: o golpe que vai longe fica no quadro
var lugar := Vector3(-75, 0, 90)  # campo aberto e plano, sem árvore por perto
var rumo := 0.0
var quantos := 4
var perto := 2.5  # a quantos metros dele os inimigos ficam (punho: 1.5)
var fila := 0.0
var soltos := false
var fica := 2.1
var oficio := "fundidor"
var hud := false
var aliados := 0
var _tem := ""  # o ofício que ele já tem
var depois := [0.05, 0.16]
var _alvos: Array = []
var _fotos: Array = []  # [hora, nome]
var _agora := 0.0
var _golpe_n := -1
var _item := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000  # depois da câmera do jogo
	get_viewport().disable_3d = true
	seed(7)
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	# os golpes novos são do personagem criado; sem um, o jogo mostra o boneco antigo da classe
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": "barba_01"}
	var pedidos := Array(OS.get_cmdline_user_args())
	if not pedidos.is_empty():
		pasta = pedidos.pop_front()
	DirAccess.make_dir_recursive_absolute(pasta)
	# sem isto o jogo olha a placa de vídeo, vê que é software e escolhe a Baixa: metade das partículas e sem brilho
	Game.settings["qualidade"] = "alta"
	for a in pedidos:
		if a.begins_with("qualidade="):
			Game.settings["qualidade"] = a.get_slice("=", 1)
	pedidos = pedidos.filter(func(a): return not a.begins_with("qualidade="))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_rodar.call_deferred(pedidos)


func _process(_delta: float) -> void:
	if olhar > 0.0 and p != null:
		main.camera.global_position = lugar + Vector3(sin(rumo), 0, -cos(rumo)) * olhar + main.CAMERA_OFFSET * main.zoom_cam + Vector3(0, 0.8, 0)


## As opções valem para os golpes que vêm depois delas. Falso = `a` não é opção, é golpe.
func _opcao(a: String) -> bool:
	var v := a.get_slice("=", 1)
	match a.get_slice("=", 0):
		"noite":
			noite = true
		"dia":
			noite = false
		"hora":
			hora = float(v)
		"zoom":
			zoom = float(v)
		"rumo":
			rumo = deg_to_rad(float(v))
		"olhar":
			olhar = float(v)
		"inimigos":
			quantos = int(v)
		"perto":
			perto = float(v)
		"fila":
			fila = float(v)
		"soltos":
			soltos = v == "1"
		"fica":
			fica = float(v)
		"oficio":
			oficio = v
		"conjunto", "pintura":
			Save.account[a.get_slice("=", 0)] = v
		"hud":
			hud = v == "1"
		"aliados":
			aliados = int(v)
		"lugar":
			lugar = Vector3(float(v.get_slice(",", 0)), 0, float(v.get_slice(",", 1)))
		"depois":
			depois = Array(v.split(",")).map(func(x): return float(x))
		_:
			return false
	return true


## Leva o jogador ao lugar, na hora, no ofício e com a câmera pedidos, e espera a luz assentar.
func _arruma() -> void:
	if oficio != _tem:
		_tem = oficio
		main._choose_oficio(p, oficio, false)
	main._apply_cosmetic()
	main.hud.visible = hud
	_ponha_aliados()
	main.is_night = noite
	main.phase_left = main.duracao_dia() * (1.0 - hora)
	lugar.y = main.altura(lugar)
	Game.settings["zoom"] = zoom
	main.camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(25.0)) * minf(1.0, zoom / main.ZOOM_MIN)))
	p.global_position = lugar + Vector3(0, 0.6, 0)
	p.velocity = Vector3.ZERO
	await espera(4.0)


## Passa `s` segundos de jogo; nesse meio tempo filma ou bate as fotos marcadas.
func espera(s: float) -> void:
	var ate := _agora + s
	while _agora < ate - 0.001:
		await get_tree().process_frame
		_agora += get_process_delta_time()
		for e in _alvos if soltos else []:
			if is_instance_valid(e) and e.knockback != Vector3.ZERO:  # a física dele está desligada: não anda nem bate
				e.global_position += e.knockback * get_process_delta_time()
				e.global_position.y = main.altura(e.global_position)
				e.knockback = e.knockback.move_toward(Vector3.ZERO, 25.0 * get_process_delta_time())
		if p != null and p.corpo != null and _item != "" and p.corpo.golpe_n != _golpe_n:
			_golpe_n = p.corpo.golpe_n
			if p.corpo.golpe != "" and p.corpo.golpe_t <= 0.12:
				var falta: float = p.corpo.golpe_dur * p.corpo.fracao_acerto() - p.corpo.golpe_t
				for d in depois if not filme else []:
					_fotos.append([_agora + maxf(0.0, falta + float(d)), "%s-%s_%.2f" % [_item, p.corpo.golpe, float(d)]])
				_fotos.sort_custom(func(a, b): return a[0] < b[0])
		while not _fotos.is_empty() and _agora >= float(_fotos[0][0]):
			await _imagem(String(_fotos.pop_front()[1]))


func _imagem(nome: String) -> void:
	get_viewport().disable_3d = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.92)
	get_viewport().disable_3d = not filme or _item == ""


func _inimigos(centro: Vector3) -> void:
	for e in _alvos:
		if is_instance_valid(e):
			e.queue_free()
	_alvos.clear()
	for i in quantos:
		var a := rumo + (i - (quantos - 1) * 0.5) * 0.62
		var q := centro + Vector3(sin(a), 0, -cos(a)) * (perto + 0.35 * (i % 2))
		if fila > 0.0:
			var frente := Vector3(sin(rumo), 0, -cos(rumo))
			q = centro + frente * (perto + fila * i) + frente.cross(Vector3.UP) * (0.35 if i % 2 == 0 else -0.35)
		q.y = main.altura(q)
		var e = main._make_enemy(["enfumado", "bruto"][1 if i == quantos / 2 and quantos > 2 else 0], q)
		e.set_physics_process(false)
		e.max_health = 1e7
		e.health = 1e7
		if e.visual != null:
			e.visual.rotation.y = 0.0
			e.look_at(Vector3(centro.x, e.global_position.y, centro.z))
		_alvos.append(e)


## Jogadores de mentira em volta dele, para o que vale para o grupo.
func _ponha_aliados() -> void:
	for i in aliados:
		var id := 900 + i
		if not main.remotos.has(id):
			main.criar_remoto(id)
			var q = main.remotos[id]
			q.personagem = ["f;cabelo_09;loiro;pele4", "m;cabelo_04;preto;pele3"][i % 2]
			q.oficio = ["curandeira", "fundidor"][i % 2]
			q.weapon_id = ["maca_fonte", "martelo_pedra"][i % 2]
			q.apply_loadout(true)
		var a := rumo + PI + (i - (aliados - 1) * 0.5) * 1.5
		var onde := lugar + Vector3(sin(a), 0, -cos(a)) * 3.0
		onde.y = main.altura(onde)
		main.remotos[id].global_position = onde
		main.remotos[id].alvo_pos = onde
		main.remotos[id].facing = Vector3(sin(rumo), 0, -cos(rumo))


## Bardo: os acordes um atrás do outro, no ritmo mais rápido que o jogo deixa.
func _toca(acordes: String) -> void:
	p.bardo.parar()
	p.skill_cd = 10.0
	p.skill2_cd = 10.0
	for l in p.bardo.cd:
		p.bardo.cd[l] = 0.0
	var item := _item
	for i in acordes.length():
		_item = "%s-%d" % [item, i + 1]
		var antes: Array = [p.bardo.tocados, p.bardo.fechou_n]
		while p.bardo.cd[acordes[i]] > 0.0:
			await espera(0.02)
		p.usar_habilidade({"c": "acorde", "d": "skill2", "e": "skill"}[acordes[i]])
		while [p.bardo.tocados, p.bardo.fechou_n] == antes:
			await espera(0.02)


func _segura(acao: String, s: float) -> void:
	Input.action_press(acao)
	await espera(s)
	Input.action_release(acao)


func _rodar(pedidos: Array) -> void:
	p = main.player
	# as opções da frente já valem na escolha do ofício
	while not pedidos.is_empty() and _opcao(pedidos[0]):
		pedidos.pop_front()
	await espera(0.4)
	main._choose_oficio(p, oficio, true)
	_tem = oficio
	main.menu.close()
	await espera(0.2)
	main.menu.close()
	main.begin_season()
	await espera(0.4)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = hud
	main.teste_dev.imortal = true
	Game.settings["tremor"] = false
	# como na RX 580: sem MSAA (Qualidade.evitar_msaa). A sombra do sol pela metade não se nota neste tamanho e poupa tempo
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), true)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await _arruma()
	var mudou := false
	var n := 0
	for pedido in pedidos:
		if _opcao(pedido):
			mudou = true
			continue
		if mudou:
			mudou = false
			await _arruma()
		var arma := String(pedido).get_slice(":", 0)
		if arma != "":  # ":skill" usa a arma que ele já tem na mão
			p.equipar(arma)  # como no jogo: a da classe é a primária, e outra qualquer é a secundária
			if p.weapon_id != arma and p.arma_b == arma:
				p.equipar(arma)  # pedir a que está nas costas a põe na mão
			if p.weapon_id != arma:
				p.weapon_id = arma  # a de outra classe não cabe na regra: só para a foto
			p.apply_loadout()
		for acao in String(pedido).get_slice(":", 1).split(","):
			p.global_position = Vector3(lugar.x, p.global_position.y, lugar.z)
			p.velocity = Vector3.ZERO
			main.phase_left = main.duracao_dia() * (1.0 - hora)
			p.facing = Vector3(sin(rumo), 0, -cos(rumo))
			p.set("_mira_mouse", false)
			_inimigos(lugar)
			p.skill_cd = 0.0
			p.skill2_cd = 0.0
			p.arma_cd = 0.0
			p.furia = Game.SUPREMA_GOLPES
			p.suprema_cd = 0.0
			p.pesado_cd = 0.0
			p.arvore = ["o1", "o2", "o3"]  # a segunda habilidade da classe é um nó da árvore
			await espera(0.5)
			n += 1
			var quem: String = oficio if acao.begins_with("skill") else p.weapon_id
			_item = "%02d-%s-%s" % [n, quem, acao]
			_golpe_n = p.corpo.golpe_n
			var de := Engine.get_process_frames()
			var obras := get_tree().get_nodes_in_group("structures")
			get_viewport().disable_3d = not filme
			if filme:
				await espera(0.3)
			match acao:
				"combo":
					await _segura("attack", 0.42 * (Combos.ARMAS[p.weapon_id]["combo"] as Array).size() + 0.1)
				"pesado":
					await _segura("ataque_pesado", 0.06)
				"carregado":
					await _segura("ataque_pesado", 1.15)
				"inventario":
					main.abrir_inventario()
					_fotos.append([_agora + 1.0, _item])
				_:
					if oficio == "bardo" and acao.length() == 3:
						await _toca(acao)
					else:
						p.usar_habilidade(acao)
			await espera(float({"combo": 0.8, "pesado": 1.5, "carregado": 1.5}.get(acao, fica)) if filme else 1.6)
			_item = ""
			_fotos.clear()
			if main.inventario.aberto:
				main.inventario.fechar()
			get_viewport().disable_3d = true
			print("FILME ", quem, " ", acao, " ", de, " ", Engine.get_process_frames())
			# o que ficou no chão (fonte, pauta, cristais) some antes do próximo; a torre e o laço que ele armou também
			for s in get_tree().get_nodes_in_group("structures"):
				if not obras.has(s):
					s.queue_free()
			Engine.time_scale = 6.0
			await espera(9.0)
			Engine.time_scale = 1.0
	print("FILME FIM ", Engine.get_process_frames())
	get_tree().quit()
