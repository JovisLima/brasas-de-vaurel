## Aula curta dos controles, com a Pipa Faísca, no começo do Dia 1 (logo depois da cinemática).
## Só ensina a mexer no personagem; machado, defesa, Sino e o resto ficam com a temporada guiada
## (temporada_guiada.gd), que espera a aula acabar. O relógio do Dia 1 também espera (segura_o_dia).
## Roda só para o jogador desta tela. Na primeira temporada a Pipa se oferece sozinha; depois dá para
## repetir falando com ela. Controle novo: uma linha em PASSOS, o texto em _texto e a checagem em _feito.
## A troca de arma tem a sua vez à parte: a dica aparece uma vez por conta, quando a primeira segunda arma
## vai para o cinto (no Dia 1 quase todas as classes só têm uma).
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
## A dica da troca de arma sai da tela depois deste tempo e volta na próxima partida, se ninguém trocou.
const DICA_TROCA := 40.0
const DICA_BARDO := 60.0

var main
## Passo atual (-1 = aula parada).
var passo := -1
var _base_material := 0
var _ha := 0.0
## Segundos que faltam da dica da troca de arma (0 = fora da tela) e se ela já apareceu nesta partida.
var _troca := 0.0
var _troca_vista := false
var _bardo := 0.0
var _bardo_visto := false
var _arma_antes := ""


func ativo() -> bool:
	return passo >= 0


func comecar() -> void:
	passo = 0
	_ha = 0.0
	_troca = 0.0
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
	match id:
		"coletar":
			var mover := "o analógico esquerdo" if Game.usando_controle else "%s %s %s %s" % [Game.tecla("move_up"), Game.tecla("move_left"), Game.tecla("move_down"), Game.tecla("move_right")]
			return "Ande com %s até um galho ou pedrinha e pegue com %s." % [mover, Game.tecla("interact")]
		"golpear":
			return "Golpeie uma árvore ou pedra (%s). Sem machado, 3 golpes dão 1 material." % Game.tecla("attack")
		"pesado":
			return "Dê um ataque pesado (%s). Segure para carregar e bater mais forte." % Game.tecla("ataque_pesado")
		"rolar":
			return "Aperte %s para rolar e escapar dos golpes." % Game.tecla("dash")
	return "Use a habilidade da sua classe com %s. Ela volta sozinha depois de um tempo." % Game.tecla("skill")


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


## O que este jogador leva, na mochila e na montaria (no coop, o que os outros pegam não conta).
func _material() -> int:
	var m: Dictionary = Game.carregado(null)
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
			# no controle não há botão só dele: é segurar o A, e o jogador começa a preparar o golpe
			return not main.menu.is_open and (Input.is_action_pressed("ataque_pesado") or main.player.carga >= 0.0)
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


## Primeira vez com duas armas: ensina a trocar. Some quando o jogador troca (e não volta mais) ou cansa de esperar.
func _dica_da_troca(delta: float) -> void:
	var p = main.player
	if p == null or main.state != "playing" or main.preparo:
		return
	if _troca > 0.0:
		_troca -= delta
		var trocou: bool = p.weapon_id != _arma_antes and p.arma_b == _arma_antes
		if trocou:
			Save.account["aula_troca"] = true
			Save.save_account()
			Fx.play("bau")
			main.hud.toast("Pipa: Isso! Cada arma guarda a própria recarga enquanto está no cinto.", 4.5)
		if trocou or _troca <= 0.0 or p.arma_b == "":
			_troca = 0.0
			main.hud.set_objetivo("")
		else:
			_arma_antes = p.weapon_id
			main.hud.set_objetivo("Aperte %s para trocar a arma da mão pela do cinto (%s)." % [Game.tecla("trocar_arma"), Game.WEAPONS[p.arma_b]["nome"]], "Troque de arma")
	elif not _troca_vista and p.arma_b != "" and not main.menu.is_open and not main.cenas.ativo and not bool(Save.account.get("aula_troca", false)):
		_troca_vista = true
		_troca = DICA_TROCA
		_arma_antes = p.weapon_id


## Primeira vez de Bardo: ensina a fechar uma Harmonia. Some quando ele fecha a primeira ou cansa de esperar.
func _dica_do_bardo(delta: float) -> void:
	var p = main.player
	if p == null or main.state != "playing" or main.preparo or _troca > 0.0:
		return
	if _bardo > 0.0:
		_bardo -= delta
		var fechou: bool = p.bardo.fechou_n > 0
		if fechou:
			Save.account["aula_bardo"] = true
			Save.save_account()
			Fx.play("bau")
			main.hud.toast("Pipa: Que bonito! As outras duas estão em cima das suas habilidades: C C D cura e C D E defende.", 6.0)
		if fechou or _bardo <= 0.0 or not p.bardo.eh():
			_bardo = 0.0
			main.hud.set_objetivo("")
		else:
			main.hud.set_objetivo("Toque os acordes C, C e E (%s, %s, %s): o grupo inteiro bate mais forte." % [Game.tecla("acorde"), Game.tecla("acorde"), Game.tecla("skill")], "Feche uma Harmonia")
	elif not _bardo_visto and p.bardo.eh() and not main.menu.is_open and not main.cenas.ativo and not bool(Save.account.get("aula_bardo", false)):
		_bardo_visto = true
		_bardo = DICA_BARDO


func _process(delta: float) -> void:
	if main == null:
		return
	if not ativo():
		if main.state != "playing" and (_troca > 0.0 or _bardo > 0.0):
			_troca = 0.0
			_bardo = 0.0
			main.hud.set_objetivo("")  # a temporada acabou no meio da dica: o cartão volta a ser o do fim
		_dica_da_troca(delta)
		_dica_do_bardo(delta)
		return
	if main.state != "playing" or main.is_night:
		concluir()
		return
	_ha += delta
	if _feito(PASSOS[passo][0]):
		_avancar()
	else:
		main.hud.set_objetivo(texto_atual())  # trocou de teclado para controle: o texto acompanha
