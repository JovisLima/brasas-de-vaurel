// Estrada das trilhas (estrada.gd). UV.x = distância do meio (m, + = um lado), UV.y = metros andados.
// COLOR = cor do bioma (alfa = 1 no meio da estrada, 0 onde ela já sumiu no terreno), CUSTOM0.x = calçamento (0 terra batida, 1 pedras), CUSTOM0.y = ponta (some no chão),
// CUSTOM0.z = tábuas (passarela do Charco), CUSTOM0.w = rachaduras (crosta de sal, gelo).
// Calçamento: pedras em fileiras (células de Voronoi no espaço da estrada), com rejunte de terra,
// relevo próprio (normal tirada da altura de cada pedra) e falhas na beira. Terra batida: sulcos de
// roda, pedrisco e manchas. Na beira, o meio-fio (blocos compridos) ou o barranco de terra.
shader_type spatial;
// a beira é transparente de verdade (o miolo escreve profundidade antes); estrada.gd desenha a pista antes dos
// outros transparentes, para sombras de contato, pegadas e efeitos caírem por cima dela
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;
#include "res://scripts/fosco.gdshaderinc"

uniform sampler2D ruido : filter_linear, repeat_enable;
uniform float largura = 4.2;
uniform vec3 rejunte : source_color = vec3(0.27, 0.23, 0.18);
uniform vec3 terra : source_color = vec3(0.5, 0.42, 0.3);

varying vec3 mundo;
varying vec4 cor_bioma;
varying vec4 dados;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	cor_bioma = COLOR;
	dados = CUSTOM0;
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

// Voronoi em fileiras desencontradas: devolve (F1, F2 - F1, id da célula).
vec4 pedras(vec2 q) {
	vec2 c = floor(q);
	vec2 f = fract(q);
	float f1 = 8.0;
	float f2 = 8.0;
	vec2 id = vec2(0.0);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = 0.5 + 0.32 * (hash2(c + g) - 0.5);
			vec2 r = g + o - f;
			float d = dot(r * vec2(1.0, 1.15), r * vec2(1.0, 1.15));
			if (d < f1) {
				f2 = f1;
				f1 = d;
				id = c + g;
			} else if (d < f2) {
				f2 = d;
			}
		}
	}
	f1 = sqrt(f1);
	f2 = sqrt(f2);
	return vec4(f1, f2 - f1, id);
}

// Altura do calçamento num ponto da estrada (0 = rejunte, ~1 = alto da pedra).
float alto_pedra(vec2 e) {
	vec4 v = pedras(e * vec2(1.75, 2.0));
	float borda = smoothstep(0.03, 0.2, v.y);
	return borda * (0.75 + 0.25 * hash(v.zw)) * (1.0 - 0.35 * v.x);
}

