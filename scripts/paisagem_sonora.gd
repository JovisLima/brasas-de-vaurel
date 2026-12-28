## Paisagem sonora da partida (roda em todo computador, anfitrião e convidados, sem nada pela rede):
## - o Sino-Brasa avisa que a noite vem (uma badalada) e toca três vezes quando ela chega;
## - a música do colosso sobe conforme ele se aproxima do Sino ou de você (tambores de guerra entram por baixo);
## - o som dos passos depende do chão (piso()) e o do acerto depende de quem apanhou (acerto()).
## Sons CC0: ver assets/sons/CREDITOS.md e assets/musica/CREDITOS.md.
extends Node

const Util = preload("res://scripts/util.gd")
const RelevoScript = preload("res://scripts/relevo.gd")

## Segundos antes do anoitecer em que o sino dá a badalada de aviso.
const AVISO_NOITE := 15.0
## Intervalo entre as badaladas do anoitecer.
const ENTRE_BADALADAS := 1.9
## Distância (m) do colosso ao Sino em que a música ainda está baixinha / já está no máximo.
const COLOSSO_LONGE := 240.0
const COLOSSO_PERTO := 35.0
## Distância (m) do colosso ao jogador em que a música começa a subir / chega ao máximo.
const ENCONTRO_LONGE := 70.0
const ENCONTRO_PERTO := 14.0

## Chão -> som de passo. Biomas que não estão aqui soam como terra.
const PISO_BIOMA := {
	"bosque": "passo_folhas", "campina": "passo_terra", "pedreira": "passo_pedra", "canion": "passo_pedra",
	"salinas": "passo_areia", "gelo": "passo_neve", "cinzas": "passo_cascalho", "charco": "passo_lama",
}
const PISO_CLIMA := {"neve": "passo_neve", "gelo": "passo_pedra", "poca": "passo_agua", "lama": "passo_lama", "queimado": "passo_cascalho"}
## Volume extra de cada piso (alguns arquivos são mais baixos ou mais cheios que outros).
const PISO_VOLUME := {"passo_agua": -2.0, "passo_lama": 1.0, "passo_cascalho": 2.0, "passo_madeira": -1.0}
## Inimigos de casca grossa: o acerto neles soa pesado.
const PESADOS := ["bruto", "bruto_elite", "eco", "vulto"]

var main
var _era_noite := false
var _avisou := false
var _badaladas: Array = []
var _intensidade := 0.0
## Para os testes: quantas badaladas tocaram nesta partida.
var badaladas_tocadas := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if main == null or not is_instance_valid(main):
		return
	_sino(delta)
	_musica(delta)


# ---------------------------------------------------------------- sino do anoitecer

func _sino(delta: float) -> void:
	var jogando: bool = main.state == "playing" and not main.preparo
	var noite: bool = main.is_night
	if jogando:
		if not noite:
			if not _avisou and main.phase_left <= AVISO_NOITE and main.phase_left > 0.5:
				_avisou = true
				_badaladas = [0.0]
		elif not _era_noite:
			_badaladas = [0.0, ENTRE_BADALADAS, ENTRE_BADALADAS * 2.0]
	if not noite:
		if _era_noite or main.phase_left > AVISO_NOITE + 1.0:
			_avisou = false
	_era_noite = noite
	if _badaladas.is_empty():
		return
	for i in _badaladas.size():
		_badaladas[i] = float(_badaladas[i]) - delta
	while not _badaladas.is_empty() and float(_badaladas[0]) <= 0.0:
		_badaladas.pop_front()
		badalar()


## Uma badalada grave do Sino-Brasa. Longe da vila soa mais baixa, mas sempre se ouve.
func badalar() -> void:
	badaladas_tocadas += 1
	var vol := 2.0
	var p = main.player if "player" in main else null
	if p != null and is_instance_valid(p):
		var d := Util.flat_dist(p.global_position, Vector3.ZERO)
		vol = lerpf(2.0, -12.0, clampf(d / 300.0, 0.0, 1.0))
	Fx.play("sino_gongo", vol, 0.0, 0.5)
	Fx.play("noite", vol - 10.0, 0.0, 1.0)


