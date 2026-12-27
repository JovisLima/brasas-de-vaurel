## Ponte de magia que o colosso conjura quando chega na beira do mar (pedido de 10/12): antes ele andava
## pelo fundo do mar. As lajes nascem da margem até a outra terra, uma atrás da outra, o colosso atravessa por cima e,
## quando ele chega do outro lado, elas se soltam na mesma ordem e caem. Jogadores também podem andar nela enquanto existe.
## Cada máquina monta a sua pela posição do colosso (anfitrião e convidados veem a mesma).
extends StaticBody3D

const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")

const LARGURA := 10.0
const ESPESSURA := 0.7
## Segundos até a última laje nascer e até a última se soltar.
const NASCE := 1.35
const CAI := 0.95
## Comprimento de uma laje (m). Numa ponte comprida elas crescem, para nunca passar de FILAS.
const LAJE := 2.7
const FILAS := 90

var de := Vector3.ZERO
var ate := Vector3.ZERO
var cor := Color(1.0, 0.5, 0.2)
var _mat: ShaderMaterial
var _fios: Array = []
var _sumindo := false
static var _laje: ArrayMesh


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var comp := (ate - de).length()
	global_position = (de + ate) * 0.5
	look_at_from_position(global_position, ate, Vector3.UP)
	var forma := BoxShape3D.new()
	forma.size = Vector3(LARGURA, ESPESSURA, comp)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	add_child(cs)
	Fx.play_em("sino_gongo", de, -6.0, 0.3, 0.6)
	if DisplayServer.get_name() == "headless":
		return
	var pal := Festa.pal(cor, "pedra")
	_mat = M._mat("ponte", pal, {})
	_mat.set_shader_parameter("comprimento", comp)
	_mat.set_shader_parameter("demora", CAI)
	_mat.set_shader_parameter("pedra", cor.darkened(0.55).lerp(Color(0.27, 0.26, 0.27), 0.8))
	_montar_lajes(comp)
	_montar_fios(comp, pal)
	# o relógio das lajes: anda enquanto a ponte existir
	create_tween().tween_property(_mat, "shader_parameter/t", 3600.0, 3600.0).from(0.0)
	# a posição no mapa só vale depois de entrar na cena
	_na_margem.call_deferred(de, pal, 0.0)
	_na_margem.call_deferred(ate, pal, NASCE)


## Filas de três ou quatro lajes desencontradas, com marcos de pedra nas beiras. Tudo num desenho só.
func _montar_lajes(comp: float) -> void:
	var filas := clampi(int(ceilf(comp / LAJE)), 2, FILAS)
	var passo := comp / filas
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d" % [int(de.x), int(ate.z)])
	var lajes: Array = []
	for i in filas:
		var qtd := 3 if i % 2 == 0 else 4
		var larguras: Array = []
		var soma := 0.0
		for j in qtd:
			var w := rng.randf_range(0.8, 1.25) * (1.25 if qtd == 3 and j == 1 else 1.0)
			larguras.append(w)
			soma += w
		var x := -LARGURA * 0.5
		var z := comp * 0.5 - (i + 0.5) * passo
		for j in qtd:
			var w: float = larguras[j] / soma * LARGURA
			var fundo := passo * rng.randf_range(0.9, 1.02) - 0.1
			var fora := absf(x + w * 0.5) > LARGURA * 0.28
			var b := Basis(Vector3.UP, rng.randf_range(-0.035, 0.035) + (PI if rng.randf() < 0.5 else 0.0)).scaled_local(Vector3(w - 0.12, ESPESSURA * rng.randf_range(0.9, 1.15), fundo))
			# as de fora saem um pouco da linha, para a beira não ser uma régua
			var lado := signf(x + w * 0.5) * (rng.randf_range(-0.1, 0.3) if fora else 0.0)
			var alto := rng.randf_range(-0.05, 0.03) if not fora else rng.randf_range(-0.12, 0.02)
			var hora := NASCE * float(i) / filas + rng.randf() * 0.16
			lajes.append([Transform3D(b, Vector3(x + w * 0.5 + lado, alto, z)), Color(hora, rng.randf(), 1.0 if qtd == 3 and j == 1 else 0.0, float(i) / filas)])
			x += w
		if i % 3 == 0:
			for l in [-1.0, 1.0]:
				var m := Basis(Vector3.UP, rng.randf_range(0.6, 0.95)).scaled_local(Vector3(0.42, rng.randf_range(1.3, 1.9), 0.42))
				lajes.append([Transform3D(m, Vector3(l * (LARGURA * 0.5 + 0.35), 0.55, z)), Color(NASCE * float(i) / filas + 0.22, rng.randf(), 2.0, float(i) / filas)])
	var mm := M._multi(_malha_da_laje(), lajes.size())
	for i in lajes.size():
		mm.set_instance_transform(i, lajes[i][0])
		mm.set_instance_custom_data(i, lajes[i][1])
	M._no_multi(self, mm, _mat, AABB(Vector3(-LARGURA, -9.0, -comp * 0.5 - 3.0), Vector3(LARGURA * 2.0, 12.0, comp + 6.0)))


