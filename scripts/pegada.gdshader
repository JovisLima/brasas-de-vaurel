// Marca afundada no chão (pegadas do jogador, patas e pés de colosso). Ver scripts/rastros.gd.
// O relevo vem de assets/efeitos/fx_pegadas.png (tools/gerar_pegadas.py): R = altura (2/3 = nível do chão),
// G/B = inclinação, A = onde a marca existe. O olhar "entra" no buraco (paralaxe), a parede do fundo some
// atrás da beirada, e a luz do sol, da lua e das tochas pega na inclinação de verdade.
// A cor de base é a do próprio chão (mesma textura e mesma conta de chao.gdshader), só compactada.
shader_type spatial;
render_mode skip_vertex_transform, blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;

uniform sampler2D relevo : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D t_neve : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_sal : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_lama : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D t_cinza : source_color, filter_linear_mipmap, repeat_enable;
uniform float escala = 0.0909;
// relógio da partida em voltas de CICLO segundos (o nascimento de cada marca vem na mesma medida)
uniform float agora = 0.0;
uniform float ciclo = 128.0;
// distância em que as marcas somem
uniform float longe = 55.0;
// passos do paralaxe (0 = desligado, qualidade Baixa)
uniform int passos = 8;
// quanto a marca é puxada para a câmera (m), para o chão não furar a malha
uniform float puxa = 0.05;
// true = marca grande numa malha própria (colosso): os dados vêm de `dados`, não do MultiMesh
uniform bool grande = false;
instance uniform vec4 dados = vec4(0.0);

// x = nascimento (voltas), y = vida (s), z = tipo de chão + 8 * desenho, w = força (negativa = pé esquerdo)
varying flat vec4 d;
varying vec3 mundo;
varying vec3 eixo_x;
varying vec3 eixo_z;
varying vec2 lado_m;

const int CELULAS = 5;

void vertex() {
	d = grande ? dados : INSTANCE_CUSTOM;
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lado_m = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz));
	eixo_x = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	eixo_z = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	NORMAL = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dist = length(v);
	// andar em direção à câmera não muda o lugar da marca na tela, só a profundidade
	VERTEX = v * (1.0 - puxa / max(dist, 1.0));
	float idade = fract(agora - d.x + 1.0) * ciclo;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	if (idade > d.y || dist > longe) {
		POSITION = vec4(2.0, 2.0, 2.0, 1.0);  // fora da tela: não custa nada
	}
}

vec4 ler(vec2 uv, float celula, bool espelho, vec2 gx, vec2 gy) {
	uv = clamp(uv, vec2(0.004), vec2(0.996));
	if (espelho) {
		uv.x = 1.0 - uv.x;
	}
	vec2 k = vec2(1.0 / float(CELULAS), 1.0);
	return textureGrad(relevo, vec2(uv.x + celula, uv.y) * k, gx * k, gy * k);
}

// a mesma "pintura" do chão: cor média com um pouco do desenho da textura
vec3 chao_cor(sampler2D t, vec2 uv, vec2 gx, vec2 gy, float satur) {
	vec3 det = textureGrad(t, uv, gx, gy).rgb;
	vec3 media = textureLod(t, vec2(0.5), 12.0).rgb;
	float l = dot(det - media, vec3(0.299, 0.587, 0.114));
	vec3 c = media * (1.0 + l * 0.99) + (det - media) * 0.16;
	return mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, satur) * 0.9;
}

