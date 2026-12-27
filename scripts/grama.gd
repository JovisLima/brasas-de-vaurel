## Grama 3D estilizada só nas áreas verdes (pedido de 11/12): tufos de lâminas finas, fosca, que balança
## com o vento e se abre na passagem do jogador. Fica num quadrado em volta do jogador, em blocos: quando ele
## anda, só os blocos novos são calculados, uma fatia por quadro (refazer o tapete inteiro de uma vez travava o
## jogo a cada 10 m). Fora da Campina, do Bosque e da beira verde da vila não nasce; trilha, lago, praia,
## encosta e ruas ficam limpos.
extends Node3D

const BIOMAS_VERDES := ["campina", "bosque", "vila"]
## Espaço entre os tufos (m), tufos por lado de um bloco e quantos blocos para cada lado do jogador.
const PASSO := 0.62
const POR_BLOCO := 13
const BLOCO := PASSO * POR_BLOCO
const ALCANCE := 4
## Tempo de conta por quadro (microssegundos) enquanto há bloco novo para fazer.
const ORCAMENTO := 1200
## Quanto as lâminas se curvam: num dia qualquer e no vendaval (tempo.sopro).
const VENTO := [0.12, 0.34]

var main
var _mat: ShaderMaterial
var _malha: ArrayMesh
## Bloco (Vector2i) -> MultiMeshInstance3D pronto, ou null onde não nasce nada.
var _blocos := {}
## Blocos que faltam (o mais perto do jogador primeiro) e o que está sendo feito: [bloco, linha, tufos].
var _fila: Array = []
var _fazendo: Array = []
var _aqui := Vector2i(999999, 999999)


func _ready() -> void:
	name = "Grama3D"
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://scripts/grama.gdshader")
	_malha = _tufo()
	_malha.surface_set_material(0, _mat)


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
	if p.y < -100.0:
		return  # Fenda e Arenas ficam embaixo do mapa
	_mat.set_shader_parameter("jogador", p)
	if main.tempo != null:
		_mat.set_shader_parameter("vento", lerpf(VENTO[0], VENTO[1], main.tempo.sopro))
	var b := Vector2i(floori(p.x / BLOCO), floori(p.z / BLOCO))
	if b != _aqui:
		_mudou_de_bloco(b, p)
	if not _fila.is_empty() or not _fazendo.is_empty():
		_andar_conta(ORCAMENTO)


## O jogador entrou noutro bloco: solta os que ficaram longe e põe os novos na fila, do mais perto ao mais longe.
func _mudou_de_bloco(b: Vector2i, p: Vector3) -> void:
	var longe := maxi(absi(b.x - _aqui.x), absi(b.y - _aqui.y)) > ALCANCE
	_aqui = b
	for k in _blocos.keys():
		if maxi(absi(k.x - b.x), absi(k.y - b.y)) > ALCANCE + 1:
			if _blocos[k] != null:
				_blocos[k].queue_free()
			_blocos.erase(k)
	if not _fazendo.is_empty() and maxi(absi(_fazendo[0].x - b.x), absi(_fazendo[0].y - b.y)) > ALCANCE:
		_fazendo = []
	_fila = []
	for dz in range(-ALCANCE, ALCANCE + 1):
		for dx in range(-ALCANCE, ALCANCE + 1):
			var k := b + Vector2i(dx, dz)
			if not _blocos.has(k) and (_fazendo.is_empty() or _fazendo[0] != k):
				_fila.append(k)
	var onde := Vector2(p.x, p.z) / BLOCO - Vector2(0.5, 0.5)
	_fila.sort_custom(func(x: Vector2i, y: Vector2i): return Vector2(x).distance_squared_to(onde) < Vector2(y).distance_squared_to(onde))
	if longe:
		_andar_conta(1 << 30)  # começo da partida, portal ou retorno: a tela já troca toda, faz de uma vez


## Avança a conta dos blocos por até `tempo` microssegundos, uma linha de tufos de cada vez.
func _andar_conta(tempo: int) -> void:
	var fim := Time.get_ticks_usec() + tempo
	while Time.get_ticks_usec() < fim:
		if _fazendo.is_empty():
			if _fila.is_empty():
				return
			_fazendo = [_fila.pop_front(), 0, []]
		_linha(_fazendo[0], int(_fazendo[1]), _fazendo[2])
		_fazendo[1] = int(_fazendo[1]) + 1
		if int(_fazendo[1]) >= POR_BLOCO:
			_blocos[_fazendo[0]] = _montar(_fazendo[0], _fazendo[2])
			_fazendo = []


func _linha(b: Vector2i, iz: int, lista: Array) -> void:
	var rng := RandomNumberGenerator.new()
	for ix in POR_BLOCO:
		var n := Vector2i(b.x * POR_BLOCO + ix, b.y * POR_BLOCO + iz)
		rng.seed = hash(n)
		var q := Vector3((n.x + rng.randf_range(-0.4, 0.4)) * PASSO, 0, (n.y + rng.randf_range(-0.4, 0.4)) * PASSO)
		if not _verde(q, rng):
			continue
		q.y = main.altura(q) - 0.02
		var e := rng.randf_range(0.75, 1.35)
		var giro := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(e, e * rng.randf_range(0.8, 1.25), e))
		lista.append([Transform3D(giro, q), Color(rng.randf(), rng.randf(), 0, 1)])


## Um bloco por malha: os que saem da tela não custam nada para a placa de vídeo.
func _montar(b: Vector2i, lista: Array) -> MultiMeshInstance3D:
	if lista.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _malha
	mm.instance_count = lista.size()
	var no := MultiMeshInstance3D.new()
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(no)
	no.position = Vector3((b.x + 0.5) * BLOCO, 0, (b.y + 0.5) * BLOCO)
	for i in lista.size():
		var t: Transform3D = lista[i][0]
		t.origin -= no.position
		mm.set_instance_transform(i, t)
		mm.set_instance_color(i, lista[i][1])
	return no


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
