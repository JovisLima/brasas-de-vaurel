// A tela de quem apanhou: tinta escura e vermelha que entra pelas beiras, rasgada como pincel seco, e recua. Só visual.
// Uso: combate.borda_de_dano. `forca` 0 some, 1 o golpe mais forte.
shader_type canvas_item;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;
uniform float forca : hint_range(0.0, 1.0) = 0.0;
uniform float semente = 0.0;
uniform vec3 cor_viva : source_color = vec3(0.62, 0.05, 0.02);
uniform vec3 cor_funda : source_color = vec3(0.12, 0.005, 0.01);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float larg = SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;  // proporção da tela, para o rasgo não esticar
	vec2 uv = vec2(UV.x * larg, UV.y);
	float n = texture(ruidos, uv * 0.42 + semente).b;
	float n2 = texture(ruidos, uv * 1.35 - semente).b;
	// fios que correm da beira para o meio
	float ang = atan(p.y, p.x);
	float fios = texture(ruidos, vec2(ang * 0.55 + semente, length(p) * 0.16)).g;
	float beira = mix(max(abs(p.x), abs(p.y)), length(p) * 0.74, 0.5);
	float dentro = 1.0 - beira - (n - 0.5) * 0.3 - (n2 - 0.5) * 0.12 - (fios - 0.5) * 0.26;
	float ate = 0.05 + 0.3 * forca;  // até onde a tinta entra
	float massa = 1.0 - smoothstep(ate * 0.35, ate, dentro);
	float funda = 1.0 - smoothstep(-0.05, ate * 0.55, dentro);
	vec3 cor = mix(cor_viva, cor_funda, funda * 0.8);
	COLOR = vec4(cor, massa * (0.55 + 0.35 * funda) * smoothstep(0.0, 0.35, forca));
}
