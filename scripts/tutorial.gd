## Aula curta dos controles, com a Pipa Faísca, no começo do Dia 1 (logo depois da cinemática).
## Só ensina a mexer no personagem; machado, defesa, Sino e o resto ficam com a temporada guiada
## (temporada_guiada.gd), que espera a aula acabar. O relógio do Dia 1 também espera (segura_o_dia).
## Roda só para o jogador desta tela. Na primeira temporada a Pipa se oferece sozinha; depois dá para
## repetir falando com ela. Controle novo: uma linha em PASSOS, o texto em _texto e a checagem em _feito.
extends Node

const Util = preload("res://scripts/util.gd")

## [id, o que a Pipa diz ao cumprir]
const PASSOS := [
	["coletar", "Isso! O que você junta vai para a mochila, e o Ivo e a Nena usam direto dela."],
	["golpear", "Com um machado sai material a cada golpe. Já já o Ivo forja um para você."],
	["pesado", "Essa pancada é bem mais forte. Guarde para os inimigos grandes."],
	["rolar", "Role quando o inimigo se encolher para bater: ele erra."],
	["habilidade", "Pronto! Agora siga o objetivo no canto da tela: ele mostra uma coisa de cada vez."],
]
## O relógio do Dia 1 espera a aula por no máximo este tempo (segundos).
const ESPERA := 150.0

var main
## Passo atual (-1 = aula parada).
var passo := -1
var _base_material := 0
var _ha := 0.0


func ativo() -> bool:
	return passo >= 0


func comecar() -> void:
	passo = 0
	_ha = 0.0
	_iniciar_passo()


func parar() -> void:
	passo = -1
	main.hud.set_objetivo("")


func concluir() -> void:
	parar()
	Save.account["tutorial"] = true
	Save.save_account()


func segura_o_dia() -> bool:
	return ativo() and main.day == 1 and not main.is_night and _ha < ESPERA


## O texto do passo, com as teclas de verdade (trocadas nas Opções ou as do controle).
func _texto(id: String) -> String:
	# com os combos por arma (ação "ataque_pesado"), cada golpe tem o seu botão; sem ela, o clique também ataca
	var dois_golpes := InputMap.has_action("ataque_pesado")
	var atacar := Game.tecla("attack") if Game.usando_controle or dois_golpes else "%s ou clique" % Game.tecla("attack")
	match id:
		"coletar":
			var mover := "o analógico esquerdo" if Game.usando_controle else "%s %s %s %s" % [Game.tecla("move_up"), Game.tecla("move_left"), Game.tecla("move_down"), Game.tecla("move_right")]
			return "Ande com %s até um galho ou pedrinha e pegue com %s." % [mover, Game.tecla("interact")]
		"golpear":
			return "Golpeie uma árvore ou pedra com %s. De mãos nuas, 3 golpes dão 1 material." % atacar
		"pesado":
			if dois_golpes:
				return "Dê um ataque pesado com %s." % Game.tecla("ataque_pesado")
			return "Segure %s até brilhar e solte: é o golpe carregado." % atacar
		"rolar":
			return "Aperte %s para rolar e escapar dos golpes." % Game.tecla("dash")
	return "Use a habilidade do seu ofício com %s. Ela volta sozinha depois de um tempo." % Game.tecla("skill")


func texto_atual() -> String:
	if not ativo():
		return ""
	return "Pipa (%d/%d): %s" % [passo + 1, PASSOS.size(), _texto(PASSOS[passo][0])]


## Onde fica o que o passo pede (marca_guia.gd põe a seta em cima), ou null.
func alvo() -> Node3D:
	if not ativo():
		return null
	var pos: Vector3 = main.player.global_position
	match PASSOS[passo][0]:
		"coletar":
			return main.coleta_chao.mais_perto(pos)
		"golpear":
			var melhor: Node3D = null
			var perto := INF
			for r in get_tree().get_nodes_in_group("recursos"):
				if r.hits_left <= 0 or not r.kind in ["madeira", "pedra"]:
					continue
				var d := Util.flat_dist(r.global_position, pos)
				if d < perto:
					perto = d
					melhor = r
			return melhor
	return null


## O que este jogador tem na mochila (no coop, o que os outros pegam não conta).
func _material() -> int:
	var m: Dictionary = Game.mochila(null)
	return int(m.get("madeira", 0)) + int(m.get("pedra", 0))


func _iniciar_passo() -> void:
	_base_material = _material()
	main.hud.set_objetivo(texto_atual())


func _feito(id: String) -> bool:
	match id:
		"coletar", "golpear":
			var tem := _material()
			_base_material = mini(_base_material, tem)  # gastou no meio do passo
			return tem > _base_material
		"pesado":
			if InputMap.has_action("ataque_pesado"):
				return not main.menu.is_open and Input.is_action_pressed("ataque_pesado")
			return main.player.carga >= main.PlayerScript.CARGA_MIN
		"rolar":
			return main.player.dash_left > 0.0
	return not main.menu.is_open and Input.is_action_pressed("skill")


func _avancar() -> void:
	Fx.play("bau")
	main.hud.toast("Pipa: " + String(PASSOS[passo][1]), 4.5)
	passo += 1
	if passo >= PASSOS.size():
		concluir()
	else:
		_iniciar_passo()


func _process(delta: float) -> void:
	if not ativo() or main == null:
		return
	if main.state != "playing" or main.is_night:
		concluir()
		return
	_ha += delta
	if _feito(PASSOS[passo][0]):
		_avancar()
	else:
		main.hud.set_objetivo(texto_atual())  # trocou de teclado para controle: o texto acompanha
