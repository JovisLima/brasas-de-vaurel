## Mapa pequeno no canto: biomas, trilhas, lagos, o Sino-Brasa, você e o colosso da noite.
## Névoa de guerra: o que ninguém do grupo visitou fica coberto até alguém passar por perto.
## Cada tela revela pelo próprio jogador e pelos outros jogadores que vê, e o mapa explorado
## vai junto do salvamento da temporada.
## Cada coisa tem o seu ícone (assets/interface/mapa/<nome>.png, nomes em ICONES); dentro da vila a vista
## de perto aproxima e mostra as construções, com a seta de melhoria e o martelo de conserto (avisos_obras.gd).
## Ícone novo: a imagem, uma linha em ICONES e uma chamada a icone() em _draw (ou no desenhar(mm) do sistema).
extends Control

const Tema = preload("res://scripts/tema.gd")
const Util = preload("res://scripts/util.gd")

## Mudou para o mapa inteiro (true) ou voltou ao minimapa.
signal ampliou(sim: bool)

const TAMANHO := 200.0
## Metros do mundo cobertos pela grade da névoa e pelo fundo pintado (do centro até a borda; o mapa tem raio 620).
const ALCANCE := 640.0
## Metros do jogador até a borda do minimapa: perto (padrão) e o mapa inteiro (tecla M).
const VISTAS := [110.0, 640.0]
## Metros até a borda na vista de perto enquanto você está dentro da vila.
const VISTA_VILA := 33.0
## Lado dos ícones no minimapa e no mapa inteiro (que é desenhado maior na tela).
const LADO := 25.0
const LADO_INTEIRO := 10.0
## Nome de cada ícone na legenda do mapa inteiro (na ordem dela).
const ICONES := {
	"sino": "Sino-Brasa", "portao": "Portão", "torre": "Torre-brasa", "forja": "Oficina do Ivo", "curtume": "Curtume da Nena",
	"serraria": "Serraria", "pedreira": "Pedreira", "bau": "Baú", "quadro": "Quadro de pedidos", "cozinha": "Fogueira da cozinha",
	"melhoria": "Dá para melhorar", "conserto": "Precisa de conserto", "municao": "Torre sem munição",
	"acampamento": "Acampamento inimigo", "ninho": "Ninho", "segredo": "Pedra de segredo", "pilar_apagado": "Pilar apagado",
	"pilar": "Pilar aceso", "peca": "Peça de artefato", "portal": "Portal do Guardião", "ruina": "Ruína", "fenda": "Fenda na Névoa",
	"marco": "Marco", "caveira": "Perigo da terra", "balsa": "Barca", "bicho": "Bicho selvagem", "montaria": "Sua montaria", "caravana": "Tobias, o mercador",
	"andante": "Ruína Andante", "perdido": "Morador perdido", "aqui": "Marca do grupo", "perigo": "Perigo",
}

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
var _raio := 110.0
var _na_vila := false
## Ícones desenhados na última vez (a legenda do mapa inteiro mostra só estes).
var usados := {}
var _tex := {}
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
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mapa") and is_visible_in_tree():
		mudar_vista((vista + 1) % VISTAS.size())


func mudar_vista(v: int) -> void:
	vista = v
	_raio = _raio_alvo()
	ampliou.emit(inteiro())
	queue_redraw()


## Mostrando o mapa inteiro?
func inteiro() -> bool:
	return vista == VISTAS.size() - 1


func _raio_alvo() -> float:
	if inteiro() or main == null or not is_instance_valid(main.player):
		return VISTAS[vista]
	# uma folga entre entrar e sair, para a vista não ficar indo e vindo na beira do muro
	var d := Util.flat_dist(main.player.global_position, Vector3.ZERO)
	_na_vila = d < float(main.MURO_RAIO) + (12.0 if _na_vila else 4.0)
	return VISTA_VILA if _na_vila else float(VISTAS[vista])


## Metros por pixel do minimapa na vista atual (pixels por metro).
func escala() -> float:
	return TAMANHO / 2.0 / _raio


## Centro do minimapa no mundo: o jogador na vista de perto, o meio do mapa na vista inteira.
func _centro() -> Vector2:
	if inteiro() or main == null or not is_instance_valid(main.player):
		return Vector2.ZERO
	return Vector2(main.player.global_position.x, main.player.global_position.z)


func _process(delta: float) -> void:
	_tempo_nevoa += delta
	if _tempo_nevoa >= 0.25 and main != null and is_instance_valid(main.player):
		_tempo_nevoa = 0.0
		_revelar_grupo()
	tempo += delta
	if tempo >= (0.033 if absf(_raio - _raio_alvo()) > 0.5 else 0.1):
		_raio = lerpf(_raio, _raio_alvo(), 1.0 - exp(-tempo * 5.0))
		tempo = 0.0
		queue_redraw()


## Posição no minimapa (pode cair fora do disco; icone() cuida de esconder ou prender na borda).
func _p_livre(w: Vector3) -> Vector2:
	return Vector2(TAMANHO, TAMANHO) / 2.0 + (Vector2(w.x, w.z) - _centro()) * escala()


