## Mapa pequeno no canto: biomas, trilhas, lagos, o Sino-Brasa, você e o colosso da noite.
## Névoa de guerra: o que ninguém do grupo visitou fica coberto até alguém passar por perto.
## Cada tela revela pelo próprio jogador e pelos outros jogadores que vê, e o mapa explorado
## vai junto do salvamento da temporada.
extends Control

const TAMANHO := 200.0
## Metros do mundo cobertos pela grade da névoa e pelo fundo pintado (do centro até a borda; o mapa tem raio 620).
const ALCANCE := 640.0
## Metros do jogador até a borda do minimapa: perto (padrão) e o mapa inteiro (tecla M).
const VISTAS := [110.0, 640.0]

## Células da névoa de guerra (lado × lado cobrindo o mapa todo).
const NEVOA_LADO := 192
## Metros revelados em volta de cada jogador.
const VISAO := 34.0
## A vila começa conhecida.
const VILA_CONHECIDA := 48.0
const COR_NEVOA := Color(0.8, 0.82, 0.88)

var main
var tempo := 0.0
var vista := 0
var _fundo: ImageTexture
## 1 = já visto.
var explorado := PackedByteArray()
var _nevoa_img: Image
var _nevoa_tex: ImageTexture
var _nevoa_mudou := false
var _tempo_nevoa := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(TAMANHO, TAMANHO)
	size = Vector2(TAMANHO, TAMANHO)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mapa") and is_visible_in_tree():
		vista = (vista + 1) % VISTAS.size()
		queue_redraw()


## Metros por pixel do minimapa na vista atual (pixels por metro).
func escala() -> float:
	return TAMANHO / 2.0 / float(VISTAS[vista])


## Centro do minimapa no mundo: o jogador na vista de perto, o meio do mapa na vista inteira.
func _centro() -> Vector2:
	if vista == VISTAS.size() - 1 or main == null or not is_instance_valid(main.player):
		return Vector2.ZERO
	return Vector2(main.player.global_position.x, main.player.global_position.z)


func _process(delta: float) -> void:
	_tempo_nevoa += delta
	if _tempo_nevoa >= 0.25 and main != null and is_instance_valid(main.player):
		_tempo_nevoa = 0.0
		_revelar_grupo()
	tempo += delta
	if tempo >= 0.1:
		tempo = 0.0
		queue_redraw()


## Posição na tela do minimapa. Marcas fora do círculo ficam presas na borda (mostram a direção).
func _p(w: Vector3) -> Vector2:
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	var d := (Vector2(w.x, w.z) - _centro()) * escala()
	var lim := TAMANHO / 2.0 - 5.0
	if d.length() > lim:
		d = d.normalized() * lim
	return c + d


## Posição na tela sem prender na borda (para linhas e arcos, que são recortados).
func _p_livre(w: Vector3) -> Vector2:
	return Vector2(TAMANHO, TAMANHO) / 2.0 + (Vector2(w.x, w.z) - _centro()) * escala()


func _dentro(q: Vector2) -> bool:
	return q.distance_to(Vector2(TAMANHO, TAMANHO) / 2.0) <= TAMANHO / 2.0 - 1.0


## Círculo de uma textura que cobre o mundo de -ALCANCE a +ALCANCE, recortado no disco do minimapa.
func _disco_textura(tex: Texture2D) -> void:
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	var r := TAMANHO / 2.0 - 1.0
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var cen := _centro()
	for i in 48:
		var a := TAU * i / 48.0
		var q := c + Vector2(cos(a), sin(a)) * r
		pts.append(q)
		var w := cen + (q - c) / escala()
		uvs.append((w / ALCANCE + Vector2.ONE) * 0.5)
		cols.append(Color.WHITE)
	draw_polygon(pts, cols, uvs, tex)


## Arco recortado no disco (névoa que sobe, pistas).
func arco(centro_w: Vector3, raio_m: float, cor: Color, largura: float) -> void:
	var cq := _p_livre(centro_w)
	var rr := raio_m * escala()
	var ant := Vector2.INF
	for i in 97:
		var a := TAU * i / 96.0
		var q := cq + Vector2(cos(a), sin(a)) * rr
		if _dentro(q) and ant != Vector2.INF and _dentro(ant):
			draw_line(ant, q, cor, largura)
		ant = q


