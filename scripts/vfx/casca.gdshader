// Casco de som: a forma do sino feita de luz, que se abre no ar (ou desce e se fecha sobre a praça) e some inteiro, sem se
// rasgar. Beira acesa, linhas que correm da boca para a coroa e miolo quase vazio, para o bronze aparecer por dentro.
// Malha: vfx_cortes._malha_sino (altura 1, boca em y = 0). Só visual. Uso: vfx_mundo/obra.gd (_casca).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float dura = 0.9;
uniform float de = 1.0;        // tamanho ao nascer e ao morrer, em vezes a altura do nó
uniform float ate = 2.0;
uniform float centro = 0.5;    // altura (fração) de onde ele cresce
uniform float linhas = 5.0;    // linhas de som na altura toda
uniform float resta = 0.0;     // fração da vida em que fica inteiro
uniform float revela = 0.0;    // fração da vida que ele leva para descer da coroa à boca (0 = nasce inteiro)
uniform float corpo = 0.3;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 cor_borda : source_color = vec3(0.2, 0.1, 0.05);

varying float v_k;

void vertex() {
	v_k = clamp(t / dura, 0.0, 1.0);
	float e = mix(de, ate, sai(v_k));
	// o badalo da malha não aparece: o casco é oco
	float badalo = step(length(VERTEX.xz), 0.15) * step(VERTEX.y, 0.7);
	VERTEX = mix(vec3(VERTEX.x * e, centro + (VERTEX.y - centro) * e, VERTEX.z * e), vec3(0.0), badalo);
}

void fragment() {
	float v = UV.y;
	float w = fwidth(v);
	float olha = clamp(abs(dot(normalize(NORMAL), VIEW)), 0.0, 1.0);
	float beira = pow(1.0 - olha, 2.0);
	float risco = texture(ruidos, vec2(UV.x * 2.0 + semente, v * 0.6 - t * 0.6)).r;
	float nuvem = texture(ruidos, vec2(UV.x + semente, v * 0.5 - t * 0.22)).b;
	float f = abs(fract(v * linhas - t * 1.6 + (nuvem - 0.5) * 0.3) - 0.5);
	float linha = (1.0 - smoothstep(0.03, 0.17 + w * linhas, f)) * smoothstep(0.2, 0.65, risco + 0.15);
	float labio = 1.0 - smoothstep(0.02, 0.06 + w, v);
	float luz = beira * (0.55 + 0.6 * risco) + linha * 0.42 + labio * (0.4 + 0.6 * risco);
	float vida = smoothstep(0.0, 0.1, v_k) * pow(1.0 - smoothstep(resta, 1.0, v_k), 1.3);
	float frente = 0.0;
	if (revela > 0.0) {
		float r = v_k / revela * 1.15 - (1.0 - v);
		vida *= smoothstep(0.0, 0.12, r);
		frente = (1.0 - smoothstep(0.0, 0.16, abs(r - 0.08))) * step(v_k, revela * 1.1);
	}
	luz += frente * 0.7;
	vec3 cor = mix(cor_borda, cor_luz, smoothstep(0.04, 0.5, luz));
	float quente = smoothstep(0.8, 1.5, luz) * 0.7;
	cor = mix(cor, cor_miolo, quente);
	float a = clamp(corpo * (0.3 + 0.8 * nuvem) + luz * 0.72, 0.0, 1.0) * vida * longe_da_lente(VERTEX);
	ALBEDO = cor * a * (1.0 + brilho * (0.25 * luz + 0.7 * quente));
	ALPHA = a * 0.92;
}
