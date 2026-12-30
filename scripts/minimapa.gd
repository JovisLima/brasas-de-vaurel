## Mapa pequeno no canto: as terras pintadas, trilhas, lagos, o Sino-Brasa, você e o grupo. M mostra o mapa inteiro.
## Névoa de guerra: o que ninguém do grupo visitou fica coberto de nuvens até alguém passar por perto.
## Cada tela revela pelo próprio jogador e pelos outros jogadores que vê, e o mapa explorado
## vai junto do salvamento da temporada.
## Três camadas: o desenho (mapa_pintado.gd), que só anda e aproxima; os ícones (`_topo`), refeitos 10 vezes por segundo; e as
## pontas de lança de quem joga (`_gente`), a cada quadro.
## Cada coisa tem o seu ícone (assets/interface/mapa/<nome>.png, nomes em ICONES) em cima de uma medalha com a forma e a cor do
## tipo dela (TIPOS); dentro da vila a vista de perto aproxima e mostra as construções, com a seta de melhoria e o martelo de
## conserto (avisos_obras.gd) no canto da medalha. Medalhas que se cobririam são afastadas (`_arrumar`).
## Ícone novo: a imagem, uma linha em ICONES, o tipo em TIPO_DE e uma chamada a icone() em _desenhar_topo (ou no desenhar(mm) do
## sistema).
extends Control

const Tema = preload("res://scripts/tema.gd")
const Util = preload("res://scripts/util.gd")
const Idioma = preload("res://scripts/idioma.gd")
const MapaPintado = preload("res://scripts/mapa_pintado.gd")

## Mudou para o mapa inteiro (true) ou voltou ao minimapa.
signal ampliou(sim: bool)

const TAMANHO := 200.0
## Metros do mundo cobertos pela grade da névoa e pelo fundo pintado (do centro até a borda; o mapa tem raio 620).
const ALCANCE := 640.0
## Metros do jogador até a borda do minimapa: perto (padrão) e o mapa inteiro (tecla M).
const VISTAS := [110.0, 640.0]
## Metros até a borda na vista de perto enquanto você está dentro da vila.
const VISTA_VILA := 33.0
## Lado das medalhas no minimapa e no mapa inteiro (que é desenhado maior na tela), e quanto dela o ícone ocupa.
const LADO := 31.0
const LADO_INTEIRO := 11.0
const DENTRO := 0.76
## Altura das letras dos nomes das terras, no mapa inteiro.
const NOME_TAM := 6.0
## No mapa inteiro estes ficam menores: são muitos, e o que se procura ali é o resto.
const MIUDOS := {"acampamento": 0.8, "pilar_apagado": 0.8, "pilar": 0.85, "ruina": 0.85, "ninho": 0.9}
## Nome de cada ícone na legenda do mapa inteiro (na ordem dela).
const ICONES := {
	"sino": "Sino-Brasa", "portao": "Portão", "torre": "Torre-brasa", "forja": "Oficina do Ivo", "curtume": "Curtume da Nena",
	"serraria": "Serraria", "pedreira": "Pedreira", "bau": "Baú", "quadro": "Quadro de pedidos", "cozinha": "Fogueira da cozinha",
	"melhoria": "Dá para melhorar", "conserto": "Precisa de conserto", "municao": "Torre sem munição",
	"acampamento": "Acampamento inimigo", "ninho": "Ninho", "segredo": "Pedra de segredo", "pilar_apagado": "Pilar apagado",
	"pilar": "Pilar aceso", "peca": "Peça de artefato", "portal": "Portal do Guardião", "ruina": "Ruína", "fenda": "Fenda na Névoa",
	"marco": "Marco", "caveira": "Perigo da terra", "barca": "Barca", "bicho": "Bicho selvagem", "montaria": "Sua montaria", "caravana": "Tobias, o mercador",
	"andante": "Ruína Andante", "perdido": "Morador perdido", "aqui": "Marca do grupo", "perigo": "Perigo",
}

