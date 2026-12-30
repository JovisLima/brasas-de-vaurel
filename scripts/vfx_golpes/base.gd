## Visual dos golpes dos colossos: acha o arquivo de cada um (scripts/vfx_golpes/<colosso>.gd) e entrega a ele uma Cena
## com tudo o que o golpe precisa. SÓ VISUAL: roda em cada máquina (o anfitrião manda nome e números, nunca nós) e não
## mexe em vida nem em dano; som e tremor também saem daqui, para o convidado ouvir o mesmo golpe.
##
## Cada arquivo tem duas funções estáticas: `prepara(x)` (do aviso até a pancada; o que ela criar em `x.preparo` some
## se o golpe for interrompido) e `acerta(x)` (da pancada em diante). A troca de fase é o golpe "furia" do kit; a morte é
## uma terceira, `morre(x)`: o corpo já não tem dono (Corpo) e `x.pele()` manda no que acontece com a malha dele.
## Regras do desenho: docs/vfx/colossos/conceito.md.
extends RefCounted

const Golpes = preload("res://scripts/golpes_colossos.gd")
const Malhas = preload("res://scripts/vfx_malhas.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const VfxColossos = preload("res://scripts/vfx_colossos.gd")

const PASTA := "res://scripts/vfx_golpes/"
const SH_MORTE = preload("res://scripts/vfx/corpo_morte.gdshader")
const Miolos = preload("res://scripts/vfx_golpes/miolos.gd")
static var _modulos := {}


## O que sobra do colosso depois de morto: só desenho, no lugar em que ele caiu. Faz as vezes do dono para a Cena.
class Corpo extends Node3D:
	var main: Node
	var modelo: Node3D
	var visual: Node3D
	var kind := ""

	func kind_fx() -> String:
		return kind

	func enfurecido() -> bool:
		return true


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

	var _onde := Vector3.ZERO
	var _frente := Vector3.FORWARD

	## "eco", também na variante elemental.
	func kind() -> String:
		return kind_fx.get_slice(":", 0)

	## Os pés dele, ou onde ele estava, se já se foi (o rescaldo de um golpe dura mais que um colosso que some).
	func onde() -> Vector3:
		if is_instance_valid(chefe):
			_onde = chefe.global_position
		return _onde

	## Osso do colosso (posição e giro no mundo). Sem o osso, o meio do corpo.
	func osso(nome: String) -> Transform3D:
		var esq := esqueleto()
		if esq != null:
			var i := esq.find_bone(nome)
			if i >= 0:
				return esq.global_transform * _postura() * esq.get_bone_global_pose(i)
		return Transform3D(Basis.IDENTITY, onde() + Vector3(0, altura() * 0.5, 0))

	## Quanto o corpo está deitado na ladeira (patas_vivas.gd): fora do modificador, o esqueleto só conta a pose do clipe.
	func _postura() -> Transform3D:
		var patas = chefe.modelo.get("patas")
		return patas.postura if patas != null else Transform3D.IDENTITY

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
	## op: "tam" (1,6 m), "qtd" (18), "vida" (0,55), "cor" (Color), "tex" (sem isso, o tufo que recebe a luz da cena), "cai" (3 m/s²), "raio" (0,7),
	##   "casca" (false; true = só da superfície da bola de `raio`: o que nasce dentro do corpo ninguém vê), "ao_longo" (0; quanto
	##   anda pelo osso, na medida do modelo: o meio da pinça em vez do pulso).
	func po(osso_dele: String, por: float, op: Dictionary = {}) -> CPUParticles3D:
		var no := nas_maos(osso_dele, "", 0.0)
		no.ao_longo = float(op.get("ao_longo", 0.0))
		no.segue()
		var tex := String(op.get("tex", "brasa"))
		var vida := float(op.get("vida", 0.55))
		var p := C.emissor(no, tex, bool(op.get("aditivo", false)), float(op.get("tam", 1.6)), C.n(int(op.get("qtd", 18))), vida)
		if not op.has("tex"):
			p.mesh = Malhas.tufo(float(op.get("tam", 1.6)))
			p.anim_speed_min = 1.0
			p.anim_speed_max = 1.0
		p.one_shot = false
		p.explosiveness = 0.0
		p.local_coords = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE if bool(op.get("casca", false)) else CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = float(op.get("raio", 0.7))
		p.gravity = Vector3(0, -float(op.get("cai", 3.0)), 0)
		p.initial_velocity_max = 0.8
		p.scale_amount_curve = C.curva(0.5, 1.5)
		p.color_ramp = C.rampa(float(op.get("alfa", 0.6)), true)
		var cor: Color = op.get("cor", Malhas._terra(mundo, no.global_position, pal))
		p.color_initial_ramp = C.sorteio([cor, cor.darkened(0.3)], [0.6, 0.4])
		p.emitting = true
		C.depois(p, por, p.set.bind("emitting", false))
		C.depois(no, por + vida + 0.1, no.queue_free)
		return p

	## Um ponto ao acaso na pele em volta do osso, a `raio` m dele, do lado que a câmera vê.
	func na_pele(nome: String, raio: float) -> Vector3:
		var o := osso(nome).origin
		var cam := mundo.get_viewport().get_camera_3d()
		var vista := (cam.global_position - o).normalized() if cam != null else frente()
		var ao_lado := vista.cross(Vector3.UP).normalized()
		return o + vista * raio * 0.75 + (ao_lado * randf_range(-1.0, 1.0) + ao_lado.cross(vista) * randf_range(-0.3, 1.0)) * raio * 0.7

	## Quadro do clipe (a 30 por segundo) em segundos desde o começo do preparo.
	func quadro(n: float) -> float:
		return n / 30.0 / ritmo

	## Guarda no colosso uma peça que nasce no preparo e é usada na pancada (a pedra na mão, por exemplo).
	func guarda(nome: String, no: Node) -> void:
		if is_instance_valid(chefe):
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

	## Para onde ele olha.
	func frente() -> Vector3:
		if is_instance_valid(chefe):
			_frente = Vector3.FORWARD.rotated(Vector3.UP, chefe.visual.rotation.y)
		return _frente

	## Os eixos do corpo dele: x é o ombro direito, -z a barriga.
	func eixos() -> Basis:
		return (chefe.visual as Node3D).global_transform.basis if is_instance_valid(chefe) else Basis.looking_at(_frente)

	## Ponto no chão em volta dele: `ang` rad para a direita da frente, a `r` m.
	func em_volta(ang: float, r: float) -> Vector3:
		return no_chao(onde() + frente().rotated(Vector3.UP, -ang) * r)

	## O ponto no chão do mapa (ou na altura do colosso, fora do relevo: ponte, Fenda).
	func no_chao(p: Vector3) -> Vector3:
		p.y = onde().y
		return Malhas._no_chao(Efeitos._terreno(mundo), p)

	## Malhas.estilhacos que saem do corpo dele (`p` pode ser no alto) e caem até o chão em que ele pisa.
	func lascas(p: Vector3, raio: float, cores: Dictionary, op: Dictionary = {}) -> Node3D:
		return Malhas.estilhacos(mundo, p, raio, cores, Malhas._com({"chao": no_chao(p).y}, op))

	## Só na morte: os materiais do corpo, já com o shader do fim (scripts/vfx/corpo_morte.gdshader ou o da pele elemental),
	## e o que não é corpo (corrente, fitas, marcas), que some quando ele se desfaz.
	var peles: Array[ShaderMaterial] = []
	var soltos: Array[Node3D] = []

	func pele(nome: String, valor: Variant) -> void:
		for m in peles:
			m.set_shader_parameter(nome, valor)

	## Leva um valor da pele de `de` a `ate` em `dura` s, a partir de `atraso`.
	func pele_vai(nome: String, de: float, ate: float, dura: float, atraso: float = 0.0, jeito: int = Tween.TRANS_LINEAR) -> void:
		if not is_instance_valid(chefe):
			return
		var t := chefe.create_tween()
		if atraso > 0.0:
			t.tween_interval(atraso)
		t.tween_method(func(v: float) -> void: pele(nome, v), de, ate, dura).set_trans(jeito).set_ease(Tween.EASE_IN_OUT)

	## O corpo racha a partir de `t` s e vira blocos de `tam` m. `op`: os uniforms quebra_* sem o prefixo ("de", "corre",
	## "racha", "acaso", "vai", "tomba", "some", "calor", "esfria", "cor", "grosso", "mingua"), "dentro" (Color do avesso da
	## casca) e "miolo" (Dictionary: "cor_a"/"cor_b" das pedras de dentro, "materia", "achata" = quanto elas são baixas; {} = as
	## da paleta). Sem "miolo", é oco.
	func quebra(t: float, tam: float, op: Dictionary = {}) -> void:
		var some := float(op.get("some", 3.2))
		if op.has("miolo"):
			_miolos(t, op["miolo"], some + 2.6)
		for n in op:
			if n != "miolo":
				pele("dentro_cor" if n == "dentro" else "quebra_" + String(n), op[n])
		depois(t, func() -> void:
			pele("quebra_tam", tam)
			some_o_resto()
			pele_vai("quebra_t", 0.0, some + 2.4, some + 2.4))

	## As pedras de dentro (miolos.gd), cada uma no seu osso, prontas para cair com os blocos.
	func _miolos(t: float, op: Dictionary, vida: float) -> void:
		var dado: Dictionary = Miolos.TUDO.get(kind(), {})
		if dado.is_empty():
			return
		var m := Malhas._mat("corpo_miolo", pal, op)
		Malhas._por_materia(m, pal, op, mundo, chefe.global_position)
		for nome in ["pe_mundo", "chao_plano"]:
			m.set_shader_parameter(nome, peles[0].get_shader_parameter(nome) if not peles.is_empty() else chefe.global_position)
		peles.append(m)
		depois(t, func() -> void:
			var esq := esqueleto()
			if esq == null:
				return
			var pts: Array = dado["pontos"]
			@warning_ignore("integer_division")
			var n := pts.size() / 5
			var mm := Malhas._multi(Malhas._malha("pedregulho"), maxi(40, n / 2) if C.baixa() else n)
			var esc := esq.global_transform.basis.get_scale().x
			var chato := float(op.get("achata", 1.0))
			for i in mm.instance_count:
				var o := esq.find_bone(dado["ossos"][int(pts[i * 5])])
				var p := esq.global_transform * esq.get_bone_global_pose(o) * Vector3(pts[i * 5 + 1], pts[i * 5 + 2], pts[i * 5 + 3])
				var r := float(pts[i * 5 + 4]) * esc
				var giro := Basis(Quaternion.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU)))
				mm.set_instance_transform(i, Transform3D(giro * Basis.from_scale(Vector3(randf_range(0.85, 1.2), randf_range(0.85, 1.1) * chato, randf_range(0.85, 1.2)) * r), p))
				mm.set_instance_custom_data(i, Color(randf(), 0, 0))
			var no := Malhas._no_multi(mundo, mm, m, AABB(chefe.global_position - Vector3(25, 10, 25), Vector3(50, 40, 50)))
			no.name = "Miolos"
			if not C.baixa():
				no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			C.depois(no, vida, no.queue_free))

	## O corpo emperra (geada, ferrugem): de `t` s em diante a animação desacelera e, `dura` s depois, trava na pose em que estiver.
	func congela(t: float, dura: float) -> void:
		var toca := chefe.modelo.get("_ap") as AnimationPlayer if chefe.modelo != null else null
		if toca == null:
			return
		var tw := chefe.create_tween()
		tw.tween_interval(maxf(0.01, t))
		tw.tween_property(toca, "speed_scale", 0.0, dura).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

	func some_o_resto() -> void:
		for n in soltos:
			if is_instance_valid(n):
				n.visible = false

	func depois(t: float, c: Callable) -> void:
		C.depois(preparo if is_instance_valid(preparo) else mundo, t, c)

	## Tremor da câmera que cai com a distância até quem está nesta máquina.
	func treme(p: Vector3, forca: float, alcance: float = 30.0) -> void:
		treme_em(main, p, forca, alcance)

	static func treme_em(onde_estou: Node, p: Vector3, forca: float, alcance: float) -> void:
		var j = onde_estou.get("player")
		if j == null or not is_instance_valid(j):
			return
		var d: float = Vector2(j.global_position.x - p.x, j.global_position.z - p.z).length()
		if d < alcance:
			Fx.shake(forca * (1.0 - 0.75 * d / alcance))

	func som(nome: String, p: Vector3, db: float = 0.0, tom: float = 1.0) -> void:
		Fx.play_colosso(nome, p, db - 3.0, 0.05, tom)

	## A garganta dele: "voz" (o esforço de um golpe), "furia" ou "morte" (sons <colosso>_voz, <colosso>_furia...).
	func voz(qual: String = "voz", db: float = 0.0, tom: float = 1.0) -> void:
		som(kind() + "_" + qual, onde() + Vector3(0, altura() * 0.85, 0), db, tom)

	## O corpo antes da pancada: a voz do esforço no começo e o braço cortando o ar perto do fim. `como`: a linha do golpe em
	## ESFORCO, no módulo: [tom da voz, tom do vento, chance da voz]; tom 0 = calado.
	func esforco(como: Array) -> void:
		var chance: float = como[2] if como.size() > 2 else 0.7
		if float(como[0]) > 0.0 and randf() < chance:
			depois(tempo * 0.22, func() -> void: voz("voz", -1.0 if furia else -3.0, float(como[0]) * (1.06 if furia else 1.0)))
		if float(como[1]) > 0.0:
			depois(maxf(0.0, tempo - 0.42 / float(como[1])), func() -> void: som("colosso_vento", onde() + frente() * 3.0 + Vector3(0, altura() * 0.4, 0), 3.0, float(como[1])))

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
	var ao_longo := 0.0

	func _process(_delta: float) -> void:
		segue()

	func segue() -> void:
		if not is_instance_valid(cena.chefe):
			queue_free()
			return
		var a := cena.osso(um)
		var p := a.origin + a.basis.y * ao_longo
		if outro != "":
			var b := cena.osso(outro)
			p = (p + b.origin + b.basis.y * ao_longo) * 0.5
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
	x.frente()
	x.onde()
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
		x.esforco(m.ESFORCO.get(golpe, [1.0, 1.0]))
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


