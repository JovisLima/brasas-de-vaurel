// O que o ataque elemental deixa no chão: brasa, geada, água (parada ou em redemoinho), piso eletrificado, terra revirada
// ou tinta de sombra. Nasce do meio para fora (ou corre pela faixa), fica e some pela beira. Só visual.
// Uso: vfx_elementos.poca / faixa.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec2 meio = vec2(3.0);
uniform int forma = 0;            // 0 roda · 1 faixa ao longo de +x
uniform vec2 medida = vec2(0.0, 3.0);  // roda: x livre, raio · faixa: comprimento e meia largura
uniform float curva = 0.0;        // faixa: barriga para o lado (m)
uniform bool afunila = false;     // faixa: começa estreita e acaba redonda, sem canto reto
uniform float nasce = 0.2;        // s para cobrir tudo
uniform float vida = 2.5;         // s até começar a sumir
uniform float some = 0.6;
uniform int elemento = 0;
uniform bool gira_agua = false;   // redemoinho
uniform float forca = 1.0;
uniform vec3 buraco_0 = vec3(0.0);   // rodas que ficam limpas: x e z do mundo, raio (0 = não tem)
uniform vec3 buraco_1 = vec3(0.0);
uniform vec3 buraco_2 = vec3(0.0);
uniform vec3 buraco_3 = vec3(0.0);
uniform float semente = 0.0;
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);
uniform vec3 cor_fumaca : source_color = vec3(0.2, 0.16, 0.15);

varying vec3 v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x * meio.x, 0.0, VERTEX.z * meio.y);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.06;
	v_m = m;
}

