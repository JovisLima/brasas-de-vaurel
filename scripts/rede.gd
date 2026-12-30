## Coop online (até 6 jogadores) por conexão direta (ENet): um jogador hospeda e os outros entram pelo
## código da sala (o IP do anfitrião em 8 letras, ver codigo_sala.gd) ou pelo IP. Ao hospedar, o jogo
## tenta abrir a porta no roteador sozinho (UPnP), para o código funcionar pela internet sem configurar nada.
## O anfitrião roda o mundo inteiro (Enfumados, colossos, dia e noite, estoque, construções);
## cada convidado anda com o próprio personagem e pede ao anfitrião as ações (golpes, compras, construções).
## Todas as chamadas de rede passam por este nó (/root/Rede), que repassa ao main.
extends Node

const PORTA := 24680
const MAX_CONVIDADOS := 5
## Quanto a conexão aguenta (ms) enquanto o convidado monta o mapa, parado.
const ESPERA_MAPA := 240000
## Fotografias do mundo por segundo (anfitrião → convidados) e da posição do convidado (convidado → anfitrião).
const FOTOS_POR_SEG := 15.0
const FOTOS_LENTAS_POR_SEG := 2.0

const CodigoSala = preload("res://scripts/codigo_sala.gd")
const SalaScript = preload("res://scripts/sala.gd")
const DesafioScript = preload("res://scripts/desafio.gd")

signal entrou_no_mundo
## O roteador respondeu (ou não) ao pedido de abrir a porta; os códigos estão prontos.
signal codigos_prontos
signal falhou(motivo: String)

var modo := "solo"  # solo, host, cliente
## A cena que está no ar: a partida (main.gd) ou o lobby (cena_lobby.gd).
var main
## Quem está na sala, com que cara e se está pronto (sala.gd). Vale no lobby e atravessa as partidas.
var sala: Node
## Semente do mundo recebida do anfitrião (0 = sortear) e o id da partida dele: quem volta para a mesma partida
## retoma a classe e o nível que tinha nela (progressao.gd).
var semente := 0
var partida := ""
## Fotografia completa recebida ao entrar (o main aplica depois de montar o mundo).
var foto_inicial: Dictionary = {}
## Aparência de cada convidado (pele e tom), guardada pelo anfitrião.
var aparencias := {}
## Convidados que já montaram o mundo (mandaram pronto()). Só eles recebem as fotos e os avisos: quem está
## montando o mapa fica dezenas de segundos sem ler a rede; o que chegasse nesse tempo lotava o buffer dele
## e a ENet, com a espera entre reenvios dobrando a cada vez, podia levar mais de 60 s para se acertar e
## derrubava a conexão (o menu do Ivo no teste do coop).
var prontos := {}
## Convidado -> id da partida que ele já foi mandado montar: ninguém monta o mesmo mundo duas vezes.
var chamados := {}
var _tempo := 0.0
var _tempo_lento := 0.0
var _tempo_nevoa := 3.0
## Abertura da porta no roteador: "" (nada), "procurando", "ok", "falhou" ou "cgnat".
var upnp_estado := ""
var codigo_internet := ""
var codigo_rede := ""
var ip_internet := ""
var _upnp: UPNP
var _thread: Thread


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	sala = SalaScript.new()
	sala.name = "Sala"
	add_child(sala)
	multiplayer.peer_connected.connect(_peer_conectou)
	multiplayer.peer_disconnected.connect(_peer_saiu)
	multiplayer.connected_to_server.connect(_conectou)
	multiplayer.connection_failed.connect(_falhou_conexao)
	multiplayer.server_disconnected.connect(_servidor_caiu)


func solo() -> bool:
	return modo == "solo"


func host() -> bool:
	return modo == "host"


func cliente() -> bool:
	return modo == "cliente"


func meu_id() -> int:
	return 1 if modo == "solo" else multiplayer.get_unique_id()


func hospedar(porta: int = PORTA) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(porta, MAX_CONVIDADOS)
	if err != OK:
		return err
	peer.host.compress(ENetConnection.COMPRESS_ZSTD)
	multiplayer.multiplayer_peer = peer
	modo = "host"
	return OK


