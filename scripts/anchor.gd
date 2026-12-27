## Fio-âncora do Tecelão de Cinza: enquanto existir, o Tecelão não pode ser ferido.
## tipo "mudo": Sino Mudo do Silêncio (ato 2 do chefe final): um sino negro cravado no chão; enquanto
## existir, o Silêncio leva pouco dano e se refaz (boss.gd).
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Fios = preload("res://scripts/vfx_fios.gd")
const VfxColossos = preload("res://scripts/vfx_colossos.gd")
const Malhas = preload("res://scripts/vfx_malhas.gd")
const C = preload("res://scripts/vfx_camadas.gd")

var max_health := 150.0
var health := 150.0
var hit_radius := 0.8
var body_mesh: MeshInstance3D
var base_color := Color(0.8, 0.8, 0.88)
## "" = fio-âncora do Tecelão; "mudo" = Sino Mudo do Silêncio. Definir antes de entrar na árvore.
var tipo := ""
## O colosso preso a esta âncora e o fio até ele. Cada máquina desenha o seu: pela rede só viaja a âncora.
var dono: Node3D
var _fio: Node3D
var _procura := 0.0
var _sino: Node3D
var _tempo := randf() * TAU


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("anchors")
	var shape := CylinderShape3D.new()
	shape.radius = 0.5
	shape.height = 2.0
	Util.collider(self, shape, Vector3(0, 1.0, 0))
	if tipo == "mudo":
		_montar_sino_mudo()
		return
	# cristal do Tripo enrolado nos fios lilases do Tecelão, cravado no chão
	var n := Tripo.objeto(self, "col_ancora", Vector3(0, 2.6, 0), randf() * TAU)
	body_mesh = Tripo._malha(n)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.75, 0.5, 1.0)
	luz.omni_range = 4.0
	luz.light_energy = 0.8
	luz.position = Vector3(0, 1.4, 0)
	add_child(luz)
	Util.sign_label(self, "Fio-âncora", Vector3(0, 3.2, 0)).remove_from_group("placas")


## Sino negro pendurado entre três presas de pedra que brotam do chão: balança devagar e não dá um som.
func _montar_sino_mudo() -> void:
	max_health = 260.0
	health = max_health
	base_color = Color(0.16, 0.13, 0.22)
	hit_radius = 1.0
	var pal := VfxColossos.paleta("silencio")
	var pedra := {"materia": "pedra", "cor_a": Color(0.09, 0.08, 0.13), "cor_b": Color(0.34, 0.31, 0.44)}
	var gira := randf() * TAU
	for i in 3:
		var a := gira + TAU * i / 3.0
		var presa := Malhas.solta(self, "espinho_%d" % i, 1.0, pal, pedra)
		# nasce longe e se curva por cima do sino
		var fora := Vector3(cos(a), 0, sin(a))
		presa.basis = Basis(fora.cross(Vector3.UP).normalized(), 0.42) * Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.62, 4.6, 0.62))
		presa.position = fora * 1.75 - Vector3(0, 0.3, 0)
	_sino = Node3D.new()
	_sino.position = Vector3(0, 3.7, 0)
	add_child(_sino)
	body_mesh = Malhas.solta(_sino, "sino", 1.0, pal, {"materia": "bronze", "cor_a": Color(0.05, 0.045, 0.08), "cor_b": Color(0.36, 0.31, 0.5), "azinhavre": 0.0, "calor": 0.5, "cor_luz": Color(0.55, 0.4, 0.95)})
	body_mesh.scale = Vector3(1.9, 2.3, 1.9)
	body_mesh.position = Vector3(0, -2.3, 0)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.55, 0.4, 0.95)
	luz.omni_range = 7.0
	luz.light_energy = 2.2
	luz.position = Vector3(0, 0.9, 0)
	add_child(luz)
	Util.sign_label(self, "Sino Mudo", Vector3(0, 5.0, 0)).remove_from_group("placas")


func _process(delta: float) -> void:
	if _sino != null:
		_tempo += delta
		_sino.rotation = Vector3(sin(_tempo * 1.7) * 0.09, 0, sin(_tempo * 1.3 + 0.8) * 0.12)
	if _fio != null:
		if not is_instance_valid(dono):
			_fio.queimar()
			set_process(false)
		return
	_procura -= delta
	if _procura > 0.0:
		return
	_procura = 0.4
	for e in Util.inimigos_a_vista(get_parent()):  # quem cria a âncora põe no main
		if e.is_colossus and String(e.kind).begins_with("silencio" if tipo == "mudo" else "tecelao"):
			dono = e
			_amarrar()
			return