## Tipo de cada ícone, que dá a forma e a cor da medalha (assets/interface/mapa/medalha_<tipo>.png). Fora daqui, o ícone vai sem
## medalha: são os avisos pendurados no canto de outro.
const TIPO_DE := {
	"sino": "vila", "portao": "vila", "torre": "vila", "forja": "vila", "curtume": "vila", "serraria": "vila", "pedreira": "vila",
	"bau": "vila", "quadro": "vila", "cozinha": "vila",
	"acampamento": "perigo", "ninho": "perigo", "perigo": "perigo", "fenda": "perigo",
	"segredo": "achado", "pilar_apagado": "achado", "pilar": "achado", "peca": "achado", "portal": "achado", "ruina": "achado",
	"marco": "achado", "barca": "achado",
	"bicho": "gente", "montaria": "gente", "caravana": "gente", "andante": "gente", "perdido": "gente", "aqui": "gente",
}
const TIPOS := ["vila", "achado", "gente", "perigo"]
## Quem importa mais fica por cima e sai menos do lugar quando duas medalhas se cobrem (o resto vale 1; o Sino não sai).
const PESO := {"sino": 9.0, "perdido": 4.0, "fenda": 4.0, "aqui": 4.0, "perigo": 4.0, "andante": 3.0, "caravana": 3.0, "portal": 2.5, "peca": 2.5,
	"portao": 2.0, "barca": 2.0, "pilar": 1.5, "pilar_apagado": 1.5, "bicho": 0.4}

## Células da névoa de guerra (lado × lado cobrindo o mapa todo).
const NEVOA_LADO := 192
## Metros revelados em volta de cada jogador.
const VISAO := 34.0
## A vila começa conhecida.
const VILA_CONHECIDA := 48.0

var main
var tempo := 0.0
var vista := 0
var _raio := 110.0
var _na_vila := false
## Ícones desenhados na última vez e o tipo de cada um (a legenda do mapa inteiro mostra só estes).
var usados := {}
var _tex := {}
var _pintura: Node2D
var _topo: Control
var _gente: Control
## Pontos da tela em cada ponto deste mapa (o HUD o amplia): os traços são feitos na medida da tela, para saírem nítidos.
var _k := 1.0
## O que icone() juntou nesta passada (ver _por) e onde estava o meio do mapa nela.
var _lista: Array = []
var _meio_topo := Vector2.ZERO
## Mapa inteiro: os desvios já calculados e a conta das medalhas de que saíram.
var _desvios: Array = []
var _desvios_de := 0
var _nomes_em: Array = []
var _nomes_de := 0
## A medalha debaixo do mouse no mapa inteiro (índice em _lista, ou -1).
var _apontado := -1
## 1 = já visto.
var explorado := PackedByteArray()
var _nevoa_mudou := true
var _tempo_nevoa := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(TAMANHO, TAMANHO)
	size = Vector2(TAMANHO, TAMANHO)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_topo = _camada(_desenhar_topo)
	_gente = _camada(_desenhar_gente)
	# as imagens ficam prontas aqui, na tela de carregamento: na hora de abrir o mapa seria um engasgo
	for nome in ICONES:
		textura(nome)
	for t in TIPOS:
		textura("medalha_" + t)


func _camada(desenha: Callable) -> Control:
	var c := Control.new()
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(desenha)
	add_child(c)
	return c


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("mapa") and is_visible_in_tree():
		mudar_vista((vista + 1) % VISTAS.size())


func mudar_vista(v: int) -> void:
	vista = v
	_raio = _raio_alvo()
	_apontado = -1
	ampliou.emit(inteiro())
	_acompanhar()
	_topo.queue_redraw()


## Mostrando o mapa inteiro?
func inteiro() -> bool:
	return vista == VISTAS.size() - 1


func _raio_alvo() -> float:
	if _fundo() != null:
		return 125.0 if inteiro() else 52.0
	if inteiro() or main == null or not is_instance_valid(main.player):
		return VISTAS[vista]
	# uma folga entre entrar e sair, para a vista não ficar indo e vindo na beira do muro
	var d := Util.flat_dist(main.player.global_position, Vector3.ZERO)
	_na_vila = d < float(main.MURO_RAIO) + (12.0 if _na_vila else 4.0)
	return VISTA_VILA if _na_vila else float(VISTAS[vista])


## As Fendas Profundas, se é lá que o jogador está: lá o mapa é o do andar.
func _fundo():
	if main == null or main.masmorra == null or not is_instance_valid(main.player) or not main.masmorra.no_fundo(main.player.global_position):
		return null
	return main.masmorra.profundas


## Metros por pixel do minimapa na vista atual (pixels por metro).
func escala() -> float:
	return TAMANHO / 2.0 / _raio


## O zoom ainda está indo de uma vista para a outra: tudo muda de lugar a cada quadro.
func _abrindo() -> bool:
	return absf(_raio - _raio_alvo()) > _raio_alvo() * 0.03


