## Personagens do roteiro que ficam na vila ou visitam: Mestra Ilda Ferroa (Sineiros),
## Tobias Quatro-Pés (Caravana do Sal) e a Voz do Poço (Ecos).
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Equipamento = preload("res://scripts/equipamento.gd")

var kind := "ilda"
var hit_radius := 0.8
var visual: Node3D
var placa: Label3D
var extras: Node3D
## Só o Tobias pode ser ferido (durante a escolta da Caravana).
var health := 1.0
var max_health := 1.0


func take_damage(amount: float, _from: Node3D = null) -> void:
	if kind == "tobias" and get_parent().caravana != null:
		get_parent().caravana.ferir(amount)


func _ready() -> void:
	add_to_group("npcs")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	Util.collider(self, shape, Vector3(0, 0.9, 0))
	visual = Node3D.new()
	add_child(visual)
	match kind:
		"ilda":
			var ilda := Tripo.personagem(visual, "npc_ilda", 1.65)  # baixinha e larga
			_na_mao(ilda, "arm_martelo_ilda", 0.6, 0.08)  # martelo de afinar sinos
			Util.sign_label(self, "Mestra Ilda  (E)", Vector3(0, 2.4, 0))
		"tobias":
			# pernas-de-pau gigantes da Caravana, com o corpo em cima (modelos do Tripo; chapéu e sacos já vêm no corpo)
			Tripo.personagem(visual, "npc_tobias_pernas", 2.2)
			var corpo := Tripo.personagem(visual, "npc_tobias", 1.9)
			corpo.position.y = 2.05  # pés nos estribos do topo das pernas-de-pau
			Util.sign_label(self, "Tobias Quatro-Pés  (E)", Vector3(0, 5.2, 0))
			hit_radius = 1.0
		"ivo":
			var ivo := Tripo.personagem(visual, "npc_ivo", 2.15)  # modelo do Tripo (avental e braços já vêm no modelo)
			_na_mao(ivo, "arm_malho_ivo", 0.95, 0.12)
			placa = Util.sign_label(self, "Ivo Malho, ferreiro  (E)", Vector3(0, 2.5, 0))
		"nena":
			Tripo.personagem(visual, "npc_nena", 1.75)
			# curtume do Tripo (vil_curtume.glb) atrás dela: varal de couros, tina e bancada
			Tripo.objeto(visual, "vil_curtume", Vector3(0, 2.8, 0), PI).position += Vector3(0, 0, -2.2)
			placa = Util.sign_label(self, "Nena Couraça, curtidora  (E)", Vector3(0, 3.2, 0))
		"quadro":
			# quadro de madeira do Tripo (vil_quadro.glb) com os títulos de renome
			Tripo.objeto(visual, "vil_quadro", Vector3(0, 2.4, 0))
			Util.sign_label(self, "Quadro de Renome  (E)", Vector3(0, 2.9, 0))
		"fia":
			Tripo.personagem(visual, "npc_fia", 1.6)
			# banca de troca do Tripo (vil_banca.glb) atrás dela, com toldo, sacos de sal e balança
			Tripo.objeto(visual, "vil_banca", Vector3(0, 2.6, 0), PI).position += Vector3(0, 0, -1.6)
			placa = Util.sign_label(self, "Dona Fia  (E)", Vector3(0, 3.0, 0))
		"quim":
			Tripo.personagem(visual, "npc_quim", 1.85)
			Util.mesh(visual, Util.cyl(0.25, 0.25, 0.12, 12), Color(0.45, 0.45, 0.5), Vector3(0.6, 1.0, 0), 0.0).rotation.z = PI / 2.0  # roldana
			Util.mesh(visual, Util.box(Vector3(0.08, 0.08, 0.7)), Color(0.55, 0.4, 0.25), Vector3(-0.42, 0.9, 0))  # chave
			placa = Util.sign_label(self, "Quim  (E)", Vector3(0, 2.4, 0))
		"tito":
			Tripo.personagem(visual, "npc_tito", 1.6)
			Util.mesh(visual, Util.box(Vector3(0.8, 0.5, 0.5)), Color(0.4, 0.28, 0.18), Vector3(0.95, 0.25, 0))  # banco
			for i in 2:
				Util.mesh(visual, Util.box(Vector3(0.14, 0.12, 0.3)), Color(0.3, 0.2, 0.12), Vector3(0.8 + 0.3 * i, 0.56, 0))  # botas
			placa = Util.sign_label(self, "Tito  (E)", Vector3(0, 2.2, 0))
		"bia":
			Tripo.personagem(visual, "npc_bia", 1.7)
			Modelos.add(visual, "natureza/plant_bush", 2.0, Vector3(0.9, 0, 0.3))
			Util.mesh(visual, Util.cyl(0.18, 0.14, 0.3, 10), Color(0.55, 0.4, 0.3), Vector3(-0.8, 0.15, 0.2))  # chaleira
			Util.mesh(visual, Util.sphere(0.12), Color(0.5, 0.85, 0.5), Vector3(-0.8, 0.4, 0.2), 1.2)
			placa = Util.sign_label(self, "Bia  (E)", Vector3(0, 2.3, 0))
		"pipa":
			Tripo.personagem(visual, "npc_pipa", 1.35)  # modelo do Tripo sem esqueleto: fica parada
			# a vara com lanterna fica fincada do lado dela (sem esqueleto, ela não segura)
			Tripo.peca(visual, "arm_vara_pipa", 1.7, Vector3(0.55, 0, 0.1), 0.4)
			Util.sign_label(self, "Pipa Faísca, aprendiz  (E)", Vector3(0, 2.1, 0))
		"voz":
			# o poço de pedra (2,2 m de largura) e a criança de névoa flutuando sobre a água (modelos do Tripo)
			Tripo.personagem(visual, "npc_voz_poco", 1.45)
			var crianca := Tripo.personagem(visual, "npc_voz_crianca", 1.0)
			crianca.position.y = 1.15
			var mc := Modelos.malha(crianca)
			if mc != null and mc.material_override is StandardMaterial3D:
				var m := mc.material_override as StandardMaterial3D
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(0.78, 0.74, 1.0, 0.6)  # de névoa: lilás e meio transparente
				m.emission_enabled = true
				m.emission = Color(0.6, 0.5, 0.95)
				m.emission_energy_multiplier = 0.6
			var flutua := crianca.create_tween().set_loops()
			flutua.tween_property(crianca, "position:y", 1.3, 1.8).set_trans(Tween.TRANS_SINE)
			flutua.tween_property(crianca, "position:y", 1.15, 1.8).set_trans(Tween.TRANS_SINE)
			var light := OmniLight3D.new()
			light.light_color = Color(0.5, 0.7, 1.0)
			light.omni_range = 5.0
			light.position = Vector3(0, 1.2, 0)
			add_child(light)
			Util.sign_label(self, "A Voz do Poço  (E)", Vector3(0, 2.0, 0))
			hit_radius = 1.1


