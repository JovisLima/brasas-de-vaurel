## Até onde a câmera do jogo precisa desenhar (Camera3D.far) e até onde vai a sombra focada, em metros de profundidade.
##
## A câmera do jogo olha sempre para baixo: todo raio da tela acaba no chão, e o que vem depois está escondido. O motor
## não sabe disso. Com o alcance padrão, de 4.000 m, ele desenhava os paredões do outro lado da chapada, que ficam
## debaixo do chão, desenhava tudo isso de novo na sombra e, em cada ponto da tela, fazia a conta de luzes que estão longe
## em profundidade (as luzes são separadas em 32 fatias entre a câmera e o alcance: com 4.000 m, a vila inteira caía na
## primeira).
##
## O relevo é varrido em leque, da câmera para longe, como quem procura o horizonte: um ponto aparece se nada entre ele e
## a câmera sobe acima dele. O mais fundo dos que aparecem, com folga, é o alcance. As contas usam uma tela um pouco maior
## que a de verdade (ADIANTE), então a beira de um desfiladeiro é notada alguns metros antes de entrar na tela.
## tests/alcance_camera.gd confere, no mapa inteiro, que nada visível fica de fora.
extends RefCounted

const RelevoScript = preload("res://scripts/relevo.gd")

## Alcance de quem olha para longe: cenas, modo foto, tela principal (o padrão da Godot).
const LIVRE := 4000.0
const HORIZONTE := 200.0
## Quanto a tela da conta é maior que a de verdade, para cima e para os lados.
const ADIANTE := 1.12
## Rumos do leque: os do meio dão uns 5 m entre um e outro no alto da tela; os das pontas olham os cantos de baixo.
const RUMOS_MEIO := 17
const RUMOS_LADO := 3
## Metros entre uma amostra e a outra no mesmo rumo.
const PASSO := 2.5
## Em quantos segundos o leque inteiro é refeito (andando, o que aparece de novo cabe em ADIANTE).
const VOLTA := 0.15
## Folga no fim: o que pode existir entre duas amostras.
const FOLGA := 3.0
## Até onde um rumo anda, no máximo (a névoa lá embaixo tampa a vista bem antes).
const LIMITE := 600.0
## A caverna da Fenda e as arenas ficam a -150 m, sem relevo: chão redondo de 30 m de espessura e o vazio em volta.
const FUNDO_DAS_CAVERNAS := -182.0

var main
## Profundidade (m) do ponto mais fundo que aparece (HORIZONTE quando a câmera vê longe).
var fundo := 0.0
## O mesmo só no meio da tela, onde estão o personagem e a luta: é o que a sombra acompanha. O fundo de um vale que
## aparece só no canto da tela fica sem ela, em troca de um mapa de sombra bem menor.
var fundo_meio := 0.0

var _fundos := PackedFloat32Array()
var _alturas := PackedFloat32Array()
var _vez := 0
var _onde := Vector3.INF
# câmera do quadro, para não repassar em cada rumo
var _c := Vector3.ZERO
var _frente := Vector3.ZERO
var _cima := Vector3.ZERO
var _lado := Vector3.ZERO
var _meia_alt := 0.0
var _meia_larg := 0.0


