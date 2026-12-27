## Passo de quem anda por física em cima do relevo: monstros, colossos e vigias.
##
## O colisor do chão (HeightMapShape3D) é a conta mais cara do processador: cada move_and_slide contra ele leva uns
## 0,25 ms, e com 50 Enfumados no portão só isso passava do tempo de um quadro inteiro. No chão manso ele não faz falta:
## a mesma grade de alturas diz onde o pé fica, e a física cuida só do resto (muralha, portões, construções, árvores,
## pedras e os outros monstros). Perto de encosta e na Fenda, a física completa volta sozinha.
extends RefCounted

## Até esta altura acima do chão o pé ainda gruda nele (descida, degrauzinho), em metros.
const GRUDA := 0.12
## Quem está parado confere a física de novo a cada tantos passos (alguém encostou, a obra embaixo caiu).
const CONFERE := 8

var corpo: CharacterBody3D
## Quantos quadrados da grade em volta precisam ser mansos: 1 para gente e monstro, 2 para os colossos (corpo largo).
var margem := 1
## Terminou o último passo com os pés no relevo. O is_on_floor() só enxerga o que a física viu (ponte, obra, encosta).
var pisando := false
var _sem_chao := false  # o corpo do chão está fora das colisões deste
var _parado := 0


func _init(c: CharacterBody3D, quadrados: int = 1) -> void:
	corpo = c
	margem = quadrados


func no_chao() -> bool:
	return pisando or corpo.is_on_floor()


## No lugar do move_and_slide(). `main` é o jogo (null nos testes sem mapa: vale a física completa).
func andar(main) -> void:
	var relevo = main.relevo if main != null else null
	var p := corpo.global_position
	var manso: bool = relevo != null and main.corpo_chao != null and relevo.manso(p, margem) and p.y > relevo.altura_malha(p) - 0.5
	if manso != _sem_chao:
		_sem_chao = manso
		if manso:
			corpo.add_collision_exception_with(main.corpo_chao)
		else:
			corpo.remove_collision_exception_with(main.corpo_chao)
	if not manso:
		pisando = false
		corpo.move_and_slide()
		return
	if pisando and corpo.velocity.x == 0.0 and corpo.velocity.z == 0.0 and corpo.velocity.y <= 0.0:
		_parado += 1
		if _parado % CONFERE != 0:
			return
	corpo.move_and_slide()
	p = corpo.global_position
	var h: float = relevo.altura_malha(p)
	# em cima de ponte, degrau ou obra quem segura é a física; no resto, o relevo
	pisando = p.y <= h + GRUDA and corpo.velocity.y <= 0.0 and (p.y <= h or not corpo.is_on_floor())
	if pisando or p.y < h:
		corpo.global_position = Vector3(p.x, h, p.z)
