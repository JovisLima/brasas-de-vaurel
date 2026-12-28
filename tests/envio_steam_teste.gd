## Teste do envio de erros (Sentry) e da ligação com a Steam, sem internet e sem Steam.
## O Sentry fala com um servidor de mentira aqui mesmo (127.0.0.1); a Steam é um objeto de mentira.
## Uso: godot --headless --path . res://tests/envio_steam_teste.tscn   (mostra=1 imprime o que foi enviado)
extends Node

const EnvioScript = preload("res://scripts/envio_erros.gd")
const SteamScript = preload("res://scripts/loja_steam.gd")

var falhas := 0
var _servidor := TCPServer.new()
var _conexoes: Array = []
var recebido: PackedStringArray = []


class SteamDeMentira extends Object:
	signal overlay_toggled(aberto: bool, pelo_jogador: bool, app: int)
	var status := 0
	var chamadas: Array = []
	func steamInitEx(id: int, _embed: bool) -> Dictionary:
		chamadas.append("init %d" % id)
		return {"status": status, "verbal": "Steam fechada"}
	func setAchievement(n: String) -> bool:
		chamadas.append(n)
		return true
	func storeStats() -> bool:
		chamadas.append("grava")
		return true
	func setRichPresence(k: String, v: String) -> bool:
		chamadas.append("%s=%s" % [k, v])
		return true
	func run_callbacks() -> void:
		pass
	func steamShutdown() -> void:
		chamadas.append("fim")


func ok(c: bool, o_que: String) -> void:
	print(("  ok   " if c else "  FALHOU ") + o_que)
	if not c:
		falhas += 1


func _process(_delta: float) -> void:
	while _servidor.is_connection_available():
		_conexoes.append([_servidor.take_connection(), PackedByteArray()])
	for c in _conexoes.duplicate():
		var s: StreamPeerTCP = c[0]
		s.poll()
		if s.get_available_bytes() > 0:
			c[1] = c[1] + s.get_data(s.get_available_bytes())[1]
		var corpo := _corpo(c[1])
		if corpo[0]:
			recebido.append(corpo[1])
			s.put_data("HTTP/1.1 200 OK\r\nContent-Length: 2\r\nConnection: close\r\n\r\n{}".to_utf8_buffer())
			_conexoes.erase(c)


## [chegou inteiro, texto do corpo]
func _corpo(b: PackedByteArray) -> Array:
	var cab := b.get_string_from_ascii()
	var fim := cab.find("\r\n\r\n")
	if fim < 0:
		return [false, ""]
	cab = cab.left(fim).to_lower()
	var i := cab.find("content-length:")
	var tam := int(cab.substr(i + 15).get_slice("\r\n", 0)) if i >= 0 else 0
	if b.size() < fim + 4 + tam:
		return [false, ""]
	var corpo := b.slice(fim + 4, fim + 4 + tam)
	if cab.contains("content-encoding: gzip"):
		corpo = corpo.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
	return [true, corpo.get_string_from_utf8()]


func _espera(seg: float) -> void:
	await get_tree().create_timer(seg).timeout


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await _envio()
	await _steam()
	print("ENVIO E STEAM ", "OK" if falhas == 0 else "FALHOU (%d)" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _envio() -> void:
	var opcao_antes = Game.settings.get("enviar_erros", false)
	Game.settings["enviar_erros"] = false
	var e: Node = Game.diagnostico.envio
	ok(e != null and not e.ligado(), "envio começa desligado")
	ok(Engine.has_singleton("SentrySDK"), "plugin do Sentry carregado")
	ok(not Engine.get_singleton("SentrySDK").is_enabled(), "o SDK não foi iniciado sozinho")
	ok(String(ProjectSettings.get_setting(EnvioScript.DSN, "")) != "" or not e.disponivel(), "sem chave, a opção não aparece")
	_servidor.listen(0, "127.0.0.1")
	ProjectSettings.set_setting(EnvioScript.DSN, "http://chave@127.0.0.1:%d/1" % _servidor.get_local_port())
	e.atualizar()
	ok(not e.ligado(), "com chave mas sem o jogador marcar, continua desligado")
	push_error("erro antes de ligar")
	await _espera(1.0)
	ok(recebido.is_empty(), "desligado não envia nada")

	var nome_antes = Save.account.get("nome", "")
	Save.account["nome"] = "Fulana da Brasa"
	Game.settings["enviar_erros"] = true
	e.atualizar()
	ok(e.ligado(), "ligou com a chave e a opção")
	print("console que nao pode ir 10.1.2.3")
	await _espera(0.3)
	var casa := OS.get_environment("HOME")
	for i in 3:
		push_error("falhou para Fulana da Brasa em %s/jogo de 192.168.0.15:24680" % casa)
	await _espera(4.0)
	var tudo := "\n".join(recebido)
	ok(tudo.count("\"type\":\"event\"") == 1, "erro repetido vai uma vez (%d)" % tudo.count("\"type\":\"event\""))
	ok(tudo.contains("falhou para <nome> em ~/jogo de <ip>:24680"), "nome, pasta e IP saem do texto")
	for proibido in ["Fulana", "192.168.0.15", "10.1.2.3", "\"type\":\"session\"", "\"type\":\"attachment\"", OS.get_environment("HOSTNAME")]:
		ok(proibido == "" or not tudo.contains(proibido), "não vai: " + proibido)
	ok(tudo.contains("fora da partida"), "a situação da partida vai junto")
	ok(tudo.contains("envio_steam_teste.gd"), "o script do erro vai junto")
	if OS.get_cmdline_user_args().has("mostra=1"):
		print(tudo)

	Game.settings["enviar_erros"] = false
	e.atualizar()
	recebido.clear()
	push_error("erro depois de desligar")
	await _espera(1.5)
	ok(not e.ligado() and recebido.is_empty(), "desligar para o envio na hora")
	Game.settings["enviar_erros"] = opcao_antes
	Save.account["nome"] = nome_antes
	ProjectSettings.set_setting(EnvioScript.DSN, "")


func _steam() -> void:
	ok(Game.steam != null and not Game.steam.ativa, "sem App ID a Steam fica desligada (%s)" % Game.steam.motivo)
	Game.steam.conquista("noite10")  # não pode quebrar
	var conq_antes = Save.account.get("conquistas", [])
	Save.account["conquistas"] = ["vitoria"]
	var api := SteamDeMentira.new()
	var s: Node = SteamScript.new()
	add_child(s)
	api.status = 2
	s.ligar(api, 480)
	ok(not s.ativa and s.motivo == "Steam fechada", "Steam fechada: segue sem ela")
	api.status = 0
	s.ligar(api, 480)
	ok(s.ativa and api.chamadas.has("CONQ_VITORIA"), "ao ligar, manda as conquistas já ganhas")
	s.conquista("sem_fim")
	ok(api.chamadas.has("CONQ_SEM_FIM"), "conquista nova vai para a Steam")
	await _espera(0.2)
	ok(api.chamadas.has("status=" + tr("No lobby")), "situação para os amigos")
	api.overlay_toggled.emit(true, true, 480)
	ok(get_tree().paused, "painel da Steam aberto para o jogo no solo")
	api.overlay_toggled.emit(false, true, 480)
	ok(not get_tree().paused, "fechou, o jogo volta")
	s.free()
	ok(api.chamadas.has("fim"), "desliga a Steam ao sair")
	api.free()
	Save.account["conquistas"] = conq_antes
