## Fotos do lobby: criação do personagem, cada aba, a escolha da partida e a sala com 6 pessoas.
## godot --path . --fixed-fps 60 --resolution 1600x900 res://tests/fotos_lobby.tscn -- <pasta> [partes do nome das fotos]
## TEXTO=150 (tamanho do texto) IDIOMA=en. SO=visuais: só a loja de armaduras e armas e a sala com os visuais vestidos. SO=trajes: o mesmo, com os trajes de classe. SO=sombrios: com os dez trajes sombrios e o arsenal. SO=posturas: a sala de seis esperando (QUADROS=240 para vídeo).
extends Node

const VJ = preload("res://scripts/visual_jogador.gd")
const Visuais = preload("res://scripts/visuais.gd")

var pasta := ""
var quais: PackedStringArray = []
var cena


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[0] if a.size() > 0 else "user://fotos"
	quais = a.slice(1)
	DirAccess.make_dir_recursive_absolute(pasta)
	Save.account_path = "user://conta_fotos_lobby.json"
	Save.season_path = "user://temporada_fotos_lobby.json"
	for f in [Save.account_path, Save.season_path]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	Game.settings["tudo_liberado"] = false
	Game.settings["cenas"] = false
	if OS.has_environment("TEXTO"):
		Game.settings["texto"] = int(OS.get_environment("TEXTO"))
	if OS.has_environment("IDIOMA"):
		Game.settings["idioma"] = OS.get_environment("IDIOMA")
	Game.apply_settings()
	RenderingServer.render_loop_enabled = false
	_rodar.call_deferred()


func _abrir(conta: Dictionary, temporada: Dictionary = {}) -> void:
	if cena != null:
		cena.queue_free()
		await get_tree().process_frame
	Rede.sair()
	for k in ["personagem", "feitos", "classes", "classes_vistas", "lascas", "compras", "capa", "pintura", "conjunto", "cor", "mascotes", "mascote", "montarias", "montaria", "conquistas", "titulo", "nome", "xp_conta", "bagagem"]:
		Save.account.erase(k)
	Save.account.merge(conta, true)
	Save.save_account()
	Save.delete_season()
	if not temporada.is_empty():
		Save._write_json(Save.season_path, temporada)
	cena = load("res://scenes/lobby.tscn").instantiate()
	add_child(cena)
	cena.semente_nova = 0  # sem adiantar o mapa da partida: aqui ele só tomaria o processador
	await espera(1.2)


func espera(seg: float) -> void:
	for i in int(seg * 60.0):
		await get_tree().process_frame


func foto(nome: String) -> void:
	if not quais.is_empty() and not Array(quais).any(func(q): return nome.contains(q)):
		return
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	RenderingServer.render_loop_enabled = false
	print("foto ", nome)


