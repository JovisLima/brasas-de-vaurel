## Trilha sonora: troca de música com transição suave (dia, noite, vila e o tema de cada colosso).
## O main diz qual faixa quer a cada quadro com querer(); faixas em assets/musica (CC0, ver CREDITOS.md).
extends Node

const PASTA := "res://assets/musica/"
## Volume base da música em relação aos efeitos (dB).
const BASE_DB := -7.0
const SILENCIO_DB := -80.0
## Segundos de transição entre faixas.
const TRANSICAO := 2.5

var faixa := ""
var _tocando: AudioStreamPlayer
var _saindo: AudioStreamPlayer
var _cache := {}
var _abafado := false
var _filtro: AudioEffectLowPassFilter


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Musica") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Musica")
		AudioServer.set_bus_send(i, "Master")
		_filtro = AudioEffectLowPassFilter.new()
		_filtro.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(i, _filtro)
	for k in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Musica"
		p.volume_db = SILENCIO_DB
		add_child(p)
	_tocando = get_child(0)
	_saindo = get_child(1)
	Game.apply_settings()


func _carregar(nome: String) -> AudioStream:
	if not _cache.has(nome):
		var caminho := PASTA + nome + ".ogg"
		var s: AudioStream = load(caminho) if ResourceLoader.exists(caminho) else null
		if s is AudioStreamOggVorbis:
			s.loop = true
		_cache[nome] = s
	return _cache[nome]


## Pede uma faixa ("" = silêncio). Repetir o mesmo pedido não faz nada.
func querer(nome: String) -> void:
	if nome == faixa:
		return
	faixa = nome
	# a faixa atual vira a que está saindo; a nova entra do zero
	var velho := _tocando
	_tocando = _saindo
	_saindo = velho
	_tocando.stop()
	_tocando.volume_db = SILENCIO_DB
	if nome != "":
		var s := _carregar(nome)
		if s != null:
			_tocando.stream = s
			_tocando.play()


## O Silêncio abafa a música (filtro passa-baixa) enquanto está vivo.
func abafar(sim: bool) -> void:
	_abafado = sim


func _process(delta: float) -> void:
	var passo := delta * (-SILENCIO_DB) / TRANSICAO
	if _tocando.playing:
		_tocando.volume_db = move_toward(_tocando.volume_db, BASE_DB, passo)
	if _saindo.playing:
		_saindo.volume_db = move_toward(_saindo.volume_db, SILENCIO_DB, passo)
		if _saindo.volume_db <= SILENCIO_DB + 0.1:
			_saindo.stop()
	if _filtro != null:
		var alvo := 600.0 if _abafado else 20000.0
		_filtro.cutoff_hz = lerpf(_filtro.cutoff_hz, alvo, clampf(delta * 2.0, 0.0, 1.0))
