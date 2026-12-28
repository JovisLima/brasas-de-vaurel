## Seta da Pipa: aponta no mundo e no minimapa o que o tutorial ou a etapa da temporada guiada pede agora.
## Só visual e só para este jogador. Quem escolhe o alvo é tutorial.alvo() e temporada_guiada.alvo().
extends Node3D

const Util = preload("res://scripts/util.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const COR := Color(1.0, 0.5, 0.1)
## Altura da ponta da seta acima do alvo: a padrão e a das coisas altas (por grupo ou nó).
const ALTO := 2.3
## De perto a seta some para não cobrir o alvo nem o aviso do E.
const PERTO := 1.6
const INTERVALO := 0.3

var main
var alvo: Node3D = null
var _tempo := 0.0
var _t := 0.0


func _ready() -> void:
	# divisas de luz que descem para o alvo, com a tinta escura por fora: lê de dia e de noite sem estourar
	Festa.sinal(self, 0.4, 1.35, COR)
	visible = false


func _escolher() -> Node3D:
	if main.state != "playing" or main.player == null or main.player.dead:
		return null
	var n = main.tutorial.alvo() if main.tutorial.ativo() else (null if main.preparo or main.is_night or main.vila_sob_ataque() else main.guiada.alvo())
	return n if n != null and is_instance_valid(n) else null


func _altura() -> float:
	if alvo == main.bell:
		return 5.2
	if alvo.is_in_group("portoes"):
		return 8.6
	if alvo.is_in_group("recursos"):
		return 3.4
	if main.coleta_chao.eh_estacao(alvo):
		return 1.1
	return ALTO + 0.5


func _process(delta: float) -> void:
	_t += delta
	_tempo -= delta
	if _tempo <= 0.0:
		_tempo = INTERVALO
		alvo = _escolher()
	if alvo == null or not is_instance_valid(alvo) or main.camera_cena or main.camera_foto:
		visible = false
		return
	visible = Util.flat_dist(alvo.global_position, main.player.global_position) > PERTO
	global_position = alvo.global_position + Vector3(0, _altura() + 0.1 * sin(_t * 2.4), 0)


## Chamado pelo minimapa.
func desenhar(mm) -> void:
	if alvo != null and is_instance_valid(alvo) and not mm.inteiro():
		mm.icone("aqui", alvo.global_position, true, true, Color.WHITE, 0.85)
