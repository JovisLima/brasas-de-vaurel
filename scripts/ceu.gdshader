// Céu pintado de Vaurel: degradê do horizonte ao alto, nuvens em pinceladas largas e estrelas à noite.
// As cores vêm do main (_update_lighting), da hora do dia: o horizonte bate com a cor da névoa,
// então não sobra linha dura entre o mar de névoa e o céu.
shader_type sky;

uniform vec3 cor_horizonte : source_color = vec3(0.64, 0.7, 0.76);
uniform vec3 cor_topo : source_color = vec3(0.42, 0.55, 0.7);
uniform vec3 cor_nuvem : source_color = vec3(0.96, 0.92, 0.86);
uniform vec3 sombra_nuvem : source_color = vec3(0.62, 0.6, 0.68);
uniform float nuvens : hint_range(0.0, 1.0) = 0.55;
uniform float noite : hint_range(0.0, 1.0) = 0.0;
uniform float tempo_nuvem = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 5; k++) {
		v += a * ruido(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float alto = clamp(d.y, -0.2, 1.0);
	// degradê suave: horizonte (cor da névoa) -> alto
	float t = smoothstep(0.0, 0.55, max(alto, 0.0));
	vec3 cor = mix(cor_horizonte, cor_topo, t);
	// abaixo do horizonte, a mesma cor da névoa
	if (d.y < 0.0) {
		cor = cor_horizonte;
	}
	// nuvens projetadas num teto: pinceladas largas, quantizadas em poucos tons (cara de pintura)
	if (d.y > 0.02) {
		vec2 uv = d.xz / (d.y + 0.12) * 0.9 + vec2(tempo_nuvem, tempo_nuvem * 0.3);
		float n = fbm(uv * 0.55);
		float forma = smoothstep(0.62 - nuvens * 0.25, 0.8 - nuvens * 0.2, n);
		float luz = floor(fbm(uv * 0.55 + vec2(0.08, 0.05)) * 4.0) / 4.0;
		vec3 nc = mix(sombra_nuvem, cor_nuvem, clamp(1.0 - (luz - n) * 3.0, 0.0, 1.0));
		nc = mix(nc, cor, noite * 0.55);
		// somem perto do horizonte para não brigar com a névoa
		forma *= smoothstep(0.02, 0.25, d.y);
		cor = mix(cor, nc, forma * 0.85);
	}
	// estrelas à noite
	if (noite > 0.01 && d.y > 0.05) {
		vec2 g = d.xz / (d.y + 0.3) * 120.0;
		float e = hash(floor(g));
		float brilho = step(0.996, e) * smoothstep(0.05, 0.4, d.y) * noite;
		cor += vec3(0.9, 0.92, 1.0) * brilho * 0.8;
	}
	COLOR = cor;
}
