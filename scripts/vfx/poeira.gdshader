// Poeira em rolos: cada quadradinho é um tufo com volume falso, que recebe a lua/o sol e o clarão do golpe.
// Só visual. Uso: vfx_malhas.poeira. INSTANCE_CUSTOM: x atraso, y sorteio, z tamanho (m), w quanto anda (m).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float dura = 0.9;
uniform float sobe = 0.8;     // m que o tufo sobe
uniform float alfa = 0.6;
uniform float calor = 0.0;    // quanto a luz do golpe pinta por baixo
uniform vec3 cor_po : source_color = vec3(0.5, 0.45, 0.38);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);

varying vec3 v_i;      // idade 0–1, sorteio, altura sobre o chão
varying vec2 v_uv;

void vertex() {
	float s = INSTANCE_CUSTOM.y;
	float k = (t - INSTANCE_CUSTOM.x) / (dura * (0.75 + 0.5 * s));
	float vivo = step(0.0, k) * step(k, 1.0);
	k = clamp(k, 0.0, 1.0);
	vec3 no = MODEL_MATRIX[3].xyz;
	// o x local da instância aponta para onde o tufo é empurrado
	vec3 vai = normalize(MODEL_MATRIX[0].xyz);
	vec3 c = no + vai * INSTANCE_CUSTOM.w * sai(k);
	float chao = chao_em(c.xz, no.y);
	float tam = INSTANCE_CUSTOM.z * mix(0.45, 1.25, sai(k)) * vivo;
	c.y = chao + tam * 0.22 + sobe * k * (0.5 + s);
	vec4 v = VIEW_MATRIX * vec4(c, 1.0);
	float a = s * 6.283 + (s - 0.5) * k * 1.2;
	vec2 q = VERTEX.xy * tam;
	v_uv = VERTEX.xy;
	VERTEX = v.xyz + vec3(q, 0.0);
	v_i = vec3(k, s, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - chao);
	MODELVIEW_MATRIX = mat4(1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	UV2 = vec2(cos(a), sin(a));
}

void fragment() {
	vec2 g = vec2(v_uv.x * UV2.x - v_uv.y * UV2.y, v_uv.x * UV2.y + v_uv.y * UV2.x);
	vec2 uv = g * 0.34 + v_i.y * 7.0;
	float n = texture(ruidos, uv).b;
	float n2 = texture(ruidos, uv * 2.3 + v_i.x * 0.12).b;
	float d = length(v_uv) * 2.0;
	float massa = 1.0 - smoothstep(0.25, 1.0, d + (n - 0.5) * 0.7 + (n2 - 0.5) * 0.25);
	massa *= 1.0 - smoothstep(0.66, 0.96, d);  // a beira do quadrado nunca aparece
	// some por dentro, em buracos, não por igual
	float corte = mix(0.0, 1.0, v_i.x * sqrt(v_i.x));
	float a = smoothstep(corte, corte + 0.75, massa * (0.45 + 0.75 * n2));
	a *= smoothstep(0.0, 0.35, v_i.z) * alfa * smoothstep(0.0, 0.05, v_i.x);
	float e = 0.03;
	vec2 rel = vec2(n - texture(ruidos, uv + vec2(e, 0.0)).b, n - texture(ruidos, uv + vec2(0.0, e)).b) * 1.6;
	rel = vec2(rel.x * UV2.x + rel.y * UV2.y, -rel.x * UV2.y + rel.y * UV2.x);
	vec2 r = v_uv * 1.7 + rel;
	NORMAL = normalize(vec3(r, 0.75));
	ALBEDO = cor_po * (0.8 + 0.5 * n2);
	// pó fino espalha luz: nunca fica mais escuro que o chão de onde saiu
	EMISSION = cor_po * 0.05 + cor_luz * calor * exp(-v_i.x * 6.0) * (1.0 - smoothstep(0.0, 2.6, v_i.z)) * massa * 0.8;
	ALPHA = a;
}
