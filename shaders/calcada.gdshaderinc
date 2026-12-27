// Calçamento de pedra irregular (chão da Vila do Sino-Brasa, largos dos portais e terraço do lobby), fosco e pintado.
// É o corpo de dois shaders: cobble_paving_painterly.gdshader (opaco) e calcada_beira.gdshader (BEIRA_VIVA, a beira
// das ruas da vila: as pedras de fora saem inteiras, uma a uma, e a terra debaixo delas se desfaz na grama).
// A textura é amostrada em coordenadas do mundo (world_pos.xz) com "hex-tiling": o chão é dividido
// em hexágonos e cada um pega a textura com giro de 90° e deslocamento sorteados, misturados nas
// bordas; por cima vão manchas grandes de tom, terra ocre nas juntas e musgo perto das muretas.
// Ajustes no Inspector (ShaderMaterial > Shader Parameters):
//   escala_pedras ........ metros que uma cópia da textura cobre (maior = pedras maiores)
//   forca_anti_repeticao . 0 = textura repetida pura, 1 = giro e deslocamento por célula
//   quant_terra / quant_musgo ... quanto de terra ocre nas juntas e de musgo perto das bordas
//   rugosidade / especular ...... acabamento (alto/baixo = fosco, sem brilho de plástico)
#include "res://scripts/clima.gdshaderinc"

uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float escala_pedras : hint_range(0.5, 12.0) = 4.4;
uniform float forca_anti_repeticao : hint_range(0.0, 1.0) = 1.0;
// tamanho dos hexágonos, em cópias da textura
uniform float tamanho_celula : hint_range(0.3, 3.0) = 1.15;
uniform float nitidez_mistura : hint_range(1.0, 12.0) = 6.0;
uniform vec4 cor_pedra : source_color = vec4(0.431, 0.447, 0.459, 1.0);   // #6E7275
uniform float tingir_pedra : hint_range(0.0, 1.0) = 0.25;
uniform vec4 cor_terra : source_color = vec4(0.549, 0.451, 0.333, 1.0);   // #8C7355
uniform float quant_terra : hint_range(0.0, 1.0) = 0.55;
uniform vec4 cor_musgo : source_color = vec4(0.369, 0.478, 0.235, 1.0);   // #5E7A3C
uniform float quant_musgo : hint_range(0.0, 1.0) = 0.45;
uniform float variacao_tom : hint_range(0.0, 0.5) = 0.16;
uniform float rugosidade : hint_range(0.0, 1.0) = 0.9;
uniform float especular : hint_range(0.0, 0.5) = 0.12;
// borda: 0 = nenhuma, 1 = faixa (muretas nos dois lados, em z local), 2 = disco (meio-fio no raio),
// 3 = medida na malha (vila_arte._calcamento): UV.x = metros para dentro da beira, UV2 = para que lado ela cresce,
// UV.y = metros para dentro de um terreiro de terra batida
uniform int forma_borda = 0;
uniform float meia_largura = 2.4;
// metros, a partir da borda, em que o chão escurece (contato com mureta/parede) e o musgo aparece
uniform float largura_contato : hint_range(0.0, 2.0) = 0.7;
uniform float forca_contato : hint_range(0.0, 1.0) = 0.45;
uniform float largura_musgo : hint_range(0.0, 3.0) = 1.3;
#ifdef BEIRA_VIVA
// a que pedra pertence cada ponto da textura (tools/calcamento_pedras.py): RG = caminho até o meio dela
uniform sampler2D pedras : filter_linear_mipmap_anisotropic, repeat_enable;
// a terra solta da beira, no tom que as manchas de terra têm no gramado (chao.gdshader: metade terra, metade grama)
uniform vec4 cor_terra_beira : source_color = vec4(0.45, 0.44, 0.29, 1.0);
#endif

varying vec3 pos_mundo;
varying vec3 pos_local;
varying vec4 beira;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pos_local = VERTEX;
	beira = vec4(UV.x, UV2, UV.y);
}

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec2 h22(vec2 p) {
	return vec2(h21(p), h21(p + 17.17));
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), u.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), u.x), u.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * ruido(p);
		p = p * 2.03 + 7.1;
		a *= 0.5;
	}
	return s;
}

