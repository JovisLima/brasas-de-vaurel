## Arco na mão esquerda do jogador (Equipamento.NA_ESQ): o modelo dobra as lâminas, a corda acompanha a mão direita e a
## flecha aparece encaixada enquanto ela puxa. Fica dentro do punho esquerdo: +Y corre pelas lâminas e +X é para onde a
## flecha vai. Solto (loja, chão, costas), `mao` é null e o arco fica armado e parado.
## Só visual: quem lança a flecha de verdade é o golpe "tiro" (combos.gd).
extends Node3D

const Equipamento = preload("res://scripts/equipamento.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Util = preload("res://scripts/util.gd")

## Por arco: [altura (m), ponta da lâmina medida do punho (x, y), cor da corda, cor da flecha].
const ARCOS := {
	"arco_sentinela": {"alto": 1.42, "ponta": Vector2(-0.2, 0.69), "corda": Color(0.72, 0.93, 1.0), "luz": Color(0.45, 0.85, 1.0)},
}
## Quanto a ponta da lâmina vai para trás e para o meio com a corda toda puxada (m).
const CEDE := Vector2(0.13, 0.07)
## Do punho até a mão que puxa, com a corda no queixo (m).
const PUXADA := 0.62

var mao: Node3D
var flecha: Node3D
var _dados := {}
var _cordas: Array[MeshInstance3D] = []
var _corpo
var _puxa := 0.0
var _treme := 0.0


func montar(id: String, direita) -> void:
	name = "Arco"
	mao = direita
	_dados = ARCOS[id]
	var cor: Color = _dados["corda"]
	if ResourceLoader.exists(Tripo.RAIZ + "tripo/arm_%s.glb" % id):
		var t: Array = Equipamento.ARMA_TRIPO[id]
		var m := Tripo.objeto(self, "arm_" + id, Vector3(0, float(t[0]), 0), float(t[2]))
		m.position.y -= float(t[1])
	else:
		# reserva: duas lâminas de gelo em gomos
		Util.mesh(self, Util.cyl(0.024, 0.024, 0.2, 8), Color(0.2, 0.16, 0.16), Vector3.ZERO)
		var antes := Vector3(0.02, 0.09, 0)
		for i in 6:
			var u := (i + 1) / 6.0
			var p := Vector3(0.02 + 0.12 * sin(u * PI * 0.8) - 0.28 * u * u, 0.09 + 0.6 * u, 0)
			for s: float in [1.0, -1.0]:
				var d := (p - antes) * Vector3(1, s, 1)
				var g := Util.mesh(self, Util.box(Vector3(0.055 - 0.03 * u, d.length() * 1.1, 0.03 - 0.014 * u)), Color(0.5, 0.74, 0.86), (p + antes) * 0.5 * Vector3(1, s, 1))
				g.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
			antes = p
	for i in 2:
		var c := Util.mesh(self, Util.cyl(0.0035, 0.0035, 1.0, 4), cor, Vector3.ZERO, 1.2)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cordas.append(c)
	flecha = _nova_flecha()
	add_child(flecha)
	flecha.visible = false
	_esticar(Vector3(_ponta(0.0).x, 0, 0), 0.0)


## Flecha de gelo com a ponta em +X e a pena na origem.
func _nova_flecha() -> Node3D:
	var n := Node3D.new()
	var luz: Color = _dados["luz"]
	var haste := Util.mesh(n, Util.cyl(0.007, 0.007, 0.74, 6), Color(0.62, 0.8, 0.88), Vector3(0.37, 0, 0), 0.5)
	haste.rotation.z = -PI / 2.0
	var bico := Util.mesh(n, Util.cyl(0.0, 0.026, 0.13, 5), luz, Vector3(0.79, 0, 0), 2.2)
	bico.rotation.z = -PI / 2.0
	for k in 3:
		var pena := Util.mesh(n, Util.box(Vector3(0.1, 0.045, 0.004)), Color(0.8, 0.92, 0.98), Vector3(0.06, 0, 0), 0.4)
		pena.rotation.x = TAU * k / 3.0
		pena.position += Basis(Vector3.RIGHT, TAU * k / 3.0) * Vector3(0, 0.022, 0)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


func _ponta(puxa: float) -> Vector2:
	return (_dados["ponta"] as Vector2) - CEDE * puxa


## O corpo de quem segura (corpo.gd), para saber quando a mão está na corda.
func _de_quem():
	if _corpo == null and mao != null:
		var n: Node = mao
		while n != null and not n is Skeleton3D:
			n = n.get_parent()
		if n != null:
			_corpo = n.get_node_or_null("Corpo")
	return _corpo


func _process(delta: float) -> void:
	if mao == null or not is_visible_in_tree():
		return
	var c = _de_quem()
	var corda: float = c.coreo.corda if c != null and c.coreo != null else 0.0
	flecha.visible = corda > 0.02
	var solto := Vector3(_ponta(0.0).x, 0, 0)
	if corda > 0.0:
		var m := global_transform.affine_inverse() * mao.global_position
		m = solto.lerp(Vector3(minf(m.x, solto.x), m.y, m.z), smoothstep(0.0, 1.0, corda))
		var quanto := clampf((solto.x - m.x) / (PUXADA + solto.x), 0.0, 1.0)
		if quanto < _puxa - 0.4:
			_treme = 1.0
		_puxa = quanto
		_esticar(m, quanto)
		var d := (Vector3(0.0, 0.02, 0.0) - m).normalized()
		flecha.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, d)), m)
	elif _puxa > 0.0 or _treme > 0.0:
		# soltou: a corda volta e vibra
		if _puxa > 0.2:
			_treme = 1.0
		_puxa = 0.0
		_treme = move_toward(_treme, 0.0, delta * 4.0)
		_esticar(solto + Vector3(sin(_treme * 70.0) * 0.035 * _treme * _treme, 0, 0), 0.0)


## A corda vai de uma ponta à outra passando por `meio`; as lâminas cedem com ela.
func _esticar(meio: Vector3, puxa: float) -> void:
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		var p2 := _ponta(puxa)
		var ponta := Vector3(p2.x, p2.y * s, 0)
		var d := ponta - meio
		var y := d.normalized()
		var x := Vector3.BACK.cross(y).normalized()
		_cordas[k].transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), (ponta + meio) * 0.5)
