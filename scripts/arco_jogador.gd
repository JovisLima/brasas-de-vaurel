## Arco na mão esquerda do jogador (Equipamento.NA_ESQ): o modelo dobra as lâminas, a corda acompanha a mão direita e a
## flecha aparece encaixada enquanto ela puxa. Fica dentro do punho esquerdo: +Y corre pelas lâminas e +X é para onde a
## flecha vai. Solto (loja, chão, costas), `mao` é null e o arco fica armado e parado.
## Só visual: quem lança a flecha de verdade é o golpe "tiro" (combos.gd).
extends Node3D

const Equipamento = preload("res://scripts/equipamento.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Util = preload("res://scripts/util.gd")

## Por arco: onde a corda prende em cima e embaixo, medido do punho (x, y), até onde ela fica para trás solta, em que x
## as duas metades dobram (o aro da frente: no punho, ele se partia em dois), cor da corda e cor da flecha.
const ARCOS := {
	"arco_sentinela": {"cima": Vector2(-0.005, 0.735), "baixo": Vector2(-0.005, -0.565), "solta": -0.085, "eixo": 0.21, "corda": Color(0.72, 0.93, 1.0), "luz": Color(0.45, 0.85, 1.0)},
	"arco_caca": {"cima": Vector2(-0.18, 0.635), "baixo": Vector2(-0.18, -0.635), "solta": -0.185, "eixo": 0.02, "corda": Color(0.8, 0.72, 0.55), "luz": Color(0.62, 0.62, 0.66), "madeira": true},
}
## Flechas encaixadas em cada golpe: [quantas, abertura entre elas (graus), quanto a flecha engrossa com a corda toda puxada].
const NO_ARCO := {
	"arco_leque": [3, 9.0, 1.2],
	"arco_perfura": [1, 0.0, 1.7],
	"arco_perfura_forte": [1, 0.0, 2.2],
	"flecha_da_sentinela": [1, 0.0, 2.4],
	"chuva_de_vigilia": [1, 0.0, 1.8],
	"caca_dupla": [2, 6.0, 1.1],
	"caca_certeira": [1, 0.0, 1.3],
	"caca_certeira_forte": [1, 0.0, 1.5],
}
## Quanto as duas metades do arco dobram para trás com a corda toda puxada.
const DOBRA := deg_to_rad(8.0)
## Do punho até a mão que puxa, com a corda no queixo (m).
const PUXADA := 0.62
## A que altura do punho a flecha passa (m).
const MIRA := 0.02

var mao: Node3D
var flecha: Node3D
## As flechas dentro de `flecha`: a do meio e as duas do leque.
var _flechas: Array[Node3D] = []
var _dados := {}
## As duas metades do arco, cada uma dobrando em volta do "eixo".
var _laminas: Array[Node3D] = []
static var _metades := {}
var _cordas: Array[MeshInstance3D] = []
var _corpo
var _puxa := 0.0
var _treme := 0.0


func montar(id: String, direita) -> void:
	name = "Arco"
	mao = direita
	_dados = ARCOS[id]
	var cor: Color = _dados["corda"]
	for i in 2:
		var l := Node3D.new()
		add_child(l)
		_laminas.append(l)
	if ResourceLoader.exists(Tripo.RAIZ + "tripo/arm_%s.glb" % id):
		var t: Array = Equipamento.ARMA_TRIPO[id]
		var m := Tripo.objeto(self, "arm_" + id, Vector3(0, float(t[0]), 0), float(t[2]))
		m.position += Vector3(-float(t[3]), -float(t[1]), 0)
		var inteiro := m.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		metades(id, inteiro.mesh, float(t[1]) / float(t[0]))
		var onde := m.transform
		for i in 2:
			var mi := MeshInstance3D.new()
			mi.mesh = _metades[id][i]
			mi.set_meta("modelo", "arm_" + id)  # de onde veio, para os visuais (visuais.gd)
			mi.material_override = inteiro.material_override
			mi.transform = onde * inteiro.transform
			_laminas[i].add_child(mi)
		m.queue_free()
	else:
		# reserva: duas lâminas de gelo em gomos
		Util.mesh(self, Util.cyl(0.024, 0.024, 0.2, 8), Color(0.2, 0.16, 0.16), Vector3.ZERO)
		var antes := Vector3(0.02, 0.09, 0)
		for i in 6:
			var u := (i + 1) / 6.0
			var p := Vector3(0.02 + 0.12 * sin(u * PI * 0.8) - 0.14 * u * u, 0.09 + 0.56 * u, 0)
			for k in 2:
				var vira := Vector3(1, 1.0 if k == 0 else -1.0, 1)
				var d := (p - antes) * vira
				var g := Util.mesh(_laminas[k], Util.box(Vector3(0.055 - 0.03 * u, d.length() * 1.1, 0.03 - 0.014 * u)), Color(0.5, 0.74, 0.86), (p + antes) * 0.5 * vira)
				g.basis = Basis(Quaternion(Vector3.UP, d.normalized()))
			antes = p
	for i in 2:
		var c := Util.mesh(self, Util.cyl(0.0035, 0.0035, 1.0, 4), cor, Vector3.ZERO, 1.2)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cordas.append(c)
	flecha = Node3D.new()
	add_child(flecha)
	for i in 3:
		_flechas.append(_nova_flecha())
		flecha.add_child(_flechas[i])
		_flechas[i].visible = i == 0
	flecha.visible = false
	_esticar(Vector3(float(_dados["solta"]), 0, 0), 0.0)


## Outra forma de arco (visuais.gd) traz os lugares dela: `d` tem as chaves de ARCOS que mudam.
func trocar_corda(d: Dictionary) -> void:
	_dados = _dados.merged(d, true)
	for c in _cordas:
		c.material_override = (c.material_override if c.material_override != null else c.mesh.surface_get_material(0)).duplicate()
		(c.material_override as StandardMaterial3D).albedo_color = _dados["corda"]
		(c.material_override as StandardMaterial3D).emission = _dados["corda"]
	_esticar(Vector3(float(_dados["solta"]), 0, 0), 0.0)


## As duas metades de um arco, cortadas uma vez só. `quem`: o nome delas na memória.
static func metades(quem: String, malha: Mesh, corte: float) -> Array:
	if not _metades.has(quem):
		_metades[quem] = _partir(malha, corte)
	return _metades[quem]


## Corta a malha na altura do punho: [metade de cima, metade de baixo].
static func _partir(malha: Mesh, corte: float) -> Array:
	var r: Array = []
	var a := malha.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for lado: float in [1.0, -1.0]:
		var fica := PackedInt32Array()
		for i in range(0, ix.size(), 3):
			if ((v[ix[i]].y + v[ix[i + 1]].y + v[ix[i + 2]].y) / 3.0 - corte) * lado > 0.0:
				fica.append_array([ix[i], ix[i + 1], ix[i + 2]])
		var b := a.duplicate()
		b[Mesh.ARRAY_INDEX] = fica
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		r.append(m)
	return r


## Flecha com a ponta em +X e a pena na origem: de gelo, ou de madeira e ferro no arco comum.
func _nova_flecha() -> Node3D:
	var n := Node3D.new()
	var luz: Color = _dados["luz"]
	var comum: bool = _dados.get("madeira", false)
	var haste := Util.mesh(n, Util.cyl(0.007, 0.007, 0.74, 6), Color(0.46, 0.32, 0.19) if comum else Color(0.5, 0.72, 0.84), Vector3(0.37, 0, 0), 0.0 if comum else 0.25)
	haste.rotation.z = -PI / 2.0
	var bico := Util.mesh(n, Util.cyl(0.0, 0.026, 0.13, 5), luz, Vector3(0.79, 0, 0), 0.0 if comum else 1.0)
	bico.rotation.z = -PI / 2.0
	for k in 3:
		var pena := Util.mesh(n, Util.box(Vector3(0.1, 0.045, 0.004)), Color(0.36, 0.5, 0.26) if comum else Color(0.55, 0.8, 0.92), Vector3(0.06, 0, 0), 0.0 if comum else 0.15)
		pena.rotation.x = TAU * k / 3.0
		pena.position += Basis(Vector3.RIGHT, TAU * k / 3.0) * Vector3(0, 0.022, 0)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Quanto a metade `k` dobra com a corda puxada.
func _dobra(k: int, puxa: float) -> Transform3D:
	var eixo := Vector3(float(_dados["eixo"]), 0, 0)
	var b := Basis(Vector3.BACK, DOBRA * puxa * (1.0 if k == 0 else -1.0))
	return Transform3D(b, eixo - b * eixo)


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
	var solto := Vector3(float(_dados["solta"]), 0, 0)
	if corda > 0.0:
		var m := global_transform.affine_inverse() * mao.global_position
		# a mão chega de lado: ela só leva a corda quando entra na linha da flecha, senão a flecha sai apontada para o chão
		var fora := Vector2(m.y - MIRA, m.z)
		var recua := maxf(solto.x - m.x, 0.0)
		var pega := smoothstep(0.0, 1.0, corda) * (1.0 - smoothstep(0.4, 1.6, fora.length() / (recua + 0.1)))
		fora = fora.limit_length(0.03 + 0.34 * recua)
		m = solto.lerp(Vector3(solto.x - recua, MIRA + fora.x, fora.y), pega)
		var quanto := clampf((solto.x - m.x) / (PUXADA + solto.x), 0.0, 1.0)
		if quanto < _puxa - 0.4:
			_treme = 1.0
		_puxa = quanto
		_esticar(m, quanto)
		var d := (Vector3(0.0, MIRA, 0.0) - m).normalized()
		flecha.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, d)), m)
		_encaixar(NO_ARCO.get(String(c.coreo.nome), [1, 0.0, 1.0]), quanto)
	elif _puxa > 0.0 or _treme > 0.0:
		# soltou: a corda volta e vibra
		if _puxa > 0.2:
			_treme = 1.0
		_puxa = 0.0
		_treme = move_toward(_treme, 0.0, delta * 4.0)
		_esticar(solto + Vector3(sin(_treme * 70.0) * 0.035 * _treme * _treme, 0, 0), 0.0)