// amostra com giro (múltiplos de 90°, as pedras continuam alinhadas) e deslocamento da célula. Na beira viva,
// `fica` diz se a pedra deste ponto continua assentada (> 0): a conta é no meio dela, para ela sair inteira
vec3 amostra(vec2 uv, vec2 cel, vec2 dx, vec2 dy, out float fica) {
	vec2 r = h22(cel);
	float giro = floor(r.x * 4.0) * forca_anti_repeticao;
	float c = cos(giro * 1.5707963);
	float s = sin(giro * 1.5707963);
	mat2 m = mat2(vec2(c, s), vec2(-s, c));
	vec2 q = m * uv + r * 7.0 * forca_anti_repeticao;
	fica = 1.0;
#ifdef BEIRA_VIVA
	// o mapa das pedras cobre meia textura (o desenho se repete); "vetor * m" desfaz o giro
	vec2 meio = (textureGrad(pedras, q * 2.0, m * dx * 2.0, m * dy * 2.0).rg - 0.5) * 0.2 * escala_pedras * m;
	vec2 onde = pos_mundo.xz + meio;
	// a beira entra e sai em curvas largas e, por cima, cada pedra decide por si
	fica = beira.x + dot(beira.yz, meio) + (ruido(onde * 0.6 + 4.3) - 0.5) * 0.7 + (ruido(onde * 2.9 + 19.0) - 0.5) * 0.7 - 0.12;
#endif
	return textureGrad(textura, q, m * dx, m * dy).rgb;
}

// hex-tiling: os três hexágonos mais próximos, com pesos pelas coordenadas baricêntricas
vec3 hex_tiling(vec2 uv, out float fica) {
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec2 st = uv / tamanho_celula * mat2(vec2(1.0, 0.0), vec2(-0.57735027, 1.15470054));
	vec2 base = floor(st);
	vec3 tmp = vec3(fract(st), 0.0);
	tmp.z = 1.0 - tmp.x - tmp.y;
	vec2 v1, v2, v3;
	vec3 w;
	if (tmp.z > 0.0) {
		w = vec3(tmp.z, tmp.y, tmp.x);
		v1 = base; v2 = base + vec2(0, 1); v3 = base + vec2(1, 0);
	} else {
		w = vec3(-tmp.z, 1.0 - tmp.y, 1.0 - tmp.x);
		v1 = base + vec2(1, 1); v2 = base + vec2(1, 0); v3 = base + vec2(0, 1);
	}
	vec3 f;
	vec3 c1 = amostra(uv, v1, dx, dy, f.x);
	vec3 c2 = amostra(uv, v2, dx, dy, f.y);
	vec3 c3 = amostra(uv, v3, dx, dy, f.z);
	// pesos realçados pelo brilho de cada amostra: a junta de uma não "fantasmeia" a pedra da outra
	vec3 lum = vec3(dot(c1, vec3(0.33)), dot(c2, vec3(0.33)), dot(c3, vec3(0.33)));
	w = pow(w * (0.6 + lum), vec3(nitidez_mistura));
	w /= (w.x + w.y + w.z);
	fica = dot(w, smoothstep(vec3(-0.015), vec3(0.015), f));
	return c1 * w.x + c2 * w.y + c3 * w.z;
}

#ifdef BEIRA_VIVA
// a terra que aparece onde a pedra saiu: manchas de tom, tufos rasos e pedrisco. Devolve em `cobre` quanto dela ainda há
// aqui: inteira entre as pedras e, para fora, em línguas que ora entram na grama, ora deixam ela encostar na pedra
vec3 terra_da_beira(vec2 xz, out float cobre) {
	float dentro = max(beira.x, beira.w);
	float larga = fbm(xz * 0.55 + 2.9);
	float media = fbm(xz * 1.7 + 5.5);
	float grao = fbm(xz * 4.3 + 8.1);
	vec3 cor = cor_terra_beira.rgb * mix(0.7, 1.05, smoothstep(0.25, 0.7, grao * 0.6 + larga * 0.4));
	// mais verde quanto mais perto da grama, menos no terreiro, que é pisado
	float verde = smoothstep(0.42, 0.62, media + 0.22 * smoothstep(0.1, -0.7, dentro));
	cor = mix(cor, cor_musgo.rgb * (0.7 + 0.5 * grao), verde * (0.6 - 0.35 * smoothstep(0.0, 1.0, beira.w)));
	// pedrisco de 6 a 16 cm, em punhados: um por quadrado, de tamanho e tom sorteados, com a sombra embaixo
	vec2 q = xz * 2.8;
	vec2 cel = floor(q);
	vec2 r = h22(cel + 3.0);
	float raio = 0.09 + 0.13 * r.x;
	vec2 d = fract(q) - 0.3 - 0.4 * r;
	float torta = 0.75 + 0.5 * ruido(xz * 13.0);
	float pedra = step(mix(0.95, 0.4, smoothstep(0.4, 0.62, fbm(cel * 0.21 + 1.7))), h21(cel + 31.0));
	cor *= 1.0 - 0.3 * pedra * (1.0 - smoothstep(raio * 0.8, raio * 1.5, length(d - vec2(0.03, 0.05)) * torta));
	cor = mix(cor, mix(cor_pedra.rgb, cor_terra.rgb, 0.4) * (0.9 + 0.45 * r.y), pedra * (1.0 - smoothstep(raio * 0.7, raio, length(d) * torta)));
	float ate = (larga - 0.32) * 3.0 + (media - 0.5) * 0.9;
	cobre = smoothstep(0.0, 0.7, (dentro + ate) / 0.8 - (grao - 0.45) * 1.1 + 0.25);
	return cor;
}
#endif