## Centro do minimapa no mundo: o jogador na vista de perto, o meio do mapa na vista inteira.
func _centro() -> Vector2:
	if inteiro() and _fundo() != null:
		var m: Vector3 = _fundo().meio_do_andar()
		return Vector2(m.x, m.z)
	if inteiro() or main == null or not is_instance_valid(main.player):
		return Vector2.ZERO
	return Vector2(main.player.global_position.x, main.player.global_position.z)


func _process(delta: float) -> void:
	if main == null or not is_instance_valid(main.player):
		return
	_tempo_nevoa += delta
	if _tempo_nevoa >= 0.25:
		_tempo_nevoa = 0.0
		_revelar_grupo()
	if absf(_raio - _raio_alvo()) > 0.05:
		_raio = lerpf(_raio, _raio_alvo(), 1.0 - exp(-delta * 5.0))
		_topo.queue_redraw()
	_acompanhar()
	_gente.queue_redraw()
	tempo += delta
	if inteiro() and _apontar():
		_topo.queue_redraw()
	if tempo >= 0.1:
		tempo = 0.0
		_topo.queue_redraw()


## Leva o desenho para onde o jogador está. Entre uma passada e outra os ícones andam junto com ele, sem serem refeitos.
func _acompanhar() -> void:
	if main == null or not is_instance_valid(main.player) or not is_visible_in_tree():
		return
	if _pintura == null:
		_pintura = MapaPintado.new(main)
		add_child(_pintura)
		move_child(_pintura, 0)
	_pintura.visible = _fundo() == null
	# com o esticamento da janela junto (get_screen_transform o deixa de fora, e as letras sairiam borradas)
	_k = maxf((get_viewport().get_final_transform() * get_global_transform_with_canvas()).get_scale().x, 0.1)
	var vista_agora := 2 if inteiro() else (0 if _na_vila else 1)
	_pintura.ajustar(vista_agora, TAMANHO / 2.0 / _raio_alvo() * _k)
	_pintura.acompanhar(_centro(), Vector2(TAMANHO, TAMANHO) / 2.0, escala())
	_pintura.engolir(main.raio_nevoa)
	if _nevoa_mudou:
		_nevoa_mudou = false
		_garantir_nevoa()
		_pintura.mostrar_visto(explorado, NEVOA_LADO, ALCANCE)
	_topo.position = (_meio_topo - _centro()) * escala()


## Posição no minimapa (pode cair fora do disco; icone() cuida de esconder ou prender na borda).
func _p_livre(w: Vector3) -> Vector2:
	return Vector2(TAMANHO, TAMANHO) / 2.0 + (Vector2(w.x, w.z) - _centro()) * escala()


func _dentro(q: Vector2) -> bool:
	return q.distance_to(Vector2(TAMANHO, TAMANHO) / 2.0) <= TAMANHO / 2.0 - 1.0


## Põe o ícone `nome` (chave de ICONES) no lugar `w` do mundo. Fora do disco ele some, a não ser que `preso`:
## aí fica menor na borda, com uma ponta que mostra a direção. `pulsa` cresce e encolhe, para o que é da hora. `extra`: "tipo"
## (outra medalha), "desenho" (outra imagem) e "rotulo" (o nome que aparece com o mouse em cima, no mapa inteiro).
## Só junta: quem desenha é _por(), depois de afastar os que se cobrem. Devolve a ficha dele (vazia se ficou de fora).
func icone(nome: String, w: Vector3, preso: bool = false, pulsa: bool = false, tom: Color = Color.WHITE, tam: float = 1.0, extra: Dictionary = {}) -> Dictionary:
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	var q := _p_livre(w)
	var lado := (LADO_INTEIRO * float(MIUDOS.get(nome, 1.0)) if inteiro() else LADO) * tam
	var lim := TAMANHO / 2.0 - lado * 0.5 - 4.0
	var longe := false
	if q.distance_to(c) > lim:
		if not preso and q.distance_to(c) > lim + lado * 0.4:
			return {}
		longe = preso and q.distance_to(c) > lim + lado * 0.5
		q = c + (q - c).normalized() * lim
		if preso:
			lado *= 0.88
	var tipo := String(extra.get("tipo", TIPO_DE.get(nome, "")))
	usados[nome] = tipo
	var f := {"nome": nome, "q": q, "lado": lado, "tom": tom, "pulsa": pulsa, "tipo": tipo, "longe": longe, "peso": float(PESO.get(nome, 1.0)) * tam,
		"desenho": String(extra.get("desenho", nome)), "rotulo": String(extra.get("rotulo", "")), "selos": []}
	_lista.append(f)
	return f


func textura(nome: String) -> Texture2D:
	if not _tex.has(nome):
		_tex[nome] = reduzivel(Tema.tex("mapa/" + nome))
	return _tex[nome]


