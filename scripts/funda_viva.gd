## Funda do Batedor na mão: duas tiras de couro e uma bolsa que se mexem como tecido. Parada, ela pende da mão e balança
## com o passo; no golpe, a mão a faz rodar (GIROS) e a pedra sai da bolsa no acerto; uma das tiras escapa dos dedos,
## chicoteia e volta. As tiras são uma corda só, com a bolsa no meio e as duas pontas na mão, em pontos ligados por fios
## que não esticam. No giro, cada ponto segue o da mão um pouco atrasado, e por isso a tira faz curva.
## Fica dentro do punho direito. Solta (loja, chão, costas), ela vai esticada em +Y, sem se mexer.
## Só visual: quem atira a pedra é o golpe (combos.gd, "tiro") e a do ar é de armas/funda_batedor.gd.
extends Node3D

const Tripo = preload("res://scripts/tripo.gd")
const Coreografia = preload("res://scripts/coreografia.gd")

const N := 8  # pontos em cada tira
const TIRA := 0.44  # da mão à boca da bolsa (m)
const LARGA := 0.011  # meia largura e meia grossura da tira
const FINA := 0.006
const LADOS := 6
## Onde o couro trançado está na textura da funda (UV): ao longo da tira e em volta dela.
const COURO := Rect2(0.114, 0.6645, 0.062, 0.022)
const COURO_M := 0.16  # quantos metros de tira um pedaço daquele cobre
## A bolsa (arm_funda_bolsa.glb): tamanho dela e onde as tiras prendem, a partir do meio da boca.
const BOLSA := 0.82
const PRENDE := Vector3(0.039, 0.0, -0.06)
## Quanto a tira se atrasa no giro, da mão à bolsa (rad), e quanto ela fica curva mesmo devagar.
const ATRASO := 0.62
const PESO := 18.0  # gravidade (m/s²), acima da real: a bolsa é pesada e correndo ela não pode voar
const FREIO := 3.6  # quanto o ar segura (1/s)
const PASSO := 1.0 / 90.0
const FITAS := 7  # vezes por passo que os fios são acertados
## O corpo no caminho: um cilindro em volta dele (m).
const CORPO := 0.2

## Como ela roda em cada golpe, nos eixos do corpo (+X esquerda dele, +Y cima, +Z frente): o plano vai de "u" para "v", e
## no ângulo 0 a bolsa está em "u" indo para "v". "solta" = ângulo em que a pedra sai, "voltas" = quantas ela dá antes.
const DEITADA := {"u": Vector3(-0.98, 0.16, 0.0), "v": Vector3(0.0, 0.2, 0.98), "solta": -0.25, "voltas": 1.35}
const GIROS := {
	"pedra_lado": {"u": Vector3(-0.3, 0.95, 0.0), "v": Vector3(0.0, 0.0, 1.0), "solta": -0.3, "voltas": 1.0},
	"pedra_cima": DEITADA,
	"pedra_dupla": {"u": Vector3(-0.72, 0.69, 0.0), "v": Vector3(0.12, 0.1, 0.98), "solta": -0.3, "voltas": 1.4},
	"pedra_rochedo": DEITADA,
	"pedra_rochedo_forte": DEITADA,
}
const RODA := 12.5  # rad/s enquanto ele segura o golpe pesado
const GRANDE := 1.75  # quanto a pedra do golpe pesado cresce na bolsa

## O punho em que ela está, ou null se está solta.
var mao: Node3D
var angulo := 0.0
var _corpo
var _sk: Skeleton3D
var _osso := -1
var _ate: Transform3D  # do osso da mão ao punho
var _p := PackedVector3Array()
var _antes := PackedVector3Array()
var _peso := PackedFloat32Array()  # 1/massa de cada ponto
var _fio := PackedFloat32Array()  # comprimento até o ponto seguinte
var _guia := 0.0  # 1 = o golpe manda nela, 0 = só o peso
var _golpe := ""
var _golpe_n := -1
var _de := 0.0
var _para := 0.0
var _t0 := 0.0
var _solto_t := 99.0  # há quanto tempo a pedra saiu
var _resto := 0.0
var _lado := Vector3.RIGHT  # para onde a boca da bolsa abre
var _tiras: MeshInstance3D
var _malha: ArrayMesh
var _bolsa: Node3D
var _pedra: MeshInstance3D
static var _pecas := {}


