// Rachaduras acesas no bronze do Sino-Brasa (scripts/bell.gd, `rachar`). Passe por cima do material do sino, na mesma malha:
// riscos escuros em zigue-zague que sobem da boca à coroa, com a brasa de dentro aparecendo no fundo. Só visual.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled, fog_disabled;

uniform mat4 no_sino;             // da malha para metros a partir do pé do modelo
uniform vec4 bronze = vec4(1.0, 3.92, -0.24, 1.1); // y da boca, y da coroa, z do eixo, raio até onde é bronze
uniform float quanto = 0.0;       // 0 = inteiro; 1 = rachado de cima a baixo
uniform float luz = 1.0;          // força da brasa que vaza
uniform vec4 nucleo : source_color = vec4(1.0, 0.9, 0.66, 1.0);
uniform vec4 energia : source_color = vec4(1.0, 0.5, 0.13, 1.0);

const float LADOS[7] = float[](0.28, -1.05, 1.62, 2.75, -2.1, -0.38, 0.95);

varying vec3 lugar;

float acaso(float n) {
	return fract(sin(n * 91.345 + 47.853) * 43758.5453);
}

// linha quebrada: anda de sorteio em sorteio, em reta
float quebra(float x, float s) {
	float i = floor(x);
	return mix(acaso(i + s), acaso(i + 1.0 + s), x - i) - 0.5;
}

void vertex() {
	lugar = (no_sino * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float alto = bronze.y - bronze.x;
	float h = (lugar.y - bronze.x) / alto;
	vec2 q = vec2(lugar.x, lugar.z - bronze.z);
	float r = length(q);
	bool badalo = h < 0.22 && r < 0.42;  // dentro da boca: não racha
	if (quanto <= 0.0 || h < 0.0 || h > 1.0 || r > bronze.w || badalo) {
		discard;
	}
	float ang = atan(q.x, q.y);
	float px = fwidth(lugar.y) + fwidth(r) + 0.002;
	float traco = 0.0;
	float halo = 0.0;
	for (int i = 0; i < 7; i++) {
		float s = float(i) * 17.3;
		float ate = clamp(quanto * 3.4 - float(i) * 0.4, 0.0, 1.0) * mix(0.62, 1.05, acaso(s));
		if (ate <= 0.0) {
			continue;
		}
		float x = LADOS[i] + quebra(h * 6.5, s) * 0.62 + quebra(h * 17.0, s + 5.0) * 0.2;
		float d = abs(mod(ang - x + PI, TAU) - PI) * r;
		float largo = 0.052 * (0.4 + quanto) * pow(max(1.0 - h / ate, 0.0), 0.6);
		// galho: sai do risco e sobe torto para um dos lados
		float hb = ate * mix(0.25, 0.5, acaso(s + 2.0));
		float lado = acaso(s + 3.0) > 0.5 ? 1.0 : -1.0;
		float xb = x + lado * (h - hb) * 2.6 + quebra(h * 13.0, s + 9.0) * 0.3 * clamp((h - hb) * 12.0, 0.0, 1.0);
		float db = abs(mod(ang - xb + PI, TAU) - PI) * r;
		float largo_b = h > hb ? 0.032 * (0.4 + quanto) * max(1.0 - (h - hb) / (ate * 0.38), 0.0) : 0.0;
		traco = max(traco, (1.0 - smoothstep(largo, largo + px, d)) * step(0.001, largo));
		traco = max(traco, (1.0 - smoothstep(largo_b, largo_b + px, db)) * step(0.001, largo_b));
		halo = max(halo, exp(-d / 0.1) * step(h, ate) + exp(-db / 0.07) * step(0.001, largo_b) * 0.7);
	}
	float pulsa = 0.82 + 0.18 * sin(TIME * 5.0 + h * 6.0);
	float forca = luz * pulsa;
	vec3 fundo = mix(energia.rgb, nucleo.rgb, clamp(forca * 0.3, 0.0, 1.0)) * (0.7 + forca);
	ALBEDO = mix(energia.rgb * forca, fundo, traco);
	ALPHA = clamp(max(traco, halo * 0.34 * min(forca, 2.4)), 0.0, 1.0);
}
