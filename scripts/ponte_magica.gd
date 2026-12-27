## Ponte que o colosso conjura quando chega na beira do mar (pedido de 10/12): antes ele andava pelo fundo.
## Lajes enormes de pedra sobem da água uma a uma, da margem dele até a outra terra, com as frestas e as letras de sino
## acesas na cor dos golpes dele (`pal`). Ele atravessa por cima, cada pisada acende o chão, e do outro lado as lajes apagam e
## afundam na mesma ordem. Anfitrião e convidados montam cada um a sua, com as mesmas pontas (boss.gd).
## Só ele atravessa: a barreira do mar (main._montar_mar) segura os outros na linha d'água, e eles pisam no pedaço da calçada
## que fica na praia.
## Desenho: uma malha (gomo de tools/malhas_vfx.gd repetido num MultiMesh) e um shader opaco (vfx/ponte.gdshader); a espuma e
## a luz em volta são do próprio mar (mar.gdshader, ponte_*).
extends StaticBody3D

const Malhas = preload("res://scripts/vfx_malhas.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Cena = preload("res://scripts/vfx_golpes/base.gd").Cena
const ChaoScript = preload("res://scripts/chao.gd")
const RelevoScript = preload("res://scripts/relevo.gd")

const LARGURA := 10.0
const GOMO := 24.0          # m de cada cópia da malha (PONTE_GOMO em tools/malhas_vfx.gd)
const FILA := 3.0           # m de calçada que a colisão sobe de uma vez
const GROSSURA := 1.0       # da colisão
const VEL_SOBE := 7.5       # m/s com que a subida corre pela ponte
const VEL_DESCE := 7.0
const LEVA := 0.75          # s que cada laje demora para chegar
const NA_PRAIA := 6.0       # até quanto (m) a calçada entra na areia para começar rente ao chão, sem degrau
const DE_PE := -99.0

## Pontas do tampo no caminho dele, e a paleta (preencher antes do add_child).
var de := Vector3.ZERO
var ate := Vector3.ZERO
var pal := {}
## Segundos que ela já tem ao nascer: quem entra na partida no meio da travessia encontra a ponte pronta.
var idade := 0.0

var _mat: ShaderMaterial
var _comp := 0.0
var _agua := Vector2.ZERO   # de onde até onde há mar embaixo, em metros do começo
var _fundo := 2.6
var _fim := DE_PE           # s desde que começou a se desfazer
var _filas: Array[CollisionShape3D] = []
var _subiu := 0             # filas que já saíram da água
var _desceu := 0
var _passos := PackedVector4Array([Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO])
var _vapor: CPUParticles3D
var _beira := PackedVector3Array()  # por onde o vapor sai
var _em_cima: Array[WeakRef] = []   # materiais dos efeitos desenhados no tampo


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var rumo := (ate - de).normalized()
	var ini := de - rumo * _ate_a_areia(de, -rumo)
	var ponta := ate + rumo * _ate_a_areia(ate, rumo)
	_comp = ini.distance_to(ponta)
	look_at_from_position(ini, ponta, Vector3.UP)
	_fundo = maxf(ini.y, ponta.y) - RelevoScript.MAR_NIVEL + 0.9
	_agua = Vector2(0.0, _comp)
	while _agua.x < _comp and not _molhado(_agua.x):
		_agua.x += 0.5
	while _agua.y > _agua.x and not _molhado(_agua.y):
		_agua.y -= 0.5
	_montar_malha()
	_montar_colisao()
	_montar_vapor()
	Malhas.Efeitos.ponte = self
	_molhar()
	if idade == 0.0:
		Fx.play_colosso("sino_gongo", de, -4.0, 0.0, 0.55)
		Malhas.clarao(get_parent(), ini, 4.5, pal, {"dura": 1.1})


func _exit_tree() -> void:
	if Malhas.Efeitos.ponte == self:
		Malhas.Efeitos.ponte = null
		ChaoScript.material_mar().set_shader_parameter("ponte_medida", Vector4.ZERO)


## O ponto do meio do tampo a `u` m do começo.
func _em(u: float) -> Vector3:
	return global_transform * Vector3(0, 0, -u)


func _molhado(u: float) -> bool:
	return get_parent().altura(_em(u)) < RelevoScript.MAR_NIVEL + 0.1


## Quanto falta, de `p` para `rumo`, até a areia cobrir a calçada na largura toda (m).
func _ate_a_areia(p: Vector3, rumo: Vector3) -> float:
	var lado := Vector3(-rumo.z, 0.0, rumo.x) * LARGURA * 0.4
	var k := 0.0
	while k < NA_PRAIA:
		var q := p + rumo * k
		if [q, q + lado, q - lado].all(func(o: Vector3) -> bool: return get_parent().altura(o) > q.y + 0.05):
			break
		k += 0.5
	return k


func _montar_malha() -> void:
	# a cor do aviso dele no chão: é a que se lê de dia sem brilhar
	_mat = Malhas._mat("ponte", pal, {"cor_luz": pal["aviso"], "brilho": lerpf(0.85, 1.25, Malhas.claridade())})
	_mat.set_shader_parameter("pedra", ChaoScript.material().get_shader_parameter("t2"))
	_mat.set_shader_parameter("comp", _comp)
	_mat.set_shader_parameter("agua", _agua)
	_mat.set_shader_parameter("vel_sobe", VEL_SOBE)
	_mat.set_shader_parameter("vel_desce", VEL_DESCE)
	_mat.set_shader_parameter("leva", LEVA)
	_mat.set_shader_parameter("fundo", _fundo)
	_mat.set_shader_parameter("fim", _fim)
	_mat.set_shader_parameter("nivel", RelevoScript.MAR_NIVEL)
	_mat.set_shader_parameter("passos", _passos)
	_mat.set_shader_parameter("segue", 1.0)
	_mat.set_shader_parameter("t", idade)
	var n := ceili(_comp / GOMO)
	var mm := Malhas._multi(Malhas._malha("ponte"), n)
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, 0, -GOMO * i)))
		mm.set_instance_custom_data(i, Color(GOMO * i, 0, 0, 0))
	var mi := Malhas._no_multi(self, mm, _mat, AABB(Vector3(-8.0, -8.0, -GOMO * n - 2.0), Vector3(16.0, 12.0, GOMO * n + 4.0)))
	if not C.baixa():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Uma caixa por fila, que sobe com as lajes dela: o corpo nunca é escalado (escala desigual em StaticBody3D quebra a física).
