// Acabamento fosco e pictórico de Vaurel: funções usadas pelos shaders foscos.
// Os números vêm de assets/arte/arte_fosca.tres (ver scripts/arte_fosca.gd), passados como
// variáveis globais de shader ([shader_globals] em project.godot):
//   fosco_global      = (rugosidade, especular, escala da variação 1/m, força das fissuras)
//   fosco_oclusao     = (altura do escuro no pé em m, força, escala das fissuras 1/m, contraste dos rochedos)
//   fosco_oclusao_cor = cor do escuro do pé (sRGB); alfa = força do relevo (normal) dos rochedos
//   fosco_altura      = R altura do chão (grade do relevo), G quanto é Campo de Cinzas, fosco_area_altura = (x0, z0, 1/tamanho, ativo)
//   fosco_bioma       = RGB cor da cobertura (musgo, cinza, geada, sal), A força
//   fosco_acabamento  = R rugosidade, G especular/0,5, B variação/0,6, A claridade/2
//   fosco_area_bioma  = (x0, z0, 1/tamanho, ativo)
#include "res://scripts/clima.gdshaderinc"
global uniform vec4 fosco_global;
global uniform vec4 fosco_oclusao;
global uniform vec4 fosco_oclusao_cor;
global uniform sampler2D fosco_altura;
global uniform sampler2D fosco_bioma;
global uniform sampler2D fosco_acabamento;
global uniform vec4 fosco_area_altura;
global uniform vec4 fosco_area_bioma;
// o jogador deste computador (natureza_viva.gd): x, z, raio, tremor
global uniform vec4 vida_corpo_0;

// Janela em volta do personagem: 1 onde a peça está entre a câmera e ele (rocha, copa, telhado).
// `v` é o ponto no espaço da câmera.
float fosco_janela(vec3 v, mat4 da_camera, mat4 projecao) {
	if (projecao[3][3] > 0.5 || vida_corpo_0.z <= 0.0) {
		return 0.0;  // sombra do sol (câmera ortográfica) ou sem jogador
	}
	vec2 frente = -da_camera[2].xz;
	vec2 ate = vida_corpo_0.xy - da_camera[3].xz;
	float ff = dot(frente, frente);
	if (ff < 0.01) {
		return 0.0;
	}
	float s = dot(ate, frente) / ff;
	// longe do meio da tela (cenas, modo foto, luzes pontuais): sem janela
	if (s < 5.0 || s > 34.0 || length(ate - frente * s) > 4.0) {
		return 0.0;
	}
	// o jogador no espaço da câmera (a altura vem do raio central: a câmera segue atrasada quando ele corre)
	vec3 nele = vec3(ate.x, -da_camera[2].y * s, ate.y) * mat3(da_camera);
	float fundo = -v.z;
	// distância na tela, medida em metros na distância do jogador (um pouco mais alta que larga)
	vec2 na_tela = v.xy / max(fundo, 0.1) * -nele.z - nele.xy;
	float borda = 1.0 - smoothstep(1.3, 2.5, length(na_tela * vec2(1.0, 0.8)));
	return borda * smoothstep(1.6, 2.6, -nele.z - fundo);
}

// Rochedo calmo: aproxima do tom médio da pedra o claro das quinas pintadas e o escuro das frestas. Com o contraste
// inteiro da textura a rocha chamava mais atenção que o personagem.
vec3 fosco_calma(vec3 t, float media) {
	float lum = max(dot(t, vec3(0.3, 0.59, 0.11)), 0.004);
	float quanto = fosco_oclusao.w > 0.0 ? fosco_oclusao.w : 1.0;
	return t * clamp(mix(media, lum, quanto) / lum, 0.4, 2.2);
}