void fragment() {
	vec2 xz = pos_mundo.xz;
	vec2 uv = xz / escala_pedras;
	float fica;
	vec3 t = hex_tiling(uv, fica);

	// juntas: o rejunte da textura é mais quente (vermelho > azul) e mais escuro que as pedras
	float lum = dot(t, vec3(0.3, 0.59, 0.11));
	float junta = smoothstep(0.015, 0.07, t.r - t.b) * (1.0 - smoothstep(0.32, 0.5, lum));

	// manchas grandes: tom de cada região do chão e desgaste
	float macro = fbm(xz * 0.07);
	float manchas = fbm(xz * 0.21 + 3.7);
	vec3 cor = mix(t, t * (cor_pedra.rgb / 0.44), tingir_pedra * (1.0 - junta));
	cor *= 1.0 + (macro - 0.5) * 2.0 * variacao_tom;

	// distância até a borda (mureta, parapeito, meio-fio)
	float borda = 1e3;
	if (forma_borda == 1) {
		borda = meia_largura - abs(pos_local.z);
	} else if (forma_borda == 2) {
		borda = meia_largura - length(pos_local.xz);
	} else if (forma_borda == 3) {
		borda = beira.x;
	}

	// terra ocre: nas juntas, mais forte nas manchas de desgaste
	float terra = junta * smoothstep(0.35, 0.7, manchas) * quant_terra * 1.6;
	terra += smoothstep(0.62, 0.82, manchas) * quant_terra * 0.25;
	cor = mix(cor, cor_terra.rgb * (0.75 + 0.5 * lum), clamp(terra, 0.0, 0.85));

	// musgo: nas juntas perto das bordas e em manchinhas soltas
	float perto_borda = 1.0 - smoothstep(0.0, largura_musgo, borda);
	float n_musgo = fbm(xz * 0.9 + 11.0);
	float musgo = (junta * 0.9 + 0.25) * smoothstep(0.45, 0.7, n_musgo + perto_borda * 0.35) * quant_musgo * (0.35 + perto_borda);
	cor = mix(cor, cor_musgo.rgb * (0.7 + 0.6 * n_musgo), clamp(musgo, 0.0, 0.8));

	// contato com a mureta: escurece de leve (tira o aspecto de "colado")
	float contato = (1.0 - smoothstep(0.0, largura_contato, borda)) * forca_contato;
	cor *= 1.0 - contato;

#ifdef BEIRA_VIVA
	float cobre;
	vec3 chao = terra_da_beira(xz, cobre);
	cor = mix(chao, cor, fica);
	junta *= fica;
	ALPHA = max(fica, cobre);
#endif

	// clima: neve rala na rua, poças no calçamento (clima.gdshaderinc)
	float clima_rug = clamp(rugosidade + junta * 0.05, 0.0, 1.0);
	float clima_esp = especular;
	vec3 clima_brilho = vec3(0.0);
	vec3 clima_normal;
	float clima_molhou;
	clima_chao(pos_mundo, 1.0, 0.7 * smoothstep(0.0, 1.2, borda), (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, TIME, cor, clima_rug, clima_esp, clima_brilho, clima_normal, clima_molhou);
	EMISSION = clima_brilho;
	if (clima_molhou > 0.01) {
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(clima_normal, 0.0)).xyz, clima_molhou));
	}
	ALBEDO = cor;
	ROUGHNESS = clima_rug;
	SPECULAR = clima_esp;
	AO = 1.0 - junta * 0.35 - contato * 0.5;
	AO_LIGHT_AFFECT = 0.4;
}
