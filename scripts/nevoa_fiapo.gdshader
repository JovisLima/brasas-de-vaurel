// Fiapos de névoa baixa no vão em volta da vila (vida_mapa._nuvens_do_vao). Antes eram discos com
// degradê redondo: de cima pareciam bolas de algodão e, com a câmera baixa, viravam riscos brancos
// retos no horizonte (o disco visto de lado). Agora: forma esfiapada por ruído, somem quando vistos de
// lado e se desfazem onde encostam no chão ou numa pedra (sem a linha de corte). Também se abrem perto da
// câmera: em volta do jogador, onde se luta, a névoa não pode tapar o chão nem os inimigos.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 cor : source_color = vec4(0.88, 0.9, 0.93, 0.7);
uniform float semente = 0.0;
uniform sampler2D prof : hint_depth_texture, filter_nearest;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 c = UV - 0.5;
	float t = TIME * 0.02;
	float n = ruido(UV * 3.0 + vec2(semente, t)) * 0.6 + ruido(UV * 7.0 - vec2(t, semente)) * 0.4;
	// forma: mancha alongada e tremida, mais rala no meio da borda
	float r = length(c * vec2(1.0, 1.6)) * 2.0 + (n - 0.5) * 0.55;
	float a = cor.a * (1.0 - smoothstep(0.25, 0.95, r)) * (0.6 + 0.4 * n);
	// vista de lado some (era o risco reto no horizonte)
	a *= smoothstep(0.12, 0.55, abs(dot(NORMAL, VIEW)));
	// encostando no chão: some aos poucos (1,5 m)
	float d = texture(prof, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	a *= clamp((VERTEX.z - v.z) / 1.5, 0.0, 1.0);
	// na câmera do jogo o personagem fica a uns 12 a 26 m
	a *= smoothstep(16.0, 44.0, length(VERTEX));
	ALBEDO = cor.rgb * (0.95 + 0.08 * n);
	ALPHA = clamp(a, 0.0, 1.0);
}