## Fio de luz que pende de marco em marco, dos dois lados.
func _montar_fios(comp: float, pal: Dictionary) -> void:
	var filas := clampi(int(ceilf(comp / LAJE)), 2, FILAS)
	var passo := comp / filas
	for l in [-1.0, 1.0]:
		var pontos: Array = []
		var i := 0
		while i + 3 < filas:
			for j in 6:
				var k := j / 6.0
				pontos.append(Vector3(l * (LARGURA * 0.5 + 0.35), 1.45 - 0.6 * 4.0 * k * (1.0 - k), comp * 0.5 - (i + 0.5 + 3.0 * k) * passo))
			i += 3
		pontos.append(Vector3(l * (LARGURA * 0.5 + 0.35), 1.45, comp * 0.5 - (i + 0.5) * passo))
		var fio := K.linhas(self, global_transform, [pontos], pal, {"largo": 0.06, "risca": NASCE, "segura": 3600.0, "some": 0.7, "afina": 0.0, "brilho": 0.7})
		if fio != null:
			_fios.append(fio)


## Onde a ponte encosta na terra: o chão responde com um aro e uma estrela.
func _na_margem(onde: Vector3, pal: Dictionary, atraso: float) -> void:
	var p := onde + Vector3(0, ESPESSURA * 0.5, 0)
	var raiz := get_parent()
	if raiz == null:
		return
	K.aro(raiz, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.1, 0)), 1.0, 6.5, pal, {"pontas": "agulha", "largura": 1.6, "fundo": 0.6, "some": 0.55, "atraso": atraso})
	M.friso(raiz, p, 6.5, pal, {"vel": 11.0, "dura": 1.2, "atraso": atraso})
	Festa.fagulhas(raiz, p + Vector3(0, 0.6, 0), cor, 22, {"vida": 1.3, "vel": 5.0, "sobe": -2.0, "raio": 3.0, "alto": 0.2, "leque": 40.0, "tam": 0.9, "atraso": atraso})


## O colosso passou: as lajes se soltam, da primeira à última, e caem no mar.
func desfazer() -> void:
	if _sumindo:
		return
	_sumindo = true
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	if _mat == null or not is_inside_tree():
		queue_free()
		return
	_mat.set_shader_parameter("cai", float(_mat.get_shader_parameter("t")))
	for fio in _fios:
		if is_instance_valid(fio):
			var m: ShaderMaterial = fio.material_override
			m.set_shader_parameter("segura", maxf(0.0, float(m.get_shader_parameter("t")) - NASCE))
	Fx.play_em("pedra", global_position, -4.0, 0.1, 0.7)
	for i in 5:
		var k := (i + 0.5) / 5.0
		Festa.fagulhas(get_parent(), de.lerp(ate, k), cor, 9, {"vida": 1.3, "vel": 2.4, "sobe": 0.6, "raio": 3.6, "alto": 0.3, "leque": 40.0, "tam": 0.9, "atraso": CAI * k + 0.1})
	var tw := create_tween()
	tw.tween_interval(CAI + 1.35)
	tw.tween_callback(queue_free)


## Laje de 1 × 1 × 1 com a beira de cima chanfrada (COLOR.r) e a barriga em ponta, como pedra arrancada do chão.
static func _malha_da_laje() -> ArrayMesh:
	if _laje != null:
		return _laje
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cantos := [Vector2(-0.5, -0.47), Vector2(0.48, -0.5), Vector2(0.5, 0.48), Vector2(-0.47, 0.5)]
	var topo: Array = []
	var roda: Array = []
	var pe: Array = []
	for c in cantos:
		topo.append(Vector3(c.x * 0.93, 0.5, c.y * 0.92))
		roda.append(Vector3(c.x, 0.3, c.y))
		pe.append(Vector3(c.x * 0.8, -0.45, c.y * 0.8))
	var ponta := Vector3(0.06, -1.5, -0.05)
	_face(st, [topo[0], topo[1], topo[2], topo[3]], Color(0, 0, 0))
	for i in 4:
		var j := (i + 1) % 4
		_face(st, [roda[i], roda[j], topo[j], topo[i]], Color(1, 0, 0))
		_face(st, [pe[i], pe[j], roda[j], roda[i]], Color(0, 1, 0))
		_face(st, [ponta, pe[j], pe[i]], Color(0, 1, 0))
	_laje = st.commit()
	return _laje


static func _face(st: SurfaceTool, p: Array, c: Color) -> void:
	var n: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).normalized()
	var meio := Vector3.ZERO
	for v in p:
		meio += v / p.size()
	# sempre para fora, venha em que ordem vier
	var ordem: Array = p.duplicate()
	if n.dot(meio) < 0.0:
		n = -n
	else:
		ordem.reverse()  # na Godot a frente é no sentido do relógio
	for i in range(1, ordem.size() - 1):
		for v in [ordem[0], ordem[i], ordem[i + 1]]:
			st.set_color(c)
			st.set_normal(n)
			st.add_vertex(v)