void fragment() {
	vec2 e = UV;
	float meia = largura * 0.5;
	float x = abs(e.x);
	float n1 = texture(ruido, mundo.xz * 0.05).r;
	float n2 = texture(ruido, mundo.xz * 0.23 + vec2(0.4, 0.1)).r;
	float calc = dados.x;
	float fim = cor_bioma.a;
	vec3 base = cor_bioma.rgb;

	// --- terra batida: sulcos de roda, pedrisco e manchas
	// sulcos fracos e interrompidos (os contínuos desenhavam listras de fita ao longo da trilha)
	float sulco = 1.0 - smoothstep(0.12, 0.32, abs(x - 0.85 + (n1 - 0.5) * 0.5));
	sulco *= smoothstep(0.45, 0.7, n2) * 0.45;
	sulco *= 1.0 - max(dados.z, dados.w * 0.7);
	vec3 terra_cor = base * (0.86 + 0.26 * n2) * (1.0 - 0.18 * sulco);
	vec2 cel = floor(mundo.xz * 3.0);
	vec2 dentro = fract(mundo.xz * 3.0) - (hash2(cel) * 0.5 + 0.25);
	float pedrisco = step(hash(cel), 0.22) * (1.0 - smoothstep(0.05, 0.09, length(dentro)));
	terra_cor = mix(terra_cor, base * 1.25 + 0.05, pedrisco * 0.7 * (1.0 - dados.z));

	// rachaduras da crosta (sal, gelo): placas grandes com fresta escura
	vec4 pl = pedras(e * vec2(0.8, 0.7) + vec2(3.1, 0.0));
	float racha = (1.0 - smoothstep(0.0, 0.035, pl.y)) * dados.w;
	terra_cor = mix(terra_cor, terra_cor * (0.92 + 0.12 * hash(pl.zw)), dados.w);
	terra_cor = mix(terra_cor, terra_cor * 0.55, racha);

	// --- tábuas (Charco): pranchas atravessadas, de largura e tom variados, com frestas
	float fileira = floor(e.y / 0.42);
	float t_id = hash(vec2(fileira, 7.0));
	float t_f = fract(e.y / 0.42);
	float fresta = smoothstep(0.0, 0.08, t_f) * (1.0 - smoothstep(0.9, 1.0, t_f));
	float veio = 0.9 + 0.1 * sin(e.x * (9.0 + 5.0 * t_id) + t_id * 30.0 + n2 * 4.0);
	vec3 tabua_cor = base * (0.75 + 0.45 * t_id) * veio;
	tabua_cor = mix(base * 0.3, tabua_cor, fresta);
	// pregos perto das pontas
	float prego = (1.0 - smoothstep(0.03, 0.05, length(vec2(abs(x) - (largura * 0.5 - 0.35), (t_f - 0.5) * 0.42))));
	tabua_cor = mix(tabua_cor, vec3(0.2, 0.2, 0.22), prego);
	terra_cor = mix(terra_cor, tabua_cor, dados.z);

	// --- calçamento: pedras com rejunte; na beira algumas pedras faltam (fica a terra)
	// lajes grandes e soltas (~70 cm), mais no meio do caminho
	vec4 v = pedras(e * vec2(1.25, 1.4));
	float id = hash(v.zw);
	// trechos gastos (manchas largas pelo mundo): o calçamento velho perde muitas pedras e a terra aparece
	float gasto = smoothstep(0.35, 0.65, texture(ruido, mundo.xz * 0.027 + vec2(0.21, 0.83)).r) * 0.85;
	float falta = step(id, smoothstep(meia * 0.25, meia - 0.4, x) * 0.7 + (1.0 - calc) * 0.9 - 0.12 + (n1 - 0.5) * 0.5 + gasto * 0.6 + (1.0 - fim) * 1.1);
	float pedra = smoothstep(0.05, 0.15, v.y) * (1.0 - falta);
	// laje de pedra cinza-quente puxando para a cor do bioma (a base agora é a cor da terra)
	// (mais escura e meio coberta de terra: clara demais, lia como piso de cerâmica na areia e no sal)
	vec3 tom = mix(vec3(0.44, 0.42, 0.39), base * 1.1, 0.3) * (0.76 + 0.3 * id) * (0.92 + 0.16 * n2);
	tom = mix(tom, terra_cor, 0.18 + 0.3 * n1);
	tom = mix(tom, tom * vec3(1.05, 1.0, 0.9), step(0.8, fract(id * 7.1)) * 0.6);
	vec3 calc_cor = mix(terra_cor * 0.8, tom * (1.0 - 0.25 * v.x), pedra);
	calc_cor = mix(calc_cor, terra_cor * 0.9, falta);

	// --- meio-fio: blocos compridos de pedra (no calçamento) ou barranco de terra
	float guia = smoothstep(meia - 0.06, meia + 0.04, x) * (1.0 - smoothstep(meia + 0.24, meia + 0.4, x));
	float bloco = fract(e.y / 0.9 + (e.x > 0.0 ? 0.37 : 0.0));
	float junta = smoothstep(0.0, 0.05, bloco) * (1.0 - smoothstep(0.95, 1.0, bloco));
	vec3 guia_cor = mix(rejunte, base * 0.82 * (0.85 + 0.3 * hash(vec2(floor(e.y / 0.9), sign(e.x)))), junta);
	guia_cor = mix(terra_cor * 0.82, guia_cor, calc);
	// fora do meio-fio: terra da beira, mais escura, que some no chão
	float fora = smoothstep(meia + 0.3, meia + 0.45, x);

	// com qualquer calçamento as lajes ficam inteiras (as que faltam já mostram a terra embaixo)
	vec3 cor = mix(terra_cor, calc_cor, step(0.04, calc));
	cor = mix(cor, guia_cor, guia);
	cor = mix(cor, terra * (0.8 + 0.2 * n2), fora);
	cor *= mix(0.85, 1.0, dados.y);

	// relevo próprio: normal pela altura de cada pedra (só de perto) e pelo sulco
	float perto = 1.0 - smoothstep(18.0, 45.0, length(VERTEX));
	vec2 d = vec2(0.03, 0.0);
	float h0 = alto_pedra(e);
	float hx = alto_pedra(e + d.xy);
	float hy = alto_pedra(e + d.yx);
	vec2 inc = vec2(h0 - hx, h0 - hy) / 0.03 * 0.045 * (1.0 - falta) * calc;
	inc *= (1.0 - guia) * (1.0 - fora) * perto;
	inc.y += (1.0 - fresta) * dados.z * (t_f > 0.5 ? 0.25 : -0.25) * perto * (1.0 - guia) * (1.0 - fora);
	NORMAL_MAP = normalize(vec3(inc.x * 0.5 + 0.5, inc.y * 0.5 + 0.5, 1.0));
	NORMAL_MAP_DEPTH = 1.0;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// clima: neve rala no caminho, queimada, poças (clima.gdshaderinc)
	float clima_rug = 0.95;
	float clima_esp = fosco_global.y;
	vec3 clima_brilho = vec3(0.0);
	vec3 clima_normal;
	float clima_molhou;
	clima_chao(mundo, 1.0, 0.8 * (1.0 - smoothstep(meia - 1.0, meia + 0.2, x)), (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, TIME, cor, clima_rug, clima_esp, clima_brilho, clima_normal, clima_molhou);
	EMISSION = clima_brilho;
	NORMAL_MAP_DEPTH = 1.0 - clima_molhou;
	ALBEDO = cor;
	// fosco (arte_fosca.gd): pedra gasta um pouco menos áspera que a terra, nunca brilhante
	ROUGHNESS = min(mix(0.95, 0.86, pedra * calc), clima_rug);
	SPECULAR = clima_esp;
	// beira irregular: a terra batida se desfaz no chão (a grama entra na pista) e o calçamento perde
	// pedaços da faixa de fora; as tábuas do Charco ficam retas
	float rasgo = texture(ruido, mundo.xz * 0.31 + vec2(0.7, 0.2)).r * 0.65 + n2 * 0.35;
	// e, na terra batida, mordidas largas de mato que entram mais de um lado que do outro
	float mordida = (texture(ruido, mundo.xz * 0.041 + vec2(e.x > 0.0 ? 0.31 : 0.67, 0.13)).r - 0.5) * 2.4;
	float lim = mix(meia - 0.55 + rasgo * 1.35 + mordida, meia + 0.32 + rasgo * 0.45, smoothstep(0.35, 0.65, calc));
	lim = mix(lim, meia + 0.8, dados.z);
	// beira que se desfaz em vez de uma linha: numa faixa de ~1,2 m a terra vai ficando transparente e o chão
	// aparece por baixo, em línguas (até 22/12 era um pontilhado de pixels cheios ou vazios, que parecia chuvisco)
	float faixa = mix(1.25, 0.15, dados.z);
	float suave = clamp((x - (lim - faixa)) / faixa, 0.0, 1.0);
	// grão em manchinhas de ruído (antes eram quadradinhos de 14 cm, que pareciam pixels na beira)
	float grao = texture(ruido, mundo.xz * 1.9 + vec2(0.13, 0.71)).r * 0.55 + texture(ruido, mundo.xz * 4.7 + vec2(0.41, 0.09)).r * 0.45;
	grao = clamp((grao - 0.28) / 0.44, 0.0, 1.0);
	ALBEDO *= mix(1.0, 0.92, suave);
	ALPHA = x < lim ? 1.0 - smoothstep(0.0, 0.55, suave * 1.3 - grao * 0.75) : 0.0;
	// a ponta da trilha: manchas de mato cada vez maiores comem a pista, até sobrar só o chão. As lajes
	// que restam são as últimas a sumir; as tábuas do Charco vão faltando uma a uma
	float mata = texture(ruido, mundo.xz * 0.12 + vec2(0.37, 0.53)).r * 0.6 + n2 * 0.25 + grao * 0.15;
	mata = mix(mata + pedra * step(0.04, calc) * 0.22, 0.25 + t_id * 0.6, dados.z);
	float resta = smoothstep(0.0, 1.0, fim) * 1.05 - 0.05 + 0.18 * fim;
	float falta = (1.0 - resta) - clamp((mata - 0.22) / 0.56, 0.0, 1.0);
	ALBEDO *= mix(0.88, 1.0, fim);
	ALPHA *= fim < 0.995 ? 1.0 - smoothstep(-0.05, 0.05, falta) : 1.0;
}