func conta_pronta() -> Dictionary:
	return {
		"nome": "Nilo", "oficio": "baluarte", "xp_conta": 5200, "lascas": 64, "melhor_noite": 9, "temporadas": 4, "vitorias": 1,
		"personagem": {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": "barba_01"},
		"feitos": {"colossos": 1, "sal": 86, "abates": 214, "fendas": 1, "pedidos": 5, "noites": 9}, "classes": ["fundidor"],
		"compras": ["capa_la"], "capa": "capa_la", "mascotes": ["carapacu", "silencio"], "mascote": "carapacu", "essencias": {"carapacu": 6, "silencio": 10}, "montarias": ["tartaruga", "corcel"], "montaria": "corcel", "conquistas": ["vitoria", "noite10"], "titulo": "vitoria",
	}


func amigos(n: int) -> void:
	var lista := [
		["Aurora", "batedor", {"sexo": "f", "cabelo": "cabelo_08", "cor": "ruivo", "pele": "pele1"}, "funda_batedor", "gibao_casca", true, "Intocável"],
		["Beto Ferreira", "armadilheiro", {"sexo": "m", "cabelo": "cabelo_05", "cor": "loiro", "pele": "pele3", "bigode": "bigode_03", "marca": "marca_02", "cabeca": "cabeca_03", "tinta": "ocre"}, "machado_gancho", "nenhuma", false, ""],
		["Dandara", "curandeira", {"sexo": "f", "cabelo": "cabelo_11", "cor": "preto", "pele": "pele5", "orelhas": "orelhas_01", "rosto": "rosto_08", "tinta": "osso"}, "cetro_sal", "manto_sal", true, ""],
		["Caio", "fundidor", {"sexo": "m", "cabelo": "cabelo_04", "cor": "preto", "pele": "pele4", "barba": "barba_02", "rosto": "rosto_02", "tinta": "osso"}, "marreta_fornalha", "nenhuma", true, "Veterano de Vaurel"],
		["Lia", "bardo", {"sexo": "f", "cabelo": "cabelo_06", "cor": "castanho", "pele": "pele2"}, "harpa_bardo", "nenhuma", false, ""],
	]
	Rede.modo = "host" if n > 0 else "solo"
	for i in 5:
		if i < n:
			var l: Array = lista[i]
			Rede.sala.membros[i + 2] = Rede.sala.limpar({"nome": l[0], "oficio": l[1], "personagem": VJ.codigo(l[2]), "arma": l[3], "armadura": l[4], "pronto": l[5], "titulo": l[6], "renome": 6 + i})
			Rede.sala.recado.emit(tr("%s entrou na sala.") % l[0], "entrou")
		else:
			Rede.sala.membros.erase(i + 2)
	Rede.codigo_rede = "2K7P-9XQM"
	Rede.codigo_internet = "K7PA-4XQM"
	Rede.upnp_estado = "ok"
	Rede.sala.mudou.emit()


## Os visuais de armadura e de armas (visuais.gd): na loja, na aba Personagem e na sala.
func _visuais() -> void:
	var conta := conta_pronta()
	conta.merge({"lascas": 170, "compras": ["capa_la", "vigilia", "arma_vigilia"], "conquistas": ["vitoria", "noite10", "colossos3"], "arma": "espada_vigia", "conjunto": "quebra_colossos"}, true)
	await _abrir(conta)
	cena.tela.ir_para("loja")
	var loja = cena.tela.paginas["loja"]
	for v in [["conjunto", "rastreador"], ["conjunto", "silencio"], ["pintura", "arma_vigilia"], ["pintura", "arma_colossos"]]:
		if loja.secao != v[0]:
			loja.ir(v[0])
		loja.provando = v[1]
		loja._mostrar_previa()
		loja._refazer()
		await espera(1.4)
		await foto("v_loja_" + v[1])
	cena.tela.ir_para("personagem")
	cena.tela.paginas["personagem"].ir("conjunto")
	await espera(1.4)
	await foto("v_personagem")
	cena.tela.ir_para("lobby")
	amigos(3)
	var visuais := [["vigilia", "arma_vigilia"], ["rastreador", "arma_rastreador"], ["silencio", "arma_silencio"]]
	for i in 3:
		Rede.sala.membros[i + 2].merge({"conjunto": visuais[i][0], "pintura": visuais[i][1]}, true)
	Rede.sala.mudou.emit()
	await espera(2.0)
	await foto("v_sala")


## Os trajes de classe na loja, na aba Personagem e na sala.
func _trajes() -> void:
	var conta := conta_pronta()
	conta.merge({"lascas": 170, "compras": ["roupa_fundidor"], "oficio": "fundidor", "trajes": {"fundidor": "roupa_fundidor"}}, true)
	await _abrir(conta)
	cena.tela.ir_para("loja")
	var loja = cena.tela.paginas["loja"]
	loja.ir("traje")
	loja.provando = "roupa_mago"
	loja._mostrar_previa()
	loja._refazer()
	await espera(1.4)
	await foto("t_loja_mago")
	cena.tela.ir_para("personagem")
	cena.tela.paginas["personagem"].ir("traje")
	await espera(1.4)
	await foto("t_personagem")
	cena.tela.ir_para("lobby")
	amigos(5)
	var classes := ["mago", "curandeira", "bardo", "cacador", "sineiro"]
	for i in 5:
		Rede.sala.membros[i + 2].merge({"conjunto": "roupa_" + classes[i], "oficio": classes[i], "arma": Game.OFICIOS[classes[i]].get("arma", "maos"), "armadura": "nenhuma"}, true)
	Rede.sala.mudou.emit()
	await espera(2.0)
	await foto("t_sala")


## Os dez trajes sombrios e o arsenal na loja, e todos em duas salas de seis.
func _sombrios() -> void:
	var ids := Visuais.CONJUNTOS.keys().filter(func(id): return int(Visuais.CONJUNTOS[id].get("preco", 0)) >= 250)
	var conta := conta_pronta()
	conta.merge({"lascas": 640, "compras": ["mitico"], "oficio": "batedor", "conjunto": "assassino", "pintura": "arma_sombria"}, true)
	await _abrir(conta)
	cena.tela.ir_para("loja")
	var loja = cena.tela.paginas["loja"]
	for v in [["conjunto", "mitico"], ["conjunto", "espreitador"], ["pintura", "arma_sombria"]]:
		if loja.secao != v[0]:
			loja.ir(v[0])
		loja.provando = v[1]
		loja._mostrar_previa()
		loja._refazer()
		await espera(1.4)
		await foto("s_loja_" + v[1])
	cena.tela.ir_para("lobby")
	amigos(5)
	var classes := ["mago", "curandeira", "bardo", "cacador", "sineiro"]
	for sala in 2:
		for i in 5:
			Rede.sala.membros[i + 2].merge({"conjunto": ids[sala * 5 + i], "pintura": "arma_sombria", "oficio": classes[i], "arma": Game.OFICIOS[classes[i]].get("arma", "maos"), "armadura": "nenhuma"}, true)
		Rede.sala.mudou.emit()
		await espera(2.0)
		await foto("s_sala_%d" % (sala + 1))


## A sala de seis esperando: uma foto e, com QUADROS=240, um quadro a cada 1/20 s para montar um vídeo.
func _posturas() -> void:
	var conta := conta_pronta()
	conta.merge({"oficio": "batedor", "mascote": "", "arma": "espada_vigia", "capa": ""}, true)  # sem capa: sem placa de vídeo, o tecido leva minutos
	await _abrir(conta)
	amigos(5)
	await espera(3.0)
	await foto("p_sala")
	for i in int(OS.get_environment("QUADROS")):
		await espera(0.034)
		RenderingServer.render_loop_enabled = true
		await RenderingServer.frame_post_draw
		RenderingServer.render_loop_enabled = false
		get_viewport().get_texture().get_image().save_jpg(pasta.path_join("q_%04d.jpg" % i), 0.92)


func _rodar() -> void:
	if OS.get_environment("SO") == "posturas":
		await _posturas()
		print("FOTOS OK")
		get_tree().quit()
		return
	if OS.get_environment("SO") == "sombrios":
		await _sombrios()
		print("FOTOS OK")
		get_tree().quit()
		return
	if OS.get_environment("SO") == "trajes":
		await _trajes()
		print("FOTOS OK")
		get_tree().quit()
		return
	if OS.get_environment("SO") == "visuais":
		await _visuais()
		print("FOTOS OK")
		get_tree().quit()
		return
	await _abrir({"viu_abertura": true})
	await espera(0.6)
	await foto("01_criar_corpo")
	cena.tela.paginas["personagem"].escolha.merge({"sexo": "f", "cabelo": "cabelo_11", "cor": "ruivo", "pele": "pele1"}, true)
	cena.tela.paginas["personagem"].ir("cabelo")
	await espera(1.2)
	await foto("02_criar_cabelo")
	Save.account["nome"] = "Aurora"
	cena.tela.paginas["personagem"]._criar_personagem()
	await espera(1.4)
	await foto("03_primeira_classe")
	await _abrir(conta_pronta())
	await espera(1.0)
	await foto("04_lobby_sozinho")
	cena.tela.paginas["lobby"]._abrir_escolha()
	await espera(0.5)
	await foto("05_escolher_partida")
	cena.tela.paginas["lobby"]._abrir_bagagem()
	await espera(0.5)
	await foto("06_bagagem")
	cena.tela.paginas["lobby"]._escolher.visible = false
	cena.trocar_item("gibao")
	cena.trocar_item("lenha")
	amigos(2)
	await espera(2.0)
	await foto("07_sala_3")
	amigos(5)
	Rede.sala.recado.emit("Aurora: vamos de Chama Firme?", "fala")
	await espera(2.0)
	await foto("08_sala_6")
	amigos(0)
	cena.tela.ir_para("classes")
	await espera(1.4)
	await foto("09_classes")
	cena.tela.paginas["classes"].focar("curandeira")
	await espera(1.0)
	await foto("10_classe_trancada")
	cena.tela.ir_para("personagem")
	await espera(1.4)
	await foto("11_personagem")
	for s in ["cabelo", "roupa", "mascote", "montaria", "nome"]:
		cena.tela.paginas["personagem"].ir(s)
		await espera(1.2)
		await foto("12_personagem_" + s)
	var ap = cena.tela.paginas["personagem"]
	for s in ap.PARTES:
		for campo in ap.PARTES[s]:
			ap.parte[s] = campo
			ap.ir(s)
			var tabela: Dictionary = VJ.BARBAS if campo == "barba" else ap.Adornos.CAMPOS[campo]
			ap._mudar(campo, tabela.keys()[mini(3, tabela.size() - 1)])
			await espera(1.2)
			await foto("12_personagem_%s_%s" % [s, campo])
	cena.tela.ir_para("loja")
	cena.tela.paginas["loja"].provando = "capa_musgo"
	cena.tela.paginas["loja"]._mostrar_previa()
	cena.tela.paginas["loja"]._refazer()
	await espera(1.4)
	await foto("13_loja_capa")
	cena.tela.paginas["loja"].ir("pintura")
	await espera(1.2)
	await foto("14_loja_arma")
	cena.tela.ir_para("carreira")
	await espera(1.2)
	await foto("15_carreira")
	cena._open_options(func(): pass)
	await espera(0.6)
	await foto("16_opcoes")
	cena.menu.close()
	await _abrir(conta_pronta(), {"dia": 7, "oficio": "baluarte", "arma": "espada_vigia", "armadura": "couraca_pedra", "dificuldade": "chama_firme", "progresso": {"xp": 2600, "arvore": []}, "partida": "x"})
	await espera(1.0)
	await foto("17_continuar")
	cena.ver_arvore("baluarte", func(): cena.menu.close())
	await espera(0.6)
	await foto("18_arvore")
	print("FOTOS OK")
	get_tree().quit()
