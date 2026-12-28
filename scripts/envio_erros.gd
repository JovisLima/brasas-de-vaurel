## Envio de erros pela internet (Sentry), filho do Diagnostico. DESLIGADO por padrão: só liga quando
## - existe a chave do projeto do Sentry em Configurações do Projeto > sentry/options/dsn, e
## - o jogador marcou "Enviar erros pela internet" em Opções > Relatório de erros (settings "enviar_erros").
## Sem as duas coisas o SDK nem é iniciado (sentry/options/auto_init = false) e nada sai do PC.
##
## O relatório local (diagnostico.gd) continua igual; o Sentry escuta os mesmos erros por conta própria.
## O que vai: o erro com arquivo e linha, a máquina (placa, processador, memória, sistema), a versão do jogo, um
## código aleatório da instalação e a situação da partida. Nas quedas do jogo, também um retrato da memória
## (minidump), que não dá para limpar. O SDK também manda o caminho do executável e das DLLs, que não passa por
## `limpar`: se o jogo estiver numa pasta do usuário, o nome dele aparece aí (ver docs/steam-e-sentry.md: o painel
## do Sentry apaga isso na chegada). O que NÃO vai: o log, o console, print da tela, nome do personagem, nome
## de usuário do computador e IPs escritos nas mensagens.
## O plugin é chamado pelo nome (Engine.get_singleton): sem a pasta addons/sentry o jogo abre do mesmo jeito.
extends Node

## No plano grátis cabem 5 mil erros por mês: cada erro vai uma vez por sessão, e no máximo estes.
const MAX_POR_SESSAO := 20
const DSN := "sentry/options/dsn"

## Devolve um Dictionary com a situação da partida. Só é chamado na thread principal.
var situacao: Callable = Callable()

var _sdk: Object
var _ligado := false
var _espera := 0.0
## before_send pode chegar de qualquer thread.
var _trava := Mutex.new()
var _ja_foram := {}
## [texto a tirar, o que entra no lugar]
var _trocas: Array = []
var _ip: RegEx
var _nome: RegEx


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if Engine.has_singleton("SentrySDK"):
		_sdk = Engine.get_singleton("SentrySDK")
	atualizar()


func _exit_tree() -> void:
	_desligar()


## O plugin está no jogo e a chave foi preenchida (a opção só aparece no menu assim).
func disponivel() -> bool:
	return _sdk != null and String(ProjectSettings.get_setting(DSN, "")) != ""


func ligado() -> bool:
	return _ligado


## Liga ou desliga conforme a opção do jogador.
func atualizar() -> void:
	var quer := disponivel() and bool(Game.settings.get("enviar_erros", false))
	if quer == _ligado:
		return
	if quer:
		_ligar()
	else:
		_desligar()


func _ligar() -> void:
	_preparar_limpeza()
	_sdk.init(_configurar)
	_ligado = _sdk.is_enabled()
	set_process(_ligado)
	_espera = 0.0


func _desligar() -> void:
	if _ligado:
		_ligado = false
		set_process(false)
		_sdk.close()


func _configurar(o: Object) -> void:
	o.send_default_pii = false
	o.attach_log = false  # o log tem caminhos com o nome do usuário e os IPs do coop
	o.attach_screenshot = false
	o.attach_scene_tree = false
	o.auto_session_tracking = false  # só erros: nada de avisar cada vez que o jogo abre
	o.debug = false
	o.max_breadcrumbs = 0
	o.godot_logger.breadcrumb_mask = 0  # o console não vai junto
	o.godot_logger.include_variables = false
	o.godot_logger.include_source_context = false
	o.before_send = _antes_de_enviar


## A situação vai como contexto de 5 em 5 s, pronta para qualquer thread e também para as quedas.
func _process(delta: float) -> void:
	_espera -= delta
	if _espera > 0.0:
		return
	_espera = 5.0
	if situacao.is_valid():
		_sdk.set_context("partida", situacao.call())


## Última parada antes de sair do PC. Não imprimir nem dar push_error aqui: voltaria para cá.
func _antes_de_enviar(evento: Object) -> Object:
	if evento.is_crash():
		return evento  # o jogo está caindo: mexer o mínimo
	var chave := String(evento.message)
	for i in evento.get_exception_count():
		chave += "|" + String(evento.get_exception_value(i))
	_trava.lock()
	var passa := not _ja_foram.has(chave) and _ja_foram.size() < MAX_POR_SESSAO
	if passa:
		_ja_foram[chave] = true
	_trava.unlock()
	if not passa:
		return null
	if String(evento.message) != "":
		evento.message = limpar(evento.message)
	for i in evento.get_exception_count():
		evento.set_exception_value(i, limpar(evento.get_exception_value(i)))
	return evento


func _preparar_limpeza() -> void:
	_trocas = []
	_ip = RegEx.create_from_string("\\b\\d{1,3}(\\.\\d{1,3}){3}\\b")
	var nomes := PackedStringArray()
	for v in ["USERPROFILE", "HOME"]:
		var pasta := OS.get_environment(v)
		if pasta.length() > 3:
			_trocas.append([pasta, "~"])
			_trocas.append([pasta.replace("\\", "/"), "~"])
	for n in [OS.get_environment("USERNAME"), OS.get_environment("USER"), String(Save.account.get("nome", ""))]:
		var limpo: String = n.strip_edges()
		if limpo.length() >= 3:
			nomes.append(_escapar(limpo))
	_nome = RegEx.create_from_string("(?i)(?<!\\w)(" + "|".join(nomes) + ")(?!\\w)") if not nomes.is_empty() else null


## Tira do texto a pasta e o nome do usuário, o nome do personagem e os IPs.
func limpar(texto: String) -> String:
	for t in _trocas:
		texto = texto.replacen(t[0], t[1])
	if _nome != null:
		texto = _nome.sub(texto, "<nome>", true)
	return _ip.sub(texto, "<ip>", true)


static func _escapar(t: String) -> String:
	var r := ""
	for c in t:
		r += ("\\" + c) if c in "\\^$.|?*+()[]{}-/" else c
	return r
