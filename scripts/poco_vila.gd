## Poço da vila (no largo ao sul do Sino-Brasa) com os baldes ao lado. É aqui que os moradores enchem
## os baldes quando o enxofre põe fogo na vila (brigada.gd). Só cenário e colisão: não muda regra nenhuma.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")

## No meio do setor sul, longe dos corredores dos portões (os colossos passam por eles).
const POS := Vector3(0, 0, 14.5)
## Largura do poço no chão, raio da mureta e altura da água.
const LARGURA := 2.2
const ALTURA := 2.65
const RAIO := 1.05
const AGUA_Y := 0.6
## Boca do poço (o modelo é oco): largura da água lá dentro.
const BOCA := 0.7
## Distância do meio do poço a quem enche o balde.
const BEIRA := 1.45
const BALDES := 6

var baldes: Array = []


func _init() -> void:
	name = "PocoDaVila"
	collision_layer = 64
	collision_mask = 0


func montar() -> void:
	position = POS
	var forma := CylinderShape3D.new()
	forma.radius = RAIO
	forma.height = 1.4
	Util.collider(self, forma, Vector3(0, 0.7, 0))
	# travessa de leste a oeste: o lado da praça fica aberto para quem enche o balde
	Tripo.objeto(self, "vil_poco", Vector3(LARGURA, ALTURA, LARGURA), PI / 2.0)
	# água no fundo da boca: escura, com um pouco do céu
	var agua := Util.mesh(self, Util.cyl(BOCA, BOCA, 0.02, 24), Color(0.13, 0.24, 0.3), Vector3(0, AGUA_Y, 0))
	(agua.material_override as StandardMaterial3D).roughness = 0.25
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# baldes enfileirados do lado de trás, fora do caminho de quem chega da praça
	for i in BALDES:
		var a := deg_to_rad(28.0 + 25.0 * i)
		var r := 1.75 + 0.12 * (i % 2)
		baldes.append(Tripo.peca(self, "pr_balde", 0.38, Vector3(cos(a), 0, sin(a)) * r, a * 3.0, 900))


## Lugar do morador `i` na beira do poço, do lado da praça.
func lugar(i: int) -> Vector3:
	var a := deg_to_rad(-90.0 + (float(i % BALDES) - (BALDES - 1) * 0.5) * 33.0)
	return POS + Vector3(cos(a), 0, sin(a)) * BEIRA


## Quantos baldes estão com os moradores: esses somem de perto do poço.
func emprestar(n: int) -> void:
	for i in baldes.size():
		baldes[i].visible = i >= n
