// Chuva num MultiMesh só (scripts/tempo.gd): cada cópia é um risco fino que cai em volta de `centro` e dá a volta
// na caixa. O lugar de cada pingo é preso ao mundo: andar não arrasta a chuva junto. Nada roda na CPU.
// O vendaval usa o mesmo desenho para os grãos de areia, com `queda` de lado e riscos mais curtos e grossos.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform vec3 centro = vec3(0.0);
uniform vec3 caixa = vec3(40.0, 18.0, 34.0);
uniform vec3 queda = vec3(1.6, -21.0, 0.7);
uniform vec3 cor : source_color = vec3(0.72, 0.8, 0.88);
uniform float grosso = 0.009;
uniform vec2 tamanho = vec2(0.45, 1.0);
uniform float opaco = 0.5;
// 0 a 1: a chuva engrossa e afina aos poucos (cópias a mais somem)
uniform float forca = 1.0;
varying float claro;

vec3 sorteio(float n) {
	return fract(sin(vec3(n * 12.9898, n * 78.233, n * 37.719) + vec3(0.7, 2.3, 5.1)) * vec3(43758.5453, 22578.1459, 19642.3490));
}

void vertex() {
	vec3 s = sorteio(float(INSTANCE_ID) * 0.137 + 1.0);
	vec3 s2 = sorteio(float(INSTANCE_ID) * 0.071 + 9.0);
	vec3 vel = queda * mix(0.85, 1.2, s2.x);
	vec3 canto = centro - caixa * 0.5;
	vec3 p = canto + mod(s * caixa + vel * TIME - canto, caixa);
	vec3 para_cam = CAMERA_POSITION_WORLD - p;
	float dist = length(para_cam);
	vec3 eixo = normalize(vel);
	vec3 lado = normalize(cross(eixo, para_cam / max(dist, 0.01)));
	// fino de verdade; longe, nunca menos que um fio de pixel (e aí perde força em vez de sumir)
	float largura = grosso;
	float minimo = dist * 1.1 / (VIEWPORT_SIZE.y * abs(PROJECTION_MATRIX[1][1]));
	float usa = max(largura, minimo);
	float comprido = mix(tamanho.x, tamanho.y, s2.y);
	p += lado * VERTEX.x * usa * 2.0 + eixo * VERTEX.y * comprido;
	claro = mix(0.35, 1.0, s2.z) * clamp(largura / usa, 0.35, 1.0);
	// colado na câmera vira palito: some de perto; some também na beira da caixa
	claro *= smoothstep(3.0, 8.0, dist);
	claro *= step(s.x, forca);
	vec2 beira = abs(p.xz - centro.xz) / (caixa.xz * 0.5);
	claro *= 1.0 - smoothstep(0.75, 1.0, max(beira.x, beira.y));
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// rastro: forte na ponta de baixo, some para cima; macio dos lados
	float ponta = smoothstep(1.0, 0.75, UV.y) * smoothstep(0.0, 0.85, UV.y);
	float meio = 1.0 - abs(UV.x - 0.5) * 2.0;
	ALBEDO = cor;
	ALPHA = claro * ponta * smoothstep(0.0, 0.6, meio) * opaco;
}