# ---------------------------------------------------------------- música do colosso

## 0 = colosso longe de tudo, 1 = colosso no Sino ou em cima de você.
func intensidade_alvo() -> float:
	var c = main.colosso_da_vez()
	if c == null or main.state != "playing":
		return 0.0
	var cp: Vector3 = c.global_position
	var perto_sino := 1.0 - clampf((Util.flat_dist(cp, Vector3.ZERO) - COLOSSO_PERTO) / (COLOSSO_LONGE - COLOSSO_PERTO), 0.0, 1.0)
	var perto_eu := 0.0
	var p = main.player
	if p != null and is_instance_valid(p) and not p.dead:
		perto_eu = 1.0 - clampf((Util.flat_dist(cp, p.global_position) - ENCONTRO_PERTO) / (ENCONTRO_LONGE - ENCONTRO_PERTO), 0.0, 1.0)
	return maxf(perto_sino, perto_eu)


func _musica(delta: float) -> void:
	var alvo := intensidade_alvo()
	# sobe mais depressa do que desce, para o susto chegar na hora
	var vel := 0.6 if alvo > _intensidade else 0.15
	_intensidade = move_toward(_intensidade, alvo, delta * vel)
	Musica.intensidade = _intensidade


# ---------------------------------------------------------------- passos e acertos

## Qual som de passo vale para este ponto do mapa.
static func piso(m, pos: Vector3) -> String:
	if m == null:
		return "passo_terra"
	# tablado do cais e convés da barca
	if m.get("travessia") != null and m.travessia.piso(pos) > pos.y - 0.6:
		return "passo_madeira"
	# neve, gelo, poças e leito seco do tempo do dia (clima_mapa.gd)
	var do_clima: String = m.clima.piso_em(pos) if m.get("clima") != null else ""
	if do_clima != "":
		return String(PISO_CLIMA[do_clima])
	if pos.y < RelevoScript.MAR_NIVEL + 0.8 or (m.has_method("em_lago") and m.em_lago(pos)):
		return "passo_agua"
	# acima do chão do mapa: balsa, ponte, deque ou passarela de madeira
	if m.has_method("altura") and pos.y - float(m.altura(pos)) > 0.6:
		return "passo_madeira"
	if Util.flat_dist(pos, Vector3.ZERO) <= float(m.MURO_RAIO):
		return "passo_terra"
	var pl = m.plateau_at(pos) if m.has_method("plateau_at") else null
	if pl == null:
		return "passo_terra"
	return String(PISO_BIOMA.get(String(pl.get("bioma", "")), "passo_terra"))


## Toca o passo do chão em `pos`: baixinho para quem anda, no mundo para os outros.
static func passo(m, pos: Vector3, remoto: bool) -> void:
	var som := piso(m, pos)
	var vol := float(PISO_VOLUME.get(som, 0.0))
	if remoto:
		Fx.play_em(som, pos, -6.0 + vol, 0.1)
	else:
		Fx.play(som, -13.0 + vol, 0.1)


## Camada do acerto: carne nos Enfumados comuns, pancada grossa nos brutos e colossos.
## O golpe carregado sempre soa pesado; o golpe que derruba ganha um baque grave a mais.
static func acerto(alvos: Array, forte: bool, pos: Vector3, remoto: bool) -> void:
	var pesado := forte
	var derrubou := false
	for t in alvos:
		if not is_instance_valid(t):
			derrubou = true
			continue
		if bool(t.get("is_colossus")) or String(t.get("kind")) in PESADOS:
			pesado = true
		if float(t.get("health")) <= 0.0:
			derrubou = true
	var som := "impacto_pesado" if pesado else "impacto_carne"
	if remoto:
		Fx.play_em(som, pos, -2.0, 0.12)
		return
	Fx.play(som, -8.0 if not forte else -4.0, 0.12)
	if derrubou:
		Fx.play("impacto_pesado", -4.0, 0.05, 0.7)
