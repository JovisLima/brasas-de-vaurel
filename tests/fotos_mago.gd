## Fotos do Mago no jogo de verdade, em Forward+ (as cores dos efeitos só valem nele): a classe trancada e aberta no lobby,
## a árvore, a HUD, a mira e cada poder contra inimigos, o cajado nas costas e a noite.
## xvfb-run godot --path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 30 --resolution 1600x900 \
##   res://tests/fotos_mago.tscn -- <pasta> [lobby] [partes do nome das fotos]
extends Node

const CAMPO := Vector3(-8, 0, 104)

var pasta := "user://fotos"
var quais: Array = []
var cena
var main
var p
var _dir := Vector3(1, 0, -0.35).normalized()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	var a := Array(OS.get_cmdline_user_args())
	pasta = a.pop_front() if not a.is_empty() else pasta
	DirAccess.make_dir_recursive_absolute(pasta)
	Save.account_path = "user://conta_fotos_mago.json"
	Save.season_path = "user://temporada_fotos_mago.json"
	Save.delete_season()
	Game.settings["tudo_liberado"] = false
	Game.settings["cenas"] = false
	Game.settings["tremor"] = false
	Game.settings["qualidade"] = "alta"  # sem placa de vídeo o jogo escolheria a baixa, com a imagem a 67% e sem brilho
	Save.account.merge({
		"nome": "Nilo", "oficio": "baluarte", "tutorial": true, "guiada_feita": true, "viu_abertura": true, "xp_conta": 5200, "melhor_noite": 9,
		"personagem": {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": "barba_01"},
		"feitos": {"colossos": 2, "sal": 86, "abates": 214, "fendas": 1, "pedidos": 5, "noites": 9}, "classes": ["fundidor"]}, true)
	RenderingServer.render_loop_enabled = false
	var lobby := a.has("lobby")
	a.erase("lobby")
	quais = a
	if lobby:
		_lobby.call_deferred()
	else:
		Save.account["classes"] = ["mago"]
		Save.account["oficio"] = "mago"
		main = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		_jogo.call_deferred()


func quer(nome: String) -> bool:
	return quais.is_empty() or quais.any(func(q): return nome.contains(q))


func espera(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


func foto(nome: String) -> void:
	var antes: bool = RenderingServer.render_loop_enabled
	RenderingServer.render_loop_enabled = true
	for i in 1 if antes else 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = antes
	print("foto ", nome)


# ---------------------------------------------------------------- lobby

func _lobby() -> void:
	cena = load("res://scenes/lobby.tscn").instantiate()
	add_child(cena)
	await espera(1.5)
	cena.tela.ir_para("classes")
	await espera(1.2)
	cena.tela.paginas["classes"].focar("mago")
	await espera(1.4)
	await foto("01_classe_trancada")
	Save.account["feitos"]["colossos"] = 4
	Save.account["classes"] = ["fundidor", "mago"]
	cena.tela.paginas["classes"].focar("mago")
	await espera(1.0)
	await foto("02_classe_aberta")
	cena.tela.paginas["classes"]._confirmar()
	await espera(0.6)
	cena.tela.ir_para("lobby")
	await espera(1.6)
	await foto("03_lobby")
	cena.ver_arvore("mago", func(): cena.menu.close())
	await espera(0.8)
	await foto("04_arvore_lobby")
	print("FOTOS OK")
	get_tree().quit()


# ---------------------------------------------------------------- partida

func _jogo() -> void:
	await espera(0.5)
	main.menu.close()
	p = main.player
	main._choose_oficio(p, "mago", true)
	main.menu.close()
	main.begin_season()
	await espera(0.4)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED  # como na RX 580 (Qualidade.evitar_msaa)
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	var P = main.ProgressaoScript
	P.definir("mago", P.xp_total(17) + 300, ["o1", "o2", "o3", "o4", "c1", "c2", "c3", "c4", "c5"])
	main.progressao.carregar(p)
	for k in ["madeira", "pedra", "sal", "brasa"]:
		Game.add(k, 35)
	await espera(3.0)
	if quer("10_arvore"):
		main.progressao.abrir_arvore(Callable())
		await espera(0.5)
		await foto("10_arvore")
		main.menu.close()
	await _no_campo([Vector2(0.2, 7.0), Vector2(1.6, 8.2), Vector2(-1.5, 8.0)])
	if quer("11_hud"):
		await foto("11_hud")
	if quer("12_dardo"):
		await _ver(func(): p.golpear(), "12_dardo", [0.30, 0.42])
	await _poder("20_fogo", "skill", 0, [0.42, 0.62, 0.72])
	await _poder("21_gelo", "skill", 1, [0.5, 0.75])
	await _poder("22_raio", "skill", 2, [0.45, 0.55])
	await _poder("23_conjuncao", "skill2", 0, [0.95, 1.7, 2.45, 2.72])
	if quer("30_costas"):
		p.arma_b = "cajado_triade"
		p.weapon_id = "machado_pedra"
		p.apply_loadout()
		await espera(0.8)
		p.facing = Vector3(0.3, 0, -1).normalized()
		await espera(0.8)
		await foto("30_costas")
	p.arma_b = ""
	p.weapon_id = "cajado_triade"
	p.apply_loadout()
	main._start_night()
	await espera(5.0)
	await _no_campo([Vector2(0.2, 7.0), Vector2(1.6, 8.2), Vector2(-1.5, 8.0)])
	if quer("40_noite"):
		await foto("40_noite")
	await _poder("41_noite_fogo", "skill", 0, [0.62])
	await _poder("42_noite_conjuncao", "skill2", 0, [1.7, 2.45])
	print("FOTOS OK")
	get_tree().quit()


func _no_campo(inimigos: Array) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	p.global_position = Vector3(CAMPO.x, main.altura(CAMPO) + 0.3, CAMPO.z)
	p.velocity = Vector3.ZERO
	for k in ["skill_cd", "skill2_cd", "attack_cd"]:
		p.set(k, 0.0)
	main.camera.global_position = p.global_position + main.CAMERA_OFFSET
	var lado := Vector3(_dir.z, 0, -_dir.x)
	for i in inimigos:
		var q: Vector3 = p.global_position + _dir * i.y + lado * i.x
		q.y = main.altura(q) + 0.2
		var e = main._make_enemy("bruto" if i == inimigos[0] else "enfumado", q)
		e.set_physics_process(false)
		e.max_health = 1e6
		e.health = 1e6
	p.facing = _dir
	p._mira_mouse = false
	p._mira_no_analogico = true
	await espera(1.2)
	p.facing = _dir
	main.hud.show_message("", 0.01)


## Segura a tecla (foto da mira), solta e fotografa nos `tempos` (s) depois de soltar.
func _poder(nome: String, acao: String, vez: int, tempos: Array) -> void:
	if not quer(nome):
		return
	await _no_campo([Vector2(0.2, 7.0), Vector2(1.6, 8.2), Vector2(-1.5, 8.0)])
	p.mago.proximo = vez
	p.mago.mira_dist = 7.5
	Input.action_press(acao)
	for i in 24:
		await get_tree().process_frame
		p.facing = _dir
		p._mira_no_analogico = true
	await foto(nome + "_mira")
	await _ver(func(): Input.action_release(acao), nome, tempos)


func _ver(comecar: Callable, nome: String, tempos: Array) -> void:
	RenderingServer.render_loop_enabled = true
	comecar.call()
	var t := 0.0
	var i := 0
	while i < tempos.size():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= float(tempos[i]):
			await foto("%s_%d" % [nome, i + 1])
			t += 1.0 / 30.0
			i += 1
	RenderingServer.render_loop_enabled = false
	await espera(2.0)
