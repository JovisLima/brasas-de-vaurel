## Tinta do Silêncio: pinceladas no ar, a mão que sobe do chão, a cúpula muda, o sopro, o rasgo, a lágrima e o escuro que os
## acompanha. Só visual, como o resto da caixa (vfx_malhas.gd); as cores saem de VfxColossos.paleta: "tinta_a" (o preto),
## "tinta_b" (o que aparece entre as cerdas), "aviso" (o fio frio) e "nucleo" (o fio no instante em que estala).
extends RefCounted

const Malhas = preload("res://scripts/vfx_malhas.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const Fios = preload("res://scripts/vfx_fios.gd")
const C = preload("res://scripts/vfx_camadas.gd")


## Pinceladas soltas no ar. Cada uma: {"de", "ate" (Vector3 no mundo), "por" (para onde a curva é puxada; o meio, se faltar),
## "larg" (meia largura, 0,6 m), "torce" (rad), "claro" (0 a 1: só o fio, sem tinta), "atraso" (s), "ritmo" (× dura), "vida" (×)}.
## op: "dura" (0,12 s de ponta a ponta), "espera" (0,15 s inteiras), "vida" (0,5 s até sumir), "estala" (s em que o fio do meio
##   acende; 0), "fio" (1), "sobe" (0,9 m), "seca" (1), "corpo" (0,95), "brilho" (1), "atraso" (s, de todas).
static func pinceladas(raiz: Node, lista: Array, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz) or lista.is_empty():
		return null
	var dura := float(op.get("dura", 0.12))
	var espera := float(op.get("espera", 0.15))
	var vida := float(op.get("vida", 0.5))
	var m := _mat("tinta", pal, op)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("espera", espera)
	m.set_shader_parameter("vida", vida)
	for k in ["estala", "fio", "sobe", "seca", "corpo"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	var mm := Malhas._multi(Fios._tira(30), lista.size())
	var fim := 0.0
	var caixa := AABB(lista[0]["de"], Vector3.ZERO)
	for i in lista.size():
		var p: Dictionary = lista[i]
		var de: Vector3 = p["de"]
		var ate: Vector3 = p["ate"]
		var por: Vector3 = p.get("por", (de + ate) * 0.5)
		var ritmo := float(p.get("ritmo", 1.0))
		var dela := float(p.get("vida", 1.0))
		var atraso := float(p.get("atraso", 0.0))
		mm.set_instance_transform(i, Transform3D(por - de, ate - de, Vector3(float(p.get("larg", 0.6)), float(p.get("torce", 0.0)), float(p.get("claro", 0.0))), de))
		mm.set_instance_custom_data(i, Color(atraso, randf(), ritmo, dela))
		fim = maxf(fim, atraso + dura * ritmo + espera + 0.1 + vida * dela)
		caixa = caixa.expand(ate).expand(por)
	var no := Node3D.new()
	no.name = "Pinceladas"
	raiz.add_child(no)
	no.global_transform = Transform3D.IDENTITY
	var mi := Malhas._no_multi(no, mm, m, caixa.grow(3.0))
	mi.sorting_offset = float(op.get("ordem", 2.0))
	Malhas._relogio(no, m, fim, op)
	return no


## Mão que sobe do chão em volta de `pos`: quatro dedos de um lado, o polegar do outro. Ficam abertos e se fecham em `fecha` s.
## op: "fecha" (0,6), "sobe" (0,3), "alto" (raio · 2,1 m), "fica" (0,35 s fechada), "some" (0,4), "rumo" (Vector3 do polegar), "atraso".
static func mao(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var fecha := float(op.get("fecha", 0.6))
	var some := float(op.get("some", 0.4))
	var solta := fecha + 0.09 + float(op.get("fica", 0.35))
	var alto := float(op.get("alto", raio * 2.1))
	var m := _mat("mao_sombra", pal, op)
	m.set_shader_parameter("fecha", fecha)
	m.set_shader_parameter("sobe", float(op.get("sobe", 0.3)))
	m.set_shader_parameter("solta", solta)
	m.set_shader_parameter("some", some)
	var rumo: Vector3 = op.get("rumo", Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU))
	var giro := atan2(rumo.z, rumo.x)
	# polegar em 0; os outros abrem do lado de lá, os do meio mais compridos
	var dedos := [[0.0, 0.78, 1.35], [PI - 1.05, 0.88, 1.0], [PI - 0.36, 1.06, 1.05], [PI + 0.34, 1.0, 1.0], [PI + 1.0, 0.82, 0.92]]
	var mm := Malhas._multi(Malhas._malha("garra"), dedos.size())
	for i in dedos.size():
		var a: float = giro + dedos[i][0]
		var fora := Vector3(cos(a), 0, sin(a))
		var p := Malhas._no_chao(Efeitos._terreno(raiz), pos + fora * raio * (1.0 if i > 0 else 0.92))
		var h: float = alto * dedos[i][1]
		var g: float = h * dedos[i][2] * 1.25
		mm.set_instance_transform(i, Transform3D(Basis(-fora * h, Vector3.UP * h, fora.cross(Vector3.UP).normalized() * g), p - pos))
		mm.set_instance_custom_data(i, Color(0.03 * i if i > 0 else 0.05, randf(), randf_range(-0.08, 0.08), 0))
	var no := Node3D.new()
	no.name = "MaoDeSombra"
	raiz.add_child(no)
	no.global_position = pos
	var mi := Malhas._no_multi(no, mm, m, AABB(Vector3(-raio - alto, -alto, -raio - alto), Vector3(2.0 * (raio + alto), alto * 3.0, 2.0 * (raio + alto))))
	if not C.baixa():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Malhas._relogio(no, m, solta + some + 0.2, op)
	return no


## Casca preta que incha até `raio` e estoura sem barulho. op: "abre" (0,24 s), "vida" (0,7 s), "alto" (0,62 raios), "atraso".
static func cupula(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var abre := float(op.get("abre", 0.24))
	var vida := float(op.get("vida", 0.7))
	var alto := float(op.get("alto", 0.62))
	var m := _mat("cupula", pal, op)
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("abre", abre)
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("alto", alto)
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if Malhas._segue(raiz, pos) else 0.0)
	var mi := Malhas._peca(raiz, "Cupula", Malhas._roda(80, 20), m, pos, 0.0)
	mi.custom_aabb = AABB(Vector3(-raio, -6.0, -raio) * 1.1, Vector3(raio * 2.2, raio * alto + 12.0, raio * 2.2))
	mi.sorting_offset = 1.0
	Malhas._relogio(mi, m, abre * 0.8 + vida, op)
	return mi


## Jorro de tinta da boca (`de`) até o chão e em frente até `fim`; `meio` é o ponto que puxa a curva (perto de onde ele bate).
## op: "corre" (0,45 s até o fim), "dura" (0,85 s de jato), "vida" (0,45 s), "grosso" (Vector2: raio na boca e no fim, 0,7 e 2,3).
static func sopro(raiz: Node, de: Vector3, meio: Vector3, fim: Vector3, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var corre := float(op.get("corre", 0.45))
	var dura := float(op.get("dura", 0.85))
	var vida := float(op.get("vida", 0.45))
	var m := _mat("sopro", pal, op)
	m.set_shader_parameter("de", de)
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("fim", fim)
	m.set_shader_parameter("grosso", op.get("grosso", Vector2(0.7, 2.3)))
	m.set_shader_parameter("corre", corre)
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("metros", de.distance_to(meio) + meio.distance_to(fim))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if Malhas._segue(raiz, fim) else 0.0)
	var mi := Malhas._peca(raiz, "Sopro", Malhas._roda(18, 56), m, Vector3.ZERO, 0.0)
	mi.custom_aabb = AABB(de, Vector3.ZERO).expand(meio).expand(fim).grow(5.0)
	mi.sorting_offset = 2.0
	Malhas._relogio(mi, m, dura + corre + vida, op)
	return mi


## Fresta em pé no ar, preta por dentro, com pinceladas que lhe fazem a beira. op: "tam" (Vector2 em m, 4 × 7), "abre" (0,22 s),
## "dura" (1,1 s aberta), "fecha" (0,35 s), "beira" (true), "atraso".
static func rasgo(raiz: Node, pos: Vector3, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var tam: Vector2 = op.get("tam", Vector2(4.0, 7.0))
	var dura := float(op.get("dura", 1.1))
	var fecha := float(op.get("fecha", 0.35))
	var m := _mat("rasgo", pal, op)
	m.set_shader_parameter("tam", tam)
	m.set_shader_parameter("abre", float(op.get("abre", 0.22)))
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("fecha", fecha)
	m.set_shader_parameter("semente", randf())
	var mi := Malhas._peca(raiz, "Rasgo", Malhas._quadro(), m, pos, 0.0)
	mi.custom_aabb = AABB(Vector3(-tam.x, -1.0, -tam.x), Vector3(tam.x * 2.0, tam.y + 2.0, tam.x * 2.0))
	Malhas._relogio(mi, m, dura + fecha, op)
	var cam := raiz.get_viewport().get_camera_3d()
	if bool(op.get("beira", true)) and cam != null:
		var olho := cam.global_position - pos
		var lado := Vector3(olho.z, 0, -olho.x).normalized()
		var lista: Array = []
		for i in 6:
			var s := 1.0 if i % 2 else -1.0
			var k := 1.0 + 0.22 * (i / 2)
			lista.append({"de": pos + Vector3(0, tam.y * randf_range(0.0, 0.12), 0) + lado * s * tam.x * 0.08, "ate": pos + Vector3(0, tam.y * randf_range(0.92, 1.2), 0) + lado * s * tam.x * randf_range(-0.05, 0.2),
				"por": pos + Vector3(0, tam.y * randf_range(0.4, 0.6), 0) + lado * s * tam.x * 0.66 * k, "larg": 0.36 / k, "atraso": 0.03 * i, "torce": 0.4})
		pinceladas(raiz, lista, pal, {"dura": float(op.get("abre", 0.22)), "espera": dura * 0.8, "vida": 0.6, "sobe": 1.4, "fio": 0.8, "ordem": 3.0, "atraso": float(op.get("atraso", 0.0))})
	return mi


## Lágrima: um fio preto desce do alto com a gota na ponta, e o que cai no chão sobe em coroa. Cai em `cai` s depois do "atraso".
## op: "alto" (15 m), "cai" (0,42 s), "tam" (0,8 m), "atraso".
static func lagrima(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> void:
	if not C.ok(raiz):
		return
	var alto := float(op.get("alto", 15.0))
	var cai := float(op.get("cai", 0.42))
	var tam := float(op.get("tam", 0.8))
	var atraso := float(op.get("atraso", 0.0))
	var torto := Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0)) * 0.8
	pinceladas(raiz, [{"de": pos + torto + Vector3(0, alto, 0), "ate": pos + Vector3(0, 0.2, 0), "por": pos + torto * 0.2 + Vector3(0, alto * 0.45, 0), "larg": 0.26},
			{"de": pos - torto + Vector3(0, alto * 0.8, 0), "ate": pos + Vector3(0.15, 0.2, 0.1), "larg": 0.09, "claro": 0.8}],
			pal, {"dura": cai, "espera": 0.02, "vida": 0.55, "sobe": 1.4, "seca": 0.4, "estala": cai, "atraso": atraso})
	C.depois(raiz, atraso + cai, func() -> void:
		Malhas.coroa(raiz, pos, raio * 0.8, pal, {"alto": raio * 0.95, "abre": 0.2, "vida": 0.6, "calor": 0.0, "linguas": 1.0, "largura": 0.55, "curva": Vector2(0.05, 0.55), "varia": 0.6})
		Malhas.poca(raiz, pos, raio * 0.95, pal, {"vida": 1.7, "abre": 0.18, "seca": 1.1, "bolhas": 0.0, "calor": 0.0})
		Malhas.estilhacos(raiz, pos + Vector3(0, 0.3, 0), raio * 0.7, pal, {"forma": "gota", "qtd": 12, "tam": tam * 0.3, "vel": 7.0, "vida": 0.9}))


## O escuro chega junto: uma mancha no chão e, fora da Baixa, uma lâmpada ao contrário, que tira luz do que está em volta.
## op: "sobe" (0,4 s), "fica" (0,3 s), "some" (0,5 s), "forca" (0,55 da mancha), "tira" (1,6: energia da lâmpada), "altura" (raio · 0,4), "atraso".
static func escuro(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary = {}) -> void:
	if not C.ok(raiz):
		return
	var sobe := float(op.get("sobe", 0.4))
	var fica := float(op.get("fica", 0.3))
	var some := float(op.get("some", 0.5))
	var atraso := float(op.get("atraso", 0.0))
	Malhas.clarao(raiz, pos, raio, pal, {"luz": 0.0, "brilho": 0.0, "escurece": float(op.get("forca", 0.55)) * 1.4, "sobe": sobe, "dura": sobe + fica + some * 0.5, "atraso": atraso,
			"cor_borda": pal.get("tinta_a", Color.BLACK)})
	var tira := float(op.get("tira", 1.6))
	if C.baixa() or tira <= 0.0 or not raiz is Node3D:
		return
	var l := OmniLight3D.new()
	l.light_negative = true
	# tira menos do frio: o que sobra puxa para o roxo
	l.light_color = Color(1.0, 0.96, 0.8)
	l.light_energy = 0.0
	l.light_specular = 0.0
	l.omni_range = raio * 1.5
	l.omni_attenuation = 0.8
	l.shadow_enabled = false
	raiz.add_child(l)
	l.global_position = pos + Vector3(0, float(op.get("altura", raio * 0.4)) + 0.5, 0)
	var tw := l.create_tween()
	tw.tween_interval(maxf(0.001, atraso))
	tw.tween_property(l, "light_energy", tira, sobe).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(fica)
	tw.tween_property(l, "light_energy", 0.0, some).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(l.queue_free)


static func _mat(nome: String, pal: Dictionary, op: Dictionary) -> ShaderMaterial:
	var m := Malhas._mat(nome, pal, Malhas._com({"cor_luz": pal.get("aviso", pal["energia"]), "cor_borda": pal.get("tinta_a", Color(0.018, 0.014, 0.032))}, op))
	m.set_shader_parameter("cor_media", op.get("cor_media", pal.get("tinta_b", Color(0.13, 0.1, 0.22))))
	return m
