// O desenho dos anéis na superfície da água, usado pelos anéis de quem anda nela (onda_agua.gdshader, natureza_viva.gd) e
// pelos dos respingos (vfx/ondinha.gdshader, vfx_mundo/agua.gd). Riscos finos de pincel, como as ondas pintadas dos lagos, que
// se partem em arcos, com a sombra do vale por dentro (sem ela o risco claro some na água de dia), e a espuma do meio que se
// desfaz em flocos. Precisa de `uniform sampler2D ruidos` (vfx_ruidos.png).

// p: -1 a 1 no quadro · idade: 0 nasce, 1 some · sorte: sorteio do anel · fervida: 0–1, a espuma do meio.
// Devolve cor (com luz) e alfa.
vec4 ondinha(vec2 p, float idade, float sorte, float fervida, vec3 c_espuma, vec3 c_sombra) {
	float r = length(p);
	vec2 d = p / max(r, 0.001);
	float n = texture(ruidos, p * 0.35 + sorte * 7.0).b;
	// muda só com o ângulo e devagar (nível alto da textura): parte o risco em arcos compridos, sem cortes retos
	float volta = smoothstep(0.3, 0.7, textureLod(ruidos, d * 0.13 + sorte * 3.0, 4.0).b);
	float frente = mix(0.08, 0.9, 1.0 - pow(1.0 - idade, 1.7));
	float grosso = mix(0.07, 0.026, idade) * mix(0.45, 1.3, volta);
	float torto = (n - 0.5) * 0.13;
	float claro = 0.0;
	float escuro = 0.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		float x = r + torto * (1.0 + 0.3 * k) - frente * (1.0 - 0.3 * k);
		float lado = abs(volta - 0.5 * mod(k, 2.0) * (1.0 - 2.0 * volta) * 2.0 * volta);
		float vivo = smoothstep(idade * 0.95 - 0.35 + 0.12 * k, idade * 0.95 + 0.15 + 0.12 * k, lado) * smoothstep(0.05, 0.12, frente * (1.0 - 0.3 * k));
		claro = max(claro, smoothstep(grosso, grosso * 0.15, abs(x)) * vivo * (0.78 - 0.22 * k));
		escuro = max(escuro, smoothstep(grosso * 2.6, 0.0, abs(x + grosso * 1.7)) * (1.0 - 0.3 * k));
	}
	// o miolo ferve e se desfaz em flocos
	float bolha = texture(ruidos, p * 0.9 + sorte * 5.0 - d * idade * 0.1).b * 0.75 + n * 0.25;
	float meio = smoothstep(frente * 0.8 + 0.05, frente * 0.2, r + (n - 0.5) * 0.35);
	claro = max(claro, meio * smoothstep(0.4 + idade * 0.62, 0.62 + idade * 0.62, bolha) * fervida * 0.85);
	float a = clamp(claro * (1.0 - idade * idade) * 0.88, 0.0, 1.0);
	float todo = a + escuro * (1.0 - idade) * 0.36 * (1.0 - a);
	return vec4(mix(c_sombra, c_espuma, a / max(todo, 0.001)), todo);
}
