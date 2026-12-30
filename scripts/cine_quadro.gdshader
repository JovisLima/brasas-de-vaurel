shader_type canvas_item;
// Um quadro pintado da cinemática de abertura (scripts/cinematica.gd): fundo e frente andam em velocidades
// diferentes (profundidade), com névoa entre os dois, brasas que pulsam e a saída queimando como papel.
// O recorte inclinado serve à página em quadrinhos dos colossos; os quatro cantos, aos quadros do mosaico (mosaico.gd),
// que também põe os jogadores de verdade ("vivos", filmados em 3D) em pinceladas por cima. O tempo vem do script, para o
// vídeo sair igual.

uniform sampler2D fundo : source_color, filter_linear, repeat_disable;
uniform sampler2D frente : source_color, filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform bool tem_frente = false;
uniform float aspecto_tela = 1.7778;
uniform float aspecto_arte = 1.7778;
uniform float tempo = 0.0;
uniform vec3 cam_fundo = vec3(0.0, 0.0, 1.0);   // desvio x, desvio y, zoom
uniform vec3 cam_frente = vec3(0.0, 0.0, 1.0);
uniform float ondula = 0.0;       // panos e fumaça da frente balançando
uniform vec4 nevoa : source_color = vec4(0.7, 0.78, 0.88, 0.0);  // alfa = quanto
uniform float nevoa_topo = 0.45;  // altura da tela em que a névoa começa (0 = topo)
uniform float calor = 0.0;        // pulso das partes acesas da pintura
uniform float clarao = 0.0;       // 1 = tela tomada pela luz
uniform float queima = 0.0;       // 0 = inteiro, 1 = todo queimado
uniform vec2 queima_centro = vec2(0.5, 0.5);
uniform float vinheta = 0.55;
uniform float escuro = 0.0;
uniform float noite = 0.0;        // o dia vira noite (cor fria e baixa)
uniform vec3 recorte = vec3(-1.0, 2.0, 0.0);  // esquerda, direita e inclinação (frações da largura)
uniform float tinta = 0.0;        // espessura da borda do recorte (fração da altura)
uniform bool quadro = false;      // o recorte são os quatro cantos (UV, no sentido do relógio)
uniform vec2 cantos[4];
uniform bool tem_vivos = false;
uniform sampler2D vivos : source_color, filter_linear, repeat_disable;
uniform vec3 cam_vivos = vec3(0.0, 0.0, 1.0);
uniform float pincel = 1.6;       // tamanho da pincelada (pontos da filmagem)

vec2 cobrir(vec2 uv, vec3 cam) {
	vec2 p = uv - 0.5;
	if (aspecto_tela > aspecto_arte) {
		p.y *= aspecto_arte / aspecto_tela;
	} else {
		p.x *= aspecto_tela / aspecto_arte;
	}
	return p / cam.z + 0.5 + cam.xy;
}

// Pincelada (Kuwahara de oito lados): cada ponto mistura as vizinhanças pela lisura delas, e a cor escorre em manchas
// que respeitam o contorno. A borda da figura (o alfa) entra na conta.
vec4 pintar(vec2 uv, vec2 passo) {
	vec4 total = vec4(0.0);
	float peso = 0.0;
	for (int k = 0; k < 8; k++) {
		float g = float(k) * 0.785398;
		vec2 frente_ = vec2(cos(g), sin(g));
		vec2 lado = vec2(-frente_.y, frente_.x);
		vec4 soma = vec4(0.0);
		vec4 quadrados = vec4(0.0);
		for (int r = 0; r < 4; r++) {
			for (int a = -1; a <= 1; a++) {
				float longe = float(r) * 1.35;
				vec4 c = textureLod(vivos, uv + (frente_ * longe + lado * float(a) * longe * 0.38) * passo, 0.0);
				soma += c;
				quadrados += c * c;
			}
		}
		soma /= 12.0;
		vec4 v = max(quadrados / 12.0 - soma * soma, 0.0);
		float p = 1.0 / (1.0 + pow((v.r + v.g + v.b + v.a) * 900.0, 3.0));
		total += soma * p;
		peso += p;
	}
	return total / max(peso, 0.0001);
}

