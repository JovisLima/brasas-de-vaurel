## Tela de carregamento: a arte de Vaurel com o nome do jogo, a etapa, uma barra de brasa e uma dica.
## O mundo é montado de uma vez só (main._ready), sem devolver o controle à Godot; por isso a tela é
## desenhada direto no RenderingServer e cada `passo` força um quadro na hora. Assim a montagem não muda
## em nada (mesma ordem, mesma semente no coop) e o Windows não acha que o jogo travou.
## Pronto o mundo, ela ainda cobre os primeiros quadros (compilação dos shaders) e some aos poucos.
## Só aparece no jogo de verdade: nos testes, com a cena dentro de outra, e sem tela, `abrir` devolve null.
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")
const FUNDO := "res://assets/marca/abertura.png"
const COR_FUNDO := Color(0.051, 0.035, 0.051)
## Tempo mínimo entre dois quadros forçados (cada um pode esperar o VSync e atrasar a montagem).
const INTERVALO_MS := 120
## Quadros do jogo desenhados por trás antes de a tela sumir.
const QUADROS_AQUECER := 4
const SUMIR_S := 0.55
const SUMIR_CLARAO_S := 1.5
const COR_CLARAO := Color(1.0, 0.975, 0.92)

const DICAS := [
	"O Sino-Brasa atrai os Enfumados. De noite, fique perto dele.",
	"Os colossos vêm de longe. Vá ao encontro deles antes que cheguem à vila.",
	"Guarde o que colheu no Baú da Vila: todos do grupo usam o mesmo estoque.",
	"Portões e torres seguram a horda. Melhore a muralha antes da noite do colosso.",
	"O frio e o calor tiram vida. Um traje feito com o material do colosso certo protege você.",
	"A cada noite a névoa engole mais um pedaço do mapa. Explore longe primeiro.",
	"Ganhou um ponto? Abra a árvore de habilidades e escolha um caminho.",
	"No coop, segure o botão de interagir perto de um aliado caído para levantá-lo.",
	"Comer antes da luta dá um bônus por um tempo. Pescar rende bons pratos.",
	"Os moradores resgatados se mudam para a vila.",
]

static var _ultima_dica := -1

var _fundo: RID
var _frente: RID
var _textura: Texture2D
var _fracao := 0.0
var _texto := ""
var _dica := ""
var _espera := ""
var _ultimo_ms := 0
var _pronto := false
var _quadros := 0
var _sumindo := 0.0
## O clarão do Sino-Brasa (queda_sino.gd) no lugar da arte: a tela já estava branca e continua, até o lobby aparecer.
var _clarao := false


## Cria a tela para `main` (chame no começo do _ready). Devolve null quando não é o jogo de verdade.
static func abrir(main: Node) -> CanvasLayer:
	if DisplayServer.get_name() == "headless" or main.get_tree().current_scene != main:
		return null
	var c: CanvasLayer = load("res://scripts/carregando.gd").new()
	main.add_child(c)
	return c


func _ready() -> void:
	layer = 100
	_clarao = Game.clarao
	Game.clarao = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_textura = load(FUNDO)
	_fundo = RenderingServer.canvas_item_create()
	_frente = RenderingServer.canvas_item_create()
	for ci in [_fundo, _frente]:
		RenderingServer.canvas_item_set_parent(ci, get_canvas())
	var n := randi_range(0, DICAS.size() - 1)
	if n == _ultima_dica:
		n = (n + 1) % DICAS.size()
	_ultima_dica = n
	_dica = tr(DICAS[n])
	# nada de clique nem tecla num mundo pela metade
	get_viewport().gui_disable_input = true
	# nem o mundo 3D: desenhá-lo a cada passo custaria mais que montá-lo
	get_viewport().disable_3d = true
	passo(0.0, "Acendendo as brasas...")


func _exit_tree() -> void:
	get_viewport().disable_3d = false
	get_viewport().gui_disable_input = false
	for ci in [_fundo, _frente]:
		if ci.is_valid():
			RenderingServer.free_rid(ci)
	_fundo = RID()
	_frente = RID()


## Avança a barra (0 a 1) e, se vier texto, troca a etapa. Desenha na hora.
func passo(fracao: float, texto: String = "") -> void:
	_fracao = maxf(_fracao, clampf(fracao, 0.0, 1.0))
	var trocou := texto != "" and tr(texto) != _texto
	if trocou:
		_texto = tr(texto)
	var agora := Time.get_ticks_msec()
	if not trocou and agora - _ultimo_ms < INTERVALO_MS:
		return
	_ultimo_ms = agora
	_desenhar()
	DisplayServer.process_events()
	RenderingServer.force_draw()