func _draw() -> void:
	if main == null or not is_instance_valid(main.player):
		return
	var esc := escala()
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	draw_circle(c, TAMANHO / 2.0, Color(0.1, 0.1, 0.14, 0.55))
	if _fundo == null:
		_fundo = _pintar_fundo()
	_disco_textura(_fundo)
	for t in main.relevo._trilhas:
		# as trilhas serpenteiam (relevo._curvar): desenha a linha de pontos, de 4 em 4
		var pts: PackedVector2Array = t["pts"]
		var ant := _p_livre(Vector3(pts[0].x, 0, pts[0].y))
		var k := 4
		while k < pts.size() + 3:
			var pk := pts[mini(k, pts.size() - 1)]
			var b := _p_livre(Vector3(pk.x, 0, pk.y))
			if _dentro(ant) and _dentro(b):
				draw_line(ant, b, Color(0.85, 0.7, 0.45, 0.9), 2.0)
			ant = b
			k += 4
	for l in main.lagos:
		var lq := _p_livre(l[0])
		if _dentro(lq):
			draw_circle(lq, maxf(float(l[1]) * esc, 1.5), Color(0.3, 0.55, 0.75, 0.95))
	# Névoa que Sobe: o que fica além do círculo foi engolido
	if main.raio_nevoa < main.MAPA_RAIO:
		arco(Vector3.ZERO, main.raio_nevoa, Color(0.9, 0.92, 1.0, 0.95), 2.0)
	_desenhar_nevoa()
	# a vila sempre aparece (Sino e muralha), para achar o caminho de casa
	var vq := _p_livre(Vector3.ZERO)
	if _dentro(vq) or vista > 0:
		draw_arc(vq, 30.0 * esc, 0.0, TAU, 32, Color(0.95, 0.7, 0.35, 0.8), 1.5)
	draw_circle(_p(Vector3.ZERO), 3.5, Color(1.0, 0.8, 0.3))
	# o colosso não aparece no minimapa: só a direção de onde ele vem (indicador da HUD)
	# bichos: os selvagens em verde-claro, os seus em laranja
	for b in main.get_tree().get_nodes_in_group("bichos"):
		if b.montado:
			continue
		if b.selvagem():
			if not visto(b.global_position):
				continue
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
	if main.exploracao != null:
		main.exploracao.desenhar(self)
	if main.marcos != null:
		main.marcos.desenhar(self)
	for id in main.ruinas.ruinas:
		var ru: Dictionary = main.ruinas.ruinas[id]
		if ru["estado"] != "saqueada" and visto(ru["centro"]):
			var rp2: Vector2 = _p(ru["centro"])
			var cor_r: Color = main.ruinas.RUINAS[id]["cor"]
			draw_rect(Rect2(rp2 - Vector2(3, 3), Vector2(6, 6)), cor_r)
	# a andarilha rara só aparece onde o grupo já explorou
	if main.ruina_andante.ativa and visto(main.ruina_andante.global_position):
		var aq: Vector2 = _p(main.ruina_andante.global_position)
		draw_circle(aq, 4.5, Color(1.0, 0.62, 0.3))
		draw_arc(aq, 7.0 + 2.0 * absf(sin(Time.get_ticks_msec() / 400.0)), 0.0, TAU, 16, Color(1.0, 0.8, 0.55), 1.5)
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
	var lado := 256
	var img := Image.create(lado, lado, false, Image.FORMAT_RGBA8)
	for y in lado:
		for x in lado:
			var w := (Vector2(x, y) + Vector2(0.5, 0.5)) / lado * 2.0 - Vector2.ONE
			var pos := Vector3(w.x, 0, w.y) * ALCANCE
			if pos.length() > main.MAPA_RAIO:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var cor: Color = main.cor_do_chao(pos)
			if main.relevo != null and main.relevo.no_mar(pos):
				cor = Color(0.2, 0.38, 0.55)
			cor.a = 0.85
			img.set_pixel(x, y, cor)
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- névoa de guerra

func _garantir_nevoa() -> void:
	if explorado.size() == NEVOA_LADO * NEVOA_LADO:
		return
	explorado.resize(NEVOA_LADO * NEVOA_LADO)
	explorado.fill(0)
	_nevoa_img = null
	revelar(Vector3.ZERO, VILA_CONHECIDA)


func _celula(pos: Vector3) -> Vector2i:
	var w := (Vector2(pos.x, pos.z) / ALCANCE + Vector2.ONE) * 0.5 * NEVOA_LADO
	return Vector2i(clampi(int(w.x), 0, NEVOA_LADO - 1), clampi(int(w.y), 0, NEVOA_LADO - 1))


