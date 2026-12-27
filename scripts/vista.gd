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


## Mostrado numa prévia da interface (conversa, bestiário, loja), onde a câmera chega bem perto: ali vale a malha cheia.
static func em_previa(no: Node) -> bool:
	return no.is_inside_tree() and no.get_viewport() != no.get_tree().root
