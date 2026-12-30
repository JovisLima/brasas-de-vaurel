// Corpo dos shaders foscos dos enfeites (fosco.gdshader e fosco_duplo.gdshader): troca o
// StandardMaterial3D do modelo do Tripo, com a mesma textura e cor, pelo acabamento de arte_fosca.gd.
#include "res://scripts/fosco.gdshaderinc"
#include "res://scripts/fosco_troca.gdshaderinc"

uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool tem_textura = false;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool tem_normal = false;
uniform vec4 cor : source_color = vec4(1.0);
uniform bool cor_vertice = false;
// 0–1: fissuras (pedras, penhascos, ruínas)
uniform float rocha = 0.0;
// rochedo do cenário (arte_fosca.eh_rochedo): contraste e relevo mais calmos
uniform bool calmo = false;
// 0–1: musgo/cinza/geada/sal por cima
uniform float cobertura = 1.0;
// 0–1: manchas de tom pelo mundo
uniform float variacao = 1.0;
// 0–1: escuro no pé
uniform float base = 1.0;
// some de perto (árvores entre a câmera e o jogador); some_ate = 0 desliga
uniform float some_de = 0.0;
uniform float some_ate = 0.0;
uniform float corte_alfa = 0.0;
// Árvores e arbustos (arte_fosca.vegetacao): 0 desliga. Copa entre copa_de e topo (y do modelo), pé em pe_y.
// Balanço do vento no vértice (tronco firme, copa balança, folhas tremem) e, no pixel, copa em tufos:
// tom variado por árvore e por tufo, menos saturado, borda recortada com buracos onde a luz passa,
// tronco puxado do avermelhado para o marrom-acinzentado.
uniform float arvore = 0.0;
uniform float pe_y = 0.0;
uniform float copa_de = 1.0;
uniform float topo = 2.0;
uniform float vento = 1.0;
uniform float recorte = 1.0;
// 0–1: cede quando alguém passa (arbustos e juncos). Os corpos vêm de natureza_viva.gd: x, z, raio, tremor.
uniform float cede = 0.0;
global uniform vec4 vida_corpo_1;
global uniform vec4 vida_corpo_2;
global uniform vec4 vida_corpo_3;
varying vec3 v_obj;
varying float v_alt;
varying vec3 v_inst;
// centro da copa (modelo) e quanto a normal vira "almofada" (0 = a do modelo, facetada)
uniform vec3 copa_centro = vec3(0.0);
uniform float copa_macia = 0.0;