## Um fio só, comprido e meio frouxo, do alto da âncora até o tear nas costas dele (no Silêncio, até o peito).
func _amarrar() -> void:
	var esq: Skeleton3D = null
	for s in dono.find_children("*", "Skeleton3D", true, false):
		esq = s
		break
	var osso := maxi(esq.find_bone("tear"), esq.find_bone("peito")) if esq != null else -1
	var preso := {"em": dono.global_position + Vector3(0, 7, 0)}
	# só os números deles: o fio pega fogo depois de o dono sumir, e uma espera que segura um nó já solto vira erro
	var id_dono := dono.get_instance_id()
	var id_esq := esq.get_instance_id() if esq != null else 0
	var ate := func() -> Vector3:
		var e := instance_from_id(id_esq) as Skeleton3D if osso >= 0 else null
		var d := instance_from_id(id_dono) as Node3D
		if e != null and e.is_inside_tree():
			preso["em"] = e.global_transform * e.get_bone_global_pose(osso).origin
		elif d != null and d.is_inside_tree():
			preso["em"] = d.global_position + Vector3(0, 7, 0)
		return preso["em"]
	var de := global_position + Vector3(0, 2.4, 0)
	var sem := randf() * TAU
	var frouxo := func() -> Vector3:
		var d := de.distance_to(preso["em"])
		var t := Time.get_ticks_msec() * 0.001
		return Vector3(sin(t * 0.9 + sem) * 0.3, -clampf(d * 0.07, 0.6, 10.0) + sin(t * 1.3 + sem) * 0.15, cos(t * 0.7 + sem) * 0.3)
	_fio = Fios.fios(get_parent(), [{"de": de, "ate": ate, "barriga": frouxo, "dura": 5e4}], VfxColossos.paleta(dono.kind_fx()),
			{"aceso": 0.9 if String(dono.kind_fx()).ends_with(":sombra") else 0.35, "tiro": 0.6, "vibra": 0.6, "queima": 0.9, "da_ponta": false, "larg": 0.15, "pulso": 5.0})


## Cortada, ou porque ele caiu: o fio pega fogo do pé dela até ele, e ela se parte. Roda em cada máquina.
func _exit_tree() -> void:
	if is_instance_valid(_fio):
		_fio.queimar()
	var kind: String = dono.kind_fx() if is_instance_valid(dono) else ("silencio" if tipo == "mudo" else "tecelao")
	_partir.bind(get_parent().get_instance_id(), global_position, tipo == "mudo", kind).call_deferred()


## `onde_id`: o mapa por número, porque ele também pode estar saindo da árvore.
static func _partir(onde_id: int, p: Vector3, mudo: bool, kind: String) -> void:
	var raiz := instance_from_id(onde_id) as Node3D
	if raiz == null or not raiz.is_inside_tree():
		return
	var pal := VfxColossos.paleta(kind)
	var alto := p + Vector3(0, 2.4, 0)
	if mudo:
		var negro := {"materia": "pedra", "cor_a": Color(0.05, 0.045, 0.08), "cor_b": Color(0.36, 0.31, 0.5), "calor": 0.25}
		Malhas.estilhacos(raiz, alto, 1.8, pal, Malhas._com(negro, {"qtd": 20, "tam": 0.5, "vel": 8.0, "chao": p.y}))
		Malhas.aneis(raiz, [{"pos": alto, "eixo": Vector3.UP, "de": 0.8, "ate": 4.6, "vida": 0.55}, {"pos": alto, "eixo": Vector3.UP, "de": 0.5, "ate": 3.0, "vida": 0.5, "atraso": 0.09}],
				C.paleta(Color(1.0, 0.7, 0.3)), {"vel": 1.5, "cinta": 0.7, "corpo": 0.5})
		Malhas.poeira(raiz, p, 2.6, pal, {"qtd": 10, "tam": 1.6, "dura": 1.1, "cor": Color(0.1, 0.08, 0.16), "calor": 0.4})
		Fx.play_colosso("sentinela_sino", alto, 4.0, 0.05, 0.7)
		Fx.play_colosso("silencio_corte", alto, 0.0, 0.05, 1.2)
	else:
		Malhas.estilhacos(raiz, alto, 1.6, pal, {"materia": "gelo", "forma": "cristal", "qtd": 20, "tam": 0.7, "vel": 8.0, "chao": p.y, "cor_a": Color(0.12, 0.13, 0.4), "cor_b": Color(0.5, 0.52, 0.95)})
		Malhas.faiscas(raiz, alto, 1.6, pal, {"qtd": 22, "vel": 9.0, "alto": 0.9})
		Malhas.poeira(raiz, p, 2.2, pal, {"qtd": 9, "tam": 1.3, "dura": 1.0})
		Fx.play_colosso("tecelao_fio", alto, 4.0, 0.05, 0.85)
		Fx.play_colosso("sentinela_laje", p, -4.0, 0.05, 1.5)


func take_hit(amount: float, _from: Node3D) -> void:
	if health <= 0.0:
		return
	health -= amount
	Util.flash(body_mesh, base_color)
	Fx.play_em("metal" if tipo == "mudo" else "sal", global_position + Vector3(0, 1.6, 0), 0.0, 0.08, 0.6 if tipo == "mudo" else 1.0)
	if health <= 0.0:
		remove_from_group("hittable")
		queue_free()