## Um pé do colosso `kind` encostou no chão (rastros.gd acha o quadro): a pancada surda, o som do que ele é feito e o chão
## que treme para quem está perto. PASSO, no módulo: [som, volume, tom, tom da pancada, força do tremor].
static func passo(main: Node, kind: String, onde: Vector3) -> void:
	var m := _modulo(kind)
	if m == null or not C.ok(main):
		return
	var como: Array = m.PASSO
	Fx.play_colosso("colosso_passo", onde, -8.0, 0.08, float(como[3]))
	Fx.play_colosso(String(como[0]), onde, float(como[1]), 0.1, float(como[2]))
	Cena.treme_em(main, onde, float(como[4]), 24.0)


## Um toque leve entre uma pancada e outra, de quem anda com muitas patas (rastros.gd).
static func toque(main: Node, kind: String, onde: Vector3) -> void:
	var m := _modulo(kind)
	if m != null and C.ok(main):
		Fx.play_colosso(String(m.PASSO[0]), onde, float(m.PASSO[1]) - 2.0, 0.14, float(m.PASSO[2]) * 1.3)


## A fúria que fica: de tempos em tempos escapa do corpo um pouco do que ele é (no módulo, `em_furia(x)`), até ele morrer.
## Roda em cada máquina; parado quando ele está longe da câmera, escondido ou calado.
static func aura(chefe: Node3D) -> Node:
	var m := _modulo(chefe.kind)
	if m == null or not C.ok(chefe.main):
		return null
	var rel := Timer.new()
	rel.wait_time = 1.9 if C.baixa() else 1.15
	rel.autostart = true
	rel.timeout.connect(func() -> void:
		if chefe.is_queued_for_deletion() or not chefe.visual.is_visible_in_tree() or chefe.stun_left > 0.0:
			return
		var cam := chefe.get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_squared_to(chefe.global_position) > 70.0 * 70.0:
			return
		m.em_furia(_cena(chefe, "aura", 1.0 if randf() < 0.5 else -1.0, 1.0, 0.0, [])))
	return rel


