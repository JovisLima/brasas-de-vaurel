extends RefCounted
## Impacto do golpe do jogador em quem é acertado, na cor da arma (VfxGolpes.paleta) e na forma do golpe:
##   corte (machado, lâmina, montante, foice, lâminas gêmeas)   risco de luz atravessado no corpo
##   ponta (lança, flecha)     anel no caminho e a agulha saindo do outro lado
##   pancada (maça, martelo, âncora, soco)  anel de frente e poeira no pé; a forte de arma pesada racha o chão
## Todos: estrela de quatro pontas e faíscas para onde a arma foi; couraça solta lascas de pedra. O contorno de luz no
## corpo é do enemy.gd (_clarao). Roda em toda máquina que desenha a reação (enemy.reagir), então é só visual.
## Numa multidão, só os primeiros LOTE de cada JANELA ganham tudo; os outros ficam com as faíscas.

const Corpo = preload("res://scripts/corpo.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const VfxGolpes = preload("res://scripts/vfx_golpes.gd")

const LOTE := 4
const JANELA := 120  # ms
const MARCA_MS := 180
const CASCO := {"materia": "pedra", "cor_a": Color(0.09, 0.075, 0.07), "cor_b": Color(0.34, 0.3, 0.27)}

static var _ultima_marca := 0
static var _lote_em := 0
static var _lote := 0


## Tipo da arma (Corpo.TIPO_ARMA).
static func tipo(arma: String) -> String:
	return String(Corpo.TIPO_ARMA.get(arma, "machado"))


## Impacto completo. alvo_pos = centro do golpe (altura do peito), de = posição de quem bateu,
## chao_pos = pé do alvo, duro = alvo couraçado (mais faísca e lascas).
static func golpe(raiz: Node, alvo_pos: Vector3, de: Vector3, chao_pos: Vector3, arma: String, forte: bool, duro: bool, escala: float = 1.0, el: String = "") -> void:
	if not C.ok(raiz) or not VfxGolpes.visivel():
		return
	var pal := VfxGolpes.paleta(arma, el)
	var dir := (alvo_pos - de) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	var perto := alvo_pos - dir * 0.35 * escala
	M.faiscas(raiz, perto, 0.45 * escala, pal, {"qtd": (13 if forte else 7) + (5 if duro else 0), "dir": dir * 1.3, "alto": 0.6, "vida": 0.4})
	if tipo(arma) in ["cajado", "harpa"] or not _cabe():
		return  # o projétil já desenha onde bateu (vfx_tiro.toque)
	var tam := (1.3 if forte else 0.85) * escala
	K.estrela(raiz, Vector3.ZERO, tam, pal, {"dura": 0.17 if forte else 0.12, "giro": randf() * PI}).global_position = perto
	var t := tipo(arma)
	match t:
		"machado", "lamina", "montante", "foice", "gemeas":
			var a := randf_range(-0.8, 0.8)
			var eixo := (Vector3.UP.cross(dir) * cos(a) + Vector3.UP * sin(a)) * tam * (1.0 if randf() < 0.5 else -1.0)
			K.estocada(raiz, perto - eixo, perto + eixo, 0.09 * tam, pal, {"folhas": 2, "tempo": 0.02, "segura": 0.03, "some": 0.17})
		"lanca", "arco":
			K.aro(raiz, K.de_frente(perto, dir), 0.1, 0.6 * tam, pal, {"pontas": "agulha", "largura": 0.26 * tam, "some": 0.18})
			K.estocada(raiz, perto, perto + dir * 1.4 * tam, 0.1 * tam, pal, {"folhas": 2, "tempo": 0.02, "segura": 0.03, "some": 0.18})
		_:
			K.aro(raiz, K.de_frente(perto, dir), 0.15, 0.85 * tam, pal, {"pontas": "lasca", "largura": 0.36 * tam, "some": 0.2, "abaula": 0.15})
			M.poeira(raiz, chao_pos, 0.7 * escala, pal, {"qtd": 7 if forte else 4, "alfa": 0.45, "sobe": 0.4})
	if duro:
		M.estilhacos(raiz, perto, 0.3 * escala, pal, M._com(CASCO, {"qtd": 7 if forte else 4, "tam": 0.09 * escala, "vel": 3.4, "dir": dir * -0.5, "vida": 0.9}))
	# o montante e a âncora não: o golpe forte deles já marca o chão do seu jeito (scripts/armas/), e a rachadura solta sobrava ao lado
	if forte and t in ["maca", "martelo"]:
		var agora := Time.get_ticks_msec()
		if agora - _ultima_marca >= MARCA_MS:
			_ultima_marca = agora
			M.cratera(raiz, chao_pos, 1.0 * escala, pal, {"vida": 1.7, "brilho": 0.6})


## Ainda cabe um impacto inteiro nesta janela?
static func _cabe() -> bool:
	var agora := Time.get_ticks_msec()
	if agora - _lote_em > JANELA:
		_lote_em = agora
		_lote = 0
	_lote += 1
	return _lote <= LOTE
