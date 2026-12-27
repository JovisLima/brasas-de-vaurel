## Som de fundo do mundo: a vila de dia, pássaros no Bosque e na Campina, vento lá fora (mais forte
## na Geleira, à noite e na nevasca) e grilos à noite. Cada camada sobe e desce devagar conforme
## onde o jogador está. Também toca o martelo do Ivo de vez em quando. Cada um ouve o seu.
extends Node

const Util = preload("res://scripts/util.gd")

const CAMADAS := ["amb_vila", "amb_passaros", "amb_vento", "amb_grilos", "amb_chuva", "amb_fogo", "amb_fervura"]
## Volume máximo de cada camada (dB).
const TOPO := {"amb_vila": -6.0, "amb_passaros": -9.0, "amb_vento": -8.0, "amb_grilos": -10.0, "amb_chuva": -9.0, "amb_fogo": -7.0, "amb_fervura": -9.0}

var main
var _tocadores := {}
## Volume atual de cada camada (0 a 1).
var _nivel := {}
var _martelo := 3.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for nome in CAMADAS:
		var caminho := "res://assets/sons/%s.ogg" % nome
		if not ResourceLoader.exists(caminho):
			continue
		var st = load(caminho)
		if "loop" in st:
			st.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = st
		p.volume_db = -80.0
		add_child(p)
		_tocadores[nome] = p
		_nivel[nome] = 0.0


## Quanto de cada camada deveria soar agora (0 a 1).
func alvos() -> Dictionary:
	var a := {"amb_vila": 0.0, "amb_passaros": 0.0, "amb_vento": 0.0, "amb_grilos": 0.0, "amb_chuva": 0.0, "amb_fogo": 0.0, "amb_fervura": 0.0}
	if main == null or main.player == null:
		return a
	if main.cenas != null and main.cenas.em_historia():
		return a  # a cinemática de abertura já traz os próprios sons
	var pos: Vector3 = main.player.global_position
	if main.masmorra != null and main.masmorra.dentro(pos):
		a["amb_vento"] = 0.25
		return a
	var noite: bool = main.is_night
	var dv := Util.flat_dist(pos, Vector3.ZERO)
	var na_vila := clampf((main.MURO_RAIO + 10.0 - dv) / 14.0, 0.0, 1.0)
	var pl = main.plateau_at(pos)
	var bioma: String = String(pl.get("bioma", "")) if pl != null else ""
	a["amb_vila"] = na_vila * (0.25 if noite else 1.0)
	if not noite and bioma in ["bosque", "campina", "charco"]:
		a["amb_passaros"] = 1.0 - na_vila * 0.6
	var vento := 0.35 + 0.5 * (1.0 - na_vila)
	if bioma == "gelo" or bioma == "canion":
		vento += 0.3
	if noite:
		vento += 0.15
	if main.tempo != null and main.tempo.atual in ["nevasca", "vendaval"]:
		vento += 0.5
	a["amb_vento"] = clampf(vento, 0.0, 1.0)
	if main.clima != null:
		a["amb_chuva"] = main.clima.chuva
		a["amb_passaros"] *= 1.0 - main.clima.chuva
		if main.clima.fervura > 0.05:
			a["amb_fogo"] = main.incendios.forca() * _perto_do_fogo(pos)
			a["amb_fervura"] = main.clima.fervura * (1.0 - clampf((-main.relevo.dist_costa(pos) - 6.0) / 26.0, 0.0, 1.0))
	if noite:
		a["amb_grilos"] = 0.4 + 0.6 * na_vila
	return a


## 1 encostado no foco mais perto, 0 a 24 m dele.
func _perto_do_fogo(pos: Vector3) -> float:
	var d := INF
	for q in main.incendios.mato + main.incendios.vila:
		d = minf(d, Util.flat_dist(pos, q["pos"]) - float(q["raio"]))
	return 1.0 - clampf(d / 24.0, 0.0, 1.0)


func _process(delta: float) -> void:
	var alvo := alvos()
	for nome in _tocadores:
		var p: AudioStreamPlayer = _tocadores[nome]
		_nivel[nome] = move_toward(float(_nivel[nome]), float(alvo.get(nome, 0.0)), delta * 0.35)
		var n: float = _nivel[nome]
		if n <= 0.01:
			if p.playing:
				p.stop()
			continue
		if not p.playing:
			p.play(randf() * maxf(p.stream.get_length() - 1.0, 0.0))
		p.volume_db = float(TOPO[nome]) + linear_to_db(n)
	_forja(delta)


## De dia, o Ivo bate o malho na bigorna.
func _forja(delta: float) -> void:
	_martelo -= delta
	if _martelo > 0.0 or main == null or main.ivo == null or main.is_night:
		return
	_martelo = randf_range(2.5, 5.0)
	if main.defesa != null and (main.defesa.em_combate() or main.abrigo.cuida(main.ivo)):
		return
	if Util.flat_dist(main.player.global_position, main.ivo.global_position) < 25.0:
		for i in 2:
			get_tree().create_timer(0.45 * i).timeout.connect(func(): Fx.play_em("forja", main.ivo.global_position + Vector3(0, 1, 0), -8.0, 0.05))
