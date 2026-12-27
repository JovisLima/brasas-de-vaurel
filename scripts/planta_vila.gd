## Planta da vila: onde fica cada coisa dentro da muralha. No miolo (vila_arte.PRACA_RAIO) fica somente o
## Sino-Brasa; o resto se reparte nos quatro setores entre as ruas dos portões:
##  - leste: forja, Ivo e Baú da Vila        - norte: fogueira da cozinha e curtume da Nena
##  - oeste: altar, pira e Mestra Ilda       - sul: poço, quadros, Pipa, Serraria e Pedreira
## A Serraria e a Pedreira têm terreno certo: o jogador só as ativa com materiais (main.ativar_produtora).
extends RefCounted

const Util = preload("res://scripts/util.gd")

const FORJA := Vector3(12.9, 0, 0)
const IVO := Vector3(11.0, 0, 2.6)
const BAU_VILA := Vector3(11.4, 0, -4.2)
const ALTAR := Vector3(-12.0, 0, 2.2)
const PIRA := Vector3(-12.0, 0, -0.8)
const ILDA := Vector3(-11.8, 0, -3.8)
const NENA := Vector3(-3.4, 0, -11.0)
const FOGUEIRA := Vector3(0.6, 0, -12.8)
const PIPA := Vector3(-5.4, 0, 11.3)
const QUADRO_RENOME := Vector3(-3.2, 0, 11.2)
const QUADRO_PEDIDOS := Vector3(3.4, 0, 11.8)
## Cantos abertos perto do portão sul, sem casa por cima.
const CANTOS_ABERTOS := [Vector3(5.7, 0, 10.9), Vector3(-7.6, 0, 12.0)]
## Terreno de cada produtora: um de cada lado do poço.
const PRODUTORAS := {"serraria": Vector3(-5.5, 0, 16.8), "pedreira": Vector3(5.5, 0, 16.8)}
## Meia largura do terreno de uma produtora (com a folga de quem passa).
const PRODUTORA_RAIO := 2.7


## Giro de uma produtora: de frente para o sino.
static func giro_produtora(kind: String) -> float:
	return Util.yaw_for(-(PRODUTORAS[kind] as Vector3).normalized())


## Giro de quem atende na vila: de frente para quem chega pela praça, puxado um pouco para o sul, de onde a câmera
## olha (sem isso quem fica no lado sul mostraria as costas).
static func giro_de_quem_atende(p: Vector3) -> float:
	return Util.yaw_for((-p.normalized() + Vector3(0, 0, 0.45)).normalized())


## Pontos do terreiro a noroeste do sino, que fica aberto: sem casa, árvore nem enfeite.
static func terreiro() -> Array[Vector3]:
	var r: Array[Vector3] = [Vector3(-15.0, 0, -4.5)]
	for i in 9:
		var p := Vector3(-10.5, 0, lerpf(-11.0, -4.5, i / 8.0))
		r.append(p)
		r.append(p + Vector3(1.5, 0, 0))
	return r


## [posição, raio] de tudo o que tem lugar fixo, para o cenário e as obras desviarem.
static func ocupados() -> Array:
	var r: Array = [[FORJA, 1.9]]
	for p in [IVO, BAU_VILA, ALTAR, PIRA, ILDA, NENA, FOGUEIRA, PIPA, QUADRO_RENOME, QUADRO_PEDIDOS]:
		r.append([p, 1.0])
	for k in PRODUTORAS:
		r.append([PRODUTORAS[k], PRODUTORA_RAIO])
	return r


## Algum lugar fixo a menos de `folga` (além do raio dele) de `p`?
static func ocupado(p: Vector3, folga: float) -> bool:
	for o in ocupados():
		if Util.flat_dist(p, o[0]) < float(o[1]) + folga:
			return true
	return false
