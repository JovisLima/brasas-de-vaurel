## A roupa cuja barra se mexe ao vivo: casaco, saia, abas e capa dos trajes atrasam na corrida, abrem no giro, assentam
## quando o personagem para e vão com o vento.
##
## A malha já anda com o corpo pelos ossos; aqui entra só o que o pano faz a mais. Poucos pontos (as grades que
## tools/costurar_roupas.py deixa na malha, em `balanco`) pendem uns dos outros como um pêndulo e nunca entram do lugar
## que os ossos dão a eles, que já está fora das pernas. O desvio de cada um vai numa textura pequena, e o shader do
## próprio material, com um pedaço a mais, soma isso aos vértices (pano_vivo.gdshaderinc).
##
## É só visual: cada jogador calcula na própria tela, nada passa pela rede. A conta do pano fica em `_passo(dt)`; fora da
## tela ela para, e volta da pose em que estava; no fundo da tela (Vista.longe) ela conta em menos quadros.
extends MeshInstance3D

const Vista = preload("res://scripts/vista.gd")
const Costas = preload("res://scripts/costas.gd")

## Jeito do pano (couro e lã grossa).
static var jeito := {
	"pende": 46.0,  # o quanto cada pedaço volta para debaixo do de cima (1/s²)
	"assenta": 7.0,  # e para o caimento da roupa
	"arrasto": 0.21,  # vento de frente (1/m)
	"parado": 1.6,  # ar parado (1/s): o balanço acaba sozinho
	"vizinhos": 0.22,  # quanto uma coluna leva a do lado, a cada 1/90 s
	"vento": 0.6,
	"ondula": 0.7,  # as ondas que correm pelo pano com o vento
	"peso": 7.0,  # quando o corpo deita ou rola, o pano cai para o chão
	"abre": 0.62,  # até onde se afasta do caimento (parte do comprimento)
}
const SALTO := 1.5  # em metros num quadro: foi levado para outro lugar, e não correu
const DEPRESSA := 8.0  # m/s em relação ao corpo: mais que isto a ponta estalava como chicote na parada brusca
const LARGURA := 12  # da textura dos desvios: a maior grade
const POR_FORA := 0.03  # da capa ao casaco (m)
const DAS_COSTAS := 0.012  # e das costas, nunca menos que isto
const ARMA_NAS_COSTAS := 0.02  # a capa debaixo de uma arma guardada só mexe isto, até onde a arma chega (m)

var _sk: Skeleton3D
var _grades: Array[Dictionary] = []
var _ossos := PackedInt32Array()  # os do esqueleto que movem as grades
var _prende: Array[Transform3D] = []  # e o repouso de cada um na malha
var _imagem: Image
var _textura: ImageTexture
var _vestido := false
var _dt := 0.0
var _quer := false
var _comecou := false
var _pulou := false
var _antes := Vector3.ZERO
var _tempo := 0.0
var _onda := 0.0  # a fase das ondas: corre com o vento que o corpo sente
var _arma_ate := 0.0
var _com_arma := false
static var _codigos := {}


## Prepara a roupa já vestida em `sk`. Sem grades, ou sem tela, ela só anda com o corpo.
func preparar(sk: Skeleton3D) -> void:
	_sk = sk
	set_process(false)
	if not mesh.has_meta("balanco") or DisplayServer.get_name() == "headless":
		return
	var de_quem := {}
	var linhas := 0
	for g: Dictionary in mesh.get_meta("balanco"):
		var ossos := PackedInt32Array()
		for b in g["ossos"]:
			if not de_quem.has(b):
				de_quem[b] = _ossos.size()
				var o := sk.find_bone(skin.get_bind_name(b)) if skin.get_bind_name(b) != &"" else skin.get_bind_bone(b)
				_ossos.append(o)
				_prende.append(skin.get_bind_pose(b))
			ossos.append(de_quem[b])
		var n: int = g["pontos"].size()
		var zeros := PackedVector3Array()
		zeros.resize(n)
		_grades.append({"n": n, "colunas": g["colunas"], "volta": g["volta"], "linha": g["linha"], "pontos": g["pontos"], "ossos": ossos, "pesos": g["pesos"],
				"lugar": zeros, "vel": zeros.duplicate(), "desvio": zeros.duplicate(), "alvo": zeros.duplicate()})
		linhas = maxi(linhas, int(g["linha"]) + n / int(g["colunas"]) - 1)
	for g in _grades.slice(1):  # o ponto da saia embaixo de cada um da capa
		var perto := PackedInt32Array()
		var saia: PackedVector3Array = _grades[0]["pontos"]
		for p in g["pontos"]:
			var melhor := 0
			for i in saia.size():
				if saia[i].distance_squared_to(p) < saia[melhor].distance_squared_to(p):
					melhor = i
			perto.append(melhor)
		g["embaixo"] = perto
	_imagem = Image.create_empty(LARGURA, linhas, false, Image.FORMAT_RGBAF)
	_textura = ImageTexture.create_from_image(_imagem)
	extra_cull_margin = 0.6
	sk.skeleton_updated.connect(_pose_pronta)
	set_process(true)


