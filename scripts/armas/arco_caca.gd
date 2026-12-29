## Arco de Caça (terra), a arma do Caçador. O que é só dele é a FLECHA DE MADEIRA: sem magia, sem luz; quem se vê é o
## vento que ela corta, as penas que se soltam e ela fincada, tremendo, em quem levou. A certeira atravessa a fila toda.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Util = preload("res://scripts/util.gd")
const VfxTiro = preload("res://scripts/vfx_tiro.gd")

const CIMA := Vector3.UP
const PAL := {"nucleo": Color(1.0, 1.0, 0.94), "energia": Color(0.78, 0.86, 0.52), "borda": Color(0.18, 0.24, 0.1), "fumaca": Color(0.66, 0.66, 0.54),
	"acento": Color(0.95, 0.8, 0.45), "queimado": Color(0.08, 0.09, 0.05), "materia": "pedra"}
const VISUAL := {"pal": PAL, "corte": {"pontas": "agulha", "grosso": 0.55, "some": 0.22}}
const ATIRA := true
const MADEIRA := Color(0.5, 0.34, 0.19)
const FERRO := Color(0.6, 0.62, 0.66)
const PENA := Color(0.4, 0.56, 0.28)
const LENHA := {"materia_a": Color(0.2, 0.12, 0.06), "materia_b": Color(0.72, 0.5, 0.28)}

## Onde os pés ficam na guarda deste arco: o golpe sai daí e volta para aí.
const GUARDA_E := [0.05, 0.2, 0.0, -10.0]
const GUARDA_D := [-0.02, -0.15, 0.0, -34.0]


# ---------------------------------------------------------------- movimentos