float fosco_h3(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
float fosco_ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(fosco_h3(i), fosco_h3(i + vec3(1, 0, 0)), f.x), mix(fosco_h3(i + vec3(0, 1, 0)), fosco_h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(fosco_h3(i + vec3(0, 0, 1)), fosco_h3(i + vec3(1, 0, 1)), f.x), mix(fosco_h3(i + vec3(0, 1, 1)), fosco_h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Empurra a planta para longe do corpo e a faz tremer enquanto ele se mexe dentro dela.
vec3 fosco_empurrao(vec4 corpo, vec3 pe, float porte) {
	if (corpo.z <= 0.0) {
		return vec3(0.0);
	}
	vec2 d = pe.xz - corpo.xy;
	float dist = length(d);
	float k = 1.0 - smoothstep(corpo.z * 0.3, corpo.z + porte, dist);
	vec2 dir = d / max(dist, 0.05);
	float treme = sin(TIME * 17.0 + pe.x * 3.0) * 0.14 * corpo.w;
	vec2 lado = vec2(-dir.y, dir.x) * cos(TIME * 13.0 + pe.z * 3.0) * 0.12 * corpo.w;
	return vec3(dir.x * (0.42 + treme) + lado.x, -0.16 - 0.05 * corpo.w, dir.y * (0.42 + treme) + lado.y) * k;
}

void vertex() {
	v_obj = VERTEX;
	v_inst = MODEL_MATRIX[3].xyz;
	// quanto desta cópia aparece nesta distância (as árvores guardam no custom onde fica o meio do bloco delas)
	vec3 camera = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	v_troca = troca_parte(v_inst + INSTANCE_CUSTOM.xyz, camera);
	float fica = troca_vale(v_troca) * ralo_escala(v_inst, camera);
	float alt = max(topo - pe_y, 0.01);
	v_alt = clamp((VERTEX.y - pe_y) / alt, 0.0, 1.0);
	if (arvore > 0.0 && copa_macia > 0.0) {
		// copa redonda para a luz: a normal aponta do miolo da copa para fora, e as placas de folha somem
		float copa = smoothstep(copa_de - 0.05 * alt, copa_de + 0.12 * alt, VERTEX.y);
		NORMAL = normalize(mix(NORMAL, normalize(VERTEX - copa_centro + vec3(0.0, 0.001, 0.0)), copa * copa_macia));
	}
	if (arvore > 0.0 && vento > 0.0) {
		// fase por árvore (posição no mundo) e rajadas lentas que passam pelo mapa
		float fase = dot(v_inst.xz, vec2(0.13, 0.07));
		float rajada = 0.6 + 0.4 * sin(TIME * 0.35 + v_inst.x * 0.02 + v_inst.z * 0.015);
		vec3 dir_vento = normalize(vec3(0.8, 0.0, 0.6));
		float curva = v_alt * v_alt;
		float balanco = (sin(TIME * 1.1 + fase) * 0.7 + sin(TIME * 1.9 + fase * 1.7) * 0.3) * rajada;
		vec3 d = dir_vento * (balanco + 0.35 * rajada) * curva * 0.035 * arvore;
		// folhas tremendo na copa (mais na ponta)
		float na_copa = smoothstep(copa_de - 0.05 * alt, copa_de + 0.15 * alt, VERTEX.y);
		vec3 tremor = vec3(sin(TIME * 4.3 + VERTEX.y * 3.1 + fase * 5.0), sin(TIME * 3.7 + VERTEX.x * 2.9 + fase * 3.0) * 0.5,
			cos(TIME * 4.9 + VERTEX.z * 3.3 + fase * 4.0)) * 0.006 * na_copa * rajada * arvore;
		vec3 mundo_d = (d + tremor) * vento;
		// para o espaço do modelo: a altura do modelo vira metros pela escala da cópia
		float esc = length(MODEL_MATRIX[1].xyz);
		vec3 desloca = mundo_d * alt * esc;
		if (cede > 0.0) {
			float porte = alt * esc * 0.45;
			vec3 e = fosco_empurrao(vida_corpo_0, v_inst, porte) + fosco_empurrao(vida_corpo_1, v_inst, porte)
				+ fosco_empurrao(vida_corpo_2, v_inst, porte) + fosco_empurrao(vida_corpo_3, v_inst, porte);
			desloca += clamp(e, vec3(-0.7), vec3(0.7)) * cede * v_alt * min(alt * esc, 1.4);
		}
		VERTEX += (inverse(mat3(MODEL_MATRIX)) * desloca);
	}
	if (fica < 1.0) {
		VERTEX = mix(vec3(0.0, pe_y, 0.0), VERTEX, fica);
	}
}

void fragment() {
	// no mapa de sombra só o recorte (folha, borda da copa) muda alguma coisa: o resto não gasta textura nem conta
	bool na_sombra = IN_SHADOW_PASS;
	if (troca_apaga(v_troca, FRAGCOORD.xy)) {
		discard;
	}
	vec4 t = vec4(1.0);
	if (tem_textura && (!na_sombra || corte_alfa > 0.0)) {
		t = texture(textura, UV);
	}
	if (corte_alfa > 0.0 && t.a * cor.a < corte_alfa) {
		discard;
	}
	if (!na_sombra) {
		if (some_ate > 0.0) {
			float f = clamp((length(VERTEX) - some_de) / max(some_ate - some_de, 0.001), 0.0, 1.0);
			if (f < fosco_bayer(FRAGCOORD.xy)) {
				discard;
			}
		}
		if (fosco_janela(VERTEX, INV_VIEW_MATRIX, PROJECTION_MATRIX) > fosco_bayer(FRAGCOORD.xy)) {
			discard;
		}
	}
	if (calmo && !na_sombra) {
		t.rgb = fosco_calma(t.rgb, 0.5 * dot(textureLod(textura, UV, 12.0).rgb, vec3(0.3, 0.59, 0.11)));
	}
	vec3 alb = t.rgb * cor.rgb;
	if (cor_vertice) {
		alb *= COLOR.rgb;
	}
	if (arvore > 0.0 && (!na_sombra || recorte > 0.0)) {
		float alt = max(topo - pe_y, 0.01);
		float na_copa = smoothstep(copa_de - 0.04 * alt, copa_de + 0.08 * alt, v_obj.y);
		float hi = fosco_h3(floor(v_inst * 0.5));
		// tufos: ruído 3D no espaço do modelo, na escala de ~1/5 da altura
		vec3 q = v_obj / alt * 5.0 + vec3(hi * 7.0);
		float tufo = fosco_ruido3(q) * 0.65 + fosco_ruido3(q * 2.3 + 3.1) * 0.35;
		// folhinhas: grão fino por cima dos tufos, para a placa não ler como papel dobrado
		float folha = fosco_ruido3(q * 9.0 + 1.7);
		float lum = dot(alb, vec3(0.299, 0.587, 0.114));
		// copa: menos saturada, tom de cada árvore (oliva, verde frio, amarelado), sombra entre tufos e
		// pontas de luz no alto dos tufos
		vec3 copa = mix(vec3(lum), alb, 0.72);
		vec3 tom = mix(vec3(0.94, 1.0, 0.86), vec3(0.88, 0.97, 1.02), hi);
		tom = mix(tom, vec3(1.06, 1.02, 0.84), step(0.78, hi));
		copa *= tom * mix(0.72, 1.12, smoothstep(0.3, 0.75, tufo)) * mix(0.9, 1.05, v_alt);
		copa *= mix(1.0, 0.78 + 0.44 * folha, copa_macia);
		// folhagem de textura muito escura ganha luz (as claras ficam como estão)
		copa *= 1.0 + 0.7 * (1.0 - smoothstep(0.02, 0.16, lum));
		// borda recortada e buracos: onde a face fica de lado para a câmera, os tufos "ralos" somem
		if (recorte > 0.0 && na_copa > 0.5) {
			float lado = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
			if (tufo < (lado * 0.95 - 0.28) * recorte) {
				discard;
			}
		}
		// tronco: do avermelhado para o marrom-acinzentado
		vec3 tronco = mix(vec3(lum), alb, 0.45) * vec3(0.98, 0.94, 0.9);
		alb = mix(tronco, copa, na_copa);
		// a normal macia ilumina a folha que está de costas para o sol, e ela recebia a própria sombra em pontilhado:
		// na copa, a sombra é lida uns 14 cm para fora da folha
		if (!na_sombra) {
			LIGHT_VERTEX += normalize(NORMAL) * 0.2 * copa_macia * na_copa;
		}
	}
	vec3 mundo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 nm = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float rug;
	float esp;
	fosco_superficie(mundo, nm, rocha, cobertura, variacao, alb, rug, esp);
	alb *= fosco_base(mundo, base);
	ALBEDO = alb;
	ROUGHNESS = rug;
	SPECULAR = esp;
	if (tem_normal) {
		NORMAL_MAP = texture(normal_map, UV).rgb;
		NORMAL_MAP_DEPTH = calmo ? fosco_oclusao_cor.a : 1.0;
	}
}