func _dentro(q: Vector2) -> bool:
	return q.distance_to(Vector2(TAMANHO, TAMANHO) / 2.0) <= TAMANHO / 2.0 - 1.0


## Desenha o ícone `nome` (chave de ICONES) no lugar `w` do mundo. Fora do disco ele some, a não ser que `preso`:
## aí fica menor na borda, mostrando a direção. `pulsa` cresce e encolhe, para o que é da hora.
func icone(nome: String, w: Vector3, preso: bool = false, pulsa: bool = false, tom: Color = Color.WHITE, tam: float = 1.0) -> void:
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	var q := _p_livre(w)
	var lado := (LADO_INTEIRO if inteiro() else LADO) * tam
	var lim := TAMANHO / 2.0 - lado * 0.5 - 4.0
	if q.distance_to(c) > lim:
		if not preso and q.distance_to(c) > lim + lado * 0.4:
			return
		q = c + (q - c).normalized() * lim
		if preso:
			lado *= 0.85
	if pulsa:
		lado *= 1.0 + 0.16 * sin(Time.get_ticks_msec() / 220.0)
	_desenhar_icone(nome, q, lado, tom)


func _desenhar_icone(nome: String, q: Vector2, lado: float, tom: Color = Color.WHITE) -> void:
	usados[nome] = true
	var t := textura(nome)
	if t != null:
		draw_texture_rect(t, Rect2(q - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false, tom)


func textura(nome: String) -> Texture2D:
	if not _tex.has(nome):
		_tex[nome] = Tema.tex("mapa/" + nome)
	return _tex[nome]


## Ponta de lança com contorno: você (branca) e os companheiros (azul), virada para onde cada um olha.
func _ponteiro(p, cor: Color, r: float) -> void:
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	var q := _p_livre(p.global_position)
	if q.distance_to(c) > TAMANHO / 2.0 - 9.0:
		q = c + (q - c).normalized() * (TAMANHO / 2.0 - 9.0)
	var f := Vector2(p.facing.x, p.facing.z).normalized()
	if f == Vector2.ZERO:
		f = Vector2.UP
	var n := Vector2(-f.y, f.x)
	var forma := func(k: float) -> PackedVector2Array:
		return PackedVector2Array([q + f * r * 1.15 * k, q - f * r * 0.8 * k + n * r * 0.8 * k, q - f * r * 0.35 * k, q - f * r * 0.8 * k - n * r * 0.8 * k])
	draw_colored_polygon(forma.call(1.45), Color(0.12, 0.08, 0.06, 0.95))
	draw_colored_polygon(forma.call(1.0), cor)


## Vila: o Sino sempre à vista. De perto, cada construção com o seu aviso; de longe, os avisos juntos ao lado do Sino.
func _desenhar_vila() -> void:
	var avisos: Array = main.avisos_obras.lista if main.avisos_obras != null else []
	var perto := escala() * float(main.MURO_RAIO) > 40.0
	if perto:
		for s in main.get_tree().get_nodes_in_group("structures"):
			if s.kind in ["torre", "serraria", "pedreira"]:
				icone(s.kind, s.global_position, false, false, Color.WHITE, 0.85)
		for k in main.lotes:
			if main.lotes[k].visible:
				icone(k, main.lotes[k].global_position, false, false, Color(0.55, 0.55, 0.6), 0.85)
		for g in main.get_tree().get_nodes_in_group("portoes"):
			icone("portao", g.global_position, false, false, Color(0.75, 0.5, 0.45) if g.caido() else Color.WHITE)
		icone("forja", main.forge.global_position)
		icone("curtume", main.nena.global_position)
		icone("bau", main.bau_vila.global_position, false, false, Color.WHITE, 0.8)
		icone("cozinha", main.pesca.fogueira.global_position, false, false, Color.WHITE, 0.8)
		icone("quadro", main.missoes.QUADRO_POS, false, false, Color.WHITE, 0.8)
	icone("sino", Vector3.ZERO, true, false, Color.WHITE, 1.25)
	var lado := LADO_INTEIRO if inteiro() else LADO
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	var resumo := {}
	for a in avisos:
		if not is_instance_valid(a["no"]):
			continue
		var tipos: Array = []
		if a.get("municao", false):
			tipos.append(["municao", Color.WHITE if a["tem"] else Color(0.65, 0.63, 0.63, 0.9)])
		if a["melhoria"]:
			tipos.append(["melhoria", Color.WHITE])
		if a["conserto"]:
			tipos.append(["conserto", Color.WHITE if a["pode"] else Color(0.65, 0.63, 0.63, 0.9)])
		# construção longe da vila (torre no caminho) não entra no resumo do Sino: tem o próprio aviso
		var longe: bool = Util.flat_dist(a["no"].global_position, Vector3.ZERO) > float(main.MURO_RAIO) + 4.0
		if not perto and not longe:
			for t in tipos:
				resumo[t[0]] = t[1]
			continue
		var q := _p_livre(a["no"].global_position)
		if q.distance_to(c) > TAMANHO / 2.0 - 6.0:
			continue
		for i in mini(2, tipos.size()):
			_selo(tipos[i], q + Vector2(lado * (0.42 - 0.84 * i), -lado * 0.42), lado)
	if not resumo.is_empty():
		var qs := _p_livre(Vector3.ZERO)
		if qs.distance_to(c) > TAMANHO / 2.0 - lado * 0.6 - 4.0:
			qs = c + (qs - c).normalized() * (TAMANHO / 2.0 - lado * 0.6 - 4.0)
		var i := 0
		for t in resumo:
			_selo([t, resumo[t]], qs + Vector2(lado * (0.6 - 1.2 * i), -lado * 0.5), lado)
			i += 1


func _selo(t: Array, q: Vector2, lado: float) -> void:
	var pulso := 1.0 + 0.1 * sin(Time.get_ticks_msec() / 260.0)
	_desenhar_icone(t[0], q, lado * 0.72 * pulso, t[1])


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
	usados.clear()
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
	# a volta da muralha
	arco(Vector3.ZERO, float(main.MURO_RAIO), Color(0.2, 0.13, 0.09, 0.85), 4.0 if not inteiro() else 1.6)
	arco(Vector3.ZERO, float(main.MURO_RAIO), Color(0.86, 0.68, 0.46), 2.0 if not inteiro() else 0.8)
	# o colosso não aparece no minimapa: só a direção de onde ele vem (indicador da HUD)
	if main.exploracao != null:
		main.exploracao.desenhar(self)
	if main.marcos != null:
		main.marcos.desenhar(self)
	for id in main.travessia.ilhas:
		var il: Dictionary = main.travessia.ilhas[id]
		for k in ["cais_c", "cais_i"]:
			if k == "cais_i" and inteiro():
				continue  # de longe os dois cais ficariam um em cima do outro
			if il.has(k) and visto(il[k].global_position):
				icone("balsa", il[k].global_position)
				if not main.travessia.balsa_pronta(id) and _dentro(_p_livre(il[k].global_position)):
					var pode: bool = Game.can_pay(main.travessia.custo(id))
					var lb := LADO_INTEIRO if inteiro() else LADO
					_selo(["conserto", Color.WHITE if pode else Color(0.65, 0.63, 0.63, 0.9)], _p_livre(il[k].global_position) + Vector2(0.42, -0.42) * lb, lb)
	for id in main.ruinas.ruinas:
		var ru: Dictionary = main.ruinas.ruinas[id]
		if ru["estado"] != "saqueada" and visto(ru["centro"]):
			icone("ruina", ru["centro"])
	# bichos: os selvagens (só na vista de perto) e o seu
	for b in main.get_tree().get_nodes_in_group("bichos"):
		if b.montado:
			continue
		if b.selvagem():
			if not inteiro() and visto(b.global_position):
				icone("bicho", b.global_position, false, false, Color.WHITE, 0.7)
		elif b.dono == Rede.meu_id() and b.visible:
			icone("montaria", b.global_position, false, false, Color.WHITE, 0.85)
	_desenhar_vila()
	# a andarilha rara só aparece onde o grupo já explorou
	if main.ruina_andante.ativa and visto(main.ruina_andante.global_position):
		icone("andante", main.ruina_andante.global_position, true, true)
	if main.tobias.visible:
		icone("caravana", main.tobias.global_position, true)
	if main.masmorra.aberta():
		icone("fenda", main.masmorra.entrada_pos, true, true)
	if main.resgates.perdido != "":
		icone("perdido", main.resgates.perdido_pos, true, true)
	if main.missoes.ativo() and main.missoes.atual["tipo"] == "visitar":
		icone("quadro", main.missoes.atual["pos"], true, true)
	if main.pets != null:
		main.pets.desenhar(self)
	if main.marca_guia != null:
		main.marca_guia.desenhar(self)
	for pg in main.comunicacao.pings:
		icone("perigo" if pg["tipo"] == "perigo" else "aqui", pg["pos"], true, true)
	if inteiro():
		_caveiras()
	var r := 7.0 if not inteiro() else 4.0
	for id in main.remotos:
		var o = main.remotos[id]
		if is_instance_valid(o):
			_ponteiro(o, Color(0.5, 0.85, 1.0), r)
	_ponteiro(main.player, Color(1, 1, 1), r)


## Quanto cada lugar é perigoso hoje, de 1 a 5 caveiras (perigo.gd). Aparece mesmo no que ninguém visitou: é para escolher
## aonde ir. Só no mapa inteiro; de perto elas ficam ao lado do nome do lugar.
func _caveiras() -> void:
	for reg in main.regioes:
		var n: int = main.Perigo.caveiras(String(reg["bioma"]), main.day)
		if n == 0 or main.na_nevoa(reg["centro"]):
			continue
		var lado := 8.5
		var passo := 6.6
		var q := _p_livre(reg["centro"]) - Vector2(passo * (n - 1) / 2.0, 0)
		draw_line(q - Vector2(1.5, 0), q + Vector2(passo * (n - 1) + 1.5, 0), Color(0.1, 0.06, 0.05, 0.6), lado + 1.5)
		for i in n:
			_desenhar_icone("caveira", q + Vector2(passo * i, 0), lado)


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