## Refaz um pedaço do leque e devolve o alcance para Camera3D.far. Chamar todo quadro, depois de mover a câmera.
func medir(cam: Camera3D, jogador: Vector3, delta: float) -> float:
	_c = cam.global_position
	_frente = -cam.global_basis.z
	_cima = cam.global_basis.y
	_lado = cam.global_basis.x
	var tela := cam.get_viewport().get_visible_rect().size
	_meia_alt = tan(deg_to_rad(cam.fov * 0.5)) * ADIANTE
	_meia_larg = _meia_alt * tela.x / maxf(tela.y, 1.0)
	# o raio do alto da tela, andando 1 m de profundidade: quanto ele desce
	var desce := -(_frente.y + _cima.y * _meia_alt)
	if desce < 0.2:
		_onde = Vector3.INF
		fundo = HORIZONTE
		fundo_meio = HORIZONTE
		return LIVRE
	if jogador.y < -60.0:
		_onde = Vector3.INF
		fundo = (_c.y - jogador.y) / desce
		fundo_meio = fundo
		return (_c.y - FUNDO_DAS_CAVERNAS) / desce
	if main.relevo.altura(_c) > _c.y - 1.0:
		# câmera dentro do morro: vale até a névoa lá embaixo, que é o fim de qualquer raio
		_onde = Vector3.INF
		fundo = (_c.y - main.MAR_Y) / desce
		fundo_meio = fundo
		return fundo + FOLGA
	var n := RUMOS_MEIO + RUMOS_LADO * 2
	var quantos := n
	if _onde.distance_to(_c) < 1.5:
		quantos = clampi(ceili(n * delta / VOLTA), 1, n)
	_onde = _c
	if _fundos.size() != n:
		_fundos.resize(n)
		_alturas.resize(n)
	for k in quantos:
		_vez = (_vez + 1) % n
		_fundos[_vez] = _varrer(_vez, jogador)
		_alturas[_vez] = _c.y
	# nunca menos que o chão plano na altura do jogador
	fundo = (_c.y - jogador.y) / desce
	fundo_meio = fundo
	for i in n:
		# a câmera subiu depois da medida (zoom, pulo): o mesmo chão fica mais fundo
		var f := _fundos[i] + maxf(_c.y - _alturas[i], 0.0) / desce
		fundo = maxf(fundo, f)
		if absi(i - RUMOS_MEIO / 2) <= RUMOS_MEIO / 4:
			fundo_meio = maxf(fundo_meio, f)
	return fundo * 1.02 + FOLGA


## Profundidade do ponto mais fundo que aparece no rumo `i` do leque.
func _varrer(i: int, jogador: Vector3) -> float:
	# rumo no chão: no meio, igualmente espaçados na largura da tela; nas pontas, os cantos de baixo
	var chao := Vector3(_frente.x, 0, _frente.z).normalized()
	var no_alto := _meia_larg / (Vector2(_frente.x, _frente.z).length() + Vector2(_cima.x, _cima.z).length() * _meia_alt)
	var abre: float
	if i < RUMOS_MEIO:
		abre = atan(no_alto * (2.0 * i / (RUMOS_MEIO - 1) - 1.0))
	else:
		var j := i - RUMOS_MEIO
		var ponta := atan(no_alto)
		abre = lerpf(ponta, deg_to_rad(76.0), float(j % RUMOS_LADO + 1) / RUMOS_LADO) * (1.0 if j < RUMOS_LADO else -1.0)
	var rumo := chao.rotated(Vector3.UP, -abre)
	var rf := rumo.dot(_frente)
	var rc := rumo.dot(_cima)
	var rl := absf(rumo.dot(_lado))
	# inclinação (subida por metro andado) do raio mais alto da tela neste rumo: pela beira de cima ou pela do lado
	var topo := minf((_meia_alt * rf - rc) / (_cima.y - _meia_alt * _frente.y), (rl / _meia_larg - rf) / _frente.y)
	var relevo = main.relevo
	var fim_da_terra: float = main.MAPA_RAIO + 4.0
	var nevoa: float = main.MAR_Y
	# até um pouco depois do jogador nada conta como tampa: o chão ali pode estar aberto em volta dele
	var livre := Vector2(jogador.x - _c.x, jogador.z - _c.z).length() + 3.0
	var horizonte := -INF
	var maior := 0.0
	var h := PASSO
	while h < LIMITE:
		var p := _c + rumo * h
		var y := nevoa
		if p.x * p.x + p.z * p.z < fim_da_terra * fim_da_terra:
			y = relevo.altura(p)
		var s := (y - _c.y) / h
		if s >= topo and h > livre:
			# o raio do alto da tela bateu no chão entre a amostra anterior e esta
			return maxf(maior, h * (rf + topo * _frente.y))
		if s >= horizonte or h <= livre:
			maior = maxf(maior, h * rf + (y - _c.y) * _frente.y)
			if h > livre:
				horizonte = s
		h += PASSO
	return maior
