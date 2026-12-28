// Corte da arma: a meia-lua nasce junto com a lâmina, acende na beira de fora e se desfaz em fios, da cauda para a
// frente. O mesmo desenho serve à estocada (miolo no meio), ao aro fechado e à roda. Só visual.
// UV.x caminho (0 cauda, 1 cabeça) · UV.y de dentro (0) para a beira (1) · UV2.x hora em que a arma passou ali ·
// UV2.y metros de caminho · NORMAL para fora. Uso: scripts/vfx_cortes.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform sampler2D pontas : filter_linear, repeat_enable;  // vfx_petalas.png: R chama, G lasca larga, B agulha, A onda
uniform vec4 qual = vec4(1.0, 0.0, 0.0, 0.0);
uniform int modo = 0;            // 0 meia-lua, 1 estocada, 2 aro fechado
uniform float grosso = 0.8;      // largura no meio do caminho, como fração da malha
uniform float dentes = 2.0;      // quantas vezes o recorte de dentro se repete no caminho
uniform float fundo = 0.45;      // quanto o recorte entra (0 = beira lisa)
uniform float inclina = 0.1;     // as línguas ficam para trás do movimento
uniform float lambe = 0.0;       // 0 beira de fora lisa, 1 em línguas (fogo, sombra)
uniform float treme = 0.0;       // a beira pula 24 vezes por segundo (raio)
uniform float segura = 0.07;     // s inteira
uniform float some = 0.28;       // s se desfazendo
uniform float cresce = 0.25;     // m que ela anda para fora
uniform float cai = 0.0;         // m que ela cai enquanto some (água, lodo)
uniform float corre = 1.4;
uniform vec2 riscos = vec2(1.5, 0.16);  // de dentro para fora · por metro de caminho
uniform float dupla = 0.0;       // segunda linha acesa por dentro
uniform float corpo = 0.72;
uniform float forca = 1.0;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform float puxa = 0.0;        // m: desenha como se estivesse mais perto da câmera, para passar por cima de quem apanha
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

varying float v_idade;
varying float v_metros;

void vertex() {
	v_idade = t - UV2.x;
	v_metros = UV2.y;
	float k = clamp(v_idade / (segura + some), 0.0, 1.0);
	VERTEX += NORMAL * cresce * sai(k);
	VERTEX.y -= cai * k * k;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(v * (1.0 - puxa / max(length(v), puxa * 2.0 + 0.1)), 1.0);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float idade = max(v_idade, 0.0);
	float morre = clamp((idade - segura) / some, 0.0, 1.0);
	if (treme > 0.0) {
		float q = floor(TIME * 24.0) * 0.379;
		v += treme * (texture(ruidos, vec2(v_metros * 0.11 + q, q * 1.7)).b - 0.5);
	}
	float pt = dot(texture(pontas, vec2((u - (1.0 - v) * inclina) * dentes + semente, 0.5)), qual);
	float k;      // 0 na beira de dentro, 1 no fio
	float fora;   // recorte da beira de fora
	if (modo == 1) {
		float larg = pow(clamp(u, 0.0, 1.0), 0.7) * pow(clamp(1.0 - u, 0.0, 1.0), 0.42) * 1.75 * grosso;
		k = 1.0 - abs(v * 2.0 - 1.0) / max(larg * mix(1.0, 0.55 + 0.75 * pt, fundo), 0.001);
		fora = 1.0;
	} else {
		float larg = modo == 2 ? 1.0 : pow(max(0.0, sin(3.14159 * pow(u, 1.3))), 0.6);
		float dentro = 1.0 - grosso * larg * mix(1.0, 0.25 + 0.95 * pt, fundo);
		// línguas de fora: nuvem que corre para trás, então a beira arde em vez de virar serra
		float lam = texture(ruidos, vec2(v_metros * 0.085 + semente * 2.3 + (1.0 - v) * 0.12, (1.0 - v) * 0.2 - idade * 0.55)).b;
		float beira = 1.0 - lambe * larg * (0.4 * smoothstep(0.3, 0.9, 1.0 - lam) + 0.1 * lam);
		k = (v - dentro) / max(beira - dentro, 0.001);
		float fino = fwidth(v) * 1.5 + 0.01;
		fora = 1.0 - smoothstep(beira - fino, beira, v);
	}
	float a = smoothstep(0.0, modo == 1 ? 0.35 : 0.16, k) * fora;
	float risco = texture(ruidos, vec2(v * riscos.x + semente, v_metros * riscos.y - idade * corre)).r;
	float largo = texture(ruidos, vec2(v * riscos.x * 0.45 + semente * 2.0, v_metros * riscos.y * 0.6 - idade * corre * 0.7)).g;
	// some em fios: primeiro a cauda e a parte de dentro, o fio de fora por último
	float corte = morre * 1.62 - k * 0.38 - (modo == 2 ? 0.0 : u * 0.18);
	float vivo = smoothstep(corte - 0.14, corte + 0.07, risco * 0.62 + largo * 0.38);
	a *= vivo * smoothstep(0.0, 0.014, v_idade) * (1.0 - smoothstep(0.92, 1.0, morre)) * forca;
	// de perfil a folha vira um risco duro: apaga
	vec3 nv = cross(dFdx(VERTEX), dFdy(VERTEX));
	a *= smoothstep(0.02, 0.22, abs(dot(nv, VIEW)) / max(length(nv), 1e-9));
	float quente = (0.16 + 0.84 * pow(clamp(k, 0.0, 1.0), 2.2)) * (0.62 + 0.55 * risco) * (1.0 - 0.72 * morre);
	quente += dupla * exp(-pow((k - 0.5) / 0.07, 2.0)) * 0.55 * (1.0 - morre);
	quente += 0.45 * exp(-idade / 0.028) * k;
	float miolo = smoothstep(0.78, 1.12, quente);
	vec3 cor = mix(cor_borda, cor_luz, smoothstep(0.1, 0.55, quente + (largo - 0.5) * 0.15));
	cor = mix(cor, cor_miolo, miolo);
	// a beira cobre, o corpo é um véu riscado. A cor vem quase toda da cobertura (lê no dia claro); luz só no miolo e no fio
	float denso = mix(0.3, 1.0, smoothstep(0.0, 0.75, k)) * (0.55 + 0.6 * risco);
	float cobre = a * corpo * denso * (1.0 - miolo * 0.5);
	ALBEDO = cor * (cobre + a * brilho * (0.22 * smoothstep(0.2, 0.8, quente) * denso + 1.7 * miolo));
	ALPHA = clamp(cobre, 0.0, 1.0);
}
