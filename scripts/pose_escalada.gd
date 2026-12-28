## O vigia escalando uma rocha: uma mão e o pé do outro lado sobem de cada vez, com o corpo rente à pedra. A lança vai nas
## costas. A pose vai por cima dos clipes do modelo, como a dos ofícios (pose_oficio.gd). Só visual.
extends "res://scripts/pose_oficio.gd"

## Segundos de uma puxada completa (as duas mãos).
const CICLO := 1.5

var _costas: Node3D


static func dar(modelo: Node3D, dono: Node3D, alt: float) -> SkeletonModifier3D:
	var sk := Tripo._esqueleto(modelo)
	if sk == null:
		return null
	var m: SkeletonModifier3D = load("res://scripts/pose_escalada.gd").new()
	m.name = "Escalada"
	m.quem = dono
	m.altura = alt
	m.influence = 0.0
	sk.add_child(m)
	m._modelo = modelo
	m._fecha = MaoFechada.prender(sk)
	return m


## A lança atravessada nas costas, `afasta` metros atrás do osso do peito.
func por_lanca(id: String, afasta: float) -> void:
	_costas = Node3D.new()
	_costas.name = "LancaCostas"
	Equipamento.anexo(_modelo, "UpperChest").add_child(_costas)
	_costas.transform = Transform3D(Basis.from_euler(Vector3(0.1, 0, 0.6)), Vector3(0.1, -0.15, -afasta))
	Equipamento.arma(_costas, id)
	_costas.visible = false


func passar(delta: float) -> void:
	super(delta)
	if _costas != null:
		_costas.visible = influence > 0.3


func _pose() -> Dictionary:
	# k vai de 0 a 1 e volta: a mão que está no alto troca com a outra
	var c := sin(TAU * t / CICLO)
	var k := 0.5 + 0.5 * c
	return {"giro": 0.16 * c, "incl": 0.06, "cabeca": -0.35, "quadril": _v(0.018 * c, -0.03, 0.03), "dedos": [0.45, 0.45],
		"pes": [_v(0.085, lerpf(0.05, 0.24, 1.0 - k), 0.13), _v(-0.085, lerpf(0.05, 0.24, k), 0.13)], "maos": _agarrar.bind(k)}


## As palmas na pedra, à frente do rosto: a de cima passa da cabeça e a de baixo fica no peito.
func _agarrar(sk: Skeleton3D, k: float) -> void:
	for par in [["Right", 1.0, k], ["Left", -1.0, 1.0 - k]]:
		var ponto := _v(0.13 * float(par[1]), lerpf(0.72, 1.08, float(par[2])), 0.21)
		_espalmar(sk, par[0], ponto, Vector3(0, 0, -1), Vector3(-0.15 * float(par[1]) * _lado, 1.0, 0), Vector3(float(par[1]) * _lado, -0.7, 0.2))
