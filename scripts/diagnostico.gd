## Diagnóstico (filho do autoload Game): relatório de erros e contador de FPS.
##
## Relatório de erros:
## - Um Logger da Godot (OS.add_logger) escuta todo erro do motor, dos scripts e dos shaders.
## - No primeiro erro da sessão nasce user://relatorios/erros_<data>.txt, com a máquina (placa de vídeo,
##   sistema, qualidade gráfica), o estado da partida e cada erro com arquivo, linha e quantas vezes repetiu.
##   O arquivo é reescrito (no máximo 1 vez por segundo) enquanto chegam erros novos.
## - As últimas linhas do console entram junto, para dar contexto.
## - Se a sessão anterior fechou sem passar pela saída normal (travou ou caiu), o log dela
##   (user://logs) é copiado para a pasta como "fechou_sozinho_<data>.log" e o jogo avisa.
## - F8 (ou Opções > Relatório de erros) salva um relatório na hora, com print da tela, para contar um problema.
## - Ficam só os 30 arquivos mais novos na pasta.
## Os callbacks do Logger podem chegar de outra thread: só guardam o erro sob o Mutex; quem escreve
## o arquivo e mostra o aviso é este nó, na thread principal.
extends Node

const PASTA := "user://relatorios"
const MARCA_ABERTA := "user://relatorios/.sessao_aberta"
const MAX_ARQUIVOS := 30
const LINHAS_CONSOLE := 60
const MAX_ERROS_DISTINTOS := 200
const TIPOS := ["Erro", "Aviso", "Erro de script", "Erro de shader"]

## Devolve um texto com o estado da partida (main.gd preenche). Chamado só na thread principal.
var estado_do_jogo: Callable = Callable()
## Mostra um aviso curto na tela (main.gd preenche com o toast da HUD).
var avisar: Callable = Callable()

## Envio de erros pela internet (scripts/envio_erros.gd): desligado até o jogador marcar.
var envio: Node

var _logger: Escuta
var _arquivo := ""
var _aviso_dado := false
var _espera := 0.0
var _fechou_sozinho := ""
var _fps_label: Label
var _fps_tempo := 0.0


## O Logger em si. Só guarda; não escreve nem imprime nada (imprimir aqui voltaria para cá).
class Escuta extends Logger:
	var trava := Mutex.new()
	## chave "arquivo:linha:texto" -> {tipo, texto, onde, funcao, vezes, primeira, pilha}
	var erros := {}
	var ordem: Array = []
	var console: Array = []
	var novos := 0
	var avisos := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		var texto := rationale if rationale != "" else code
		if file.begins_with("servers/rendering/dummy/"):
			return  # só existe rodando sem tela (testes): o renderizador falso reclama de materiais
		var pilha := ""
		var onde := "%s:%d" % [file, line]
		for bt in script_backtraces:
			if bt != null and not bt.is_empty():
				if pilha == "":
					# erros vindos de push_error apontam para o C++: o lugar útil é o script que chamou
					onde = "%s:%d" % [bt.get_frame_file(0), bt.get_frame_line(0)]
				pilha += bt.format(4, 2)
		var chave := "%s:%s" % [onde, texto]
		trava.lock()
		if error_type == 1:
			avisos += 1
		if erros.has(chave):
			erros[chave]["vezes"] += 1
		elif erros.size() < MAX_ERROS_DISTINTOS:
			erros[chave] = {"tipo": error_type, "texto": texto, "codigo": code, "onde": onde, "funcao": function,
				"vezes": 1, "primeira": Time.get_time_string_from_system(), "pilha": pilha}
			ordem.append(chave)
			if error_type != 1:
				novos += 1
		trava.unlock()

	func _log_message(message: String, error: bool) -> void:
		trava.lock()
		console.append(("[erro] " if error else "") + message.strip_edges(false, true))
		if console.size() > LINHAS_CONSOLE:
			console.pop_front()
		trava.unlock()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(PASTA)
	_verificar_sessao_anterior()
	var f := FileAccess.open(MARCA_ABERTA, FileAccess.WRITE)
	if f != null:
		f.store_string(Time.get_datetime_string_from_system())
	_logger = Escuta.new()
	OS.add_logger(_logger)
	_montar_fps()
	envio = preload("res://scripts/envio_erros.gd").new()
	envio.name = "EnvioErros"
	envio.situacao = _situacao
	add_child.call_deferred(envio)  # depois do Save, que guarda o nome do personagem


