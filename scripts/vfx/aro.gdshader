// O beiço de um sino, arrancado pela pancada: um aro de bronze que salta, alarga, roda como moeda que cai e se parte em gomos.
// Malha `aro`: UV = (volta, meio do gomo) de 0 a 1; UV2 = seção (para fora, para cima) em espessuras; COLOR como em `solto`.
// Só visual. Uso: vfx_malhas.aro.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/materia.gdshaderinc"

uniform float de = 1.0;          // m: raio em que nasce
uniform float ate = 3.0;         // m: raio em que para de abrir
uniform float abre = 0.3;        // s
uniform float grosso = 0.35;     // m da seção
uniform float pula = 1.6;        // m
uniform float inclina = 0.5;     // rad do primeiro tombo
uniform float voltas = 1.4;      // giros por segundo do ponto que encosta no chão
uniform float quebra = 0.8;      // s
uniform float vida = 1.9;        // s
uniform float calor = 0.8;
uniform float semente = 0.0;

varying vec3 v_p;
varying vec4 v_q;
varying float v_fim;             // m até a ponta do gomo
varying float v_solto;           // 0 inteiro, 1 partido

const float GOMOS = 12.0;

vec3 roda_moeda(vec3 p, float raio_agora, float tempo) {
	// o eixo do tombo gira cada vez mais depressa enquanto o tombo diminui; o ponto mais baixo encosta no chão
	float k = clamp(tempo / quebra, 0.0, 1.0);
	float ang = inclina * (1.0 - 0.75 * k) * smoothstep(0.0, 0.1, tempo);
	float fi = semente * TAU + TAU * voltas * tempo * (1.0 + 0.9 * k);
	vec3 eixo = vec3(cos(fi), 0.0, sin(fi));
	p = gira(p, eixo, ang);
	float no_ar = pula * 4.0 * clamp(tempo / (quebra * 0.7), 0.0, 1.0) * (1.0 - clamp(tempo / (quebra * 0.7), 0.0, 1.0));
	p.y += sin(ang) * raio_agora + grosso * 0.5 + no_ar;
	return p;
}

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	float a = UV.x * TAU;
	float ac = UV.y * TAU;
	float r = mix(de, ate, sai(t / abre));
	float inteiro = min(t, quebra);
	float id = floor(UV.y * GOMOS);
	float nasce = sai(t / 0.09);
	float g = grosso * nasce;
	vec3 dir = vec3(cos(a), 0.0, sin(a));
	vec3 dirc = vec3(cos(ac), 0.0, sin(ac));
	vec3 p = dir * (r + UV2.x * g) + vec3(0.0, UV2.y * g, 0.0);
	vec3 c = dirc * r;
	vec3 solta = p - c;
	float s = max(t - quebra, 0.0);
	v_solto = smoothstep(0.0, 0.06, s);
	if (s > 0.0) {
		vec3 eixo = normalize(vec3(acaso(id + semente) - 0.5, 0.35 * (acaso(id + 5.0) - 0.5), acaso(id + 9.0) - 0.5) + dirc * 0.2);
		float q = acaso(id * 3.1 + semente * 7.0);
		vec3 v = dirc * (2.0 + 4.0 * q) + vec3(0.0, 3.0 + 4.5 * acaso(id * 1.7 + 2.0), 0.0);
		vec3 base = roda_moeda(c, r, quebra);
		float queda = (v.y + sqrt(v.y * v.y + 2.0 * 24.0 * max(base.y, 0.05))) / 24.0;  // s até tocar o chão
		float u = min(s, queda);
		float quica = max(s - queda, 0.0);
		c = base + v * u - vec3(0.0, 12.0 * u * u, 0.0);
		c += v * vec3(0.22, 0.0, 0.22) * (1.0 - exp(-quica * 5.0)) / 5.0 * 4.0;
		c.y = max(c.y, 0.0) + 0.35 * max(0.0, sin(min(quica * 9.0, 3.1416))) * (0.5 + 0.5 * q);
		solta = gira(solta, eixo, (u * (4.0 + 6.0 * q) + 0.5 * (1.0 - exp(-quica * 6.0))));
		VERTEX = c + solta;
		vec3 m = (MODEL_MATRIX * vec4(c, 1.0)).xyz;
		VERTEX.y += chao_em(m.xz, no.y) - no.y;
		VERTEX.y = max(VERTEX.y, chao_em(m.xz, no.y) - no.y - g * 0.2);
		VERTEX.y -= smoothstep(vida - 0.45, vida, t) * grosso * 1.2;
	} else {
		VERTEX = roda_moeda(p, r, inteiro);
	}
	v_p = vec3(a * ate, UV2.y * grosso, UV2.x * grosso);
	v_q = vec4(COLOR.r * grosso, COLOR.g, COLOR.b, COLOR.a);
	v_fim = (0.5 / GOMOS - abs(UV.x - UV.y)) * TAU * ate;
	NORMAL = dir;
}

void fragment() {
	vec3 nv = faceta(dFdx(VERTEX), dFdy(VERTEX), VIEW);
	NORMAL = dot(nv, VIEW) < 0.0 ? -nv : nv;
	vec3 np = faceta(dFdx(v_p), dFdy(v_p), vec3(0.0, 1.0, 0.0));
	vec3 alb;
	vec3 emi;
	float rug;
	float esp;
	float metal;
	// quente ao nascer; depois só as pontas partidas ficam acesas, e esfriam
	float quente = calor * exp(-t * 6.0);
	pintar(v_p, np, vec3(0.0, 1.0, 0.0), vec4(v_q.r, v_q.g, 0.45 + 0.5 * v_q.b, v_q.a), quente, t, alb, emi, rug, esp, metal);
	float ponta = exp(-max(v_fim, 0.0) * 5.0) * v_solto * exp(-max(t - quebra, 0.0) * 4.5);
	emi += cor_luz * (ponta * 0.5 + quente * 0.35) * brilho;
	float some = smoothstep(vida - 0.5, vida, t);
	if (some > 0.0 && texture(ruidos, v_p.xy * 0.3 + semente).b < some * 1.05) {
		discard;
	}
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = max(rug, 0.62);
	SPECULAR = esp * 0.7;
	METALLIC = metal;
}