## O material `m` (do traje) com o balanço: os mesmos valores, no shader do pano.
static func _do_pano(m: StandardMaterial3D, textura: Texture2D) -> ShaderMaterial:
	var r := ShaderMaterial.new()
	r.shader = load("res://scripts/pano_vivo.gdshader")
	r.set_shader_parameter("pintura", m.albedo_texture)
	r.set_shader_parameter("cor", m.albedo_color)
	r.set_shader_parameter("rugosidade", m.roughness)
	r.set_shader_parameter("especular", m.metallic_specular)
	r.set_shader_parameter("beira", m.rim if m.rim_enabled else 0.0)
	if m.emission_enabled:
		r.set_shader_parameter("brilho", m.emission_texture)
		r.set_shader_parameter("luz", m.emission_energy_multiplier)
	r.set_shader_parameter("pano_desvios", textura)
	r.next_pass = m.next_pass
	return r


## O mesmo shader de `m`, com o desvio no vértice.
static func _com_balanco(m: ShaderMaterial, textura: Texture2D) -> ShaderMaterial:
	if not _codigos.has(m.shader):
		var novo := Shader.new()
		novo.code = _enxertar(m.shader.code)
		_codigos[m.shader] = novo
	m.shader = _codigos[m.shader]
	m.set_shader_parameter("pano_desvios", textura)
	return m


static func _enxertar(codigo: String) -> String:
	var i := codigo.find("void fragment()")
	return codigo.substr(0, i) + "#include \"res://scripts/pano_vivo.gdshaderinc\"\nvoid vertex() {\n\tpano_balanca(CUSTOM0, VERTEX, NORMAL);\n}\n" + codigo.substr(i)


## Troca os materiais no primeiro quadro, depois que quem veste já acertou as cores deles.
func _vestir_materiais() -> void:
	for s in mesh.get_surface_count():
		var m := get_active_material(s) as StandardMaterial3D
		if m != null and mesh.surface_get_format(s) & Mesh.ARRAY_FORMAT_CUSTOM0 != 0:
			set_surface_override_material(s, _do_pano(m, _textura))
	_vestido = true


## Silhueta da cor `cor` onde algo tampa o jogador (Util.realcar chama no lugar da comum, que não anda com o pano).
func silhueta(cor: Color) -> void:
	material_overlay = null
	if cor.a <= 0.0:
		return
	var x := ShaderMaterial.new()
	x.shader = load("res://scripts/silhueta.gdshader")
	x.set_shader_parameter("cor", cor)
	x.render_priority = 1
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/silhueta_marca.gdshader")
	if _textura != null:
		_com_balanco(x, _textura)
		_com_balanco(m, _textura)
	m.next_pass = x
	material_overlay = m


func _process(delta: float) -> void:
	if not _vestido:
		_vestir_materiais()
	_dt += delta
	_quer = true
	# a pose final só existe depois dos ajustes do esqueleto (skeleton_updated); boneco parado anda no fim do quadro
	_fim_do_quadro.call_deferred(2)


func _fim_do_quadro(falta: int) -> void:
	if falta > 0:
		_fim_do_quadro.call_deferred(falta - 1)
	elif _quer:
		_pose_pronta()