## A mesma imagem com as cópias menores dela (mipmaps): as da interface são importadas sem, e um ícone de 96 pontos desenhado com
## 25 sai serrilhado.
static func reduzivel(t: Texture2D) -> Texture2D:
	if t == null:
		return null
	var img := t.get_image()
	if img == null or img.is_empty():
		return t
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## O ícone na medalha dele, para a legenda.
func medalha(nome: String, lado: float) -> Control:
	var r := Control.new()
	r.custom_minimum_size = Vector2(lado, lado)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tipo := String(usados.get(nome, TIPO_DE.get(nome, "")))
	for t in [["medalha_" + tipo, 1.0], [nome, DENTRO if tipo != "" else 0.92]]:
		if t[0] == "medalha_":
			continue
		var img := TextureRect.new()
		img.texture = textura(t[0])
		img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.size = Vector2(lado, lado) * float(t[1])
		img.position = (Vector2(lado, lado) - img.size) / 2.0
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_child(img)
	return r


## Os nomes que estão no mapa agora, na ordem da legenda: por tipo, e os avisos no fim.
func na_legenda() -> Array:
	var r: Array = []
	for tipo in TIPOS + [""]:
		for n in ICONES:
			if usados.has(n) and String(usados[n]) == tipo:
				r.append(n)
	return r


## Afasta as medalhas que se cobrem. A mais importante quase não sai do lugar, e nenhuma vai longe de onde a coisa está.
func _arrumar() -> void:
	var n := _lista.size()
	if inteiro():
		# no mapa inteiro são muitas e quase nada anda: a conta só é refeita quando alguma muda de lugar
		var conta := n
		var parados := 0
		for f in _lista:
			var este := hash(f["nome"]) + roundi(f["q"].x) * 7919 + roundi(f["q"].y) * 104729
			conta = (conta * 31 + este) & 0x7fffffffffff
			if f["tipo"] != "gente":
				parados = (parados * 31 + este) & 0x7fffffffffff
		if conta != _desvios_de or _desvios.size() != n:
			_desvios_de = conta
			_desvios = _afastar()
		# os nomes só se mexem quando muda o que é do lugar, não a cada passo de quem anda
		if parados != _nomes_de and not _abrindo():
			_nomes_de = parados
			_nomes_em.clear()
	else:
		_desvios = _afastar()
		_desvios_de = 0
	for i in n:
		_lista[i]["q"] += _desvios[i]


func _afastar() -> Array:
	var n := _lista.size()
	var qs := PackedVector2Array()
	var raios := PackedFloat32Array()
	var pesos := PackedFloat32Array()
	for f in _lista:
		qs.append(f["q"])
		raios.append(float(f["lado"]) * 0.5)
		pesos.append(f["peso"])
	var de := qs.duplicate()
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	for volta in (1 if _abrindo() else 5):
		var mexeu := false
		for i in n:
			for j in range(i + 1, n):
				var d := qs[j] - qs[i]
				var quer := (raios[i] + raios[j]) * 0.9
				if absf(d.x) >= quer or absf(d.y) >= quer:
					continue
				var tem := d.length()
				if tem >= quer:
					continue
				mexeu = true
				if tem < 0.01:
					d = Vector2.RIGHT.rotated(float(i) * 2.4)
					tem = 1.0
				d *= (quer - tem) / tem
				var parte := pesos[j] / (pesos[i] + pesos[j])
				qs[i] -= d * parte
				qs[j] += d * (1.0 - parte)
		for i in n:
			var solto := 0.0 if pesos[i] >= 9.0 else raios[i] * 1.7
			qs[i] = de[i] + (qs[i] - de[i]).limit_length(solto)
			qs[i] = c + (qs[i] - c).limit_length(TAMANHO / 2.0 - raios[i] - 3.0)
		if not mexeu:
			break
	var r: Array = []
	for i in n:
		r.append(qs[i] - de[i])
	return r


