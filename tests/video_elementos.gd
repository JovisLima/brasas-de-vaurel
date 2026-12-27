## Vídeo dos colossos elementais: os três ataques de cada um, em sequência e com som (o terceiro já na fúria), com alguém
## correndo em volta. Sem o mapa: no processador ele é pesado demais para gravar.
## xvfb-run -a godot --path . --rendering-driver vulkan --audio-driver Dummy --write-movie saida.avi --fixed-fps 24 \
##   --resolution 960x540 res://tests/video_elementos.tscn -- <pasta> noite carapacu+fogo carapacu+gelo ...
extends "res://tests/palco_elementos.gd"

const NOMES := {
	"fendas": "Fendas de lava", "meteoros": "Chuva de meteoros", "erupcoes": "Erupções nos pés",
	"convergir": "Cristais que se encontram", "lancas": "Chuva de lanças", "coroa": "Coroa de cristais",
	"mare": "Maré em roda", "geisers": "Gêiseres", "redemoinho": "Redemoinho",
	"raios": "Raios em sequência", "rachas": "Rachas elétricas", "orbes": "Espiral de orbes",
	"leque": "Leque de rochas", "pancadas": "Pancadas em anel", "rochedos": "Rochedos",
	"rastro": "Rastro de tinta", "almas": "Almas famintas", "eclipse": "Eclipse",
}
## Quanto filmar de cada ataque (s) e onde fica quem joga: distância do colosso e quanto anda em volta (m/s).
const TEMPO := {"meteoros": 4.4, "erupcoes": 4.6, "lancas": 4.0, "geisers": 4.2, "redemoinho": 5.0, "raios": 4.2, "rachas": 3.8,
	"orbes": 5.2, "pancadas": 4.4, "rochedos": 4.4, "rastro": 4.0, "almas": 5.0, "eclipse": 4.6}
const ANDA := {"fendas": 1.2, "convergir": 1.5, "coroa": 0.0, "mare": 1.5, "rachas": 1.2, "leque": 1.6, "pancadas": 0.0, "eclipse": 2.0}

var _ap: AnimationPlayer
var _vel := 0.0
var _volta := 0.0
var _longe := 9.0
var _texto := Label.new()
var _foco := Vector3.INF


func _ready() -> void:
	super._ready()
	var tela := CanvasLayer.new()
	add_child(tela)
	tela.add_child(_texto)
	_texto.position = Vector2(26, 20)
	_texto.add_theme_font_size_override("font_size", 25)
	_texto.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.06, 0.9))
	_texto.add_theme_constant_override("outline_size", 8)


func _process(delta: float) -> void:
	if quem != null and c != null and is_instance_valid(c) and is_instance_valid(quem) and _ap != null:
		var antes_de: Vector3 = quem.global_position
		_volta += _vel / _longe * delta
		quem.global_position = c.global_position + Vector3(sin(_volta), 0, -cos(_volta)) * _longe
		var passo := quem.global_position - antes_de
		quem.velocity = passo / maxf(delta, 0.001)
		var olha := passo.normalized() if _vel > 0.1 else antes_de.direction_to(c.global_position)
		quem.rotation.y = lerp_angle(quem.rotation.y, atan2(olha.x, olha.z), minf(1.0, delta * 8.0))
		var clipe := "Running" if _vel > 2.6 else "Walking" if _vel > 0.1 else "Idle"
		if _ap.has_animation(clipe) and _ap.current_animation != clipe:
			_ap.play(clipe, 0.25)
	super._process(delta)


## Baixa e ao lado de quem joga, com o colosso no fundo; vai atrás com atraso, para não tremer.
func _enquadrar() -> void:
	var de := quem.global_position.lerp(c.global_position, 0.42)
	_foco = de if _foco == Vector3.INF else _foco.lerp(de, 1.0 - exp(-2.2 * get_process_delta_time()))
	var fora := (quem.global_position - c.global_position).normalized()
	cam.global_position = _foco + fora.rotated(Vector3.UP, 0.62) * 20.5 + Vector3(0, 9.0, 0)
	cam.look_at(_foco + Vector3(0, 4.2, 0))


func _rodar(pedidos: Array) -> void:
	seed(11)
	_mostrar(true)
	for pedido in pedidos:
		_foco = Vector3.INF
		_volta = 0.1
		await _novo(String(pedido))
		_quieto()
		_ap = quem.find_children("*", "AnimationPlayer", true, false)[0]
		for clipe in ["Walking", "Running", "Idle"]:
			if _ap.has_animation(clipe):
				_ap.get_animation(clipe).loop_mode = Animation.LOOP_LINEAR
		var kit: Array = c.GolpesElementais.KIT[c.variante]
		_vel = 0.0
		_longe = 9.0
		_texto.text = c.boss_name()
		await _passar(1.3)
		for i in kit.size():
			var nome: String = kit[i]
			if i == 2:
				_texto.text = "%s  ·  fúria" % c.boss_name()
				c._enfurecer()
				_quieto()
				await _passar(1.2)
			_texto.text = "%s  ·  %s" % [c.boss_name(), NOMES[nome]]
			_vel = float(ANDA.get(nome, 4.2)) * (1.0 if i != 1 else -1.0)
			c.elementais.usar(nome, quem)
			_quieto()
			await _passar(float(TEMPO.get(nome, 3.4)))
	print("PALCO FIM")
	get_tree().quit()
