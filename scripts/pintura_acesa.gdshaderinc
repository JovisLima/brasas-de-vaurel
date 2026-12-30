// O que acende na pintura dos monstros (olhos, brasa, vitral): quanto este ponto da textura brilha, de 0 a 1. É a mesma
// conta na pele de sempre (inimigo_tripo), na morte (vfx/corpo_morte) e na dos elementos (vfx/colosso_corpo).
// qual: 0 = lilás; 1 = brasa; 2 = azul de gelo (olhos e vitrais do Carapaçu; a neve, quase branca, fica de fora); 3 = brasa em
// pedra alaranjada (Eco): só o laranja quase sem azul, que a rocha nunca tem; 4 = lilás em veios finos numa pele escura,
// com brasa pintada também (O Silêncio): acende desde a beira apagada do veio, que de longe é o que sobra dele.
float pintura_acesa(vec3 c, int qual) {
	float forte = max(c.r, max(c.g, c.b));
	if (qual == 0) {
		return step(c.r + 0.12, c.b) * smoothstep(0.55, 0.8, forte);
	}
	if (qual == 1) {
		// laranja forte: muito vermelho, pouco azul
		return smoothstep(0.25, 0.45, c.r - c.b) * smoothstep(0.5, 0.8, forte);
	}
	if (qual == 3) {
		return smoothstep(0.13, 0.07, c.b / max(c.r, 0.01)) * smoothstep(0.4, 0.6, c.r);
	}
	if (qual == 4) {
		return smoothstep(0.06, 0.15, c.b - c.r) * smoothstep(0.16, 0.5, c.b);
	}
	return max(smoothstep(0.26, 0.4, c.b - c.r) * smoothstep(0.3, 0.45, c.b), smoothstep(0.85, 0.95, c.g) * smoothstep(0.12, 0.3, c.b - c.r));
}

// A brasa pintada no corpo de quem acende em azul (o rombo nas costas do Carapaçu) ou em lilás (o rasgo nas do Silêncio):
// queima na própria cor.
float pintura_brasa(vec3 c, int qual) {
	return qual == 2 || qual == 4 ? smoothstep(0.28, 0.5, c.r - c.b) * smoothstep(0.3, 0.55, c.r) : 0.0;
}
