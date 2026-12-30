## Minigame de domar montaria. Depois do petisco, o jogador sobe no bicho selvagem e ele corcoveia:
## - equilíbrio: o bicho puxa para um lado e o jogador segura para o outro (andar para a esquerda ou direita);
##   no meio da barra a confiança enche; na ponta, o jogador cai;
## - empinada: quando o bicho empina, apertar Interagir (ou Atacar) na hora acalma; errar ou perder a hora desequilibra.
## Cada espécie tem o seu gênio (GENIO). Cair não gasta outro petisco (aquele bicho já comeu) e ainda o cansa.
## Como a pesca, roda no computador de quem está domando; o anfitrião começa e confirma (montarias.gd).
extends Node

const Tema = preload("res://scripts/tema.gd")
const Util = preload("res://scripts/util.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")

## "forca": quanto o bicho puxa; "zona": meia largura da faixa boa (0–1); "tempo": segundos na faixa para
## encher a confiança; "empina": intervalo entre empinadas (s); "vel": quanto ele corre pelo lugar (m/s).
const GENIO := {
	"tartaruga": {"forca": 1.2, "zona": 0.44, "tempo": 6.0, "empina": Vector2(3.2, 4.6), "vel": 1.4},
	"brasalisco": {"forca": 1.9, "zona": 0.38, "tempo": 7.5, "empina": Vector2(2.6, 4.0), "vel": 3.0},
	"corcel": {"forca": 2.4, "zona": 0.35, "tempo": 8.5, "empina": Vector2(2.2, 3.4), "vel": 4.2},
	"draco": {"forca": 2.9, "zona": 0.32, "tempo": 10.0, "empina": Vector2(1.9, 3.0), "vel": 4.8},
}
## Quanto o jogador segura, quanto a ponta puxa e quanto o balanço perde força sozinho.
const SEGURA := 4.4
const PUXA_PONTA := 0.5
const ATRITO := 2.4
## Segundos sem puxão no começo (dá tempo de ler a barra) e janela para apertar quando ele empina.
const CALMA := 1.3
const JANELA := 0.95
const GANHO_EMPINADA := 0.1
const TRANCO := 1.3
## Perder mais vida que isto de uma vez é golpe.
const GOLPE := 3.0
## Fora da faixa a confiança cai devagar.
const PERDE := 0.05
const CANSA := 0.1
const CANSA_MAX := 0.4
## Depois do fim, o jogador ainda fica um instante sem controle, para o último aperto não virar golpe.
const FOLGA := 0.3
## O bicho não se afasta mais que isto (m) de onde começou.
const CURRAL := 4.5

var main
var bicho
var genio := {}
## -1 (cai para a esquerda) a 1 (cai para a direita).
var equilibrio := 0.0
var confianca := 0.0
## Lado para onde o bicho puxa agora (-1 ou 1); 0 na calma do começo.
var lado := 0.0
## Segundos que faltam para apertar (0 = não está empinando).
var empinando := 0.0
var _vel := 0.0
var _forca := 0.0
var _troca := 0.0
var _prox_empina := 0.0
var _folga := 0.0
var _centro := Vector3.ZERO
var _rumo := 0.0
var _curva := 1.0
var _vida := 0.0
var _painel: Painel


func _ready() -> void:
	_painel = Painel.new()
	_painel.doma = self
	main.hud.baixo.add_child(_painel)
	main.hud.doma_box = _painel
	_painel.montar()


## O jogador deste computador está domando (ou acabou agora mesmo)?
func ativa() -> bool:
	return bicho != null or _folga > 0.0


func comecar(b) -> void:
	bicho = b
	preparar(b.especie)
	# cada tentativa cansa o bicho: a próxima já começa com um pouco de confiança
	confianca = minf(CANSA * (b.domando_n - 1), CANSA_MAX)
	_folga = 0.0
	var p = main.player
	_centro = b.global_position
	_rumo = b.visual.rotation.y
	_vida = p.health
	p.velocity = Vector3.ZERO
	p.global_position = b.global_position + Vector3(0, 0.1, 0)
	_painel.abrir(b.nome())
	Fx.play("bruto", -4.0)


