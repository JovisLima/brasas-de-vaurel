// A pele dos colossos (scripts/inimigo_tripo.gdshader) no fim: a mesma pintura, partindo em blocos, derretendo, queimando
// ou se desfazendo em luz (quebra.gdshaderinc). Os nomes são os de lá: a cópia do material só troca de shader.
// Quem manda: scripts/vfx_golpes/base.gd (`Cena.pele`). Os colossos elementais têm a deles (colosso_corpo_morte).
shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: R riscos finos, G riscos largos, B nuvem, A veios
uniform int olhos = 0;
uniform float forca_olhos = 2.5;
uniform float clarear = 0.0;
uniform float contraluz = 0.0;
uniform vec3 cor_contraluz : source_color = vec3(0.62, 0.68, 0.9);
uniform vec4 tinta : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec3 cor_brilho : source_color = vec3(1.0);
uniform int modo = 0;
uniform float torre_y = 0.42;
uniform vec4 inteira = vec4(0.0);
uniform vec3 est = vec3(0.0);  // z = concha rachada

uniform float apaga : hint_range(0.0, 1.0) = 0.0;  // os olhos e a brasa apagam
// o que toma a pele antes do fim: geada, ferrugem, lodo mole. Sobe do chão.
uniform float toma : hint_range(0.0, 1.0) = 0.0;
uniform float toma_alto = 10.0;
uniform vec3 toma_cor : source_color = vec3(0.8, 0.9, 1.0);
uniform vec3 toma_cor2 : source_color = vec3(0.35, 0.5, 0.6);
uniform float toma_liso = 0.0;  // 1 = molhado
// come o corpo: 1 = fogo em pano, da barra para cima; 2 = a luz sai de `come_meio` e corre em raios até as pontas do corpo
uniform int come_modo = 0;
uniform float come : hint_range(0.0, 1.0) = 0.0;
uniform float come_alto = 12.0;
uniform float come_largo = 0.0;  // no 1: raio (m) de quem é largo; o fogo vem das pontas das patas para o meio. No 2: até onde vai a luz
uniform vec3 come_meio = vec3(0.0);  // no 2: de onde a luz sai (m, do pé dele)
uniform vec3 come_fio : source_color = vec3(1.0, 0.85, 0.5);
uniform vec3 come_cor : source_color = vec3(1.0, 0.35, 0.05);

#include "res://scripts/vfx/quebra.gdshaderinc"
#include "res://scripts/pintura_acesa.gdshaderinc"
#include "res://scripts/concha_partida.gdshaderinc"

varying vec3 v_corpo;  // na pose, antes de quebrar: as fendas vão com cada bloco

float altura_do_fogo(vec3 p) {
	return come_largo > 0.0 ? p.y * 0.12 + max(0.0, come_largo - length(p.xz)) : p.y;
}

void vertex() {
	v_corpo = VERTEX;
	if (come_modo == 1 && come > 0.0) {
		// o pano encolhe e enrola perto da chama
		vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - pe_mundo;
		float perto = 1.0 - smoothstep(0.0, 1.6, altura_do_fogo(p) - come * (come_alto + 2.0) + 1.0);
		VERTEX -= NORMAL * 0.012 * perto * (0.5 + 0.5 * sin(p.y * 7.0 + p.x * 5.0));
	}
	FIM_VERTICE
}

