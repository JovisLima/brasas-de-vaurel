// Barrinha de vida sobre o inimigo: sempre virada para a câmera, por cima do cenário.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, shadows_disabled, fog_disabled, blend_mix;

uniform float cheio = 1.0;
uniform float alfa = 1.0;
uniform vec4 cor_cheia : source_color = vec4(0.86, 0.22, 0.16, 1.0);
uniform vec4 cor_fundo : source_color = vec4(0.08, 0.06, 0.06, 0.85);

void vertex() {
	// billboard: mantém a escala do nó, troca a rotação pela da câmera
	float tam = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * tam, INV_VIEW_MATRIX[1] * tam, INV_VIEW_MATRIX[2] * tam, MODEL_MATRIX[3]);
}

void fragment() {
	vec2 uv = UV;
	float borda = step(uv.x, 0.03) + step(0.97, uv.x) + step(uv.y, 0.12) + step(0.88, uv.y);
	vec4 c = uv.x < cheio ? cor_cheia : cor_fundo;
	c = mix(c, vec4(0.02, 0.01, 0.01, 1.0), clamp(borda, 0.0, 1.0));
	ALBEDO = c.rgb;
	ALPHA = c.a * alfa;
}