vec3 fosco_linear(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

// UV na textura do mapa; 0 fora do mapa ou sem mapa montado (menus, prévias).
float fosco_no_mapa(vec4 area, vec2 xz, out vec2 uv) {
	uv = (xz - area.xy) * area.z;
	vec2 dentro = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	return area.w * dentro.x * dentro.y;
}

// Pontilhado 4x4 (como o "pixel dither" da Godot): some de perto sem transparência.
float fosco_bayer(vec2 frag) {
	int x = int(mod(frag.x, 4.0));
	int y = int(mod(frag.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

// Superfície fosca: muda `albedo` (linear) e devolve rugosidade/especular do bioma.
// `rocha` (0–1) liga as fissuras; `cobertura` (0–1) quanto musgo/cinza/geada/sal assenta no que está
// virado para cima; `variacao` (0–1) quanto as manchas de tom pelo mundo valem nesta peça.
void fosco_superficie(vec3 mundo, vec3 normal_mundo, float rocha, float cobertura, float variacao,
		inout vec3 albedo, out float rug, out float esp) {
	rug = fosco_global.x;
	esp = fosco_global.y;
	float var_f = 0.18;
	float clar = 1.0;
	vec4 cob = vec4(0.0);
	vec2 uvb;
	if (fosco_no_mapa(fosco_area_bioma, mundo.xz, uvb) > 0.5) {
		vec4 a = texture(fosco_acabamento, uvb);
		rug = a.r;
		esp = a.g * 0.5;
		var_f = a.b * 0.6;
		clar = a.a * 2.0;
		cob = texture(fosco_bioma, uvb);
	}
	// quebra de repetição: manchas grandes de tom e um pouco de quente/frio presas ao mundo
	float n1 = texture(fosco_ruido, mundo.xz * fosco_global.z).r;
	float n2 = texture(fosco_ruido, mundo.xz * fosco_global.z * 3.7 + vec2(0.31, 0.77)).r;
	float v = smoothstep(0.25, 0.75, n1 * 0.7 + n2 * 0.3) - 0.5;
	float vf = var_f * variacao;
	albedo *= clar * (1.0 + v * vf * 2.0);
	albedo *= mix(vec3(1.0), vec3(1.05, 1.0, 0.92), clamp((n2 - 0.5) * vf * 3.0 + 0.5, 0.0, 1.0) * 2.0 - 1.0);
	// fissuras e veios nas pedras (de lado: x+z e y; por cima: x e z)
	if (rocha > 0.0 && fosco_global.w > 0.0) {
		vec3 p = mundo * fosco_oclusao.z;
		float lado = texture(fosco_ruido, vec2(p.x + p.z, p.y * 1.6)).r;
		float topo = texture(fosco_ruido, p.xz + vec2(0.53, 0.19)).r;
		float f = mix(lado, topo, smoothstep(0.4, 0.8, abs(normal_mundo.y)));
		float largo = 0.018 + 0.02 * texture(fosco_ruido, mundo.xz * 0.11).r;
		float linha = 1.0 - smoothstep(0.0, largo, abs(f - 0.5));
		albedo *= 1.0 - linha * fosco_global.w * rocha * 2.0;
	}
	// cobertura do bioma nas faces viradas para cima, em manchas
	float cima = smoothstep(0.3, 0.85, normal_mundo.y);
	float mancha = smoothstep(0.3, 0.7, n1 + (n2 - 0.5) * 0.7);
	float c = clamp(cima * cob.a * cobertura * mix(0.45, 1.0, mancha), 0.0, 1.0);
	albedo = mix(albedo, fosco_linear(cob.rgb) * (0.88 + 0.24 * n2), c);
	// neve, queimada e chuva do tempo do dia (clima.gdshaderinc)
	clima_superficie(mundo, normal_mundo, albedo, rug);
}

// Oclusão na base: fator (cor) que escurece onde a peça encosta no chão do relevo.
// Nas Cinzas o chão é de lava: o pé das coisas pega o clarão laranja em vez de escurecer (fosco_altura.g
// = quanto o ponto é das Cinzas).
vec3 fosco_base(vec3 mundo, float quanto) {
	vec2 uv;
	if (quanto <= 0.0 || fosco_oclusao.y <= 0.0 || fosco_no_mapa(fosco_area_altura, mundo.xz, uv) < 0.5) {
		return vec3(1.0);
	}
	vec2 chao_lava = texture(fosco_altura, uv).rg;
	float chao = chao_lava.r;
	float h = mundo.y - chao;
	// bem abaixo do chão do mapa (a Fenda, cavernas): não é pé de nada
	if (h < -fosco_oclusao.x * 2.0 - 1.0) {
		return vec3(1.0);
	}
	// borda tremida, para não sair uma linha reta em volta da pedra
	h += (texture(fosco_ruido, mundo.xz * 0.9).r - 0.5) * fosco_oclusao.x * 0.6;
	float k = smoothstep(0.0, fosco_oclusao.x, h);
	vec3 tinta = vec3(1.0) - fosco_oclusao.y * quanto * (vec3(1.0) - fosco_linear(fosco_oclusao_cor.rgb));
	vec3 sombra = mix(tinta, vec3(1.0), k);
	if (chao_lava.g > 0.01) {
		float sobe = 1.0 - smoothstep(0.0, 3.2, h);
		sombra = mix(sombra, vec3(1.0) + vec3(1.1, 0.38, 0.06) * sobe * sobe, chao_lava.g);
	}
	return sombra;
}