void fragment() {
	vec3 p = v_qp;
	vec4 cor = texture(textura, UV);
	vec3 alb = mix(cor.rgb, pow(cor.rgb, vec3(0.62)) * 1.08, clarear);
	if (tinta.a > 0.0) {
		alb = mix(alb, dot(alb, vec3(0.3, 0.59, 0.11)) * tinta.rgb * 1.7, tinta.a);
	}
	NORMAL_MAP = texture(relevo, UV).rgb;
	vec3 n_mundo = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 nb = pow(abs(n_mundo), vec3(4.0));
	nb /= nb.x + nb.y + nb.z;
	vec4 r1 = texture(ruidos, p.zy * 0.16) * nb.x + texture(ruidos, p.xz * 0.16) * nb.y + texture(ruidos, p.xy * 0.16) * nb.z;
	float fino = texture(ruidos, (p.xy + p.zx) * 0.45).b;
	float acesa = pintura_acesa(cor.rgb, olhos);
	alb = max(alb, vec3(0.035, 0.032, 0.05));
	vec3 emi = cor.rgb * (cor_brilho * acesa + vec3(pintura_brasa(cor.rgb, olhos))) * forca_olhos * (1.0 - apaga);
	float rug = 0.9;
	float esp = 0.3;

	if (modo == 4 && est.z > 0.01) {
		emi += concha_partida(v_corpo, max(cor.r, max(cor.g, cor.b)), est.z, alb) * (1.0 - apaga);
	}
	if (toma > 0.0) {
		float h = p.y / toma_alto;
		float frente = toma * 1.5 - h - (r1.b - 0.5) * 0.7;
		float k = smoothstep(0.0, 0.12, frente);
		float lum = dot(alb, vec3(0.3, 0.59, 0.11));
		vec3 nova = mix(toma_cor2, toma_cor, clamp(lum * 2.2 + (fino - 0.5) * 0.9 + 0.35 * max(0.0, n_mundo.y), 0.0, 1.0));
		alb = mix(alb, nova, k * 0.92);
		emi *= 1.0 - k;
		rug = mix(rug, 0.22, toma_liso * k);
		esp = mix(esp, 0.6, toma_liso * k);
	}

	float grao = r1.b * 0.65 + fino * 0.35;
	if (!rachar(FRONT_FACING, grao, alb, emi)) {
		discard;
	}

	if (come_modo == 1) {
		// fogo em pano: a barra some, a beira fica em brasa, o que está logo acima já é carvão
		float falta = altura_do_fogo(p) - come * (come_alto + 2.5) + 1.6 + (r1.b - 0.5) * 3.4 + (fino - 0.5) * 1.1;
		if (falta < 0.0) {
			discard;
		}
		float fio = 1.0 - smoothstep(0.0, 0.26, falta);
		float brasa = 1.0 - smoothstep(0.0, 1.5, falta);
		float carvao = 1.0 - smoothstep(0.5, 3.4, falta);
		alb = mix(alb, vec3(0.018, 0.015, 0.014), carvao * 0.95);
		emi *= 1.0 - carvao;
		float vivo = 0.6 + 0.4 * sin(TIME * 9.0 + r1.a * 20.0 + p.y);
		emi += come_fio * fio * 2.6 + come_cor * brasa * brasa * (0.5 + smoothstep(0.45, 0.8, fino)) * 1.7 * vivo;
	} else if (come_modo == 2) {
		// some em pinceladas que se abrem em raios, e a luz de dentro passa por elas
		vec3 v = p - come_meio;
		float volta = atan(v.z, v.x) / TAU;
		float longe = length(v);
		float risco = textureLod(ruidos, vec2(volta * 3.0, longe * 0.028 - come * 0.2), 1.0).g * 0.72
				+ textureLod(ruidos, vec2(volta * 6.0, longe * 0.045), 1.0).r * 0.28;
		float falta = mix(min(1.0, longe / max(come_largo, 1.0)), risco, 0.42) - mix(-0.1, 1.05, come);
		if (falta < 0.0) {
			discard;
		}
		float fio = 1.0 - smoothstep(0.0, 0.035, falta);
		float perto = 1.0 - smoothstep(0.0, 0.2, falta);
		alb = mix(alb, come_cor * 0.35, perto * 0.5);
		emi += come_fio * fio * 2.8 + come_cor * perto * perto * 0.55;
		if (!FRONT_FACING) {
			// o avesso acende só por onde a luz já vem chegando
			float dentro = (1.0 - smoothstep(0.1, 0.4, falta)) * smoothstep(0.0, 0.08, come);
			alb = mix(alb, come_cor * 0.5, dentro);
			emi = mix(emi, mix(come_cor, come_fio, 0.35) * (0.35 + 0.9 * come), dentro);
		}
	}
	if (contraluz > 0.0 && come_modo != 1 && FRONT_FACING) {
		float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		emi += cor_contraluz * borda * (0.45 + 0.55 * clamp(n_mundo.y, 0.0, 1.0)) * contraluz;
	}
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = rug;
	SPECULAR = esp;
	METALLIC = 0.0;
}
