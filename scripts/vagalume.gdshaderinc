// O desenho de um ponto de luz vivo (vaga-lume, fagulha de gelo), da família das orbes: ponto claro no meio, corpo cheio da
// cor, um halo curto que morre antes da borda do quadro e, no auge da piscada, quatro pontas finas.
// Usado por vagalume.gdshader (MultiMesh de fauna_viva.gd) e vagalume_ar.gdshader (partículas).
vec4 ponto_vivo(vec2 uv, vec3 cor, float pisca) {
	vec2 p = (uv - 0.5) * 2.0;
	float d = length(p);
	float fim = smoothstep(1.0, 0.72, d);
	float halo = exp(-d * d * 7.0) * 0.5;
	float corpo = smoothstep(0.3, 0.14, d);
	float miolo = smoothstep(0.15, 0.03, d);
	// as pontas só abrem perto do auge
	float abre = smoothstep(0.55, 1.0, pisca);
	vec2 q = abs(p);
	float pontas = max(exp(-q.x * 26.0) * smoothstep(0.95 * abre, 0.0, q.y), exp(-q.y * 26.0) * smoothstep(0.6 * abre, 0.0, q.x)) * abre;
	vec3 clara = mix(cor, vec3(1.0), 0.6);
	vec3 viva = mix(cor, cor * cor, 0.75);
	vec3 c = viva * (halo * 0.55 + corpo * 0.95 + pontas * 0.8) + clara * miolo * 1.2;
	return vec4(c, clamp(corpo * 0.6 + halo * 0.25, 0.0, 1.0)) * fim;
}
