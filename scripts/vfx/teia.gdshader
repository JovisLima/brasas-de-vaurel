// Teia de fios que cai aberta como rede, se molda ao relevo, aperta e queima da beira para o meio. Só visual.
// A malha é um disco de raio 1 (vfx_fios._disco). Uso: vfx_fios.teia.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float raio = 8.0;
uniform float alto = 14.0;     // m acima do chão onde ela abre
uniform float abre = 0.35;     // s
uniform float cai = 1.0;       // s em que encosta no chão
uniform float queima_em = 1.7; // s em que começa a arder
uniform float queima = 0.7;    // s
uniform float raios = 15.0;
uniform float voltas = 7.0;
uniform float larg = 0.085;    // meia largura do fio (m)
uniform float semente = 0.0;
uniform float brilho = 1.0;
uniform vec3 cor_fio : source_color = vec3(0.6, 0.56, 0.52);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

varying vec2 v_p;      // metros, no desenho da teia
varying float v_chao;  // 0 no ar, 1 no chão

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	float r = length(VERTEX.xz);
	float ang = atan(VERTEX.z, VERTEX.x);
	v_p = VERTEX.xz * raio;
	float aberta = sai(t / abre);
	// bate no chão, passa um pouco e aperta: os fios puxam para o meio
	float depois = max(0.0, t - cai);
	float aperto = 1.0 - 0.1 * smoothstep(0.0, 0.3, depois) + 0.03 * sin(depois * 34.0) * exp(-depois * 7.0);
	float esc = mix(0.12, 1.0, aberta) * aperto;
	vec2 xz = VERTEX.xz * raio * esc;
	// queda acelerada; a beira, com os pesos, vai na frente e o pano infla no meio
	float k = clamp((t - abre * 0.45) / max(0.05, cai - abre * 0.45), 0.0, 1.0);
	float h = alto * (1.0 - k * k);
	float bojo = (1.0 - r * r) * raio * 0.34 * aberta * (1.0 - smoothstep(0.72, 1.0, k));
	float bate = (0.32 * sin(ang * 5.0 + t * 13.0 + semente) + 0.22 * sin(ang * 3.0 - t * 9.0)) * r * r * (1.0 - k) * raio * 0.16;
	vec3 m = (MODEL_MATRIX * vec4(xz.x, 0.0, xz.y, 1.0)).xyz;
	float chao = chao_em(m.xz, no.y);
	v_chao = smoothstep(0.97, 1.0, k);
	float y = max(chao + 0.14, chao + h + bojo + bate);
	// a onda da batida corre do meio para a beira
	y += 0.7 * sin(clamp((depois * 26.0 - r * raio) * 0.9, 0.0, PI)) * exp(-depois * 4.0) * (1.0 - r * 0.6) * v_chao;
	VERTEX = vec3(xz.x, y - no.y, xz.y);
	vec4 olho = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 tela = PROJECTION_MATRIX * olho;
	vec4 perto = PROJECTION_MATRIX * vec4(olho.xyz * (1.0 - 0.6 * v_chao / max(length(olho.xyz), 1.0)), 1.0);
	POSITION = vec4(tela.xy, perto.z / perto.w * tela.w, tela.w);
}

float torto(float i) {
	return (acaso(mod(i, raios) * 1.7 + semente) - 0.5) * 0.5;
}

void fragment() {
	float r = length(v_p);
	float ang = r > 0.001 ? atan(v_p.y, v_p.x) : 0.0;
	vec4 n = texture(ruidos, v_p * 0.11 + semente);
	float px = max(length(vec2(fwidth(v_p.x), fwidth(v_p.y))) * 0.7, 0.004);
	float w = max(larg, px * 0.9);
	// raios tortos: acha os dois vizinhos
	float x = ang / TAU * raios + raios;
	float i = floor(x);
	float a0 = i + torto(i);
	float a1 = i + 1.0 + torto(i + 1.0);
	if (x < a0) {
		a1 = a0;
		a0 = i - 1.0 + torto(i - 1.0);
	} else if (x > a1) {
		a0 = a1;
		a1 = i + 2.0 + torto(i + 2.0);
	}
	float vao = a1 - a0;
	float f = clamp((x - a0) / vao, 0.0, 1.0);
	float rad = min(x - a0, a1 - x) * r * TAU / raios;
	float fio_raio = 1.0 - smoothstep(w * 0.5, w * 0.5 + px + w * 0.5, rad);
	// voltas: cada trecho cede para o meio entre dois raios
	float cede = 1.0 - 0.2 * vao * 4.0 * f * (1.0 - f);
	float volta = pow(clamp(r / (raio * cede), 0.0, 2.0), 0.8) * voltas;
	float qual = max(1.0, round(volta));
	float alvo = pow(qual / voltas, 1.0 / 0.8) * raio * cede;
	float dv = abs(r - alvo);
	float falta = step(0.9, acaso(floor(a0) * 3.1 + qual * 17.0 + semente));  // uns trechos arrebentados
	float fio_volta = (1.0 - smoothstep(w * 0.42, w * 0.42 + px + w * 0.5, dv)) * (1.0 - falta) * step(qual, voltas);
	float no_no = (1.0 - smoothstep(w * 1.0, w * 2.6, length(vec2(rad, dv)))) * step(qual, voltas) * (1.0 - falta);
	float dentro = 1.0 - smoothstep(raio * 0.985, raio, r);
	float fio = max(max(fio_raio, fio_volta), no_no) * dentro;
	// sombra do próprio fio em volta: lê em cima do capim
	float halo = max(1.0 - smoothstep(0.0, w * 3.6 + px, rad), (1.0 - smoothstep(0.0, w * 3.6 + px, dv)) * (1.0 - falta) * step(qual, voltas)) * dentro;
	// arde da beira para o meio
	float q = clamp((t - queima_em) / queima, 0.0, 1.0);
	float comido = 1.0 - q * 1.15 + (n.b - 0.5) * 0.16;
	float rr = r / raio;
	if (q > 0.0 && rr > comido) {
		discard;
	}
	float arde = q > 0.0 ? smoothstep(comido - 0.2, comido, rr) : 0.0;
	// calor: no ar é fio de cinza com um veio de brasa; acende quando encosta no chão, do meio para fora
	float acende = smoothstep(0.0, 1.0, (t - cai) * 5.0 - rr * 0.8);
	float onda = 0.5 + 0.5 * sin(r * 1.8 + t * 11.0 + n.b * 3.0);
	float calor = clamp(0.1 + 0.9 * acende * (0.65 + 0.5 * onda) + no_no * 0.55 + arde, 0.0, 1.5);
	float veio = max(1.0 - smoothstep(w * 0.12, w * 0.34 + px * 0.6, rad), (1.0 - smoothstep(w * 0.1, w * 0.3 + px * 0.6, dv)) * (1.0 - falta) * step(qual, voltas));
	vec3 quente = mix(cor_luz, cor_miolo, smoothstep(0.75, 1.4, calor * (0.6 + 0.5 * fio)));
	vec3 cinza = cor_fio * (0.4 + 0.55 * n.r);
	vec3 cor = mix(cinza, quente * brilho, clamp(max(calor, veio * (0.45 + 0.55 * onda)), 0.0, 1.0));
	float some = smoothstep(0.0, 0.1, t);
	float escuro = halo * halo * 0.6;
	float cobre = max(fio * 0.96, escuro) * some;
	ALBEDO = (mix(cor_borda * 0.2 * escuro, cor, fio) + cor_luz * arde * halo * 0.6) * some;
	ALPHA = cobre;
}
