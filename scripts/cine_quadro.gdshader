shader_type canvas_item;
// Um quadro pintado da cinemática de abertura (scripts/cinematica.gd): fundo e frente andam em velocidades
// diferentes (profundidade), com névoa entre os dois, brasas que pulsam e a saída queimando como papel.
// O recorte inclinado serve à página em quadrinhos dos colossos. O tempo vem do script, para o vídeo sair igual.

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

vec2 cobrir(vec2 uv, vec3 cam) {
	vec2 p = uv - 0.5;
	if (aspecto_tela > aspecto_arte) {
		p.y *= aspecto_arte / aspecto_tela;
	} else {
		p.x *= aspecto_tela / aspecto_arte;
	}
	return p / cam.z + 0.5 + cam.xy;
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
		float desvio = (0.5 - uv.y) * recorte.z;
		float esq = (uv.x - recorte.x - desvio) * aspecto_tela;
		float dir = (recorte.y + desvio - uv.x) * aspecto_tela;
		float b = min(min(esq, dir), min(uv.y, 1.0 - uv.y) - 0.018);
		float px = fwidth(b) + 0.0001;
		cor = mix(vec3(0.80, 0.47, 0.22), cor, smoothstep(tinta, tinta + px, b));
		cor = mix(vec3(0.03, 0.02, 0.02), cor, smoothstep(tinta * 0.6, tinta * 0.6 + px, b));
		alfa *= smoothstep(0.0, px, b);
	}
	COLOR = vec4(cor, alfa * COLOR.a);
}