func _montar_colisao() -> void:
	var forma := BoxShape3D.new()
	forma.size = Vector3(LARGURA, GROSSURA, FILA)
	for i in ceili(_comp / FILA):
		var cs := CollisionShape3D.new()
		cs.shape = forma
		cs.disabled = true
		add_child(cs)
		_filas.append(cs)
	_andar_filas()


func _andar_filas() -> void:
	for i in _filas.size():
		var u := (i + 0.5) * FILA
		var k := 1.0 - clampf((idade - u / VEL_SOBE - 0.2) / LEVA, 0.0, 1.0)
		var f := maxf(_fim - u / VEL_DESCE - 0.45, 0.0)
		var y := -_fundo * k * k * k - 0.5 * f - 2.2 * f * f
		_filas[i].position = Vector3(0, y - GROSSURA * 0.5, -u)
		_filas[i].disabled = k >= 1.0 or y < -_fundo


func _montar_vapor() -> void:
	_vapor = C.emissor(self, "brasa", false, 3.4, C.n(26), 3.0)
	_vapor.mesh = Malhas.tufo(3.4)
	_vapor.anim_speed_min = 1.0
	_vapor.anim_speed_max = 1.0
	_vapor.one_shot = false
	_vapor.explosiveness = 0.0
	_vapor.local_coords = false
	_vapor.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	_vapor.spread = 35.0
	_vapor.gravity = Vector3(0, 0.2, 0)
	_vapor.initial_velocity_min = 0.3
	_vapor.initial_velocity_max = 0.9
	_vapor.scale_amount_curve = C.curva(0.5, 1.6)
	_vapor.color_ramp = C.rampa(0.3, true)
	var cor: Color = Color(0.8, 0.82, 0.8).lerp(pal["fumaca"], 0.3)
	_vapor.color_initial_ramp = C.sorteio([cor, cor.lerp(pal["aviso"], 0.3)], [0.65, 0.35])


## A faixa de mar em volta da ponte: espuma, água branca onde as lajes saem e a luz das letras.
func _molhar() -> void:
	if Malhas.Efeitos.ponte != self:
		return
	var m := ChaoScript.material_mar()
	var frente := -global_basis.z
	m.set_shader_parameter("ponte_onde", Vector4(global_position.x, global_position.z, frente.x, frente.z))
	m.set_shader_parameter("ponte_medida", Vector4(_comp, LARGURA * 0.5, clampf((idade - 0.2) * VEL_SOBE, 0.0, _comp), clampf((_fim - 0.8) * VEL_DESCE, 0.0, _comp)))
	m.set_shader_parameter("ponte_cor", pal["aviso"])


func _process(delta: float) -> void:
	idade += delta
	_mat.set_shader_parameter("t", idade)
	var desfaz := _fim > DE_PE
	if desfaz:
		_fim += delta
		_mat.set_shader_parameter("fim", _fim)
		if _fim > _comp / VEL_DESCE + 2.0:
			queue_free()
			return
	if desfaz or _subiu < _filas.size() or idade < _comp / VEL_SOBE + LEVA + 1.0:
		_andar_filas()
		_molhar()
	while _subiu < _filas.size() and idade > _subiu * FILA / VEL_SOBE + 0.15:
		_fila_mexe(_subiu, true)
		_subiu += 1
	while _desceu < _filas.size() and _fim > _desceu * FILA / VEL_DESCE + 0.45:
		_fila_mexe(_desceu, false)
		_desceu += 1
		# as poças e marcas que ainda estão nela vão junto, em vez de ficar no ar
		_em_cima = _em_cima.filter(func(r: WeakRef) -> bool: return r.get_ref() != null)
		for r in _em_cima:
			_dizer_o_tampo(r.get_ref())


