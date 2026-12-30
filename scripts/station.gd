## Estações da vila: a Forja (armas e armaduras), o Altar dos Ofícios (trocar de ofício), as bases de torre
## e os terrenos da Serraria e da Pedreira enquanto estão paradas ("lote_serraria", "lote_pedreira").
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
## Cor da serraria e da pedreira paradas: a mesma construção, apagada e empoeirada.
const PARADA := Color(0.72, 0.72, 0.76)

var kind := "forja"
var hit_radius := 1.2
var melhorias: Node3D


func _ready() -> void:
	add_to_group("stations")
	var shape := BoxShape3D.new()
	if kind == "forja":
		shape.size = Vector3(2.8, 2.0, 2.8)
		Util.collider(self, shape, Vector3(0, 1.0, 0))
		# forja do Tripo (vil_forja.glb): fornalha, chaminé, bigorna e bancada num só modelo
		Tripo.objeto(self, "vil_forja", Vector3(0, 3.2, 0))
		var fire := OmniLight3D.new()
		fire.light_color = Color(1.0, 0.5, 0.2)
		fire.omni_range = 6.0
		fire.light_energy = 1.5
		fire.position = Vector3(0, 1.4, 0)
		add_child(fire)
		Util.sign_label(self, "Forja  (F)", Vector3(0, 3.9, 0))
		# fogo da fornalha: sai pela boca dela (soleira a 0,88 m, vão de 0,5 m), mais largo que alto
		Fx.embers(self, Vector3(0, 1.05, -0.35), 0.2, 10)
		Fx.fogo(self, Vector3(-0.02, 0.91, -0.46), 0.42).scale.x = 1.5
	elif kind == "bau_vila":
		# Baú da Vila: o estoque da partida inteira, em quadradinhos (inventario.gd). No coop é de todos.
		shape.size = Vector3(1.7, 1.3, 1.2)
		Util.collider(self, shape, Vector3(0, 0.65, 0))
		Tripo.objeto(self, "vil_bau_partida", Vector3(1.7, 0, 0))
		var luz_b := OmniLight3D.new()
		luz_b.light_color = Color(1.0, 0.8, 0.45)
		luz_b.omni_range = 3.5
		luz_b.light_energy = 0.7
		luz_b.position = Vector3(0, 1.4, 0)
		add_child(luz_b)
		Util.sign_label(self, "Baú da Vila  (F)", Vector3(0, 2.2, 0))
		hit_radius = 1.0
	elif kind.begins_with("lote_"):
		# a construção já está no lugar, parada; ativada (main.ativar_produtora), a structure.gd toma o lugar dela
		var qual := kind.trim_prefix("lote_")
		add_to_group("lotes")
		hit_radius = 1.5
		shape.size = Vector3(3.0, 2.0, 2.4)
		Util.collider(self, shape, Vector3(0, 1.0, 0))
		var obra := Modelos.malha(Tripo.objeto(self, "vil_" + qual, Vector3(4.4, 0, 0)))
		var mat := obra.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = mat.albedo_color * PARADA
		Util.sign_label(self, "%s  ·  parada  (F)" % Game.PRODUTORAS[qual]["nome"], Vector3(0, 5.0, 0))
	elif kind == "base_torre":
		# base de pedra ao lado de um portão: E constrói a torre-brasa aqui
		add_to_group("bases_torre")
		hit_radius = 1.0
		collision_layer = 0
		# alicerce redondo de pedra do Tripo (assets/modelos/tripo/vil_base_torre.glb)
		Tripo.objeto(self, "vil_base_torre", Vector3(2.4, 0.55, 2.4))
		# canteiro de obra no meio (pedras e estacas): cobre a seta pintada no alicerce, que parecia
		# um ícone de interface no chão
		for i in 3:
			var a := TAU * i / 3.0 + 0.4
			var pd := Node3D.new()
			add_child(pd)
			pd.position = Vector3(cos(a) * 0.45, 0.5, sin(a) * 0.45)
			Tripo.objeto(pd, "nat_pedrinha", Vector3(0.7, 0.0, 0.0), a * 2.0)
		for k in 4:
			var b := TAU * k / 4.0 + 0.78
			# estaca de madeira com plaquinha (kit do Meshy), levemente torta
			var estaca := Tripo.peca(self, "kit_estaca_placa", 1.0, Vector3(cos(b) * 0.95, 0.45, sin(b) * 0.95), -b)
			estaca.rotation.z = 0.12 * cos(b)
		Tripo.peca(self, "pr_estandarte", 1.4, Vector3(0.95, 0.4, 0.0), PI / 2.0)
	else:
		shape.size = Vector3(1.2, 2.4, 1.2)
		Util.collider(self, shape, Vector3(0, 1.2, 0))
		# altar do Tripo (vil_altar.glb), com uma fita da cor de cada classe na base
		Tripo.objeto(self, "vil_altar", Vector3(0, 2.8, 0))
		_fitas_do_altar()
		Util.sign_label(self, "Altar das Classes  (F)", Vector3(0, 3.5, 0))


## Uma fita de pano por classe, na cor dela, na borda da base do altar que dá para a câmera: um pano só, com o balanço
## das bandeirinhas da festa (em metros da malha; por isso ela é feita 5 vezes maior e encolhida).
func _fitas_do_altar() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vao := 1.3 / Game.OFICIOS.size()
	var x := -0.65 + vao / 2.0
	for id in Game.OFICIOS:
		var de := Vector3(x - vao * 0.42, 0.26, 0.748)
		var ate := Vector3(x + vao * 0.42, 0.03, 0.79)
		var bico := Vector3(x, 0.09, 0.779)
		x += vao
		st.set_color((Game.OFICIOS[id]["cor"] as Color).lerp(Color(0.5, 0.46, 0.4), 0.3).srgb_to_linear())  # pano gasto
		st.set_normal(Vector3.BACK)
		for p: Vector3 in [de, Vector3(ate.x, de.y, de.z), bico, de, bico, Vector3(de.x, ate.y, ate.z), Vector3(ate.x, de.y, de.z), ate, bico]:
			st.set_uv(Vector2(0, inverse_lerp(de.y, ate.y, p.y)))
			st.add_vertex(p * 5.0)
	var fitas := MeshInstance3D.new()
	fitas.mesh = st.commit()
	fitas.material_override = ShaderMaterial.new()
	fitas.material_override.shader = preload("res://scripts/bandeirinha.gdshader")
	fitas.scale = Vector3.ONE * 0.2
	add_child(fitas)


## A forja ganha peças novas quando a oficina do Ivo sobe de nível.
func set_oficina(n: int) -> void:
	if kind != "forja":
		return
	if melhorias != null:
		melhorias.queue_free()
	melhorias = Node3D.new()
	add_child(melhorias)
	if n >= 2:
		# bancada de trabalho ao lado da forja (a chaminé já vem no modelo)
		Tripo.peca(melhorias, "pr_bancada", 0.9, Vector3(2.4, 0, 0.6), -0.6)
	if n >= 3:
		# braseiro de brasa viva
		Tripo.peca(melhorias, "pr_fogareiro", 0.551, Vector3(-2.6, 0, -0.6), 0.3)
		Fx.embers(melhorias, Vector3(-2.6, 0.6, -0.6), 0.2, 10)
		Fx.fogo(melhorias, Vector3(-2.6, 0.5, -0.6), 0.65, true, 5.0)
