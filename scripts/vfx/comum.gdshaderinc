// Comum às peças 3D de efeito (scripts/vfx_malhas.gd): relógio, chão do mapa, curvas e sorteio. Só visual.
global uniform sampler2D fosco_altura;
global uniform vec4 fosco_area_altura;

uniform float t = 0.0;      // segundos desde que a peça nasceu (Tween do vfx_malhas)
uniform float segue = 0.0;  // 1 = a malha acompanha o relevo; 0 = fica na altura em que nasceu
uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // R riscos finos, G riscos largos, B nuvem, A veios

// Altura do chão em (x, z) do mundo; fora do mapa, ou sem `segue`, devolve `base`.
float chao_em(vec2 xz, float base) {
	vec2 uv = (xz - fosco_area_altura.xy) * fosco_area_altura.z;
	vec2 dentro = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return mix(base, textureLod(fosco_altura, uv, 0.0).r, segue * fosco_area_altura.w * dentro.x * dentro.y);
}

// Ruído em volta de um ponto (u pelo ângulo, `rep.x` vezes por volta; `rep.y` vezes por raio); `passo` = fwidth(r). O
// nível da textura sai do raio: pela derivada do ângulo, a emenda da volta vira um risco.
vec4 em_volta(vec2 uv, float r, float passo, vec2 rep) {
	float l = max(rep.x / (6.28318 * max(r, 0.03)), rep.y) * passo * 512.0;
	return textureLod(ruidos, uv, clamp(log2(max(l, 1.0)), 0.0, 7.0));
}

// 0→1 rápido e freando.
float sai(float k) {
	float q = 1.0 - clamp(k, 0.0, 1.0);
	return 1.0 - q * q * q;
}

// 0→1 passando ~12% do ponto e voltando.
float mola(float k) {
	float q = clamp(k, 0.0, 1.0) - 1.0;
	return 1.0 + 2.9 * q * q * q + 1.9 * q * q;
}

float acaso(float n) {
	return fract(sin(n * 91.345 + 47.853) * 43758.5453);
}

vec3 gira(vec3 v, vec3 eixo, float ang) {
	return v * cos(ang) + cross(eixo, v) * sin(ang) + eixo * dot(eixo, v) * (1.0 - cos(ang));
}