static func em_furia(_x: Cena) -> void:
	pass


## Um momento da luta que não é golpe (a concha quebra, o rugido volta para dentro, o véu se rompe), em cada máquina: o
## desenho está no módulo do colosso, `acontece(x)`, com o nome dele em x.golpe.
static func evento(chefe: Node3D, qual: String) -> void:
	var m := _modulo(chefe.kind)
	if m != null and is_instance_valid(chefe.main) and C.ok(chefe.main):
		m.acontece(_cena(chefe, qual, 1.0, 1.0, 0.0, []))


static func acontece(_x: Cena) -> void:
	pass


## A morte. Solta o `visual` do colosso (o nó dele já pode sumir), congela no fim do clipe "morrer" e entrega a `morre(x)`
## do módulo, com x.tempo = duração do clipe. Falso = este não tem morte própria.
static func morrer(visual: Node3D, kind: String, main: Node) -> bool:
	var m := _modulo(kind.get_slice(":", 0))
	if m == null or visual.has_meta("desintegrando") or not C.ok(main):
		return false
	var dono := Corpo.new()
	dono.name = "ColossoCaido"
	dono.main = main
	dono.kind = kind
	main.add_child(dono)
	dono.global_position = visual.global_position
	visual.set_meta("desintegrando", true)
	visual.reparent(dono, true)
	dono.visual = visual
	for n in visual.get_children():
		if n.has_method("morrer"):
			dono.modelo = n
	var x := _cena(dono, "morte", 1.0, 1.0, 0.0, [])
	_despir(visual, x)
	if dono.modelo != null:
		x.tempo = dono.modelo.morrer()
	m.morre(x)
	return true


