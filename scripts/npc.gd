## Personagens do roteiro que ficam na vila ou visitam: Mestra Ilda Ferroa (Sineiros),
## Tobias Quatro-Pés (Caravana do Sal) e a Voz do Poço (Ecos).
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const PernasDePau = preload("res://scripts/pernas_de_pau.gd")
const BarraMundo = preload("res://scripts/barra_mundo.gd")
const Camadas = preload("res://scripts/vfx_camadas.gd")
const VfxObra = preload("res://scripts/vfx_mundo/obra.gd")
const VfxFesta = preload("res://scripts/vfx_mundo/festa.gd")

var kind := "ilda"
var hit_radius := 0.8
var visual: Node3D
var placa: Label3D
var extras: Node3D
## O malho na mão do Ivo.
var _malho: Node3D
## Vida: os mercadores da vila (Ivo, Nena e quem foi resgatado) lutam contra os Enfumados que entram
## na vila (defesa.gd), podem cair e levantam sozinhos depois de LEVANTAR s. O Tobias só é ferido na escolta.
var health := 1.0
var max_health := 1.0
const LUTADORES := ["ivo", "nena", "fia", "quim", "tito", "bia"]
const VIDA_BASE := {"ivo": 260.0, "nena": 220.0}
const VIDA_PADRAO := 180.0
## Segundos caído até se levantar.
const LEVANTAR := 45.0
var caido := false
var levantar_left := 0.0
## Segundos que faltam da animação de se levantar do chão: até lá ninguém o faz andar.
var levantando_left := 0.0
var _rotulo := ""
## As pernas de pau do Tobias (pernas_de_pau.gd).
var pernas: SkeletonModifier3D
## Onde ficou a banca quando a pessoa saiu dela (prender_banca).
var _banca_em := Transform3D.IDENTITY
var _banca_presa := false


func luta() -> bool:
	return kind in LUTADORES


## Vida máxima conforme a oficina (Ivo e Nena ficam mais fortes a cada nível da oficina deles).
func ajustar_vida(nivel_oficina: int = 1) -> void:
	if not luta():
		return
	var antes := max_health
	max_health = float(VIDA_BASE.get(kind, VIDA_PADRAO)) * (1.0 + 0.35 * float(nivel_oficina - 1))
	if caido:
		health = 0.0
	elif antes <= 1.0:
		health = max_health
	else:
		health = minf(max_health, health + (max_health - antes))


func take_damage(amount: float, _from = null) -> void:
	if kind == "tobias" and get_parent().caravana != null:
		get_parent().caravana.ferir(amount)
		return
	if not luta() or caido or Rede.cliente():
		return
	var casa = get_parent().get("abrigo")
	if casa != null and casa.dentro(self):
		return  # dentro de casa, na chuva
	health -= amount
	var m := Modelos.malha(_modelo())
	if m != null:
		Util.flash(m, Color.WHITE)
	var corpo := _modelo()
	var quieto := corpo.get_node_or_null("Anim") as AnimationPlayer if corpo != null else null
	if health > 0.0 and quieto != null and quieto.has_animation("apanhar") and quieto.current_animation == "idle":
		Modelos.tocar(corpo, "apanhar", 0.08)
	if health <= 0.0:
		cair()
		var main = get_parent()
		if main != null and main.has_method("aviso_para_todos"):
			main.aviso_para_todos("%s caiu! Levanta em %d s." % [npc_name().split(",")[0], int(LEVANTAR)], false)


func _modelo() -> Node3D:
	if visual == null or visual.get_child_count() == 0:
		return null
	return visual.get_child(0)


## A banca, o curtume e as peças da oficina ficam no lugar quando a pessoa sai dali para lutar ou se abrigar.
## Tudo em `visual` menos o boneco (filho 0). Chamado enquanto ela está fora: peça nova da oficina também fica.
func prender_banca() -> void:
	if visual == null:
		return
	if not _banca_presa:
		_banca_presa = true
		_banca_em = visual.global_transform
	for i in range(1, visual.get_child_count()):
		var c := visual.get_child(i) as Node3D
		if c != null and not c.top_level:
			var local := c.transform
			c.set_meta("na_banca", local)
			c.top_level = true
			c.global_transform = _banca_em * local


## Voltou para o lugar: as peças andam de novo com a pessoa.
func soltar_banca() -> void:
	if not _banca_presa or visual == null:
		return
	_banca_presa = false
	for i in range(1, visual.get_child_count()):
		var c := visual.get_child(i) as Node3D
		if c != null and c.has_meta("na_banca"):
			c.top_level = false
			c.transform = c.get_meta("na_banca")
			c.remove_meta("na_banca")


## Cai no chão: não luta, não atende e levanta sozinho depois de LEVANTAR s.
func cair() -> void:
	if caido:
		return
	caido = true
	health = 0.0
	levantar_left = LEVANTAR
	var m := _modelo()
	var ap := m.get_node_or_null("Anim") as AnimationPlayer if m != null else null
	if ap != null and ap.has_animation("death"):
		Modelos.tocar(m, "death", 0.05)
	elif m != null:
		m.create_tween().tween_property(m, "rotation:x", -PI / 2.0, 0.35)
	if placa != null:
		_rotulo = placa.text
		placa.text = "%s  ·  caído" % npc_name().split(",")[0]
	# o pó sai quando o corpo chega no chão
	Camadas.depois(self, 0.4, VfxFesta.tombo.bind(get_parent(), global_position, 1.3))


