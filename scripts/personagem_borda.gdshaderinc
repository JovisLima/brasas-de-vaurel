// Luz de contorno do jogador: a borda fria do céu na cabeça, nos ombros e nas costas, que não depende da luz da cena.
// É a mesma conta do "contraluz" dos bichos (inimigo_tripo.gdshader), para cavaleiro e montaria lerem como um só.
// Quem manda a força é o jogador (player.gd `clarear`): zero no lobby e nos retratos, fraca de dia, cheia de noite.
uniform float borda : hint_range(0.0, 2.0) = 0.0;
uniform vec3 cor_borda : source_color = vec3(0.62, 0.68, 0.9);

float borda_de_luz(vec3 normal, vec3 vista, mat4 da_camera) {
	float beira = pow(1.0 - clamp(dot(normal, vista), 0.0, 1.0), 2.5);
	float de_cima = 0.45 + 0.55 * clamp((da_camera * vec4(normal, 0.0)).y, 0.0, 1.0);
	return clamp(beira * de_cima * borda, 0.0, 1.0);
}