func montar(direita) -> void:
	name = "Funda"
	mao = direita
	var mat: StandardMaterial3D = _material()
	_malha = ArrayMesh.new()
	_tiras = MeshInstance3D.new()
	_tiras.name = "Tiras"
	_tiras.mesh = _malha
	_tiras.material_override = mat
	_tiras.set_meta("modelo", "arm_funda")  # de quem é a textura: os visuais das armas a trocam (visuais.gd)
	add_child(_tiras)
	_bolsa = Node3D.new()
	_bolsa.name = "Bolsa"
	add_child(_bolsa)
	for k in ["bolsa", "pedra"]:
		var mi := MeshInstance3D.new()
		mi.name = k.capitalize()
		mi.mesh = _pecas[k]
		mi.material_override = mat
		mi.set_meta("modelo", "arm_funda")
		mi.scale = Vector3.ONE * BOLSA
		_bolsa.add_child(mi)
		if k == "pedra":
			_pedra = mi
	for i in N * 2:
		_peso.append(0.0 if i == 0 or i == N * 2 - 1 else (0.22 if i in [N - 1, N] else 1.0))
		_fio.append(PRENDE.length() * 2.0 * BOLSA if i == N - 1 else TIRA / (N - 1))
	_p.resize(N * 2)
	_por_reta(Vector3.ZERO, Vector3.UP, PRENDE.normalized())
	if mao == null:
		_desenhar(Vector3.ZERO)
	else:
		for n in [_tiras, _bolsa]:
			n.top_level = true
		_tiras.custom_aabb = AABB(Vector3.ONE * -1.4, Vector3.ONE * 2.8)


## O couro da funda e as duas peças, uma vez só.
static func _material() -> StandardMaterial3D:
	if _pecas.is_empty():
		var c := Node3D.new()
		var inteira := Tripo.objeto(c, "arm_funda", Vector3(0, 1, 0)).find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var m := inteira.material_override.duplicate() as StandardMaterial3D
		m.cull_mode = BaseMaterial3D.CULL_DISABLED  # sem a pedra, vê-se a bolsa por dentro
		m.emission_enabled = true
		m.emission = Color.BLACK
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.2
		_pecas["mat"] = m
		c.free()
		var n: Node = load(Tripo.RAIZ + "tripo/arm_funda_bolsa.glb").instantiate()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			_pecas[String(mi.name)] = mi.mesh
		n.free()
	return _pecas["mat"]


func _ready() -> void:
	if mao == null:
		return
	var n: Node = mao
	while n != null and not n is Skeleton3D:
		if n is BoneAttachment3D:
			_osso = -2
			_ate = Transform3D.IDENTITY
			var q: Node = mao
			while q != n:
				_ate = (q as Node3D).transform * _ate
				q = q.get_parent()
			_osso = (n.get_parent() as Skeleton3D).find_bone((n as BoneAttachment3D).bone_name)
		n = n.get_parent()
	_sk = n as Skeleton3D
	if _sk == null or _osso < 0:
		return
	_por_reta(_punho().origin, Vector3.DOWN, Vector3.RIGHT)
	_sk.skeleton_updated.connect(_andar)


func _exit_tree() -> void:
	if is_instance_valid(_sk) and _sk.skeleton_updated.is_connected(_andar):
		_sk.skeleton_updated.disconnect(_andar)


## O punho com a pose final do quadro (o nó dele só anda depois deste aviso).
func _punho() -> Transform3D:
	return _sk.global_transform * _sk.get_bone_global_pose(_osso) * _ate


func _por_reta(de: Vector3, d: Vector3, lado: Vector3) -> void:
	for i in N:
		var s := i / float(N - 1)
		_p[i] = de + d * TIRA * s - lado * PRENDE.length() * BOLSA * s
		_p[N * 2 - 1 - i] = de + d * TIRA * s + lado * PRENDE.length() * BOLSA * s
	_antes = _p.duplicate()
	_lado = lado


func _andar() -> void:
	if not is_visible_in_tree():
		_guia = 0.0
		return
	if _corpo == null:
		_corpo = _sk.get_node_or_null("Corpo")
	var dt: float = get_process_delta_time() * (_corpo.ap.speed_scale if _corpo != null and _corpo.ap != null else 1.0)
	var punho := _punho()
	var de := punho.origin
	if de.distance_to(_p[0]) > 1.2:
		_por_reta(de, Vector3.DOWN, _lado)  # nasceu ou foi levado para longe
	if dt > 0.0:
		_golpear(dt)
		_resto = minf(_resto + dt, 0.06)
		var n := int(_resto / PASSO)
		var vem := _p[0]
		for i in n:
			_resto -= PASSO
			_passo(vem.lerp(de, (i + 1.0) / n))
	_p[0] = de
	if _presa():
		_p[-1] = de
	_desenhar(de)


# ---------------------------------------------------------------- o giro

