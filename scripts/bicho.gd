## Criatura das regiões de fora que dá para domar: o Brasalisco (montaria) e o Cogumelo-Lanterna (companheiro).
## Selvagem, passeia perto de casa. Domada, segue o dono; o Brasalisco também pode ser montado.
## Quem simula é o anfitrião (ou o jogo solo); o convidado só recebe posição, giro, dono e se está montado.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")

const ESPECIES := {
	"brasalisco": {
		"nome": "Brasalisco", "montaria": true,
		"modelo": ["YellowDragon", "YellowDragon", 1.5, 1.65, Color(1.0, 1.0, 1.0)],
		"custo": {"sal": 4, "brasa": 2},
		"desc": "Lagarto-de-brasa com o rabo em chama. Montado (F), você corre bem mais rápido pelas trilhas.",
	},
	"cogumelo": {
		"nome": "Cogumelo-Lanterna", "montaria": false,
		"modelo": ["Mushroom", "Mushroom", 1.1, 2.2, Color(1.0, 1.0, 1.0)],
		"custo": {"madeira": 4, "sal": 2},
		"desc": "Companheiro que segue você, ilumina a noite e cura 2 de vida por segundo quando está por perto.",
	},
}
const CURA_COGUMELO := 2.0
const PASSEIO := 1.6
const SEGUIR := 9.0

var main
var especie := "brasalisco"
var casa := Vector3.ZERO
## 0 = selvagem; senão, o id do jogador dono (1 = anfitrião ou solo).
var dono := 0
var montado := false
var hit_radius := 0.9
var visual: Node3D
var modelo: Node3D
var luz: OmniLight3D
var _alvo := Vector3.ZERO
var _espera := 0.0
var _tempo := 0.0
var _andando := false


func _ready() -> void:
	add_to_group("bichos")
	visual = Node3D.new()
	add_child(visual)
	if InimigoTripo.tem(especie):
		# modelo do Tripo animado por código (anda em quatro patas / aos pulinhos)
		modelo = InimigoTripo.criar(visual, especie, 1.0, 0.3)
	else:
		var md: Array = ESPECIES[especie]["modelo"]
		modelo = Modelos.monstro(visual, md[0], md[1], float(md[2]), float(md[3]), md[4])
	if especie == "cogumelo":
		luz = OmniLight3D.new()
		luz.light_color = Color(0.55, 0.85, 1.0)
		luz.omni_range = 5.0
		luz.light_energy = 0.0
		luz.position = Vector3(0, 1.0, 0)
		add_child(luz)
	_alvo = casa


func nome() -> String:
	return ESPECIES[especie]["nome"]


func e_montaria() -> bool:
	return bool(ESPECIES[especie]["montaria"])


func selvagem() -> bool:
	return dono == 0


func _process(delta: float) -> void:
	if main == null:
		return
	_tempo += delta
	if luz != null:
		luz.light_energy = lerpf(luz.light_energy, 1.4 if main.is_night and not selvagem() else 0.0, clampf(delta * 2.0, 0.0, 1.0))
	if especie == "cogumelo" and not modelo is InimigoTripo:
		# o cogumelo anda aos pulinhos (o do Tripo pula sozinho)
		visual.position.y = absf(sin(_tempo * 7.0)) * 0.18 if _andando else 0.0
	if Rede.cliente():
		_processo_convidado(delta)
		return
	if selvagem():
		_passear(delta)
		return
	var p = main.jogador_por_peer(dono)
	if p == null or not is_instance_valid(p):
		main.montarias.soltar(self, false)
		return
	if montado:
		if p.dead:
			main.montarias.desmontar(p)
		else:
			global_position = p.global_position
			visual.rotation.y = p.visual.rotation.y
			_andando = p.velocity.length() > 0.5 or p.remoto
			# parado com o cavaleiro em cima, respira; andando, trota (com esqueleto, a passada
			# acompanha a velocidade do cavaleiro)
			Modelos.tocar_monstro(modelo, "andar" if _andando else "parado")
			if modelo != null and modelo.has_method("ritmo"):
				modelo.ritmo(Vector2(p.velocity.x, p.velocity.z).length() / 4.0)
		return
	_seguir(p, delta)
	if especie == "cogumelo" and not p.dead and Util.flat_dist(global_position, p.global_position) < 6.0:
		p.health = minf(p.max_health, p.health + CURA_COGUMELO * delta)


func _ir(destino: Vector3, vel: float, delta: float) -> bool:
	var para := destino - global_position
	para.y = 0.0
	if para.length() < 0.3:
		_andando = false
		return true
	var passo := para.normalized() * minf(vel * delta, para.length())
	global_position += passo
	global_position.y = lerpf(global_position.y, main.altura(global_position) if main != null and not main.masmorra.dentro(global_position) else destino.y, clampf(delta * 6.0, 0.0, 1.0))
	visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(para.normalized()), clampf(delta * 8.0, 0.0, 1.0))
	_andando = true
	return false


func _passear(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		Modelos.tocar_monstro(modelo, "parado")
		return
	if _ir(_alvo, PASSEIO, delta):
		_espera = randf_range(1.5, 4.0)
		var a := randf() * TAU
		_alvo = casa + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 6.0)
		if main.plateau_at(_alvo) == null:
			_alvo = casa
	else:
		Modelos.tocar_monstro(modelo, "andar")


func _seguir(p, delta: float) -> void:
	var d := Util.flat_dist(global_position, p.global_position)
	if d > 30.0:
		# ficou muito para trás: alcança o dono de uma vez
		Fx.smoke(global_position + Vector3(0, 0.8, 0), 0.8)
		global_position = p.global_position - p.facing * 2.0
		Fx.smoke(global_position + Vector3(0, 0.8, 0), 0.8)
		return
	if d > 2.8:
		var perto: Vector3 = p.global_position + (global_position - p.global_position).normalized() * 2.2
		_ir(perto, SEGUIR if d > 6.0 else SEGUIR * 0.6, delta)
		Modelos.tocar_monstro(modelo, "andar")
	else:
		_andando = false
		Modelos.tocar_monstro(modelo, "parado")


## Convidado: segue a posição que chega na fotografia (montado, fica sob o cavaleiro).
func _processo_convidado(delta: float) -> void:
	if montado:
		var p = main.jogador_por_peer(dono)
		if p != null and is_instance_valid(p):
			global_position = p.global_position
			visual.rotation.y = p.visual.rotation.y
			return
	var alvo: Vector3 = get_meta("alvo", global_position)
	var k := clampf(delta * 12.0, 0.0, 1.0)
	_andando = global_position.distance_to(alvo) > 0.05
	global_position = global_position.lerp(alvo, k) if global_position.distance_to(alvo) < 8.0 else alvo
	visual.rotation.y = lerp_angle(visual.rotation.y, float(get_meta("giro", visual.rotation.y)), k)
	Modelos.tocar_monstro(modelo, "andar" if _andando else "parado")
