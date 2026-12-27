// Brasa pintada na textura do modelo (fogueira, braseiros do portão, das torres, dos pilares e da estrada) depois
// que a chuva apaga a chama: passe por cima (material_overlay) que vira carvão molhado só o que tem cor de fogo, em
// volta da chama apagada. Quem liga e desliga é fogos_vila.gd.
shader_type spatial;
render_mode unshaded, blend_mul, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable;
// chamas desta peça: o lugar no mundo e, em w, quanto ela está apagada (0 a 1)
uniform vec4 chamas[4];
uniform float raio = 1.15;

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// um centímetro para a frente: fica por cima da própria peça sem piscar
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz += normalize(-v.xyz) * 0.012;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec3 t = texture(textura, UV).rgb;
	float frio = 0.0;
	for (int i = 0; i < 4; i++) {
		frio = max(frio, chamas[i].w * (1.0 - smoothstep(raio * 0.75, raio, distance(mundo, chamas[i].xyz))));
	}
	// laranja e amarelo, ou o miolo claro da chama esculpida no fogareiro (quente, quase branco)
	float claro = smoothstep(0.5, 0.7, min(t.r, t.g)) * smoothstep(0.03, 0.08, t.r - t.b);
	frio *= max(smoothstep(0.2, 0.46, t.r - t.b), claro);
	// o que falta multiplicar para a cor da textura virar carvão, com a brasa mais clara um pouco mais cinza
	vec3 carvao = vec3(0.075, 0.066, 0.062) * (0.45 + 1.1 * dot(t, vec3(0.3, 0.6, 0.1)));
	ALBEDO = mix(vec3(1.0), min(carvao / max(t, vec3(0.02)), vec3(1.0)), frio);
}
