// Névoa de Vaurel pintada (auditoria 3, 20/12): o mar de névoa em volta da terra, a parede de névoa no
// limite e a tampa de névoa sobre o que foi engolido. Antes eram cores chapadas sem luz, iguais de dia e
// de noite: de noite a parede clara virava uma faixa cinza dura no horizonte e a borda do mar de névoa
// cortava o céu numa linha reta. Agora a cor segue a hora (main._update_lighting), a parede some para
// cima em fiapos, a tampa se desfaz na beira e o mar de névoa vira a cor do horizonte bem longe.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

// cor da névoa agora (rgb) e opacidade (a)
uniform vec4 cor : source_color = vec4(0.88, 0.9, 0.93, 0.9);
// cor do céu no horizonte (env.background_color): o mar de névoa termina nela, sem linha
uniform vec3 cor_longe : source_color = vec3(0.64, 0.7, 0.76);
// 0 = mar de névoa (plano), 1 = parede (cilindro de raio 1 e 90 m de altura), 2 = tampa (anel de raio 1 a 3)
uniform int forma = 0;
// mar de névoa: onde começa a virar horizonte e onde já é só horizonte (metros do centro do mapa)
uniform float longe_inicio = 650.0;
uniform float longe_fim = 1150.0;

varying vec3 mundo;
varying vec3 local;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

float nuvem(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.3 + vec2(5.2, 1.3)) * 0.3 + ruido(p * 5.1 + vec2(1.7, 9.2)) * 0.15;
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX;
}

void fragment() {
	vec3 c = cor.rgb;
	float a = cor.a;
	float t = TIME * 0.012;
	if (forma == 0) {
		// mar de névoa: manchas lentas de claro e escuro (pinceladas) e, longe, a cor do horizonte
		float n = nuvem(mundo.xz * 0.012 + vec2(t, t * 0.4));
		c *= 0.93 + 0.14 * n;
		float f = smoothstep(longe_inicio, longe_fim, length(mundo.xz));
		c = mix(c, cor_longe, f);
		a = mix(a, 1.0, f);
	} else if (forma == 1) {
		// parede: densa no pé, some para cima em fiapos que andam devagar (sem borda reta no alto)
		float ang = atan(local.z, local.x);
		float alto = clamp((local.y + 45.0) / 90.0, 0.0, 1.0);
		float n = nuvem(vec2(ang * 9.0 + t * 3.0, alto * 3.0 - t * 2.0));
		float topo = 0.42 + 0.3 * n;
		a *= 1.0 - smoothstep(topo - 0.3, topo + 0.08, alto);
		a *= smoothstep(0.0, 0.08, alto);
		c *= 0.94 + 0.1 * n;
	} else {
		// tampa: espessa perto da parede, rala e esfiapada na beira de fora
		float r = length(local.xz);
		float n = nuvem(mundo.xz * 0.03 + vec2(t, -t));
		a *= 0.7 + 0.3 * n;
		a *= 1.0 - smoothstep(2.0, 3.0, r + (n - 0.5) * 0.5);
		c *= 0.95 + 0.08 * n;
	}
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
