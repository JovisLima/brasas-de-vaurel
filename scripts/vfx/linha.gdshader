// Linha que acompanha um caminho qualquer, sempre virada para a câmera: fio de luz, hélice, espiral, teia, corda de rede.
// VERTEX ponto · NORMAL direção do caminho ali · UV.x 0 começo, 1 fim · UV.y lado · UV2.x metros · UV2.y hora em que
// nasce (s). Só visual. Uso: vfx_cortes.linhas.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float largo = 0.05;    // m, metade da largura
uniform float risca = 0.3;     // s para se riscar do começo ao fim
uniform float segura = 0.4;
uniform float some = 0.35;
uniform float rabo = 0.0;      // 0 fica inteira; > 0 só um trecho desse tamanho (fração) corre por ela
uniform float corda = 0.0;     // 1 corda fosca trançada
uniform float afina = 0.16;    // fração de cada ponta que afina
uniform float ondula = 0.0;    // m
uniform float voltas = 0.0;    // por segundo em volta do eixo do nó
uniform float fecha = 0.0;     // m que o caminho encolhe para o eixo do nó enquanto dura (aperta)
uniform float sobe = 0.0;      // m que ele sobe enquanto dura
uniform float fita = 0.0;      // 1 faixa de pano: a largura fica em pé em vez de virada para a câmera
uniform float corpo = 0.9;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 cor_borda : source_color = vec3(0.2, 0.1, 0.05);

varying float v_idade;
varying float v_m;

void vertex() {
	v_idade = t - UV2.y;
	v_m = UV2.x;
	float vida = clamp(v_idade / (risca + segura + some), 0.0, 1.0);
	float g = voltas * t * 6.28318;
	mat3 r = mat3(vec3(cos(g), 0.0, -sin(g)), vec3(0.0, 1.0, 0.0), vec3(sin(g), 0.0, cos(g)));
	vec3 p = VERTEX;
	float fora = length(p.xz);
	p.xz *= 1.0 - fecha * sai(vida) / max(fora, 0.01) * step(0.01, fora);
	p.y += sobe * sai(vida);
	if (ondula > 0.0) {
		vec3 n = textureLod(ruidos, vec2(v_m * 0.09 + semente, t * 0.35 + semente * 2.0), 3.0).rgb - 0.5;
		p += n * ondula * 2.0;
	}
	vec3 m = (MODEL_MATRIX * vec4(r * p, 1.0)).xyz;
	if (segue > 0.5) {
		m.y += chao_em(m.xz, MODEL_MATRIX[3].y) - MODEL_MATRIX[3].y;
	}
	vec3 d = normalize(mat3(MODEL_MATRIX) * (r * NORMAL));
	vec3 lado = cross(d, CAMERA_POSITION_WORLD - m);
	lado /= max(length(lado), 1e-4);
	vec3 pe = MODEL_MATRIX[1].xyz - d * dot(d, MODEL_MATRIX[1].xyz);
	lado = mix(lado, pe / max(length(pe), 1e-4), fita);
	float w = smoothstep(0.0, max(afina, 0.001), UV.x) * smoothstep(1.0, 1.0 - max(afina, 0.001), UV.x);
	m += lado * (UV.y * 2.0 - 1.0) * largo * mix(1.0, 0.12 + 0.88 * w, step(0.001, afina));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}

void fragment() {
	float u = UV.x;
	float x = abs(UV.y * 2.0 - 1.0);
	float frente = v_idade / max(risca, 0.001) * (1.0 + rabo);
	float tem = smoothstep(frente, frente - 0.03, u) * step(0.0, v_idade);
	if (rabo > 0.0) {
		tem *= smoothstep(frente - rabo, frente - rabo * 0.15, u);
	}
	float ponta = exp(-max(0.0, frente - u) / 0.05) * step(frente, 1.05 + rabo);
	// a frente que vai riscando é uma agulha, não um corte reto (v_m / u = comprimento da linha)
	float agulha = sqrt(clamp((frente - u) * max(v_m, 0.0001) / max(u, 0.0001) / (largo * 9.0), 0.0004, 1.0));
	float morre = clamp((v_idade - risca - segura) / some, 0.0, 1.0);
	float grao = texture(ruidos, vec2(v_m * 0.35 + semente, UV.y * 0.3 + semente)).b;
	float fio = texture(ruidos, vec2(UV.y * 0.8 + semente, v_m * 0.5 - t * 1.2)).r;
	float corte = morre * 1.3 - 0.18;
	float vivo = tem * smoothstep(corte - 0.12, corte + 0.1, grao * 0.75 + fio * 0.25);
	if (corda > 0.5) {
		// trança: riscos em diagonal, um lado na sombra
		float torce = smoothstep(0.2, 0.8, fract(v_m * 7.0 + UV.y * 0.9));
		float volume = sqrt(max(0.0, 1.0 - x * x));
		vec3 c = mix(cor_borda, cor_luz, volume * (0.45 + 0.55 * torce));
		float a = (1.0 - smoothstep(0.82, 1.0, x)) * vivo;
		ALBEDO = c * a;
		ALPHA = a;
	} else if (fita > 0.5) {
		// pano de luz: fibras ao comprido, a bainha de cima acesa e o avesso na sombra
		float fibra = texture(ruidos, vec2(v_m * 0.16 + semente, UV.y * 1.3 + semente)).r;
		float bainha = smoothstep(0.62, 1.0, UV.y + (grao - 0.5) * 0.3) * (FRONT_FACING ? 1.0 : 0.25);
		float claro = (0.3 + 0.75 * fibra) * (FRONT_FACING ? 1.0 : 0.5);
		vec3 c = mix(cor_borda, cor_luz, clamp(claro, 0.0, 1.0));
		float miolo = clamp(bainha * smoothstep(0.35, 0.75, fibra + 0.2) + ponta * 0.8, 0.0, 1.0);
		c = mix(c, cor_miolo, miolo);
		float a = (1.0 - smoothstep(0.62, 1.0, x + (grao - 0.5) * 0.55)) * vivo * corpo;
		ALBEDO = c * a * (1.0 + brilho * 0.35 * miolo);
		ALPHA = clamp(a, 0.0, 1.0);
	} else {
		x = min(x / agulha, 1.0);
		float beira = 1.0 - smoothstep(0.55, 1.0, x);
		float miolo = (1.0 - smoothstep(0.12, 0.5, x)) * (0.55 + 0.5 * fio);
		miolo = clamp(miolo + ponta * (1.0 - x), 0.0, 1.0);
		vec3 c = mix(mix(cor_borda, cor_luz, smoothstep(1.0, 0.45, x)), cor_miolo, miolo);
		float a = beira * vivo * corpo;
		ALBEDO = c * a * (1.0 + brilho * (0.8 * miolo + 1.4 * ponta));
		ALPHA = clamp(a * (1.0 - 0.3 * miolo), 0.0, 1.0);
	}
}
