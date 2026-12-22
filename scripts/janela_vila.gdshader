// Luz de vela numa janela da vila: o vidro aceso, com os caixilhos no escuro. `forma` 0 = quatro
// vidros quadrados, 1 = janela redonda.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform float forma = 0.0;
uniform float aceso = 0.0;
uniform vec3 cor : source_color = vec3(1.0, 0.62, 0.24);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float dentro = forma > 0.5 ? smoothstep(1.0, 0.86, length(p)) : smoothstep(1.0, 0.92, max(abs(p.x), abs(p.y)));
	float cruz = min(abs(p.x), abs(p.y));
	float vidro = dentro * smoothstep(0.07, 0.13, cruz);
	// mais claro no meio de baixo, onde a vela está; treme de leve
	float vela = 1.25 - 0.55 * length(p - vec2(0.15, 0.35));
	float treme = 0.94 + 0.06 * sin(TIME * 7.0 + NODE_POSITION_WORLD.x * 5.0) * sin(TIME * 3.1 + NODE_POSITION_WORLD.z);
	ALBEDO = cor * vela * treme * 1.35;
	ALPHA = vidro * aceso * 0.92;
}
