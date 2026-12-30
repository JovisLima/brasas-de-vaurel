## Baú perdido pelo mapa. Abre com F e dá materiais; volta a se encher a cada amanhecer.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const Basico = preload("res://scripts/vfx_basico.gd")

## Faixas de loot [mínimo, máximo] por material.
var loot := {"madeira": Vector2i(4, 10), "pedra": Vector2i(3, 8), "brasa": Vector2i(2, 5)}
var hit_radius := 0.8
var opened := false
var lid: Node3D
var glow: OmniLight3D
## Fagulhas douradas que escapam da tampa enquanto ele está cheio.
var brilho: CPUParticles3D


func _ready() -> void:
	add_to_group("chests")
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 0.8, 0.8)
	Util.collider(self, shape, Vector3(0, 0.4, 0))
	# o baú do Tripo é um modelo só; a "tampa" é o próprio baú dando um pulo ao abrir
	lid = Tripo.peca(self, "pr_bau", 0.95)
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.8, 0.4)
	glow.omni_range = 3.0
	glow.light_energy = 0.8
	glow.position = Vector3(0, 1.0, 0)
	add_child(glow)
	brilho = Basico.fagulhas_sempre(Color(1.0, 0.76, 0.3), 5, 0.42, 0.75, 0.4, 1.7)
	brilho.position = Vector3(0, 0.7, 0)
	brilho.add_to_group("particulas_fixas")  # para quando está fora da tela
	add_child(brilho)


func _cheio(sim: bool) -> void:
	glow.visible = sim
	brilho.emitting = sim


## Abre e devolve o texto do que foi encontrado (vazio se já estava aberto).
func open_chest(quem = null) -> String:
	if opened:
		return ""
	opened = true
	_cheio(false)
	var t := create_tween()
	t.tween_property(lid, "position:y", 0.4, 0.12)
	t.tween_property(lid, "position:y", 0.0, 0.15)
	Modelos.tingir(lid, Color(0.6, 0.6, 0.6))
	_festa(quem)
	var parts: PackedStringArray = []
	for k in loot:
		var r: Vector2i = loot[k]
		var n := randi_range(r.x, r.y)
		if n > 0:
			Game.coletar(quem, k, n)
			parts.append("%d %s" % [n, k])
	return ", ".join(parts)


## A luz sai pela fresta e as orbes do que havia dentro vão para quem abriu. Só para quem está por perto: ao continuar um
## jogo salvo, os baús já abertos longe daqui ficam quietos.
func _festa(quem = null) -> void:
	var p = Fx.world.get("player") if Fx.world != null else null
	if p is Node3D and Util.flat_dist(p.global_position, global_position) < 45.0:
		Festa.bau(get_parent(), global_position, {"tipos": loot.keys(), "quem": quem})


func refill() -> void:
	opened = false
	_cheio(true)
	Modelos.tingir(lid, Color.WHITE)


## Coop (convidado): o anfitrião diz se o baú está aberto.
func set_aberto(aberto: bool) -> void:
	if aberto == opened:
		return
	opened = aberto
	_cheio(not aberto)
	if aberto:
		_festa()
	Modelos.tingir(lid, Color(0.6, 0.6, 0.6) if aberto else Color.WHITE)