## O mundo está de pé, mas falta alguém da sala: a tela continua, com quem falta e o que dá para fazer.
func esperar(texto: String, dica: String = "") -> void:
	dica = Game.com_teclas(dica)
	if _pronto or texto + dica == _espera:
		return
	_espera = texto + dica
	_fracao = 0.97
	_texto = texto
	if dica != "":
		_dica = tr(dica)
	_desenhar()


## O mundo está de pé: cobre os primeiros quadros e some. Chamar de novo não faz nada.
func concluir() -> void:
	if _pronto:
		return
	passo(0.97, "Tocando o sino...")
	get_viewport().disable_3d = false
	_pronto = true


## Já dá para ver o mundo por baixo dela?
func saindo() -> bool:
	return _sumindo > 0.0


func _process(delta: float) -> void:
	if not _pronto:
		return
	_quadros += 1
	if _quadros < QUADROS_AQUECER:
		return
	if _quadros == QUADROS_AQUECER:
		_fracao = 1.0
		_desenhar()
		get_viewport().gui_disable_input = false
		return
	# o primeiro quadro depois da montagem traz um delta enorme: limita para o sumiço aparecer
	_sumindo += minf(delta, 0.05)
	var a := 1.0 - smoothstep(0.0, SUMIR_CLARAO_S if _clarao else SUMIR_S, _sumindo)
	for ci in [_fundo, _frente]:
		RenderingServer.canvas_item_set_modulate(ci, Color(1, 1, 1, a))
	if a <= 0.0:
		queue_free()


func _desenhar() -> void:
	var tela := get_viewport().get_visible_rect().size
	RenderingServer.canvas_item_clear(_fundo)
	if _clarao:
		RenderingServer.canvas_item_add_rect(_fundo, Rect2(Vector2.ZERO, tela), COR_CLARAO)
		return
	RenderingServer.canvas_item_add_rect(_fundo, Rect2(Vector2.ZERO, tela), COR_FUNDO)
	if _textura != null:
		# cobre a tela toda sem deformar (igual à imagem de abertura da Godot)
		var t := _textura.get_size()
		var e := maxf(tela.x / t.x, tela.y / t.y)
		_textura.draw_rect(_fundo, Rect2((tela - t * e) / 2.0, t * e), false)
	var ci := _frente
	RenderingServer.canvas_item_clear(ci)
	var u := tela.y / 900.0
	var larg := minf(620.0 * u, tela.x * 0.8)
	var x := (tela.x - larg) / 2.0
	var y := tela.y * 0.855
	var alt := 7.0 * u
	# trilho, brasa e a ponta acesa
	RenderingServer.canvas_item_add_rect(ci, Rect2(x - 2 * u, y - 2 * u, larg + 4 * u, alt + 4 * u), Color(Tema.BORDA, 0.9))
	RenderingServer.canvas_item_add_rect(ci, Rect2(x, y, larg, alt), Color(0.06, 0.045, 0.055))
	var cheio := larg * _fracao
	if cheio > 1.0:
		var q := PackedVector2Array([Vector2(x, y), Vector2(x + cheio, y), Vector2(x + cheio, y + alt), Vector2(x, y + alt)])
		var escuro := Color(0.55, 0.18, 0.07)
		RenderingServer.canvas_item_add_polygon(ci, q, PackedColorArray([escuro, Tema.BRASA_CLARA, Tema.BRASA, escuro]))
		for i in 4:
			RenderingServer.canvas_item_add_circle(ci, Vector2(x + cheio, y + alt / 2.0), (5.0 + i * 4.0) * u, Color(Tema.BRASA, 0.16))
	var f := Tema.fonte(false, 500)
	var ft := Tema.fonte(true, 600)
	var tam := int(round(19.0 * u))
	ft.draw_string(ci, Vector2(0, y - 16.0 * u), _texto, HORIZONTAL_ALIGNMENT_CENTER, tela.x, tam, Tema.BRASA_CLARA)
	f.draw_string(ci, Vector2(0, y + 48.0 * u), _dica, HORIZONTAL_ALIGNMENT_CENTER, tela.x, tam, Tema.TEXTO_SUAVE)
