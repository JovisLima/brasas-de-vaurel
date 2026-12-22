// Calçamento de pedra irregular (piso das pontes e chão da Vila do Sino-Brasa), fosco e pintado.
// A textura é amostrada em coordenadas do mundo (world_pos.xz) com "hex-tiling": o chão é dividido
// em hexágonos e cada um pega a textura com giro de 90° e deslocamento sorteados, misturados nas
// bordas; por cima vão manchas grandes de tom, terra ocre nas juntas e musgo perto das muretas.
// Ajustes no Inspector (ShaderMaterial > Shader Parameters):
//   escala_pedras ........ metros que uma cópia da textura cobre (maior = pedras maiores)
//   forca_anti_repeticao . 0 = textura repetida pura, 1 = giro e deslocamento por célula
//   quant_terra / quant_musgo ... quanto de terra ocre nas juntas e de musgo perto das bordas
//   rugosidade / especular ...... acabamento (alto/baixo = fosco, sem brilho de plástico)
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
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
// borda: 0 = nenhuma, 1 = faixa (muretas nos dois lados, em z local), 2 = disco (meio-fio no raio)
uniform int forma_borda = 0;
uniform float meia_largura = 2.4;
// metros, a partir da borda, em que o chão escurece (contato com mureta/parede) e o musgo aparece
uniform float largura_contato : hint_range(0.0, 2.0) = 0.7;
uniform float forca_contato : hint_range(0.0, 1.0) = 0.45;
uniform float largura_musgo : hint_range(0.0, 3.0) = 1.3;

varying vec3 pos_mundo;
varying vec3 pos_local;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pos_local = VERTEX;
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

// amostra com giro (múltiplos de 90°, as pedras continuam alinhadas) e deslocamento da célula
vec3 amostra(vec2 uv, vec2 cel, vec2 dx, vec2 dy) {
	vec2 r = h22(cel);
	float giro = floor(r.x * 4.0) * forca_anti_repeticao;
	float c = cos(giro * 1.5707963);
	float s = sin(giro * 1.5707963);
	mat2 m = mat2(vec2(c, s), vec2(-s, c));
	vec2 desl = r * 7.0 * forca_anti_repeticao;
	return textureGrad(textura, m * uv + desl, m * dx, m * dy).rgb;
}

// hex-tiling: os três hexágonos mais próximos, com pesos pelas coordenadas baricêntricas
vec3 hex_tiling(vec2 uv) {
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
	vec3 c1 = amostra(uv, v1, dx, dy);
	vec3 c2 = amostra(uv, v2, dx, dy);
	vec3 c3 = amostra(uv, v3, dx, dy);
	// pesos realçados pelo brilho de cada amostra: a junta de uma não "fantasmeia" a pedra da outra
	vec3 lum = vec3(dot(c1, vec3(0.33)), dot(c2, vec3(0.33)), dot(c3, vec3(0.33)));
	w = pow(w * (0.6 + lum), vec3(nitidez_mistura));
	w /= (w.x + w.y + w.z);
	return c1 * w.x + c2 * w.y + c3 * w.z;
}

void fragment() {
	vec2 xz = pos_mundo.xz;
	vec2 uv = xz / escala_pedras;
	vec3 t = hex_tiling(uv);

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
