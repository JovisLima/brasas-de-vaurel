// Peças que crescem do corpo dos colossos elementais (cristais, rochas, corais, garras de sombra): malha única presa
// aos mesmos ossos. Uso: scripts/pele_elemental.gd. Só visual.
// CUSTOM0: posição de repouso (xyz) e largura da peça em metros (w). UV2: altura na peça (0 pé, 1 ponta) e o jeito dela
// (0 = presa; 0 a 1 = tentáculo que ondula; 2 a 3 = pedra solta no ar; a fração é o sorteio).
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/materia.gdshaderinc"

uniform float metros = 12.0;
uniform float calor_base = 0.3;
uniform float musgo = 0.0;
uniform vec3 cor_musgo : source_color = vec3(0.2, 0.24, 0.1);
uniform vec3 cor_ponta : source_color = vec3(1.0);
uniform float ponta = 0.0;     // o quanto a ponta acende (coral, para-raios)
uniform bool facetas = true;
uniform vec3 est = vec3(0.0);
uniform float apanhou = 0.0;
uniform float preparo = 0.0;

varying vec3 v_p;
varying vec4 v_q;

#ifdef MORTE
#include "res://scripts/vfx/colosso_desfaz.gdshaderinc"
#endif

void vertex() {
	v_p = CUSTOM0.xyz * metros;
	v_q = vec4(COLOR.r * CUSTOM0.w, COLOR.g, UV2.x, COLOR.a);
	float s = fract(UV2.y) * 40.0;
	vec3 mexe = vec3(0.0);
	if (UV2.y >= 2.0) {
		// pedra solta: sobe e desce devagar em volta do corpo
		mexe = vec3(sin(TIME * 0.5 + s) * 0.012, sin(TIME * 0.9 + s * 1.7) * 0.018, cos(TIME * 0.45 + s) * 0.012);
	} else if (UV2.y > 0.0) {
		float k = UV2.x * UV2.x;
		mexe = vec3(sin(TIME * 1.1 + s + UV2.x * 3.0), 0.6 * cos(TIME * 0.8 + s * 1.3 + UV2.x * 2.0), sin(TIME * 0.9 + s * 0.7 + UV2.x * 2.6)) * 0.03 * k;
	}
	VERTEX = VERTEX + mexe;
#ifdef MORTE
	FIM_VERTICE
#endif
}

void fragment() {
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 nv = faceta(px, py, VIEW);
	nv = dot(nv, VIEW) < 0.0 ? -nv : nv;
	if (facetas) {
		NORMAL = nv;
	}
	// quem olha, no espaço da peça em repouso: o plano do triângulo é o mesmo nos dois espaços
	vec3 rx = dFdx(v_p);
	vec3 ry = dFdy(v_p);
	vec3 np = faceta(rx, ry, vec3(0.0, 1.0, 0.0));
	float a = dot(px, px);
	float b = dot(px, py);
	float c = dot(py, py);
	float det = max(a * c - b * b, 1e-12);
	float vx = dot(VIEW, px);
	float vy = dot(VIEW, py);
	vec3 olho = rx * ((c * vx - b * vy) / det) + ry * ((a * vy - b * vx) / det);
	float comp = length(olho);
	float reto = clamp(dot(VIEW, nv), 0.0, 1.0);
	olho = (comp > 0.0001 ? olho / comp * sqrt(1.0 - reto * reto) : vec3(0.0)) + np * reto;
	vec3 alb;
	vec3 emi;
	float rug;
	float esp;
	float metal;
	float calor = clamp(calor_base * (0.8 + 0.25 * sin(TIME * 1.4 + v_q.a * 20.0)) + est.y * 0.45 + preparo * 0.7, 0.0, 1.4);
	pintar(v_p, np, olho, vec4(v_q.r, v_q.g, 0.25 + 0.75 * v_q.b, v_q.a), calor, TIME, alb, emi, rug, esp, metal);
	if (musgo > 0.0) {
		vec2 uvp = uv_face(v_p, np);
		float g = texture(ruidos, uvp * 0.5).b;
		float pega = (INV_VIEW_MATRIX * vec4(nv, 0.0)).y + (g - 0.5) * 1.1;
		float tufo = 0.55 + g;
		if (nitido > 0.0) {
			// rocha de perto: trincas escuras, grão e musgo em tufos por cima
			float fino = texture(ruidos, uvp * 1.7 + 0.21).b;
			alb *= (0.62 + 0.76 * fino) * mix(1.0, 0.4, smoothstep(0.66, 0.92, texture(ruidos, uvp * 0.3 + v_q.a).a));
			pega += (fino - 0.5) * 0.6;
			tufo = 0.3 + 1.3 * fino;
		}
		alb = mix(alb, cor_musgo * tufo, smoothstep(0.35, 0.75, pega) * musgo);
	}
	emi += cor_ponta * ponta * smoothstep(0.55, 1.0, v_q.b) * (0.6 + 0.4 * sin(TIME * 2.0 + v_q.a * 30.0));
	float beira = pow(1.0 - reto, 1.6);
#ifdef MORTE
	float altura = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	vec2 uv = uv_face(v_p, np);
	desfazer(altura, texture(ruidos, uv * 0.12 + 0.5).b, texture(ruidos, uv * 0.17).a, FRONT_FACING, alb, emi);
	if (!rachar(true, 0.5, alb, emi)) {
		discard;
	}
#else
	emi += (alb * 1.3 + vec3(0.08) + vec3(1.0, 0.93, 0.85) * beira * 0.8) * apanhou + cor_luz * preparo * beira * 0.7;
#endif
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = rug;
	SPECULAR = esp;
	METALLIC = metal;
}
