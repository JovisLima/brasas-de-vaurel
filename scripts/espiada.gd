## Clique num ícone da janela de melhorias (ou, no controle, segurar o botão que mostra os detalhes): a câmera vai até o
## lugar do que pode melhorar, para um pouco ali e volta para o personagem. Clicar de novo no mesmo ícone leva ao próximo
## igual (o outro portão, a outra torre). Só mexe na câmera deste computador: no coop ninguém mais vê.
## O personagem fica parado enquanto isso. Andar traz a câmera de volta depressa; atacar, rolar, usar habilidade ou levar
## dano traz na hora, porque a mira é pelo que está na tela.
extends Node

const Util = preload("res://scripts/util.gd")

## Segundos parada no lugar, depois de chegar.
const FICA_S := 2.5
## Duração da ida e da volta: uma parte fixa e uma pela distância (m/s), até um máximo.
const VOO_S := 0.45
const VOO_VEL := 90.0
const VOO_MAX_S := 1.8
## Volta de quem começou a andar.
const PRESSA_S := 0.3
## Quanto o caminho sobe no meio, em fração da distância: por cima dos morros.
const ARCO := 0.12
## Controle: quanto segurar para ir, e de quanto em quanto tempo passa ao próximo igual se continuar segurando.
const SEGURAR_S := 0.45
const SEGURAR_OUTRO_S := 2.2
## Ações que trazem a câmera na hora.
const CORTAM := ["attack", "ataque_pesado", "dash", "skill", "skill2", "arma_especial", "arma_suprema", "acorde", "interact", "melhorar",
	"frasco", "trocar_arma", "montar", "build_wall", "build_tower", "build_trap", "retorno", "pause", "ui_cancel"]

var main
var ativa := false
## O ícone de onde veio e qual dos lugares dele está na tela.
var id := ""
var indice := 0

var _lugares: Array = []
var _de := Vector3.ZERO
var _t := 0.0
var _dura := 0.0
var _voltando := false
## Quem clicou andando fica parado; só um novo comando de andar traz a câmera.
var _soltou := false
var _vida := 0.0
var _segura := 0.0
var _foi_segurando := false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and _pode():
		var e: Dictionary = main.hud.janela_melhorias.no_mouse()
		if not e.is_empty():
			# este clique é do ícone: não vira golpe nem desmonta
			get_viewport().set_input_as_handled()
			main.player.ignorar_toque()
			abrir(e)
			return
	if ativa and CORTAM.any(func(a): return event.is_action_pressed(a)):
		cortar()


func _pode() -> bool:
	return main.state == "playing" and main.player != null and not main.player.dead and main.hud.visible and main._sem_telas() \
		and not main.camera_cena and not main.camera_foto and not main.doma.ativa() and not get_tree().paused


## Vai ao lugar do item, ou ao próximo dele se já estava ali. O da árvore não fica em lugar nenhum: abre a árvore.
func abrir(e: Dictionary) -> void:
	if e["id"] == "arvore":
		cortar()
		main.progressao.abrir_arvore()
		return
	var lugares: Array = (e.get("onde", []) as Array).filter(_existe)
	if lugares.is_empty():
		return
	var p: Vector3 = main.player.global_position
	if p.y < main.altura(p) - 4.0:
		main.hud.toast("Daqui de dentro não dá para ver esse lugar.")
		return
	if ativa and id == e["id"]:
		# a ordem é a do primeiro clique, mesmo que a lista tenha sido refeita
		_lugares = _lugares.filter(_existe) + lugares.filter(func(l): return not l in _lugares)
		indice = (indice + 1) % _lugares.size()
	else:
		lugares.sort_custom(func(a, b): return Util.flat_dist(_pos(a), p) < Util.flat_dist(_pos(b), p))
		_lugares = lugares
		indice = 0
	_de = main.foco_da_camera()
	id = e["id"]
	ativa = true
	_voltando = false
	_soltou = false
	_vida = main.player.health
	_partir(_pos(_lugares[indice]))


func _partir(para: Vector3) -> void:
	_t = 0.0
	_dura = minf(VOO_S + _de.distance_to(para) / VOO_VEL, VOO_MAX_S)


static func _existe(l) -> bool:
	return l is Vector3 or is_instance_valid(l)


static func _pos(l) -> Vector3:
	return l if l is Vector3 else l.global_position


func _voltar(dura := 0.0) -> void:
	_de = main.foco_da_camera()
	_voltando = true
	_partir(main.player.global_position)
	if dura > 0.0:
		_dura = dura


## A câmera volta ao personagem neste quadro.
func cortar() -> void:
	if not ativa:
		return
	ativa = false
	main.camera_no_jogador()


## Olhando o lugar: o personagem não anda.
func prende() -> bool:
	return ativa and not _voltando


## O ponto do chão que a câmera acompanha neste quadro. Chamado por main._update_camera enquanto `ativa`.
func ponto(delta: float) -> Vector3:
	var p = main.player
	if p.dead or p.health < _vida - 0.01 or not _pode():
		cortar()
		return p.global_position
	_vida = p.health
	var andar := Input.get_vector("move_left", "move_right", "move_up", "move_down").length()
	if andar < 0.2:
		_soltou = true
	elif _soltou and not _voltando:
		_voltar(PRESSA_S)
	_t += delta
	if not _voltando and (_t >= _dura + FICA_S or not _existe(_lugares[indice])):
		_voltar()
	var alvo: Vector3 = p.global_position if _voltando else _pos(_lugares[indice])
	var f := clampf(_t / _dura, 0.0, 1.0)
	if _voltando and f >= 1.0:
		ativa = false
		return alvo
	var s := f * f * (3.0 - 2.0 * f)
	return _de.lerp(alvo, s) + Vector3(0, sin(PI * s) * _de.distance_to(alvo) * ARCO, 0)


func _process(delta: float) -> void:
	var j = main.hud.janela_melhorias
	if not Game.usando_controle or not Input.is_action_pressed(j.acao) or not _pode():
		_segura = 0.0
		_foi_segurando = false
		return
	_segura += delta
	if _segura >= (SEGURAR_OUTRO_S if _foi_segurando else SEGURAR_S):
		_segura = 0.0
		_foi_segurando = true
		var e: Dictionary = j.escolhido()
		if not e.is_empty():
			j.segurar_detalhes()
			main.hud.limpa.acordar(j.acao, j.Detalhe.CONTROLE_S)
			abrir(e)