float fora_da_roda(vec3 b) {
	return b.z > 0.01 ? length(v_m.xz - b.xy) - b.z : 1e4;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * meio;
	float grao = texture(ruidos, v_m.xz * 0.23 + semente).b;
	float nuvem = texture(ruidos, v_m.xz * 0.08 + semente * 2.0).b;
	float dentro;
	float k;
	if (forma == 0) {
		float r = length(p);
		dentro = medida.y - r;
		k = r / medida.y;
	} else {
		float x = p.x + medida.x * 0.5;
		float u = clamp(x / medida.x, 0.0, 1.0);
		float y = p.y - curva * 4.0 * u * (1.0 - u);
		dentro = min(medida.y - abs(y), min(x + 0.4, medida.x + 0.4 - x));
		if (afunila) {
			float ponta = x - (medida.x - medida.y);
			dentro = ponta > 0.0 ? medida.y - length(vec2(ponta, y)) : min(medida.y * mix(0.35, 1.0, smoothstep(0.0, 0.5, u)) - abs(y), x + 0.2);
		}
		k = u;
	}
	dentro = min(dentro, min(min(fora_da_roda(buraco_0), fora_da_roda(buraco_1)), min(fora_da_roda(buraco_2), fora_da_roda(buraco_3))));
	float larg = medida.y;
	float ir = clamp((t - vida) / some, 0.0, 1.0);
	float cobre = smoothstep(0.0, 0.12, t / max(nasce, 0.01) * 1.12 - k);
	// beira comida de ruído; no fim ela recua
	float beira = dentro / min(larg, 4.0) + (grao - 0.5) * 0.42 + (nuvem - 0.5) * 0.26 - ir * 0.8;
	float corpo = smoothstep(0.0, 0.26, beira) * cobre * (1.0 - smoothstep(0.25, 1.0, ir + (grao - 0.5) * 0.35));
	vec3 cor = vec3(0.0);
	float alfa = 0.0;
	if (elemento == 0) {
		float veio = texture(ruidos, v_m.xz * 0.16 + semente).a;
		float ferve = texture(ruidos, v_m.xz * 0.12 + vec2(t * 0.05, -t * 0.08)).b;
		float calor = exp(-max(t - vida * 0.55, 0.0) * 1.1);
		float lava = smoothstep(0.66, 0.96, veio + (ferve - 0.5) * 0.35) * calor;
		alfa = corpo * 0.82;
		cor = cor_borda * 0.16 * alfa;
		cor += (cor_luz * lava * 1.25 + cor_miolo * pow(lava, 5.0) * 0.8 + cor_luz * 0.12 * ferve * calor) * corpo;
	} else if (elemento == 1) {
		float v1 = texture(ruidos, v_m.xz * 0.19 + semente).a;
		float v2 = texture(ruidos, v_m.zx * 0.41 + semente * 5.0).a;
		float risco = max(smoothstep(0.8, 0.96, v1), smoothstep(0.84, 0.97, v2) * 0.6);
		// geada: chapa azul escura e lisa, com rachas claras e a beira branca de neve
		float neve = smoothstep(0.55, 0.85, grao * 0.6 + nuvem * 0.5) * 0.4;
		float beirada = 1.0 - smoothstep(0.08, 0.5, beira);
		float branco = clamp(neve + risco * 0.75 + beirada * 0.55, 0.0, 1.0);
		alfa = corpo * mix(0.62, 0.86, branco);
		cor = mix(mix(cor_borda, cor_luz, 0.22 + 0.3 * nuvem), mix(cor_luz, vec3(0.9, 0.97, 1.0), 0.72), branco) * alfa * 0.8;
	} else if (elemento == 2) {
		vec2 q = p;
		float esp;
		float fundo;
		if (gira_agua) {
			float r = length(p) / medida.y;
			float a = atan(p.y, p.x) / 6.28318;
			float volta = a * 3.0 + log(max(r, 0.04)) * 1.15 + t * 0.85;
			float b1 = texture(ruidos, vec2(volta, r * 0.35 + t * 0.1)).g;
			float b2 = texture(ruidos, vec2(volta * 2.0 + 0.4, r * 0.8 + t * 0.22)).r;
			esp = smoothstep(0.52, 0.75, b1 * 0.65 + b2 * 0.5 - 0.06);
			esp = max(esp, smoothstep(0.82, 0.95, r + (grao - 0.5) * 0.25) * 0.8);
			fundo = smoothstep(0.42, 0.0, r);
			esp *= 1.0 - fundo * 0.75;
		} else {
			float b1 = texture(ruidos, v_m.xz * 0.14 + vec2(t * 0.06, t * 0.04)).a;
			esp = smoothstep(0.84, 0.97, b1) * 0.55 + (1.0 - smoothstep(0.05, 0.3, beira)) * 0.5;
			fundo = 0.0;
		}
		alfa = corpo * (gira_agua ? 0.94 : 0.62);
		vec3 agua = mix(mix(cor_luz, cor_borda, 0.35 + 0.35 * nuvem), cor_borda * 0.25, fundo);
		cor = mix(agua, mix(cor_miolo, vec3(0.9, 0.97, 1.0), 0.5), clamp(esp, 0.0, 1.0) * 0.85) * alfa * 0.9;
	} else if (elemento == 3) {
		float passo_t = floor(t * 15.0);
		vec2 pulo = vec2(passo_t * 0.43, passo_t * 0.29);
		float v1 = texture(ruidos, v_m.xz * 0.15 + pulo).a;
		float v2 = texture(ruidos, v_m.xz * 0.31 - pulo).a;
		float vivo = 0.35 + 0.65 * step(0.4, acaso(passo_t + semente));
		float fio = (smoothstep(0.88, 0.98, v1) + smoothstep(0.92, 0.99, v2) * 0.7) * vivo;
		float halo = smoothstep(0.62, 0.95, v1) * vivo;
		alfa = corpo * (0.55 + 0.2 * nuvem);
		cor = cor_borda * 0.3 * alfa + (cor_miolo * fio * 1.3 + cor_luz * halo * 0.4) * corpo;
	} else if (elemento == 4) {
		float veio = texture(ruidos, v_m.xz * 0.2 + semente).a;
		alfa = corpo * (0.5 + 0.35 * smoothstep(0.6, 0.9, veio));
		cor = mix(cor_borda * 0.75, cor_fumaca * 0.7, grao * 0.7) * alfa;
	} else {
		// tinta: preta, com a beira roxa mexendo e fiapos que giram para dentro
		float r = forma == 0 ? length(p) / medida.y : abs(p.y) / larg;
		float a = atan(p.y, p.x) / 6.28318;
		float g = forma == 0 ? texture(ruidos, vec2(a * 3.0 + r * 0.6 - t * 0.16, r * 0.5 + t * 0.12)).g : texture(ruidos, vec2(p.x * 0.09 - t * 0.25, p.y * 0.2)).g;
		float fumo = texture(ruidos, v_m.xz * 0.11 + vec2(t * 0.05, -t * 0.06)).b;
		alfa = corpo * (0.86 + 0.1 * fumo);
		float anel = smoothstep(0.0, 0.09, beira) * (1.0 - smoothstep(0.09, 0.34, beira)) * cobre;
		cor = cor_fumaca * 0.35 * alfa * (0.4 + fumo);
		cor += cor_luz * (smoothstep(0.58, 0.82, g) * 0.24 * corpo + anel * (0.35 + 0.35 * fumo));
	}
	ALBEDO = cor * brilho * forca;
	ALPHA = clamp(alfa * forca, 0.0, 1.0);
}