void fragment() {
	int tudo = int(d.z + 0.5);
	int tipo = tudo % 8;
	float celula = float(tudo / 8);
	bool espelho = d.w < 0.0;
	float idade = fract(agora - d.x + 1.0) * ciclo;
	// nasce num instante, fica, e depois o chão vai se fechando: primeiro fica rasa, depois some
	float fim = clamp(idade / max(d.y, 0.1), 0.0, 1.0);
	float nasce = smoothstep(0.0, 0.09, idade);
	float raso = nasce * (1.0 - 0.75 * smoothstep(0.35, 1.0, fim));
	float some = nasce * (1.0 - smoothstep(0.55, 1.0, fim)) * (1.0 - smoothstep(longe * 0.75, longe, length(VERTEX)));

	// fundura (m), sombra no fundo, cor do material compactado, cor da beirada, rugosidade, brilho
	float fundo = 0.09;
	float ao = 0.4;
	vec3 miolo = vec3(0.72, 0.81, 0.95);
	vec3 beira = vec3(1.12, 1.10, 1.07);
	float rug = 0.92;
	float esp = 0.15;
	float forca = 1.0;
	vec3 base;
	vec2 uvm = mundo.xz * escala;
	vec2 mx = dFdx(uvm);
	vec2 my = dFdy(uvm);
	if (tipo == 0) {
		base = chao_cor(t_neve, uvm, mx, my, 0.57);
	} else if (tipo == 1) {
		base = chao_cor(t_sal, uvm, mx, my, 0.82);
		fundo = 0.04; ao = 0.45; miolo = vec3(0.86, 0.83, 0.80); beira = vec3(1.06);
	} else if (tipo == 2) {
		// lama: funda, molhada, com brilho de água no fundo
		base = chao_cor(t_lama, uvm, mx, my, 0.82);
		fundo = 0.06; ao = 0.38; miolo = vec3(0.85, 0.82, 0.78); beira = vec3(1.1); rug = 0.34; esp = 0.5;
	} else if (tipo == 3) {
		// cinza: a camada de cima sai e aparece o carvão; a lava viva continua por cima da marca
		vec3 c = textureGrad(t_cinza, uvm, mx, my).rgb;
		base = vec3(dot(chao_cor(t_cinza, uvm, mx, my, 0.82), vec3(0.299, 0.587, 0.114))) * vec3(1.02, 0.95, 0.9);
		forca = 1.0 - smoothstep(0.12, 0.4, c.r - c.b);
		fundo = 0.045; ao = 0.5; miolo = vec3(0.6); beira = vec3(1.7, 1.65, 1.6);
	} else if (tipo == 4) {
		base = vec3(0.807, 0.604, 0.296) * 0.95;
		fundo = 0.04; ao = 0.45; miolo = vec3(0.82, 0.78, 0.74); beira = vec3(1.05);
	} else if (tipo == 6) {
		// neve solta do clima, branca, em cima de outro chão
		base = vec3(0.78, 0.83, 0.9);
		miolo = vec3(0.84, 0.89, 0.97); beira = vec3(1.08);
	} else {
		// terra comum: só os colossos marcam
		base = vec3(0.17, 0.13, 0.085);
		fundo = 0.05; ao = 0.45; miolo = vec3(0.75); beira = vec3(1.15); forca = 0.8;
	}
	if (grande) {
		fundo *= 3.6;
	}
	fundo *= raso * abs(d.w);

	vec3 N = normalize(NORMAL);
	vec3 T = normalize(eixo_x - N * dot(eixo_x, N));
	vec3 B = normalize(eixo_z - N * dot(eixo_z, N));
	vec2 gx = dFdx(UV);
	vec2 gy = dFdy(UV);
	vec2 uv = UV;
	vec4 r = ler(uv, celula, espelho, gx, gy);
	if (passos > 0) {
		// caminha pelo olhar até bater no fundo do buraco
		vec2 desce = -vec2(dot(VIEW, T), dot(VIEW, B)) / max(dot(VIEW, N), 0.3) * fundo / lado_m;
		float t0 = 0.0;
		float f0 = (1.0 - r.r * 1.5);
		for (int i = 1; i <= passos; i++) {
			float t1 = float(i) / float(passos);
			vec4 q = ler(UV + desce * t1, celula, espelho, gx, gy);
			float f1 = (1.0 - q.r * 1.5) - t1;
			if (f1 <= 0.0) {
				float k = clamp(f0 / max(f0 - f1, 0.0001), 0.0, 1.0);
				uv = UV + desce * mix(t0, t1, k);
				break;
			}
			t0 = t1;
			f0 = f1;
		}
		r = ler(uv, celula, espelho, gx, gy);
	}
	float h = r.r * 1.5 - 1.0;
	float buraco = clamp(-h, 0.0, 1.0);
	float monte = clamp(h * 2.0, 0.0, 1.0);
	// (128/255 = plano)
	vec2 incl = (r.gb - vec2(128.0 / 255.0)) * 32.0 * fundo / lado_m;
	if (espelho) {
		incl.x = -incl.x;
	}
	vec3 cor = base * mix(vec3(1.0), miolo, buraco) * mix(vec3(1.0), beira, monte);
	cor *= 1.0 - ao * buraco * raso;
	ALBEDO = cor;
	AO = 1.0 - 0.5 * buraco * raso;
	ROUGHNESS = mix(0.92, rug, buraco);
	SPECULAR = mix(0.15, esp, buraco);
	NORMAL = normalize(N - T * incl.x - B * incl.y);
	ALPHA = clamp(r.a * some * forca * min(abs(d.w) * 1.2, 1.0), 0.0, 1.0) * 0.95;
}
