// Terra, areia, neve, cinza ou água que o golpe joga para cima e para fora: a mesma folha em pontas de petala.gdshader,
// mas de matéria opaca, que recebe a luz da cena (de noite não brilha), sobe, tomba e se rasga. Só visual.
// Uso: vfx_malhas.jato.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform sampler2D pontas : filter_linear, repeat_enable;  // vfx_petalas.png: R chama, G lasca larga, B agulha, A onda
uniform vec4 qual = vec4(0.0, 1.0, 0.0, 0.0);
uniform float raio = 3.0;        // m, na ponta mais comprida
uniform float altura = 2.0;      // m
uniform float boca = 0.3;        // raio no pé, como fração
uniform float curva = 1.3;
uniform float sobe = 0.7;
uniform float petalas = 2.0;
uniform vec2 pende = vec2(0.0);
uniform float abre = 0.12;
uniform float dura = 0.6;
uniform float cai = 0.8;         // quanto a ponta desce até o fim (1 = volta ao chão)
uniform float semente = 0.0;
uniform float arco = 1.0;        // fração da volta
uniform float alfa = 0.95;
uniform float calor = 0.0;       // luz do golpe no pé, nos primeiros quadros
uniform vec3 cor_clara : source_color = vec3(0.6, 0.52, 0.42);
uniform vec3 cor_escura : source_color = vec3(0.2, 0.16, 0.12);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);

void vertex() {
	float g = sai(t / abre) * (0.92 + 0.2 * clamp(t / dura, 0.0, 1.0));
	float idade = clamp(t / dura, 0.0, 1.0);
	vec3 no = MODEL_MATRIX[3].xyz;
	float v = UV.y;
	float a = (UV.x - 0.5) * 6.28318 * arco + semente;
	// cada gomo tem o seu tamanho: a beira não fica em roda perfeita
	float s = 0.72 + 0.5 * texture(ruidos, vec2(UV.x * 0.9 * arco + semente, 0.37)).b;
	float r = raio * mix(boca, 1.0, pow(v, curva)) * g * mix(1.0, s, v);
	float y = altura * pow(v, sobe) * g * mix(1.0, s, v);
	y -= altura * cai * v * v * idade * idade * 1.1;
	VERTEX = vec3(cos(a) * r + pende.x * v * g, 0.0, sin(a) * r + pende.y * v * g);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = max(y, 0.0) + chao_em(m.xz, no.y) - no.y + 0.04;
}

void fragment() {
	float ponta = dot(texture(pontas, vec2(UV.x * petalas + semente, 0.5)), qual);
	float risco = texture(ruidos, vec2(UV.x * 2.6 * arco + semente, UV.y * 0.4 - t * 0.55)).r;
	float largo = texture(ruidos, vec2(UV.x * 2.0 * arco + semente * 2.0, UV.y * 0.25 - t * 0.35)).g;
	float bolo = texture(ruidos, vec2(UV.x * 3.0 * arco, UV.y * 0.7 - t * 0.4) + semente).b;
	float idade = clamp(t / dura, 0.0, 1.0);
	float v = UV.y / mix(0.45, 1.0, ponta);
	float grumo = texture(ruidos, vec2(UV.x * 7.0 * arco + semente, UV.y * 1.7 - t * 0.7)).b;
	float corpo = 1.0 - smoothstep(0.6, 1.0, v + (0.5 - risco) * 0.4 + (0.5 - bolo) * 0.4 + (0.5 - grumo) * 0.3);
	float corte = smoothstep(0.08, 1.0, idade) * 1.55 - (1.0 - UV.y) * 0.35;
	float vivo = smoothstep(corte - 0.16, corte + 0.12, risco * 0.2 + largo * 0.25 + bolo * 0.3 + grumo * 0.25);
	float a = corpo * vivo * (1.0 - smoothstep(0.85, 1.0, idade));
	vec3 nv = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	nv = dot(nv, VIEW) < 0.0 ? -nv : nv;
	a *= smoothstep(0.02, 0.25, abs(dot(nv, VIEW)));   // de perfil a folha vira um risco duro
	NORMAL = normalize(nv + vec3(grumo - 0.5, bolo - 0.5, 0.0) * 1.6);
	ALBEDO = mix(cor_escura, cor_clara, smoothstep(0.2, 0.9, risco * 0.28 + grumo * 0.36 + bolo * 0.3 + v * 0.3 - idade * 0.1));
	EMISSION = cor_luz * calor * exp(-t / 0.09) * (1.0 - smoothstep(0.0, 0.7, v)) * (0.4 + risco);
	ALPHA = clamp(a * alfa * smoothstep(0.0, 0.04, UV.y), 0.0, 1.0);
}
