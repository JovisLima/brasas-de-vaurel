## Texturas pintadas dos efeitos (assets/efeitos/fx_*.png, geradas pelo usuário numa IA de imagem) e o chão em que eles se
## desenham: altura do relevo (ou da ponte do colosso) e a grade que o acompanha. As figuras prontas soltas no ar e no chão que
## moravam aqui deram lugar às peças de vfx_malhas.gd, vfx_cortes.gd e vfx_mundo/.
## As texturas brancas são "tingíveis": a cor vem de quem chama. Tudo aqui é só visual: não mexe em vida nem em dano.
extends RefCounted

const DIR := "res://assets/efeitos/fx_"

static var _cache := {}


static func tex(nome: String) -> Texture2D:
	if not _cache.has(nome):
		var caminho := DIR + nome + ".png"
		_cache[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _cache[nome]


## Material sem luz, com transparência. `aditivo` soma a cor (brilhos); `bb` é o modo de billboard.
static func material(nome: String, cor: Color, aditivo: bool = false, bb: int = BaseMaterial3D.BILLBOARD_ENABLED) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	m.albedo_texture = tex(nome)
	m.albedo_color = cor
	m.billboard_mode = bb
	m.billboard_keep_scale = true
	if aditivo:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


## Quem sabe a altura do chão (main.altura), subindo a partir de `raiz`.
static func _terreno(raiz: Node) -> Node:
	var n := raiz
	while n != null:
		if n.has_method("altura") and "relevo" in n:
			return n
		n = n.get_parent()
	return null


## A ponte do colosso que está de pé (ponte_magica.gd se põe aqui): em cima dela, o chão dos efeitos e dos avisos é o tampo.
static var ponte: Node3D


## Altura do chão para desenhar em `p`: o relevo ou, se for mais alto, o tampo da ponte.
static func altura_chao(terreno: Node, p: Vector3) -> float:
	var h := float(terreno.altura(p))
	return h if ponte == null else maxf(h, ponte.altura_em(p))


## O mesmo sem mergulhar: no mar e nos lagos, a superfície da água.
static func superficie(terreno: Node, p: Vector3) -> float:
	p.y = altura_chao(terreno, p)
	var natureza = terreno.get("natureza")
	return p.y if natureza == null else maxf(p.y, natureza.nivel_da_agua(p))


## Grade quadrada de lado 2·raio que segue o chão. Devolve [malha, altura da base]; a malha fica em
## coordenadas relativas a (pos.x, base, pos.z). Fora do relevo (ou em cima de construção) fica plana.
static func malha_chao(raiz: Node, pos: Vector3, raio: float) -> Array:
	var t := _terreno(raiz)
	var base := pos.y
	var segue := false
	if t != null:
		var h0 := altura_chao(t, pos)
		segue = absf(pos.y - h0) < 1.2
		if segue:
			base = h0
	var n := clampi(ceili(raio * 2.0 / 0.6), 4, 40) if segue else 1  # gomos maiores afundam nas dobras do relevo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var u := float(i) / n
			var v := float(j) / n
			var x := (u - 0.5) * 2.0 * raio
			var z := (v - 0.5) * 2.0 * raio
			var y := 0.12
			if segue:
				y += altura_chao(t, Vector3(pos.x + x, 0, pos.z + z)) - base
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x, y, z))
	for j in n:
		for i in n:
			var k := j * (n + 1) + i
			st.add_index(k)
			st.add_index(k + 1)
			st.add_index(k + n + 1)
			st.add_index(k + 1)
			st.add_index(k + n + 2)
			st.add_index(k + n + 1)
	return [st.commit(), base]