## Zera o estado para uma espécie (separado de comecar para o teste simular sem o jogo).
func preparar(especie: String) -> void:
	genio = GENIO[especie]
	equilibrio = 0.0
	confianca = 0.0
	lado = 0.0
	empinando = 0.0
	_vel = 0.0
	_forca = 0.0
	_troca = CALMA
	_prox_empina = CALMA + randf_range(genio["empina"].x, genio["empina"].y)


## Um passo do minigame. `eixo`: -1 a 1, para onde o jogador segura; `apertou`: Interagir ou Atacar agora.
## Devolve "" (continua), "domou" ou "caiu".
func passo(delta: float, eixo: float, apertou: bool) -> String:
	_troca -= delta
	if _troca <= 0.0:
		lado = -lado if lado != 0.0 and randf() < 0.75 else (1.0 if randf() < 0.5 else -1.0)
		_troca = randf_range(0.9, 1.7)
		_curva = -_curva if randf() < 0.4 else _curva
	# o puxão cresce aos poucos: a seta aparece antes da força toda
	_forca = move_toward(_forca, lado * float(genio["forca"]), 6.0 * delta)
	if empinando > 0.0:
		empinando -= delta
		if apertou:
			empinando = 0.0
			confianca += GANHO_EMPINADA
			_vel *= 0.3
			_sinal("acalmou")
		elif empinando <= 0.0:
			empinando = 0.0
			_tranco()
	elif apertou:
		# apertar à toa assusta o bicho
		confianca = maxf(0.0, confianca - 0.05)
		_tranco(0.5)
	else:
		_prox_empina -= delta
		if _prox_empina <= 0.0:
			_prox_empina = randf_range(genio["empina"].x, genio["empina"].y)
			empinando = JANELA
			_sinal("empinou")
	_vel += (_forca + equilibrio * PUXA_PONTA + clampf(eixo, -1.0, 1.0) * SEGURA - _vel * ATRITO) * delta
	equilibrio += _vel * delta
	if absf(equilibrio) >= 1.0:
		return "caiu"
	if absf(equilibrio) <= float(genio["zona"]):
		confianca += delta / float(genio["tempo"])
	else:
		confianca = maxf(0.0, confianca - PERDE * delta)
	return "domou" if confianca >= 1.0 else ""


func _tranco(quanto: float = 1.0) -> void:
	var para := signf(equilibrio) if absf(equilibrio) > 0.05 else (1.0 if randf() < 0.5 else -1.0)
	_vel += para * TRANCO * quanto
	_sinal("tranco")


## Som, vibração e poeira (nada disso na simulação do teste).
func _sinal(qual: String) -> void:
	if bicho == null:
		return
	match qual:
		"empinou":
			Fx.play("bruto", -5.0)
			Fx.entrada.vibrar(0.3)
		"acalmou":
			Fx.play("sal", -4.0)
			Bichos.acalma(bicho, bicho.global_position + Vector3(0, 1.35, 0), 1.0)
		"tranco":
			Fx.play("golpe", -4.0)
			Fx.shake(0.2)
			Bichos.tranco(main, bicho.global_position)
	_painel.sinal(qual)


## Para onde o bicho corre agora (direção no chão), andando em curvas sem sair do lugar dele.
func rumo() -> Vector3:
	return Vector3(-sin(_rumo), 0, -cos(_rumo)) if bicho != null else Vector3.ZERO


func velocidade() -> float:
	return float(genio["vel"]) * (0.15 if empinando > 0.0 else 1.0) if bicho != null else 0.0


## 0 a 1: quanto o bicho está de pé nas patas de trás (o visual em bicho.gd).
func altura_empinada() -> float:
	return sin(clampf(empinando / JANELA, 0.0, 1.0) * PI) if empinando > 0.0 else 0.0


