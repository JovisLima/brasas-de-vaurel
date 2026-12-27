## Seta da Pipa: aponta no mundo e no minimapa o que o tutorial ou a etapa da temporada guiada pede agora.
## Só visual e só para este jogador. Quem escolhe o alvo é tutorial.alvo() e temporada_guiada.alvo().
extends Node3D

const Util = preload("res://scripts/util.gd")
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
	# cor chapada (sem luz nem brilho, que de dia estourava em branco), com um contorno escuro por fora
	for parte in [[0.46, 0.8, Color(0.16, 0.07, 0.02), BaseMaterial3D.CULL_FRONT], [0.36, 0.62, COR, BaseMaterial3D.CULL_BACK]]:
		var cone := MeshInstance3D.new()
		cone.mesh = Util.cyl(parte[0], 0.0, parte[1], 12)
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = parte[2]
		mat.cull_mode = parte[3]
		cone.material_override = mat
		cone.position.y = 0.4
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cone)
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
	if alvo == null or not is_instance_valid(alvo) or main.camera_cena or main.camera_palco or main.camera_foto:
		visible = false
		return
	visible = Util.flat_dist(alvo.global_position, main.player.global_position) > PERTO
	global_position = alvo.global_position + Vector3(0, _altura() + 0.18 * sin(_t * 4.0), 0)
	rotation.y = _t * 1.5


## Chamado pelo minimapa.
func desenhar(mm) -> void:
	if alvo != null and is_instance_valid(alvo) and not mm.inteiro():
		mm.icone("aqui", alvo.global_position, true, true, Color.WHITE, 0.85)
