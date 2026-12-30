## Ligação com a Steam (GodotSteam), filha do autoload Game. O jogo abre e funciona igual sem ela: sem o plugin,
## sem App ID ou com a Steam fechada, `ativa` fica false e todas as funções daqui não fazem nada.
##
## - App ID: Configurações do Projeto > steam/initialization/app_data/app_id (0 = ainda não temos; não liga).
##   Para experimentar antes disso: abrir o jogo com `-- --steam-teste`, que usa o 480, o App ID de testes da Valve
##   (nos amigos aparece "Spacewar"; as conquistas não contam).
## - Conquistas: as mesmas de conquistas.gd. No painel da Steam, o nome de API de cada uma é "CONQ_" + o id em
##   maiúsculas (CONQ_NOITE10, CONQ_VITORIA...). As já ganhas na conta são mandadas quando a Steam liga.
## - Situação para os amigos (dia, noite, quantos jogadores).
## - No solo, abrir o painel da Steam (Shift+Tab) para o jogo, como na pausa.
## O coop continua por ENet (rede.gd); a rede da Steam não é usada aqui.
## O plugin é chamado pelo nome (Engine.get_singleton), para o jogo abrir sem a pasta addons/godotsteam.
extends Node

const APP_ID := "steam/initialization/app_data/app_id"
const APP_DE_TESTE := 480

var ativa := false
## Por que não ligou (aparece no console e no teste).
var motivo := ""

var _api: Object
var _espera := 0.0
var _situacao := ""
var _pausei := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	var id := int(ProjectSettings.get_setting(APP_ID, 0))
	if OS.get_cmdline_user_args().has("--steam-teste"):
		id = APP_DE_TESTE
	if id <= 0:
		motivo = "sem App ID"
	elif not Engine.has_singleton("Steam"):
		motivo = "sem o plugin GodotSteam"
	else:
		# a conta (Save) carrega depois do Game
		ligar.call_deferred(Engine.get_singleton("Steam"), id)


func ligar(api: Object, id: int) -> void:
	var r: Dictionary = api.steamInitEx(id, false)
	if int(r.get("status", 1)) != 0:
		motivo = String(r.get("verbal", "a Steam não respondeu"))
		print("Steam desligada: ", motivo)
		return
	_api = api
	ativa = true
	motivo = ""
	print("Steam ligada (App ID %d)" % id)
	_api.overlay_toggled.connect(_painel_da_steam)
	for c in Save.account.get("conquistas", []):
		_api.setAchievement(nome_da_conquista(String(c)))
	_api.storeStats()
	_espera = 0.0
	set_process(true)


func _exit_tree() -> void:
	if ativa:
		ativa = false
		_api.steamShutdown()


func _process(delta: float) -> void:
	_api.run_callbacks()
	_espera -= delta
	if _espera <= 0.0:
		_espera = 5.0
		var s := texto_da_situacao()
		if s != _situacao:
			_situacao = s
			_api.setRichPresence("status", s)


static func nome_da_conquista(id: String) -> String:
	return "CONQ_" + id.to_upper()


## Chamada por conquistas.gd quando o jogador ganha uma.
func conquista(id: String) -> void:
	if ativa:
		_api.setAchievement(nome_da_conquista(id))
		_api.storeStats()


func texto_da_situacao() -> String:
	var cena := get_tree().current_scene
	if cena == null or cena.scene_file_path != Game.CENA_PARTIDA:
		return tr("No lobby")
	var t: String = (tr("Noite %d") if cena.is_night else tr("Dia %d")) % int(cena.day)
	if not Rede.solo():
		t += " · " + tr("%d jogadores") % (Rede.sala.membros.size())
	return t


## Com o painel aberto as teclas não chegam ao jogo: no solo ele para, e volta quando o painel fecha.
func _painel_da_steam(aberto: bool, _pelo_jogador: bool = false, _app: int = 0) -> void:
	if aberto and Rede.solo() and not get_tree().paused:
		_pausei = true
		get_tree().paused = true
	elif not aberto and _pausei:
		_pausei = false
		get_tree().paused = false
