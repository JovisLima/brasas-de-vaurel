## Palco dos colossos elementais: o mesmo de palco_colossos.gd, com a variante depois do nome.
##   ... res://tests/palco_elementos.tscn -- <pasta> dia cam=jogo carapacu+fogo:parado eco+gelo:el_coroa
## `el_<ataque>` dispara um ataque de scripts/golpes_elementais.gd (fendas, meteoros, erupcoes, convergir, lancas, coroa,
## mare, geisers, redemoinho, raios, rachas, orbes, leque, pancadas, rochedos, rastro, almas, eclipse).
## Nesses, `antes=` é fração do tempo até o primeiro acerto e `depois=` são segundos desde ele.
## `mal_<elemento>` põe o efeito do elemento (estados_elementais.gd) no colosso, em três comuns e em quem joga.
extends "res://tests/palco_colossos.gd"

const ATE := {"fendas": 1.05, "meteoros": 1.5, "erupcoes": 1.4, "convergir": 1.45, "lancas": 1.15, "coroa": 1.45, "mare": 1.0,
	"geisers": 1.1, "redemoinho": 0.9, "raios": 1.05, "rachas": 1.0, "orbes": 0.6, "leque": 1.0, "pancadas": 1.0,
	"rochedos": 1.35, "rastro": 0.4, "almas": 0.6, "eclipse": 2.5}
## Onde o boneco espera cada ataque (m à frente do colosso).
const LONGE := {"coroa": 9.0, "convergir": 11.0, "leque": 9.0, "fendas": 8.0, "mare": 10.0, "rachas": 8.0, "pancadas": 8.0, "eclipse": 8.0}


func _novo(kind: String) -> void:
	var el := kind.get_slice("+", 1) if "+" in kind else ""
	await super._novo(kind.get_slice("+", 0))
	if el != "":
		# a variante entra antes da cena no jogo; aqui o colosso já nasceu, então troca e monta os ataques
		c.variante = el
		c.elementais = c.GolpesElementais.new()
		c.add_child(c.elementais)
		c.elementais.montar(c, el)


## Câmera a mais: "cena" = baixa, ao lado de quem joga, com o colosso no fundo.
func _enquadrar() -> void:
	if camera_de != "cena":
		super._enquadrar()
		return
	var de := quem.global_position
	cam.global_position = de + Vector3(-9.0, 7.0, -9.5)
	cam.look_at(de.lerp(c.global_position, 0.3) + Vector3(0, 1.8, 0))


func _quieto() -> void:
	super._quieto()
	if c.elementais != null:
		c.elementais._cd = 1e9


func _disparar(golpe: String) -> float:
	if golpe.begins_with("mal_"):
		_mal(golpe.trim_prefix("mal_"))
		return 0.05
	if not golpe.begins_with("el_"):
		return super._disparar(golpe)
	var nome := golpe.trim_prefix("el_")
	quem.global_position = c.global_position + Vector3(1.2, 0, -float(LONGE.get(nome, 10.0)))
	c.elementais.usar(nome, quem)
	c.elementais._cd = 1e9
	return float(ATE[nome])


var _comuns: Array = []


func _mal(el: String) -> void:
	for e in _comuns:
		if is_instance_valid(e):
			e.queue_free()
	_comuns.clear()
	quem.global_position = c.global_position + Vector3(1.2, 0, -7.0)
	for d in [["rastejante", Vector3(-2.4, 0, -8.4)], ["bruto", Vector3(-0.6, 0, -10.0)], ["lobo_musgo", Vector3(3.4, 0, -9.0)]]:
		var e = load("res://scripts/enemy.gd").new()
		e.main = palco
		e.kind = d[0]
		palco.add_child(e)
		e.global_position = c.global_position + d[1]
		e.set_physics_process(false)
		_comuns.append(e)
	const Vfx = preload("res://scripts/vfx_elementos.gd")
	for e in _comuns + [c]:
		Vfx.estado_no_inimigo(palco, e.get_instance_id(), el, 4.0)
	Vfx.estado(palco, quem, el, 4.0, 0.42, 1.8)
	Vfx.descarga(palco, _comuns[1].global_position, [_comuns[0].global_position, _comuns[2].global_position]) if el == "raio" else null