## O golpe de agora manda em quanto ela já rodou, se a pedra está na bolsa e se a segunda tira está na mão.
func _golpear(dt: float) -> void:
	_solto_t += dt
	var c = _corpo.coreo if _corpo != null else null
	var golpe: String = c.nome if c != null and GIROS.has(c.nome) else ""
	var segurando: bool = golpe != "" and _corpo.preparo >= 0.0 and not _corpo.em_golpe()
	if golpe == "":
		_golpe = ""
		_guia = move_toward(_guia, 0.0, dt * 5.0)
		_carregar(1.0, dt)
		return
	var g: Dictionary = GIROS[golpe]
	var f: Dictionary = Coreografia.feito(golpe)
	if segurando:
		if _golpe != golpe or _golpe_n != -1:
			angulo = -PI * 1.5
			_golpe = golpe
			_golpe_n = -1
		angulo += RODA * smoothstep(0.0, 0.5, _corpo.preparo) * dt
		_guia = move_toward(_guia, 1.0, dt * 5.0)
		_solto_t = 99.0
		_carregar(lerpf(1.0, GRANDE, smoothstep(0.1, 0.7, _corpo.preparo)), dt)
		return
	var t: float = c._t
	if _golpe != golpe or _golpe_n != _corpo.golpe_n:
		var rodando: bool = _golpe == golpe and _golpe_n == -1  # vinha rodando enquanto ele segurava
		_golpe = golpe
		_golpe_n = _corpo.golpe_n
		_t0 = t
		if not rodando:
			angulo = float(g["solta"]) - TAU * float(g["voltas"])
		_de = angulo
		_para = float(g["solta"])
		while _para < _de + (TAU * 0.6 if rodando else TAU * float(g["voltas"]) - 0.01):
			_para += TAU
		_solto_t = 99.0 if t < float(f["acerto"]) else _solto_t
	var acerto: float = f["acerto"]
	if t < acerto:
		# sai devagar e chega ao tiro no mais rápido
		var u := clampf((t - _t0) / maxf(acerto - _t0, 0.01), 0.0, 1.0)
		angulo = lerpf(_de, _para, pow(u, 1.45))
		_guia = move_toward(_guia, 1.0, dt * 16.0)
		_carregar(GRANDE if golpe.begins_with("pedra_rochedo") else 1.0, dt)
	else:
		if _solto_t > 90.0:
			_solto_t = 0.0
		# depois do tiro ela ainda passa pela frente, cada vez mais mole
		angulo += (_para - _de) * 1.45 / maxf(acerto - _t0, 0.05) * exp(-_solto_t * 9.0) * dt
		_guia = move_toward(_guia, 0.0, dt * 5.5)
		_carregar(1.0 if t > float(f.get("prox", 0.5)) else 0.0, dt)


func _carregar(quanto: float, dt: float) -> void:
	var tem := _pedra.scale.x / BOLSA
	_pedra.scale = Vector3.ONE * BOLSA * (0.001 if quanto <= 0.0 else move_toward(tem, quanto, dt * 6.0))
	_pedra.visible = quanto > 0.0


## A segunda tira está entre os dedos? Ela escapa no tiro e ele a pega de volta logo depois.
func _presa() -> bool:
	return _solto_t > 0.24


## Para onde a bolsa puxa com ela rodada em `a`, no mundo.
func _rumo(g: Dictionary, a: float) -> Vector3:
	return ((g["u"] as Vector3) * cos(a) + (g["v"] as Vector3) * sin(a)).normalized()


# ---------------------------------------------------------------- as tiras

func _passo(de: Vector3) -> void:
	var presa := _presa()
	_peso[-1] = 0.0 if presa else 1.0
	var freio := exp(-(FREIO if _solto_t < 0.24 or _solto_t > 0.8 else FREIO * 2.0) * PASSO)  # ele a recolhe com a mão firme
	for i in range(1, N * 2):
		if _peso[i] > 0.0:
			var v := (_p[i] - _antes[i]) * freio
			_antes[i] = _p[i]
			_p[i] += v.limit_length(0.3) + Vector3(0, -PESO * PASSO * PASSO, 0)
	_antes[0] = _p[0]
	_p[0] = de
	if presa:
		# volta à mão depressa, sem dar um pulo
		_antes[-1] = _p[-1]
		_p[-1] = de if _solto_t > 0.5 else _p[-1].lerp(de, 0.09)
	if _guia > 0.0 and GIROS.has(_golpe):
		var g: Dictionary = GIROS[_golpe]
		var b: Basis = (_corpo.modelo as Node3D).global_basis.orthonormalized()
		var puxa := 1.0 - pow(1.0 - _guia, 2.0)
		var lado := b * (_rumo(g, angulo - ATRASO + PI * 0.5))
		_lado = _lado.slerp(lado, 0.5).normalized() if _lado.dot(lado) > -0.9 else lado
		var q := de
		for i in range(1, N):
			var s := i / float(N - 1)
			q += b * _rumo(g, angulo - ATRASO * s) * _fio[0]
			var abre := _lado * PRENDE.length() * BOLSA * s
			_p[i] = _p[i].lerp(q - abre, puxa)
			if presa or i > N / 2:
				_p[N * 2 - 1 - i] = _p[N * 2 - 1 - i].lerp(q + abre, puxa)
	for k in FITAS:
		for i in N * 2 - 1:
			var d := _p[i + 1] - _p[i]
			var w := _peso[i] + _peso[i + 1]
			var l := d.length()
			if w <= 0.0 or l < 1e-5 or (l < _fio[i] and i != N - 1):
				continue
			d *= (l - _fio[i]) / (l * w)
			_p[i] += d * _peso[i]
			_p[i + 1] -= d * _peso[i + 1]
	if _guia < 0.4 and _corpo != null:
		_fora_do_corpo()