func _exit_tree() -> void:
	# saída normal (Sair do jogo, fechar a janela): a próxima abertura não acusa queda
	if _logger != null:
		_escrever_se_preciso(true)
		OS.remove_logger(_logger)
	DirAccess.remove_absolute(MARCA_ABERTA)


func _process(delta: float) -> void:
	_espera -= delta
	if _espera <= 0.0:
		_espera = 1.0
		_escrever_se_preciso(false)
		if _fechou_sozinho != "" and avisar.is_valid():
			avisar.call("A última sessão fechou sem querer. O log dela foi salvo em Opções > Relatório de erros.")
			_fechou_sozinho = ""
	if _fps_label != null and _fps_label.visible:
		_fps_tempo -= delta
		if _fps_tempo <= 0.0:
			_fps_tempo = 0.5
			_fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F8:
		get_viewport().set_input_as_handled()
		salvar_agora()


# ---------------------------------------------------------------- consultas (menu)

## Erros (não avisos) registrados nesta sessão.
func erros_na_sessao() -> int:
	if _logger == null:
		return 0
	_logger.trava.lock()
	var n := 0
	for k in _logger.ordem:
		if int(_logger.erros[k]["tipo"]) != 1:
			n += 1
	_logger.trava.unlock()
	return n


func pasta_no_disco() -> String:
	return ProjectSettings.globalize_path(PASTA)


func abrir_pasta() -> void:
	OS.shell_open(pasta_no_disco())


## Quantos relatórios há na pasta.
func arquivos() -> PackedStringArray:
	var lista := PackedStringArray()
	for nome in DirAccess.get_files_at(PASTA):
		if not nome.begins_with("."):
			lista.append(nome)
	lista.sort()
	return lista


## Salva agora um relatório completo (mesmo sem erro) e um print da tela ao lado. Devolve o caminho.
func salvar_agora() -> String:
	var base := "%s/relato_%s" % [PASTA, _carimbo()]
	_gravar(base + ".txt", "Relatório salvo pelo jogador (F8 ou Opções).")
	if DisplayServer.get_name() != "headless":
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(base + ".png")
	_limpar_antigos()
	if avisar.is_valid():
		avisar.call("Relatório salvo em %s" % ProjectSettings.globalize_path(base + ".txt"))
	return base + ".txt"


# ---------------------------------------------------------------- escrita

func _escrever_se_preciso(saindo: bool) -> void:
	if _logger == null:
		return
	_logger.trava.lock()
	var novos := _logger.novos
	_logger.novos = 0
	_logger.trava.unlock()
	if novos <= 0 and not (saindo and _arquivo != ""):
		return
	if _arquivo == "":
		_arquivo = "%s/erros_%s.txt" % [PASTA, _carimbo()]
		_limpar_antigos()
	_gravar(_arquivo, "Erros registrados automaticamente durante a sessão.")
	if novos > 0 and not _aviso_dado and avisar.is_valid():
		_aviso_dado = true
		avisar.call("Um erro foi registrado no relatório (F8 salva um relato com print).")


func _gravar(caminho: String, titulo: String) -> void:
	var t := PackedStringArray()
	t.append("Vaurel: The Last Bell - relatório de erros")
	t.append(titulo)
	t.append("Gerado em: %s" % Time.get_datetime_string_from_system(false, true))
	t.append("")
	t.append("== Máquina ==")
	for linha in _maquina():
		t.append(linha)
	t.append("")
	t.append("== Partida ==")
	var estado := "(fora da partida)"
	if estado_do_jogo.is_valid():
		estado = String(estado_do_jogo.call())
	t.append(estado)
	t.append("")
	_logger.trava.lock()
	var ordem: Array = _logger.ordem.duplicate()
	var erros: Dictionary = _logger.erros.duplicate(true)
	var console: Array = _logger.console.duplicate()
	var avisos := _logger.avisos
	_logger.trava.unlock()
	var n_erros := 0
	for k in ordem:
		if int(erros[k]["tipo"]) != 1:
			n_erros += 1
	t.append("== Erros (%d distintos, %d avisos) ==" % [n_erros, avisos])
	if ordem.is_empty():
		t.append("Nenhum erro nesta sessão.")
	for k in ordem:
		var e: Dictionary = erros[k]
		t.append("[%s] %s  (%s, %dx desde %s)" % [TIPOS[clampi(int(e["tipo"]), 0, 3)], e["texto"], e["onde"], int(e["vezes"]), e["primeira"]])
		if String(e["funcao"]) != "":
			t.append("    em %s()" % e["funcao"])
		if String(e["codigo"]) != "" and e["codigo"] != e["texto"]:
			t.append("    condição: %s" % e["codigo"])
		if String(e["pilha"]) != "":
			for l in String(e["pilha"]).split("\n", false):
				t.append("    " + l)
	t.append("")
	t.append("== Últimas linhas do console ==")
	for l in console:
		t.append(String(l))
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(t) + "\n")