## Desenha o que icone() juntou: os menos importantes primeiro, cada um com a medalha, o ícone e os avisos no canto.
func _por() -> void:
	_arrumar()
	var ordem := range(_lista.size())
	ordem.sort_custom(func(a, b): return _lista[a]["peso"] < _lista[b]["peso"] if _lista[a]["peso"] != _lista[b]["peso"] else a < b)
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	for i in ordem:
		var f: Dictionary = _lista[i]
		var q: Vector2 = f["q"]
		var lado: float = f["lado"]
		if f["pulsa"]:
			lado *= 1.0 + 0.12 * sin(Time.get_ticks_msec() / 220.0)
		if i == _apontado:
			lado *= 1.2
		if f["longe"]:
			# a ponta na borda: está para aquele lado
			var d := (q - c).normalized()
			var lado_d := Vector2(-d.y, d.x)
			var pe := q + d * lado * 0.4
			_topo.draw_colored_polygon(PackedVector2Array([q + d * lado * 0.72, pe + lado_d * lado * 0.2, pe - lado_d * lado * 0.2]), Color(1.0, 0.82, 0.5))
		if f["tipo"] != "":
			_imagem("medalha_" + f["tipo"], q, lado, Color(1, 1, 1, f["tom"].a))
		_imagem(f["desenho"], q, lado * (DENTRO if f["tipo"] != "" else 1.0), f["tom"])
		for k in mini(2, f["selos"].size()):
			_selo(f["selos"][k], q + Vector2(lado * (0.4 - 0.8 * k), -lado * 0.36), lado)


## Traço e disco em metros do mundo, para quem desenha o próprio chão (fendas_profundas.gd).
func linha(de: Vector3, ate: Vector3, cor: Color, largura: float) -> void:
	_topo.draw_line(_p_livre(de), _p_livre(ate), cor, largura, true)


func disco(onde: Vector3, raio_m: float, cor: Color, beira: Color) -> void:
	var q := _p_livre(onde)
	_topo.draw_circle(q, raio_m * escala(), cor, true, -1.0, true)
	_topo.draw_arc(q, raio_m * escala(), 0.0, TAU, 40, beira, 1.6, true)


func _imagem(nome: String, q: Vector2, lado: float, tom: Color = Color.WHITE) -> void:
	var t := textura(nome)
	if t != null:
		_topo.draw_texture_rect(t, Rect2(q - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false, tom)


## No mapa inteiro, qual medalha está debaixo do mouse. Verdadeiro se mudou.
func _apontar() -> bool:
	var m := _topo.get_local_mouse_position()
	var perto := -1
	var dist := INF
	for i in _lista.size():
		var d: float = (_lista[i]["q"] as Vector2).distance_to(m)
		if d < float(_lista[i]["lado"]) * 0.55 and d < dist:
			dist = d
			perto = i
	var mudou := perto != _apontado
	_apontado = perto
	return mudou


## Ponta de lança com contorno: você (clara) e os companheiros (azul), virada para onde cada um olha.
func _ponteiro(p, cor: Color, r: float) -> void:
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	var q := _p_livre(p.global_position)
	if q.distance_to(c) > TAMANHO / 2.0 - 9.0:
		q = c + (q - c).normalized() * (TAMANHO / 2.0 - 9.0)
	var f := Vector2(p.facing.x, p.facing.z).normalized()
	if f == Vector2.ZERO:
		f = Vector2.UP
	var n := Vector2(-f.y, f.x)
	q *= _k
	r *= _k
	var ponta := q + f * r * 1.25
	var pe := q - f * r * 0.4
	var a := q - f * r * 0.95 + n * r * 0.85
	var b := q - f * r * 0.95 - n * r * 0.85
	var volta := PackedVector2Array([ponta, a, pe, b, ponta])
	_gente.draw_circle(q, r * 1.7, Color(cor, 0.2), true, -1.0, true)
	_gente.draw_polyline(volta, Color(0.12, 0.07, 0.05), r * 0.62, true)
	_gente.draw_colored_polygon(PackedVector2Array([ponta, a, pe]), cor)
	_gente.draw_colored_polygon(PackedVector2Array([ponta, pe, b]), cor.darkened(0.26))
	_gente.draw_polyline(volta, cor.lightened(0.3), maxf(1.0, r * 0.12), true)


func _desenhar_gente() -> void:
	if main == null or not is_instance_valid(main.player):
		return
	_gente.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / _k)
	var r := 6.6 if not inteiro() else 3.2
	for id in main.remotos:
		var o = main.remotos[id]
		if is_instance_valid(o):
			_ponteiro(o, Color(0.45, 0.8, 1.0), r)
	_ponteiro(main.player, Color(1.0, 0.96, 0.84), r)