## Põe na corda as flechas do golpe: o leque abre deitado e as pesadas engrossam enquanto a mão puxa.
func _encaixar(como: Array, puxa: float) -> void:
	var cima := (flecha.global_basis.inverse() * Vector3.UP).normalized()
	var grossa := lerpf(1.0, float(como[2]), smoothstep(0.3, 1.0, puxa))
	for i in 3:
		_flechas[i].visible = i < int(como[0])
		var lado: float = [0.0, 1.0, -1.0][i]
		_flechas[i].basis = Basis(cima, deg_to_rad(float(como[1])) * lado) * Basis.from_scale(Vector3(lerpf(1.0, 1.15, (grossa - 1.0) * 0.5), grossa, grossa))


## A corda vai de uma ponta à outra passando por `meio`; as lâminas cedem com ela.
func _esticar(meio: Vector3, puxa: float) -> void:
	for k in 2:
		_laminas[k].transform = _dobra(k, puxa)
		var prende: Vector2 = _dados["cima" if k == 0 else "baixo"]
		var ponta := _laminas[k].transform * Vector3(prende.x, prende.y, 0)
		var d := ponta - meio
		var y := d.normalized()
		var x := Vector3.BACK.cross(y).normalized()
		_cordas[k].transform = Transform3D(Basis(x, y * d.length(), x.cross(y)), (ponta + meio) * 0.5)