func _process(delta: float) -> void:
	_folga = maxf(0.0, _folga - delta)
	if bicho == null:
		return
	var p = main.player
	if not is_instance_valid(bicho) or bicho.domando != p.peer_id or p.dead or main.state != "playing":
		_acabar(false, "")
		return
	if main.menu.is_open or main.inventario.aberto or main.camera_foto or main.camera_cena:
		return  # no coop o jogo não para com um menu aberto: a doma espera
	if Input.is_action_just_pressed("montar") or Input.is_action_just_pressed("dash"):
		_acabar(false, "Você desceu. O %s ainda se lembra do petisco." % bicho.nome())
		return
	# levou um golpe: desequilibra. O frio e o calor não contam (no convidado a vida chega aos pulos, pela rede).
	if p.health < _vida - GOLPE - main.dano_clima(p.global_position) * 0.5:
		_tranco()
	_vida = p.health
	delta = minf(delta, 0.1)  # um engasgo do jogo não derruba ninguém
	_virar(delta, p)
	var apertou := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack")
	# com poucos quadros por segundo, em pedaços: a conta não fica mais dura por isso
	var pedacos := maxi(1, ceili(delta / 0.025))
	var fim := ""
	for i in pedacos:
		fim = passo(delta / pedacos, Input.get_axis("move_left", "move_right"), apertou and i == 0)
		if fim != "":
			break
	if fim == "domou":
		_acabar(true, "")
	elif fim == "caiu":
		_acabar(false, "O %s derrubou você! Tente de novo: ele já comeu o petisco." % bicho.nome())


func _virar(delta: float, p) -> void:
	_rumo += _curva * delta * 1.6
	var volta: Vector3 = _centro - p.global_position
	volta.y = 0.0
	var a_frente: Vector3 = p.global_position + rumo() * 2.5
	if volta.length() > CURRAL or main.em_lago(a_frente, 1.0):
		_rumo = rotate_toward(_rumo, Util.yaw_for(volta.normalized()), delta * 6.0)


func _acabar(conseguiu: bool, aviso: String) -> void:
	var b = bicho
	bicho = null
	empinando = 0.0
	_folga = FOLGA
	_painel.fechar()
	if aviso != "":
		main.hud.toast(aviso)
	if not is_instance_valid(b):
		main.player.set_montado(false)
		return
	if Rede.cliente():
		Rede.acao.rpc_id(1, "domou", [b.domando_n, conseguiu])
		if not conseguiu:
			main.player.set_montado(false)
	else:
		main.montarias.fim_da_doma(main.player, b.domando_n, conseguiu)
	if not conseguiu and not main.player.dead:
		main.player.cair_da_sela()