func entrar(ip: String, porta: int = PORTA) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, porta)
	if err != OK:
		return err
	# os dois lados precisam usar a mesma compressão (menus da forja passam de 18 KB sem ela)
	peer.host.compress(ENetConnection.COMPRESS_ZSTD)
	multiplayer.multiplayer_peer = peer
	modo = "cliente"
	sala.esvaziar()  # até o anfitrião responder, não está em sala nenhuma
	return OK


func sair() -> void:
	fechar_porta()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	modo = "solo"
	semente = 0
	partida = ""
	foto_inicial = {}
	aparencias = {}
	prontos = {}
	chamados = {}
	sala.esvaziar()


# ---------------------------------------------------------------- código da sala e porta no roteador

## O IP desta máquina na rede de casa (prefere 192.168, depois 10 e 172).
func ip_local() -> String:
	var melhor := ""
	var nota := 99
	for ip in IP.get_local_addresses():
		if ip.count(".") != 3 or ip.begins_with("127.") or ip.begins_with("169.254"):
			continue
		var n := 0 if ip.begins_with("192.168.") else (1 if ip.begins_with("10.") else (2 if ip.begins_with("172.") else 3))
		if n < nota:
			nota = n
			melhor = ip
	return melhor


## Começa a abrir a porta no roteador (em segundo plano, leva 1 a 3 s) e monta os códigos.
func abrir_porta() -> void:
	codigo_rede = CodigoSala.codificar(ip_local())
	if upnp_estado == "procurando" or upnp_estado == "ok":
		return
	upnp_estado = "procurando"
	codigo_internet = ""
	_thread = Thread.new()
	_thread.start(_trabalho_upnp.bind(PORTA))