func levantar() -> void:
	if not caido:
		health = max_health
		return
	caido = false
	health = max_health
	levantar_left = 0.0
	var m := _modelo()
	if m != null:
		m.rotation.x = 0.0
		var ap := m.get_node_or_null("Anim") as AnimationPlayer
		var tem: bool = ap != null and ap.has_animation("levantar")
		Modelos.tocar(m, "levantar" if tem else "idle", 0.2)
		levantando_left = ap.get_animation("levantar").length if tem else 0.0
	if placa != null and _rotulo != "":
		placa.text = _rotulo
	VfxObra.levanta(get_parent(), self)


func _process(delta: float) -> void:
	if not luta():
		return
	levantando_left = maxf(0.0, levantando_left - delta)
	if Rede.cliente():  # só a conta que aparece no aviso; quem levanta é o anfitrião
		if caido:
			levantar_left = maxf(0.0, levantar_left - delta)
		return
	if caido:
		levantar_left -= delta
		if levantar_left <= 0.0:
			levantar()
	elif health < max_health:
		# fora de briga, recupera devagar
		health = minf(max_health, health + 4.0 * delta)


func _ready() -> void:
	add_to_group("npcs")
	if luta():
		ajustar_vida(1)
		BarraMundo.criar(self, 2.15, 1.0, Color(0.35, 0.8, 0.35))
	# camada 16: jogadores e Enfumados esbarram neles, os colossos passam (antes travavam a caminhada do colosso)
	collision_layer = 16
	collision_mask = 0
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	Util.collider(self, shape, Vector3(0, 0.9, 0))
	visual = Node3D.new()
	add_child(visual)
	match kind:
		"ilda":
			var ilda := Tripo.personagem(visual, "npc_ilda", 1.65)  # baixinha e larga
			_na_mao(ilda, "arm_martelo_ilda", 0.5, 0.07)  # martelo de afinar sinos
			Util.sign_label(self, "Mestra Ilda  (F)", Vector3(0, 2.4, 0))
		"tobias":
			# pernas-de-pau gigantes da Caravana, com o corpo em cima (modelos do Tripo; chapéu e sacos já vêm no corpo)
			var corpo := Tripo.personagem(visual, "npc_tobias", 1.9)
			pernas = PernasDePau.montar(visual, corpo, 1.9)  # os pés vão nos estribos e as varas dão os passos
			placa = Util.sign_label(self, "Tobias Quatro-Pés  (F)", Vector3(0, 5.2, 0))
			hit_radius = 1.0
		"ivo":
			var ivo := Tripo.personagem(visual, "npc_ivo", 2.15)  # modelo do Tripo (avental e braços já vêm no modelo)
			_malho = _na_mao(ivo, "arm_malho_ivo", 0.75, 0.1)
			placa = Util.sign_label(self, "Ivo Malho, ferreiro  (F)", Vector3(0, 2.5, 0))
		"nena":
			Tripo.personagem(visual, "npc_nena", 1.75)
			# curtume do Tripo (vil_curtume.glb) atrás dela, com a tina, o tear e a bancada abertos para a praça
			# (a gente olha para -Z e os objetos do Tripo para +Z, por isso o meio giro)
			Tripo.objeto(visual, "vil_curtume", Vector3(0, 2.8, 0), PI).position += Vector3(0, 0, 2.2)
			placa = Util.sign_label(self, "Nena Couraça, curtidora  (F)", Vector3(0, 3.2, 0))
		"quadro":
			# quadro de madeira do Tripo (vil_quadro.glb) com os títulos de renome
			Tripo.objeto(visual, "vil_quadro", Vector3(0, 2.4, 0))
			Util.sign_label(self, "Quadro de Renome  (F)", Vector3(0, 2.9, 0))
		"fia":
			Tripo.personagem(visual, "npc_fia", 1.6)
			# banca de troca do Tripo (vil_banca.glb) atrás dela, com toldo, sacos de sal e balança para a praça
			Tripo.objeto(visual, "vil_banca", Vector3(0, 2.6, 0), PI).position += Vector3(0, 0, 1.5)
			placa = Util.sign_label(self, "Dona Fia  (F)", Vector3(0, 3.0, 0))
		"quim":
			Tripo.personagem(visual, "npc_quim", 1.85)
			# roldana e cordas já vêm no modelo do Meshy
			placa = Util.sign_label(self, "Quim  (F)", Vector3(0, 2.4, 0))
		"tito":
			Tripo.personagem(visual, "npc_tito", 1.6)
			# bancada de sapateiro atrás dele e os pares prontos no chão (as botas das armaduras do jogo)
			Tripo.peca(visual, "pr_bancada", 0.8, Vector3(-0.5, 0, 1.15), 0.25)
			for par in [["gibao_la", 0.8, 0.05], ["gibao_casca", 1.1, 0.6]]:
				for i in 2:
					Equipamento.peca_do_kit(visual, par[0], "bota", 0.38, Vector3(par[1] + 0.24 * i, 0, par[2] + 0.05 * i), PI + 0.35 - 0.3 * i)
			placa = Util.sign_label(self, "Tito  (F)", Vector3(0, 2.2, 0))
		"bia":
			Tripo.personagem(visual, "npc_bia", 1.7)
			# caldeirão do chá e as ervas em vaso
			var cha := Tripo.peca(visual, "acp_caldeirao", 0.95, Vector3(0.9, 0, -0.65), 0.6)
			Util.buraco(cha, 0.235, Color(0.36, 0.42, 0.16), Vector3(0, 0.61, 0))
			Tripo.peca(visual, "pr_vaso", 0.5, Vector3(0.55, 0, 0.85), 0.0)
			Tripo.peca(visual, "pr_vaso", 0.4, Vector3(-0.05, 0, 1.05), 2.1)
			placa = Util.sign_label(self, "Bia  (F)", Vector3(0, 2.3, 0))
		"pipa":
			Tripo.personagem(visual, "npc_pipa", 1.45)
			# a vara com lanterna fica fincada do lado de lá da câmera, sem tapar o corpo
			Tripo.peca(visual, "arm_vara_pipa", 1.7, Vector3(-0.6, 0, 0.1), 0.4)
			Util.sign_label(self, "Pipa Faísca, aprendiz  (F)", Vector3(0, 2.1, 0))
		"voz":
			# o poço de pedra (2,2 m de largura) e a criança de névoa flutuando sobre a água (modelos do Tripo)
			Tripo.personagem(visual, "npc_voz_poco", 1.45)
			var crianca := Tripo.personagem(visual, "npc_voz_crianca", 1.0)
			crianca.position.y = 1.45  # acima da trave e da corda do poço
			var mc := Modelos.malha(crianca)
			if mc != null and mc.material_override is StandardMaterial3D:
				var m := mc.material_override as StandardMaterial3D
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color = Color(0.78, 0.74, 1.0, 0.6)  # de névoa: lilás e meio transparente
				m.emission_enabled = true
				m.emission = Color(0.6, 0.5, 0.95)
				m.emission_energy_multiplier = 0.6
			var flutua := crianca.create_tween().set_loops()
			flutua.tween_property(crianca, "position:y", 1.6, 1.8).set_trans(Tween.TRANS_SINE)
			flutua.tween_property(crianca, "position:y", 1.45, 1.8).set_trans(Tween.TRANS_SINE)
			var light := OmniLight3D.new()
			light.light_color = Color(0.5, 0.7, 1.0)
			light.omni_range = 5.0
			light.position = Vector3(0, 1.2, 0)
			add_child(light)
			Util.sign_label(self, "A Voz do Poço  (F)", Vector3(0, 2.85, 0))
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
	ajustar_vida(n)
	if kind == "ivo":
		placa.text = "Ivo Malho, ferreiro  ·  forja nível %d  (F)" % n
		# forja de brasa viva: a cabeça do malho fica em brasa, na mão dele
		if _malho != null:
			Modelos.malha(_malho).material_overlay = _brasa_do_malho() if n >= 3 else null
	else:
		placa.text = "Nena Couraça, curtidora  ·  curtume nível %d  (F)" % n
		# ao lado do curtume, as couraças que cada nível libera, vestidas em barris
		if n >= 2:
			_mostruario("couraca_ferro", Vector3(1.95, 0, 1.5))
			_mostruario("manto_sal", Vector3(2.75, 0, 1.75))
		if n >= 3:
			_mostruario("armadura_eco", Vector3(2.3, 0, 0.6))
			Tripo.peca(extras, "pr_saco_sal", 0.6, Vector3(3.05, 0, 0.8), 2.6, 1200)


## Um barril com o peitoral de uma armadura em cima, virado para a praça.
func _mostruario(id: String, pos: Vector3) -> void:
	Tripo.peca(extras, "pr_barril", 0.62, pos, pos.x * 2.0 + pos.z, 1200)
	Equipamento.peca_do_kit(extras, id, "peitoral", 0.62, pos + Vector3(0, 0.55, 0), PI)


## Ferro em brasa por cima da cabeça do malho (malho_brasa.gdshader).
func _brasa_do_malho() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/malho_brasa.gdshader")
	m.set_shader_parameter("textura", (Modelos.malha(_malho).material_override as StandardMaterial3D).albedo_texture)
	return m


## Objeto do Tripo na mão direita de um personagem com esqueleto (cabo para baixo no arquivo):
## `comp` metros de ponta a ponta, segurado a `pega` metros do pé do cabo.
func _na_mao(modelo: Node3D, arquivo: String, comp: float, pega: float) -> Node3D:
	if Equipamento.anexo(modelo, "RightHand") == null:
		return null
	var n := Tripo.objeto(Equipamento.punho(modelo), arquivo, Vector3(0, comp, 0))
	n.position.y -= pega
	Tripo.VidaNpc.armar(modelo)
	return n
