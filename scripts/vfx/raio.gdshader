// Raio que cai do céu (ou corre pelo chão): tronco grosso em zigue-zague com ramos, que troca de caminho a cada piscada.
// A malha só traz a contagem; o caminho sai daqui, de `de` até a origem do nó. Só visual. Uso: vfx_elementos.raio.
// UV: x −1..1 na largura, y 0..1 no comprimento. CUSTOM0: x ramo (0 = tronco), y onde sai do tronco (0..1), z sorteio,
// w nós neste pedaço.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec3 de = vec3(-3.0, 18.0, 2.0);  // ponta de cima, a partir do nó (m)
uniform float torto = 1.5;       // m de zigue-zague
uniform float largo = 1.0;       // m, meia largura do clarão do tronco
uniform float dura = 0.36;
uniform float piscas = 20.0;     // trocas de caminho por segundo
uniform float semente = 0.0;
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0);
uniform vec3 cor_luz : source_color = vec3(0.62, 0.72, 1.0);
uniform vec3 cor_borda : source_color = vec3(0.12, 0.12, 0.34);

varying vec2 v_uv;
varying float v_ramo;

vec3 zig(float i, float s) {
	return vec3(acaso(i * 1.31 + s), acaso(i * 2.17 + s + 13.0), acaso(i * 3.71 + s + 41.0)) - 0.5;
}

vec3 tronco(float u, float n, float s) {
	float i = floor(u * n + 0.5);
	float solto = sin(clamp(u, 0.0, 1.0) * 3.14159);
	return mix(de, vec3(0.0), u) + zig(i, s) * vec3(1.0, 0.45, 1.0) * torto * 2.0 * sqrt(max(solto, 0.0)) * step(0.01, u) * step(u, 0.99);
}

vec3 caminho(float u, vec4 c, float s) {
	if (c.x < 0.5) {
		return tronco(u, c.w, s);
	}
	vec3 p0 = tronco(c.y, 12.0, s);
	vec3 rumo = normalize(-de);
	vec3 fora = normalize(cross(rumo, vec3(0.3, 0.2, 1.0)));
	fora = gira(fora, rumo, c.z * 6.28318 + s);
	float comp = length(de) * mix(0.14, 0.3, c.z) * mix(1.0, 0.55, c.y);
	vec3 p1 = p0 + (rumo * 0.7 + fora) * comp;
	float i = floor(u * c.w + 0.5);
	return mix(p0, p1, u) + zig(i + c.x * 17.0, s) * torto * 0.8 * step(0.01, u);
}

void vertex() {
	float s = semente + floor(t * piscas) * 7.31;
	vec3 no = MODEL_MATRIX[3].xyz;
	vec4 c = CUSTOM0;
	float passo_u = 1.0 / c.w;
	vec3 p = caminho(UV.y, c, s);
	vec3 a = caminho(max(UV.y - passo_u, 0.0), c, s);
	vec3 b = caminho(min(UV.y + passo_u, 1.0), c, s);
	vec3 d = normalize(b - a + vec3(0.0001));
	vec3 olhar = normalize(CAMERA_POSITION_WORLD - (no + p));
	vec3 lado = normalize(cross(d, olhar) + vec3(0.0001));
	float w = largo * (c.x < 0.5 ? mix(1.15, 0.85, UV.y) : 0.5 * (1.0 - 0.75 * UV.y));
	w *= 1.0 - 0.45 * clamp(t / dura, 0.0, 1.0);
	VERTEX = no + p + lado * UV.x * w;
	v_uv = UV;
	v_ramo = c.x;
}

void fragment() {
	float x = abs(v_uv.x);
	float k = clamp(t / dura, 0.0, 1.0);
	// pisca: claro, meio, claro e se desfaz em pedaços
	float pulso = floor(t * piscas);
	float forca = mix(0.55, 1.0, step(0.3, acaso(pulso + semente))) * (1.0 - smoothstep(0.55, 1.0, k));
	forca = max(forca, 1.0 - smoothstep(0.05, 0.09, t));
	float rasga = texture(ruidos, vec2(v_uv.y * 2.2 + semente + v_ramo * 0.37, t * 0.8)).b;
	forca *= smoothstep(k * 1.1 - 0.35, k * 1.1 - 0.1, rasga);
	float grosso = v_ramo < 0.5 ? 0.2 : 0.17;
	float fio = 1.0 - smoothstep(grosso * 0.55, grosso, x);
	float corpo = 1.0 - smoothstep(grosso, grosso * 2.3, x);
	float halo = exp(-x * x * 7.0) * (1.0 - smoothstep(0.75, 1.0, x));
	vec3 cor = cor_miolo * fio * 2.6 + cor_luz * (corpo * 1.15 + halo * 0.34);
	float escuro = halo * 0.5 * (1.0 - corpo);
	ALBEDO = (cor * brilho + cor_borda * escuro) * forca;
	ALPHA = clamp((escuro + corpo * 0.85) * forca, 0.0, 1.0);
}