func _pose_pronta() -> void:
	if not _quer:
		return
	_quer = false
	var simples := Vista.longe(self) if _comecou and is_inside_tree() else 0.0
	if simples >= 1.0 and not _pulou and _dt + get_process_delta_time() <= Vista.ESPERA_MAX:
		_pulou = true  # no fundo da tela, um quadro sim, um não: este se soma ao seguinte
		return
	_pulou = false
	var dt := minf(_dt, 0.05)
	_dt = 0.0
	if dt > 0.0 and is_inside_tree() and is_visible_in_tree() and Vista.ve(self, 1.5):
		_passo(dt, simples)
	else:
		_comecou = false  # ao voltar, segue da pose em que parou


## Onde os ossos põem cada ponto agora, no mundo.
func _alvos() -> void:
	var t := global_transform
	var poses: Array[Transform3D] = []
	for i in _ossos.size():
		poses.append(t * _sk.get_bone_global_pose(_ossos[i]) * _prende[i])
	for g in _grades:
		var pontos: PackedVector3Array = g["pontos"]
		var ossos: PackedInt32Array = g["ossos"]
		var pesos: PackedFloat32Array = g["pesos"]
		var alvo := PackedVector3Array()
		alvo.resize(g["n"])
		for i in pontos.size():
			var p := Vector3.ZERO
			var x := pontos[i]
			for k in range(i * 4, i * 4 + 4):
				if pesos[k] > 0.0:
					p += (poses[ossos[k]] * x) * pesos[k]
			alvo[i] = p
		g["alvo"] = alvo


