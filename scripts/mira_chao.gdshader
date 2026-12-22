// Mira das habilidades de disparo, deitada no chão (mira_disparo.gd): faixa do disparo com setas correndo, círculo da
// explosão, leque da funda e anel nos pés de quem vai ser acertado. Tudo num desenho só, por distância (SDF), em
// metros: x = lado, y = para a frente. Borda clara com contorno escuro, para ler na neve e na grama.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform int forma = 0; // 0 = faixa, 1 = leque
uniform float alcance = 8.0;
uniform float meia = 1.4; // meia largura da faixa
uniform float cos_meio = 0.6; // meio ângulo do leque
uniform float raio = 0.0; // raio da explosão (0 = o disparo atravessa)
uniform vec2 fim = vec2(0.0, 8.0); // onde o disparo para
uniform float comp = 8.0; // até onde vai a faixa
uniform vec4 cor : source_color = vec4(1.0, 0.6, 0.2, 1.0);
uniform int n_alvos = 0;
uniform vec3 alvos[12]; // x, y, raio do anel
uniform float abre = 1.0; // 0..1 ao aparecer
uniform float forca = 1.0; // some ao soltar
uniform float clarao = 0.0; // acende ao disparar

varying vec2 p;

void vertex() {
	p = VERTEX.xz;
}

float linha(float d, float larg) {
	float aa = max(fwidth(d), 0.004);
	return 1.0 - smoothstep(larg - aa, larg + aa, abs(d));
}

void fragment() {
	float r = length(p);
	float aa = max(fwidth(r), 0.004);
	float perto = smoothstep(0.55, 1.5, r); // não cobre os pés de quem mira
	float d;
	float brilho = 0.0;
	if (forma == 0) {
		float c = comp * abre;
		float faixa = length(p - vec2(0.0, clamp(p.y, 0.0, c))) - meia;
		d = faixa;
		// setas correndo para onde o disparo vai
		float s = fract(p.y * 0.55 + abs(p.x) / max(meia, 0.3) * 0.32 - TIME * 1.5);
		float seta = smoothstep(0.0, 0.08, s) * (1.0 - smoothstep(0.2, 0.34, s));
		brilho += seta * 0.5 * (1.0 - smoothstep(-0.3, -0.12, faixa)) * smoothstep(1.0, 3.0, p.y);
		if (raio > 0.0) {
			vec2 q = p - fim;
			float circ = length(q) - raio * abre;
			d = min(faixa, circ);
			float ang = atan(q.y, q.x) / TAU * 24.0 + TIME * 0.8;
			brilho += linha(circ + 0.32, 0.07) * step(0.45, fract(ang)) * 0.6;
			brilho += linha(length(q) - 0.22, 0.05) * 0.8;
			// o resto do alcance, depois de quem vai parar o disparo
			float traco = step(0.5, fract(p.y * 1.4)) * linha(p.x, 0.05);
			brilho += traco * step(0.0, circ) * step(comp, p.y) * step(p.y, alcance) * 0.55;
		}
	} else {
		float meio = acos(cos_meio);
		float lado = abs(p.x) * cos(meio) - p.y * sin(meio);
		d = max(r - alcance * abre, lado);
	}
	float dentro = 1.0 - smoothstep(-aa, aa, d);
	float borda = linha(d + 0.05, 0.045);
	float a_borda = forma == 0 ? 0.95 : 0.7;
	float miolo = dentro * ((forma == 0 ? 0.13 : 0.05) + 0.3 * exp(d * 3.0)) + dentro * brilho;
	miolo += (1.0 - dentro) * brilho;
	float escuro = (1.0 - smoothstep(0.0, 0.16, abs(d + 0.05))) * 0.5;
	float claro = max(miolo, borda * a_borda) * perto;
	escuro *= perto;
	// anel nos pés de quem vai ser acertado
	for (int i = 0; i < n_alvos; i++) {
		vec2 q = p - alvos[i].xy;
		float da = length(q) - alvos[i].z;
		if (forma == 1) {
			// traço da pedra: do jogador até cada alvo
			vec2 rumo = normalize(alvos[i].xy);
			float ao_longo = dot(p, rumo);
			float traco = linha(dot(p, vec2(rumo.y, -rumo.x)), 0.05) * step(0.35, fract(ao_longo * 0.9 - TIME * 2.5));
			traco *= step(0.0, ao_longo) * step(ao_longo, length(alvos[i].xy) - alvos[i].z) * perto;
			claro = max(claro, traco * 0.8);
		}
		float corte = step(0.22, fract(atan(q.y, q.x) / TAU * 4.0 - TIME * 0.35));
		claro = max(claro, linha(da, 0.075) * corte);
		escuro = max(escuro, (1.0 - smoothstep(0.05, 0.2, abs(da))) * 0.6 * corte);
	}
	claro = clamp(claro * (1.0 + clarao * 1.5), 0.0, 1.0) * forca;
	escuro *= forca * (1.0 - claro);
	vec3 tinta = mix(cor.rgb, vec3(1.0), 0.25 * borda + 0.4 * clarao);
	ALBEDO = tinta * claro;
	ALPHA = clamp(claro + escuro, 0.0, 1.0);
}