func npc_name() -> String:
	match kind:
		"ilda":
			return "Mestra Ilda Ferroa"
		"tobias":
			return "Tobias Quatro-Pés"
		"ivo":
			return "Ivo Malho"
		"nena":
			return "Nena Couraça"
		"pipa":
			return "Pipa Faísca"
		"quadro":
			return "o Quadro de Renome"
		"fia", "quim", "tito", "bia":
			return String(get_parent().resgates.PESSOAS[kind]["nome"])
	return "A Voz do Poço"


## Ivo e Nena: a oficina sobe de nível e ganha peças novas em volta deles.
func set_oficina(n: int) -> void:
	if kind != "ivo" and kind != "nena":
		return
	if extras != null:
		extras.queue_free()
	extras = Node3D.new()
	visual.add_child(extras)
	if kind == "ivo":
		placa.text = "Ivo Malho, ferreiro  ·  forja nível %d  (E)" % n
		if n >= 3:
			Util.mesh(extras, Util.box(Vector3(0.2, 0.2, 0.25)), Color(1.0, 0.5, 0.15), Vector3(0.42, 0.95, -0.45), 3.0)  # malho em brasa
	else:
		placa.text = "Nena Couraça, curtidora  ·  curtume nível %d  (E)" % n
		if n >= 2:
			# varal com couros secando
			Modelos.add(extras, "sobrevivencia/fence", 3.0, Vector3(1.8, 0, -0.6), 1.3)
			for i in 2:
				Util.mesh(extras, Util.box(Vector3(0.6, 0.7, 0.04)), Color(0.55, 0.38, 0.22), Vector3(1.75, 0.9, -0.95 + 0.7 * i)).rotation.y = 1.3
		if n >= 3:
			# tear com fios de sal e brasa
			for side in [-1.0, 1.0]:
				Util.mesh(extras, Util.box(Vector3(0.1, 1.5, 0.1)), Color(0.45, 0.32, 0.2), Vector3(-1.9, 0.75, 0.3 * side - 0.8))
			for i in 5:
				Util.mesh(extras, Util.box(Vector3(0.03, 1.2, 0.03)), Color(1.0, 0.55, 0.2) if i % 2 == 0 else Color(0.95, 0.8, 0.88), Vector3(-1.9, 0.8, -1.05 + 0.12 * i), 2.0)


## Objeto do Tripo na mão direita de um personagem com esqueleto (cabo para baixo no arquivo):
## `comp` metros de ponta a ponta, segurado a `pega` metros do pé do cabo.
func _na_mao(modelo: Node3D, arquivo: String, comp: float, pega: float) -> void:
	if Equipamento.anexo(modelo, "RightHand") == null:
		return
	var p := Equipamento.punho(modelo)
	Tripo.objeto(p, arquivo, Vector3(0, comp, 0)).position.y -= pega
