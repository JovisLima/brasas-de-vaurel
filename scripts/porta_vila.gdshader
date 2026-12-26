// O que se vê pela porta aberta de uma casa da vila: a sala escura com o fogo aceso lá no fundo. Em cima a
// porta é arredondada, como as do modelo. `aberta` vai de 0 (fechada, não aparece nada) a 1.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float aberta = 0.0;
uniform float arco = 0.45;
uniform vec3 cor : source_color = vec3(1.0, 0.62, 0.24);
uniform vec3 sala : source_color = vec3(0.13, 0.07, 0.035);

void fragment() {
	vec2 p = UV;
	p.x = p.x * 2.0 - 1.0;
	// batente: some o que passa do arco
	float y = 1.0 - p.y;
	float topo = 1.0 - arco * (1.0 - sqrt(max(1.0 - p.x * p.x, 0.0)));
	if (y > topo || aberta < 0.01) {
		discard;
	}
	float treme = 0.9 + 0.1 * sin(TIME * 6.3 + NODE_POSITION_WORLD.x * 5.0) * sin(TIME * 2.7 + NODE_POSITION_WORLD.z);
	// clarão do fogo no fundo da sala e a luz que ele joga no chão
	float fogo = exp(-3.2 * length((p - vec2(0.25, 0.62)) * vec2(0.8, 1.2)));
	float chao = smoothstep(0.72, 1.0, p.y) * 0.55;
	float borda = smoothstep(1.0, 0.8, abs(p.x)) * smoothstep(topo, topo - 0.12, y);
	ALBEDO = mix(sala, cor * 1.3, clamp((fogo + chao) * treme, 0.0, 1.0)) * mix(0.45, 1.0, borda) * aberta;
}