## O que vai de contexto no envio pela internet.
func _situacao() -> Dictionary:
	var estado := "(fora da partida)"
	if estado_do_jogo.is_valid():
		estado = String(estado_do_jogo.call())
	return {"estado": estado, "qualidade": preload("res://scripts/qualidade.gd").nome(), "fps": Engine.get_frames_per_second()}


func _maquina() -> PackedStringArray:
	var m := PackedStringArray()
	var v := Engine.get_version_info()
	m.append("Godot %s" % v.get("string", "?"))
	var exe := OS.get_executable_path()
	if FileAccess.file_exists(exe):
		m.append("Build de %s" % Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(exe), true))
	m.append("Sistema: %s %s" % [OS.get_name(), OS.get_version()])
	m.append("Processador: %s (%d núcleos)" % [OS.get_processor_name(), OS.get_processor_count()])
	m.append("Placa de vídeo: %s (%s), driver %s" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor(), " ".join(OS.get_video_adapter_driver_info())])
	m.append("Renderizador: %s" % RenderingServer.get_current_rendering_method())
	var mem := OS.get_memory_info()
	if mem.has("physical") and int(mem["physical"]) > 0:
		m.append("Memória: %.1f GB" % (float(mem["physical"]) / 1073741824.0))
	if DisplayServer.get_name() != "headless":
		m.append("Janela: %s (%s)" % [str(DisplayServer.window_get_size()), "tela cheia" if bool(Game.settings.get("tela_cheia", false)) else "janela"])
	m.append("Qualidade gráfica: %s · limite de FPS: %s · FPS agora: %d" % [preload("res://scripts/qualidade.gd").nome(), str(Game.settings.get("fps_max", 0)), Engine.get_frames_per_second()])
	return m


func _carimbo() -> String:
	return Time.get_datetime_string_from_system().replace(":", "-").replace("T", "_")


func _limpar_antigos() -> void:
	var lista := arquivos()
	var sobra := lista.size() - MAX_ARQUIVOS
	for i in maxi(sobra, 0):
		DirAccess.remove_absolute("%s/%s" % [PASTA, lista[i]])


## A marca de sessão aberta sobrou da última vez: a sessão não fechou pela saída normal.
## Copia o log mais novo que a Godot guardou (o godot.log atual já é desta sessão).
func _verificar_sessao_anterior() -> void:
	if not FileAccess.file_exists(MARCA_ABERTA):
		return
	var logs := "user://logs"
	var melhor := ""
	var melhor_t := 0
	for nome in DirAccess.get_files_at(logs):
		if nome == "godot.log" or not nome.ends_with(".log"):
			continue
		var t := FileAccess.get_modified_time("%s/%s" % [logs, nome])
		if t > melhor_t:
			melhor_t = t
			melhor = nome
	if melhor == "":
		return
	var destino := "%s/fechou_sozinho_%s.log" % [PASTA, _carimbo()]
	DirAccess.copy_absolute("%s/%s" % [logs, melhor], destino)
	_fechou_sozinho = destino
	_limpar_antigos()


# ---------------------------------------------------------------- contador de FPS (Opções > Gráficos)

func _montar_fps() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 120
	add_child(camada)
	_fps_label = Label.new()
	_fps_label.position = Vector2(8, 4)
	_fps_label.add_theme_font_size_override("font_size", 15)
	_fps_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.75))
	_fps_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_fps_label.add_theme_constant_override("outline_size", 4)
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_fps_label)
	mostrar_fps(bool(Game.settings.get("mostrar_fps", false)))


func mostrar_fps(sim: bool) -> void:
	if _fps_label != null:
		_fps_label.visible = sim
		_fps_tempo = 0.0
