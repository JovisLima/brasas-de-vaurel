## O botão grande do lobby (JOGAR, PRONTO): uma chapa de bronze em brasa desenhada em código, que respira, acende ao
## passar do mouse e afunda no clique. `verde` é o convidado que já avisou que está pronto.
extends Button

const Tema = preload("res://scripts/tema.gd")
const CANTO := 16.0
const FERRO := Color(0.13, 0.08, 0.06)

var rotulo := "JOGAR"
## Linha pequena embaixo do rótulo ("Dia 7", "Esperando 2 de 3"...).
var sub := ""
var verde := false
var _calor := 0.0
var _t := 0.0


func _init() -> void:
	flat = true
	custom_minimum_size = Vector2(330, 104)
	for estado in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	mouse_entered.connect(func(): if not disabled and is_visible_in_tree(): Fx.play("clique", -20.0, 0.1))


func definir(novo_rotulo: String, nova_linha: String, pronto := false, travado := false) -> void:
	if rotulo == novo_rotulo and sub == nova_linha and verde == pronto and disabled == travado:
		return
	rotulo = novo_rotulo
	sub = nova_linha
	verde = pronto
	disabled = travado
	tooltip_text = ""
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	var alvo := 0.0 if disabled else (1.0 if is_hovered() or has_focus() else 0.0)
	_calor = lerpf(_calor, alvo, 1.0 - exp(-delta * 12.0))
	queue_redraw()


func _placa(r: Rect2, c: float) -> PackedVector2Array:
	var a := r.position
	var b := r.end
	return PackedVector2Array([Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c),
		Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c)])


func _contorno(p: PackedVector2Array, cor: Color, larg: float) -> void:
	var f := p.duplicate()
	f.append(p[0])
	draw_polyline(f, cor, larg, true)


## Degradê de cima para baixo dentro da placa.
func _pintar(p: PackedVector2Array, r: Rect2, cima: Color, baixo: Color) -> void:
	var cores := PackedColorArray()
	for v in p:
		cores.append(cima.lerp(baixo, clampf((v.y - r.position.y) / r.size.y, 0.0, 1.0)))
	draw_polygon(p, cores)


func _draw() -> void:
	var afunda := 3.0 if button_pressed or (is_pressed() and not disabled) else 0.0
	var r := Rect2(Vector2(5, 5 + afunda), size - Vector2(10, 12))
	var pulso := 0.5 + 0.5 * sin(_t * 2.1)
	var brasa: Color = Color(0.36, 0.86, 0.42) if verde else Tema.BRASA
	# brilho em volta: contornos cada vez mais largos e fracos
	if not disabled:
		for i in 6:
			var folga := 2.0 + i * 2.6
			_contorno(_placa(r.grow(folga), CANTO + folga * 0.5), Color(brasa, (0.17 + 0.1 * _calor) * (1.0 - i / 6.0) * lerpf(0.75, 1.0, pulso)), 3.2)
	# sombra, moldura de ferro e a chapa
	draw_colored_polygon(_placa(Rect2(r.position + Vector2(0, 6 - afunda), r.size), CANTO), Color(0, 0, 0, 0.55))
	draw_colored_polygon(_placa(r, CANTO), FERRO)
	_contorno(_placa(r.grow(-1.0), CANTO), Color(0.72, 0.42, 0.2) if not disabled else Color(0.32, 0.27, 0.24), 2.0)
	var chapa := r.grow(-6.0)
	var p := _placa(chapa, CANTO - 3.0)
	var cima: Color
	var baixo: Color
	if disabled:
		cima = Color(0.29, 0.25, 0.23)
		baixo = Color(0.18, 0.155, 0.15)
	elif verde:
		cima = Color(0.62, 0.93, 0.52).lightened(0.12 * _calor)
		baixo = Color(0.16, 0.5, 0.24).lightened(0.1 * _calor)
	else:
		cima = Color(1.0, 0.83, 0.42).lightened(0.18 * _calor)
		baixo = Color(0.88, 0.36, 0.1).lightened(0.12 * _calor)
	_pintar(p, chapa, cima, baixo)
	if not disabled:
		# luz no alto da chapa e um reflexo que passa de vez em quando
		var alto := Rect2(chapa.position + Vector2(4, 3), Vector2(chapa.size.x - 8, chapa.size.y * 0.4))
		_pintar(_placa(alto, CANTO - 6.0), alto, Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.02))
		var passo := fposmod(_t, 4.6) / 1.1
		if passo < 1.0:
			var x := lerpf(chapa.position.x - 90.0, chapa.end.x + 40.0, passo)
			var faixa := PackedVector2Array([Vector2(x + 30, chapa.position.y), Vector2(x + 72, chapa.position.y), Vector2(x + 42, chapa.end.y), Vector2(x, chapa.end.y)])
			for q in Geometry2D.intersect_polygons(faixa, p):
				draw_colored_polygon(q, Color(1, 1, 0.9, 0.3))
	_contorno(p, Color(1.0, 0.93, 0.72, 0.65) if not disabled else Color(1, 1, 1, 0.08), 1.5)
	_escrever(chapa)


func _escrever(chapa: Rect2) -> void:
	var f := Tema.fonte(true, 800)
	var tinta := Color(0.2, 0.075, 0.02) if not verde else Color(0.03, 0.16, 0.05)
	var luz := Color(1.0, 0.94, 0.72, 0.5)
	if disabled:
		tinta = Tema.TEXTO_APAGADO
		luz = Color(0, 0, 0, 0.4)
	var t := tr(rotulo)
	var tam := 46
	while tam > 22 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > chapa.size.x - 36.0:
		tam -= 2
	var meio := chapa.get_center().y - (10.0 if sub != "" else 0.0)
	var base := meio + (f.get_ascent(tam) - f.get_descent(tam)) * 0.5
	draw_string(f, Vector2(chapa.position.x, base + 1.5), t, HORIZONTAL_ALIGNMENT_CENTER, chapa.size.x, tam, luz)
	draw_string(f, Vector2(chapa.position.x, base), t, HORIZONTAL_ALIGNMENT_CENTER, chapa.size.x, tam, tinta)
	if sub != "":
		draw_string(Tema.fonte(false, 700), Vector2(chapa.position.x, chapa.end.y - 12.0), tr(sub), HORIZONTAL_ALIGNMENT_CENTER, chapa.size.x, 17, Color(tinta, 0.92))
