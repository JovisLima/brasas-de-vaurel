## Palco do Mago: o mesmo de palco_golpes.gd, com as regras de verdade da classe (scripts/mago.gd) e do projétil
## (scripts/tiro.gd) atrás do gesto. Fotografa o cajado, os dardos e cada poder, sem montar o mapa.
##   xvfb-run -a godot --path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --resolution 960x720 \
##     res://tests/palco_mago.tscn -- <pasta> [as opções de palco_golpes] <cajado>:<golpe ou poder>[,...][:elemento]
## Golpe é um de combos.gd ("combo", "pesado", "carregado"); poder é fogo, gelo, raio, r ou r_puxa.
extends "res://tests/palco_golpes.gd"

const Mago = preload("res://scripts/mago.gd")
const Tiro = preload("res://scripts/tiro.gd")

var _el := "fogo"
var _nos := {}


class DonoMago extends Dono:
	var mago := Mago.new(self)
	var oficio := "mago"
	var peer_id := 1
	var mods := {}

	func talento(k: String) -> float:
		return float(mods.get(k, 0.0))

	func damage_mult() -> float:
		return 1.0

	func elemento_da_mao() -> String:
		return mago.elemento()

	func arma_dos_golpes() -> String:
		return weapon_id

	func inimigos() -> Array:
		return get_tree().get_nodes_in_group("enemies")

	func _sentir_golpe(_forte: bool) -> void:
		pass

	func _acertar(alvos: Array, _d: float, _g: Dictionary, _f: bool, _e: String = "", _op: Dictionary = {}) -> bool:
		return not alvos.is_empty()

	func _physics_process(delta: float) -> void:
		mago.contar(delta)


## Leva o golpe sem cair.
class Saco extends Alvo:
	var health := 1000.0
	var max_health := 1000.0
	var elemento := ""
	var kind := "enfumado"
	var estados = null
	var knockback := Vector3.ZERO
	var main

	func take_hit(_d: float, _de, _e: String = "") -> void:
		pass

	func stun(_s: float, _o: String = "") -> void:
		pass

	func lentidao(_s: float, _v: float) -> void:
		pass


func _dono() -> Dono:
	var d := DonoMago.new()
	d.mods = _nos
	d.mago.proximo = Mago.ORDEM.find(_el)
	return d


func _alvo() -> Alvo:
	var s := Saco.new()
	s.main = palco
	s.add_to_group("hittable")
	return s


func _rodar(pedidos: Array) -> void:
	seed(7)
	_mostrar(filme)
	for pedido in pedidos:
		var arma := String(pedido).get_slice(":", 0)
		if String(pedido).get_slice_count(":") > 2:
			_el = String(pedido).get_slice(":", 2)
		for g in String(pedido).get_slice(":", 1).split(","):
			var poder: bool = g in Mago.ORDEM or g in ["r", "r_puxa"]
			_el = g if g in Mago.ORDEM else _el
			_nos = {"conj_puxa": 1.0} if g == "r_puxa" else {}
			for golpe in ([g] if poder else _golpes(arma, g)):
				await _um(arma, golpe, poder)
	print("PALCO FIM")
	get_tree().quit()


func _um(arma: String, g: String, poder: bool) -> void:
	await _novo(arma)
	alvo.global_position = p.global_position + p.facing * 6.0
	for v in [Vector3(-1.6, 0, -7.4), Vector3(2.2, 0, -7.0), Vector3(-0.6, 0, -9.6)]:
		_boneco("enemies", v)
	await _passar(0.35)
	var gesto: String = ("conjuncao" if g.begins_with("r_") or g == "r" else "roda_dos_elementos") if poder else g
	p.corpo.golpear(false, false, gesto, 0.0)
	var acerto: float = p.corpo.golpe_dur * p.corpo.fracao_acerto()
	var agora := 0.0
	var solto := false
	for i in instantes.size():
		var t := maxf(0.0, acerto + float(instantes[i]))
		if not solto and t >= acerto:
			await _passar(acerto - agora)
			agora = acerto
			solto = true
			_agir(arma, g, poder)
		await _passar(t - agora)
		agora = maxf(agora, t)
		await _foto("%s-%s_%02d" % [arma, (_el + "_" if not poder else "") + g, i])
	await _passar(0.3)
	print("PALCO %s %s acerto=%.2f" % [arma, g, acerto])


func _agir(arma: String, g: String, poder: bool) -> void:
	var d := p as DonoMago
	if not poder:
		var dados := Combos.golpe(g).duplicate()
		d.mago.no_tiro(dados, g)
		Tiro.soltar(d, g, dados, float(Game.WEAPONS[arma]["alcance"]) + float(dados["alcance"]), Combos.nivel(g) > 0, 1.0)
	elif g.begins_with("r_") or g == "r":
		d.mago.mira_dist = 7.0
		d.mago.conjurar_r()
	else:
		d.mago.lancar()


func _enquadrar() -> void:
	super()
	if camera_de.begins_with("jogo"):
		# os poderes acontecem longe do corpo: o quadro acompanha
		cam.global_position += p.facing * 3.0
	elif camera_de == "corpo":
		var o := p.global_position + Vector3(0, 1.0, 0)
		cam.global_position = o + Vector3(1.4, 0.7, -3.0)
		cam.look_at(o)