## Arco de caçador: em pé, sem pose de estátua. Os quatro tiros mudam de altura, de lado e de ritmo.
static func movimentos(mov: Callable, g: Dictionary) -> void:
	var ga := _com(g["g1"], {"qg": -18.0, "tg": -28.0, "cg": 4.0, "m": [-52.0, -44.0, 0.42], "e": [0.28, -0.24, 0.34], "b": [-66.0, 52.0], "br": 0.0, "corda": 0.0, "pe": GUARDA_E, "pd": GUARDA_D})
	var t := {"eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}
	# mirado: o arco sobe pela frente já com a flecha, desce até a linha do olho e solta
	mov.call("caca_tiro", _com(t, {"acerto": 0.26, "prox": 0.48, "volta": 0.47, "dur": 0.92}), [
		[0.0, ga],
		[0.07, {"tg": -36.0, "ti": 0.0, "e": [0.24, 0.12, 0.38], "m": [16.0, 8.0, 0.44], "corda": 0.0, "b": [-92.0, 78.0], "pe": [0.05, 0.22, 0.05, -10.0]}],
		[0.1, {"corda": 1.0, "e": [0.3, 0.2, 0.36], "m": [10.0, 22.0, 0.42]}],
		[0.2, {"q": [-0.02, -0.05, -0.05], "qg": -46.0, "tg": -74.0, "ti": -5.0, "tl": -4.0, "cg": -2.0, "ci": 3.0, "e": [0.52, 0.07, 0.22], "m": [-40.0, 45.0, 0.2], "corda": 1.0, "b": [-90.0, 80.0],
			"pe": [0.06, 0.24, 0.0, -6.0], "pd": [-0.04, -0.2, 0.0, -58.0]}],
		[0.255, {"m": [-50.0, 43.0, 0.22], "corda": 1.0}],
		[0.265, {"corda": 0.0}],
		[0.32, {"q": [0.0, -0.05, 0.0], "tg": -78.0, "ti": 0.0, "m": [-112.0, 34.0, 0.4], "e": [0.54, 0.05, 0.2], "b": [-90.0, 62.0]}],
		[0.47, {"tg": -66.0, "m": [-106.0, 6.0, 0.42], "e": [0.5, -0.05, 0.25], "b": [-86.0, 48.0]}],
		[0.92, ga]])
	# de quadril: sem erguer o arco, corpo de frente e inclinado, a corda só até a costela
	mov.call("caca_rapido", _com(t, {"acerto": 0.18, "prox": 0.38, "volta": 0.36, "dur": 0.78}), [
		[0.0, _com(ga, {"tg": -60.0, "qg": -36.0, "m": [-104.0, -4.0, 0.42], "e": [0.48, -0.08, 0.26], "b": [-84.0, 46.0]})],
		[0.05, {"q": [0.02, -0.12, 0.03], "tg": -30.0, "ti": 14.0, "e": [0.22, -0.3, 0.38], "m": [8.0, -36.0, 0.42], "corda": 0.0, "b": [-34.0, 34.0]}],
		[0.075, {"corda": 1.0}],
		[0.145, {"q": [0.0, -0.17, 0.04], "qg": -26.0, "tg": -50.0, "ti": 16.0, "tl": 8.0, "ci": 4.0, "e": [0.42, -0.24, 0.34], "m": [-48.0, -18.0, 0.27], "corda": 1.0, "b": [-22.0, 26.0],
			"pe": [0.05, 0.3, 0.0, 2.0], "pd": [-0.05, -0.2, 0.05, -40.0]}],
		[0.175, {"m": [-54.0, -20.0, 0.29], "corda": 1.0}],
		[0.185, {"corda": 0.0}],
		[0.235, {"tg": -56.0, "ti": 18.0, "m": [-98.0, -30.0, 0.44], "e": [0.46, -0.24, 0.32], "b": [-20.0, 16.0]}],
		[0.36, {"q": [0.0, -0.12, 0.02], "tg": -46.0, "ti": 12.0, "m": [-86.0, -34.0, 0.44], "e": [0.42, -0.26, 0.32], "b": [-30.0, 26.0]}],
		[0.78, ga]])
	# duas de uma vez: um passo atrás no ar, o arco deitado na altura do peito
	mov.call("caca_dupla", _com(t, {"acerto": 0.35, "prox": 0.64, "volta": 0.62, "dur": 1.12}), [
		[0.0, _com(ga, {"tg": -44.0, "ti": 12.0, "m": [-84.0, -34.0, 0.44], "e": [0.42, -0.26, 0.32], "b": [-30.0, 26.0]})],
		[0.11, {"q": [0.0, -0.2, 0.03], "qg": -14.0, "tg": -26.0, "ti": 18.0, "ci": 6.0, "e": [0.2, -0.26, 0.34], "m": [14.0, -34.0, 0.42], "corda": 0.0, "b": [70.0, 20.0], "salto": 0.0,
			"pe": [0.05, 0.26, 0.0, 0.0], "pd": [-0.04, -0.16, 0.0, -36.0]}],
		[0.14, {"corda": 1.0}],
		[0.27, {"q": [0.0, 0.02, -0.1], "qg": -30.0, "tg": -58.0, "ti": -6.0, "tl": 4.0, "cg": -2.0, "ci": 6.0, "e": [0.5, -0.02, 0.26], "m": [-42.0, 16.0, 0.22], "corda": 1.0, "b": [82.0, 14.0],
			"salto": 0.17, "pe": [0.05, 0.22, 0.12, 6.0], "pd": [-0.06, -0.3, 0.18, -44.0]}],
		[0.345, {"m": [-50.0, 14.0, 0.24], "corda": 1.0, "salto": 0.13}],
		[0.355, {"corda": 0.0}],
		[0.41, {"tg": -72.0, "ti": 2.0, "m": [-116.0, 8.0, 0.46], "e": [0.53, -0.03, 0.22], "b": [86.0, 8.0], "salto": 0.04}],
		[0.49, {"q": [0.0, -0.2, 0.0], "ti": 12.0, "salto": 0.0, "pe": [0.06, 0.24, 0.0, -4.0], "pd": [-0.05, -0.24, 0.0, -48.0]}],
		[0.62, {"q": [0.0, -0.14, 0.0], "tg": -60.0, "m": [-104.0, -12.0, 0.44], "e": [0.48, -0.1, 0.26], "b": [82.0, 22.0]}],
		[0.72, {"b": [10.0, 74.0]}],
		[0.84, {"b": [-78.0, 52.0], "tg": -48.0, "m": [-94.0, -22.0, 0.44], "e": [0.42, -0.16, 0.28], "q": [0.0, -0.1, 0.0]}],
		[1.12, ga]])
	for forte in [false, true]:
		# certeira: pernas abertas, o arco nasce apontado para o chão, sobe devagar até o alvo e a corda passa da orelha
		mov.call("caca_certeira" + ("_forte" if forte else ""), _com(t, {"acerto": 0.54, "segura": 0.38, "prox": 1.0, "volta": 0.92, "dur": 1.48, "anda": 0.0}), [
			[0.0, ga],
			[0.1, {"q": [0.0, -0.13, 0.0], "tg": -32.0, "ti": 16.0, "ci": 12.0, "e": [0.22, -0.4, 0.3], "m": [6.0, -52.0, 0.44], "corda": 0.0, "b": [-72.0, 40.0], "pe": [0.12, 0.24, 0.06, -10.0], "pd": [-0.04, -0.16, 0.0, -36.0]}],
			[0.14, {"corda": 1.0}],
			[0.2, {"pe": [0.16, 0.3, 0.0, -4.0], "pd": [-0.08, -0.2, 0.07, -48.0], "m": [-14.0, -24.0, 0.36], "e": [0.4, -0.24, 0.3]}],
			[0.38, {"q": [-0.03, -0.25, -0.1], "qg": -52.0, "qi": -2.0, "tg": -84.0, "ti": -8.0, "tl": -6.0, "cg": -4.0, "ci": 4.0, "e": [0.55, 0.07, 0.15], "m": [-58.0, 40.0, 0.28], "corda": 1.0,
				"b": [-90.0, 84.0], "pe": [0.16, 0.32, 0.0, -2.0], "pd": [-0.14, -0.32, 0.0, -62.0], "salto": 0.0}],
			[0.53, {"q": [-0.03, -0.29, -0.14], "tg": -87.0, "ti": -11.0, "m": [-66.0, 38.0, 0.31], "corda": 1.0}],
			[0.545, {"corda": 0.0}],
			[0.6, {"q": [0.0, -0.2, 0.05], "tg": -90.0, "ti": 4.0, "m": [-124.0, 26.0, 0.54], "e": [0.57, 0.04, 0.12], "b": [-90.0, 58.0]}],
			[0.74, {"q": [0.0, -0.21, 0.02], "tg": -84.0, "m": [-122.0, 12.0, 0.5], "b": [-88.0, 46.0]}],
			[0.92, {"q": [0.0, -0.18, 0.0], "tg": -72.0, "ti": 3.0, "m": [-112.0, -8.0, 0.46], "e": [0.5, -0.07, 0.22], "b": [-84.0, 46.0]}],
			[1.02, {"pe": [0.1, 0.25, 0.1, -6.0], "pd": [-0.14, -0.32, 0.0, -62.0]}],
			[1.12, {"pe": GUARDA_E, "tg": -58.0, "m": [-96.0, -20.0, 0.44], "e": [0.42, -0.14, 0.27], "q": [0.0, -0.13, 0.0]}],
			[1.24, {"pd": [-0.06, -0.22, 0.2, -44.0]}],
			[1.48, ga]])


# ---------------------------------------------------------------- a flecha

## Flecha de madeira pendurada em `pai`, com a ponta para o -Z dele e o meio na origem. `tam` em metros.
static func _nova(pai: Node, tam: float, grossa: float = 1.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Flecha"
	pai.add_child(n)
	Util.mesh(n, Util.cyl(0.013 * grossa, 0.013 * grossa, 0.86 * tam, 6), MADEIRA, Vector3(0, 0, 0.04 * tam)).rotation.x = -PI * 0.5
	Util.mesh(n, Util.cyl(0.0, 0.042 * grossa, 0.17 * tam, 4), FERRO, Vector3(0, 0, -0.46 * tam)).rotation.x = -PI * 0.5
	for k in 3:
		var pena := Util.mesh(n, Util.box(Vector3(0.006, 0.075 * grossa, 0.2 * tam)), PENA, Basis(Vector3.BACK, TAU * k / 3.0) * Vector3(0, 0.04 * grossa, 0) + Vector3(0, 0, 0.36 * tam))
		pena.rotation.z = TAU * k / 3.0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Meio do arco, na mão esquerda.
static func saida(p) -> Vector3:
	var e: Node3D = p.corpo.punho_esq
	var frente: Vector3 = p.facing
	return (e.global_position if e != null and e.is_inside_tree() else p.global_position + Vector3(0, 1.4, 0) + frente * 0.5) + frente * 0.35


static func voo(t, pal: Dictionary) -> void:
	var tempo := float(t.alcance) / float(t.g["vel"])
	var certeira: bool = String(t.nome).begins_with("caca_certeira")
	var forte: bool = String(t.nome).ends_with("_forte")
	var f := _nova(t, 1.5 if forte else (1.3 if certeira else 1.1), 1.9 if forte else (1.6 if certeira else 1.25))
	# gira no próprio eixo, como toda flecha com pena
	f.create_tween().set_loops().tween_property(f, "rotation:z", TAU, 0.22).from(0.0)
	_fita(t, 0.13 if certeira else 0.055, pal, 0.17 if certeira else 0.1)
	var o: Vector3 = t.global_position
	_vento(t.main, o, t.dir, 7 if certeira else 4, 1.15 if certeira else 0.6, pal)
	_penas(t.main, o, t.dir, 4 if certeira else 2)
	if not certeira:
		_cai_no_fim(f, tempo)
		return
	# a certeira abre o ar: argolas de vento ao longo do caminho e o pó do chão que se levanta quando ela passa
	var vel := float(t.g["vel"])
	var d := 1.4
	var i := 0
	while d < float(t.alcance) - 0.5:
		K.aro(t.main, K.de_frente(o + t.dir * d, t.dir), 0.1, (0.95 if forte else 0.68) * (1.0 + 0.04 * i), pal, {"pontas": "agulha", "largura": 0.24, "some": 0.24, "atraso": d / vel, "corpo": 0.75})
		M.poeira(t.main, M._no_chao(load("res://scripts/efeitos.gd")._terreno(t.main), t._de + t.dir * d), 0.5, pal, {"qtd": 3, "alfa": 0.38, "tam": 0.5, "sobe": 0.35, "atraso": d / vel})
		d += 1.9 if forte else 2.5
		i += 1
	if forte:
		var lado := CIMA.cross(t.dir).normalized()
		var fios: Array = []
		for j in 3:
			var fio: Array = []
			var x := 0.0
			while x <= float(t.alcance):
				var a := TAU * (j / 3.0 + x / 3.4)
				fio.append(t.dir * x + (lado * cos(a) + CIMA * sin(a)) * 0.3 * smoothstep(0.0, 1.6, x))
				x += 0.16
			fios.append(fio)
		K.linhas(t.main, o, fios, pal, {"largo": 0.03, "risca": tempo * 1.3, "rabo": 0.4, "segura": 0.0, "some": 0.12, "afina": 0.12, "atraso": 0.03})


static func chegou(t, alvo, pal: Dictionary) -> void:
	var o: Vector3 = t.global_position
	var dir: Vector3 = t.dir
	var certeira: bool = String(t.nome).begins_with("caca_certeira")
	if alvo == null:
		if not certeira:
			_finca(t.main, o + Vector3(0, -0.74, 0) + dir * 0.2, (dir + Vector3(0, -0.8, 0)).normalized())
			M.poeira(t.main, o + Vector3(0, -1.0, 0) + dir * 0.4, 0.35, pal, {"qtd": 4, "alfa": 0.4, "tam": 0.35, "sobe": 0.4})
		return
	Fx.play_em("mg_critico", o, -9.0, 0.1, 0.7)
	K.estrela(t.main, Vector3.ZERO, 0.85 if certeira else 0.5, pal, {"dura": 0.13, "giro": randf() * PI}).global_position = o
	M.estilhacos(t.main, o, 0.2, _com(pal, LENHA), {"qtd": 7 if certeira else 4, "tam": 0.07, "vel": 3.6, "dir": dir * (1.0 if certeira else -0.7), "vida": 0.7, "forma": "espinho", "chao": o.y - 1.0})
	if certeira:
		# sai do outro lado
		K.estocada(t.main, o - dir * 0.3, o + dir * 1.9, 0.17, pal, {"folhas": 3, "tempo": 0.04, "segura": 0.04, "some": 0.24})
		_penas(t.main, o, dir, 3)
	else:
		_finca(alvo, o + dir * 0.12, dir)


static func fim(_t, _pal: Dictionary) -> void:
	pass


# ---------------------------------------------------------------- passiva

## Primeira flecha: a mira fecha em quem ainda está inteiro.
static func _primeira_flecha(e) -> void:
	var o: Vector3 = e.pos + CIMA * 1.05
	var cam: Camera3D = (e.main as Node).get_viewport().get_camera_3d()
	var olha: Vector3 = (cam.global_position - o).normalized() if cam != null else Vector3.BACK
	var viva := _com(e.pal, {"energia": Color(1.0, 0.8, 0.34), "borda": Color(0.4, 0.2, 0.04)})
	K.aro(e.main, K.de_frente(o + olha * 0.5, olha), 1.25, 0.42, viva, {"pontas": "agulha", "largura": 0.2, "dentes": 0.7, "some": 0.26})
	var b := K.de_frente(o + olha * 0.5, olha).basis
	var l: Array = []
	for i in 4:
		var d: Vector3 = b * Vector3(cos(TAU * i / 4.0), 0, sin(TAU * i / 4.0))
		l.append([d * 1.35, d * 0.95, d * 0.55])
	K.linhas(e.main, o + olha * 0.5, l, viva, {"largo": 0.05, "risca": 0.09, "segura": 0.06, "some": 0.16})
	K.estrela(e.main, Vector3.ZERO, 0.95, viva, {"dura": 0.2, "atraso": 0.05}).global_position = o + olha * 0.5


# ---------------------------------------------------------------- ajudantes

## Fita de ar atrás da flecha, deitada (a que a câmera do alto vê) e em pé, nascendo em ponta.
static func _fita(t, meia: float, pal: Dictionary, dura: float) -> void:
	for v: Vector3 in [Vector3(meia, 0, 0), Vector3(-meia, 0, 0), Vector3(0, meia * 0.7, 0)]:
		var r = M.rastro(t.main, t, Vector3.ZERO, Vector3.ZERO, pal, {"dura": dura, "corpo": 0.75, "brilho": 0.7})
		if r != null:
			r.create_tween().tween_property(r, "ponta", v, 0.07)


## O ar que a corda empurra: riscos curtos em leque para a frente.
static func _vento(main: Node, de: Vector3, dir: Vector3, n: int, longe: float, pal: Dictionary) -> void:
	var lado := CIMA.cross(dir).normalized()
	var l: Array = []
	for i in n:
		var a := TAU * (i + randf_range(-0.2, 0.2)) / n
		var d := (dir + (lado * cos(a) + CIMA * sin(a)) * 0.6).normalized() * longe * (1.0 if i % 2 == 0 else 0.65)
		l.append([d * 0.15, d * 0.4, d * 0.7, d])
	K.linhas(main, de, l, pal, {"largo": 0.032, "risca": 0.05, "segura": 0.0, "some": 0.16, "afina": 0.7})


## Fiapos de pena que se soltam na saída e caem rodando.
static func _penas(main: Node, de: Vector3, dir: Vector3, n: int) -> void:
	if C.baixa() or not C.ok(main):
		return
	for i in n:
		var p := Util.mesh(main, Util.box(Vector3(0.05, 0.004, 0.13)), PENA.lightened(randf() * 0.25), Vector3.ZERO)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.global_position = de
		p.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
		var ate := de - dir * randf_range(0.1, 0.5) + Vector3(randf_range(-0.6, 0.6), randf_range(-1.1, -0.7), randf_range(-0.6, 0.6))
		var tw := p.create_tween().set_parallel()
		tw.tween_property(p, "global_position", ate, 0.8).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p, "rotation", p.rotation + Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5)), 0.8)
		tw.tween_property(p, "scale", Vector3.ONE * 0.05, 0.25).set_delay(0.6)
		tw.chain().tween_callback(p.queue_free)