## Uma fila sai da água (ou volta para ela): espirro dos lados, pedra raspando e um tremor leve para quem está perto.
func _fila_mexe(i: int, sobe: bool) -> void:
	var u := (i + 0.5) * FILA
	var meio := _em(u)
	var no_mar := u > _agua.x and u < _agua.y
	if sobe and no_mar:
		for k in 6:
			_beira.append(to_local(_na_agua(meio, 1.0 if k % 2 == 0 else -1.0) + Vector3(0, 0.3, 0)))
		_vapor.emission_points = _beira
		_vapor.emitting = true
	if sobe and idade > u / VEL_SOBE + 1.0:
		return  # quem entrou no meio da travessia já encontra a fila de pé
	if i % 3 == 0:
		Fx.play_colosso("eco_rocha" if sobe else "pedra", meio, -9.0 if sobe else -7.0, 0.12, 0.8 if sobe else 0.55)
		Cena.treme_em(get_parent(), meio, 0.12, 26.0)
	if not no_mar:
		return
	if i % 3 == 1:
		Fx.play_colosso("agua_jorro" if sobe else "agua_onda", meio, -11.0, 0.12, 1.1)
	var agua := {"cor": Color(0.86, 0.85, 0.78), "escura": Color(0.31, 0.5, 0.52), "calor": 0.0, "duplo": false, "pontas": "lasca", "petalas": 1.0, "boca": 0.55, "curva": 1.0}
	for k in 1 if C.baixa() else 2:
		var p := _na_agua(meio, 1.0 if (i + k) % 2 == 0 else -1.0)
		var r := randf_range(1.2, 1.7)
		Malhas.jato(get_parent(), p, r, r * randf_range(1.6, 2.0), pal, agua.merged({"dura": randf_range(0.75, 1.0)}))
		if k == 0:
			Malhas.poeira(get_parent(), p, 1.0, pal, agua.merged({"qtd": 6, "tam": 1.7, "de": 0.5, "anda": 0.9, "sobe": 1.9, "dura": 1.1, "alfa": 0.75}))


## Um ponto na linha d'água, encostado na ponte, do lado `s` (1 ou -1) da fila de centro `meio`.
func _na_agua(meio: Vector3, s: float) -> Vector3:
	var p := meio + global_basis.x * s * (LARGURA * 0.5 + 0.3) + global_basis.z * randf_range(-1.4, 1.4)
	return Vector3(p.x, RelevoScript.MAR_NIVEL + 0.02, p.z)


## De onde até onde (m do começo) o tampo está no lugar agora.
func _de_pe() -> Vector2:
	return Vector2(clampf(_fim * VEL_DESCE, 0.0, _comp), clampf((idade - LEVA) * VEL_SOBE, 0.0, _comp))


## A altura do tampo em `p`, ou -INF fora dele (Efeitos.altura_chao).
func altura_em(p: Vector3) -> float:
	var frente := -global_basis.z
	var plano := Vector2(frente.x, frente.z)
	var q := Vector2(p.x - global_position.x, p.z - global_position.z)
	var u := q.dot(plano) / plano.length_squared()
	var faixa := _de_pe()
	if u < faixa.x or u > faixa.y or absf(q.cross(plano)) > LARGURA * 0.5 * plano.length():
		return -INF
	return global_position.y + frente.y * u


## O mesmo, para o material de um efeito que acompanha o chão (chao_em, em vfx/comum.gdshaderinc).
func por_no_chao(m: ShaderMaterial) -> void:
	_em_cima.append(weakref(m))
	_dizer_o_tampo(m)


func _dizer_o_tampo(m: ShaderMaterial) -> void:
	var frente := -global_basis.z
	var plano := Vector2(frente.x, frente.z)
	var faixa := _de_pe()
	var p := _em(faixa.x)
	m.set_shader_parameter("ponte_de", Vector4(p.x, p.y, p.z, maxf(0.0, faixa.y - faixa.x) * plano.length()))
	m.set_shader_parameter("ponte_rumo", Vector4(frente.x / plano.length(), frente.z / plano.length(), frente.y / plano.length(), LARGURA * 0.5))


## O pé do colosso em `p` (rastros.gd): as letras em volta acendem e uma onda de luz corre pelas frestas.
func pisada(p: Vector3, forca: float = 1.0) -> void:
	var q := to_local(p)
	_passos.remove_at(0)
	_passos.append(Vector4(q.x, -q.z, idade, forca))
	_mat.set_shader_parameter("passos", _passos)


## Ele passou (ou morreu, e o corpo ainda fica `espera` s em cima): as lajes apagam e afundam, da primeira à última.
func desfazer(espera: float = 0.0) -> void:
	if _fim > DE_PE:
		return
	_fim = -0.8 - espera
	_vapor.emitting = false
