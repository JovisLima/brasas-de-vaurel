## Grama 3D estilizada só nas áreas verdes (pedido de 11/12): tufos de lâminas finas, fosca, que balança
## com o vento e se abre na passagem do jogador. Fica num quadrado em volta do jogador e é refeita
## quando ele anda (como um tapete que acompanha a câmera). Fora da Campina, do Bosque e da beira
## verde da vila não nasce; trilha, lago, praia, encosta e ruas ficam limpos.
extends MultiMeshInstance3D

const BIOMAS_VERDES := ["campina", "bosque", "vila"]
## Lado do quadrado coberto (metros) e espaço entre os tufos.
const LADO := 64.0
const PASSO := 0.62
## Quanto o jogador anda antes de refazer.
const REFAZER := 10.0
## Quanto as lâminas se curvam: num dia qualquer e no vendaval (tempo.sopro).
const VENTO := [0.12, 0.34]

var main
var _centro := Vector3(INF, 0, INF)
var _mat: ShaderMaterial


func _ready() -> void:
	name = "Grama3D"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/grama.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _tufo()
	mm.mesh.surface_set_material(0, _mat)
	multimesh = mm
	visibility_range_end = LADO * 0.55
	visibility_range_end_margin = 6.0
	visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


## Um tufo: 12 lâminas finas e baixas, espalhadas o bastante para emendar nos tufos vizinhos (de cima, os
## tufos estreitos de lâmina larga pareciam pontinhos soltos), cada uma com 2 segmentos (a ponta afina). UV.y = altura (0 pé, 1 ponta).
func _tufo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for i in 12:
		var a := TAU * float(i) / 12.0 + rng.randf_range(-0.3, 0.3)
		var dir := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-dir.z, 0, dir.x)
		var alto := rng.randf_range(0.2, 0.42)
		var larg := rng.randf_range(0.016, 0.026)
		var curva := rng.randf_range(0.08, 0.22)
		var base := dir.rotated(Vector3.UP, rng.randf_range(-1.0, 1.0)) * rng.randf_range(0.04, 0.36)
		var pts: Array = []
		for k in 3:
			var t := float(k) / 2.0
			var c := base + dir * curva * t * t + Vector3(0, alto * t, 0)
			var w := larg * (1.0 - t * 0.9)
			pts.append([c - lado * w, c + lado * w, t])
		for k in 2:
			var a0: Array = pts[k]
			var a1: Array = pts[k + 1]
			for tri in [[a0[0], a1[0], a1[1]], [a0[0], a1[1], a0[1]]]:
				for v in tri:
					var tt: float = a0[2] if (v == a0[0] or v == a0[1]) else a1[2]
					st.set_uv(Vector2(0.5, tt))
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
	return st.commit()


func _process(_delta: float) -> void:
	if main == null or main.player == null or not is_instance_valid(main.player):
		return
	var p: Vector3 = main.player.global_position
	_mat.set_shader_parameter("jogador", p)
	if main.tempo != null:
		_mat.set_shader_parameter("vento", lerpf(VENTO[0], VENTO[1], main.tempo.sopro))
	if Vector2(p.x - _centro.x, p.z - _centro.z).length() > REFAZER:
		_refazer(p)


func _refazer(p: Vector3) -> void:
	_centro = Vector3(snappedf(p.x, PASSO), 0, snappedf(p.z, PASSO))
	var lista: Array = []
	var rng := RandomNumberGenerator.new()
	var n := int(LADO / PASSO)
	var meia := LADO * 0.5
	for iz in n:
		for ix in n:
			var x: float = _centro.x - meia + ix * PASSO
			var z: float = _centro.z - meia + iz * PASSO
			rng.seed = hash(Vector2i(int(roundf(x / PASSO)), int(roundf(z / PASSO))))
			var q := Vector3(x + rng.randf_range(-0.4, 0.4) * PASSO, 0, z + rng.randf_range(-0.4, 0.4) * PASSO)
			if not _verde(q, rng):
				continue
			q.y = main.altura(q) - 0.02
			var e := rng.randf_range(0.75, 1.35)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(e, e * rng.randf_range(0.8, 1.25), e))
			lista.append([Transform3D(b, q), Color(rng.randf(), rng.randf(), 0, 1)])
	multimesh.instance_count = lista.size()
	for i in lista.size():
		multimesh.set_instance_transform(i, lista[i][0])
		multimesh.set_instance_color(i, lista[i][1])


func _verde(q: Vector3, rng: RandomNumberGenerator) -> bool:
	var d := Vector2(q.x, q.z).length()
	if d < main.MURO_RAIO + 3.0:
		return false  # dentro da vila: praça e ruas
	var pl = main.plateau_at(q)
	if pl == null or not (String(pl["bioma"]) in BIOMAS_VERDES):
		return false
	# Em manchas (pedido de 14/12): as moitas da composição (arte fosca) viram manchas densas com
	# clareiras de verdade entre elas, e a beira das trilhas fica cheia (o mato invade o caminho).
	var dt: float = main.dist_trilha(q)
	if dt < 1.5 or main.em_lago(q, 1.0):
		return false
	var mancha := smoothstep(0.4, 0.62, main._moita(q))
	var beira := 1.0 - smoothstep(2.2, 5.5, dt)
	# (sem o fundo de 4% espalhado por tudo: virava um pontilhado igual no campo inteiro)
	# (auditoria 3, 20/12) corte pelo valor da mancha, não por sorteio: o sorteio deixava tufos soltos
	# pelo meio do campo, que de cima viravam pontinhos escuros; agora a grama vem em tapetes cheios
	# com a beira tremida e o resto do campo fica liso (o chão pintado faz a grama de longe)
	if maxf(mancha, beira * 0.95) < 0.45 + rng.randf() * 0.2:
		return false
	var rv = main.relevo
	if rv != null and (rv.inclinacao(q) > 0.35 or rv.areia(q) > 0.15 or rv.no_mar(q, 2.0)):
		return false
	return true
