// O clarão do Sino-Brasa quebrado (scripts/queda_sino.gd): a luz abre do lugar do sino até tomar a tela toda.
shader_type canvas_item;
uniform float quanto = 0.0;       // 0 = nada; 1 = tela cheia
uniform vec2 centro = vec2(0.5);  // na tela, 0 a 1
uniform float aspecto = 1.78;
uniform vec4 claro : source_color = vec4(1.0, 0.975, 0.92, 1.0);
uniform vec4 beira : source_color = vec4(1.0, 0.72, 0.34, 1.0);

void fragment() {
	vec2 q = (SCREEN_UV - centro) * vec2(aspecto, 1.0);
	float raio = quanto * quanto * 2.9;
	float d = length(q);
	float a = 1.0 - smoothstep(raio * 0.45, raio + 0.001, d);
	a = max(a * smoothstep(0.0, 0.12, quanto), smoothstep(0.72, 1.0, quanto));
	COLOR = vec4(mix(beira.rgb, claro.rgb, smoothstep(0.15, 0.8, a)), a);
}
