## O que a câmera de agora enxerga. Serve para não gastar processador animando quem está fora da tela: a luta não depende
## disso (quem anda, mira e bate é o enemy.gd), só o desenho.
extends RefCounted

## Folga em volta do ponto, em metros: cabe o corpo e a sombra dele, que entra na tela antes.
const FOLGA := 8.0


## A câmera do viewport de `no` enxerga o ponto onde ele está, com `folga` metros em volta? Sem câmera, vale que sim.
static func ve(no: Node3D, folga: float = FOLGA) -> bool:
	var cam := no.get_viewport().get_camera_3d()
	if cam == null:
		return true
	var p := no.global_position
	for plano in cam.get_frustum():
		if plano.distance_to(p) > folga:
			return false
	return true


## A quantos metros da câmera está o jogador desta tela (main._focar_vista diz a cada quadro). Em cena, modo foto, lobby e
## teste sem jogo fica INF: ali tudo se mexe por inteiro.
static var foco := INF
static var simplifica := true  # os testes desligam, para comparar
static var bando := 0  # quantos monstros andam perto dos jogadores (o enemy.gd conta)
## Quem está até LONGE_DE metros mais fundo que o jogador se mexe por inteiro; dali a LONGE_ATE vai ficando simples.
const LONGE_DE := 6.0
const LONGE_ATE := 17.0
## Movimento espaçado (monstros e tecidos): o quadro pulado se soma ao seguinte, e a pose na tela nunca fica mais velha que
## isto (s). Com o jogo lento ninguém pula quadro, senão o movimento de longe picotava.
const ESPERA_MAX := 0.051


## Quanto `no` está longe para quem olha: 0 = perto (por inteiro), 1 = no fundo da tela (o mais simples). Só para o
## desenho: nada que valha para a luta pode depender disto.
static func longe(no: Node3D) -> float:
	if foco == INF or not simplifica or em_previa(no):
		return 0.0
	var cam := no.get_viewport().get_camera_3d()
	if cam == null:
		return 0.0
	return smoothstep(foco + LONGE_DE, foco + LONGE_ATE, cam.global_position.distance_to(no.global_position))


## Mostrado numa prévia da interface (conversa, bestiário, loja), onde a câmera chega bem perto: ali vale a malha cheia.
static func em_previa(no: Node) -> bool:
	return no.is_inside_tree() and no.get_viewport() != no.get_tree().root