## No fim do alcance ela perde força e embica.
static func _cai_no_fim(f: Node3D, tempo: float) -> void:
	var tw := f.create_tween()
	tw.tween_interval(tempo * 0.6)
	tw.tween_property(f, "position:y", -0.72, tempo * 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Flecha cravada em `pai` (o inimigo ou o main): treme, espera e some.
static func _finca(pai: Node, onde: Vector3, dir: Vector3) -> void:
	if pai == null or not is_instance_valid(pai) or not pai.is_inside_tree() or C.baixa():
		return
	var cravadas := pai.get_children().filter(func(c): return c.is_in_group("flecha_cravada"))
	if cravadas.size() >= (12 if pai.has_method("altura") else 4):
		cravadas[0].queue_free()
	var no := Node3D.new()
	no.name = "Cravada"
	no.add_to_group("flecha_cravada")
	no.add_to_group("sem_realce")
	pai.add_child(no)
	no.global_transform = Transform3D(Basis.looking_at(dir, CIMA if absf(dir.y) < 0.95 else Vector3.RIGHT), onde - dir * 0.3)
	for m in _nova(no, 0.95, 1.1).get_children():
		m.add_to_group("sem_realce")
	var tw := no.create_tween()
	for i in 4:
		tw.tween_property(no, "rotation:x", 0.1 * (1.0 if i % 2 == 0 else -1.0) / (i + 1), 0.035).as_relative()
	tw.tween_interval(1.1)
	tw.tween_property(no, "scale", Vector3.ONE * 0.02, 0.2)
	tw.tween_callback(no.queue_free)


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
