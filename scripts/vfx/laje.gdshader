// Chão quebrado: as lajes de assets/efeitos/malhas/lajes.res saltam, tombam para fora e assentam. Só visual.
// O tampo leva a cor do chão do lugar; o lado é terra e pedra, aceso por baixo enquanto a rachadura está quente.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
stencil_mode write, compare_always, 1;  // dura pouco e é do golpe: a silhueta do jogador não sai por cima (silhueta.gdshader)
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/materia.gdshaderinc"

uniform vec2 raio = vec2(3.0, 3.0);  // meio-tamanho em x e z (m): diferente nos dois, a quebra fica comprida
uniform float grossura = 0.35;       // m
uniform float ergue = 0.5;           // m, na crista
uniform float inclina = 0.55;        // rad, na crista
uniform float crista = 0.6;          // onde fica a crista (0 centro, 1 beira)
uniform float falta = 0.16;          // fração das lajes que não aparece (beira irregular)
uniform vec2 arco = vec2(0.0, 7.0);  // só as lajes nesta direção (rad) ± abertura (rad)
uniform float vida = 1.6;
uniform float some = 0.6;
uniform float esfria = 0.8;
uniform vec3 cor_chao : source_color = vec3(0.3, 0.27, 0.22);

varying vec3 v_p;
varying vec3 v_mundo;
varying vec4 v_q;
varying vec2 v_estado;  // calor, tampo

void vertex() {
	vec2 c = CUSTOM0.xz;
	float s = CUSTOM0.w;
	float d = length(c);
	vec2 dir = d > 0.02 ? c / d : vec2(1.0, 0.0);
	float idade = t - d * 0.1 - s * 0.035;
	float k = clamp(idade / 0.12, 0.0, 1.0);
	float perfil = exp(-pow((d - crista) / 0.3, 2.0)) * (0.25 + 1.25 * s);
	// salta mais alto do que fica e assenta com um quique curto
	float pulo = idade > 0.0 ? exp(-idade * 7.0) * abs(cos(idade * 13.0)) * k : 0.0;
	float alto = (0.06 + 0.05 * s + ergue * perfil) * k + (0.25 + 0.5 * s) * ergue * pulo * 1.5;
	float ang = inclina * perfil * (d < crista ? 0.8 : -1.0) * (0.55 + 0.9 * acaso(s * 7.0)) * k;
	ang += (s - 0.5) * 0.7 * pulo;
	vec3 q = VERTEX - vec3(c.x, 0.0, c.y);
	v_q = vec4(COLOR.r * min(raio.x, raio.y), COLOR.g, 1.0 + VERTEX.y, COLOR.a);
	v_estado = vec2(exp(-max(idade, 0.0) / esfria), step(-0.02, VERTEX.y));
	q *= vec3(raio.x, grossura * (0.7 + 0.8 * s), raio.y) * vec3(0.96, 1.0, 0.96);
	v_p = q + vec3(c.x * raio.x, 0.0, c.y * raio.y);
	float r = dot(q.xz, dir);
	vec2 resto = q.xz - dir * r;
	float r2 = r * cos(ang) - q.y * sin(ang);
	q.y = r * sin(ang) + q.y * cos(ang);
	q.xz = resto + dir * r2;
	q = gira(q, vec3(dir.x, 0.0, dir.y), (acaso(s * 13.0) - 0.5) * inclina * 0.9 * perfil * k);
	float f = clamp((t - vida - s * 0.25) / some, 0.0, 1.0);
	alto -= f * f * (alto + grossura * 1.2);
	vec2 no_plano = c * raio * (1.0 + 0.05 * k * perfil);
	vec3 no = MODEL_MATRIX[3].xyz;
	float base = chao_em(no.xz + (mat3(MODEL_MATRIX) * vec3(no_plano.x, 0.0, no_plano.y)).xz, no.y) - no.y;
	VERTEX = vec3(no_plano.x, base + alto, no_plano.y) + q;
	float da = abs(mod(atan(c.y, c.x) - arco.x + 3.14159, 6.28318) - 3.14159);
	// beira irregular: a quebra avança mais para uns lados que para outros e faltam placas soltas
	float volta = atan(c.y, c.x);
	float ate = 1.0 - falta * (0.9 + 0.9 * sin(volta * 3.0 + acaso(MODEL_MATRIX[3].x) * 6.0) + 0.6 * sin(volta * 5.0 + 1.7));
	bool falhou = d > ate || acaso(s * 31.0) < falta * smoothstep(0.2, 0.9, d) * 1.6;
	if (idade <= 0.0 || f >= 1.0 || da > arco.y || falhou) {
		VERTEX = vec3(0.0, -3.0, 0.0);
	}
	v_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 nv = faceta(dFdx(VERTEX), dFdy(VERTEX), VIEW);
	NORMAL = dot(nv, VIEW) < 0.0 ? -nv : nv;
	vec3 np = faceta(dFdx(v_p), dFdy(v_p), vec3(0.0, 1.0, 0.0));
	vec3 olho = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	np = dot(np, olho) < 0.0 ? -np : np;
	vec3 alb;
	vec3 emi;
	float rug;
	float esp;
	float metal;
	// de lado a laje é a matéria do golpe; o pé dela é o fundo da rachadura
	pintar(v_p, np, olho, v_q, v_estado.x, TIME, alb, emi, rug, esp, metal);
	float n1 = texture(ruidos, v_mundo.xz * 0.09).b;
	float n2 = texture(ruidos, v_mundo.xz * 0.31).b;
	float n3 = texture(ruidos, v_mundo.xz * 0.83).b;
	float risca = texture(ruidos, v_mundo.xz * 0.27 + v_q.a).a;
	vec3 tampo = cor_chao * (0.62 + 0.4 * n1 + 0.34 * n2 + 0.3 * (n3 - 0.5) + 0.3 * (v_q.g - 0.5));
	// terra revirada em manchas, riscos finos de quebra e a quina lascada, mais clara
	tampo = mix(tampo, mix(cor_a, cor_b, 0.45 + 0.4 * n3), smoothstep(0.55, 0.8, n2 * 0.6 + n3 * 0.4) * 0.7);
	tampo *= 1.0 - 0.55 * smoothstep(0.9, 0.98, risca);
	float beira = 1.0 - smoothstep(0.02, 0.2, v_q.r + (n3 - 0.5) * 0.2);
	tampo = mix(tampo, cor_b * 1.3, beira * 0.6);
	float cima = smoothstep(0.93, 0.99, v_estado.y);
	// a luz do meio do golpe lambe o tampo das de perto
	float lambe = v_estado.x * v_estado.x * exp(-dot(v_p.xz / raio, v_p.xz / raio) * 3.5);
	ALBEDO = mix(alb, tampo, cima);
	EMISSION = emi * (1.0 - cima) + cor_luz * tampo * lambe * cima * 1.6 * brilho;
	ROUGHNESS = mix(rug, 0.96, cima);
	SPECULAR = mix(esp, 0.05, cima);
	METALLIC = metal * (1.0 - cima);
}
