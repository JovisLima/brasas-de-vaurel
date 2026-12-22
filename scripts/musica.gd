## Trilha sonora: troca de música com transição suave (dia, noite, vila e o tema de cada colosso).
## O main diz qual faixa quer a cada quadro com querer(); faixas em assets/musica (CC0, ver CREDITOS.md).
## No tema do colosso, `intensidade` (0 a 1, posta pela paisagem_sonora.gd) diz o quão perto ele está:
## longe, o tema soa baixo e abafado; perto, ele sobe e os tambores de guerra entram por baixo.
extends Node

const PASTA := "res://assets/musica/"
## Volume base da música em relação aos efeitos (dB).
const BASE_DB := -7.0
const SILENCIO_DB := -80.0
## Correção de cada faixa (dB) para todas soarem na mesma altura, em -16 LUFS. As gravações vêm de autores
## diferentes e iam de -23,4 (dia) a -6,9 (Arauto). Faixa nova: medir com
## `ffmpeg -i faixa.ogg -af ebur128 -f null -` e pôr aqui -16 menos o valor de "I".
const GANHO := {
	"vila": -3.1, "dia": 7.4, "noite": -0.4, "tambores": -2.2,
	"colosso_carapacu": -5.7, "colosso_tecelao": -3.2, "colosso_eco": -3.2,
	"colosso_mae_lodo": 1.1, "colosso_arauto": -9.1, "colosso_silencio": 3.5,
}
## Segundos de transição entre faixas.
const TRANSICAO := 2.5
## Tema do colosso: volume (dB, somado ao BASE_DB) e corte dos agudos (Hz) com ele longe e perto.
const COLOSSO_DB := Vector2(-9.0, 2.0)
const COLOSSO_CORTE := Vector2(1400.0, 20000.0)
## Tambores: entram a partir desta intensidade e chegam a este volume (dB, somado ao BASE_DB).
const TAMBORES_DE := 0.35
const TAMBORES_DB := 1.0

## 0 = colosso longe, 1 = colosso no Sino ou em cima de você. Só vale no tema de colosso.
var intensidade := 0.0

var faixa := ""
var _tocando: AudioStreamPlayer
var _saindo: AudioStreamPlayer
var _cache := {}
var _abafado := false
var _filtro: AudioEffectLowPassFilter
var _tambores: AudioStreamPlayer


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
	_tambores = AudioStreamPlayer.new()
	_tambores.bus = "Musica"
	_tambores.volume_db = SILENCIO_DB
	add_child(_tambores)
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


func de_colosso() -> bool:
	return faixa.begins_with("colosso_")


## Volume que a faixa atual quer agora (dB).
func volume_alvo() -> float:
	if de_colosso():
		return BASE_DB + lerpf(COLOSSO_DB.x, COLOSSO_DB.y, intensidade)
	return BASE_DB


## Volume que os tambores querem agora (dB); SILENCIO_DB = desligados.
func tambores_alvo() -> float:
	if not de_colosso() or intensidade <= TAMBORES_DE:
		return SILENCIO_DB
	var k := (intensidade - TAMBORES_DE) / (1.0 - TAMBORES_DE)
	return lerpf(-30.0, BASE_DB + TAMBORES_DB, sqrt(k))


func _process(delta: float) -> void:
	var passo := delta * (-SILENCIO_DB) / TRANSICAO
	if _tocando.playing:
		_tocando.volume_db = move_toward(_tocando.volume_db, volume_alvo() + float(GANHO.get(faixa, 0.0)), passo)
	var tb := tambores_alvo()
	if tb > SILENCIO_DB and not _tambores.playing:
		var s := _carregar("tambores")
		if s != null:
			_tambores.stream = s
			_tambores.volume_db = SILENCIO_DB
			_tambores.play()
	if tb > SILENCIO_DB:
		tb += float(GANHO["tambores"])
	if _tambores.playing:
		_tambores.volume_db = move_toward(_tambores.volume_db, tb, delta * 20.0)
		if tb <= SILENCIO_DB and _tambores.volume_db <= SILENCIO_DB + 0.1:
			_tambores.stop()
	if _saindo.playing:
		_saindo.volume_db = move_toward(_saindo.volume_db, SILENCIO_DB, passo)
		if _saindo.volume_db <= SILENCIO_DB + 0.1:
			_saindo.stop()
	if _filtro != null:
		var alvo := 600.0 if _abafado else (lerpf(COLOSSO_CORTE.x, COLOSSO_CORTE.y, intensidade * intensidade) if de_colosso() else 20000.0)
		_filtro.cutoff_hz = lerpf(_filtro.cutoff_hz, alvo, clampf(delta * 2.0, 0.0, 1.0))