## Anda o pano `dt` segundos: a conta inteira passa por aqui. `simples` (Vista.longe): 1 = no fundo da tela, menos passos.
func _passo(dt: float, simples := 0.0) -> void:
	_alvos()
	var base := global_basis.orthonormalized()
	var volta := global_basis.inverse()
	var aqui := global_position
	var recomeca := not _comecou or aqui.distance_to(_antes) > SALTO
	var anda := Vector3.ZERO if recomeca else (aqui - _antes) / dt
	_antes = aqui
	_comecou = true
	_tempo += dt
	_arma_ate -= dt
	if _arma_ate <= 0.0:
		_arma_ate = 0.4
		var costas = _sk.get_node_or_null(Costas.NOME)
		_com_arma = costas != null and not costas.guardadas().is_empty()
	var n := clampi(ceili(dt * lerpf(50.0, 30.0, simples) - 0.01), 1, 3)
	var h := dt / n
	# o mesmo vento das árvores (fosco_corpo.gdshaderinc)
	var sopro := 0.6 + 0.4 * sin(_tempo * 0.35 + aqui.x * 0.02 + aqui.z * 0.015)
	var vento := Vector3(0.8, 0.0, 0.6) * float(jeito["vento"]) * sopro
	_onda = fmod(_onda + dt * (3.0 + (vento - anda).length() * 1.3), TAU)
	var pende: float = jeito["pende"]
	var assenta: float = jeito["assenta"]
	var arrasto: float = jeito["arrasto"]
	var parado: float = jeito["parado"]
	var ondula: float = jeito["ondula"]
	var vizinhos := 1.0 - pow(1.0 - float(jeito["vizinhos"]), h * 90.0)
	var abre: float = jeito["abre"]
	# para cima, no corpo: do primeiro anel da saia para o segundo
	var saia := _grades[0]
	var meio := _meio(saia, 0)
	var cima := (meio - _meio(saia, 1)).normalized()
	var peso := (Vector3.DOWN + cima) * float(jeito["peso"])
	for g in _grades:
		var alvo: PackedVector3Array = g["alvo"]
		var lugar: PackedVector3Array = g["lugar"]
		var vel: PackedVector3Array = g["vel"]
		var desvio: PackedVector3Array = g["desvio"]
		var nc: int = g["colunas"]
		var total: int = g["n"]
		var roda: bool = g["volta"]
		if recomeca:
			for i in total:
				lugar[i] = alvo[i] + base * desvio[i]
				vel[i] = Vector3.ZERO
			g["antes"] = alvo
		for i in nc:  # a de cima vai presa no corpo
			lugar[i] = alvo[i]
		var antes: PackedVector3Array = g["antes"]
		# para fora do corpo em cada ponto: do meio do anel, e mais para trás na capa
		var tras := Vector3.ZERO if roda else (alvo[nc / 2] - meio).slide(cima).normalized() * 2.0
		var fora := PackedVector3Array()
		fora.resize(total)
		for i in total:
			fora[i] = ((alvo[i] - meio).slide(cima).normalized() + tras).normalized()
		for passo in n:
			var f1 := float(passo + 1) / n
			for i in range(nc, total):
				var j := i - nc
				var a := antes[i].lerp(alvo[i], f1)
				var solto := a - antes[j].lerp(alvo[j], f1)  # do ponto de cima a este, no caimento
				var pc := a - solto if j < nc else lugar[j]
				var comp := solto.length()
				var p := lugar[i]
				var v := vel[i]
				var u := vento - v
				var forca := u.length()
				var onda := sin(_onda + (i % nc) * 1.9 - (i / nc) * 1.4) * ondula * forca
				v += ((pc + solto - p) * pende + (a - p) * assenta + u * (arrasto * forca + parado) + fora[i] * onda + peso) * h
				var q := p + v * h
				# o comprimento do pano não muda
				var d := q - pc
				q = pc + d * (comp / maxf(d.length(), 0.001))
				# nunca para dentro do caimento, que já está fora das pernas
				var e := q - a
				e -= fora[i] * minf(e.dot(fora[i]), 0.0)
				q = a + e.limit_length(abre * comp * (i / nc))
				vel[i] = (q - p) / h
				lugar[i] = q
			# as colunas se levam: sem isto o pano vira tiras
			for l in range(nc, total, nc):
				var e := PackedVector3Array()
				for c in nc:
					e.append(lugar[l + c] - antes[l + c].lerp(alvo[l + c], f1))
				for c in nc:
					var ea := e[(c + nc - 1) % nc] if roda or c > 0 else e[c]
					var eb := e[(c + 1) % nc] if roda or c < nc - 1 else e[c]
					lugar[l + c] += ((ea + eb) * 0.5 - e[c]) * vizinhos
		var para_a_malha := volta * base
		var para_o_corpo := base.inverse()
		for i in range(nc, total):
			if g.has("embaixo"):
				# a capa fica quieta debaixo de uma arma guardada, e por fora do casaco e da perna que ele traz
				var ate := INF
				if _com_arma:
					ate = ARMA_NAS_COSTAS + maxf(float(i / nc) / (total / nc - 1) - 0.6, 0.0) * 0.4
				var longe := (lugar[i] - alvo[i]).dot(fora[i])
				lugar[i] += fora[i] * (clampf(longe, DAS_COSTAS, ate) - longe)
				var casaco := (saia["lugar"] as PackedVector3Array)[g["embaixo"][i]]
				if (saia["pontos"] as PackedVector3Array)[0].y > (g["pontos"] as PackedVector3Array)[i].y:
					lugar[i] += fora[i] * maxf((casaco - lugar[i]).dot(fora[i]) + POR_FORA, 0.0)
			var novo := para_o_corpo * (lugar[i] - alvo[i])
			desvio[i] += (novo - desvio[i]).limit_length(DEPRESSA * dt)
			lugar[i] = alvo[i] + base * desvio[i]
			var leva := (alvo[i] - antes[i]) / dt
			vel[i] = leva + (vel[i] - leva).limit_length(DEPRESSA)
			var d := para_a_malha * desvio[i]
			_imagem.set_pixel(i % nc, int(g["linha"]) + i / nc - 1, Color(d.x, d.y, d.z))
		g["antes"] = alvo
		g["lugar"] = lugar
		g["vel"] = vel
		g["desvio"] = desvio
	_textura.update(_imagem)


## O meio de um anel da grade.
static func _meio(g: Dictionary, anel: int) -> Vector3:
	var nc: int = g["colunas"]
	var alvo: PackedVector3Array = g["alvo"]
	var r := Vector3.ZERO
	for i in range(anel * nc, (anel + 1) * nc):
		r += alvo[i]
	return r / nc