func _fora_do_corpo() -> void:
	var m: Node3D = _corpo.modelo
	var c := m.global_position
	for i in range(1, N * 2 - 1):
		var d := Vector2(_p[i].x - c.x, _p[i].z - c.z)
		var raio := CORPO + (0.07 if i in [N - 1, N] else 0.0)
		if d.length() < raio and _p[i].y < c.y + 1.45:
			d = d.normalized() * raio if d.length() > 0.01 else Vector2(raio, 0)
			_p[i].x = c.x + d.x
			_p[i].z = c.z + d.y
		_p[i].y = maxf(_p[i].y, c.y + (0.16 if i in [N - 1, N] else 0.02))


func _desenhar(de: Vector3) -> void:
	var boca := (_p[N - 1] + _p[N]) * 0.5
	var x := (_p[N] - _p[N - 1]).normalized()
	if x.length() < 0.5:
		x = _lado
	# a boca olha para a mão: o fundo da bolsa é o que vai na ponta
	var y := (_p[N - 2] + _p[mini(N + 1, N * 2 - 1)]) * 0.5 - boca
	y = (y - x * y.dot(x)).normalized()
	if y.length() < 0.5:
		y = x.cross(Vector3.FORWARD).normalized()
	var b := Basis(x, y, x.cross(y)) * Basis(Vector3.UP, atan2(PRENDE.z, PRENDE.x))
	var aqui := Transform3D(b, boca)
	if mao == null:
		_bolsa.transform = aqui
	else:
		_bolsa.global_transform = aqui
		_tiras.global_transform = Transform3D(Basis.IDENTITY, de)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in 2:
		var pts := PackedVector3Array()
		for i in N:
			pts.append(_p[i if k == 0 else N * 2 - 1 - i] - de)
		_tira(pts, x, v, n, uv, ix)
	_malha.clear_surfaces()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	_malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)


## Uma tira de couro por `pts`, chata, com a largura para `chata`; acaba num nó na bolsa.
static func _tira(pts: PackedVector3Array, chata: Vector3, v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array) -> void:
	var curva := PackedVector3Array()
	for i in pts.size() - 1:
		var a := pts[maxi(i - 1, 0)]
		var d := pts[mini(i + 2, pts.size() - 1)]
		for s in 2:
			curva.append(pts[i].cubic_interpolate(pts[i + 1], a, d, s * 0.5))
	curva.append(pts[-1])
	var ao_longo := 0.0
	for i in curva.size():
		var t := (curva[mini(i + 1, curva.size() - 1)] - curva[maxi(i - 1, 0)]).normalized()
		var x := chata.cross(t)
		x = x.normalized() if x.length() > 0.1 else t.cross(Vector3.UP).normalized()
		var z := x.cross(t)
		if i > 0:
			ao_longo += curva[i].distance_to(curva[i - 1])
		var no := 1.0 + 0.5 * float(i >= curva.size() - 2)
		var u := COURO.position.x + COURO.size.x * pingpong(ao_longo / COURO_M, 1.0)
		for l in LADOS + 1:
			var ang := TAU * l / LADOS
			var fora := x * cos(ang) * LARGA + z * sin(ang) * FINA
			v.append(curva[i] + fora * no)
			n.append((x * cos(ang) * FINA + z * sin(ang) * LARGA).normalized())
			uv.append(Vector2(u, COURO.position.y + COURO.size.y * pingpong(l * 2.0 / LADOS, 1.0)))
			if i > 0 and l > 0:
				var q := v.size() - 1
				ix.append_array([q, q - 1, q - LADOS - 1, q - 1, q - LADOS - 2, q - LADOS - 1])
