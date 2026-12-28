## Árvore (madeira) ou rocha (pedra). Cada golpe rende material; depois de esgotada, volta a crescer.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const VfxColeta = preload("res://scripts/vfx_mundo/coleta.gd")
const Perigo = preload("res://scripts/perigo.gd")

## Modelos do Tripo (assets/modelos/tripo/): pinheiro e árvore copada, rocha redonda e rocha em pilha.
const ARVORES := ["rec_arvore_a", "rec_arvore_b"]
const ROCHAS := ["rec_rocha_a", "rec_rocha_b"]
## Árvores de cada terra (lote 6 do Tripo). Sem terra: a árvore copada.
const ARVORE_BIOMA := {
	"gelo": ["nat_arvore6", "nat_arvore2", "nat_arvore4"], "cinzas": ["nat_arvore_queimada", "nat_arvore_brasa", "nat_arvore1"],
	"bosque": ["nat_arvore7b", "nat_arvore_mata_inclinada", "nat_arvore4b", "nat_arvore_betula"], "campina": ["nat_arvore7", "nat_arvore7c", "nat_arvore_betula", "nat_arvore_flor_rosa"],
	"canion": ["nat_arvore_seca_espinho", "nat_arvore_seca_torta", "nat_arvore5"], "pedreira": ["nat_arvore4b", "nat_arvore_abeto", "nat_arvore_retorcida"],
	"salinas": ["nat_arvore_oliveira", "nat_arvore3"], "charco": ["nat_arvore_brejo_chorao", "nat_arvore_brejo_mangue", "nat_arvore_brejo_barbas", "nat_arvore_brejo_alta"],
	"vila": ["nat_arvore7", "nat_arvore7b"]}
## Pedras de cada terra: [arquivo, altura no jogo]. A do material da terra (ferro, obsidiana, gelo, eco) aparece.
const ROCHA_BIOMA := {
	"pedreira": [["rec_veio_ferro", 2.0], ["rec_rocha_b", 2.4]], "canion": [["rec_rocha_canion", 2.2], ["rec_cristal_eco", 2.2]],
	"cinzas": [["rec_obsidiana", 2.1], ["nat_pedra_lava", 1.6]], "gelo": [["rec_bloco_gelo", 2.0], ["nat_pedra_neve", 1.8]],
	"bosque": [["rec_rocha_musgo", 1.8], ["rec_rocha_a", 0.0]], "charco": [["rec_rocha_musgo", 1.8]],
	"salinas": [["nat_rocha_areia", 1.7], ["nat_kr_areia", 0.0]]}
## Pedras do kit de rochas (kitrochas.fbx): achatadas, medidas pela largura (~2,3 m) e não pela altura.
const ROCHA_KIT := ["rec_rocha_a", "rec_rocha_b", "rec_rocha_musgo", "rec_rocha_canion", "nat_pedra_neve", "nat_pedra_lava", "nat_kr_areia", "nat_kr_neve", "nat_kr_lava"]
## Sal de cada terra: o sal-cristal rosado nas Salinas e a crosta de enxofre nas Cinzas.
const SAL_BIOMA := {"salinas": ["rec_sal_rosa", 2.2], "cinzas": ["rec_enxofre", 1.3]}
## Árvores mais largas que altas (a copa), que ficam um pouco mais baixas para caber no lugar.
const ALTURA_ARVORE := {"nat_macieira": 0.8, "nat_arvore_vila": 0.8, "nat_zimbro_canion": 0.75, "nat_arvore_sal": 0.9, "nat_acacia_canion": 0.9,
	"nat_arvore_seca_torta": 0.75, "nat_arvore_oliveira": 0.75, "nat_arvore_retorcida": 0.85,
	"nat_arvore_brejo_alta": 1.25}

const YIELD_PER_HIT := 2
const REGROW_TIME := 40.0

var kind := "madeira"
## Bioma onde nasceu: muda a árvore (pinheiro com neve na Geleira, árvore queimada nas Cinzas).
var bioma := ""
## Tamanho desta árvore/rocha (1 = normal). Vem de main.porte_de(), sorteado pela posição.
var porte := 1.0
var max_hits := 4
var hits_left := 4:
	set(v):
		hits_left = v
		set_process(v <= 0)  # só quem está para renascer conta o tempo (são ~300 no mapa)
var hit_radius := 0.7
var regrow_left := 0.0
## Socos de mãos nuas guardados (a cada Game.GOLPES_MAOS sai 1 material).
var socos := 0
var visual: Node3D
var shape_node: CollisionShape3D
var main_mesh: MeshInstance3D
var base_color := Color.WHITE
## Arquivo do modelo sorteado: dele saem a matéria e a copa do efeito (vfx_mundo/coleta.gd).
var modelo := ""
## O corpo parado, e o movimento que está fazendo agora (balanço da batida, tombo, brota).
var _repouso := Transform3D.IDENTITY
var _mexe: Tween


