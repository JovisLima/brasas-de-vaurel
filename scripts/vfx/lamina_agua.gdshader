// Água jogada de um balde: a lâmina que sai da boca e voa em arco. Cada ponto da fita é um pouco de água que saiu num
// instante e voa sozinho (sem ar); juntos dão a forma torta da água jogada. Abre, se rasga em espuma e acaba onde bate.
// Fita do vfx_cortes (UV.x da cabeça à cauda, UV.y de um lado ao outro). INSTANCE_CUSTOM: x giro da folha em volta do
// caminho (rad), y sorteio, z quanto ela voa mais ou menos (fração), w meia largura (m). Uso: vfx_mundo/agua.gd.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec3 sai_com = vec3(4.0, 2.5, 0.0);  // m/s
uniform float cai = 9.8;                     // m/s²
uniform float jorra = 0.2;                   // s que o balde leva para esvaziar
uniform float voo = 0.6;                     // s até bater
uniform float semente = 0.0;
uniform float rasga = 0.0;                   // 0 folha cheia, 1 já sai em fiapos (o sopro da baleia)
uniform vec3 cor_a : source_color = vec3(0.08, 0.2, 0.26);
uniform vec3 cor_b : source_color = vec3(0.4, 0.62, 0.68);
uniform vec3 cor_c : source_color = vec3(0.92, 0.97, 0.97);

varying vec4 v_i;  // caminho, lado, idade (0–1 do voo), sorteio

void vertex() {
	float u = UV.x;
	float s = INSTANCE_CUSTOM.y;
	float ti = t - u * jorra;
	float tv = clamp(ti, 0.0, voo);
	// cada cópia pode sair num rumo (o giro dela)
	vec3 v0 = mat3(MODEL_MATRIX) * sai_com * (1.0 + INSTANCE_CUSTOM.z * (1.0 - u) - 0.22 * u);
	vec3 p = v0 * tv - vec3(0.0, 0.5 * cai * tv * tv, 0.0);
	vec3 vel = v0 - vec3(0.0, cai * tv, 0.0);
	vec3 d = normalize(vel);
	vec3 l = normalize(cross(d, abs(d.y) > 0.9 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0)));
	l = gira(l, d, INSTANCE_CUSTOM.x + 0.5 * sin(u * 4.0 + s * 9.0 + t * 3.0));
	float w = INSTANCE_CUSTOM.w * (0.35 + 1.5 * tv / voo) * (0.35 + 0.65 * sin(3.14159 * clamp(u * 0.92 + 0.06, 0.0, 1.0)));
	p += l * (UV.y * 2.0 - 1.0) * w;
	p.y += 0.05 * sin(u * 11.0 + s * 20.0 + t * 9.0);
	VERTEX = p * step(0.0, ti);
	NORMAL = normalize(cross(l, d));
	v_i = vec4(u, UV.y, ti / voo, s);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(1.0, 0.0, 0.0, 0.0), vec4(0.0, 1.0, 0.0, 0.0), vec4(0.0, 0.0, 1.0, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	float x = abs(v_i.y * 2.0 - 1.0);
	float vida = clamp(v_i.z, 0.0, 1.0);
	float fio = texture(ruidos, vec2(v_i.y * 0.7 + v_i.w * 5.0, v_i.x * 0.6 - t * 0.5)).r;
	float nuvem = texture(ruidos, vec2(v_i.y * 0.6 + v_i.w * 3.0, v_i.x * 1.1 + v_i.w)).b;
	float massa = fio * 0.5 + nuvem * 0.5;
	float corte = mix(-0.1 + 0.42 * rasga, 0.72, vida) + pow(x, 2.5) * 0.45;
	float tem = smoothstep(corte - 0.02, corte + 0.14, massa + 0.18);
	float espuma = clamp(tem * (1.0 - smoothstep(corte + 0.06, corte + 0.36, massa + 0.18)) + smoothstep(0.7, 1.0, x + (fio - 0.5) * 0.4) * 0.7, 0.0, 1.0);
	vec3 cor = mix(mix(cor_a, cor_b, smoothstep(0.2, 0.75, massa)), cor_c, espuma);
	ALBEDO = cor;
	EMISSION = cor * 0.05;
	ROUGHNESS = 0.4;
	SPECULAR = 0.45;
	ALPHA = tem * mix(0.78, 0.95, espuma) * (1.0 - 0.35 * rasga) * smoothstep(0.0, 0.05, v_i.x) * smoothstep(1.0, 0.93, v_i.x) * step(0.0, v_i.z) * (1.0 - smoothstep(0.98, 1.06, v_i.z));
}