## Troca os materiais do corpo pelos do fim e separa o que não é corpo. Partículas param, luzes apagam.
static func _despir(visual: Node3D, x: Cena) -> void:
	var pe := x.chefe.global_position
	# o chão em volta, como um plano: os pedaços param nele também na ladeira
	var plano := Vector3.ZERO
	var d := 6.0
	var h := [x.no_chao(pe + Vector3(d, 0, 0)).y, x.no_chao(pe - Vector3(d, 0, 0)).y, x.no_chao(pe + Vector3(0, 0, d)).y, x.no_chao(pe - Vector3(0, 0, d)).y]
	plano.x = clampf((h[0] - h[1]) / (2.0 * d), -0.5, 0.5)
	plano.y = clampf((h[2] - h[3]) / (2.0 * d), -0.5, 0.5)
	for n: Node in visual.find_children("*", "", true, false):
		if n is CPUParticles3D or n is GPUParticles3D:
			n.set("emitting", false)
		elif n is Light3D:
			n.create_tween().tween_property(n, "light_energy", 0.0, 1.2)
		elif n is GeometryInstance3D:
			var g := n as GeometryInstance3D
			g.material_overlay = null
			var src := g.material_override as ShaderMaterial
			if not n is MeshInstance3D or src == null or not (src.has_meta("morte") or src.get_shader_parameter("relevo") != null):
				x.soltos.append(g)
				continue
			var fim := src.duplicate() as ShaderMaterial
			fim.shader = src.get_meta("morte") if src.has_meta("morte") else SH_MORTE
			for par in [["pe_mundo", pe], ["chao_plano", plano], ["brilho", 0.0], ["preparo", 0.0],
					["derrete_alto", x.altura()], ["toma_alto", x.altura()], ["come_alto", x.altura()]]:
				fim.set_shader_parameter(par[0], par[1])
			if fim.get_shader_parameter("ruidos") == null:  # quem já tem veios próprios morre com o mesmo desenho
				fim.set_shader_parameter("ruidos", Malhas._tex("vfx_ruidos"))
			var est = fim.get_shader_parameter("est")
			if est is Vector3:  # morto no estouro da concha: as fendas não ficam presas no clarão
				fim.set_shader_parameter("est", Vector3(est.x, est.y, minf(est.z, 1.0)))
			g.material_override = fim
			g.set_instance_shader_parameter("progresso", 0.0)
			# os pedaços voam para fora da caixa da malha
			(g as MeshInstance3D).extra_cull_margin = 10.0
			x.peles.append(fim)


static func acertar(chefe: Node3D, golpe: String, lado: float, ritmo: float, zonas: Array) -> void:
	if chefe.main == null or not is_instance_valid(chefe.main) or not C.ok(chefe.main):
		return
	var x := _cena(chefe, golpe, lado, ritmo, 0.0, zonas)
	var m := _modulo(chefe.kind)
	if m != null:
		m.acerta(x)
