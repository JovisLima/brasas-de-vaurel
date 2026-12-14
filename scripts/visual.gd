## Visual estilizado de Vaurel: deixa os modelos CC0 com cara menos "low-poly de cor lisa".
## - acabamento fosco pictórico (luz Burley, rugosidade alta, especular baixo; números em
##   assets/arte/arte_fosca.tres, ver arte_fosca.gd) com uma borda clara fraca contra a luz (rim);
## - nas cores lisas, uma textura de pincelada feita aqui mesmo (ruído), projetada pelo mundo,
##   para a superfície ter variação de tom como se fosse pintada à mão;
## - contorno escuro fino nos personagens e monstros.
## Tudo é feito em código, sem arquivo de arte novo. A opção "Visual estilizado" desliga.
extends RefCounted

const ArteFosca = preload("res://scripts/arte_fosca.gd")

static var ligado := true
static var _pincel: Texture2D
static var _contorno: ShaderMaterial
static var _feitos := {}


## Textura cinza-clara de pinceladas (ruído celular + ruído suave), repetível.
static func pincel() -> Texture2D:
	if _pincel == null:
		var ruido := FastNoiseLite.new()
		ruido.noise_type = FastNoiseLite.TYPE_CELLULAR
		ruido.frequency = 0.035
		ruido.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
		ruido.fractal_type = FastNoiseLite.FRACTAL_FBM
		ruido.fractal_octaves = 2
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.noise = ruido
		# tons entre 80% e 100%: muda o tom sem sujar a cor
		var g := Gradient.new()
		g.set_color(0, Color(0.8, 0.79, 0.77))
		g.set_color(1, Color(1.0, 1.0, 1.0))
		t.color_ramp = g
		_pincel = t
	return _pincel


## Aplica o estilo num material (uma vez por material).
static func estilizar(m: Material, com_pincel: bool = true) -> void:
	if not ligado or not (m is StandardMaterial3D) or _feitos.has(m.get_instance_id()):
		return
	_feitos[m.get_instance_id()] = true
	var sm := m as StandardMaterial3D
	if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return
	# os pacotes CC0 vêm marcados como metal, o que escurecia as cores claras deles; sem metal
	# a cor fica clara demais, então escurece a cor na mão, com um pouco mais de saturação
	if sm.metallic > 0.5:
		var c := sm.albedo_color
		sm.albedo_color = Color.from_hsv(c.h, minf(c.s * 1.2, 1.0), c.v * 0.62, c.a)
	else:
		# baixa um pouco o tom (mais nas peles de personagem, que vêm bem claras)
		var k := 0.8 if sm.albedo_texture != null else 0.88
		sm.albedo_color = Color(sm.albedo_color.r * k, sm.albedo_color.g * k, sm.albedo_color.b * k, sm.albedo_color.a)
	# fosco: rugosidade alta, especular baixo, luz Burley (ArteFosca.foscar)
	var personagem := not com_pincel
	ArteFosca.foscar(sm, personagem)
	var cfg = ArteFosca.atual()
	if not cfg.difuso_burley:
		sm.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		sm.specular_mode = BaseMaterial3D.SPECULAR_TOON
	sm.rim_enabled = cfg.borda_clara > 0.0
	sm.rim = cfg.borda_clara
	sm.rim_tint = 0.7
	if com_pincel and sm.albedo_texture == null:
		sm.albedo_texture = pincel()
		sm.uv1_triplanar = true
		sm.uv1_world_triplanar = true
		sm.uv1_scale = Vector3.ONE * 0.22
		sm.uv1_triplanar_sharpness = 2.0


## Estiliza todos os materiais de um modelo (os do arquivo e os trocados por cima).
static func estilizar_no(n: Node, com_pincel: bool = true) -> void:
	if not ligado:
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.material_override != null:
			estilizar(mi.material_override, com_pincel)
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s)
				if mat != null:
					estilizar(mat, com_pincel)
				var sobre := mi.get_surface_override_material(s)
				if sobre != null:
					estilizar(sobre, com_pincel)
	for c in n.get_children():
		estilizar_no(c, com_pincel)


## Material de contorno: a malha "inflada" um pouco, só o lado de dentro, em marrom bem escuro.
static func contorno() -> ShaderMaterial:
	if _contorno == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;
// espessura em metros no mundo, qualquer que seja a escala do modelo
uniform float espessura = 0.022;
uniform vec4 cor : source_color = vec4(0.12, 0.07, 0.05, 1.0);
void vertex() {
	VERTEX += NORMAL * espessura / max(length(MODEL_MATRIX[0].xyz), 0.0001);
}
void fragment() {
	ALBEDO = cor.rgb;
}
"""
		_contorno = ShaderMaterial.new()
		_contorno.shader = sh
	return _contorno


const CONTORNO_LIGADO := false


## Põe o contorno num personagem ou monstro (um material só para todos, a espessura é em metros).
static func contornar(n: Node) -> void:
	# estilo pictórico: sem contorno de desenho animado (a função fica para quem quiser religar)
	if not ligado or not CONTORNO_LIGADO:
		return
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		var c := contorno()
		if mi.material_override != null:
			var base := mi.material_override as BaseMaterial3D
			if base != null and base.next_pass == null:
				base.next_pass = c
		elif mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var mat := mi.get_active_material(s)
				if mat is BaseMaterial3D:
					var copia := mat.duplicate() as BaseMaterial3D
					copia.next_pass = c
					mi.set_surface_override_material(s, copia)
	for f in n.get_children():
		contornar(f)