func _ready() -> void:
	collision_layer = 64  # cenário: segura jogadores e Enfumados; os colossos passam por cima
	add_to_group("recursos")
	add_to_group("hittable")
	visual = Node3D.new()
	add_child(visual)
	if kind == "madeira":
		base_color = Color(0.4, 0.28, 0.18)
		var nome_arv: String = _sorteio(ARVORE_BIOMA[bioma]) if ARVORE_BIOMA.has(bioma) else String(ARVORES[1])
		var arvore := Tripo.objeto(visual, nome_arv, Vector3(0, 5.4 * porte * float(ALTURA_ARVORE.get(nome_arv, 1.0)), 0), 0.0, 4500)
		main_mesh = Modelos.malha(arvore)
		modelo = nome_arv
		_vestir_arvore(nome_arv)
		var shape := CylinderShape3D.new()
		shape.radius = 0.35 * clampf(porte, 0.7, 1.3)
		shape.height = 3.0
		shape_node = Util.collider(self, shape, Vector3(0, 1.5, 0))
		max_hits = 4
		hit_radius = 0.6 * clampf(porte, 0.8, 1.3)
	elif kind == "sal":
		base_color = Color(0.95, 0.82, 0.9)
		# sal-cristal do Tripo (rec_sal.glb)
		var sal: Array = SAL_BIOMA.get(bioma, ["rec_sal", 1.95])
		modelo = sal[0]
		main_mesh = Modelos.malha(Tripo.objeto(visual, sal[0], Vector3(0, float(sal[1]) * randf_range(0.92, 1.08), 0), 0.0, 1500))
		var shape := CylinderShape3D.new()
		shape.radius = 0.5
		shape.height = 1.8
		shape_node = Util.collider(self, shape, Vector3(0, 0.9, 0))
		max_hits = 4
		hit_radius = 0.7
	else:
		base_color = Color(0.5, 0.5, 0.53)
		var nome: String = ROCHAS[_sorteio([0, 1])]
		var alto := 0.0
		if ROCHA_BIOMA.has(bioma):
			var esc: Array = _sorteio(ROCHA_BIOMA[bioma])
			nome = esc[0]
			alto = float(esc[1])
		# pedra do kit com ~2,3 m de largura ou a pedra da terra (minério, gelo, eco) pela altura
		var tam := Vector3(0, alto * porte, 0) if alto > 0.0 and not nome in ROCHA_KIT else Vector3(2.3 * porte, 0, 0)
		var rocha := Tripo.objeto(visual, nome, tam, 0.0, 1500)
		main_mesh = Modelos.malha(rocha)
		modelo = nome
		if nome == "rec_veio_ferro":
			# o bloco é quase uma bola: cada um tomba para um lado, achatado e meio enterrado
			var r := RandomNumberGenerator.new()
			r.seed = hash(Vector2i(roundi(global_position.x * 10.0), roundi(global_position.z * 10.0)))
			var segura := Node3D.new()
			visual.add_child(segura)
			rocha.reparent(segura, false)
			segura.scale = Vector3(r.randf_range(0.95, 1.3), r.randf_range(0.55, 0.8), r.randf_range(0.75, 1.0))
			segura.position.y = -alto * porte * 0.14
			rocha.rotation = Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, r.randf_range(-0.5, 0.5))
		var shape := SphereShape3D.new()
		shape.radius = 0.9 * porte
		shape_node = Util.collider(self, shape, Vector3(0, 0.4 * porte, 0))
		max_hits = 5
		hit_radius = 1.0 * porte
	hits_left = max_hits
	visual.rotation.y = randf() * TAU
	_repouso = visual.transform


static var _mat_arvore := {}


## A árvore de colher usa o mesmo material das árvores do cenário (arte_fosca.gd): vento, copa macia e a
## janela em volta do jogador. Um material por modelo, dividido por todas.
func _vestir_arvore(nome: String) -> void:
	var m := main_mesh.material_override as StandardMaterial3D if main_mesh != null else null
	if m == null:
		return
	if not _mat_arvore.has(nome):
		m.next_pass = null
		var mf := ArteFosca.material_enfeite(m, "tripo/" + nome)
		ArteFosca.vegetacao(mf, "tripo/" + nome, main_mesh.mesh.get_aabb())
		_mat_arvore[nome] = mf
	main_mesh.material_override = _mat_arvore[nome]


## Escolha fixa pela posição: o anfitrião e os convidados veem a mesma árvore/pedra.
func _sorteio(lista: Array):
	var k := absi(hash(Vector2i(roundi(global_position.x * 2.0), roundi(global_position.z * 2.0))))
	return lista[k % lista.size()]


