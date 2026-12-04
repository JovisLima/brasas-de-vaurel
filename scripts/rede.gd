## Coop online (até 6 jogadores) por conexão direta (ENet): um jogador hospeda e os outros entram pelo IP.
## O anfitrião roda o mundo inteiro (Enfumados, colossos, dia e noite, estoque, construções);
## cada convidado anda com o próprio personagem e pede ao anfitrião as ações (golpes, compras, construções).
## Todas as chamadas de rede passam por este nó (/root/Rede), que repassa ao main.
extends Node

const PORTA := 24680
const MAX_CONVIDADOS := 5
## Fotografias do mundo por segundo (anfitrião → convidados) e da posição do convidado (convidado → anfitrião).
const FOTOS_POR_SEG := 15.0
const FOTOS_LENTAS_POR_SEG := 2.0

signal entrou_no_mundo
signal falhou(motivo: String)

var modo := "solo"  # solo, host, cliente
var main
## Semente do mundo recebida do anfitrião (0 = sortear).
var semente := 0
## Fotografia completa recebida ao entrar (o main aplica depois de montar o mundo).
var foto_inicial: Dictionary = {}
## Aparência de cada convidado (pele e tom), guardada pelo anfitrião.
var aparencias := {}
var _tempo := 0.0
var _tempo_lento := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	multiplayer.multiplayer_peer = peer
	modo = "host"
	return OK


func entrar(ip: String, porta: int = PORTA) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, porta)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	modo = "cliente"
	return OK


func sair() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	modo = "solo"
	semente = 0
	foto_inicial = {}
	aparencias = {}


func convidados() -> PackedInt32Array:
	return multiplayer.get_peers() if modo == "host" else PackedInt32Array()


func _process(delta: float) -> void:
	if main == null or not is_instance_valid(main) or not main.is_inside_tree():
		return
	if modo == "host" and not convidados().is_empty():
		_tempo -= delta
		if _tempo <= 0.0:
			_tempo = 1.0 / FOTOS_POR_SEG
			receber_foto.rpc(main.foto_rapida())
		_tempo_lento -= delta
		if _tempo_lento <= 0.0:
			_tempo_lento = 1.0 / FOTOS_LENTAS_POR_SEG
			receber_foto_lenta.rpc(main.foto_lenta())
	elif modo == "cliente" and main.pronto_na_rede:
		_tempo -= delta
		if _tempo <= 0.0:
			_tempo = 1.0 / FOTOS_POR_SEG
			var p = main.player
			mover.rpc_id(1, p.global_position, p.visual.rotation.y, p.facing, p.anim_atual())


# ---------------------------------------------------------------- conexão

func _peer_conectou(_id: int) -> void:
	pass  # o convidado se apresenta com apresentar()


func _peer_saiu(id: int) -> void:
	if modo == "host" and main != null and is_instance_valid(main):
		main.remover_remoto(id)


func _conectou() -> void:
	apresentar.rpc_id(1, String(Save.account.get("pele", "adventurer")), String(Save.account.get("cor", "")))


func _falhou_conexao() -> void:
	sair()
	falhou.emit("Não foi possível conectar.")


func _servidor_caiu() -> void:
	sair()
	if main != null and is_instance_valid(main):
		main.anfitriao_saiu()


# ---------------------------------------------------------------- convidado → anfitrião

## O convidado chega e diz como é o personagem dele.
@rpc("any_peer", "reliable")
func apresentar(pele: String, cor: String) -> void:
	if modo != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	aparencias[id] = {"pele": pele, "cor": cor}
	bem_vindo.rpc_id(id, main.semente)


## O convidado montou o mundo e já pode entrar nele.
@rpc("any_peer", "reliable")
func pronto() -> void:
	if modo == "host":
		main.criar_remoto(multiplayer.get_remote_sender_id())


@rpc("any_peer", "unreliable_ordered")
func mover(pos: Vector3, giro: float, frente: Vector3, anim: String) -> void:
	if modo == "host":
		main.mover_remoto(multiplayer.get_remote_sender_id(), pos, giro, frente, anim)


## Ação do convidado executada pelo anfitrião: "atacar", "habilidade", "interagir", "construir", "cair",
## "opcao" (escolheu uma opção do menu), "aparencia".
@rpc("any_peer", "reliable")
func acao(nome: String, args: Array) -> void:
	if modo == "host":
		main.acao_remota(multiplayer.get_remote_sender_id(), nome, args)


# ---------------------------------------------------------------- anfitrião → convidados

## Resposta à apresentação: a semente do mundo. O convidado monta o mesmo mundo e avisa pronto().
@rpc("authority", "reliable")
func bem_vindo(semente_mundo: int) -> void:
	semente = semente_mundo
	Game.skip_title = true
	get_tree().paused = false
	get_tree().reload_current_scene()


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
		main.player.global_position = pos
		main.player.velocity = Vector3.ZERO


## Emote ou marca no mapa de algum jogador, repassado pelo anfitrião.
@rpc("authority", "reliable")
func sinal(tipo: String, peer: int, args: Array) -> void:
	if main != null and is_instance_valid(main):
		main.comunicacao.aplicar(tipo, peer, args)


@rpc("authority", "reliable")
func som(nome: String, volume: float) -> void:
	Fx.play(nome, volume)


## Efeito visual de golpe/cura que só o anfitrião calcula (texto flutuante).
@rpc("authority", "unreliable")
func texto_flutuante(pos: Vector3, texto: String, cor: Color) -> void:
	Fx.float_text(pos, texto, cor)