func _trabalho_upnp(porta: int) -> void:
	var u := UPNP.new()
	var externo := ""
	var aberto := false
	if u.discover(2000, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS and u.get_gateway() != null and u.get_gateway().is_valid_gateway():
		aberto = u.add_port_mapping(porta, porta, "Vaurel The Last Bell", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS
		externo = u.query_external_address()
	_fim_upnp.call_deferred(u if aberto else null, externo)


func _fim_upnp(u: UPNP, externo: String) -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	if upnp_estado != "procurando":
		# a sala já fechou enquanto o roteador respondia
		if u != null:
			u.delete_port_mapping(PORTA, "UDP")
		return
	_upnp = u
	ip_internet = externo
	if u != null and externo != "" and not CodigoSala.privado(externo):
		upnp_estado = "ok"
		codigo_internet = CodigoSala.codificar(externo)
	elif externo != "" and CodigoSala.privado(externo):
		upnp_estado = "cgnat"
	else:
		upnp_estado = "falhou"
	codigos_prontos.emit()


func fechar_porta() -> void:
	if _upnp != null:
		_upnp.delete_port_mapping(PORTA, "UDP")
		_upnp = null
	upnp_estado = ""
	codigo_internet = ""


func _exit_tree() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	fechar_porta()


## O que o anfitrião mostra para os amigos entrarem.
func texto_codigos() -> String:
	var linhas: PackedStringArray = []
	match upnp_estado:
		"ok":
			linhas.append("Código da sala: %s  (pela internet)" % codigo_internet)
		"procurando":
			linhas.append("Abrindo a porta no roteador para o código da internet...")
		"cgnat":
			linhas.append("Pela internet: sua operadora divide o IP com outras casas (CGNAT), então o código da internet não funciona. Use uma rede virtual grátis de jogos em LAN e passe o IP dela.")
		"falhou":
			linhas.append("Pela internet: o roteador não abriu a porta sozinho (UPnP desligado). Libere a porta %d UDP no roteador ou use uma rede virtual grátis de jogos em LAN." % PORTA)
	if codigo_rede != "":
		linhas.append("Na mesma casa (Wi-Fi ou cabo): %s" % codigo_rede)
	return "\n".join(linhas)


## Um código ou um IP digitado → o IP para conectar ("" se não der para entender).
func endereco_de(texto: String) -> String:
	var t := texto.strip_edges()
	var ip := CodigoSala.decodificar(t)
	if ip != "":
		return ip
	if t.is_valid_ip_address() or (t.count(".") >= 1 and not t.contains(" ")):
		return t
	return ""


## Convidados já dentro do mundo (ver `prontos`).
func convidados() -> PackedInt32Array:
	var ids := PackedInt32Array()
	if modo == "host":
		for id in multiplayer.get_peers():
			if prontos.has(id):
				ids.append(id)
	return ids


## Todos os convidados conectados, inclusive quem ainda está montando o mundo.
func conectados() -> PackedInt32Array:
	return multiplayer.get_peers() if modo == "host" else PackedInt32Array()


## A cena no ar é o lobby?
func no_lobby() -> bool:
	return main != null and is_instance_valid(main) and main.no_lobby()


## Há uma partida no ar neste computador? Entre uma cena e outra, não.
func no_mundo() -> bool:
	return main != null and is_instance_valid(main) and main.is_inside_tree() and not main.no_lobby()


## Começa a partida `p` (ver Game.partida), sozinho ou com a sala: sorteia o mundo, avisa todos e troca de cena.
func iniciar(p: Dictionary) -> void:
	p["id"] = "%08x%08x" % [randi(), randi()]
	if int(p.get("semente", 0)) == 0:
		p["semente"] = randi_range(1, 0x7FFFFFFF)  # o lobby já manda a dele, que veio preparando
	var tipo := String(p.get("tipo", "nova"))
	if tipo == "continuar":
		# o mesmo mundo e o mesmo nível de quando ela foi salva
		var dados: Dictionary = p["dados"]
		p["id"] = String(dados.get("partida", p["id"]))
		p["semente"] = int(dados.get("semente", p["semente"]))
	Game.desafio_semana = DesafioScript.semana_atual() if tipo == "desafio" else ""
	if tipo == "desafio":
		p["semente"] = DesafioScript.semente_de(Game.desafio_semana)
	Game.partida = p
	prontos = {}
	if modo == "host" and not conectados().is_empty():
		chamar_todos(p["semente"], p["id"])
		# montar o mapa trava este computador: os recados precisam sair antes
		await get_tree().create_timer(0.5, true, false, true).timeout
	ir_para(Game.CENA_PARTIDA)


## Anfitrião: todos da sala vão montar esta partida (semente e id do mundo). Chame antes de montar a sua, com uma
## folga para os recados saírem: montar o mapa trava este computador por um tempo.
func chamar_todos(semente_mundo: int, id_partida: String) -> void:
	for id in conectados():
		chamar(id, semente_mundo, id_partida)


## Manda a semente do mundo: o convidado monta o mapa e fica fora das fotos até mandar pronto().
func chamar(id: int, semente_mundo: int, id_partida: String) -> void:
	if String(chamados.get(id, "")) == id_partida:
		return
	chamados[id] = id_partida
	prontos.erase(id)
	# montar o mapa trava o convidado; num computador lento passa de um minuto
	_tolerante(id, ESPERA_MAPA)
	bem_vindo.rpc_id(id, semente_mundo, id_partida)


## Convidados que ainda estão montando a partida.
func montando() -> Array:
	return Array(conectados()).filter(func(id): return not prontos.has(id))


## Volta ao lobby. O anfitrião leva a sala inteira; o convidado que quer ir embora chama sair() antes.
func voltar_ao_lobby() -> void:
	if modo == "host":
		for id in conectados():
			ao_lobby.rpc_id(id)
	sala.despreparar()
	prontos = {}
	chamados = {}
	semente = 0
	partida = ""
	Game.partida = {}
	ir_para(Game.CENA_LOBBY)


## Troca de cena. As cenas de teste têm a partida dentro delas: aí é a própria cena que recarrega.
func ir_para(cena: String) -> void:
	get_tree().paused = false
	var atual := get_tree().current_scene
	if atual != null and atual.scene_file_path.begins_with("res://tests/"):
		get_tree().reload_current_scene.call_deferred()
	else:
		get_tree().change_scene_to_file.call_deferred(cena)


## Chama `metodo` (um RPC deste nó) em cada convidado já dentro do mundo, no lugar de .rpc().
func a_todos(metodo: StringName, args: Array = []) -> void:
	for id in convidados():
		callv("rpc_id", [id, metodo] + args)


func _process(delta: float) -> void:
	if not no_mundo():
		return
	if modo == "host" and not convidados().is_empty():
		_tempo -= delta
		if _tempo <= 0.0:
			_tempo = 1.0 / FOTOS_POR_SEG
			a_todos(&"receber_foto", [main.foto_rapida()])
		_tempo_lento -= delta
		if _tempo_lento <= 0.0:
			_tempo_lento = 1.0 / FOTOS_LENTAS_POR_SEG
			a_todos(&"receber_foto_lenta", [main.foto_lenta()])
		_tempo_nevoa -= delta
		if _tempo_nevoa <= 0.0:
			# o mapa explorado do grupo (o anfitrião vê todo mundo andando)
			_tempo_nevoa = 8.0
			a_todos(&"receber_nevoa", [main.hud.minimapa.salvar_nevoa()])
	elif modo == "cliente" and main.pronto_na_rede:
		_tempo -= delta
		if _tempo <= 0.0:
			_tempo = 1.0 / FOTOS_POR_SEG
			var p = main.player
			mover.rpc_id(1, p.global_position, p.visual.rotation.y, p.facing, p.anim_atual(), main.travessia.foto_bordo(p))


# ---------------------------------------------------------------- conexão

func _peer_conectou(id: int) -> void:
	# o convidado se apresenta à sala (sala.entrar); enquanto monta o mundo ele fica parado por um bom tempo
	# num PC lento, então a conexão espera até 2 min antes de dar o outro como caído
	_tolerante(id)


## A ENet derruba quem fica uns segundos sem responder; montar o mapa trava o convidado por mais que isso.
func _tolerante(id: int, minimo: int = 60000) -> void:
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	# o convidado só tem ligação direta com o anfitrião: os outros convidados chegam por ele
	if enet == null or modo == "cliente" and id != 1:
		return
	var pp := enet.get_peer(id)
	if pp != null:
		pp.set_timeout(64, minimo, maxi(minimo, 120000))


## O mapa ficou pronto: volta ao limite normal só depois de uns segundos. Os pacotes de antes da montagem
## ainda esperam resposta, e com o limite curto a ENet os contaria como queda na mesma hora.
func fim_da_espera(id: int) -> void:
	await get_tree().create_timer(15.0, true, false, true).timeout
	if modo != "solo" and multiplayer.get_peers().has(id):
		_tolerante(id)


func _peer_saiu(id: int) -> void:
	prontos.erase(id)
	chamados.erase(id)
	if modo == "host":
		if main != null and is_instance_valid(main):
			main.remover_remoto(id)
		sala.saiu(id)


func _conectou() -> void:
	_tolerante(1)
	sala.chegar()


func _falhou_conexao() -> void:
	sair()
	falhou.emit("Não foi possível conectar.")


func _servidor_caiu() -> void:
	sair()
	if main != null and is_instance_valid(main):
		main.anfitriao_saiu()


# ---------------------------------------------------------------- convidado → anfitrião
# Na volta ao lobby ainda chegam recados da partida que acabou: só valem com o mundo no ar (no_mundo).

## O convidado montou o mundo e já pode entrar nele.
@rpc("any_peer", "reliable")
func pronto() -> void:
	if modo == "host" and no_mundo():
		prontos[multiplayer.get_remote_sender_id()] = true
		fim_da_espera(multiplayer.get_remote_sender_id())
		main.criar_remoto(multiplayer.get_remote_sender_id())


@rpc("any_peer", "unreliable_ordered")
func mover(pos: Vector3, giro: float, frente: Vector3, anim: String, bordo: Array) -> void:
	if modo == "host" and no_mundo():
		main.mover_remoto(multiplayer.get_remote_sender_id(), pos, giro, frente, anim, bordo)


## Ação do convidado executada pelo anfitrião: "atacar", "habilidade", "interagir", "construir", "cair",
## "opcao" (escolheu uma opção do menu), "aparencia".
@rpc("any_peer", "reliable")
func acao(nome: String, args: Array) -> void:
	if modo == "host" and no_mundo():
		main.acao_remota(multiplayer.get_remote_sender_id(), nome, args)


# ---------------------------------------------------------------- anfitrião → convidados

## A partida vai começar (ou já começou): a semente do mundo e o id dela. O convidado monta o mesmo mundo e avisa
## com pronto().
@rpc("authority", "reliable")
func bem_vindo(semente_mundo: int, id_partida: String) -> void:
	semente = semente_mundo
	partida = id_partida
	# este lado também espera: ao voltar da montagem, não dá o anfitrião como caído
	_tolerante(1, ESPERA_MAPA)
	Game.partida = {"tipo": "convidado"}
	ir_para(Game.CENA_PARTIDA)


## O anfitrião tocou o Sino-Brasa: a partida começa para todos ao mesmo tempo.
@rpc("authority", "reliable")
func badalada(dia: int, noite: bool, nova: bool) -> void:
	if main != null and is_instance_valid(main) and main.pronto_na_rede:
		main.receber_badalada(dia, noite, nova)


## O anfitrião terminou a partida e levou a sala de volta para o lobby.
@rpc("authority", "reliable")
func ao_lobby() -> void:
	sala.despreparar()
	semente = 0
	partida = ""
	Game.partida = {}
	ir_para(Game.CENA_LOBBY)


@rpc("authority", "reliable")
func receber_nevoa(texto: String) -> void:
	if main != null and is_instance_valid(main) and main.pronto_na_rede:
		main.hud.minimapa.carregar_nevoa(texto, true)


@rpc("authority", "unreliable_ordered")
func receber_foto(foto: Dictionary) -> void:
	if main != null and is_instance_valid(main) and main.pronto_na_rede:
		main.aplicar_foto_rapida(foto)


@rpc("authority", "reliable")
func receber_foto_lenta(foto: Dictionary) -> void:
	if main != null and is_instance_valid(main) and main.pronto_na_rede:
		main.aplicar_foto_lenta(foto)


## Menu aberto pelo anfitrião para este convidado (as escolhas voltam como acao("opcao", [i])).
@rpc("authority", "reliable")
func mostrar_menu(titulo: String, texto: String, opcoes: Array, fechavel: bool) -> void:
	if main != null and is_instance_valid(main):
		main.mostrar_menu_remoto(titulo, texto, opcoes, fechavel)


@rpc("authority", "reliable")
func aviso(texto: String, grande: bool, duracao: float) -> void:
	if main == null or not is_instance_valid(main):
		return
	if grande:
		main.hud.show_message(texto, duracao)
	else:
		main.hud.toast(texto)


## O anfitrião move o personagem deste convidado (entrar e sair da Fenda na Névoa).
@rpc("authority", "reliable")
func teleportar(pos: Vector3) -> void:
	if main != null and is_instance_valid(main):
		main.player.ir_para(pos)


## Emote ou marca no mapa de algum jogador, repassado pelo anfitrião.
@rpc("authority", "reliable")
func sinal(tipo: String, peer: int, args: Array) -> void:
	if main != null and is_instance_valid(main):
		main.comunicacao.aplicar(tipo, peer, args)


## O anfitrião manda abrir uma tela deste lado (o Baú da Vila, quando o convidado apertou E perto dele).
@rpc("authority", "reliable")
func abrir_tela(qual: String) -> void:
	if main != null and is_instance_valid(main) and main.inventario != null:
		main.inventario.abrir(qual)


@rpc("authority", "reliable")
func som(nome: String, volume: float) -> void:
	Fx.play(nome, volume)


## Coisa caindo do céu (pedregulho do Eco-de-Pedra, Chuva de Brasas) e cristais: só o visual.
@rpc("authority", "reliable")
func efeito(tipo: String, pos: Vector3, args: Array) -> void:
	if main != null and is_instance_valid(main) and main.impactos != null:
		main.impactos.efeito_local(tipo, pos, args)


## Efeito visual de golpe/cura que só o anfitrião calcula (texto flutuante).
@rpc("authority", "unreliable")
func texto_flutuante(pos: Vector3, texto: String, cor: Color) -> void:
	Fx.float_text(pos, texto, cor)