void fragment() {
	vec2 uv = UV;
	vec2 quadrado = uv * vec2(aspecto_tela, 1.0);
	vec3 cor = texture(fundo, cobrir(uv, cam_fundo)).rgb;

	float n1 = texture(ruido, quadrado * 0.55 + vec2(tempo * 0.021, tempo * 0.006)).r;
	float n2 = texture(ruido, quadrado * 1.25 + vec2(-tempo * 0.034, tempo * 0.011)).r;
	float veu = smoothstep(0.35, 0.95, n1 * 0.65 + n2 * 0.45) * smoothstep(nevoa_topo, 1.0, uv.y + (n1 - 0.5) * 0.25);
	cor = mix(cor, nevoa.rgb, veu * nevoa.a);

	if (tem_frente) {
		vec2 uf = cobrir(uv, cam_frente);
		float bal = texture(ruido, uf * 0.8 + vec2(tempo * 0.07, tempo * 0.03)).r - 0.5;
		float bal2 = texture(ruido, uf * 0.8 + vec2(0.37 - tempo * 0.05, 0.61)).r - 0.5;
		uf += vec2(bal, bal2) * ondula;
		vec4 f = texture(frente, uf);
		float dentro = step(0.0, uf.x) * step(uf.x, 1.0) * step(0.0, uf.y) * step(uf.y, 1.0);
		cor = mix(cor, f.rgb, f.a * dentro);
		// um fio de névoa por cima dos pés da frente
		float fio = smoothstep(0.45, 1.0, n2 * 0.7 + n1 * 0.4) * smoothstep(0.78, 1.05, uv.y);
		cor = mix(cor, nevoa.rgb, fio * nevoa.a * 0.7);
	}

	if (tem_vivos) {
		vec2 uf = (uv - 0.5) / cam_vivos.z + 0.5 + cam_vivos.xy;
		vec4 f = pintar(uf, pincel / vec2(textureSize(vivos, 0)));
		float dentro = step(0.0, uf.x) * step(uf.x, 1.0) * step(0.0, uf.y) * step(uf.y, 1.0);
		vec3 tinta_deles = f.rgb / max(f.a, 0.001);
		tinta_deles *= mix(1.0, 0.45, smoothstep(0.5, 1.0, uf.y));  // o chão escuro sobe por eles
		cor = mix(cor, tinta_deles, smoothstep(0.25, 0.75, f.a) * dentro);
	}

	// brasa: só o que já é laranja e claro respira
	float quente = smoothstep(0.25, 0.75, cor.r - cor.b) * smoothstep(0.45, 0.95, cor.r);
	float respiro = 0.5 + 0.5 * sin(tempo * 2.3) * 0.6 + (texture(ruido, vec2(tempo * 0.35, 0.2)).r - 0.5) * 0.9;
	cor += cor * quente * calor * respiro;

	vec2 c = uv - 0.5;
	cor *= 1.0 - vinheta * smoothstep(0.25, 0.85, dot(c, c) * 2.0);
	cor = mix(cor, dot(cor, vec3(0.3, 0.59, 0.11)) * vec3(0.22, 0.30, 0.52) + cor * 0.12, noite);
	cor = mix(cor, vec3(1.0, 0.86, 0.62), clarao);
	cor *= 1.0 - escuro;
	float alfa = 1.0;

	// papel queimando: borda carbonizada e um fio de brasa
	if (queima > 0.0) {
		float g = texture(ruido, quadrado * 0.9).r * 0.6 + texture(ruido, quadrado * 3.1).r * 0.18;
		float d = g + length((uv - queima_centro) * vec2(aspecto_tela, 1.0)) * 0.55;
		float resta = d - queima * 2.0 + 0.12;
		cor *= smoothstep(0.0, 0.16, resta);
		cor += vec3(1.0, 0.42, 0.1) * smoothstep(0.05, 0.0, abs(resta - 0.012)) * 1.6;
		alfa *= smoothstep(-0.004, 0.006, resta);
	}

	// recorte inclinado da página em quadrinhos, com contorno de tinta e um fio de cobre
	if (tinta > 0.0) {
		float b = 1000.0;
		if (quadro) {
			vec2 forma = vec2(aspecto_tela, 1.0);
			for (int i = 0; i < 4; i++) {
				vec2 de = cantos[i] * forma;
				vec2 lado = normalize(cantos[(i + 1) % 4] * forma - de);
				vec2 ate = uv * forma - de;
				b = min(b, lado.x * ate.y - lado.y * ate.x);
			}
		} else {
			float desvio = (0.5 - uv.y) * recorte.z;
			float esq = (uv.x - recorte.x - desvio) * aspecto_tela;
			float dir = (recorte.y + desvio - uv.x) * aspecto_tela;
			b = min(min(esq, dir), min(uv.y, 1.0 - uv.y) - 0.018);
		}
		float px = fwidth(b) + 0.0001;
		cor = mix(vec3(0.80, 0.47, 0.22), cor, smoothstep(tinta, tinta + px, b));
		cor = mix(vec3(0.03, 0.02, 0.02), cor, smoothstep(tinta * 0.6, tinta * 0.6 + px, b));
		alfa *= smoothstep(0.0, px, b);
	}
	COLOR = vec4(cor, alfa * COLOR.a);
}
