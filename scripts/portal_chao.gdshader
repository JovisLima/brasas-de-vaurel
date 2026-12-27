// Luz de um portal no chão em volta (scripts/portal_vfx.gd): uma caixa que pinta tudo o que está dentro dela
// (relevo, degraus, mato), lendo a profundidade da cena. Não é uma luz: custa pouco e aparece de dia, porque
// escurece um tiquinho o chão antes de somar a cor.
//   modo 0 = arco ou oval de pé: feixes que saem do portal e abrem em leque, dos dois lados
//   modo 1 = portal deitado (Fenda, volta à vila): clarão redondo com anéis correndo
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D prof : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D energia : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(1.0, 0.4, 0.08);
uniform vec3 cor_clara : source_color = vec3(1.0, 0.85, 0.6);
uniform int modo = 0;
uniform float larg = 0.92;      // metade da largura do portal
uniform float alcance = 4.2;    // até onde a luz chega
uniform float tras = 0.55;      // quanto da luz vai para trás do portal
uniform float semente = 0.0;
uniform float abertura = 1.0;
uniform float pulso = 0.0;

void fragment() {
	float z = textureLod(prof, SCREEN_UV, 0.0).x;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	vec3 mundo = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	// a caixa só gira e anda (sem escala): a inversa é a transposta
	vec3 l = transpose(mat3(MODEL_MATRIX)) * (mundo - MODEL_MATRIX[3].xyz);
	// parede em pé pega pouca luz e nenhum fio: o desenho é visto de cima e escorreria listrado pela pedra do lado
	vec3 nm = cross(dFdx(mundo), dFdy(mundo));
	float deitada = smoothstep(0.3, 0.75, abs(nm.y) / max(length(nm), 1e-6));
	float t = TIME + semente * 17.0;
	float luz;
	float fio;
	if (modo == 0) {
		float lado = sign(l.z);
		float d = abs(l.z);
		float meia = larg + d * 0.38;
		float s = l.x / meia;
		float leque = smoothstep(1.25, 0.35, abs(s));
		float longe = exp(-d * 2.6 / alcance) * smoothstep(alcance, alcance * 0.45, length(vec2(l.x * 0.8, d)));
		// feixes: os fios da textura ficam compridos na direção em que a luz corre
		fio = mix(0.3, textureLod(energia, vec2(d * 0.05 - t * 0.05, s * 0.45 + t * 0.012 * lado + semente), 1.0).g, deitada);
		float onda = 0.5 + 0.5 * sin(d * 2.6 - t * 2.2 + s * s * 1.6);
		luz = leque * longe * (0.30 + 0.75 * fio + 0.22 * onda) * (lado > 0.0 ? 1.0 : tras);
		luz += exp(-d * 6.0) * smoothstep(1.1, 0.85, abs(l.x) / larg) * 0.5;
	} else {
		float r = length(l.xz);
		float a = atan(l.z, l.x) / TAU;
		fio = mix(0.3, textureLod(energia, vec2(a * 3.0 + t * 0.05 + r * 0.05, r * 0.22 - t * 0.05 + semente), 1.0).g, deitada);
		float onda = pow(0.5 + 0.5 * sin(r * 5.0 - t * 2.4), 6.0);
		float fora = smoothstep(alcance, larg, r);
		luz = fora * fora * (0.28 + 0.6 * fio) + onda * fora * fora * 0.22;
	}
	// só o chão e o pé das coisas; paredes altas e copas ficam de fora
	luz *= smoothstep(1.5, 0.3, l.y) * smoothstep(-2.4, -1.0, l.y) * mix(0.4, 1.0, deitada);
	luz *= abertura * (1.0 + pulso * 1.3);
	if (luz < 0.004) {
		discard;
	}
	ALBEDO = mix(cor, cor_clara, fio * 0.22) * luz * 1.05;
	ALPHA = clamp(luz * 0.85, 0.0, 0.75);
}
