## Mapa pequeno no canto: biomas, trilhas, lagos, o Sino-Brasa, você e o colosso da noite.
extends Control

const TAMANHO := 200.0
## Metros do mundo que cabem do centro até a borda do mapa.
const ALCANCE := 270.0

var main
var tempo := 0.0
var _fundo: ImageTexture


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
	if _fundo == null:
		_fundo = _pintar_fundo()
	draw_texture_rect(_fundo, Rect2(Vector2.ZERO, Vector2(TAMANHO, TAMANHO)), false)
	for pt in main.pontes:
		draw_line(_p(pt[0]), _p(pt[1]), Color(0.85, 0.7, 0.45, 0.9), 2.0)
	for l in main.lagos:
		draw_circle(_p(l[0]), maxf(float(l[1]) * esc, 1.5), Color(0.3, 0.55, 0.75, 0.95))
	if main.ninho_atual >= 0 and is_instance_valid(main.colossus):
		var ninho: Dictionary = main.regioes[main.AREAS.size() + main.ninho_atual]
		draw_arc(_p(ninho["centro"]), 9.0, 0.0, TAU, 24, Color(1.0, 0.35, 0.3, 0.9), 2.0)
	# Névoa que Sobe: o que fica além do círculo foi engolido
	if main.raio_nevoa < main.MAPA_RAIO:
		var meio: float = (main.raio_nevoa + main.MAPA_RAIO) / 2.0
		draw_arc(_p(Vector3.ZERO), meio * esc, 0.0, TAU, 64, Color(0.82, 0.84, 0.9, 0.7), (main.MAPA_RAIO - main.raio_nevoa) * esc)
		draw_arc(_p(Vector3.ZERO), main.raio_nevoa * esc, 0.0, TAU, 64, Color(0.9, 0.92, 1.0, 0.95), 2.0)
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
	if main.missoes.ativo() and main.missoes.atual["tipo"] == "visitar":
		var mp: Vector2 = _p(main.missoes.atual["pos"])
		draw_circle(mp, 4.0, Color(1.0, 0.8, 0.4))
		draw_arc(mp, 6.5 + 2.0 * absf(sin(Time.get_ticks_msec() / 300.0)), 0.0, TAU, 16, Color(1.0, 0.9, 0.6), 1.5)
	draw_circle(_p(main.missoes.QUADRO_POS), 2.0, Color(1.0, 0.85, 0.55))
	for id in main.ruinas.ruinas:
		var ru: Dictionary = main.ruinas.ruinas[id]
		if ru["estado"] != "saqueada":
			var rp2: Vector2 = _p(ru["centro"])
			var cor_r: Color = main.ruinas.RUINAS[id]["cor"]
			draw_rect(Rect2(rp2 - Vector2(3, 3), Vector2(6, 6)), cor_r)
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


## Cores dos biomas, pintadas uma vez numa imagem pequena.
func _pintar_fundo() -> ImageTexture:
	var lado := 96
	var img := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	for y in lado:
		for x in lado:
			var w := (Vector2(x, y) + Vector2(0.5, 0.5)) / lado * 2.0 - Vector2.ONE
			var pos := Vector3(w.x, 0, w.y) * ALCANCE
			if pos.length() > main.MAPA_RAIO:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var cor: Color = main.cor_do_chao(pos)
			cor.a = 0.85
			img.set_pixel(x, y, cor)
	return ImageTexture.create_from_image(img)
