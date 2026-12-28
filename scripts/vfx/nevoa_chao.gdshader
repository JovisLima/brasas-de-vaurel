// Névoa rente ao chão, do tamanho exato da área que fere (Foice da Névoa): um véu que escurece sem tapar e, na beira dele, um banco
// de fumaça que roda. O desenho todo encolhe para os pés de quem puxa. Só visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/nevoa.gdshaderinc"

uniform float raio = 4.0;         // m: raio da roda, ou comprimento da faixa
uniform float meia = 0.0;         // m: meia largura da faixa para a frente (0 = roda)
uniform float arco = 4.0;         // roda: só até este ângulo da frente (rad)
uniform float vazio = 0.0;        // m sem névoa em volta dos pés
uniform vec3 varre = vec3(0.0);   // nasce com a lâmina: onde ela está (rad), quanto falta varrer (rad), s por rad
uniform float puxa = 0.6;         // fração do caminho que ela volta para os pés
uniform float puxa_em = 0.18;
uniform float puxa_dura = 0.34;
uniform float volta = 0.0;        // rad que ela roda, para o lado em que a foice gira
uniform float fecha = 0.0;        // s para a escuridão ir da beira até o meio
uniform float abre = 0.04;
uniform float segura = 0.18;
uniform float some = 0.38;
uniform vec2 veu = vec2(0.6, 0.5);  // opacidade do véu na beira e no meio
uniform float denso = 0.7;        // opacidade da fumaça
uniform float fio = 0.0;          // luz fria na beira da frente
varying vec2 v_p;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	v_p = meia > 0.0 ? vec2(VERTEX.x * (meia + 0.5), (VERTEX.z * 0.5 + 0.5) * (raio + 0.5)) : VERTEX.xz * (raio + 0.5);
	vec2 m = (MODEL_MATRIX * vec4(v_p.x, 0.0, v_p.y, 1.0)).xz;
	VERTEX = vec3(v_p.x, chao_em(m, no.y) - no.y + 0.07, v_p.y);
}

float nuvem(vec2 q) {
	return texture(ruidos, q * 0.15 + vec2(1.0, 2.0) * semente).b * 0.62 + texture(ruidos, q * 0.435 + vec2(-semente, t * 0.12)).b * 0.38;
}

void fragment() {
	float r = length(v_p);
	float ang = atan(v_p.x, v_p.y);
	float atras = mod(ang - varre.x, 6.28318);
	bool falta = atras < varre.y;
	float idade = t - (falta ? atras * varre.z : 0.0);
	float k = smoothstep(0.0, 1.0, (t - puxa_em) / puxa_dura);
	float s = 1.0 - puxa * k;
	float d;     // m até a beira, para dentro
	float pes;   // m até quem puxa
	float fios;
	vec2 q;      // de onde este pedaço de névoa veio
	if (meia > 0.0) {
		q = vec2(v_p.x / (1.0 - 0.45 * puxa * k), v_p.y / s);
		d = min(min(raio - q.y, meia - abs(q.x)), (q.y - 0.35) * 0.9);
		pes = q.y;
		q.y += t * 0.8;
		fios = texture(ruidos, vec2(q.x * 0.2 + q.y * 0.04 + semente, q.y * 0.12 + semente * 3.0)).g;
	} else {
		pes = r / s;
		float a = ang - volta * (1.2 * t + k) - 0.9 * (1.0 - pes / raio);
		q = vec2(sin(a), cos(a)) * pes;
		d = min(raio - pes, (arco - abs(ang)) * pes);
		a /= 6.28318;
		fios = em_volta(vec2(pes * 0.15 + a + semente, a * 2.0 + semente * 2.0), pes, fwidth(pes), vec2(2.0, 0.15)).g;
	}
	float n = nuvem(q);
	float luz = clamp(0.5 + (n - nuvem(q + vec2(0.2, 0.25))) * 2.0, 0.0, 1.0);
	float fumo = mix(n, fios, meia > 0.0 ? 0.35 : 0.5);
	float beira = smoothstep(0.0, 1.0, d + 0.62 + (fumo - 0.62) * 1.3) * smoothstep(-0.5, 0.05, d) * smoothstep(vazio - 0.01, vazio + 1.0, pes);
	if (varre.y > 0.0 && !falta) {
		beira *= smoothstep(0.0, 0.7, atras - varre.y);
	}
	if (fecha > 0.0) {
		float f = raio * (1.0 - t / fecha);
		beira *= smoothstep(f - 1.2, f, r);
	}
	float banco = meia > 0.0 ? 1.0 : 1.0 - smoothstep(0.2, 2.1, d);
	float corte = mix(-0.45, 1.0, clamp((idade - segura) / some, 0.0, 1.0));
	float a = beira * smoothstep(corte - 0.05, corte + 0.45, fumo * 0.7 + banco * 0.3) * smoothstep(0.0, abre, idade);
	float escuro = mix(veu.y, veu.x, banco) * a;
	float fumaca = denso * mix(0.2, 1.0, banco) * smoothstep(0.28, 0.7, fumo + 0.08 * banco) * a;
	vec3 cor = mix(cor_borda, cor_luz, 0.05 + 0.7 * luz * smoothstep(0.3, 0.75, fumo));
	ALBEDO = cor_borda * escuro * (1.0 - fumaca) + cor * fumaca;
	ALPHA = cobre(1.0 - (1.0 - escuro) * (1.0 - fumaca));
	if (fio > 0.0) {
		float lado = pow(max(cos(ang), 0.0), 1.5);
		float f = d - 0.05 + (n - 0.5) * 0.05;
		float risca = exp(-pow(f / max(0.035 * lado, fwidth(r) * 0.8), 2.0)) + 0.1 * exp(-abs(f) / 0.15);
		ALBEDO += cor_fio * fio * lado * risca * exp(-max(idade - 0.05, 0.0) / 0.05) * smoothstep(0.0, 0.02, idade);
	}
}
