// Floco de neve em partícula (vida_mapa.gd): o mesmo desenho dos flocos da nevasca (flocos.gdshader), um tufo macio de beira
// irregular que roda devagar e recebe a luz da cena; de noite é cinza azulado, e não um ponto branco aceso.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: B nuvem
uniform vec3 cor : source_color = vec3(0.93, 0.96, 1.0);
varying flat vec2 v_s;

void vertex() {
	float s = fract(float(INSTANCE_ID) * 0.618034 + 0.137);  // só o número da partícula: aqui NODE_POSITION_WORLD é a posição dela, que anda
	v_s = vec2(s, fract(s * 57.31));
	float f = TIME * mix(0.9, 2.1, v_s.y) + s * 40.0;
	float a = TIME * (s - 0.5) * 3.0 + s * 6.28;
	vec3 onde = MODEL_MATRIX[3].xyz + vec3(sin(f), 0.25 * sin(f * 1.7), cos(f * 0.83)) * 0.4 * v_s.y;
	vec2 q = vec2(VERTEX.x * cos(a) - VERTEX.y * sin(a), VERTEX.x * sin(a) + VERTEX.y * cos(a)) * length(MODEL_MATRIX[0].xyz);
	VERTEX = (VIEW_MATRIX * vec4(onde, 1.0)).xyz + vec3(q, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.8, 0.0, 0.0)).xyz + vec3(0.0, 0.0, 0.6));
	MODELVIEW_MATRIX = mat4(1.0);
	MODELVIEW_NORMAL_MATRIX = mat3(1.0);
}

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float n = texture(ruidos, d * 0.17 + v_s * 5.0).b;
	float a = 1.0 - smoothstep(0.25, 0.95, length(d) + (n - 0.5) * 0.9);
	ALBEDO = cor * mix(0.82, 1.1, n);
	EMISSION = cor * 0.05;
	ALPHA = clamp(a * mix(0.6, 1.0, v_s.y) * COLOR.a, 0.0, 1.0);
}
