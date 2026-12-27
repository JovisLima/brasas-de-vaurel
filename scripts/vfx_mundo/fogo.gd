## Mostruário do fogo e do ambiente para o palco `tests/palco_mundo.tscn`: chamas, brasas, fumaça, vaga-lumes e o que voa
## em cada terra. Não é usado no jogo; cada receita chama a mesma função que o jogo chama.
extends RefCounted

const MOSTRA := ["tocha", "fogueira", "fogueira_azul", "fogueira_roxa", "forja", "brasas", "brasas_centelha", "incendio", "chamine",
	"vapor", "pega", "vagalumes", "vulcao", "cinzas_voando", "neve", "folhas", "bau"]


static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	var no := Node3D.new()
	no.name = "Fogo_" + nome
	raiz.add_child(no)
	no.global_position = pos
	match nome:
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
		"brasas_centelha":
			var p: CPUParticles3D = Fx.embers(no, Vector3(0, 0.3, 0), 0.8, 14)
			load("res://scripts/palco_lobby.gd").virar_centelhas(p)
		"incendio":
			var f = load("res://scripts/fogo_no_mapa.gd").new()
			no.add_child(f)
			f.montar([[Vector3(-1.4, 0, 0), 2.6], [Vector3(0.9, 0, 0.5), 3.2], [Vector3(2.2, 0, -0.8), 2.2]], 3.4, true)
			f.definir(1.0)
		"chamine":
			_haste(no, 1.4, 0.4)
			load("res://scripts/vila_viva.gd").new()._fumaca(no, Vector3(0, 1.45, 0))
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
		"vagalumes":
			var lm = load("res://scripts/luzes_mata.gd").new()
			var v = lm._vaga_lumes()
			v.position = Vector3(0, 0.8, 0)
			no.add_child(v)
			lm.free()
		"vulcao", "cinzas_voando", "neve", "folhas":
			var vm = load("res://scripts/vida_mapa.gd").new()
			vm.main = raiz
			no.add_child(vm)
			vm.set_process(false)
			match nome:
				"vulcao":
					vm._vulcao(pos)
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
		"bau":
			var b = load("res://scripts/chest.gd").new()
			no.add_child(b)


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
