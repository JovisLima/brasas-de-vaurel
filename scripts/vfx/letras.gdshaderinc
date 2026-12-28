// Letras de sino, riscadas por conta: uma haste e dois ou três traços sorteados. Usadas no friso (friso.gdshader) e na ponte
// do colosso (ponte.gdshader). Precisa de comum.gdshaderinc antes (acaso).

// Distância de `p` até o traço de `a` a `b`.
float ao_risco(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float k = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * k);
}

// Distância até a letra número `n`, que ocupa -0,72 a 0,72 na altura e até ±0,75 de lado.
float ate_letra(vec2 p, float n) {
	float x = (acaso(n) - 0.5) * 0.5;
	float r = ao_risco(p, vec2(x, -0.72), vec2(x, 0.72));
	float s = acaso(n + 3.1);
	float lado = s > 0.5 ? 1.0 : -1.0;
	r = min(r, ao_risco(p, vec2(x, 0.68), vec2(x + 0.5 * lado, 0.15 + 0.4 * acaso(n + 1.7))));
	if (acaso(n + 5.3) > 0.35) {
		r = min(r, ao_risco(p, vec2(x, -0.1), vec2(x - 0.5 * lado, -0.6 * acaso(n + 9.1))));
	}
	if (acaso(n + 7.7) > 0.55) {
		r = min(r, ao_risco(p, vec2(x - 0.4, -0.7), vec2(x + 0.4, -0.7)));
	}
	return r;
}
