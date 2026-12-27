## Visual dos golpes dos colossos: acha o arquivo de cada um (scripts/vfx_golpes/<colosso>.gd) e entrega a ele uma Cena
## com tudo o que o golpe precisa. SÓ VISUAL: roda em cada máquina (o anfitrião manda nome e números, nunca nós) e não
## mexe em vida nem em dano; som e tremor também saem daqui, para o convidado ouvir o mesmo golpe.
##
## Cada arquivo tem duas funções estáticas: `prepara(x)` (do aviso até a pancada; o que ela criar em `x.preparo` some
## se o golpe for interrompido) e `acerta(x)` (da pancada em diante). Regras do desenho: docs/vfx/colossos/conceito.md.
extends RefCounted

const Golpes = preload("res://scripts/golpes_colossos.gd")
const Malhas = preload("res://scripts/vfx_malhas.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const VfxColossos = preload("res://scripts/vfx_colossos.gd")

const PASTA := "res://scripts/vfx_golpes/"
static var _modulos := {}


class Cena extends RefCounted:
	var main: Node
	var chefe: Node3D
	## "eco" ou, na variante, "eco:fogo" (é este que escolhe a paleta).
	var kind_fx := ""
	var golpe := ""
	var pal: Dictionary
	var zonas: Array = []
	## Preparo inteiro (s) e velocidade do clipe (1 = normal, 1,25 na fúria).
	var tempo := 1.0
	var ritmo := 1.0
	## 1 = versão _d (braço esquerdo do colosso, x negativo dele), -1 = versão _e.
	var lado := 1.0
	var furia := false
	## Pai do que só existe até a pancada (some se ele for interrompido) e pai do que fica.
	var preparo: Node3D
	var mundo: Node

	## Osso do colosso (posição e giro no mundo). Sem o osso, o meio do corpo.
	func osso(nome: String) -> Transform3D:
		var esq := esqueleto()
		if esq != null:
			var i := esq.find_bone(nome)
			if i >= 0:
				return esq.global_transform * esq.get_bone_global_pose(i)
		return Transform3D(Basis.IDENTITY, chefe.global_position + Vector3(0, altura() * 0.5, 0)) if is_instance_valid(chefe) else Transform3D.IDENTITY

	func esqueleto() -> Skeleton3D:
		if not is_instance_valid(chefe) or chefe.modelo == null or chefe.modelo.get("malha") == null:
			return null
		return chefe.modelo.malha.get_node_or_null(chefe.modelo.malha.skeleton) as Skeleton3D

	func altura() -> float:
		return float(chefe.modelo.altura) * chefe.visual.scale.x if is_instance_valid(chefe) and chefe.modelo != null and "altura" in chefe.modelo else 10.0

	## Nome do osso do lado que bate ("mao" → "mao_d" ou "mao_e").
	func de_lado(nome: String, outro: bool = false) -> String:
		return nome + ("_d" if (lado > 0.0) != outro else "_e")

	## Nó preso a um osso (para luz, fita, peça na mão). Some com o golpe se `do_preparo`.
	func preso(nome: String, do_preparo: bool = true) -> Node3D:
		var esq := esqueleto()
		if esq == null or esq.find_bone(nome) < 0:
			return null
		var ba := BoneAttachment3D.new()
		esq.add_child(ba)
		ba.bone_name = nome
		var no := Node3D.new()
		ba.add_child(no)
		# o osso vem na escala do arquivo: aqui dentro 1 é 1 metro
		no.scale = Vector3.ONE / maxf(0.001, esq.global_transform.basis.get_scale().x)
		if do_preparo:
			ao_parar(ba, func(n: Node) -> void: n.queue_free())
		return no

	## Quando o preparo acaba (na pancada ou interrompido), roda `faz.call(no)`, se `no` ainda existir. Quem espera guarda só o
	## número do nó: um nó já solto dentro da função faz a Godot reclamar.
	func ao_parar(no: Node, faz: Callable) -> void:
		if no == null or not is_instance_valid(preparo):
			return
		var id := no.get_instance_id()
		preparo.tree_exiting.connect(func() -> void:
			var n := instance_from_id(id) as Node
			if n != null:
				faz.call(n))

	## Fita no caminho de um osso (braço que desce, garra que raspa), de `dentro` a `ponta` m ao longo dele. Para na pancada
	## (ou `depois_dela` s mais tarde). Chame já perto da hora do golpe.
	func fita(osso_dela: String, dentro: float, ponta: float, op: Dictionary = {}) -> void:
		var no := preso(osso_dela, false)
		if no == null:
			return
		var r := Malhas.rastro(mundo, no, Vector3(0, dentro, 0), Vector3(0, ponta, 0), pal, op)
		var ba := no.get_parent()
		C.depois(mundo, float(op.get("por", 0.3)), func() -> void:
			if is_instance_valid(r):
				r.soltar()
			if is_instance_valid(ba):
				ba.queue_free())

	## Pó (ou neve, cinza, gotas…) que um osso deixa no ar por `por` s: braço que desce, pé que cai.
	## op: "tam" (1,6 m), "qtd" (18), "vida" (0,55), "cor" (Color), "tex" ("fumaca_4x4"), "cai" (3 m/s²), "raio" (0,7).
	func po(osso_dele: String, por: float, op: Dictionary = {}) -> CPUParticles3D:
		var no := nas_maos(osso_dele, "", 0.0)
		var tex := String(op.get("tex", "fumaca_4x4"))
		var vida := float(op.get("vida", 0.55))
		var p := C.emissor(no, tex, bool(op.get("aditivo", false)), float(op.get("tam", 1.6)), C.n(int(op.get("qtd", 18))), vida, tex.ends_with("4x4"))
		p.one_shot = false
		p.explosiveness = 0.0
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = float(op.get("raio", 0.7))
		p.gravity = Vector3(0, -float(op.get("cai", 3.0)), 0)
		p.initial_velocity_max = 0.8
		p.scale_amount_curve = C.curva(0.5, 1.5)
		p.color_ramp = C.rampa(float(op.get("alfa", 0.6)), true)
		var cor: Color = op.get("cor", Malhas._terra(mundo, no.global_position, pal))
		p.color_initial_ramp = C.sorteio([cor, cor.darkened(0.3)], [0.6, 0.4])
		p.emitting = true
		C.depois(mundo, por, func() -> void:
			if is_instance_valid(p):
				p.emitting = false)
		C.depois(mundo, por + vida + 0.1, func() -> void:
			if is_instance_valid(no):
				no.queue_free())
		return p

	## Quadro do clipe (a 30 por segundo) em segundos desde o começo do preparo.
	func quadro(n: float) -> float:
		return n / 30.0 / ritmo

	## Guarda no colosso uma peça que nasce no preparo e é usada na pancada (a pedra na mão, por exemplo).
	func guarda(nome: String, no: Node) -> void:
		chefe.set_meta("vfx_" + nome, no)

	func guardado(nome: String) -> Node:
		var no = chefe.get_meta("vfx_" + nome) if is_instance_valid(chefe) and chefe.has_meta("vfx_" + nome) else null
		return no if is_instance_valid(no) else null

	## Peça que fica entre as duas mãos (ou presa a um osso só, se `outro` for vazio), `acima` m acima delas.
	func nas_maos(um: String, outro: String, acima: float) -> EntreMaos:
		var no := EntreMaos.new()
		no.cena = self
		no.um = um
		no.outro = outro
		no.acima = acima
		mundo.add_child(no)
		no.segue()
		return no

	## Ponto de uma zona no chão do mapa.
	func ponto(i: int = 0, frente: float = 0.0, ao_lado: float = 0.0) -> Vector3:
		var z: PackedFloat32Array = zonas[i]
		var f := Golpes.rumo(z)
		return no_chao(Golpes.centro(z) + f * frente + Vector3(-f.z, 0, f.x) * ao_lado)

	func rumo(i: int = 0) -> Vector3:
		return Golpes.rumo(zonas[i])

	func raio(i: int = 0) -> float:
		return zonas[i][Golpes.A]

	func atraso(i: int = 0) -> float:
		return zonas[i][Golpes.T]

	## O ponto no chão do mapa (ou na altura do colosso, fora do relevo: ponte, Fenda).
	func no_chao(p: Vector3) -> Vector3:
		p.y = chefe.global_position.y if is_instance_valid(chefe) else 0.0
		return Malhas._no_chao(Efeitos._terreno(mundo), p)

	func depois(t: float, c: Callable) -> void:
		C.depois(preparo if is_instance_valid(preparo) else mundo, t, c)

	## Tremor da câmera que cai com a distância até quem está nesta máquina.
	func treme(p: Vector3, forca: float, alcance: float = 30.0) -> void:
		var j = main.get("player")
		if j == null or not is_instance_valid(j):
			return
		var d: float = Vector2(j.global_position.x - p.x, j.global_position.z - p.z).length()
		if d < alcance:
			Fx.shake(forca * (1.0 - 0.75 * d / alcance))

	func som(nome: String, p: Vector3, db: float = 0.0, tom: float = 1.0) -> void:
		Fx.play_em(nome, p, db, 0.05, tom)

	## Os avisos no chão de todas as zonas. `op`: opções de Malhas.aviso; "forcas": força de cada uma; "cada": Array com as
	## opções só daquela zona.
	func avisos(op: Dictionary = {}) -> void:
		var forcas: Array = op.get("forcas", [])
		var cada: Array = op.get("cada", [])
		for i in zonas.size():
			var z: PackedFloat32Array = zonas[i]
			var o := op.duplicate()
			o["forca"] = float(forcas[i]) if i < forcas.size() else 1.0
			if o["forca"] <= 0.0:
				continue  # segunda passada no mesmo lugar: o aviso da primeira já mostra
			if i < cada.size():
				o.merge(cada[i], true)
			if z[Golpes.VEL] > 0.0:
				o["corre"] = z[Golpes.VEL]
			var p := Golpes.centro(z)
			var chao := no_chao(p)
			if not Malhas._segue(mundo, chao):
				o["y"] = chao.y
			Malhas.aviso(preparo if z[Golpes.T] <= 0.0 and z[Golpes.VEL] <= 0.0 else mundo_do_aviso(), z, tempo + z[Golpes.T], pal, o)

	## Réplicas e frentes que correm passam da pancada: o aviso delas não pode sumir junto com o preparo.
	func mundo_do_aviso() -> Node:
		return resto

	var resto: Node3D


## Acompanha as mãos do colosso (ver Cena.nas_maos). Quem criou põe a peça dentro e apaga.
class EntreMaos extends Node3D:
	var cena: Cena
	var um := ""
	var outro := ""
	var acima := 0.0

	func _process(_delta: float) -> void:
		segue()

	func segue() -> void:
		if not is_instance_valid(cena.chefe):
			queue_free()
			return
		var a := cena.osso(um)
		var p := a.origin if outro == "" else (a.origin + cena.osso(outro).origin) * 0.5
		global_position = p + Vector3(0, acima, 0)
		rotation.y = cena.chefe.visual.rotation.y


static func _modulo(kind: String) -> Script:
	if not _modulos.has(kind):
		var p := PASTA + kind + ".gd"
		_modulos[kind] = load(p) if ResourceLoader.exists(p) else null
	return _modulos[kind]


static func _cena(chefe: Node3D, golpe: String, lado: float, ritmo: float, tempo: float, zonas: Array) -> Cena:
	var x := Cena.new()
	x.main = chefe.main
	x.mundo = chefe.main
	x.chefe = chefe
	x.kind_fx = chefe.kind_fx()
	x.pal = VfxColossos.paleta(x.kind_fx)
	x.golpe = golpe
	x.lado = lado
	x.ritmo = ritmo
	x.tempo = tempo
	x.zonas = zonas
	x.furia = chefe.enfurecido()
	return x


## Do aviso até a pancada. Devolve o nó do preparo: quem chama o apaga se o golpe for interrompido.
static func preparar(chefe: Node3D, golpe: String, lado: float, ritmo: float, tempo: float, zonas: Array) -> Node3D:
	if chefe.main == null or not is_instance_valid(chefe.main) or not C.ok(chefe.main):
		return null
	var x := _cena(chefe, golpe, lado, ritmo, tempo, zonas)
	x.preparo = Node3D.new()
	x.preparo.name = "Preparo"
	x.main.add_child(x.preparo)
	x.resto = Node3D.new()
	x.resto.name = "Resto"
	x.main.add_child(x.resto)
	x.preparo.set_meta("resto", x.resto)
	# acabou a pancada: o que era do preparo sai (0,2 s para o aviso apagar) e as réplicas vão até o fim delas
	var fim := 0.0
	for z: PackedFloat32Array in zonas:
		fim = maxf(fim, Golpes.fim(z))
	C.depois(x.preparo, tempo + 0.3, x.preparo.queue_free)
	C.depois(x.resto, tempo + fim + 1.0, x.resto.queue_free)
	var m := _modulo(chefe.kind)
	if m != null:
		m.prepara(x)
	else:
		x.avisos()
	return x.preparo


## Interrompido (tonto ou morto) antes de bater: some tudo o que avisava.
static func cancela(preparo) -> void:
	if preparo == null or not is_instance_valid(preparo):
		return
	var resto = preparo.get_meta("resto") if preparo.has_meta("resto") else null
	if resto != null and is_instance_valid(resto):
		resto.queue_free()
	preparo.queue_free()


static func acertar(chefe: Node3D, golpe: String, lado: float, ritmo: float, zonas: Array) -> void:
	if chefe.main == null or not is_instance_valid(chefe.main) or not C.ok(chefe.main):
		return
	var x := _cena(chefe, golpe, lado, ritmo, 0.0, zonas)
	var m := _modulo(chefe.kind)
	if m != null:
		m.acerta(x)