## Já foi visto por alguém do grupo?
func visto(pos: Vector3) -> bool:
	_garantir_nevoa()
	var c := _celula(pos)
	return explorado[c.y * NEVOA_LADO + c.x] == 1


## Quanto do mapa já foi visto (0 a 1), só contando o chão de dentro do mapa.
func fracao_explorada() -> float:
	_garantir_nevoa()
	var total := 0
	var vistos := 0
	for y in NEVOA_LADO:
		for x in NEVOA_LADO:
			var w := (Vector2(x, y) + Vector2(0.5, 0.5)) / NEVOA_LADO * 2.0 - Vector2.ONE
			if w.length() * ALCANCE > main.MAPA_RAIO:
				continue
			if main.relevo != null and main.relevo.no_mar(Vector3(w.x, 0, w.y) * ALCANCE):
				continue  # o mar não conta: só a terra que dá para pisar
			total += 1
			vistos += explorado[y * NEVOA_LADO + x]
	return float(vistos) / maxf(float(total), 1.0)


func revelar(pos: Vector3, raio: float) -> void:
	_garantir_nevoa()
	var c := _celula(pos)
	var r := int(ceil(raio / ALCANCE * 0.5 * NEVOA_LADO))
	var metro := ALCANCE * 2.0 / NEVOA_LADO
	for y in range(maxi(0, c.y - r), mini(NEVOA_LADO, c.y + r + 1)):
		for x in range(maxi(0, c.x - r), mini(NEVOA_LADO, c.x + r + 1)):
			var i := y * NEVOA_LADO + x
			if explorado[i] == 1:
				continue
			var centro := Vector2(x + 0.5, y + 0.5) * metro - Vector2(ALCANCE, ALCANCE)
			if centro.distance_to(Vector2(pos.x, pos.z)) <= raio:
				explorado[i] = 1
				_nevoa_mudou = true


func _revelar_grupo() -> void:
	var quem: Array = [main.player]
	for id in main.remotos:
		quem.append(main.remotos[id])
	for p in quem:
		if is_instance_valid(p) and not main.masmorra.dentro(p.global_position):
			revelar(p.global_position, VISAO)


func _desenhar_nevoa() -> void:
	_garantir_nevoa()
	if _nevoa_img == null:
		_nevoa_img = Image.create(NEVOA_LADO, NEVOA_LADO, false, Image.FORMAT_RGBA8)
		_nevoa_mudou = true
	if _nevoa_mudou:
		_nevoa_mudou = false
		for y in NEVOA_LADO:
			for x in NEVOA_LADO:
				var w := (Vector2(x, y) + Vector2(0.5, 0.5)) / NEVOA_LADO * 2.0 - Vector2.ONE
				var fora: bool = w.length() * ALCANCE > main.MAPA_RAIO + 4.0
				# névoa com manchas, para não parecer um disco liso
				var mancha := sin(x * 0.37 + y * 0.11) * cos(y * 0.29 - x * 0.07) * 0.5 + 0.5
				var cor := COR_NEVOA.darkened(mancha * 0.14)
				cor.a = 0.0 if fora or explorado[y * NEVOA_LADO + x] == 1 else 0.82 + mancha * 0.07
				_nevoa_img.set_pixel(x, y, cor)
		if _nevoa_tex == null:
			_nevoa_tex = ImageTexture.create_from_image(_nevoa_img)
		else:
			_nevoa_tex.update(_nevoa_img)
	_disco_textura(_nevoa_tex)


## Para o salvamento: o mapa explorado comprimido em texto.
func salvar_nevoa() -> String:
	_garantir_nevoa()
	return Marshalls.raw_to_base64(explorado.compress(FileAccess.COMPRESSION_DEFLATE))


## Com `juntar`, soma ao que esta tela já viu (coop); sem, substitui (carregar a temporada).
func carregar_nevoa(texto: String, juntar: bool = false) -> void:
	if texto == "":
		return
	var bruto := Marshalls.base64_to_raw(texto).decompress(NEVOA_LADO * NEVOA_LADO, FileAccess.COMPRESSION_DEFLATE)
	if bruto.size() != NEVOA_LADO * NEVOA_LADO:
		return
	if juntar:
		_garantir_nevoa()
		for i in bruto.size():
			if bruto[i] == 1 and explorado[i] == 0:
				explorado[i] = 1
				_nevoa_mudou = true
		return
	explorado = bruto
	_nevoa_mudou = true
