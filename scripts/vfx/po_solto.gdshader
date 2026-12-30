// Pó que se solta de um corpo em movimento (CPUParticles3D): o mesmo tufo de volume falso de poeira.gdshader, que recebe
// a lua e o sol. O pó de figura pronta era sem luz: de noite virava pipoca branca no ar.
// Só visual. Uso: Cena.po (scripts/vfx_golpes/base.gd). INSTANCE_CUSTOM.x giro, .z idade 0–1 (anim_speed = 1); COLOR cor e alfa.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;

varying vec2 v_uv;
varying vec2 v_giro;
varying vec2 v_i;      // idade, sorteio

void vertex() {
	float s = fract(sin(float(INSTANCE_ID) * 12.9898 + floor(INSTANCE_CUSTOM.x * 7.0)) * 43758.5453);
	float tam = length(MODEL_MATRIX[0].xyz);
	float a = INSTANCE_CUSTOM.x + (s - 0.5) * INSTANCE_CUSTOM.z * 1.4;
	v_uv = UV - 0.5;
	v_giro = vec2(cos(a), sin(a));
	v_i = vec2(INSTANCE_CUSTOM.z, s);
	vec4 v = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	// anda um terço do tamanho para a câmera, sem sair do lugar na tela: senão o chão corta o tufo numa linha reta
	float perto = 1.0 - min(abs(VERTEX.x) * 2.0 * tam * 0.34 / length(v.xyz), 0.4);
	VERTEX = (v.xyz + vec3(VERTEX.xy * tam, 0.0)) * perto;
	MODELVIEW_MATRIX = mat4(1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 g = vec2(v_uv.x * v_giro.x - v_uv.y * v_giro.y, v_uv.x * v_giro.y + v_uv.y * v_giro.x);
	vec2 uv = g * 0.34 + v_i.y * 7.0;
	float n = texture(ruidos, uv).b;
	float n2 = texture(ruidos, uv * 2.3 + v_i.x * 0.12).b;
	float d = length(v_uv) * 2.0;
	float massa = 1.0 - smoothstep(0.15, 1.0, d + (n - 0.5) * 0.7 + (n2 - 0.5) * 0.25);
	massa *= 1.0 - smoothstep(0.66, 0.96, d);
	float corte = v_i.x * sqrt(v_i.x);
	float e = 0.03;
	vec2 rel = vec2(n - texture(ruidos, uv + vec2(e, 0.0)).b, n - texture(ruidos, uv + vec2(0.0, e)).b) * 1.6;
	rel = vec2(rel.x * v_giro.x + rel.y * v_giro.y, -rel.x * v_giro.y + rel.y * v_giro.x);
	NORMAL = normalize(vec3(v_uv * vec2(1.7, -1.7) + rel, 0.75));
	ALBEDO = COLOR.rgb * (0.8 + 0.5 * n2);
	// pó fino espalha luz: no escuro ainda se lê, sem brilhar
	EMISSION = COLOR.rgb * (0.06 + 0.1 * n2);
	ALPHA = smoothstep(corte, corte + 0.75, massa * (0.45 + 0.75 * n2)) * COLOR.a;
}
