// Som que se vê: argolas de pó que saem da boca do sino, com um fio aceso na frente, alargam no caminho e se partem. Cada um é uma cinta em volta do
// +y dele. Um MultiMesh só; INSTANCE_CUSTOM: atraso (s), raio em que nasce, raio em que morre, vida (s). Só visual. Uso: vfx_malhas.aneis.
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float vel = 0.0;          // m/s ao longo do eixo
uniform float cinta = 1.1;        // m de largura
uniform float torto = 0.0;        // 0 roda certa; 1 = amassada e fora de compasso
uniform float corpo = 0.75;
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 cor_borda : source_color = vec3(0.25, 0.14, 0.05);
uniform vec3 cor_po : source_color = vec3(0.7, 0.6, 0.45);

varying float v_k;
varying float v_r;
varying float v_id;
varying vec2 v_q;

void vertex() {
	float idade = t - INSTANCE_CUSTOM.x;
	v_k = clamp(idade / INSTANCE_CUSTOM.w, 0.0, 1.0);
	v_id = float(INSTANCE_ID) * 0.37;
	float a = UV.x * TAU;
	float r = mix(INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.z, sai(v_k));
	r *= 1.0 + torto * (0.13 * sin(a * 2.0 + v_id * 7.0 + idade * 5.0) + 0.07 * sin(a * 3.0 - idade * 8.0 + v_id * 3.0));
	float w = cinta * (0.6 + 0.4 * sai(v_k * 3.0));
	// a cinta abre como a boca de um sino: de frente ou de lado, sempre se vê alguma largura
	VERTEX = vec3(cos(a) * (r + (UV.y - 0.5) * w * 0.8), vel * max(idade, 0.0) + (0.5 - UV.y) * w, sin(a) * (r + (UV.y - 0.5) * w * 0.8));
	VERTEX.y += torto * r * 0.16 * sin(a + v_id * 11.0 + idade * 6.0);
	VERTEX *= step(0.0, idade) * step(v_k, 0.999);
	NORMAL = vec3(cos(a) * 0.5, 0.85, sin(a) * 0.5);
	v_r = r;
	v_q = vec2(a, UV.y);
}

void fragment() {
	// voltas inteiras de textura em cada raio: sem emenda
	float ao_longo = v_q.x * 0.159155;
	float g = texture(ruidos, vec2(v_q.y * 0.22 + v_id, ao_longo * max(1.0, floor(v_r * 0.5)) + v_id)).g;
	float f = texture(ruidos, vec2(v_q.y * 0.5 + v_id * 3.0, ao_longo * max(1.0, floor(v_r * 0.8)))).r;
	float b = texture(ruidos, vec2(ao_longo * max(1.0, floor(v_r * 0.45)), v_q.y * 0.3 - v_k * 0.4 + v_id)).b;
	float meio = 1.0 - abs(v_q.y * 2.0 - 1.0);
	float falha = smoothstep(v_k * 0.95 - 0.2, v_k * 0.95 + 0.16, b * 0.6 + g * 0.4);
	float some = smoothstep(0.0, 0.08, v_k) * (1.0 - smoothstep(0.6, 1.0, v_k));
	float a = smoothstep(0.15, 0.95, meio + (b - 0.5) * 1.2 + (f - 0.5) * 0.5) * falha * some * corpo;
	// com a câmera baixa a cinta fica de perfil e mostraria as pontas retas: ali ela se desfaz para os lados
	vec3 chapa = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float rasa = 1.0 - smoothstep(0.15, 0.5, abs((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).y));
	float lente = longe_da_lente(VERTEX) * mix(1.0, smoothstep(0.2, 0.7, abs(dot(chapa, VIEW))), rasa);
	a *= smoothstep(0.0, 0.22, meio) * lente;
	// o fio corre na beira da frente, falhado
	float fio = (1.0 - smoothstep(0.0, 0.16, abs(v_q.y - 0.3 + (g - 0.5) * 0.22))) * smoothstep(0.36, 0.62, f * 0.6 + b * 0.4) * some * (1.0 - v_k) * lente;
	ALBEDO = mix(cor_borda * 0.45, cor_po, smoothstep(0.25, 0.7, b * 0.6 + f * 0.4)) * a;
	EMISSION = mix(cor_luz, cor_miolo, fio * 0.4) * fio * 0.9 * brilho;
	ALPHA = clamp(a + fio * 0.3, 0.0, 1.0);
}
