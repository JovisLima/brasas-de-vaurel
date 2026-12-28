## Mostruário do fogo e do ambiente para o palco `tests/palco_mundo.tscn`: chamas, brasas, fumaça, vaga-lumes e o que voa
## em cada terra. Não é usado no jogo; cada receita chama a mesma função que o jogo chama.
extends RefCounted

const MOSTRA := ["vila", "tocha", "fogueira", "fogueira_azul", "fogueira_roxa", "forja", "brasas", "brasas_cor", "incendio", "chamine",
	"vapor", "pega", "apagando", "vagalumes", "pontos_vivos", "lanterna", "vulcao", "lava", "cinzas_voando", "neve", "folhas", "bau", "flecha"]


static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	var no := Node3D.new()
	no.name = "Fogo_" + nome
	raiz.add_child(no)
	no.global_position = pos
	match nome:
		"vila":
			# os fogos da vila nos modelos deles: tocha da estrada, braseiro da muralha, fogueira da praia, pira e forja
			var Tripo = load("res://scripts/tripo.gd")
			var p := _ponto(no, Vector3(-4.2, 0, 0))
			Tripo.objeto(p, "est_braseiro", Vector3(0, 1.35, 0), 0.4)
			Fx.fogo(p, Vector3(0, 1.32, 0), 0.6)
			Fx.embers(p, Vector3(0, 1.5, 0), 0.15, 5)
			load("res://scripts/vila_arte.gd").braseiro(no, Vector3(-2.6, 0, 0), 1.0, true)
			p = _ponto(no, Vector3(-0.6, 0, 0.4))
			Tripo.peca(p, "pr_fogueira", 0.6, Vector3.ZERO, 0.5)
			Fx.fogo(p, Vector3(0, 0.12, 0), 0.9)
			Fx.embers(p, Vector3(0, 0.3, 0), 0.35, 12)
			p = _ponto(no, Vector3(1.4, 0, 0))
			Tripo.peca(p, "pr_fogareiro", 1.5, Vector3.ZERO, 0.4)
			Fx.fogo(p, Vector3(0, 1.25, 0), 0.9)
			Fx.embers(p, Vector3(0, 1.3, 0), 0.4, 8)
			p = _ponto(no, Vector3(4.0, 0, -0.5))
			Tripo.objeto(p, "vil_forja", Vector3(0, 3.2, 0))
			Fx.embers(p, Vector3(-0.2, 1.2, 0), 0.5, 10)
			Fx.fogo(p, Vector3(-0.2, 0.95, 0.55), 0.75)
		"tocha":
			_haste(no, 1.9, 0.07)
			Fx.fogo(no, Vector3(0, 1.85, 0), 0.75)
			Fx.embers(no, Vector3(0, 2.2, 0), 0.25, 6)
			_haste(no, 1.2, 0.16, Vector3(1.4, 0, 0))
			Fx.fogo(no, Vector3(1.4, 1.15, 0), 0.3)
		"fogueira", "fogueira_azul", "fogueira_roxa":
			var cor: Color = {"fogueira": Color.WHITE, "fogueira_azul": Color(0.45, 0.8, 1.0), "fogueira_roxa": Color(0.7, 0.4, 1.0)}[nome]
			_lenha(no)
			Fx.fogo(no, Vector3(0, 0.1, 0), 1.2, true, 6.0, cor)
			Fx.fogo(no, Vector3(0.4, 0.05, 0.15), 0.7, false, 6.0, cor)
			Fx.embers(no, Vector3(0, 0.5, 0), 0.5, 12)
		"forja":
			for x in [-0.5, 0.0, 0.5]:
				Fx.fogo(no, Vector3(x, 0.8, 0), 0.55)
			_haste(no, 0.85, 0.75)
			Fx.embers(no, Vector3(0, 1.1, 0), 0.6, 14)
		"brasas":
			Fx.embers(no, Vector3(0, 0.3, 0), 0.6, 14)
		"brasas_cor":
			# as dos mascotes: cada um com a cor dele
			for i in 3:
				var bc: CPUParticles3D = Fx.embers(no, Vector3(i * 1.3 - 1.0, 0.4, 0), 0.25, 8)
				bc.color = [Color(0.45, 0.8, 1.0), Color(0.55, 1.0, 0.45), Color(0.8, 0.5, 1.0)][i]
		"incendio":
			var f = load("res://scripts/fogo_no_mapa.gd").new()
			no.add_child(f)
			f.montar([[Vector3(-1.4, 0, 0), 2.6], [Vector3(0.9, 0, 0.5), 3.2], [Vector3(2.2, 0, -0.8), 2.2]], 3.4, true)
			f.definir(1.0)
		"chamine":
			_haste(no, 1.4, 0.4)
			load("res://scripts/vila_viva.gd").new()._fumaca(no, Vector3(0, 1.45, 0))
		"flecha":
			# a dos vigias, acesa no arco, um instante antes de sair
			var fl = load("res://scripts/flecha_fogo.gd").new()
			no.add_child(fl)
			fl.position = Vector3(0.3, 1.0, 0.3)
			fl.rotation = Vector3(0.3, 1.0, 0)
			fl.acender()
		"vapor", "pega":
			_lenha(no)
			var fv = load("res://scripts/fogos_vila.gd").new()
			fv.main = raiz
			if nome == "vapor":
				fv._vapor(pos + Vector3(0, 0.4, 0))
			else:
				Fx.fogo(no, Vector3(0, 0.1, 0), 1.0)
				fv._labareda(pos + Vector3(0, 0.2, 0))
			fv.free()
		"apagando":
			# a mesma chama a 100, 75, 50, 25 e 8 %, com a conta de fogos_vila._mostrar
			var ks := [1.0, 0.75, 0.5, 0.25, 0.08]
			for i in ks.size():
				var k: float = ks[i]
				var malha: MeshInstance3D = Fx.fogo(no, Vector3(i * 1.3 - 2.2, 0.0, 0.0), 0.9).get_child(0)
				malha.scale *= Vector3(lerpf(0.45, 1.0, k), maxf(k * k, 0.001), 1.0)
		"vagalumes":
			var lm = load("res://scripts/luzes_mata.gd").new()
			var v = lm._vaga_lumes()
			v.position = Vector3(0, 0.8, 0)
			no.add_child(v)
			lm.free()
		"pontos_vivos":
			# os de fauna_viva.gd: mata, Charco e Geleira
			var q := QuadMesh.new()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = q
			mm.instance_count = 24
			var cores: Dictionary = load("res://scripts/fauna_viva.gd").CORES_LUZ
			for i in 24:
				mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((i % 8) * 0.8 - 2.8, 0.7 + (i / 8) * 0.7, (i % 3) - 1.0)))
				mm.set_instance_custom_data(i, Color(randf(), randf_range(0.16, 0.3), 0, 0))
				mm.set_instance_color(i, cores.values()[(i / 3) % cores.size()] if i % 6 != 5 else Color(0, 0, 0))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/vagalume.gdshader")
			m.set_shader_parameter("forca", 1.5)
			mi.material_override = m
			no.add_child(mi)
		"lanterna":
			var ln := Node3D.new()
			no.add_child(ln)
			ln.position = Vector3(0, 2.4, 0)
			load("res://scripts/forte_acampamento.gd")._lanterna(ln, "Luz")
			_lenha(no)
			load("res://scripts/forte_acampamento.gd")._faiscas(no, Vector3(0, 0.4, 0))
		"bau":
			no.add_child(load("res://scripts/chest.gd").new())
		"vulcao", "lava", "cinzas_voando", "neve", "folhas":
			var vm = load("res://scripts/vida_mapa.gd").new()
			vm.main = raiz
			no.add_child(vm)
			vm.set_process(false)
			match nome:
				"vulcao":
					vm._vulcao(pos)
				"lava":
					vm.add_child(vm._lago_de_lava(8.0))
				"neve":
					vm._neve(pos, 6.0)
				"folhas":
					vm._folhas(pos, 5.0, Color(0.62, 0.36, 0.14))
				"cinzas_voando":
					vm._montar_brasas()
					for p in [vm._brasas, vm._brasas_fagulhas]:
						if p != null:
							p.global_position = pos + Vector3(0, 1.5, 0)
							p.emitting = true


static func _ponto(no: Node3D, onde: Vector3) -> Node3D:
	var p := Node3D.new()
	no.add_child(p)
	p.position = onde
	return p


static func _haste(no: Node3D, alto: float, raio: float, onde := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = raio
	c.bottom_radius = raio * 1.1
	c.height = alto
	mi.mesh = c
	mi.position = onde + Vector3(0, alto * 0.5, 0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.24, 0.17, 0.12)
	m.roughness = 1.0
	mi.material_override = m
	no.add_child(mi)


static func _lenha(no: Node3D) -> void:
	for i in 5:
		var mi := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.09
		c.bottom_radius = 0.11
		c.height = 1.1
		mi.mesh = c
		mi.rotation = Vector3(1.15, TAU * i / 5.0, 0.0)
		mi.position = Vector3(sin(TAU * i / 5.0), 0.0, cos(TAU * i / 5.0)) * 0.42 + Vector3(0, 0.16, 0)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.14, 0.1)
		m.roughness = 1.0
		mi.material_override = m
		no.add_child(mi)