## Barra de equilíbrio e de confiança, em cima do cartão do jogador.
class Painel extends PanelContainer:
	const LARGURA := 440.0
	var doma
	var _titulo: Label
	var _barra: Control
	var _confianca: ProgressBar
	var _dica: Label
	var _aviso: Label
	var _brilho := 0.0
	var _cor := Color.WHITE

	func montar() -> void:
		add_theme_stylebox_override("panel", Tema.caixa(Color(0.05, 0.04, 0.06, 0.8), Color(Tema.BORDA, 0.7), 1, 12, Vector2(18, 8)))
		set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
		grow_horizontal = Control.GROW_DIRECTION_BOTH
		grow_vertical = Control.GROW_DIRECTION_BEGIN  # a altura na tela quem dá é a HUD (_empilhar_avisos)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(vb)
		_titulo = _rotulo(vb, 20, Tema.BRASA_CLARA)
		_barra = Control.new()
		_barra.custom_minimum_size = Vector2(LARGURA, 40)
		_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_barra.draw.connect(_desenhar)
		vb.add_child(_barra)
		_confianca = Tema.barra(Tema.BRASA, 18.0)
		_confianca.max_value = 1.0
		_confianca.step = 0.0
		(_confianca.get_node("Texto") as Label).text = "Confiança"
		vb.add_child(_confianca)
		_aviso = _rotulo(vb, 24, Color(1.0, 0.95, 0.6))
		_dica = _rotulo(vb, 14, Tema.TEXTO_SUAVE)
		visible = false

	func _rotulo(pai: Node, tam: int, cor: Color) -> Label:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", tam)
		l.add_theme_color_override("font_color", cor)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.add_theme_constant_override("outline_size", 5)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pai.add_child(l)
		return l

	func abrir(nome: String) -> void:
		_titulo.text = "Domando o %s" % nome
		_brilho = 0.0
		visible = true

	func fechar() -> void:
		visible = false

	func sinal(qual: String) -> void:
		_brilho = 1.0
		_cor = {"acalmou": Color(0.6, 1.0, 0.6), "tranco": Color(1.0, 0.35, 0.25)}.get(qual, Color(1.0, 0.9, 0.4))

	func _process(delta: float) -> void:
		if not visible or doma.bicho == null:
			return
		_brilho = maxf(0.0, _brilho - delta * 2.5)
		_confianca.value = doma.confianca
		if doma.empinando > 0.0:
			_aviso.text = "Empinou! Aperte %s!" % Game.tecla("interact")
		else:
			_aviso.text = "Segure firme!"
		_aviso.modulate.a = 1.0 if doma.empinando > 0.0 else 0.45
		var lados := "Analógico" if Game.usando_controle else "%s e %s" % [Game.tecla("move_left"), Game.tecla("move_right")]
		_dica.text = "%s: equilibrar contra a seta  ·  %s: acalmar quando empinar  ·  %s: desistir" % [lados, Game.tecla("interact"), Game.tecla("montar")]
		_barra.queue_redraw()

	func _desenhar() -> void:
		if doma.bicho == null:
			return
		var t := _barra.size
		var meio := Vector2(t.x / 2.0, t.y / 2.0)
		var meia := t.x / 2.0 - 12.0
		var trilho := Rect2(meio - Vector2(meia, 9), Vector2(meia * 2.0, 18))
		_barra.draw_style_box(Tema.caixa(Color(0.42, 0.12, 0.1, 0.95), Color(0, 0, 0, 0.6), 2, 9, Vector2.ZERO), trilho)
		var z: float = float(doma.genio["zona"]) * meia
		var dentro: bool = absf(doma.equilibrio) <= float(doma.genio["zona"])
		_barra.draw_style_box(Tema.caixa(Color(0.35, 0.68, 0.34) if dentro else Color(0.26, 0.42, 0.26), Color(0.8, 1.0, 0.75, 0.6), 1, 4, Vector2.ZERO),
			Rect2(meio - Vector2(z, 9), Vector2(z * 2.0, 18)))
		# setas do lado para onde o bicho puxa
		if doma.lado != 0.0:
			for i in 3:
				var x: float = meio.x + doma.lado * (meia * 0.55 + i * 16.0)
				var a := 0.35 + 0.65 * absf(sin(Time.get_ticks_msec() / 180.0 - i * 0.7))
				_barra.draw_colored_polygon(PackedVector2Array([Vector2(x, meio.y - 7), Vector2(x + doma.lado * 10.0, meio.y), Vector2(x, meio.y + 7)]), Color(1.0, 0.8, 0.45, a))
		# marcador
		var m := Vector2(meio.x + clampf(doma.equilibrio, -1.0, 1.0) * meia, meio.y)
		if _brilho > 0.0:
			_barra.draw_circle(m, 17.0 + 5.0 * _brilho, Color(_cor, 0.5 * _brilho))
		_barra.draw_circle(m, 14.0, Color(0.1, 0.07, 0.06))
		_barra.draw_circle(m, 11.0, Tema.BRASA_CLARA if dentro else Color(1.0, 0.45, 0.3))
		# empinou: o anel fecha até o tempo acabar
		if doma.empinando > 0.0:
			_barra.draw_arc(m, 15.0 + 14.0 * doma.empinando / doma.JANELA, 0.0, TAU, 32, Color(1.0, 0.95, 0.5), 3.0, true)
