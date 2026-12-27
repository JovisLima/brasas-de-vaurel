// Bolha de lodo: incha, bambeia e estoura rasgando de cima para baixo. Cheia (`oca` 0) é a bola de lodo que ela cospe.
// Malha: esfera de raio 1 (a escala do nó é o raio). Só visual. Uso: vfx_malhas.bolha.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/lodo.gdshaderinc"

uniform float sobe = 0.5;      // s até inchar
uniform float estoura = 1.0;   // s em que rasga
uniform float treme = 0.08;    // fração do raio
uniform float oca = 1.0;       // 1 película com brasa por dentro, 0 massa
uniform float calor = 0.5;
uniform float semente = 0.0;

varying vec3 v_d;
varying float v_raio;

float bamba(vec3 d) {
	float f = semente * 20.0;
	return sin(d.y * 4.6 + t * 10.0 + f) * 0.5 + sin(d.x * 4.0 - t * 8.0 + f * 1.7) * 0.35 + sin(d.z * 4.4 + t * 9.0 + f * 0.6) * 0.35;
}

vec3 pele(vec3 d) {
	float mais = max(0.0, t - estoura);
	float e = mola(t / sobe) * (1.0 + treme * bamba(d) + mais * 3.0);
	// o peso escorre para baixo: gota, e não bola
	return d * e * vec3(1.0, d.y < 0.0 ? 1.0 : 1.0 + 0.12 * oca, 1.0);
}

void vertex() {
	vec3 d = normalize(VERTEX);
	vec3 x = normalize(cross(d, abs(d.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 y = cross(d, x);
	vec3 a = pele(normalize(d + x * 0.08)) - pele(normalize(d - x * 0.08));
	vec3 b = pele(normalize(d + y * 0.08)) - pele(normalize(d - y * 0.08));
	vec3 n = normalize(cross(a, b));
	NORMAL = dot(n, d) < 0.0 ? -n : n;
	VERTEX = pele(d);
	v_d = d;
	v_raio = length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	vec3 alb;
	vec3 emi;
	float fora = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	vec2 uv = vec2(v_d.x + v_d.z * 0.6, v_d.y * 1.9 + v_d.z * 0.9) * v_raio + semente * 5.0;
	float relevo = lodo(uv * 1.3, ABERTO, oca * (0.35 + 0.65 * fora), calor * (1.0 - oca * 0.6), alb, emi);
	float mais = max(0.0, t - estoura);
	if (mais > 0.0 && liso(uv * 1.6, ABERTO) < mais * 5.0 + v_d.y * 0.25) {
		discard;
	}
	// a película estica e a brasa de dentro aparece no meio
	emi += cor_luz * oca * calor * (1.0 - fora) * (1.0 - fora) * (0.12 + 0.4 * relevo) * brilho;
	alb *= mix(1.0, 0.55 + 0.45 * smoothstep(-0.9, 0.2, v_d.y), 1.0);
	NORMAL = dobra(normalize(NORMAL), VERTEX, relevo, 0.2 * v_raio);
	ALBEDO = alb;
	EMISSION = emi + borda_fria(NORMAL, VIEW);
	ROUGHNESS = 0.66;
	SPECULAR = 0.3;
}
