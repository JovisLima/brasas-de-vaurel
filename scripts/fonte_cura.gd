## Fonte Morna: área de cura que a Maça da Fonte Morna conjura (passiva) ou a Nascente (suprema).
## Cura os jogadores dentro; a grande também diminui o dano que eles levam. No convidado é só o visual.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const VfxLendarias = preload("res://scripts/vfx_lendarias.gd")

## A partir deste raio é a Nascente (Suprema da Maça): abertura e jorros em camadas (scripts/vfx_lendarias.gd).
const RAIO_NASCENTE := 6.0

const COR := Color(0.4, 1.0, 0.8)

var main
var raio := 4.5
var duracao := 5.0
var cura := 7.0
## 0..1: quanto do dano os jogadores dentro deixam de levar.
var protecao := 0.0
## true no convidado: só aparece, quem cura é o anfitrião.
var so_visual := false
var dono_peer := -1
var _resta := 0.0
var _disco: MeshInstance3D
var _luz: OmniLight3D
var _alfa0 := 0.28
var _ondas_cd := 0.0
var _jorro_cd := 2.6


func _ready() -> void:
	_resta = duracao
	add_to_group("fontes")
	_disco = Util.mesh(self, Util.cyl(raio, raio, 0.04, 40), Color(COR, 0.28), Vector3(0, 0.05, 0), 1.2)
	var m := _disco.material_override as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if Efeitos.tex("cura_borda") != null:
		# círculo pintado no chão (acompanha o relevo), com um jorro de água no meio
		_disco.material_override = Efeitos.material("cura_borda", Color(COR, 0.55), true, BaseMaterial3D.BILLBOARD_DISABLED)
		_alfa0 = 0.55
		_assentar_disco.call_deferred()
	# borda mais viva
	var borda := Util.mesh(self, Util.cyl(raio, raio, 0.08, 40), Color(COR, 0.0), Vector3(0, 0.04, 0), 0.0)
	borda.visible = false
	Util.ring(self, global_position, COR, raio)
	# gotas de água morna subindo
	var gotas := CPUParticles3D.new()
	gotas.amount = int(18 + raio * 6)
	gotas.lifetime = 1.6
	gotas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	gotas.emission_sphere_radius = raio * 0.9
	gotas.scale_amount_min = 0.6
	gotas.scale_amount_max = 1.3
	gotas.direction = Vector3.UP
	gotas.spread = 12.0
	gotas.gravity = Vector3(0, 1.2, 0)
	gotas.initial_velocity_min = 0.6
	gotas.initial_velocity_max = 1.6
	var q := SphereMesh.new()
	q.radius = 0.06
	q.height = 0.12
	q.radial_segments = 8
	q.rings = 4
	var mq := StandardMaterial3D.new()
	mq.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mq.albedo_color = COR.lightened(0.3)
	mq.emission_enabled = true
	mq.emission = COR
	q.material = mq
	gotas.mesh = q
	gotas.position = Vector3(0, 0.15, 0)
	add_child(gotas)
	gotas.scale = Vector3(1, 0.05, 1)  # a esfera vira um anel achatado no chão
	_luz = OmniLight3D.new()
	_luz.light_color = COR
	_luz.light_energy = 1.6
	_luz.omni_range = raio + 2.0
	_luz.position = Vector3(0, 1.2, 0)
	add_child(_luz)
	Fx.embers(self, Vector3(0, 0.3, 0), raio * 0.6, int(8 + raio * 2))


## Depois de posta no lugar: o círculo pintado segue o chão e o jorro de água sobe no meio.
func _assentar_disco() -> void:
	var mb: Array = Efeitos.malha_chao(self, global_position, raio)
	_disco.mesh = mb[0]
	_disco.global_position = Vector3(global_position.x, float(mb[1]), global_position.z)
	Efeitos.folha(self, global_position + Vector3(0, raio * 0.35, 0), "jorro_agua_4x4", raio * 0.8, 0.9, COR.lightened(0.4), true)
	if raio >= RAIO_NASCENTE:
		VfxLendarias.nascente(self, raio, COR)


func _physics_process(delta: float) -> void:
	_resta -= delta
	var f := clampf(_resta / 0.6, 0.0, 1.0)
	(_disco.material_override as StandardMaterial3D).albedo_color.a = _alfa0 * f
	_ondas_cd -= delta
	if _ondas_cd <= 0.0 and _resta > 0.8:
		_ondas_cd = 1.3
		Efeitos.chao(self, global_position, "ondinhas", raio * 0.8, 1.2, Color(COR.lightened(0.2), 0.28), true, 0.15)
		Efeitos.particulas(self, global_position + Vector3(0, 0.3, 0), "bolha", COR.lightened(0.3), 5, 1.2, 0.35, 1.2, 1.0, true, raio * 0.6, 20.0)
	if raio >= RAIO_NASCENTE:
		_jorro_cd -= delta
		if _jorro_cd <= 0.0 and _resta > 1.2:
			_jorro_cd = 2.6
			VfxLendarias.nascente_pulso(self, raio, COR)
	_luz.light_energy = 1.6 * f
	if _resta <= 0.0:
		queue_free()
		return
	if so_visual:
		return
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or Util.flat_dist(p.global_position, global_position) > raio:
			continue
		p.health = minf(p.max_health, p.health + cura * delta)
		p.na_area("fonte", cura)
		if protecao > 0.0:
			p.protecao_left = 0.3
			p.protecao = maxf(p.protecao, protecao)