## Vila: o Sino sempre à vista. De perto, cada construção com o seu aviso; de longe, os avisos juntos ao lado do Sino.
func _desenhar_vila() -> void:
	var avisos: Array = main.avisos_obras.lista if main.avisos_obras != null else []
	var perto := escala() * float(main.MURO_RAIO) > 40.0
	var fichas := {}  # nó da construção -> ficha do ícone dela, para o aviso ir junto
	if perto:
		for s in main.get_tree().get_nodes_in_group("structures"):
			if s.kind in ["torre", "serraria", "pedreira"]:
				fichas[s] = icone(s.kind, s.global_position, false, false, Color.WHITE, 0.85)
		for k in main.lotes:
			if main.lotes[k].visible:
				fichas[main.lotes[k]] = icone(k, main.lotes[k].global_position, false, false, Color(0.55, 0.55, 0.6), 0.85)
		for g in main.get_tree().get_nodes_in_group("portoes"):
			fichas[g] = icone("portao", g.global_position, false, false, Color(0.75, 0.5, 0.45) if g.caido() else Color.WHITE, 0.92)
		fichas[main.forge] = icone("forja", main.forge.global_position, false, false, Color.WHITE, 0.92)
		fichas[main.nena] = icone("curtume", main.nena.global_position, false, false, Color.WHITE, 0.92)
		icone("bau", main.bau_vila.global_position, false, false, Color.WHITE, 0.8)
		icone("cozinha", main.pesca.fogueira.global_position, false, false, Color.WHITE, 0.8)
		icone("quadro", main.missoes.QUADRO_POS, false, false, Color.WHITE, 0.8)
	var sino := icone("sino", Vector3.ZERO, true, false, Color.WHITE, 1.2)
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
		if tipos.is_empty():
			continue
		# construção longe da vila (torre no caminho) não entra no resumo do Sino: tem o próprio aviso
		var longe: bool = Util.flat_dist(a["no"].global_position, Vector3.ZERO) > float(main.MURO_RAIO) + 4.0
		if not perto and not longe:
			for t in tipos:
				resumo[t[0]] = t[1]
			continue
		if _p_livre(a["no"].global_position).distance_to(c) > TAMANHO / 2.0 - 6.0:
			continue
		var f: Dictionary = fichas.get(a["no"], {})
		if f.is_empty():
			f = {"nome": "", "q": _p_livre(a["no"].global_position), "lado": LADO_INTEIRO if inteiro() else LADO, "tom": Color.WHITE, "pulsa": false, "tipo": "",
				"longe": false, "peso": 1.0, "desenho": "", "rotulo": "", "selos": []}
			_lista.append(f)
		f["selos"].append_array(tipos)
	for t in resumo:
		sino["selos"].append([t, resumo[t]])


func _selo(t: Array, q: Vector2, lado: float) -> void:
	var pulso := 1.0 + 0.1 * sin(Time.get_ticks_msec() / 260.0)
	usados[t[0]] = ""
	_imagem(t[0], q, lado * 0.58 * pulso, t[1])


## Círculo no chão do mapa (a volta de uma pista).
func arco(centro_w: Vector3, raio_m: float, cor: Color, largura: float) -> void:
	var q := _p_livre(centro_w) * _k
	var r := raio_m * escala() * _k
	_topo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / _k)
	_topo.draw_circle(q, r, Color(cor, cor.a * 0.14), true, -1.0, true)
	_topo.draw_arc(q, r, 0.0, TAU, 64, Color(MapaPintado.TINTA, 0.5), largura * 1.5 + 2.0, true)
	_topo.draw_arc(q, r, 0.0, TAU, 64, cor, largura * 1.5, true)
	_topo.draw_set_transform(Vector2.ZERO)


func _desenhar_topo() -> void:
	if main == null or not is_instance_valid(main.player):
		return
	usados.clear()
	_lista.clear()
	_meio_topo = _centro()
	_topo.position = Vector2.ZERO
	if _fundo() != null:
		_fundo().desenhar_mapa(self)
		for pg in main.comunicacao.pings:
			icone("perigo" if pg["tipo"] == "perigo" else "aqui", pg["pos"], true, true)
		_por()
		return
	# o colosso não aparece no minimapa: só a direção de onde ele vem (indicador da HUD)
	_desenhar_barcas()
	if main.exploracao != null:
		main.exploracao.desenhar(self)
	if main.marcos != null:
		main.marcos.desenhar(self)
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
	_por()
	if inteiro():
		if not _abrindo():
			_nomes()
		_rosa()
		_rotulo()


