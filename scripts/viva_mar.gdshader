// Bichos do mar (fauna_viva.gd). A superfície do mar é quase opaca: cada ponto do bicho que está debaixo
// dela é desenhado por cima, com a cor da água entrando conforme a fundura; o que sai da água (barbatana,
// salto, dorso da baleia) aparece inteiro.
// INSTANCE_CUSTOM = (força do nado, some 0–1, ciclo, 0). COLOR = tinta (rgb, a).
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_always, specular_schlick_ggx, skip_vertex_transform;

uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform vec3 agua : source_color = vec3(0.2, 0.36, 0.42);
uniform float nivel = -16.0;
// 0 = peixe (rabo para os lados), 1 = golfinho e baleia (rabo para cima e para baixo), 2 = arraia e tartaruga (bate as nadadeiras)
uniform int modo = 0;
// metros até a água esconder o bicho
uniform float turva = 2.6;

varying float fundo;
varying float some;

void vertex() {
	vec4 mov = INSTANCE_CUSTOM;
	some = mov.y;
	vec3 v = VERTEX;
	float atras = 0.5 - v.z;
	if (modo == 0) {
		v.x += sin(mov.z - atras * 4.2) * 0.13 * mov.x * atras * atras + sin(mov.z + 0.6) * 0.015 * mov.x;
	} else if (modo == 1) {
		v.y += sin(mov.z - atras * 3.2) * 0.13 * mov.x * atras * atras;
	} else {
		float ax = abs(v.x);
		float r = max(ax - 0.1, 0.0);
		v.y += sin(mov.z - ax * 3.0) * r * 0.75 * mov.x;
	}
	vec4 w = MODEL_MATRIX * vec4(v, 1.0);
	fundo = nivel - w.y;
	vec3 visto = w.xyz;
	if (fundo > 0.0 && CAMERA_POSITION_WORLD.y > nivel + 0.2) {
		// onde a linha da câmera até este ponto fura a superfície, um tiquinho acima dela; quanto mais
		// fundo o ponto, menor a folga, e assim uma parte do bicho continua tapando a outra
		float k = fundo / (CAMERA_POSITION_WORLD.y - w.y);
		visto = mix(w.xyz, CAMERA_POSITION_WORLD, clamp(k, 0.0, 0.9));
		visto += normalize(CAMERA_POSITION_WORLD - w.xyz) * max(0.14 - 0.012 * fundo, 0.03);
	}
	vec4 cl = PROJECTION_MATRIX * (VIEW_MATRIX * w);
	vec4 cf = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(visto, 1.0));
	cl.z = cf.z / cf.w * cl.w;
	POSITION = cl;
	VERTEX = (VIEW_MATRIX * w).xyz;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 c = texture(textura, UV).rgb;
	float f = clamp(fundo / turva, 0.0, 1.0);
	float dentro = smoothstep(-0.05, 0.1, fundo);
	ALBEDO = mix(c, agua, dentro * (0.3 + 0.55 * f));
	// linha de espuma onde o corpo corta a superfície
	ALBEDO = mix(ALBEDO, vec3(0.85, 0.92, 0.93), (1.0 - smoothstep(0.0, 0.05, abs(fundo))) * 0.45);
	ROUGHNESS = mix(0.45, 0.9, dentro);
	SPECULAR = 0.25;
	ALPHA = mix(1.0, 0.85 - 0.6 * f, dentro) * (1.0 - some);
}
