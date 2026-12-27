// Dedos da mão de sombra: sobem do chão em volta de alguém, abertos, esperam e se fecham de uma vez. Só visual.
// Uso: vfx_tinta.mao (malha "garra": 1 m de altura, verga para +x). INSTANCE_CUSTOM: atraso (s), sorteio, fecha a mais (rad).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float sobe = 0.3;       // s para sair do chão
uniform float fecha = 0.6;      // s em que se fecha
uniform float aperta = 0.09;    // s que leva para fechar
uniform float solta = 1.1;      // s em que começa a afundar
uniform float some = 0.4;       // s até sumir
uniform float aberta = 0.5;     // rad para fora, enquanto espera
uniform float fechada = 0.95;   // rad para dentro
uniform float brilho = 1.0;
uniform vec3 cor_borda : source_color = vec3(0.015, 0.012, 0.03);
uniform vec3 cor_media : source_color = vec3(0.1, 0.08, 0.17);
uniform vec3 cor_luz : source_color = vec3(0.55, 0.42, 0.95);
uniform vec3 cor_miolo : source_color = vec3(0.93, 0.9, 1.0);

varying float v_k;
varying float v_sem;
varying float v_acende;
varying vec3 v_local;

void vertex() {
	float ti = t - INSTANCE_CUSTOM.x;
	v_sem = INSTANCE_CUSTOM.y;
	float k = clamp(VERTEX.y, 0.0, 1.0);
	v_k = k;
	v_local = VERTEX;
	float saiu = mola(clamp(ti / sobe, 0.0, 1.0)) * step(0.0, ti);
	float some_ = clamp((ti - solta) / some, 0.0, 1.0);
	float aperto = clamp((ti - fecha) / aperta, 0.0, 1.0);
	aperto = aperto * aperto * (1.0 + 0.12 * sin(clamp((ti - fecha - aperta) * 9.0, 0.0, 3.14)));
	// antes de fechar, abre mais um pouco (toma impulso)
	float impulso = smoothstep(fecha - 0.22, fecha - 0.04, ti) * (1.0 - step(fecha, ti)) * 0.25;
	float treme = 0.03 * sin(ti * 41.0 + v_sem * 20.0) * aperto * exp(-max(0.0, ti - fecha) * 5.0);
	float ang = mix(-aberta - impulso, fechada + INSTANCE_CUSTOM.z, aperto) + treme;
	// as juntas do dedo
	float junta = exp(-pow((k - 0.36) / 0.08, 2.0)) + 0.8 * exp(-pow((k - 0.68) / 0.07, 2.0));
	VERTEX.z *= 0.86 + 0.34 * junta;
	// dobra mais na ponta do que no pé
	float dobra = ang * (0.25 + 0.75 * k);
	float s = sin(dobra);
	float c = cos(dobra);
	VERTEX = vec3(VERTEX.x * c + VERTEX.y * s, -VERTEX.x * s + VERTEX.y * c, VERTEX.z);
	NORMAL = vec3(NORMAL.x * c + NORMAL.y * s, -NORMAL.x * s + NORMAL.y * c, NORMAL.z);
	VERTEX.y -= (1.0 - saiu) * 1.2 + some_ * some_ * 1.2;
	v_acende = exp(-max(0.0, ti - fecha - aperta * 0.7) * 6.0) * step(fecha, ti);
}

void fragment() {
	float a = atan(v_local.z, v_local.x - 0.05);
	float cerda = texture(ruidos, vec2(a * 0.32 + v_sem, v_k * 0.16 + v_sem * 3.0)).r;
	float feixe = texture(ruidos, vec2(a * 0.16 + v_sem * 2.0, v_k * 0.1)).g;
	float raso = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = mix(cor_borda, cor_media, smoothstep(0.4, 0.85, cerda * 0.5 + feixe * 0.5) * 0.9);
	ROUGHNESS = 0.72;
	SPECULAR = 0.3;
	float racha = smoothstep(0.8, 0.9, texture(ruidos, vec2(a * 0.16 + v_sem, v_k * 0.35)).a) * v_acende;
	// a luz fria só pega nas costas do dedo, e some para o pé
	float alto_ = smoothstep(0.05, 0.6, v_k);
	EMISSION = cor_luz * raso * smoothstep(0.25, 0.7, cerda * 0.4 + feixe * 0.6) * alto_ * (0.3 + 0.35 * v_acende) * brilho + mix(cor_luz, cor_miolo, 0.5 * v_acende) * racha * 0.7 * brilho;
}