## Os cais das barcas e, no mapa inteiro, o caminho delas pelo mar.
func _desenhar_barcas() -> void:
	for id in main.travessia.ilhas:
		var il: Dictionary = main.travessia.ilhas[id]
		if not il.has("cais_c") or not il.has("cais_i"):
			continue
		var pronta: bool = main.travessia.balsa_pronta(id)
		var vi_c := visto(il["cais_c"].global_position)
		var vi_i := visto(il["cais_i"].global_position)
		if vi_c or vi_i:
			_rota(il, Color(1.0, 0.95, 0.8, 0.95) if pronta else Color(1.0, 0.95, 0.8, 0.45))
		for k in ["cais_c", "cais_i"]:
			# de longe os dois cais ficariam um em cima do outro: basta um
			if not visto(il[k].global_position) or (k == "cais_i" and inteiro() and vi_c):
				continue
			var f := icone("barca", il[k].global_position, false, false, Color.WHITE, 1.0, {"rotulo": tr("Barca: %s") % tr(String(il.get("nome", "")))} if il.has("nome") else {})
			if not f.is_empty() and not pronta:
				f["selos"].append(["conserto", Color.WHITE if Game.can_pay(main.travessia.custo(id)) else Color(0.65, 0.63, 0.63, 0.9)])


## A linha pontilhada da viagem.
func _rota(il: Dictionary, cor: Color) -> void:
	var pts := PackedVector2Array()
	var caminho = il.get("caminho")
	if caminho is Array and not caminho.is_empty() and caminho[0] is Curve3D:
		var curva: Curve3D = caminho[0]
		var comp := curva.get_baked_length()
		var passo := 6.0 / (escala() * _k)
		var d := 0.0
		while d <= comp:
			pts.append(_p_livre(curva.sample_baked(d)))
			d += maxf(passo, 1.0) * 1.7
	var r := 2.2 / _k
	for q in pts:
		if _dentro(q):
			_topo.draw_circle(q, r * 1.7, Color(MapaPintado.TINTA, cor.a * 0.55))
	for q in pts:
		if _dentro(q):
			_topo.draw_circle(q, r, cor)


func _largura(txt: String, tam: float) -> float:
	return Tema.fonte(false, 700).get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * tam / 100.0


## O x em que um texto de `meia` largura centrado em `q` fica todo dentro do disco: perto da beira ele se encosta para dentro.
func _no_disco(q: Vector2, meia: float) -> float:
	var folga := sqrt(maxf(pow(TAMANHO / 2.0 - 6.0, 2.0) - pow(absf(q.y - TAMANHO / 2.0) + 4.0, 2.0), 0.0)) - meia
	return clampf(q.x, TAMANHO / 2.0 - maxf(folga, 0.0), TAMANHO / 2.0 + maxf(folga, 0.0))


## Texto com contorno, no tamanho certo da tela, centrado em `q`.
func _texto(txt: String, q: Vector2, tam: float, cor: Color) -> void:
	var fonte := Tema.fonte(false, 700)
	var pt := maxi(8, roundi(tam * _k))
	var larg := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pt)
	var pos := q * _k + Vector2(-larg.x / 2.0, (fonte.get_ascent(pt) - fonte.get_descent(pt)) / 2.0)
	_topo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / _k)
	_topo.draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, maxi(4, roundi(pt * 0.42)), Color(0.1, 0.06, 0.05, 0.9))
	_topo.draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, cor)
	_topo.draw_set_transform(Vector2.ZERO)


## O nome de cada lugar e quanto ele é perigoso hoje, de 1 a 5 caveiras (perigo.gd). Aparece mesmo no que ninguém visitou: é para
## escolher aonde ir. Só no mapa inteiro; de perto o nome fica ao lado do minimapa.
func _nomes() -> void:
	var primeiro := _nomes_em.is_empty()
	for i in main.regioes.size():
		var reg: Dictionary = main.regioes[i]
		var c := _p_livre(reg["centro"])
		if primeiro:
			_nomes_em.append(_vao_do_nome(c, _largura(tr(String(reg["nome"])), NOME_TAM) / 2.0))
		if main.na_nevoa(reg["centro"]):
			continue
		var q: Vector2 = _nomes_em[i]
		var n: int = main.Perigo.caveiras(String(reg["bioma"]), main.day)
		var nome := tr(String(reg["nome"]))
		q.x = _no_disco(q, _largura(nome, NOME_TAM) / 2.0)
		_texto(nome, q - Vector2(0, 2.4 if n > 0 else 0.0), NOME_TAM, Color(1.0, 0.93, 0.78) if visto(reg["centro"]) else Color(0.87, 0.85, 0.88))
		for k in n:
			usados["caveira"] = ""
			_imagem("caveira", q + Vector2(4.6 * (k - (n - 1) / 2.0), 3.4), 6.0)


