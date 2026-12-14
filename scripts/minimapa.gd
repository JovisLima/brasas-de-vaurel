## Mapa pequeno no canto: chapadas, pontes, o Sino-Brasa, você e o colosso da noite.
extends Control

const TAMANHO := 200.0
## Metros do mundo que cabem do centro até a borda do mapa.
const ALCANCE := 235.0

var main
var tempo := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(TAMANHO, TAMANHO)
	size = Vector2(TAMANHO, TAMANHO)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	tempo += delta
	if tempo >= 0.1:
		tempo = 0.0
		queue_redraw()


func _p(w: Vector3) -> Vector2:
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	return c + Vector2(w.x, w.z) * (TAMANHO / 2.0 / ALCANCE)


func _draw() -> void:
	if main == null or not is_instance_valid(main.player):
		return
	var esc := TAMANHO / 2.0 / ALCANCE
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	draw_circle(c, TAMANHO / 2.0, Color(0.1, 0.1, 0.14, 0.55))
	for pt in main.pontes:
		draw_line(_p(pt[0]), _p(pt[1]), Color(0.75, 0.6, 0.4, 0.9), 2.0)
	for pl in main.plateaus:
		var cor := Color(0.45, 0.6, 0.4, 0.85)
		if main.ninho_atual >= 0 and pl["nome"] == main.NINHOS[main.ninho_atual]["nome"] and is_instance_valid(main.colossus):
			cor = Color(0.75, 0.35, 0.3, 0.9)
		elif main.na_nevoa(pl["centro"]):
			cor = Color(0.55, 0.56, 0.6, 0.6)
		draw_circle(_p(pl["centro"]), float(pl["raio"]) * esc, cor)
	# Névoa que Sobe: o que fica além do círculo foi engolido
	if main.raio_nevoa < main.NEVOA_INICIO:
		draw_arc(_p(Vector3.ZERO), main.raio_nevoa * esc, 0.0, TAU, 64, Color(0.85, 0.88, 0.95, 0.9), 2.0)
	draw_circle(_p(Vector3.ZERO), 3.5, Color(1.0, 0.8, 0.3))
	if is_instance_valid(main.colossus):
		var b: Vector2 = _p(main.colossus.global_position)
		draw_circle(b, 6.0, Color(1.0, 0.25, 0.15))
		draw_arc(b, 8.5, 0.0, TAU, 20, Color(1.0, 0.5, 0.3), 1.5)
	# bichos: os selvagens em verde-claro, os seus em laranja
	for b in main.get_tree().get_nodes_in_group("bichos"):
		if b.montado:
			continue
		if b.selvagem():
			draw_circle(_p(b.global_position), 2.5, Color(0.65, 0.95, 0.6, 0.9))
		elif b.dono == Rede.meu_id():
			draw_circle(_p(b.global_position), 3.0, Color(1.0, 0.6, 0.25))
	# marcas dos jogadores (piscam)
	for pg in main.comunicacao.pings:
		var cor: Color = main.comunicacao.PINGS[pg["tipo"]]["cor"]
		var pp2: Vector2 = _p(pg["pos"])
		draw_circle(pp2, 4.0, cor)
		draw_arc(pp2, 6.0 + 3.0 * absf(sin(float(pg["t"]) * 4.0)), 0.0, TAU, 16, cor, 1.5)
	if main.masmorra.aberta():
		var fp: Vector2 = _p(main.masmorra.entrada_pos)
		draw_circle(fp, 4.5, Color(0.7, 0.45, 1.0))
		draw_arc(fp, 7.0, 0.0, TAU, 16, Color(0.85, 0.7, 1.0), 1.5)
	if main.resgates.perdido != "":
		var rp: Vector2 = _p(main.resgates.perdido_pos)
		draw_circle(rp, 4.5, Color(1.0, 0.75, 0.55))
		draw_arc(rp, 7.0 + 2.0 * absf(sin(Time.get_ticks_msec() / 250.0)), 0.0, TAU, 16, Color(1.0, 0.9, 0.7), 1.5)
	if main.tobias.visible:
		draw_circle(_p(main.tobias.global_position), 4.5, Color(0.95, 0.85, 0.4))
	for id in main.remotos:
		var o = main.remotos[id]
		if is_instance_valid(o):
			draw_circle(_p(o.global_position), 4.0, Color(0.5, 0.85, 1.0))
	var p = main.player
	var pp := _p(p.global_position)
	var f: Vector3 = p.facing
	var fwd := Vector2(f.x, f.z).normalized()
	var lado := Vector2(-fwd.y, fwd.x)
	draw_colored_polygon(PackedVector2Array([pp + fwd * 7.0, pp - fwd * 4.0 + lado * 4.0, pp - fwd * 4.0 - lado * 4.0]), Color(1, 1, 1))