func take_hit(_amount: float, from: Node3D) -> void:
	if hits_left <= 0:
		return
	var amount := YIELD_PER_HIT
	var maos := from != null and String(from.get("weapon_id")) == "maos"
	if maos:
		# mãos nuas: Game.GOLPES_MAOS socos para soltar 1 material (o sal-cristal não quebra na mão)
		if kind == "sal":
			if from.main != null:
				from.main.hud.toast("O sal-cristal só quebra com ferramenta de pedra ou melhor.")
			return
		socos += 1
		if socos < Game.GOLPES_MAOS:
			Fx.play(kind, -8.0)
			_sente(from.global_position, 0.55)
			Fx.float_text(global_position, "%d/%d" % [socos, Game.GOLPES_MAOS], Color(0.85, 0.85, 0.8))
			return
		socos = 0
		amount = 1
	elif from != null and "gather" in from:
		amount = int(from.gather)
		if amount < int(Game.MIN_GATHER[kind]):
			if from.main != null:
				from.main.hud.toast("O sal-cristal só quebra com ferramenta de pedra ou melhor.")
			return
	if not maos and from != null and "main" in from and from.main != null:
		if from.main.evento == "colheita":
			amount *= 2
		if from.main.tem_bencao("coleta_rapida"):
			amount += 1
		if from.main.desafio.tem("colheita_magra"):
			amount = maxi(1, amount / 2)
		if kind == "pedra":
			amount += from.main.tempo.pedra_extra()
	hits_left -= 1
	Fx.play(kind)
	Fx.float_text(global_position, "+%d %s" % [amount, kind], Color(0.9, 0.95, 0.8))
	Game.coletar(from, kind, amount)
	_material_do_bioma(from)
	if from != null and "main" in from and from.main != null and from.main.diario != null:
		from.main.diario.anotar(from, "coleta", amount)
	_sente(from.global_position if from != null else null, 1.0, from)
	if hits_left <= 0:
		_cai(from.global_position if from != null else null)
		shape_node.set_deferred("disabled", true)
		remove_from_group("hittable")
		regrow_left = REGROW_TIME


## O golpe na tela: a matéria salta e o corpo sente (vfx_mundo/coleta.gd). `de`: de onde bateram (ou null).
func _sente(de, forca: float, quem = null) -> void:
	_quieto()
	_mexe = VfxColeta.golpe(visual, get_parent(), global_position, modelo, kind, _medidas({"de": de, "forca": forca, "quem": quem}), _poe)


## Acabou: a árvore tomba para longe de quem bateu, a pedra se parte. A colisão quem tira é quem chama.
func _cai(de) -> void:
	_quieto()
	_mexe = VfxColeta.acaba(visual, get_parent(), global_position, modelo, kind, _medidas({"de": de}), _poe, _some)


func _volta() -> void:
	_quieto()
	visual.visible = true
	_mexe = VfxColeta.renasce(visual, get_parent(), global_position, modelo, kind, _medidas({}), _poe)


func _medidas(op: Dictionary) -> Dictionary:
	op["raio"] = hit_radius
	return VfxColeta.medidas(main_mesh.global_transform * main_mesh.get_aabb(), op) if main_mesh != null else op


## `t`: movimento em volta do pé, em eixos do mundo.
func _poe(t: Transform3D) -> void:
	visual.transform = t * _repouso


func _quieto() -> void:
	if _mexe != null:
		_mexe.kill()
		_mexe = null
	visual.transform = _repouso


func _some() -> void:
	visual.visible = false
	visual.transform = _repouso


## Colhido num bioma com material próprio (âmbar no Bosque, ferro na Pedreira...), às vezes solta um.
func _material_do_bioma(from) -> void:
	if from == null or not ("main" in from) or from.main == null:
		return
	var pl = from.main.plateau_at(global_position)
	if pl == null:
		return
	var mat := Game.material_do_bioma(String(pl["bioma"]), kind)
	if mat == "" or randf() > Perigo.chance_material(from.main, global_position):
		return
	Game.coletar(from, mat, 1)
	Fx.float_text(global_position + Vector3(0, 0.6, 0), "+1 %s" % Game.NOMES_ESTOQUE[mat], Color(1.0, 0.85, 0.5))


## A Névoa que Sobe engoliu este recurso: some e não volta mais nesta temporada.
var engolido := false


func engolir() -> void:
	engolido = true
	hits_left = 0
	_quieto()
	visual.visible = false
	shape_node.set_deferred("disabled", true)
	remove_from_group("hittable")


func _process(delta: float) -> void:
	if hits_left > 0 or engolido:
		set_process(false)
		return
	regrow_left -= delta
	if regrow_left <= 0.0:
		hits_left = max_hits
		_volta()
		shape_node.set_deferred("disabled", false)
		add_to_group("hittable")


## Coop (convidado): o anfitrião diz quantos golpes ainda restam.
func aplicar_rede(restantes: int) -> void:
	if restantes == hits_left:
		return
	var quem := VfxColeta.quem_bateu(self, global_position) if restantes < hits_left and restantes >= 0 else null
	var caido := hits_left <= 0
	hits_left = restantes
	var de_pe := hits_left > 0
	if quem != null:  # alguém está batendo aqui: vê a batida e a queda
		_sente(quem.global_position, 1.0, quem)
		if not de_pe:
			_cai(quem.global_position)
	elif de_pe and caido:
		_volta()
	else:
		_quieto()
		visual.visible = de_pe
	shape_node.set_deferred("disabled", not de_pe)
	regrow_left = 9999.0