## Onde o nome (de `meia` largura, com as caveiras embaixo) cobre menos medalhas: no meio da terra ou por perto.
func _vao_do_nome(c: Vector2, meia: float) -> Vector2:
	var melhor := c
	var nota := INF
	var obstaculos: Array = [_p_livre(main.player.global_position)]
	for i in 4:
		obstaculos.append(Vector2(TAMANHO, TAMANHO) / 2.0 + Vector2.UP.rotated(PI / 2.0 * i) * (TAMANHO / 2.0 - 7.0))
	var perto := _lista.filter(func(f): return f["tipo"] != "gente" and absf(f["q"].x - c.x) < meia + 34.0 and absf(f["q"].y - c.y) < 42.0)
	for dy in range(-27, 28, 3):
		for dx in range(-24, 25, 6):
			var q := c + Vector2(dx, dy)
			q.x = _no_disco(q, meia)
			# sair do meio da terra custa: longe demais, o nome parece de outra
			var custo := Vector2((q.x - c.x) * 0.7, q.y - c.y).length() * 0.045
			for f in perto:
				if custo >= nota:
					break
				var d: Vector2 = (f["q"] as Vector2) - q
				var r := float(f["lado"]) * 0.5
				var cobre := clampf(meia + r - absf(d.x), 0.0, r * 2.0) * clampf(6.0 + r - absf(d.y), 0.0, r * 2.0) / (r * r * 4.0)
				custo += cobre * maxf(1.0, float(f["peso"]) * 0.6)
			# nem em cima de quem está jogando, nem dos rumos na beira
			for w in obstaculos:
				if absf(w.x - q.x) < meia + 6.0 and absf(w.y - q.y) < 10.0:
					custo += 1.5
			for i in _nomes_em.size():
				var outro: Vector2 = _nomes_em[i]
				if absf(outro.x - q.x) < meia + 26.0 and absf(outro.y - q.y) < 13.0:
					custo += 5.0
			if custo < nota - 0.01:
				nota = custo
				melhor = q
	return melhor


## Os quatro rumos, na beira.
func _rosa() -> void:
	var c := Vector2(TAMANHO, TAMANHO) / 2.0
	# letra solta não passa pela tradução: "O" e "L" também são teclas
	var letras := "NESW" if Idioma.atual() == "en" else "NLSO"
	for i in 4:
		_texto(letras[i], c + Vector2.UP.rotated(PI / 2.0 * i) * (TAMANHO / 2.0 - 7.0), 6.0, Color(1.0, 0.78, 0.45))


## O nome do que está debaixo do mouse.
func _rotulo() -> void:
	if _apontado < 0 or _apontado >= _lista.size():
		return
	var f: Dictionary = _lista[_apontado]
	if f["nome"] == "":
		return
	var txt: String = f["rotulo"] if f["rotulo"] != "" else tr(ICONES[f["nome"]])
	var q: Vector2 = f["q"] - Vector2(0, float(f["lado"]) * 0.6 + 5.0)
	var meia := _largura(txt, 6.2) / 2.0 + 3.0
	for i in _nomes_em.size():
		# em cima taparia o nome da terra: vai para baixo do ícone
		if absf(_nomes_em[i].y - q.y) < 9.0 and absf(_nomes_em[i].x - q.x) < meia + 20.0 and q.y < f["q"].y:
			q.y = f["q"].y * 2.0 - q.y
	q.x = _no_disco(q, meia)
	_topo.draw_style_box(_faixa_do_rotulo(), Rect2(q - Vector2(meia, 4.6), Vector2(meia * 2.0, 9.2)))
	_texto(txt, q, 6.2, Color(1.0, 0.93, 0.8))


var _faixa_rotulo: StyleBoxFlat
func _faixa_do_rotulo() -> StyleBoxFlat:
	if _faixa_rotulo == null:
		_faixa_rotulo = StyleBoxFlat.new()
		_faixa_rotulo.bg_color = Color(0.08, 0.065, 0.075, 0.94)
		_faixa_rotulo.border_color = Color(0.72, 0.42, 0.2)
		_faixa_rotulo.set_border_width_all(1)
		_faixa_rotulo.set_corner_radius_all(2)
		_faixa_rotulo.anti_aliasing_size = 0.4
	return _faixa_rotulo


# ---------------------------------------------------------------- névoa de guerra

func _garantir_nevoa() -> void:
	if explorado.size() == NEVOA_LADO * NEVOA_LADO:
		return
	explorado.resize(NEVOA_LADO * NEVOA_LADO)
	explorado.fill(0)
	_nevoa_mudou = true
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
