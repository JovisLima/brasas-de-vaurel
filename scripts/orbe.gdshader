// A bolha de luz das orbes (scripts/orbe_vfx.gd), no estilo do vídeo de referência: halo macio na cor, contorno
// fino e torto que acende em pedaços, raiozinhos curtos em volta do símbolo e losangos de luz subindo. Tudo num
// quadro só virado para a câmera, desenhado na frente do símbolo. Medida: a bolha tem raio 1 no quadro.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform sampler2D prof : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D energia : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(0.1, 0.7, 1.0);
uniform vec3 cor_clara : source_color = vec3(0.8, 1.0, 1.0);
uniform vec3 cor_funda : source_color = vec3(0.01, 0.06, 0.12);
uniform float raio = 0.3;       // metros
uniform float magia = 1.0;      // 0 = coisa comum (bolha discreta), 1 = coisa mágica
uniform float raios = 0.5;      // raiozinhos
instance uniform float fase = 0.0;
instance uniform float estouro = 0.0;   // 0 = inteira; sobe a 1 quando alguém pega

const float QUADRO = 1.9;   // metade do quadro, em raios

varying vec2 q;
varying float atras;   // o que está mais longe da câmera que isto (metros) não é o símbolo

float sorte(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void vertex() {
	float t = TIME + fase * 40.0;
	float esc = length(MODEL_MATRIX[1].xyz) * raio;
	vec3 centro = MODEL_MATRIX[3].xyz + vec3(0.0, sin(t * 2.2) * 0.22 * esc, 0.0);
	q = VERTEX.xy * QUADRO * 2.0;
	atras = -(VIEW_MATRIX * vec4(centro, 1.0)).z + esc * 0.75;
	vec3 m = centro + (INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y) * esc;
	// na frente do símbolo e longe do chão
	m += normalize(CAMERA_POSITION_WORLD - centro) * esc * 1.15;
	VERTEX = (VIEW_MATRIX * vec4(m, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float t = TIME + fase * 40.0;
	float px = fwidth(q.x);
	float r = length(q);
	float a = atan(q.y, q.x) / TAU;
	float some = 1.0 - smoothstep(0.35, 1.0, estouro);
	float beirada = smoothstep(QUADRO, QUADRO - 0.4, r);  // nada chega aceso na beira do quadro

	// onde o símbolo aparece, o halo fica atrás dele
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(prof, SCREEN_UV, 0.0).x, 1.0);
	float vidro_livre = smoothstep(-0.02, 0.04, -v.z / v.w - atras);

	// contorno: raio torto por ondas largas e lentas; um fio quase apagado que acende e engrossa em três ou quatro pedaços
	float abre = 1.0 + 0.75 * estouro * (2.0 - estouro);
	float torto = sin(TAU * (a * 2.0 + t * 0.11)) * 0.035 + sin(TAU * (a * 3.0 - t * 0.17) + 1.3) * 0.03 + sin(TAU * (a * 5.0 + t * 0.23) + 4.0) * 0.015;
	float n2 = textureLod(energia, vec2(a * 2.0 - t * 0.13 + fase * 3.0, 0.68 - t * 0.04), 4.0).r;
	float n3 = textureLod(energia, vec2(a * 3.0 + t * 0.3, 0.3 + t * 0.1 + fase), 2.0).r;
	float beira = abre * (0.97 + torto + (n3 - 0.5) * 0.07);
	float aceso = smoothstep(0.48, 0.74, n2 + estouro * 0.2);
	float grosso = mix(0.02, 0.07, aceso * aceso) * (1.0 - 0.6 * estouro);
	float d = abs(r - beira);
	float linha = smoothstep(grosso + px, grosso * 0.3, d) * min(1.0, grosso * 2.4 / px + 0.15);
	float clarao = exp(-d * mix(12.0, 7.0, aceso)) * mix(0.06, 0.55, aceso) * mix(0.55, 1.0, magia) * beirada;

	// dentro: cor no meio e vidro escuro na beira; fora: halo que morre logo
	float dentro = smoothstep(beira, beira - 0.12, r);
	float vidro = dentro * smoothstep(0.3, 1.0, r / beira) * vidro_livre;
	float halo = exp(-r * r * 1.9) * smoothstep(QUADRO, 1.0, r) * mix(0.14, 1.0, vidro_livre);

	vec3 c = cor * halo * mix(0.28, 0.6, magia);
	float cobre = halo * mix(0.2, 0.42, magia) + vidro * 0.34;
	c += cor * vidro * 0.10;
	c += mix(cor, cor_clara, 0.15 + 0.6 * aceso) * linha * mix(0.45, mix(0.95, 1.3, magia), aceso);
	c += cor * clarao;
	cobre += linha * mix(0.4, 0.7, aceso) + clarao * 0.35;

	// raiozinhos: trocam de lugar algumas vezes por segundo
	if (raios > 0.0) {
		for (int i = 0; i < 2; i++) {
			float passo = floor(t * (5.0 + float(i) * 2.0) + float(i) * 0.5);
			float s = sorte(passo + float(i) * 31.0 + fase * 7.0);
			float g = s * TAU;
			vec2 onde = vec2(cos(g), sin(g)) * (0.42 + 0.35 * sorte(passo * 1.7 + 3.0));
			vec2 u = mat2(vec2(cos(g * 3.0), sin(g * 3.0)), vec2(-sin(g * 3.0), cos(g * 3.0))) * (q - onde);
			float b = textureLod(energia, u * 0.17 + vec2(s, s * 3.7), 1.0).b;
			float fio = smoothstep(0.34, 0.75, b) * smoothstep(0.62, 0.15, length(u)) * step(0.35, sorte(passo * 2.3 + 9.0));
			fio *= raios * some;
			c += mix(cor, cor_clara, fio) * fio * 1.5;
			cobre += fio * 0.55;
		}
	}

	// losangos de luz que sobem, piscam e somem
	int quantos = magia > 0.5 ? 6 : 2;
	for (int i = 0; i < quantos; i++) {
		float fi = float(i);
		float k = t * (0.34 + 0.13 * sorte(fi + 2.0)) + sorte(fi + fase * 5.0);
		float vez = floor(k);
		k = fract(k);
		float x = (sorte(vez + fi * 7.3 + fase * 11.0) * 2.0 - 1.0) * 0.92;
		float y = mix(-0.85, 1.35, k);
		float tam = sin(k * PI) * mix(0.6, 1.0, sorte(vez * 3.1 + fi)) * mix(0.65, 1.0, magia);
		vec2 p = abs(q * (1.0 - 0.35 * estouro) - vec2(x, y));
		float forma = max(0.0, 1.0 - p.x / (0.12 * tam + 0.001) - p.y / (0.46 * tam + 0.001));
		float gli = smoothstep(0.0, 0.5, forma);
		float aura = exp(-dot(p * vec2(6.0, 2.6), p * vec2(6.0, 2.6))) * tam * 0.45;
		c += (mix(cor, cor_clara, gli) * gli * 1.7 + cor * aura) * some;
		cobre += (gli * 0.8 + aura * 0.3) * some;
	}

	// quem pega: clarão curto na cor, do meio para a beira
	c += mix(cor, cor_clara, 0.5) * exp(-abs(r - estouro * 1.5) * 5.0) * step(0.001, estouro) * (1.0 - estouro) * 1.2 * beirada;
	c *= some;
	cobre = clamp(cobre, 0.0, 0.85) * some;
	// a cor escura por baixo: sem ela a luz some na grama ao sol e na neve
	ALBEDO = c + cor_funda * cobre * 0.6;
	ALPHA = cobre;
}
